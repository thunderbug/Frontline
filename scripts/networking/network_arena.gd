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
	_add_block(Vector3(0, -0.5, 0), Vector3(30, 1, 36), FLOOR, "concrete")
	for side in [-1, 1]:
		_add_block(Vector3(side * 14.75, 1.8, 0), Vector3(0.5, 3.6, 36), CONCRETE, "concrete")
		_add_block(Vector3(0, 1.8, side * 17.75), Vector3(29, 3.6, 0.5), CONCRETE, "concrete")
		_add_block(Vector3(side * 14.42, 2.95, 0), Vector3(0.16, 0.22, 35.2), PAINT, "metal_plates")
		_add_block(Vector3(0, 2.95, side * 17.42), Vector3(28.2, 0.22, 0.16), PAINT, "metal_plates")
		_add_block(Vector3(side * 8, 0.8, -3), Vector3(4, 1.6, 2), WOOD, "wood")
		_add_block(Vector3(side * 8, 1.72, -3), Vector3(4.1, 0.12, 2.1), STEEL, "metal_plates")
		_add_block(Vector3(side * 8, 0.8, 8), Vector3(2.4, 1.6, 1.2), CONCRETE_DARK, "concrete")
		_add_block(Vector3(side * 8, 1.7, 8), Vector3(2.55, 0.12, 1.3), PAINT, "metal_plates")
	for z in [-11.0, -6.0, 4.0, 9.0]:
		for side in [-1, 1]:
			_add_block(Vector3(side * 5.8, 0.45, z), Vector3(2.2, 0.9, 1.15), WOOD, "wood")
			_add_block(Vector3(side * 5.8, 0.98, z), Vector3(2.3, 0.08, 1.25), STEEL, "metal_plates")
	if show_geometry:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-58, -32, 0)
		sun.light_energy = 0.92
		sun.shadow_enabled = true
		sun.directional_shadow_max_distance = 56.0
		add_child(sun)
		var world := WorldEnvironment.new()
		var environment := Environment.new()
		environment.background_mode = Environment.BG_COLOR
		environment.background_color = Color("#53646b")
		environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		environment.ambient_light_color = Color("#aebdb7")
		environment.ambient_light_energy = 0.62
		environment.fog_enabled = true
		environment.fog_light_color = Color("#77898d")
		environment.fog_light_energy = 0.28
		environment.fog_density = 0.0045
		world.environment = environment
		add_child(world)


func _add_block(center: Vector3, size: Vector3, color: Color, surface: String = "") -> StaticBody3D:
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
		var material := _world_material(color, surface)
		mesh.material = material
		var visual := MeshInstance3D.new()
		visual.mesh = mesh
		block.add_child(visual)
	add_child(block)
	return block


func _add_visual_box(center: Vector3, size: Vector3, color: Color, parent: Node = null,
		surface: String = "", collides: bool = false) -> MeshInstance3D:
	var target: Node = parent if parent != null else self
	var solid: StaticBody3D
	if collides:
		solid = StaticBody3D.new()
		solid.name = "SolidMapProp"
		solid.position = center
		solid.collision_layer = CombatMatch.WORLD_LAYER
		var collider := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		collider.shape = box
		solid.add_child(collider)
		target.add_child(solid)
	if not show_geometry:
		return null
	var visual := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := _world_material(color, surface)
	mesh.material = material
	visual.mesh = mesh
	if solid != null:
		visual.position = Vector3.ZERO
		solid.add_child(visual)
	else:
		visual.position = center
		target.add_child(visual)
	return visual


func _world_material(color: Color, surface: String) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.82
	material.metallic = 0.08 if color != STEEL else 0.45
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if surface.is_empty():
		return material
	var root := "res://resources/art/maps/"
	match surface:
		"concrete":
			_apply_surface(material, root + "map_concrete_diff.jpg", root + "map_concrete_nor_gl.jpg",
				root + "map_concrete_rough.jpg", "", 1.25, 0.36, 0.0)
		"factory_brick":
			_apply_surface(material, root + "map_factory_brick_diff.jpg", root + "map_factory_brick_nor_gl.jpg",
				root + "map_factory_brick_rough.jpg", "", 1.0, 0.42, 0.0)
		"brick_wall":
			_apply_surface(material, root + "map_brick_wall_diff.jpg", root + "map_brick_wall_nor_gl.jpg",
				root + "map_brick_wall_rough.jpg", "", 1.0, 0.42, 0.0)
		"metal_plates":
			_apply_surface(material, root + "map_metal_plates_color.jpg", root + "map_metal_plates_normal.jpg",
				root + "map_metal_plates_roughness.jpg", root + "map_metal_plates_metalness.jpg", 1.8, 0.28, 0.72)
		"wood":
			_apply_surface(material, "res://resources/art/wood_Diffuse.jpg", "res://resources/art/wood_nor_gl.jpg",
				"res://resources/art/wood_Rough.jpg", "", 1.7, 0.42, 0.0)
	return material


func _apply_surface(material: StandardMaterial3D, albedo_path: String, normal_path: String,
		roughness_path: String, metalness_path: String, tile: float, normal_strength: float,
		metallic: float) -> void:
	material.albedo_texture = load(albedo_path)
	material.normal_enabled = true
	material.normal_texture = load(normal_path)
	material.normal_scale = normal_strength
	material.roughness_texture = load(roughness_path)
	material.metallic = metallic
	if not metalness_path.is_empty():
		material.metallic_texture = load(metalness_path)
	material.uv1_triplanar = true
	material.uv1_scale = Vector3.ONE * tile
