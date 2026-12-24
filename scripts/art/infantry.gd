extends Skeleton3D
## Flat skin palette. The existing IK solver supplies body-local joint targets.
const MODEL := preload("res://resources/art/infantry.res")
const ALBEDO := preload("res://resources/art/uniform.jpg")
const NORMAL := preload("res://resources/art/uniform_normal.jpg")

func configure(team: int, role: int) -> void:
	var skin := Skin.new()
	for bone in ["Torso", "Head", "ArmL", "ForearmL", "HandL", "ArmR", "ForearmR",
			"HandR", "ThighL", "ShinL", "BootL", "ThighR", "ShinR", "BootR"]:
		var id := add_bone(bone)
		skin.add_bind(id, Transform3D.IDENTITY)
	var body := MeshInstance3D.new()
	body.mesh = MODEL if team == 0 else preload("res://resources/art/iron_infantry.res")
	body.material_override = uniform_material(team,role)
	body.custom_aabb = AABB(Vector3(-0.75,-0.5,-1.1), Vector3(1.5,2.5,1.9))
	body.skin = skin
	body.skeleton = NodePath("..")
	add_child(body)
	var head := Transform3D.IDENTITY
	head.basis = Basis(Vector3.UP, 0.02 * (role - 2))
	head.origin = Vector3(0,0,-0.012)
	set_bone_pose(1,head)
	if team == 1:
		_steel_helmet()


func _steel_helmet() -> void:
	const Parts := preload("res://scripts/art/model_parts.gd")
	var mount := BoneAttachment3D.new()
	add_child(mount)
	mount.bone_name = "Head"
	var steel := Parts.textured(Color("#424940"), Vector3.ONE*5, 0.52, "hide")
	Parts.profile(mount, Vector3(0,1.594,-0.041), [
		Vector3(0.132,0,0.167), Vector3(0.138,0.003,0.172),
		Vector3(0.138,0.007,0.172), Vector3(0.134,0.01,0.169),
		Vector3(0.119,0.052,0.144), Vector3(0.116,0.069,0.14),
		Vector3(0.114,0.106,0.137), Vector3(0.105,0.136,0.126),
		Vector3(0.086,0.157,0.106), Vector3(0.06,0.17,0.075),
		Vector3(0.026,0.176,0.034), Vector3(0.008,0.177,0.009)
	],steel,0.084)
	var hide_mat := Parts.material(Color("#362920"),0.66)
	for side in [-1,1]:
		Parts.oval(mount,Vector3(side*0.115,1.66,-0.04),Vector3(0.01,0.013,0.013),steel)
		Parts.rod(mount,Vector3(side*0.09,1.61,-0.065),Vector3(side*0.048,1.497,-0.102),0.007,hide_mat)


static func uniform_material(team: int, role: int) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/art/infantry.gdshader")
	mat.set_shader_parameter("fabric", ALBEDO if team == 0 else preload("res://resources/art/iron_uniform.jpg"))
	mat.set_shader_parameter("detail", NORMAL if team == 0 else preload("res://resources/art/iron_uniform_normal.jpg"))
	mat.set_shader_parameter("team", float(team))
	mat.set_shader_parameter("stripe", CombatMatch.FACTIONS[team].marker_color)
	mat.set_shader_parameter("skin_tone", CombatMatch.FACTIONS[team].complexions[role])
	return mat


func arm(i: int, shoulder: Vector3, elbow: Vector3, grip: Vector3, gun: Basis) -> void:
	var s := -1.0 if i == 0 else 1.0
	var a := Vector3(s * 0.177,1.374,0.021)
	var b := Vector3(s * 0.244,1.119,0.043)
	var c := Vector3(s * 0.279,0.868,-0.031)
	var wrist := grip + gun * Vector3(s * 0.03,-0.017,0.048)
	var id := 2 + i * 3
	_fit(id,a,b,shoulder,elbow)
	_fit(id+1,b,c,elbow,wrist)
	_fit(id+2,c,c+Vector3(0,-0.085,-0.025),wrist,grip+gun*Vector3(0,0.023,-0.034))


func leg(i: int, hip: Vector3, knee: Vector3, ankle: Vector3, foot: Basis) -> void:
	var s := -1.0 if i == 0 else 1.0
	var a := Vector3(s*0.095,0.846,0)
	var b := Vector3(s*0.109,0.468,0)
	var c := Vector3(s*0.133,0.106,0.026)
	var id := 8 + i * 3
	_fit(id,a,b,hip,knee)
	_fit(id+1,b,c,knee,ankle)
	set_bone_pose(id+2,Transform3D(foot, ankle-foot*c))


func _fit(id: int, a: Vector3, b: Vector3, start: Vector3, end: Vector3) -> void:
	var axis := (b-a).normalized()
	var basis_fit := Basis(Quaternion(axis, (end-start).normalized()))
	var stretch := start.distance_to(end)/a.distance_to(b) - 1.0
	var along := basis_fit * axis * stretch
	basis_fit.x += along * axis.x
	basis_fit.y += along * axis.y
	basis_fit.z += along * axis.z
	set_bone_pose(id, Transform3D(basis_fit, start-basis_fit*a))

