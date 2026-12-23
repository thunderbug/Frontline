extends SceneTree

var _session: NetworkSession
var _peers: Array[int] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var shooter := args[1] == "leave-first"
	_session = NetworkSession.new()
	_session.name = "NetworkSession"
	_session.player_joined.connect(_peers.append)
	_session.player_left.connect(_peers.erase)
	_session.connection_ended.connect(_fail)
	root.add_child(_session)
	if _session.start_client("127.0.0.1", args[0].to_int(), false) != OK:
		_fail("Could not start headless combat client")
		return
	var defeated := false
	var reloaded := false
	var fired := false
	var switched := false
	for tick in range(720):
		await physics_frame
		var my_id := root.multiplayer.get_unique_id()
		var me := _session.get_combat(my_id)
		if me == null or _peers.size() != 2 or me.life_start == 0:
			continue
		var other_id := _peers[0] if _peers[1] == my_id else _peers[1]
		var opponent := _session.get_combat(other_id)
		if opponent.life_start == 0:
			continue
		var victim := opponent if shooter else me
		defeated = defeated or victim.deaths > 0
		if shooter:
			var eye := _session.get_player(my_id).global_position + Vector3.UP * PlayerMovement.STANDING_EYE
			var direction := _session.get_player(other_id).global_position + Vector3.UP * 0.85 - eye
			var yaw := atan2(-direction.x, -direction.z)
			var pitch := atan2(direction.y, Vector2(direction.x, direction.z).length())
			switched = switched or me.active_weapon == 1
			fired = fired or me.magazines[1] < CombatPlayer.WEAPONS[1].capacity
			reloaded = fired and me.magazines[1] == CombatPlayer.WEAPONS[1].capacity and me.reserve[1] < CombatPlayer.WEAPONS[1].starting_reserve
			_session.send_input(Vector2.ZERO, yaw, false, false, false, pitch, not defeated, defeated, 1)
		else:
			_session.send_input(Vector2.ZERO, 0.0, false, false, false)
		if defeated and victim.is_alive() and victim.health == 100:
			var winner := me if shooter else opponent
			if winner.kills != 1 or _session.get_team_score(winner.team) != 1 or winner.hits < 6:
				_fail("Unexpected authoritative kill, hits or team score")
				return
			if shooter and not (switched and fired and reloaded):
				_fail("Expected the SMG to switch, consume ammunition and reload")
				return
			print("PASS: %s observed authoritative combat and a wave respawn" % args[1])
			if shooter:
				print("PASS: SMG selection, damage, magazine use and reload")
			await create_timer(0.35).timeout
			_session.disconnect_client()
			quit()
			return
	_fail("Timed out waiting for authoritative combat and respawn")


func _fail(message: String) -> void:
	printerr("FAIL: " + message)
	quit(1)
