extends SceneTree
## Rebuild original Frontline meshes and tileable height maps with Godot --headless --script.
const DIR := "res://resources/art/"
const SIDES := 64


func _initialize() -> void:
	# Sections in millimetres: height, half-width, half-depth, depth offset.
	_loft("head", [
		Vector4(-111, 21, 33, -50), Vector4(-106, 39, 53, -36),
		Vector4(-88, 59, 75, -16), Vector4(-66, 73, 89, -4),
		Vector4(-31, 82, 102, 3), Vector4(2, 85, 106, 4),
		Vector4(34, 86, 109, 4), Vector4(71, 82, 102, 5),
		Vector4(97, 63, 80, 8), Vector4(111, 28, 38, 6)
	], 1.0, 7)
	_loft("tunic", [
		Vector4(790, 204, 144, 6), Vector4(798, 209, 146, 6),
		Vector4(855, 204, 136, 8), Vector4(927, 184, 125, 3),
		Vector4(990, 174, 115, 0), Vector4(1030, 187, 131, 0),
		Vector4(1050, 183, 125, 0), Vector4(1130, 190, 133, 0),
		Vector4(1230, 208, 142, -4), Vector4(1310, 220, 133, -5),
		Vector4(1350, 225, 118, 0), Vector4(1380, 193, 109, 0),
		Vector4(1415, 96, 93, -3)
	], 0.9, 4)
	_loft("helmet", [
		Vector4(-6, 148, 166, -5), Vector4(0, 150, 168, -5),
		Vector4(5, 146, 164, -4), Vector4(16, 123, 141, 0),
		Vector4(54, 118, 134, 1), Vector4(87, 100, 117, 3),
		Vector4(110, 73, 88, 3), Vector4(124, 38, 47, 3),
		Vector4(128, 5, 7, 3)
	], 0.96, 3)
	# Longitudinal sections, rotated into the barrel axis at assembly.
	_loft("receiver", [
		Vector4(-50, 23, 23, 0), Vector4(-47, 29, 28, 1),
		Vector4(-43, 30, 30, 2), Vector4(-25, 30, 30, 2),
		Vector4(-20, 32, 32, 3), Vector4(52, 32, 32, 3),
		Vector4(56, 31, 27, 8), Vector4(167, 31, 27, 8),
		Vector4(170, 31, 32, 3), Vector4(211, 31, 32, 3),
		Vector4(216, 26, 25, 1), Vector4(233, 21, 19, 0)
	], 0.56, 1)
	_loft("stock", [
		Vector4(-32, 23, 27, 0), Vector4(0, 28, 28, 1),
		Vector4(42, 28, 33, 6), Vector4(72, 22, 32, 19),
		Vector4(103, 20, 26, 33), Vector4(129, 22, 29, 32),
		Vector4(155, 25, 41, 28), Vector4(212, 26, 52, 36),
		Vector4(272, 25, 61, 43), Vector4(282, 23, 60, 44)
	], 0.78, 3)
	_loft("forestock", [
		Vector4(-32, 22, 22, -9), Vector4(-2, 28, 29, 0),
		Vector4(75, 35, 29, 3), Vector4(169, 35, 30, 1),
		Vector4(212, 33, 32, 0), Vector4(230, 31, 26, -6),
		Vector4(307, 30, 25, -7), Vector4(389, 28, 24, -9),
		Vector4(405, 24, 19, -13), Vector4(410, 23, 17, -14)
	], 0.69, 3)
	_loft("magazine", [
		Vector4(-132, 21, 36, 20), Vector4(-127, 22, 37, 19),
		Vector4(-122, 20, 35, 18), Vector4(-67, 20, 35, 6),
		Vector4(-15, 20, 35, 0), Vector4(20, 20, 35, 0)
	], 0.29, 2)
	_loft("boot", [
		Vector4(0, 70, 132, -52), Vector4(17, 74, 139, -52),
		Vector4(39, 75, 139, -52), Vector4(63, 71, 131, -50),
		Vector4(79, 69, 105, -28), Vector4(106, 66, 82, -4),
		Vector4(129, 62, 70, 0), Vector4(147, 53, 56, 1)
	], 0.81, 3)
	_loft("glove", [
		Vector4(-64, 34, 33, 2), Vector4(-50, 42, 37, 4),
		Vector4(-32, 45, 37, 2), Vector4(-7, 47, 42, -4),
		Vector4(18, 45, 44, -7), Vector4(38, 41, 38, -7),
		Vector4(47, 32, 30, -5), Vector4(51, 22, 23, -5)
	], 0.76, 3)
	_loft("flash", [
		Vector4(0, 9, 9, 0), Vector4(21, 21, 19, 0),
		Vector4(39, 13, 9, 0), Vector4(68, 23, 24, 0),
		Vector4(110, 9, 7, 2), Vector4(162, 1, 1, 5)
	], 1, 1)
	for name in ["wool", "walnut", "hide", "steel"]:
		_texture(name)
	quit()


