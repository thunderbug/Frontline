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

	await _check_expansion_classes(medic, tide, ember)
	if not _failed:
		print("PASS: class selection, Soldier loadout, Medic healing and revival, Engineer interactions, Support resupply and Scout sightings")
	for client: NetworkSession in _clients:
		client.disconnect_client()
	await _frames(6)
	quit(1 if _failed else 0)


func _check_expansion_classes(support: NetworkSession, scout: NetworkSession, enemy: NetworkSession) -> void:
	var support_id := support.multiplayer.get_unique_id()
	var scout_id := scout.multiplayer.get_unique_id()
	var enemy_id := enemy.multiplayer.get_unique_id()
	_place(support_id, CombatMatch.spawn_for(0))
	_place(scout_id, CombatMatch.spawn_for(2))
	await _act(support, 18, ClassDefinition.Role.SUPPORT)
	await _act(scout, 18, ClassDefinition.Role.SCOUT)
	var support_state := _server.get_combat(support_id)
	var scout_state := _server.get_combat(scout_id)
	var enemy_state := _server.get_combat(enemy_id)
	_check(support.get_combat(support_id).role == ClassDefinition.Role.SUPPORT, "Support selection replicates")
	_check(scout.get_combat(scout_id).role == ClassDefinition.Role.SCOUT, "Scout selection replicates")
	_check(support_state.active_weapon == 1 and scout_state.active_weapon == 1, "Expansion classes use the SMG")

	_place(support_id, Vector3(0, 0.02, 4))
	_place(scout_id, Vector3(0, 0.02, 3))
	_place(enemy_id, Vector3(0, 0.02, 2.6))
	var reserve_cap := CombatPlayer.WEAPONS[1].starting_reserve
	scout_state.reserve[1] = reserve_cap
	enemy_state.reserve[1] = 0
	await _act(support, 18, -1, true)
	_check(support_state.ammo_charges_used == 0, "Full reserve and opposing players do not consume a charge")
	scout_state.reserve[1] = reserve_cap - 2
	var magazine := scout_state.magazines[1]
	await _act(support, 18, -1, true)
	_check(support.get_combat(support_id).ammo_charges_used == 1, "Support charges replicate")
	_check(scout.get_combat(scout_id).reserve[1] == reserve_cap, "Allied resupply caps reserve")
	_check(scout_state.magazines[1] == magazine and enemy_state.reserve[1] == 0, "Resupply leaves magazines and opposing reserve alone")
	scout_state.reserve[1] = 0
	await _act(support, 80, -1, true)
	_check(support_state.ammo_charges_used == 2, "Support can use the second charge")
	scout_state.reserve[1] = 0
	await _act(support, 80, -1, true)
	_check(scout_state.reserve[1] == 0, "Support cannot exceed the per-life limit")

	_place(scout_id, Vector3(8, 0.02, 2))
	_place(enemy_id, Vector3(8, 0.02, -7))
	await _act(scout, 18, -1, true)
	_check(not support.has_scout_sighting(), "World cover blocks Scout line of sight")
	_place(scout_id, Vector3(0, 0.02, 3))
	_place(enemy_id, Vector3(0, 0.02, -2))
	await _act(scout, 18, -1, true, false, -1, PI * 0.5)
	_check(not support.has_scout_sighting(), "Scout must aim at the target")
	await _act(scout, 18, -1, true, false, -1, 0.0, -0.05)
	_check(support.has_scout_sighting() and scout.has_scout_sighting(), "Sighting reaches both teammates")
	_check(not enemy.has_scout_sighting(), "Sighting is not sent to opposing clients")
	var sighting := support.scout_sighting_position
	_check(sighting.distance_to(Vector3(0, 1.35, -2)) < 0.1, "Sighting marks the observed position")
	_place(enemy_id, Vector3(3, 0.02, -2))
	await _frames(18)
	_check(support.scout_sighting_position == sighting, "Sighting does not track enemy movement")
	await _frames(245)
	_check(not support.has_scout_sighting(), "Sighting expires")

	var telemetry := preload("res://scripts/networking/server_telemetry.gd").new()
	var result := ObjectiveRound.new()
	result.phase = ObjectiveRound.Phase.RESULT
	result.winner = 0
	var roster: Dictionary[int, CombatPlayer] = {
		support_id: support_state, scout_id: scout_state, enemy_id: enemy_state,
	}
	telemetry.round_changed(300, result, ObjectiveRound.Phase.ACTIVE, result.objective, roster, PackedInt32Array([0, 0]))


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
