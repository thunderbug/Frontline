extends Node3D
class_name FactionCharacter

const Parts := preload("res://scripts/art/model_parts.gd")

var _team: int = -1
var _role: int = -1
var _left_leg: Node3D
var _right_leg: Node3D
var _stride: float = 0.0
const Motion := preload("res://scripts/art/weapon_motion.gd")
var _weapon: Motion
var _arms: Array[Node3D] = []
var _pace := 0.0
var _direction := Vector3.FORWARD
var _crouch := 0.0
var _slot := -1


func configure(team: int, role: int) -> void:
	if team == _team and role == _role:
		return
	_team = team
	_role = role
	for child in get_children():
		child.free()
	_slot = -1
	_weapon = Motion.new()
	_weapon.name = "Weapon"
	_weapon.position = Vector3(0.15, 1.23, -0.41)
	add_child(_weapon)

	var faction := CombatMatch.FACTIONS[team]
	var coat := Parts.textured(faction.uniform_color.lightened(0.06), Vector3.ONE * 3)
	var steel := Parts.material(faction.helmet_color, 0.52, 0.24)
	var stripe := _cloth(faction.marker_color)
	var leather := Parts.textured(Color("#694932"), Vector3.ONE * 2, 0.57, "hide")
	var canvas := _cloth(Color("#a2916b"))
	var skin := _cloth(faction.complexions[role])
	skin.vertex_color_use_as_albedo = true
	coat.vertex_color_use_as_albedo = true
	var tunic := Parts.part(self, preload("res://resources/art/tunic.res"), Vector3.ZERO, coat)
	tunic.scale.x = 1.035 if role == ClassDefinition.Role.SOLDIER else 0.99
	Parts.profile(self, Vector3.ZERO, [Vector3(0.20, 0.95, 0.14), Vector3(0.196, 1.015, 0.137)], leather)
	_box(self, Vector3(0.073, 0.05, 0.016), Vector3(0, 0.98, -0.14), steel)
	for side in [-1.0, 1.0]:
		Parts.oval(self, Vector3(side * 0.218, 1.32, 0), Vector3(0.177, 0.174, 0.18), coat)
		_strap(Vector3(side * 0.137, 1.386, -0.077), Vector3(side * 0.107, 1.26, -0.14), leather)
		_strap(Vector3(side * 0.107, 1.26, -0.14), Vector3(side * 0.098, 0.99, -0.123), leather)
		_strap(Vector3(side * 0.133, 1.386, 0.082), Vector3(side * 0.071, 1.266, 0.142), leather)
		_strap(Vector3(side * 0.071, 1.266, 0.142), Vector3(-side * 0.102, 0.99, 0.141), leather)
		_box(self, Vector3(0.048, 0.033, 0.012), Vector3(side * 0.104, 1.212, -0.145), steel)
	for i in 4:
		Parts.oval(self, Vector3(0, 1.31 - i * 0.075, -0.14), Vector3(0.017, 0.017, 0.012), steel)
	_arms.clear()
	for side in [-1, 1]:
		var upper := _sleeve(self, 0.35, coat, stripe)
		var lower := _sleeve(upper, 0.365, coat)
		lower.name = "Forearm"
		var palm := Node3D.new()
		palm.name = "Hand"
		lower.add_child(palm)
		_glove(palm, Vector3.ZERO, leather, skin)
		_arms.append(upper)
	_pose_arms()
	_left_leg = _leg(-0.105, coat, leather)
	_right_leg = _leg(0.105, coat, leather)

	var dark := _cloth(Color("#302822"))
	Parts.rod(self, Vector3(0, 1.38, 0), Vector3(0, 1.51, 0), 0.073, skin)
	Parts.rod(self, Vector3(0, 1.38, 0), Vector3(0, 1.445, 0), 0.095, coat)
	var head := Parts.part(self, preload("res://resources/art/head.res"), Vector3(0, 1.55, -0.024), skin)
	head.scale.x = 1.0 + 0.023 * (role - 2)
	var lips := _cloth(faction.complexions[role].darkened(0.34))
	Parts.oval(self, Vector3(0, 1.495, -0.124), Vector3(0.043, 0.008, 0.009), lips)
	var eye := _cloth(Color("#c6b8a3"))
	for side in [-1.0, 1.0]:
		Parts.oval(self, Vector3(side * 0.084, 1.546, -0.017), Vector3(0.025, 0.052, 0.033), skin)
		Parts.oval(self, Vector3(side * 0.034, 1.56, -0.108), Vector3(0.027, 0.009, 0.011), eye)
		Parts.oval(self, Vector3(side * 0.034, 1.56, -0.113), Vector3(0.01, 0.01, 0.006), dark)
		Parts.rod(self, Vector3(side * 0.02, 1.573, -0.126), Vector3(side * 0.056, 1.579, -0.1), 0.005, dark)
		Parts.rod(self, Vector3(side * 0.096, 1.621, -0.04), Vector3(side * 0.04, 1.446, -0.094), 0.008, leather)
		Parts.rod(self, Vector3(side * 0.04, 1.446, -0.094), Vector3(0, 1.441, -0.109), 0.008, leather)
	var helmet := Parts.part(self, preload("res://resources/art/helmet.res"), Vector3(0, 1.608, -0.016), steel)
	helmet.scale = Vector3(1.0, 1.0, 1.0) if team == 0 else Vector3(0.92, 1.08, 0.94)
	Parts.profile(helmet, Vector3.ZERO, [
		Vector3(0.125, 0.022, 0.144), Vector3(0.123, 0.041, 0.14)
	], coat)
	for side in [-1.0, 1.0]:
		Parts.oval(helmet, Vector3(side * 0.122, 0.031, -0.024), Vector3(0.012, 0.015, 0.015), leather)

	match role:
		ClassDefinition.Role.SOLDIER:
			for x in [-0.108, 0.0, 0.108]:
				_box(self, Vector3(0.098, 0.124, 0.055), Vector3(x, 1.042, -0.145), leather)
				_box(self, Vector3(0.101, 0.044, 0.062), Vector3(x, 1.087, -0.145), canvas)
				Parts.oval(self, Vector3(x, 1.077, -0.178), Vector3.ONE * 0.016, steel)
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


