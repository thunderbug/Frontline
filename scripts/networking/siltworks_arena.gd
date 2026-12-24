extends "res://scripts/networking/network_arena.gd"
class_name SiltworksArena

const DECK := Color(0.35, 0.39, 0.39)
const STONE := Color(0.48, 0.52, 0.54)
const GOLD := Color(0.93, 0.69, 0.22)
const FILL := Color(0.14, 0.32, 0.38)
const SW_PAINT := Color(0.26, 0.38, 0.38)
const SW_WOOD := Color(0.34, 0.24, 0.16)
const SW_WARNING := Color(0.83, 0.47, 0.16)
const FALL_Y: float = -2.0

var _bridge: StaticBody3D
var _target: StaticBody3D
var _target_light: MeshInstance3D
var _bridge_segments: Array[MeshInstance3D] = []
var _relay_detail: Node3D
var _charge: MeshInstance3D
var _alarm_light: MeshInstance3D
var _objective: int = -1


func _ready() -> void:
	# Two raised yards and two routes around a channel deeper than a normal jump.
	for side in [-1, 1]:
		_add_block(Vector3(0, -0.5, side * 14), Vector3(34, 1, 20), DECK, "concrete")
		_add_block(Vector3(0, 2, side * 24), Vector3(34, 4, 0.5), STONE, "factory_brick")
		_add_block(Vector3(side * 17, 0, 0), Vector3(0.5, 8, 48), STONE, "concrete")
		_add_block(Vector3(side * 13, -0.45, 0), Vector3(3.6, 0.9, 8.3), STEEL, "metal_plates")
		_add_block(Vector3(side * 14.5, 0.65, 0), Vector3(0.4, 1.3, 8.3), STONE, "concrete")
		_add_block(Vector3(side * 7.7, 1.1, side * 7), Vector3(5, 2.2, 1.4), STEEL, "metal_plates")
		_add_block(Vector3(-side * 8, 1.1, side * 13), Vector3(1.2, 2.2, 5), STEEL, "metal_plates")
		_add_block(Vector3(side * 4.8, 1.3, side * 17), Vector3(4.6, 2.6, 1.1), STONE, "brick_wall")
		_add_block(Vector3(0, 1.45, side * 19.2), Vector3(16, 2.9, 0.65), STONE, "concrete")
		_add_block(Vector3(-side * 10.8, 0.65, side * 18), Vector3(3, 1.3, 1.6), STEEL, "metal_plates")
	_add_block(Vector3(0, -3.4, 0), Vector3(34, 1, 8), FILL, "concrete")
	_bridge = _add_block(Vector3(0, -0.23, 0), Vector3(3.5, 0.46, 8.3), GOLD, "metal_plates")
	_target = _add_block(Vector3(0, 1.2, -14.35), Vector3(2.4, 2.4, 1.4), STEEL, "metal_plates")
	_add_siltworks_detail()
	if show_geometry:
		_add_marker(ObjectiveRound.BUILD_POINT, "BRIDGE CONTROL", GOLD)
		_target_light = _add_marker(ObjectiveRound.ARM_POINT, "RELAY CORE", GOLD)
		var attackers := CombatMatch.FACTIONS[0]
		var defenders := CombatMatch.FACTIONS[1]
		_add_label(Vector3(0, 3.2, 23.65), "%s  /  ATTACK" % attackers.display_name.to_upper(), attackers.marker_color)
		_add_label(Vector3(0, 3.2, -23.65), "%s  /  DEFEND" % defenders.display_name.to_upper(), defenders.marker_color)
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-58, -35, 0)
		sun.light_energy = 0.9
		sun.shadow_enabled = true
		sun.directional_shadow_max_distance = 52.0
		add_child(sun)
		var world := WorldEnvironment.new()
		var environment := Environment.new()
		environment.background_mode = Environment.BG_COLOR
		environment.background_color = Color(0.34, 0.43, 0.48)
		environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		environment.ambient_light_color = Color(0.69, 0.77, 0.78)
		environment.ambient_light_energy = 0.58
		environment.fog_enabled = true
		environment.fog_light_color = Color(0.42, 0.51, 0.54)
		environment.fog_light_energy = 0.24
		environment.fog_density = 0.0035
		world.environment = environment
		add_child(world)
	update_objective(ObjectiveRound.Objective.BRIDGE, 0, 1)


static func spawn_for(index: int) -> Vector3:
	var spawn := CombatMatch.spawn_for(index)
	spawn.z = 21.3 if index % 2 == 0 else -21.3
	return spawn


func update_objective(state: int, progress: int = 0, needed: int = 1) -> void:
	var state_changed := _objective != state
	if state_changed:
		_objective = state
	_update_objective_presentation(state, progress, needed, state_changed)


