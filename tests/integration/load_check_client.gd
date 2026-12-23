extends SceneTree

var _session: NetworkSession
var _acknowledged: int = 0
var _snapshot_tick: int = 0
var _max_snapshot_gap: int = 0
var _spawn_position: Vector3
var _moved: bool = false
var _players_seen: int = 0
var _roster: Dictionary[int, bool] = {}
var _first_result: bool = false
var _slot: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 3:
		_fail("Expected a UDP port, client slot and peer count")
		return
	_slot = args[1].to_int()
	var client_count := args[2].to_int()
	_session = NetworkSession.new()
	_session.name = "NetworkSession"
	_session.player_joined.connect(_on_player_joined)
	_session.player_left.connect(_on_player_left)
	_session.snapshot_received.connect(_on_snapshot)
	_session.connection_ended.connect(_fail)
	root.add_child(_session)
	if _session.start_client("127.0.0.1", args[0].to_int(), false) != OK:
		_fail("Could not start load client")
		return
	for tick in 1500:
		await physics_frame
		var own_id := root.multiplayer.get_unique_id()
		var player := _session.get_combat(own_id)
		var objective := _session.get_objective_round()
		if player == null or objective == null:
			continue
		var heading := CombatMatch.spawn_yaw(player.team)
		var step := floori(float(tick + _slot * 13) / 36.0) % 4
		var axis := [Vector2.LEFT, Vector2.UP, Vector2.RIGHT, Vector2.DOWN][step] as Vector2
		_session.send_input(
			axis, heading, tick % 97 == 0, tick % 83 < 24, tick % 109 < 12,
			0.0, tick % 11 < 3, tick % 113 == 0, -1, _slot % 3, tick % 137 == 0
		)
		if objective.number == 1 and objective.phase == ObjectiveRound.Phase.RESULT:
			_first_result = objective.winner == ObjectiveRound.DEFENDERS
		if objective.number == 2 and objective.phase == ObjectiveRound.Phase.ACTIVE:
			if not _first_result or _players_seen != client_count or not _moved or _acknowledged < 120:
				_fail("Missing full roster, active movement, acknowledged inputs or round result")
				return
			if _max_snapshot_gap > Engine.physics_ticks_per_second:
				_fail("Authoritative snapshots stalled for more than one second")
				return
			print("PASS: client %d roster=%d acknowledged=%d max_snapshot_gap_ticks=%d" % [
				_slot, _players_seen, _acknowledged, _max_snapshot_gap,
			])
			_session.disconnect_client()
			quit()
			return
	_fail("Timed out before seeing the second active round")


func _on_player_joined(peer_id: int) -> void:
	_roster[peer_id] = true
	_players_seen = maxi(_players_seen, _roster.size())
	if peer_id == root.multiplayer.get_unique_id():
		_spawn_position = _session.get_player(peer_id).position


func _on_player_left(peer_id: int) -> void:
	_roster.erase(peer_id)


func _on_snapshot(peer_id: int, tick: int, acknowledged: int, state: MovementState) -> void:
	if peer_id != root.multiplayer.get_unique_id():
		return
	if _snapshot_tick > 0:
		_max_snapshot_gap = maxi(_max_snapshot_gap, tick - _snapshot_tick)
	_snapshot_tick = tick
	_acknowledged = acknowledged
	_moved = _moved or state.position.distance_to(_spawn_position) > 0.8


func _fail(message: String) -> void:
	printerr("FAIL: client %d %s" % [_slot, message])
	quit(1)