func _strap(a: Vector3, b: Vector3, leather: StandardMaterial3D) -> void:
	var belt := _box(self, Vector3(0.038, a.distance_to(b) + 0.008, 0.017), (a + b) * 0.5, leather)
	belt.quaternion = Quaternion(Vector3.DOWN, (b - a).normalized())


func _glove(parent: Node3D, at: Vector3, leather: Material, skin: Material) -> void:
	Parts.oval(parent, at, Vector3(0.107, 0.093, 0.128), leather)
	for i in 4:
		Parts.oval(parent, at + Vector3(0.037, 0.019, 0.033 - i * 0.022),
				Vector3(0.03, 0.053, 0.023), skin)


func _sleeve(parent: Node3D, length: float, coat: StandardMaterial3D,
		stripe: StandardMaterial3D = null) -> Node3D:
	var joint := Node3D.new()
	parent.add_child(joint)
	Parts.profile(joint, Vector3.ZERO, [
		Vector3(0.049, -0.036, 0.049), Vector3(0.075, 0.025, 0.075),
		Vector3(0.066, length * 0.62, 0.066), Vector3(0.069, length * 0.73, 0.069),
		Vector3(0.053, length, 0.053)
	], coat)
	if stripe:
		Parts.rod(joint, Vector3.UP * 0.06, Vector3.UP * 0.135, 0.077, stripe)
	Parts.oval(joint, Vector3.ZERO, Vector3.ONE * 0.137, coat)

	return joint


func equip(slot: int) -> void:
	if slot == _slot:
		return
	_slot = slot
	build_weapon(_weapon, slot)
	_pose_arms()


func sync_combat(player: CombatPlayer, tick: int) -> void:
	equip(player.active_weapon)
	_weapon.sync(player, tick)


func _pose_arms() -> void:
	var support := Vector3(-0.049, -0.01, -0.044) if _slot == WeaponDefinition.Slot.SIDEARM else Vector3(-0.014, 0.018, -0.25)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var start := Vector3(side * 0.216, 1.329, -0.107 if i == 0 else 0.0)
		var goal := _weapon.transform * (support + _weapon.hand_offset if i == 0 else Vector3.ZERO)
		var joint := _bend(start, goal, Vector3(0.52 * side, -1, 0.2), 0.37)
		var upper := _arms[i]
		var lower := upper.get_node("Forearm") as Node3D
		var palm := lower.get_node("Hand") as Node3D
		upper.transform = _segment(start, joint, 0.35)
		lower.transform = upper.transform.affine_inverse() * _segment(joint, goal, 0.365)
		palm.transform = (upper.transform * lower.transform).affine_inverse() * Transform3D(_weapon.basis, goal)


# Equal-length two-bone solution. The pole keeps knees forward and elbows down.
static func _bend(start: Vector3, end: Vector3, pole: Vector3, length: float) -> Vector3:
	var axis := end - start
	var offset := sqrt(maxf(0, length * length - axis.length_squared() * 0.25))
	return (start + end) * 0.5 + pole.slide(axis.normalized()).normalized() * offset


