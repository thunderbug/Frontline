extends SceneTree

var _server: NetworkSession
var _failed: bool = false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var rules := ObjectiveRules.new()
	rules.warmup_seconds = 1.4
	rules.round_seconds = 6.0
	rules.result_seconds = 0.6
	rules.build_seconds = 0.2
	rules.arm_seconds = 0.2
	rules.defuse_seconds = 0.2
	rules.fuse_seconds = 1.2
	var args := OS.get_cmdline_user_args()
	var port := 24633 if args.is_empty() else args[0].to_int()

	_server = _new_session()
	if _server.start_server("127.0.0.1", port, rules) != OK:
		printerr("FAIL: server could not listen on loopback")
		quit(1)
		return
	var ember := _new_session()
	if ember.start_client("127.0.0.1", port, false) != OK:
		quit(1)
		return
	await _frames(18)
	var ember_id := ember.multiplayer.get_unique_id()
	_check(ember.get_objective_round() != null, "Server selects objective map for connecting client")
	for index in 12:
		await physics_frame
		ember.send_input(Vector2.ZERO, 0.0, false, false, false, 0.0, false, false, -1, 2, false, false, 1)
	await _frames(6)
	var ember_player := ember.get_combat(ember_id)
	_check(ember_player != null and ember_player.team == 1, "Team selection replicates in warm-up")
	if _failed:
		quit(1)
		return

	var tide := _new_session()
	if tide.start_client("127.0.0.1", port, false) != OK:
		quit(1)
		return
	await _frames(20)
	var tide_id := tide.multiplayer.get_unique_id()
	var current := tide.get_objective_round()
	_check(current != null and current.phase == ObjectiveRound.Phase.WARMUP, "A player on each team starts warm-up")
	_check(tide.get_combat(tide_id).team == 0, "New player fills open Tide slot")
	if _failed:
		quit(1)
		return
	for index in 75:
		await physics_frame
		tide.send_input(Vector2.ZERO, 0.0, false, false, false, 0.0, false, false, -1, 2)
		ember.send_input(Vector2.ZERO, PI, false, false, false, 0.0, false, false, -1, 2)
	_check(current.phase == ObjectiveRound.Phase.ACTIVE, "Round enters active play")
	_check(current.needed_work() == 12, "HUD work total follows server rules")
	_check(not _has_bridge(), "Bridge crossing starts without collision")

	_place(ember_id, Vector3(-0.75, 0.02, 6))
	await _work(ember, 19, 0.0, -0.53)
	_check(current.objective == ObjectiveRound.Objective.BRIDGE, "Defender cannot build the bridge")
	_place(tide_id, Vector3(0.75, 0.02, 6))
	await _work(tide, 4, 0.0, -0.53)
	_check(current.objective == ObjectiveRound.Objective.BRIDGE and current.progress > 0, "Bridge shows staged construction progress")
	_check(not _has_bridge(), "Bridge remains closed while construction is in progress")
	await _work(tide, 24, 0.0, -0.53)
	_check(current.objective == ObjectiveRound.Objective.TARGET, "Attacker builds bridge and unlocks target")
	_check(_has_bridge(), "Built bridge adds physical crossing")

	_place(tide_id, Vector3(0.75, 0.02, -11.6))
	await _work(tide, 24, 0.0, -0.50)
	_check(current.objective == ObjectiveRound.Objective.ARMED, "Attacker arms the relay")
	_place(ember_id, Vector3(0.9, 0.02, -12.1))
	await _work(ember, 24, 0.73, -0.51)
	_check(current.objective == ObjectiveRound.Objective.TARGET, "Defender defuses the relay")
	await _work(tide, 24, 0.0, -0.50)
	await _frames(67)
	_check(current.phase == ObjectiveRound.Phase.RESULT and current.winner == 0, "Fuse expiry declares attacker victory")
	_check(ember.get_objective_round().winner == current.winner, "Both clients receive the result")
	await _frames(48)
	_check(current.number == 2 and current.objective == ObjectiveRound.Objective.BRIDGE, "Next round resets bridge and objective")
	_check(not _has_bridge(), "Next round removes the bridge collider")

	for index in 450:
		if current.phase == ObjectiveRound.Phase.RESULT:
			break
		await physics_frame
	_check(current.phase == ObjectiveRound.Phase.RESULT and current.winner == 1, "Round deadline declares defender victory")
	if not _failed:
		print("PASS: Siltworks team selection, bridge, arm, defuse, both winners and restart")
	tide.disconnect_client()
	ember.disconnect_client()
	await _frames(6)
	quit(1 if _failed else 0)


func _new_session() -> NetworkSession:
	var branch := Node3D.new()
	root.add_child(branch)
	set_multiplayer(SceneMultiplayer.new(), branch.get_path())
	var session := NetworkSession.new()
	session.name = "NetworkSession"
	branch.add_child(session)
	return session


func _frames(count: int) -> void:
	for index in count:
		await physics_frame


func _work(client: NetworkSession, count: int, yaw: float, pitch: float) -> void:
	for index in count:
		await physics_frame
		client.send_input(Vector2.ZERO, yaw, false, false, false, pitch, false, false, -1, -1, true)
	await _frames(5)


func _place(peer_id: int, position: Vector3) -> void:
	var state := MovementState.new()
	state.position = position
	_server.get_player(peer_id).restore_state(state)


func _has_bridge() -> bool:
	var query := PhysicsRayQueryParameters3D.create(Vector3.UP, Vector3.DOWN, CombatMatch.WORLD_LAYER)
	return not _server.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _check(passed: bool, description: String) -> void:
	if not passed:
		_failed = true
		printerr("FAIL: " + description)
