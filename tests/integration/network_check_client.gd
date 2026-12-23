extends SceneTree

var _session: NetworkSession
var _peers: Dictionary[int, Vector3] = {}
var _removed: int = 0
var _acknowledged: int = 0
var _moved: Dictionary[int, bool] = {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2:
		_fail("Expected a UDP port and a client role")
		return
	var leave_first := args[1] == "leave-first"
	_session = NetworkSession.new()
	_session.name = "NetworkSession"
	_session.player_joined.connect(_on_player_joined)
	_session.player_left.connect(_on_player_left)
	_session.snapshot_received.connect(_on_snapshot_received)
	_session.connection_ended.connect(_fail)
	root.add_child(_session)
	if _session.start_client("127.0.0.1", args[0].to_int(), false) != OK:
		_fail("Could not start headless client")
		return
	var saw_both := false
	for tick in range(480):
		await physics_frame
		var own_id := root.multiplayer.get_unique_id()
		if _peers.has(own_id):
			_session.send_input(Vector2(0, -1), 0.0, false, false, false)
		saw_both = saw_both or _moved.size() == 2
		if saw_both and _acknowledged > 5 and (leave_first or _removed == 1):
			_session.disconnect_client()
			print("PASS: %s observed both authoritative players moving" % args[1])
			if not leave_first:
				print("PASS: remaining client observed player removal")
			quit()
			return
	_fail("Timed out waiting for authoritative movement or disconnect")


func _on_player_joined(peer_id: int) -> void:
	_peers[peer_id] = _session.get_player(peer_id).position


func _on_player_left(peer_id: int) -> void:
	_peers.erase(peer_id)
	_removed += 1


func _on_snapshot_received(peer_id: int, _tick: int, acknowledged: int, state: MovementState) -> void:
	if peer_id == root.multiplayer.get_unique_id():
		_acknowledged = acknowledged
	if _peers.has(peer_id) and _peers[peer_id].z - state.position.z > 1.0:
		_moved[peer_id] = true


func _fail(message: String) -> void:
	printerr("FAIL: " + message)
	quit(1)