static func _segment(a: Vector3, b: Vector3, rest: float) -> Transform3D:
	var orientation := Basis(Quaternion(Vector3.UP, (b - a).normalized()))
	orientation.y *= a.distance_to(b) / rest
	return Transform3D(orientation, a)


static func build_weapon(parent: Motion, slot: int, first_person := false) -> void:
	for part in parent.get_children():
		part.free()
	var barrel_lengths := [0.68, 0.43, 0.19, 0.68, 0.51, 0.78, 0.39]
	parent.assemble(slot, Vector3(0, 0.102, -barrel_lengths[slot]))
	var steel := Parts.textured(Color("#657079"), Vector3.ONE * 1.8, 0.37, "steel", 0.43)
	var trim := Parts.material(Color("#8c8980"), 0.34, 0.58)
	var dark := Parts.material(Color("#191c1e"), 0.54, 0.25)
	var walnut := Parts.textured(Color("#cc8553"), Vector3(2.4, 0.48, 2.4), 0.45, "walnut")
	Parts.rod(parent, Vector3(0, -0.058, 0.018), Vector3(0, 0.073, 0), 0.024, walnut)
	if slot == WeaponDefinition.Slot.SIDEARM:
		_box(parent.magazine, Vector3(0.052, 0.016, 0.067), Vector3(0, -0.059, 0.016), dark)
		_box(parent.magazine, Vector3(0.035, 0.086, 0.042), Vector3(0, -0.014, 0.012), steel)
		_box(parent.action, Vector3(0.046, 0.042, 0.211), Vector3(0, 0.08, -0.065), steel)
		Parts.rod(parent.action, Vector3(0, 0.095, 0.041), Vector3(0, 0.095, -0.177), 0.021, steel)
		Parts.rod(parent, Vector3(0, 0.095, -0.178), Vector3(0, 0.095, -0.19), 0.014, dark)
		if first_person:
			_box(parent.action, Vector3(0.008, 0.012, 0.014), Vector3(0, 0.119, -0.16), trim)
			for x in [-0.015, 0.015]:
				_box(parent.action, Vector3(0.01, 0.014, 0.02), Vector3(x, 0.12, 0.024), steel)
				for i in 6:
					Parts.rod(parent.action, Vector3(x * 1.53, 0.07, 0.03 - i * 0.008),
							Vector3(x * 1.53, 0.099, 0.024 - i * 0.008), 0.002, dark)
		return

	var length: float = barrel_lengths[slot]
	if slot != WeaponDefinition.Slot.HEAVY:
		var mag := Parts.part(parent.magazine, preload("res://resources/art/magazine.res"), Vector3(0, 0.036, -0.15), steel)
		mag.scale.y = 1.49 if slot == WeaponDefinition.Slot.RELAY else 0.86
	match slot:
		WeaponDefinition.Slot.MARKSMAN:
			for z in [-0.175, -0.024]:
				_box(parent, Vector3(0.035, 0.05, 0.026), Vector3(0, 0.136, z), dark)
			Parts.rod(parent, Vector3(0, 0.166, 0.061), Vector3(0, 0.166, -0.26), 0.025, steel)
			Parts.rod(parent, Vector3(0, 0.166, 0.068), Vector3(0, 0.166, 0.002), 0.036, dark)
			Parts.oval(parent, Vector3(0, 0.166, 0.068), Vector3(0.057, 0.057, 0.016), Parts.material(Color("#26495e"), 0.2))
			Parts.rod(parent, Vector3(0, 0.166, 0.035), Vector3(0, 0.166, 0.044), 0.037, trim)
			Parts.rod(parent, Vector3(0, 0.18, -0.101), Vector3(0, 0.203, -0.101), 0.016, dark)
			Parts.rod(parent, Vector3(0, 0.166, -0.224), Vector3(0, 0.166, -0.29), 0.041, dark)
		WeaponDefinition.Slot.HEAVY:
			Parts.rod(parent.magazine, Vector3(-0.085, -0.017, -0.175), Vector3(0.085, -0.017, -0.175), 0.086, steel)
		WeaponDefinition.Slot.PULSE:
			Parts.rod(parent, Vector3(0, 0.09, -0.22), Vector3(0, 0.09, -0.36), 0.063, dark)
			for i in 4:
				var z := -0.245 - 0.03 * i
				Parts.rod(parent, Vector3(0, 0.09, z), Vector3(0, 0.09, z - 0.012), 0.066, Parts.material(Color("#549fa0")))

	var stock := Parts.part(parent, preload("res://resources/art/stock.res"), Vector3(0, 0.069, 0), walnut)
	stock.rotation.x = PI * 0.5
	if first_person:
		stock.scale = Vector3(0.88, 0.33, 0.68)
	var fore := Parts.part(parent, preload("res://resources/art/forestock.res"), Vector3(0, 0.064, 0), walnut)
	fore.rotation.x = -PI * 0.5
	fore.scale.y = minf(1, (length - 0.062) / 0.41)
	var receiver := Parts.part(parent, preload("res://resources/art/receiver.res"), Vector3(0, 0.096, 0), steel)
	receiver.rotation.x = -PI * 0.5
	Parts.rod(parent, Vector3(0, 0.051, -0.02), Vector3(0, 0.009, -0.028), 0.005, dark)
	Parts.rod(parent, Vector3(0, 0.009, -0.028), Vector3(0, 0.009, -0.09), 0.005, dark)
	Parts.rod(parent, Vector3(0, 0.009, -0.09), Vector3(0, 0.051, -0.097), 0.005, dark)
	Parts.rod(parent.action, Vector3(0, 0.095, 0.043), Vector3(0, 0.095, 0.054), 0.024, dark)
	Parts.rod(parent, Vector3(0, 0.095, 0.021), Vector3(0, 0.095, 0.031), 0.035, dark)
	Parts.rod(parent, Vector3(0, 0.095, -0.197), Vector3(0, 0.095, -0.209), 0.036, dark)
	var width := 0.031 if slot == WeaponDefinition.Slot.HEAVY else 0.015
	Parts.rod(parent, Vector3(0, 0.102, -0.19), Vector3(0, 0.102, -length), width, steel)
	Parts.rod(parent, Vector3(0, 0.102, -length), Vector3(0, 0.102, -length - 0.002), width * 0.66, dark)
	for z in [-0.215, -0.359, 0.045 - length]:
		Parts.rod(parent, Vector3(0, 0.102, z), Vector3(0, 0.102, z - 0.022), width + 0.005, dark)
	_box(parent, Vector3(0.009, 0.043, 0.015), Vector3(0, 0.134, 0.034 - length), steel)
	if first_person:
		_box(parent, Vector3(0.033, 0.019, 0.092), Vector3(0, 0.119, -0.125), dark)
		Parts.rod(parent.action, Vector3(0, 0.12, -0.084), Vector3(0, 0.12, -0.163), 0.011, trim)
		Parts.rod(parent.action, Vector3(0.019, 0.098, -0.012), Vector3(0.073, 0.082, 0.003), 0.009, trim)
		Parts.oval(parent.action, Vector3(0.076, 0.081, 0.003), Vector3.ONE * 0.034, dark)
		Parts.rod(parent.action, Vector3(0, 0.095, 0.053), Vector3(0, 0.095, 0.058), 0.011, trim)
		_box(parent.action, Vector3(0.015, 0.002, 0.002), Vector3(0, 0.095, 0.058), dark)
		if slot != WeaponDefinition.Slot.MARKSMAN:
			_box(parent, Vector3(0.058, 0.012, 0.026), Vector3(0, 0.13, -0.043), dark)
			for x in [-0.019, 0.019]:
				Parts.rod(parent, Vector3(x, 0.13, -0.043), Vector3(x, 0.15, -0.043), 0.006, steel)
				Parts.oval(parent, Vector3(x, 0.146, -0.037), Vector3.ONE * 0.005, trim)


