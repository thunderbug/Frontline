extends SubViewportContainer

const Parts := preload("res://scripts/art/model_parts.gd")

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
	var faction := CombatMatch.FACTIONS[_appearance.x]
	var coat := Parts.textured(faction.uniform_color.lightened(0.055), Vector3.ONE * 4)
	var skin := Parts.material(faction.complexions[_appearance.y])
	var cuff := Parts.textured(Color("#78553d"), Vector3.ONE * 3, 0.53, "hide")
	_arm(_arms, Vector3(0.23, -0.19, 0.24), Vector3(0.029, -0.003, 0.048), coat, cuff, skin)
	var grip := Vector3(-0.039, -0.018, 0.001) if pistol else Vector3(-0.025, 0.021, -0.30)
	_arm(_support, Vector3(-0.52, -0.22, 0.19), grip, coat, cuff, skin)


func _arm(parent: Node3D, elbow: Vector3, hand: Vector3, coat: Material,
		cuff: Material, skin: Material) -> void:
	var length := elbow.distance_to(hand)
	var sleeve := Parts.profile(parent, hand, [
		Vector3(0.046, 0.048, 0.044), Vector3(0.053, 0.09, 0.053),
		Vector3(0.066, 0.105, 0.061), Vector3(0.062, 0.124, 0.058),
		Vector3(0.072, 0.155, 0.064), Vector3(0.068, 0.176, 0.061),
		Vector3(0.079, length * 0.8, 0.074), Vector3(0.073, length, 0.07)
	], coat)
	sleeve.quaternion = Quaternion(Vector3.UP, (elbow - hand).normalized())
	Parts.rod(sleeve, Vector3.UP * 0.048, Vector3.UP * 0.091, 0.055, cuff)
	Parts.rod(sleeve, Vector3.UP * 0.079, Vector3.UP * 0.088, 0.057, Parts.material(Color("#302820")))
	var side := signf(hand.x)
	var palm := Parts.part(parent, preload("res://resources/art/glove.res"), hand, cuff)
	palm.rotation = Vector3(-1.25, side * 0.42, side * 0.23)
	var strap := Parts.material(Color("#36291f"), 0.57)
	Parts.rod(sleeve, Vector3.UP * 0.049, Vector3.UP * 0.055, 0.057, strap)
	# Stagger the knuckles around the stock and wrap the thumb over the palm.
	for i in 4:
		var offset := Vector3(side * 0.022, 0.025 - i * 0.02, -0.042)
		if side < 0:
			offset = Vector3(-0.006, -0.004, -0.049 + i * 0.025)
		var knuckle := hand + offset
		var finger := Vector3(0.029, 0.026, 0.065) if side > 0 else Vector3(0.098, 0.043, 0.026)
		Parts.oval(parent, knuckle, finger, cuff)
		Parts.oval(parent, knuckle + Vector3(-side * 0.037, 0, -0.018), Vector3(0.039, 0.023, 0.025), skin)
	if side > 0:
		var root := hand + Vector3(0.004, 0.002, 0.021)
		var tip := hand + Vector3(-0.061, 0.034, -0.026)
		Parts.oval(parent, root, Vector3(0.068, 0.056, 0.063), cuff)
		Parts.rod(parent, root, root.lerp(tip, 0.88), 0.019, cuff)
		Parts.oval(parent, tip, Vector3(0.035, 0.031, 0.054), skin).rotation.y = 0.26
	else:
		var thumb := hand + Vector3(-0.019, 0.04, 0.005)
		Parts.oval(parent, thumb, Vector3(0.04, 0.037, 0.096), cuff).rotation.x = 0.28
		Parts.oval(parent, thumb + Vector3(0, 0.011, -0.043), Vector3(0.033, 0.028, 0.043), skin).rotation.x = 0.24


func _process(delta: float) -> void:
	if not visible or not is_instance_valid(_view):
		return
	var velocity := _view.body.velocity
	var speed := Vector2(velocity.x, velocity.z).length() if _view.body.is_grounded() else 0.0
	_stride = move_toward(_stride, minf(speed / 5.0, 1.0), delta * 6)
	_phase = fmod(_phase + delta * TAU * minf(2.85, speed / 1.35), TAU)
	_draw_amount = move_toward(_draw_amount, 0.0, delta * 4)
	_gun.advance(delta)
	var lower := _draw_amount * _draw_amount
	var tilt := _gun.tilt
	var kick := _gun.kick
	var step := sin(_phase)
	var footfall := absf(cos(_phase))
	_rig.position = Vector3(0.18 + step * _stride * 0.017 - 0.061 * tilt,
			-0.218 - lower * 0.17 + (footfall - 0.64) * _stride * 0.025 + tilt * 0.042,
			-0.48 + kick * 0.052 + _stride * 0.009 * sin(2 * _phase))
	_rig.rotation = Vector3(0.026 + kick * 0.105 - lower * 0.32 + tilt * 0.2,
			0.14 + tilt * 0.43 + step * _stride * 0.019, -tilt * 0.78 - step * _stride * 0.038 - kick * 0.022)
	_support.position = _gun.hand_offset
