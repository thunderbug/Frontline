extends SceneTree

var _server: NetworkSession
var _clients: Array[NetworkSession] = []
var _failed: bool = false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var port := 24631 if args.is_empty() else args[0].to_int()
	_server = _new_session()
	if _server.start_server("127.0.0.1", port) != OK:
		_fail("Could not start the loopback class server")
		quit(1)
		return
	for index in 3:
		var client := _new_session()
		_clients.append(client)
		if client.start_client("127.0.0.1", port, false) != OK:
			_fail("Could not connect class test client %d" % index)
			quit(1)
			return
		await _frames(18)
	await _frames(15)

	var medic := _clients[0]
	var ember := _clients[1]
	var tide := _clients[2]
	var medic_id := medic.multiplayer.get_unique_id()
	var ember_id := ember.multiplayer.get_unique_id()
	var tide_id := tide.multiplayer.get_unique_id()
	var ally := _server.get_combat(tide_id)
	var enemy := _server.get_combat(ember_id)
	if ally == null or enemy == null or medic.get_combat(medic_id) == null:
		_fail("Expected all three clients to spawn")
		quit(1)
		return

	await _act(medic, 18, ClassDefinition.Role.MEDIC)
	var medic_state := medic.get_combat(medic_id)
	_check(medic_state.role == ClassDefinition.Role.MEDIC, "Class change replicates to the client")
	await _act(medic, 18, -1, false, false, 0)
	_check(medic_state.active_weapon == 1, "Medic cannot switch to the Soldier rifle")
	_check(ally.active_weapon == 0, "Soldier starts with the rifle")

	await _act(tide, 18, ClassDefinition.Role.ENGINEER)
	await _act(ember, 18, ClassDefinition.Role.ENGINEER)
	_place(medic_id, Vector3(0, 0.02, 4))
	_place(tide_id, Vector3(0, 0.02, 3))
	_place(ember_id, Vector3(0.1, 0.02, 3))
	ally.health = 40
	enemy.health = 40
	await _act(medic, 18, -1, true)
	_check(medic_state.packs_used == 1, "Pack deployment consumes one charge")
	_check(medic.get_combat(tide_id).health == 75, "Teammate collects a replicated health pack")
	_check(enemy.health == 40, "Enemy cannot pick up a teammate's pack")
	await _act(medic, 90, -1, true)
	_check(medic_state.packs_used == 2, "Medic cannot deploy more than two packs per life")

	var magazine := ally.magazines[1] - 3
	ally.magazines[1] = magazine
	ally.health = 0
	ally.respawn_tick = 100000
	await _frames(55)
	await _act(medic, 18, -1, false, true, -1, 0.0, -0.8)
	_check(medic.get_combat(tide_id).health == 45 and ally.respawn_tick == 0, "Revive cancels the ally's wave respawn")
	_check(ally.magazines[1] == magazine, "Revive preserves ammunition")

	_place(tide_id, Vector3(0, 0.02, 1.4))
	_place(ember_id, Vector3(0, 0.02, -1.4))
	await _act(ember, 75, -1, true, false, -1, PI, -0.6)
	_check(ember.get_station_state() == ClassAbilities.Station.UNBUILT, "Ember cannot build the station")
	await _act(tide, 75, -1, true, false, -1, 0.0, -0.6)
	_check(tide.get_station_state() == ClassAbilities.Station.DAMAGED, "Tide Engineer builds the station")
	await _act(tide, 115, -1, true, false, -1, 0.0, -0.6)
	_check(tide.get_station_state() == ClassAbilities.Station.READY, "Tide Engineer repairs the station")
	await _act(tide, 115, -1, true, false, -1, 0.0, -0.6)
	_check(tide.get_station_state() == ClassAbilities.Station.ARMED, "Tide Engineer arms the practice charge")
	await _act(ember, 75, -1, true, false, -1, PI, -0.6)
	_check(tide.get_station_state() == ClassAbilities.Station.READY, "Ember Engineer defuses the practice charge")

	if not _failed:
		print("PASS: class selection, Soldier loadout, Medic healing and revival, Engineer interactions")
	for client: NetworkSession in _clients:
		client.disconnect_client()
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


func _act(
	client: NetworkSession, count: int, role: int, ability: bool = false, revive: bool = false,
	weapon: int = -1, yaw: float = 0.0, pitch: float = 0.0
) -> void:
	for index in count:
		await physics_frame
		client.send_input(Vector2.ZERO, yaw, false, false, false, pitch, false, false, weapon, role, ability, revive)
	await _frames(6)


func _place(peer_id: int, position: Vector3) -> void:
	var state := MovementState.new()
	state.position = position
	_server.get_player(peer_id).restore_state(state)


func _check(passed: bool, description: String) -> void:
	if not passed:
		_fail(description)


func _fail(description: String) -> void:
	_failed = true
	printerr("FAIL: " + description)
