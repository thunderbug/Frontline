extends Node3D
class_name FactionCharacter

var _team: int = -1
var _role: int = -1
var _left_leg: Node3D
var _right_leg: Node3D
var _stride: float = 0.0


func configure(team: int, role: int) -> void:
	if team == _team and role == _role:
		return
	_team = team
	_role = role
	for child in get_children():
		child.free()

	var faction := CombatMatch.FACTIONS[team]
	var coat := _cloth(faction.uniform_color)
	var steel := _cloth(faction.helmet_color)
	var stripe := _cloth(faction.marker_color)
	var leather := _cloth(Color("#3a3027"))
	var canvas := _cloth(Color("#a2916b"))
	var skin := _cloth(faction.complexions[role])
	var coat_length := 0.58 if team == 0 else 0.65
	var coat_width := 0.46 if role == ClassDefinition.Role.SOLDIER else 0.39
	_box(self, Vector3(coat_width, coat_length, 0.25), Vector3(0, 1.12, 0), coat)
	_box(self, Vector3(coat_width + 0.02, 0.07, 0.27), Vector3(0, 0.98, 0), leather)
	_box(self, Vector3(0.13, 0.49, 0.16), Vector3(-0.25, 1.12, 0), coat)
	_box(self, Vector3(0.13, 0.49, 0.16), Vector3(0.25, 1.12, 0), coat)
	_box(self, Vector3(0.14, 0.075, 0.17), Vector3(-0.25, 1.28, 0), stripe)
	_box(self, Vector3(0.14, 0.075, 0.17), Vector3(0.25, 1.28, 0), stripe)
	_left_leg = _leg(-0.105, coat, leather)
	_right_leg = _leg(0.105, coat, leather)

	var head := SphereMesh.new()
	head.radius = 0.115
	head.height = 0.29
	head.radial_segments = 12
	head.rings = 6
	_attach(self, head, Vector3(0, 1.55, 0), skin)
	var helmet := CylinderMesh.new()
	helmet.radial_segments = 12
	helmet.height = 0.14 if team == 0 else 0.18
	helmet.bottom_radius = 0.166 if team == 0 else 0.147
	helmet.top_radius = 0.11 if team == 0 else 0.123
	_attach(self, helmet, Vector3(0, 1.70, 0), steel)

	match role:
		ClassDefinition.Role.SOLDIER:
			_box(self, Vector3(0.37, 0.19, 0.12), Vector3(0, 1.10, -0.16), leather)
		ClassDefinition.Role.MEDIC:
			_box(self, Vector3(0.27, 0.23, 0.12), Vector3(-0.16, 1.00, -0.16), canvas)
			_box(self, Vector3(0.12, 0.06, 0.014), Vector3(-0.16, 1.00, -0.225), stripe)
		ClassDefinition.Role.ENGINEER:
			_box(self, Vector3(0.19, 0.25, 0.22), Vector3(0.27, 0.84, 0), canvas)
			_box(self, Vector3(0.10, 0.35, 0.12), Vector3(-0.24, 1.25, 0.13), steel)
		ClassDefinition.Role.SUPPORT:
			_box(self, Vector3(0.32, 0.41, 0.19), Vector3(0, 1.19, 0.21), canvas)
			_box(self, Vector3(0.025, 0.24, 0.025), Vector3(0.11, 1.48, 0.21), steel)
		ClassDefinition.Role.SCOUT:
			_box(self, Vector3(0.26, 0.105, 0.29), Vector3(0, 1.40, 0), canvas)
			for side in [-1.0, 1.0]:
				_box(self, Vector3(0.055, 0.09, 0.08), Vector3(side * 0.035, 1.23, -0.16), steel)


func update_pose(crouched: bool, alive: bool, speed: float, delta: float) -> void:
	rotation.x = 0.0 if alive else -PI * 0.5
	position.y = 0.0 if alive else 0.30
	scale.y = PlayerMovement.CROUCH_HEIGHT / PlayerMovement.STANDING_HEIGHT if crouched and alive else 1.0
	_stride = fmod(_stride + speed * delta * 3.2, TAU)
	var swing := sin(_stride) * minf(speed * 0.07, 0.48) if alive else 0.0
	_left_leg.rotation.x = swing
	_right_leg.rotation.x = -swing


func _leg(x: float, trousers: StandardMaterial3D, boot: StandardMaterial3D) -> Node3D:
	var hip := Node3D.new()
	hip.position = Vector3(x, 0.84, 0)
	add_child(hip)
	_box(hip, Vector3(0.16, 0.61, 0.17), Vector3(0, -0.30, 0), trousers)
	_box(hip, Vector3(0.16, 0.23, 0.26), Vector3(0, -0.725, -0.04), boot)
	return hip


func _box(parent: Node3D, size: Vector3, at: Vector3, material: StandardMaterial3D) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_attach(parent, mesh, at, material)


func _attach(parent: Node3D, mesh: Mesh, at: Vector3, material: StandardMaterial3D) -> void:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	part.position = at
	parent.add_child(part)


func _cloth(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.92
	return material
