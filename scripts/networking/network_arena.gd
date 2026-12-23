extends Node3D

var show_geometry: bool = false


func _ready() -> void:
	_add_block(Vector3(0, -0.5, 0), Vector3(30, 1, 36), Color(0.27, 0.33, 0.38))
	for side in [-1, 1]:
		_add_block(Vector3(side * 14.75, 1.8, 0), Vector3(0.5, 3.6, 36), Color(0.43, 0.51, 0.60))
		_add_block(Vector3(0, 1.8, side * 17.75), Vector3(29, 3.6, 0.5), Color(0.43, 0.51, 0.60))
		_add_block(Vector3(side * 8, 0.8, -3), Vector3(4, 1.6, 2), Color(0.52, 0.39, 0.25))
	if show_geometry:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-62, -25, 0)
		add_child(sun)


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
		mesh.material = material
		var visual := MeshInstance3D.new()
		visual.mesh = mesh
		block.add_child(visual)
	add_child(block)
	return block
