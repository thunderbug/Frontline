extends SubViewportContainer

const Parts := preload("res://scripts/art/model_parts.gd")
const Capture := preload("res://scripts/art/capture.gd")

var _rig := Node3D.new()
var _gun := preload("res://scripts/art/weapon_motion.gd").new()
var _arms := Node3D.new()
var _support := Node3D.new()
var _view: LocalPlayer
var _appearance := Vector3i(-1, -1, -1)
var _draw_amount := 1.0
var _phase := 0.0
var _stride := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stretch = true
	# Separate depth buffer keeps the barrel visible next to walls.
	var viewport := SubViewport.new()
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport.gui_disable_input = true
	add_child(viewport)
	var camera := Camera3D.new()
	camera.fov = 68
	viewport.add_child(camera)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-45, -35, 0)
	viewport.add_child(light)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(25, 125, 0)
	fill.light_energy = 0.55
	viewport.add_child(fill)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-32, 155, 0)
	rim.light_color = Color("#d0e6ff")
	rim.light_energy = 0.75
	viewport.add_child(rim)
	viewport.msaa_3d = Viewport.MSAA_2X
	viewport.add_child(_rig)
	_rig.add_child(_gun)
	_rig.add_child(_arms)
	_rig.add_child(_support)
	hide()


func sync(player: CombatPlayer, tick: int, view: LocalPlayer) -> void:
	_view = view
	var slot := player.active_weapon
	var appearance := Vector3i(player.team, player.role, slot)
	if appearance != _appearance:
		_appearance = appearance
		FactionCharacter.build_weapon(_gun, slot, true)
		_build_arms(slot == WeaponDefinition.Slot.SIDEARM)
		_draw_amount = 1.0
	if not visible or not player.is_alive():
		_draw_amount = 1.0
	_gun.sync(player, tick)
	visible = player.is_alive()


func _build_arms(pistol: bool) -> void:
	for arm in [_arms, _support]:
		for part in arm.get_children():
			part.free()
	var uniform := preload("res://scripts/art/infantry.gd").uniform_material(_appearance.x, _appearance.y)
	var right := Parts.part(_arms, preload("res://resources/art/arm1.res") if _appearance.x == 0 else preload("res://resources/art/iron_arm1.res"), Vector3(0.033,-0.009,0.071), uniform)
	var grip := Vector3(-0.044,-0.035,0.025) if pistol else Vector3(-0.044,-0.017,-0.226)
	var left := Parts.part(_support, preload("res://resources/art/arm0.res") if _appearance.x == 0 else preload("res://resources/art/iron_arm0.res"), grip, uniform)
	right.quaternion = Quaternion(Vector3(-0.035,0.251,0.074).normalized(), Vector3(0.21,-0.14,0.24).normalized())
	left.quaternion = Quaternion(Vector3(0.035,0.251,0.074).normalized(), Vector3(-0.36,-0.19,0.38).normalized())
	var color := CombatMatch.FACTIONS[_appearance.x].uniform_color
	var wool := Parts.textured(color.lightened(0.06),Vector3.ONE * 3.2)
	_sleeve(left,Vector3(0.035,0.251,0.074),wool)
	_sleeve(right,Vector3(-0.035,0.251,0.074),wool)


func _sleeve(hand: Node3D, axis: Vector3, wool: Material) -> void:
	# Extend the cuff past the near plane without stretching the scanned wrist.
	var sleeve := Parts.profile(hand,Vector3.ZERO,[
		Vector3(0.045,0.021,0.042),Vector3(0.059,0.035,0.057),
		Vector3(0.061,0.052,0.059),Vector3(0.057,0.056,0.057),
		Vector3(0.066,0.075,0.063),Vector3(0.069,0.092,0.069),
		Vector3(0.067,0.105,0.065),Vector3(0.073,0.128,0.071),
		Vector3(0.072,0.142,0.07),Vector3(0.083,0.28,0.074),
		Vector3(0.08,0.39,0.077),Vector3(0.091,0.72,0.089)
	],wool)
	sleeve.quaternion = Quaternion(Vector3.UP,axis.normalized())


func _process(delta: float) -> void:
	if not visible or not is_instance_valid(_view):
		return
	var velocity := _view.body.velocity
	var speed := Vector2(velocity.x, velocity.z).length() if _view.body.is_grounded() else 0.0
	_stride = move_toward(_stride, minf(speed / 5.0, 1.0), delta * 6)
	_phase = fmod(_phase + delta * TAU * minf(2.85, speed / 1.35), TAU)
	_gun.audio.stride(_phase / TAU,speed)
	_draw_amount = move_toward(_draw_amount, 0.0, delta * 4)
	_gun.advance(delta)
	var lower := _draw_amount * _draw_amount
	var tilt := _gun.tilt
	var kick := _gun.kick
	var gait := Capture.sample(Capture.PELVIS, _phase / TAU, true)
	var step := gait.z * 9.0
	_rig.position = Vector3(0.18 + gait.x * _stride - 0.061 * tilt,
			-0.218 - lower * 0.17 + gait.y * _stride * 0.57 + tilt * 0.042,
			-0.48 + kick * 0.052 + _stride * 0.009 * sin(2 * _phase)) + _gun.hold * 0.47
	_rig.rotation = Vector3(0.026 + kick * 0.105 - lower * 0.32 + tilt * 0.2,
			0.14 + tilt * 0.43 + step * _stride * 0.019, -tilt * 0.78 - step * _stride * 0.038 - kick * 0.022)
	_support.position = _gun.hand_offset