func update_pose(crouched: bool, alive: bool, speed: float, delta: float,
		direction := Vector3.FORWARD, grounded := true) -> void:
	_weapon.visible = alive
	_weapon.advance(delta)
	_crouch = move_toward(_crouch, 1.0 if crouched and alive else 0.0, delta * 9.0)
	_pace = move_toward(_pace, clampf(speed / 3.2, 0, 1) if alive and grounded else 0.0, delta * 8)
	if speed > 0.05 and grounded:
		_direction = direction.normalized()
		_stride = fmod(_stride + delta * minf(2.85, speed / 1.35), 1.0)
	var bounce := _pace * (0.012 - 0.023 * absf(sin(_stride * TAU)))
	var lean := 0.075 + _pace * 0.09 + _crouch * 0.28
	rotation.x = -lean if alive else -PI * 0.5
	scale.y = 1.0 - 0.07 * _crouch
	# Lean from the pelvis, keeping the foot targets in body space.
	var pelvis := Vector3(0.018 * _pace * sin(_stride * TAU), 0.85 - 0.53 * _crouch + bounce, 0)
	position = pelvis - basis * Vector3.UP * 0.85 if alive else Vector3(0, 0.30, 0)
	_pose_leg(_left_leg, _stride, alive)
	_pose_leg(_right_leg, fmod(_stride + 0.5, 1.0), alive)
	var tilt := _weapon.tilt
	var kick := _weapon.kick
	_weapon.position = Vector3(0.135 - 0.053 * tilt, 1.32 - 0.165 * tilt + bounce, -0.39 + 0.045 * kick)
	_weapon.rotation = Vector3(lean + 0.095 * kick + 0.12 * tilt, 0.21 * tilt, -0.67 * tilt + 0.025 * _pace * sin(_stride * TAU))
	_pose_arms()


