extends Resource
class_name MapDefinition

@export var map_id: String = ""
@export var display_name: String = ""
@export_multiline var mission_text: String = ""
@export var rules: ObjectiveRules
@export var spawn_positions: PackedVector3Array = PackedVector3Array()
@export var build_point: Vector3 = Vector3(0, 0.75, 4.55)
@export var arm_point: Vector3 = Vector3(0, 0.85, -13.1)
@export var fall_y: float = -2.0


func spawn_for(index: int) -> Vector3:
	if spawn_positions.is_empty():
		return CombatMatch.spawn_for(index)
	return spawn_positions[index % spawn_positions.size()]
