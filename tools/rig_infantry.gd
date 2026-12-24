extends SceneTree
# Bake the CC0 Mint WWII soldier into the Frontline rig. Pass a source GLB after --.
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var iron := args.size() == 2 and args[1] == "--iron"
	var prefix := "iron_" if iron else ""
	if not iron and args.size() != 1:
		printerr("Pass the Mint World War II Soldier GLB after --")
		quit(1)
		return
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var raw := FileAccess.get_file_as_bytes(OS.get_cmdline_user_args()[0])
	if doc.append_from_buffer(raw, "res://", state) != OK:
		quit(1)
		return
	var scene := doc.generate_scene(state)
	var source: Mesh = scene.get_child(0).mesh
	var arrays := source.surface_get_arrays(0)
	var positions: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var tangents: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT]
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var groups := PackedInt32Array()
	var masks := PackedColorArray()
	for i in positions.size():
		var v := (positions[i] + Vector3.UP * (0.9481 if iron else 0.954417)) * Vector3(-0.93, 0.93, -0.93)
		normals[i] *= Vector3(-1, 1, -1)
		if not tangents.is_empty():
			tangents[i * 4] *= -1
			tangents[i * 4 + 2] *= -1
		var x := absf(v.x)
		var y := v.y
		var side := 3 if v.x > 0 else 0
		var a := 0
		var b := 1
		var w := smoothstep(1.43, 1.53, y)
		var group := 0
		var threshold := 0.216 - 0.053 * smoothstep(1.02, 1.36, y)
		if iron:
			threshold = clampf(0.34 - (y-0.92)*0.43,0.16,0.36)
		var pack := iron and y < 1.28 and (v.z > 0.13 or v.z < -0.122 or (x < 0.28 and y < 1.074))
		if not pack and x > threshold and y > 0.676 and y < 1.47:
			if iron:
				v.x -= signf(v.x)*clampf((1.38-y)*0.25,0,0.121)
				v.y -= 0.036*(1-smoothstep(1.13,1.38,y))
				v.z += 0.04*(1-smoothstep(1.13,1.38,y))
				y = v.y
			group = 1 + side
			a = 2 + side
			b = 0
			w = maxf(smoothstep(1.35, 1.46, y), 1.0 - smoothstep(threshold, threshold + 0.068, x)) * smoothstep(1.2, 1.29, y)
			if y < 1.20:
				b = a + 1
				w = 1.0 - smoothstep(1.035, 1.197, y)
			if y < 0.93:
				a += 1
				b = a + 1
				w = 1.0 - smoothstep(0.82, 0.92, y)
				# Curl the relaxed fingers around the grip.
				if y < 0.857:
					v.y = 0.857 - (0.857 - y) * 0.55
					v.x -= signf(v.x) * smoothstep(0.0, 0.18, 0.857 - y) * 0.026
		elif y < 0.86:
			group = 2 + side
			a = 8 + side
			b = 0
			w = smoothstep(0.724, 0.858, y)
			if y < 0.62:
				b = a + 1
				w = 1.0 - smoothstep(0.391, 0.565, y)
			if y < 0.21:
				a += 1
				b = a + 1
				w = 1.0 - smoothstep(0.093, 0.199, y)
		positions[i] = v
		groups.append(group)
		if iron:
			x = 1.0 if group == 0 and v.z < -0.128 and y < 1.29 and y > 1.02 else 0.0
		masks.append(Color(y * 0.5, 1.0 if group in [1,4] else 0.0, x, 1))
		bones.append_array(PackedInt32Array([a,b,0,0]))
		weights.append_array(PackedFloat32Array([1.0-w,w,0,0]))
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var kept := PackedInt32Array()
	var arms := [PackedInt32Array(), PackedInt32Array()]
	for i in range(0, indices.size(), 3):
		var cut := false
		for j in 3:
			var a := indices[i+j]
			if iron and positions[a].y > 1.62 - positions[a].z * 0.21:
				cut = true
			var b := indices[i+(j+1)%3]
			if groups[a] != groups[b] and maxf(positions[a].y,positions[b].y) < (1.3 if iron else 1.235):
				if groups[a] in [1,4] or groups[b] in [1,4] or (groups[a]+groups[b] == 7 and positions[a].y < 0.73):
					cut = true
		if not cut:
			kept.append_array(indices.slice(i,i+3))
			var v := indices[i]
			if groups[v] in [1,4] and positions[v].y < 0.965:
				arms[int(groups[v] == 4)].append_array(indices.slice(i,i+3))
	arrays[Mesh.ARRAY_VERTEX] = positions
	arrays[Mesh.ARRAY_COLOR] = masks
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TANGENT] = tangents
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	arrays[Mesh.ARRAY_INDEX] = kept
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mat: StandardMaterial3D = source.surface_get_material(0)
	for pair in [[mat.albedo_texture,"uniform"],[mat.normal_texture,"uniform_normal"]]:
		var img: Image = pair[0].get_image()
		if img.is_compressed(): img.decompress()
		img.save_jpg("res://resources/art/" + prefix + pair[1] + ".jpg", 0.98)
	print(ResourceSaver.save(mesh,"res://resources/art/" + prefix + "infantry.res",ResourceSaver.FLAG_COMPRESS))
	for side in 2:
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		var wrist := Vector3(-0.279 if side == 0 else 0.279, 0.868, -0.031)
		for v in arms[side]:
			var local := positions[v] - wrist
			surface.set_uv(arrays[Mesh.ARRAY_TEX_UV][v])
			surface.set_color(masks[v])
			surface.set_normal(normals[v])
			surface.add_vertex(local)
		surface.index()
		surface.generate_tangents()
		var result := ResourceSaver.save(surface.commit(), "res://resources/art/" + prefix + "arm%d.res" % side, ResourceSaver.FLAG_COMPRESS)
		assert(result == OK)
	scene.free()
	quit()

