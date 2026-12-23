extends SceneTree

const Motion := preload("res://scripts/networking/client_motion.gd")
const BODY := preload("res://scenes/player/movement_body.tscn")

var _failed := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var body := BODY.instantiate() as PlayerMovement
	root.add_child(body)
	var prediction := Motion.new()
	var baseline := MovementState.new()
	baseline.position = Vector3(1, 10, 0)
	prediction.receive(body, true, 12, 0, baseline, 10, true)
	var delta := 1.0 / Engine.physics_ticks_per_second
	var acknowledged: MovementState
	for tick in range(1, 14):
		await physics_frame
		var command := NetworkInput.new()
		command.sequence = tick
		command.axis = Vector2.RIGHT
		command.observed_tick = 12
		prediction.queue_input(command)
		prediction.predict(body, delta)
		if tick == 3:
			acknowledged = body.capture_state()
	var predicted := body.capture_state()
	_check(predicted.position.x > baseline.position.x, "Movement precedes server confirmation")
	acknowledged.position.z += 0.6
	prediction.receive(body, true, 15, 3, acknowledged, 10, true)
	prediction.predict(body, delta)
	var corrected := predicted.position + Vector3(0, 0, 0.6)
	_check(body.position.is_equal_approx(corrected), "Replays ten unacknowledged commands")
	prediction.predict(body, delta)
	_check(body.position.is_equal_approx(corrected), "Same-tick prediction is idempotent")

	var spawn := MovementState.new()
	spawn.position = Vector3(0, 4, 1)
	prediction.observe_life(body, 30, 30, true)
	prediction.receive(body, true, 27, 8, acknowledged, 10, false)
	prediction.predict(body, delta)
	_check(body.position.is_equal_approx(corrected), "Delayed prior-life packet ignored")
	prediction.receive(body, true, 30, 8, spawn, 30, true)
	prediction.predict(body, delta)
	_check(body.position == spawn.position, "Respawn discards prior-life inputs")

	var remote := Motion.new()
	var a := MovementState.new()
	var b := MovementState.new()
	a.yaw = deg_to_rad(170)
	b.yaw = deg_to_rad(-170)
	b.position = Vector3(0.9, 0, 0)
	remote.receive(body, false, 33, 0, a, 30, true)
	remote.receive(body, false, 39, 0, b, 30, true)
	remote.interpolate(body, 36.0)
	_check(is_equal_approx(body.position.x, 0.45), "Interpolates across a missed snapshot")
	_check(is_equal_approx(absf(body.rotation.y), PI), "Interpolates yaw across the short arc")
	remote.interpolate(body, 50.0)
	_check(body.position == b.position, "Holds latest pose without extrapolation")
	remote.receive(body, false, 51, 0, spawn, 51, true)
	remote.interpolate(body, 47.0)
	_check(body.position == spawn.position, "Remote respawn has no trail")
	if not _failed:
		print("PASS: prediction, correction, lifecycle changes and interpolation")
	quit(1 if _failed else 0)


func _check(passed: bool, description: String) -> void:
	if not passed:
		printerr("FAIL: " + description)
		_failed = true