func _save(resource: Resource, key: String) -> void:
	var result := ResourceSaver.save(resource, DIR + key + ".res", ResourceSaver.FLAG_COMPRESS)
	assert(result == OK, "Could not save " + key)


func _loft(key: String, sections: Array[Vector4], exponent: float, steps: int) -> void:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := (sections.size() - 1) * steps + 1
	for row in rows:
		var j := mini(floori(float(row) / steps), sections.size() - 2)
		var t := float(row - j * steps) / steps
		var section := sections[j].lerp(sections[j + 1], t)
		for i in SIDES:
			var a := TAU * i / SIDES
			var x := section.y * signf(cos(a)) * pow(absf(cos(a)), exponent)
			var z := section.z * signf(sin(a)) * pow(absf(sin(a)), exponent)
			var y := section.x
			var shade := 1.0
			if key == "flash":
				var flare := 1.0 + 0.51 * sin(7 * a + y * 0.036)
				x *= flare
				z *= flare
			elif key == "glove":
				z += smoothstep(0, 33, y) * 2.8 * cos(x * 0.29)
				shade = 0.88 + 0.08 * cos(x * 0.29)
			elif key == "head" and z < 0:
				var u := absf(x)
				var eye := _falloff(u - 34, y - 10, 20, 11)
				var nose := _falloff(u, y + 15, 13, 30)
				var brow := _falloff(u - 33, y - 24, 25, 9)
				var cheek := _falloff(u - 45, y + 14, 24, 18)
				z += 8 * eye - 21 * nose - 7 * brow - 9 * cheek
				z -= 7 * _falloff(u, y + 55, 30, 16) + 10 * _falloff(u, y + 93, 28, 16)
				shade = 0.98 - 0.38 * eye - 0.16 * smoothstep(25, 87, -y)
			elif key == "tunic":
				var fold := sin(0.099 * y + sin(a * 5) * 1.9) * (1.0 - smoothstep(1050, 1320, y))
				z += 3.2 * fold * sin(a)
				x += 3.2 * fold * cos(a)
				shade = 0.93 + 0.07 * fold
			elif key == "helmet":
				y += minf(0, sin(a) * -19.0) * (1.0 - smoothstep(8, 63, y))
			elif key == "forestock":
				x *= 1.0 - 0.17 * _falloff(y - 292, z + 10, 60, 6)
			elif key == "magazine":
				x *= 1.0 - 0.1 * pow(sin(z * 0.19), 8)
			mesh.set_color(Color(shade, shade, shade))
			mesh.set_uv(Vector2(float(i) / SIDES, float(row) / rows))
			mesh.add_vertex(Vector3(x, y, z + section.w) * 0.001)
			if row:
				var p := (row - 1) * SIDES + i
				var q := (row - 1) * SIDES + (i + 1) % SIDES
				for index in [p, q, p + SIDES, q, q + SIDES, p + SIDES]:
					mesh.add_index(index)
	var top := (rows - 1) * SIDES
	for i in range(1, SIDES - 1):
		for index in [0, i + 1, i, top, top + i, top + i + 1]:
			mesh.add_index(index)
	mesh.generate_normals()
	_save(mesh.commit(), key)


func _falloff(x: float, y: float, w: float, h: float) -> float:
	return exp(-x * x / (w * w) - y * y / (h * h))


func _texture(key: String) -> void:
	const SIZE := 1024
	var noise := FastNoiseLite.new()
	noise.seed = 1944
	noise.frequency = 0.013 if key == "walnut" else 0.067
	noise.fractal_octaves = 5
	var map := noise.get_seamless_image(SIZE, SIZE)
	var data := map.get_data()
	var rng := RandomNumberGenerator.new()
	rng.seed = 774
	for y in SIZE:
		for x in SIZE:
			var i := y * SIZE + x
			var n := data[i] / 255.0
			var grain := rng.randf() - 0.5
			match key:
				"wool":
					var weave := sin(TAU * x / 8.0) * sin(TAU * y / 8.0)
					n = 0.55 + n * 0.23 + weave * 0.12 + grain * 0.17
				"walnut":
					n = 0.44 + 0.42 * n + 0.095 * sin(0.29452431 * x + 23 * n) + grain * 0.06
				"hide":
					n = 0.46 + 0.37 * n + grain * 0.12
				"steel":
					n = 0.67 + 0.20 * n + grain * 0.08 + 0.04 * sin(TAU * y / 4.0)
			data[i] = clampi(roundi(n * 255), 0, 255)
	map = Image.create_from_data(SIZE, SIZE, false, Image.FORMAT_L8, data)
	_save(map, key)