func _update_objective_presentation(state: int, progress: int, needed: int, state_changed: bool) -> void:
	var bridge_ready := state != ObjectiveRound.Objective.BRIDGE
	if state_changed:
		_bridge.get_child(0).set_deferred("disabled", not bridge_ready)
		_bridge.visible = bridge_ready
	var ratio := clampf(float(progress) / float(maxi(1, needed)), 0.0, 1.0)
	for index in _bridge_segments.size():
		_bridge_segments[index].visible = bridge_ready or ratio >= float(index + 1) / _bridge_segments.size()
	var destroyed := state == ObjectiveRound.Objective.DESTROYED
	if state_changed:
		_target.get_child(0).set_deferred("disabled", destroyed)
		_target.visible = not destroyed
		if _relay_detail != null:
			_relay_detail.visible = not destroyed
		if _charge != null:
			_charge.visible = state == ObjectiveRound.Objective.ARMED
		if _alarm_light != null:
			_alarm_light.visible = state == ObjectiveRound.Objective.ARMED
	if _target_light != null:
		_target_light.visible = not destroyed
		var light_color := Color.ORANGE_RED if state == ObjectiveRound.Objective.ARMED else GOLD
		_target_light.material_override.albedo_color = light_color
		_target_light.material_override.emission = light_color


func _add_siltworks_detail() -> void:
	# Structural collision stays simple for the dedicated server. These visual pieces
	# are created only for graphical clients.
	var bridge_frame := Node3D.new()
	bridge_frame.name = "BridgeConstructionFrame"
	add_child(bridge_frame)
	for side in [-1, 1]:
		_add_visual_box(Vector3(side * 1.56, 0.76, 0), Vector3(0.18, 1.52, 8.5), STEEL, bridge_frame, "metal_plates", true)
		_add_visual_box(Vector3(side * 1.38, 0.08, 0), Vector3(0.12, 0.16, 8.5), SW_PAINT, bridge_frame)
	for z in [-3.6, -1.2, 1.2, 3.6]:
		if show_geometry:
			_bridge_segments.append(_add_visual_box(Vector3(0, 0.08, z), Vector3(3.35, 0.22, 1.35), GOLD, bridge_frame))
		_add_visual_box(Vector3(0, 0.25, z), Vector3(3.0, 0.10, 0.10), SW_WARNING, bridge_frame)
	for side in [-1, 1]:
		_add_visual_box(Vector3(side * 2.15, 0.6, 0), Vector3(0.38, 1.2, 1.0), STONE)
		_add_visual_box(Vector3(side * 2.15, 1.25, 0), Vector3(0.48, 0.08, 1.1), SW_WARNING)

	_relay_detail = Node3D.new()
	_relay_detail.name = "RelayPresentation"
	add_child(_relay_detail)
	_add_visual_box(Vector3(0, 1.35, -13.6), Vector3(1.35, 0.72, 0.34), STEEL, _relay_detail, "metal_plates", true)
	_add_visual_box(Vector3(0, 1.74, -13.72), Vector3(0.92, 0.08, 0.08), GOLD, _relay_detail)
	_add_visual_box(Vector3(-1.6, 0.5, -14.35), Vector3(0.55, 1.0, 1.5), STONE, _relay_detail, "concrete", true)
	_add_visual_box(Vector3(1.6, 0.5, -14.35), Vector3(0.55, 1.0, 1.5), STONE, _relay_detail, "concrete", true)
	_add_visual_box(Vector3(0, 2.55, -15.1), Vector3(5.5, 0.18, 0.32), SW_PAINT, _relay_detail)
	_charge = _add_visual_box(Vector3(0, 1.78, -13.32), Vector3(0.42, 0.55, 0.22), SW_WARNING, _relay_detail)
	_alarm_light = _add_visual_box(Vector3(0, 2.12, -13.12), Vector3(0.18, 0.18, 0.18), GOLD, _relay_detail)

	# Original industrial dressing gives the approaches cover and a clear visual language.
	for z in [-9.0, -5.0, 7.0, 11.0]:
		for side in [-1, 1]:
			_add_block(Vector3(side * 8.7, 0.6, z), Vector3(2.6, 1.2, 1.0), SW_WOOD, "wood")
			_add_visual_box(Vector3(side * 8.7, 1.25, z), Vector3(2.72, 0.10, 1.12), STEEL, null, "metal_plates")
	for side in [-1, 1]:
		_add_block(Vector3(side * 11.4, 1.5, 4.0), Vector3(1.3, 3.0, 3.0), STONE, "concrete")
		_add_visual_box(Vector3(side * 11.4, 3.04, 4.0), Vector3(1.42, 0.12, 3.1), SW_PAINT)
	_add_visual_box(Vector3(0, -0.01, 4.55), Vector3(2.8, 0.04, 0.18), SW_WARNING)


func _add_marker(at: Vector3, title: String, color: Color) -> MeshInstance3D:
	var block := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.62, 0.95, 0.45)
	block.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 1.4
	block.material_override = material
	block.position = at
	add_child(block)
	_add_label(at + Vector3.UP * 0.92, title, color).reparent(block)
	return block


func _add_label(at: Vector3, title: String, color: Color) -> Label3D:
	var label := Label3D.new()
	label.text = title
	label.modulate = color
	label.font_size = 30
	label.pixel_size = 0.015
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = at
	add_child(label)
	return label
