extends SceneTree

const COURSE := preload("res://scenes/testing/movement_course.tscn")
const FORWARD := Vector2(0, -1)
const BACK := Vector2(0, 1)

var _body: PlayerMovement
var _view: LocalPlayer
var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var course := COURSE.instantiate()
	_body = course.get_node("Player") as PlayerMovement
	_view = _body.get_node("LocalPlayer") as LocalPlayer
	root.add_child(course)
	_view.set_physics_process(false)
	await _step(12)
	_check(_body.is_on_floor(), "Player lands on the practice floor")

	var start := _body.global_position
	await _step(30, FORWARD)
	_check(start.z - _body.global_position.z > 2.3, "Running accelerates on flat ground")
	await _step(14, FORWARD, false, true)
	_check(_body.velocity.length() > _body.tuning.run_speed, "Sprinting raises movement speed")
	_check(_body.stamina < 0.98, "Sprinting drains stamina")
	await _step(90)
	_check(_body.stamina > 0.99, "Rest restores stamina")
	_check(Vector2(_body.velocity.x, _body.velocity.z).length() < 0.01, "Released input brakes")

	await _place(Vector3(0, 0.12, 12))
	await _step(1, Vector2.ZERO, true)
	await _step(7)
	_check(not _body.is_on_floor() and _body.global_position.y > 0.44, "Jump leaves the floor")
	await _step(50)
	_check(_body.is_on_floor(), "Jump returns to the floor")

	await _place(Vector3(0, 0.12, 7))
	await _step(65, FORWARD)
	_check(_body.global_position.y > 0.84, "Stair collision ramp can be ascended")

	await _place(Vector3(-7, 0.12, 5.75))
	await _step(50, FORWARD, false, false, true)
	_check(_body.global_position.z < 4.65 and _body.crouching, "Crouch enters the low tunnel")
	await _step(15)
	_check(_body.crouching, "Tunnel roof blocks standing")
	await _step(70, BACK)
	_check(not _body.crouching, "Standing resumes after leaving the tunnel")

	await _place(Vector3(0, 0.12, 12))
	_view.update_view(1.0, 1.0)
	_check(_view.camera.position.x > 0.5, "Lean shifts the camera in free space")
	await _place(Vector3(14.14, 0.12, 12))
	_view.update_view(1.0, 1.0)
	_check(_view.camera.global_position.x <= 14.37, "Wall limits the camera sphere during lean")
	_view.update_view(0.0, 1.0)
	_check(absf(_view.camera.position.x) < 0.01, "Releasing lean centres the camera")

	if _failures == 0:
		print("PASS: Movement regression checks")
	quit(0 if _failures == 0 else 1)


func _step(
	count: int, axis: Vector2 = Vector2.ZERO, jump: bool = false,
	sprint: bool = false, crouch: bool = false
) -> void:
	var delta := 1.0 / float(Engine.physics_ticks_per_second)
	for tick in count:
		await physics_frame
		_body.simulate(axis, 0.0, jump and tick == 0, sprint, crouch, delta)


func _place(position: Vector3) -> void:
	_body.global_position = position
	_body.velocity = Vector3.ZERO
	await _step(12)


func _check(passed: bool, description: String) -> void:
	if not passed:
		printerr("FAIL: " + description)
		_failures += 1
