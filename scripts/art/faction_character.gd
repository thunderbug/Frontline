extends Node3D
class_name FactionCharacter

const Parts := preload("res://scripts/art/model_parts.gd")

const Capture := preload("res://scripts/art/capture.gd")
const Infantry := preload("res://scripts/art/infantry.gd")
var _soldier: Infantry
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
	var steel := Parts.material(faction.helmet_color, 0.52, 0.24)
	var stripe := _cloth(faction.marker_color)
	var leather := Parts.textured(Color("#694932"), Vector3.ONE * 2, 0.57, "hide")
	var canvas := Parts.textured(Color("#908263"), Vector3.ONE * 3.2)
	var lining := Parts.textured(faction.uniform_color.darkened(0.28), Vector3.ONE * 3.2)
	_soldier = Infantry.new()
	add_child(_soldier)
	_soldier.configure(team,role)
	_arms.clear()
	for i in 2:
		var upper := Node3D.new()
		add_child(upper)
		Parts.oval(upper,Vector3.UP*0.161,Vector3(0.125,0.392,0.126),lining)
		var forearm := Node3D.new()
		forearm.name = "Lining"
		upper.add_child(forearm)
		Parts.oval(forearm,Vector3.UP*0.15,Vector3(0.092,0.333,0.092),lining)
		_arms.append(upper)
	_pose_arms()
	_left_leg = _leg(-0.105)
	_right_leg = _leg(0.105)
	for side in [-1,1]:
		Parts.oval(self, Vector3(side*0.151,1.07,0), Vector3(0.094,0.365,0.188), lining)
		Parts.oval(self, Vector3(side*0.184,0.967,0.028), Vector3(0.103,0.203,0.184), leather)
		Parts.rod(self,Vector3(side*0.197,1.054,0.025),Vector3(side*0.197,1.083,0.025),0.019,steel)
	Parts.profile(self, Vector3.ZERO, [
		Vector3(0.182,0.847,0.119), Vector3(0.191,0.91,0.127),
		Vector3(0.17,1.08,0.12), Vector3(0.178,1.26,0.124)
	], lining)
	_pose_leg(_left_leg,0,true)
	_pose_leg(_right_leg,0,true)

	match role:
		ClassDefinition.Role.SOLDIER:
			Parts.rod(self,Vector3(-0.16,1.105,0.17),Vector3(0.16,1.105,0.17),0.064,canvas)
			for side in [-1,1]:
				Parts.oval(self,Vector3(side*0.16,1.105,0.17),Vector3(0.04,0.128,0.128),canvas)
			for x in [-0.104,0.085]:
				Parts.rod(self,Vector3(x,1.105,0.17),Vector3(x+0.019,1.105,0.17),0.076,leather)
				_box(self,Vector3(0.038,0.4,0.022),Vector3(x,1.233,0.135),leather)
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
	_add_class_marker(role)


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
		var start := Vector3(side * 0.181, 1.36, -0.058 if i == 0 else 0.01)
		var goal := _weapon.transform * (support + _weapon.hand_offset if i == 0 else Vector3.ZERO)
		var joint := _bend(start, goal, Vector3(0.52 * side, -1, 0.2), 0.32)
		var upper := _arms[i]
		upper.transform = _segment(start, joint, 0.35)
		var forearm := upper.get_node("Lining") as Node3D
		forearm.transform = upper.transform.affine_inverse() * _segment(joint,goal,0.35)
		_soldier.arm(i, start, joint, goal, _weapon.basis)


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
	parent.assemble(slot, Vector3(0, 0.102, -barrel_lengths[slot]), first_person)
	var steel := Parts.gun_metal()
	var trim := Parts.material(Color("#8c8980"), 0.34, 0.58)
	var dark := Parts.material(Color("#191c1e"), 0.54, 0.25)
	var walnut := Parts.gun_stock()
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
	var band_z := -0.365 * fore.scale.y
	var band := Parts.profile(parent,Vector3(0,0.077,band_z),[
		Vector3(0.031, -0.011, 0.043), Vector3(0.032,-0.009,0.045),
		Vector3(0.032,0.009,0.045), Vector3(0.031,0.011,0.043)
	],steel)
	band.rotation.x = PI * 0.5
	for side in [-1,1]:
		Parts.rod(parent,Vector3(side*0.028,0.086,-0.012),Vector3(side*0.034,0.086,-0.012),0.006,trim)
		Parts.rod(parent,Vector3(side*0.028,0.082,band_z),Vector3(side*0.033,0.082,band_z),0.004,trim)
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
	for side in [-1,1]:
		Parts.rod(parent,Vector3(side*0.012,0.113,0.034-length),Vector3(side*0.024,0.157,0.034-length),0.004,steel)
	Parts.rod(parent.action, Vector3(0.019, 0.098, -0.012), Vector3(0.073, 0.082, 0.003), 0.009, trim)
	Parts.oval(parent.action, Vector3(0.076, 0.081, 0.003), Vector3.ONE * 0.034, steel)
	if first_person:
		_box(parent, Vector3(0.037, 0.019, 0.092), Vector3(0, 0.115, -0.125), dark)
		Parts.rod(parent.action, Vector3(0, 0.117, -0.084), Vector3(0, 0.117, -0.163), 0.011, trim)
		Parts.rod(parent.action, Vector3(0,0.095,0.054),Vector3(0,0.095,0.056),0.019,steel)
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
	if alive and speed > 0.05 and grounded:
		_direction = direction.normalized()
		_stride = fmod(_stride + delta * minf(2.85, speed / 1.35), 1.0)
		if _slot >= 0:
			_weapon.audio.stride(_stride,speed)
	var gait := Capture.sample(Capture.PELVIS, _stride, true) * _pace
	var bounce := gait.y
	var lean := 0.075 + _pace * 0.09 + _crouch * 0.28
	rotation.x = -lean if alive else -PI * 0.5
	rotation.y = gait.z
	scale.y = 1.0 - 0.07 * _crouch
	# Lean from the pelvis, keeping the foot targets in body space.
	var pelvis := Vector3(gait.x, 0.85 - 0.53 * _crouch + bounce, 0)
	position = pelvis - basis * Vector3.UP * 0.85 if alive else Vector3(0, 0.30, 0)
	_pose_leg(_left_leg, _stride, alive)
	_pose_leg(_right_leg, _stride, alive)
	var tilt := _weapon.tilt
	var kick := _weapon.kick
	_weapon.position = Vector3(0.135 - 0.053 * tilt, 1.32 - 0.085 * tilt + bounce, -0.37 + 0.035 * kick) + _weapon.hold
	_weapon.rotation = Vector3(lean + 0.095 * kick + 0.12 * tilt, 0.21 * tilt, -0.67 * tilt + 0.025 * _pace * sin(_stride * TAU))
	_pose_arms()


