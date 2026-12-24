extends Node3D

var show_geometry: bool = false

const FLOOR := Color("#35454a")
const CONCRETE := Color("#667477")
const CONCRETE_DARK := Color("#424f51")
const STEEL := Color("#405257")
const PAINT := Color("#7d8b7b")
const WOOD := Color("#72553a")
const WARNING := Color("#d19a3a")


func _ready() -> void:
	_add_block(Vector3(0, -0.5, 0), Vector3(30, 1, 36), FLOOR)
	for side in [-1, 1]:
		_add_block(Vector3(side * 14.75, 1.8, 0), Vector3(0.5, 3.6, 36), CONCRETE)
		_add_block(Vector3(0, 1.8, side * 17.75), Vector3(29, 3.6, 0.5), CONCRETE)
		_add_block(Vector3(side * 14.42, 2.95, 0), Vector3(0.16, 0.22, 35.2), PAINT)
		_add_block(Vector3(0, 2.95, side * 17.42), Vector3(28.2, 0.22, 0.16), PAINT)
		_add_block(Vector3(side * 8, 0.8, -3), Vector3(4, 1.6, 2), WOOD)
		_add_block(Vector3(side * 8, 1.72, -3), Vector3(4.1, 0.12, 2.1), STEEL)
		_add_block(Vector3(side * 8, 0.8, 8), Vector3(2.4, 1.6, 1.2), CONCRETE_DARK)
		_add_block(Vector3(side * 8, 1.7, 8), Vector3(2.55, 0.12, 1.3), PAINT)
	for z in [-11.0, -6.0, 4.0, 9.0]:
		for side in [-1, 1]:
			_add_block(Vector3(side * 5.8, 0.45, z), Vector3(2.2, 0.9, 1.15), WOOD)
			_add_block(Vector3(side * 5.8, 0.98, z), Vector3(2.3, 0.08, 1.25), STEEL)
	if show_geometry:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-58, -32, 0)
		sun.light_energy = 1.05
		sun.shadow_enabled = true
		sun.directional_shadow_max_distance = 48.0
		add_child(sun)
		var world := WorldEnvironment.new()
		var environment := Environment.new()
		environment.background_mode = Environment.BG_COLOR
		environment.background_color = Color("#637681")
		environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		environment.ambient_light_color = Color("#b9c9c4")
		environment.ambient_light_energy = 0.7
		environment.fog_enabled = true
		environment.fog_light_color = Color("#84969a")
		environment.fog_light_energy = 0.35
		environment.fog_density = 0.006
		world.environment = environment
		add_child(world)


func _add_block(center: Vector3, size: Vector3, color: Color) -> StaticBody3D:
	var block := StaticBody3D.new()
	block.position = center
	var box := BoxShape3D.new()
	box.size = size
	var collider := CollisionShape3D.new()
	collider.shape = box
	block.add_child(collider)
	if show_geometry:
		var mesh := BoxMesh.new()
		mesh.size = size
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.82
		material.metallic = 0.08 if color != STEEL else 0.45
		mesh.material = material
		var visual := MeshInstance3D.new()
		visual.mesh = mesh
		block.add_child(visual)
	add_child(block)
	return block


func _add_visual_box(center: Vector3, size: Vector3, color: Color, parent: Node = null) -> MeshInstance3D:
	if not show_geometry:
		return null
	var visual := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.76
	material.metallic = 0.1 if color != STEEL else 0.5
	mesh.material = material
	visual.mesh = mesh
	visual.position = center
	(parent if parent != null else self).add_child(visual)
	return visual
