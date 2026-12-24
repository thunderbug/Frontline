extends "res://scripts/networking/network_arena.gd"
class_name SiltworksArena

const DECK := Color(0.35, 0.39, 0.39)
const STONE := Color(0.48, 0.52, 0.54)
const STEEL := Color(0.30, 0.37, 0.41)
const GOLD := Color(0.93, 0.69, 0.22)
const FILL := Color(0.14, 0.32, 0.38)
const FALL_Y: float = -2.0

var _bridge: StaticBody3D
var _target: StaticBody3D
var _target_light: MeshInstance3D
var _objective: int = -1


func _ready() -> void:
	# Two raised yards and two routes around a channel deeper than a normal jump.
	for side in [-1, 1]:
		_add_block(Vector3(0, -0.5, side * 14), Vector3(34, 1, 20), DECK)
		_add_block(Vector3(0, 2, side * 24), Vector3(34, 4, 0.5), STONE)
		_add_block(Vector3(side * 17, 0, 0), Vector3(0.5, 8, 48), STONE)
		_add_block(Vector3(side * 13, -0.45, 0), Vector3(3.6, 0.9, 8.3), STEEL)
		_add_block(Vector3(side * 14.5, 0.65, 0), Vector3(0.4, 1.3, 8.3), STONE)
		_add_block(Vector3(side * 7.7, 1.1, side * 7), Vector3(5, 2.2, 1.4), STEEL)
		_add_block(Vector3(-side * 8, 1.1, side * 13), Vector3(1.2, 2.2, 5), STEEL)
		_add_block(Vector3(side * 4.8, 1.3, side * 17), Vector3(4.6, 2.6, 1.1), STONE)
		_add_block(Vector3(0, 1.45, side * 19.2), Vector3(16, 2.9, 0.65), STONE)
		_add_block(Vector3(-side * 10.8, 0.65, side * 18), Vector3(3, 1.3, 1.6), STEEL)
	_add_block(Vector3(0, -3.4, 0), Vector3(34, 1, 8), FILL)
	_bridge = _add_block(Vector3(0, -0.23, 0), Vector3(3.5, 0.46, 8.3), GOLD)
	_target = _add_block(Vector3(0, 1.2, -14.35), Vector3(2.4, 2.4, 1.4), STEEL)
	if show_geometry:
		_add_marker(ObjectiveRound.BUILD_POINT, "BRIDGE CONTROL", GOLD)
		_target_light = _add_marker(ObjectiveRound.ARM_POINT, "RELAY CORE", GOLD)
		var attackers := CombatMatch.FACTIONS[0]
		var defenders := CombatMatch.FACTIONS[1]
		_add_label(Vector3(0, 3.2, 23.65), "%s  /  ATTACK" % attackers.display_name.to_upper(), attackers.marker_color)
		_add_label(Vector3(0, 3.2, -23.65), "%s  /  DEFEND" % defenders.display_name.to_upper(), defenders.marker_color)
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-58, -35, 0)
		sun.light_energy = 0.95
		sun.shadow_enabled = true
		sun.directional_shadow_max_distance = 42.0
		add_child(sun)
		var world := WorldEnvironment.new()
		var environment := Environment.new()
		environment.background_mode = Environment.BG_COLOR
		environment.background_color = Color(0.42, 0.52, 0.58)
		environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		environment.ambient_light_color = Color(0.78, 0.84, 0.94)
		environment.ambient_light_energy = 0.65
		world.environment = environment
		add_child(world)
	update_objective(ObjectiveRound.Objective.BRIDGE)


static func spawn_for(index: int) -> Vector3:
	var spawn := CombatMatch.spawn_for(index)
	spawn.z = 21.3 if index % 2 == 0 else -21.3
	return spawn


func update_objective(state: int) -> void:
	if _objective == state:
		return
	_objective = state
	var bridge_ready := state != ObjectiveRound.Objective.BRIDGE
	_bridge.get_child(0).set_deferred("disabled", not bridge_ready)
	_bridge.visible = bridge_ready
	var destroyed := state == ObjectiveRound.Objective.DESTROYED
	_target.get_child(0).set_deferred("disabled", destroyed)
	_target.visible = not destroyed
	if _target_light != null:
		_target_light.visible = not destroyed
		_target_light.material_override.albedo_color = Color.ORANGE_RED if state == ObjectiveRound.Objective.ARMED else GOLD


func _add_marker(at: Vector3, title: String, color: Color) -> MeshInstance3D:
	var block := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.62, 0.95, 0.45)
	block.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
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