func _pose_leg(hip: Node3D, phase: float, alive: bool) -> void:
	var shin := hip.get_node("Shin") as Node3D
	var boot := shin.get_node("Boot") as Node3D
	var track := Capture.LEFT if hip == _left_leg else Capture.RIGHT
	var step := Capture.sample(track, phase, true)
	var travel := _direction * (step.x * _pace * lerpf(1.0, 0.43, _crouch))
	travel.x = clampf(travel.x, -0.075, 0.075)
	var ankle := hip.position + travel
	var other := Capture.sample(Capture.RIGHT if hip == _left_leg else Capture.LEFT, phase, true)
	ankle.y = 0.11 + maxf(0,step.y-other.y) * _pace
	ankle.z -= 0.04 * _crouch
	if alive:
		ankle = transform.affine_inverse() * ankle
	var knee := _bend(hip.position, ankle, Vector3(signf(hip.position.x) * _crouch * 0.28, 0, -1), 0.403)
	hip.transform = _segment(hip.position, knee, 0.403)
	shin.transform = hip.transform.affine_inverse() * _segment(knee, ankle, 0.403)
	var pitch := clampf(step.z, -0.85, 0.34) * _pace
	var foot := basis.inverse() * Basis(Vector3.RIGHT, pitch) if alive else Basis.IDENTITY
	boot.transform = (hip.transform * shin.transform).affine_inverse() * Transform3D(foot, ankle)
	_soldier.leg(0 if hip == _left_leg else 1, hip.position, knee, ankle, foot)


func _leg(x: float) -> Node3D:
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
	return hip


static func _box(parent: Node3D, size: Vector3, at: Vector3, material: StandardMaterial3D) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return Parts.part(parent, mesh, at, material)


func _add_class_marker(role: int) -> void:
	var color := Color("#d7d0ac")
	match role:
		ClassDefinition.Role.MEDIC:
			color = Color("#d8c6b7")
		ClassDefinition.Role.ENGINEER:
			color = Color("#d29a4a")
		ClassDefinition.Role.SUPPORT:
			color = Color("#729ab0")
		ClassDefinition.Role.SCOUT:
			color = Color("#a7ad78")
	var marker := Parts.material(color, 0.78, 0.06)
	var patch := _box(self, Vector3(0.13, 0.075, 0.018), Vector3(0, 1.16, -0.171), marker)
	patch.name = "RoleMarker"


static func _cloth(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.92
	return material
