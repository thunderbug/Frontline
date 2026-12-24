extends Node3D
## Presentation only. Server snapshots determine whether a reload or shot happened.
const Capture := preload("res://scripts/art/capture.gd")
const CombatAudio := preload("res://scripts/art/combat_audio.gd")
# Release, seat and rack times as fractions of the server reload duration.
const MARKS := [
	Vector3(0.23,0.72,0.81), Vector3(0.16,0.71,0.84), Vector3(0.21,0.69,0.79),
	Vector3(0.26,0.76,0.87), Vector3(0.18,0.74,0.82), Vector3(0.25,0.68,0.84),
	Vector3(0.19,0.78,0.86)
]
# Magazine travel in weapon space, then roll in radians.
const TRAVEL := [
	Vector4(-0.06,-0.34,0.09,0.08), Vector4(-0.04,-0.41,0.05,0.14),
	Vector4(-0.035,-0.29,0.075,0.04), Vector4(-0.16,-0.32,0.11,-0.48),
	Vector4(-0.085,-0.30,0.12,0.25), Vector4(-0.055,-0.31,0.03,-0.09),
	Vector4(-0.13,-0.29,0.065,0.55)
]
var audio: CombatAudio
var _clip: Animation
var hold := Vector3.ZERO
var magazine: Node3D
var action: Node3D
var kick := 0.0
var tilt := 0.0
var hand_offset := Vector3.ZERO
var _slot := -1
var _last_shots := -1
var _life := -1
var _shot_age := 1.0
var _reload_time := 0.0
var _duration := 1.0
var _amplitude := 1.0
var _flash: MeshInstance3D


func assemble(slot: int, muzzle: Vector3, first_person := false) -> void:
	_slot = slot
	audio = CombatAudio.new()
	audio.slot = slot
	audio.local = first_person
	add_child(audio)
	var path := "res://resources/art/reload_%s.res" % WeaponDefinition.Slot.keys()[slot].to_lower()
	_clip = load(path) if ResourceLoader.exists(path) else null
	_shot_age = 1.0
	_reload_time = 0.0
	kick = 0
	tilt = 0
	hand_offset = Vector3.ZERO
	magazine = Node3D.new()
	magazine.name = "Magazine"
	action = Node3D.new()
	action.name = "Action"
	add_child(magazine)
	add_child(action)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.albedo_color = Color(1.0, 0.79, 0.34, 0.83)
	if slot == WeaponDefinition.Slot.PULSE:
		glow.albedo_color = Color(0.27, 0.94, 1, 0.85)
	_flash = MeshInstance3D.new()
	_flash.mesh = preload("res://resources/art/flash.res")
	_flash.material_override = glow
	_flash.position = muzzle
	_flash.rotation.x = -PI * 0.5
	_flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flash.hide()
	add_child(_flash)


func sync(player: CombatPlayer, tick: int) -> void:
	var definition := CombatPlayer.WEAPONS[_slot]
	_duration = definition.reload_seconds
	_amplitude = clampf(definition.recoil_degrees, 0.45, 1.3)
	if not player.is_alive() or player.life_start != _life:
		_shot_age = 1.0
	elif player.shots > _last_shots:
		_shot_age = 0.0
		audio.fire(player.shots)
		_flash.basis = Basis(Vector3.FORWARD, player.shots * 2.4) * Basis(Vector3.RIGHT, -PI * 0.5)
	_last_shots = player.shots
	_life = player.life_start
	_reload_time = maxf(0, float(player.reload_end - tick) / Engine.physics_ticks_per_second) if player.is_alive() else 0.0


func advance(delta: float) -> void:
	if _slot < 0:
		return
	var t := clampf(1.0 - _reload_time / _duration, 0.0, 1.0)
	# Roll the weapon, reach for the magazine, extract, insert and charge.
	var marks: Vector3 = MARKS[_slot]
	audio.reload_progress(t, marks, _reload_time > 0.0)
	tilt = smoothstep(0, marks.x, t) - smoothstep(marks.z, 1, t)
	var reach := smoothstep(0.025, marks.x, t) - smoothstep(marks.y, 0.94, t)
	var take := smoothstep(marks.x, marks.y, t)
	var support := Capture.sample(Capture.REACH, take)
	var drop := clampf(-support.y / 0.194, 0, 1)
	hold = Capture.sample(Capture.HOLD, t) * Vector3(0.35, 0.86, 0.51)
	var rack := smoothstep(marks.y, marks.z, t) - smoothstep(marks.z, marks.z + 0.065, t)
	var pistol := _slot == WeaponDefinition.Slot.SIDEARM
	var travel: Vector4 = TRAVEL[_slot]
	var withdraw := Vector3(travel.x,travel.y,travel.z)
	magazine.position = withdraw * drop + Vector3(-support.x * 0.36, 0, support.z * 0.23)
	magazine.rotation = Vector3(0.19,0,travel.w) * drop
	var grip := Vector3(-0.006, -0.066, 0.016) if pistol else Vector3(-0.016, -0.085, 0.16)
	hand_offset = grip * reach + magazine.position
	if _clip and t < 1:
		hold = _clip.position_track_interpolate(0,t)
		hand_offset = _clip.position_track_interpolate(1,t)
		var contact := smoothstep(marks.x,marks.x+0.05,t) - smoothstep(marks.y-0.05,marks.y,t)
		magazine.position = (hand_offset - grip) * contact
	else:
		var charging_grip := Vector3(-0.026,0.069,0.21 + rack * 0.05)
		if pistol:
			charging_grip = Vector3(0,0.09,0.04 + rack * 0.036)
		hand_offset = hand_offset.lerp(charging_grip,rack)
	_flash.visible = _shot_age < 0.036
	var impulse := Capture.sample(Capture.RECOIL, _shot_age / 0.14)
	hold += impulse
	kick = _amplitude * (impulse.z * 95 + 0.34 * exp(-20 * _shot_age) * cos(26 * _shot_age)) if _shot_age < 0.45 else 0.0
	var cycle := sin(PI * minf(_shot_age / 0.094, 1))
	action.position.z = (0.036 if pistol else 0.049) * maxf(cycle, rack)
	_shot_age += delta
	_reload_time = maxf(0, _reload_time - delta)

