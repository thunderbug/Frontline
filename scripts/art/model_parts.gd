extends RefCounted
## Shared, metre-scale geometry for the world characters and view models.

static var _sphere: SphereMesh
static var _cylinder: CylinderMesh
const MAPS := {
	"wool": preload("res://resources/art/wool.res"),
	"walnut": preload("res://resources/art/walnut.res"),
	"steel": preload("res://resources/art/steel.res"),
	"hide": preload("res://resources/art/hide.res"),
}
static var _albedo := {}
static var _normal := {}


static func gun_metal() -> StandardMaterial3D:
	var mat := material(Color("#777f87"), 0.72, 0.54)
	mat.albedo_texture = preload("res://resources/art/metal_Diffuse.jpg")
	mat.normal_texture = preload("res://resources/art/metal_nor_gl.jpg")
	mat.roughness_texture = preload("res://resources/art/metal_Rough.jpg")
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3.ONE * 0.85
	mat.normal_enabled = true
	mat.normal_scale = 0.22
	return mat


static func gun_stock() -> StandardMaterial3D:
	var mat := material(Color("#ffdfbc"), 0.73)
	mat.albedo_texture = preload("res://resources/art/wood_Diffuse.jpg")
	mat.normal_texture = preload("res://resources/art/wood_nor_gl.jpg")
	mat.roughness_texture = preload("res://resources/art/wood_Rough.jpg")
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(1.7, 0.85, 1.7)
	mat.normal_enabled = true
	mat.normal_scale = 0.42
	return mat


static func material(color: Color, roughness := 0.88, metal := 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = metal
	return mat


static func textured(color: Color, frequency: Vector3, roughness := 0.85,
		surface := "wool", metal := 0.0) -> StandardMaterial3D:
	var mat := material(color, roughness, metal)
	if DisplayServer.get_name() == "headless":
		return mat
	if not _albedo.has(surface):
		var height: Image = MAPS[surface]
		var diffuse := height.duplicate() as Image
		diffuse.generate_mipmaps()
		_albedo[surface] = ImageTexture.create_from_image(diffuse)
		var normals := height.duplicate() as Image
		normals.bump_map_to_normal_map(1.0)
		normals.generate_mipmaps(true)
		_normal[surface] = ImageTexture.create_from_image(normals)
	mat.albedo_texture = _albedo[surface]
	mat.normal_enabled = true
	mat.normal_texture = _normal[surface]
	mat.normal_scale = 0.45 if surface == "wool" else 0.32
	mat.uv1_triplanar = true
	mat.uv1_scale = frequency
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return mat


static func part(parent: Node3D, mesh: Mesh, at: Vector3, mat: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.position = at
	parent.add_child(node)
	return node


static func oval(parent: Node3D, at: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	if _sphere == null:
		_sphere = SphereMesh.new()
		_sphere.radial_segments = 20
		_sphere.rings = 10
	var node := part(parent, _sphere, at, mat)
	node.scale = size
	return node


static func rod(parent: Node3D, a: Vector3, b: Vector3, radius: float, mat: Material) -> MeshInstance3D:
	if _cylinder == null:
		_cylinder = CylinderMesh.new()
		_cylinder.radial_segments = 24
		_cylinder.rings = 1
	var node := part(parent, _cylinder, (a + b) * 0.5, mat)
	node.quaternion = Quaternion(Vector3.UP, (b - a).normalized())
	node.scale = Vector3(radius * 2, a.distance_to(b) * 0.5, radius * 2)
	return node


## Each ring specifies X radius, height and Z radius, ordered from bottom to top.
static func profile(parent: Node3D, at: Vector3, rings: Array[Vector3], mat: Material, visor_lift := 0.0) -> MeshInstance3D:
	const SIDES := 24
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in rings.size():
		var ring := rings[row]
		for i in SIDES:
			var angle := TAU * i / SIDES
			var lift := visor_lift * smoothstep(0.24,0.87,-sin(angle)) * (1.0-smoothstep(0,0.11,ring.y))
			surface.add_vertex(Vector3(ring.x * cos(angle), ring.y + lift, ring.z * sin(angle)))
			if row > 0:
				var a := (row - 1) * SIDES + i
				var b := (row - 1) * SIDES + (i + 1) % SIDES
				for index in [a, b, a + SIDES, b, b + SIDES, a + SIDES]:
					surface.add_index(index)
	for i in range(1, SIDES - 1):
		var top := (rings.size() - 1) * SIDES
		for index in [0, i + 1, i, top, top + i, top + i + 1]:
			surface.add_index(index)
	surface.generate_normals()
	return part(parent, surface.commit(), at, mat)