func _pose_leg(hip: Node3D, phase: float, alive: bool) -> void:
	var shin := hip.get_node("Shin") as Node3D
	var boot := shin.get_node("Boot") as Node3D
	var swing := clampf((phase - 0.55) / 0.45, 0, 1)
	var reach := 1.0 - 2.0 * phase / 0.55 if phase < 0.55 else -cos(swing * PI)
	var lift := sin(swing * PI) * _pace
	var travel := _direction * (reach * _pace * lerpf(0.35, 0.14, _crouch))
	travel.x = clampf(travel.x, -0.075, 0.075)
	var ankle := hip.position + travel
	ankle.y = 0.11 + 0.155 * lift
	ankle.z -= 0.04 * _crouch
	if alive:
		ankle = transform.affine_inverse() * ankle
	var knee := _bend(hip.position, ankle, Vector3(signf(hip.position.x) * _crouch * 0.28, 0, -1), 0.403)
	hip.transform = _segment(hip.position, knee, 0.403)
	shin.transform = hip.transform.affine_inverse() * _segment(knee, ankle, 0.403)
	var pitch := -0.48 * lift * cos(swing * PI)
	var foot := basis.inverse() * Basis(Vector3.RIGHT, pitch) if alive else Basis.IDENTITY
	boot.transform = (hip.transform * shin.transform).affine_inverse() * Transform3D(foot, ankle)


func _leg(x: float, trousers: StandardMaterial3D, leather: StandardMaterial3D) -> Node3D:
	var hip := Node3D.new()
	hip.name = "LeftHip" if x < 0 else "RightHip"
	hip.position = Vector3(x, 0.85, 0)
	add_child(hip)
	var shin := Node3D.new()
	shin.name = "Shin"
	hip.add_child(shin)
	var boot := Node3D.new()
	boot.name = "Boot"
	shin.add_child(boot)
	Parts.profile(hip, Vector3.ZERO, [
		Vector3(0.097, -0.046, 0.11), Vector3(0.108, 0.078, 0.125),
		Vector3(0.091, 0.28, 0.102), Vector3(0.094, 0.313, 0.099),
		Vector3(0.079, 0.345, 0.091), Vector3(0.075, 0.408, 0.078)
	], trousers)
	Parts.oval(shin, Vector3.ZERO, Vector3(0.157, 0.172, 0.171), trousers)
	Parts.profile(shin, Vector3.ZERO, [
		Vector3(0.078, 0, 0.076), Vector3(0.089, 0.113, 0.097),
		Vector3(0.075, 0.217, 0.08), Vector3(0.084, 0.254, 0.084),
		Vector3(0.061, 0.305, 0.067)
	], trousers)
	Parts.part(boot, preload("res://resources/art/boot.res"), Vector3.DOWN * 0.11, leather)
	Parts.rod(shin, Vector3.UP * 0.276, Vector3.UP * 0.411, 0.075, leather)
	Parts.rod(shin, Vector3.UP * 0.271, Vector3.UP * 0.294, 0.081, leather)
	Parts.oval(shin, Vector3.UP * 0.406, Vector3.ONE * 0.14, leather)
	Parts.oval(boot, Vector3(0, -0.094, -0.052), Vector3(0.164, 0.032, 0.301), _cloth(Color("#201e19")))
	for i in 4:
		var y := 0.016 + i * 0.019
		Parts.rod(shin, Vector3(-0.032, 0.39 - y, 0.071), Vector3(0.032, 0.378 - y, 0.071), 0.004, trousers)
	_pose_leg(hip, 0, true)
	return hip


static func _box(parent: Node3D, size: Vector3, at: Vector3, material: StandardMaterial3D) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return Parts.part(parent, mesh, at, material)


static func _cloth(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.92
	return material
