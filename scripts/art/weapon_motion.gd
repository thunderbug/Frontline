extends Node3D
## Presentation only. Server snapshots determine whether a reload or shot happened.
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


func assemble(slot: int, muzzle: Vector3) -> void:
	_slot = slot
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
		_flash.basis = Basis(Vector3.FORWARD, player.shots * 2.4) * Basis(Vector3.RIGHT, -PI * 0.5)
	_last_shots = player.shots
	_life = player.life_start
	_reload_time = maxf(0, float(player.reload_end - tick) / Engine.physics_ticks_per_second) if player.is_alive() else 0.0


func advance(delta: float) -> void:
	if _slot < 0:
		return
	var t := clampf(1.0 - _reload_time / _duration, 0.0, 1.0)
	# Roll the weapon, reach for the magazine, extract, insert and charge.
	tilt = smoothstep(0, 0.21, t) - smoothstep(0.78, 1, t)
	var reach := smoothstep(0.05, 0.24, t) - smoothstep(0.68, 0.88, t)
	var drop := smoothstep(0.25, 0.43, t) - smoothstep(0.52, 0.68, t)
	var rack := smoothstep(0.74, 0.81, t) - smoothstep(0.81, 0.87, t)
	var pistol := _slot == WeaponDefinition.Slot.SIDEARM
	var withdraw := Vector3(-0.035, -0.29, 0.075) if pistol else Vector3(-0.06, -0.34, 0.09)
	magazine.position = withdraw * drop
	magazine.rotation.x = drop * 0.19
	var grip := Vector3(-0.006, -0.066, 0.016) if pistol else Vector3(-0.016, -0.085, 0.16)
	hand_offset = grip * reach + magazine.position
	_flash.visible = _shot_age < 0.036
	kick = _amplitude * exp(-16 * _shot_age) * cos(19 * _shot_age) if _shot_age < 0.45 else 0.0
	var cycle := sin(PI * minf(_shot_age / 0.094, 1))
	action.position.z = (0.036 if pistol else 0.049) * maxf(cycle, rack)
	_shot_age += delta
	_reload_time = maxf(0, _reload_time - delta)

