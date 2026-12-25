extends Node3D
class_name NetworkSession

signal player_joined(peer_id: int)
signal player_left(peer_id: int)
signal snapshot_received(peer_id: int, tick: int, acknowledged: int, state: MovementState)
signal combat_updated(tick: int)
signal connection_ended(reason: String)

const BODY := preload("res://scenes/player/movement_body.tscn")
const LOCAL_VIEW := preload("res://scenes/player/local_view.tscn")
const Arena := preload("res://scripts/networking/network_arena.gd")
const Telemetry := preload("res://scripts/networking/server_telemetry.gd")
const ClientMotion := preload("res://scripts/networking/client_motion.gd")
const MapRegistry := preload("res://scripts/maps/map_registry.gd")
const MapPackageScript := preload("res://scripts/maps/map_package.gd")
const MapDownloaderScript := preload("res://scripts/maps/map_downloader.gd")
const SERVER_ID: int = 1
const MAX_PLAYERS: int = 12
const DEFAULT_PORT: int = 24580
const SNAPSHOT_INTERVAL: int = 3
const INTERPOLATION_DELAY: int = SNAPSHOT_INTERVAL + 1
const SNAPSHOT_WIDTH: int = 12
const COMBAT_FIELDS: int = 16
const COMBAT_WIDTH: int = COMBAT_FIELDS + WeaponDefinition.Slot.COUNT
const MAGAZINE_BITS: int = 8
const ENET_CHANNELS: int = 3
const INPUT_REDUNDANCY: int = 6
const MAX_PENDING_INPUTS: int = 12
const INPUT_TIMEOUT_TICKS: int = 10

class PlayerSlot:
	var body: PlayerMovement
	var motion: ClientMotion
	var spawn_index: int = 0
	var input := NetworkInput.new()
	var pending: Dictionary[int, NetworkInput] = {}
	var last_input_tick: int = 0
	var is_bot: bool = false

var _players: Dictionary[int, PlayerSlot] = {}
var _combat_players: Dictionary[int, CombatPlayer] = {}
var _bodies: Dictionary[int, PlayerMovement] = {}
var _combat := CombatMatch.new()
var _abilities := ClassAbilities.new()
var _round: ObjectiveRound
var _objective_arena
var _station_visual: MeshInstance3D
var _pack_visuals: Array[MeshInstance3D] = []
var _sighting_marker: Label3D
var _sighting_expiry_ms: int = 0
var scout_sighting_position: Vector3
var _server: bool = false
var _peer: ENetMultiplayerPeer
var _server_tick: int = 0
var _latest_snapshot: int = 0
var _render_tick: float = 0.0
var _playback_speed: float = 1.0
var _latest_combat_snapshot: int = 0
var _local_sequence: int = 0
var _recent_inputs: Array[NetworkInput] = []
var _show_client: bool = false
var _hud: CombatHud
var _telemetry: Telemetry
var _map_package_info: Dictionary = {}
var _map_downloader
var _map_id: String = MapRegistry.DEFAULT_MAP_ID
var _map_definition


func start_server(
	bind_ip: String, port: int, objective_rules: ObjectiveRules = null, telemetry: bool = false,
	bots: int = 0, map_package = null, map_id: String = MapRegistry.DEFAULT_MAP_ID
) -> Error:
	var peer := ENetMultiplayerPeer.new()
	peer.set_bind_ip(bind_ip)
	var result := peer.create_server(port, MAX_PLAYERS, ENET_CHANNELS)
	if result != OK:
		return result
	_server = true
	_map_id = MapRegistry.normalize_map_id(map_id)
	_map_definition = MapRegistry.definition(_map_id)
	set_process(false)
	if telemetry:
		_telemetry = Telemetry.new()
	if objective_rules != null:
		_round = ObjectiveRound.new()
		_round.rules = objective_rules
		_round.configure_map(_map_definition)
	if map_package != null:
		var map_error: String = map_package.validate()
		if not map_error.is_empty():
			return ERR_INVALID_DATA
		_map_package_info = map_package.to_dictionary()
	_add_arena()
	_add_bots(bots)
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	_install_peer(peer)
	print("Frontline server listening on %s:%d/udp" % [bind_ip, port])
	return OK


func start_client(address: String, port: int, show_client: bool) -> Error:
	var peer := ENetMultiplayerPeer.new()
	var result := peer.create_client(address, port, ENET_CHANNELS)
	if result != OK:
		return result
	_show_client = show_client
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)
	_install_peer(peer)
	return OK


func _install_peer(peer: ENetMultiplayerPeer) -> void:
	var scene_multiplayer := multiplayer as SceneMultiplayer
	scene_multiplayer.server_relay = false
	_peer = peer
	multiplayer.multiplayer_peer = _peer


func _add_arena() -> void:
	if has_node("Arena"):
		return
	var arena: Arena
	if _round != null:
		_objective_arena = MapRegistry.arena(_map_id, _show_client)
		arena = _objective_arena
	else:
		arena = Arena.new()
	arena.name = "Arena"
	arena.show_geometry = _show_client
	add_child(arena)
	if _show_client and _round == null:
		_station_visual = _add_marker(Vector3(0.7, 1.3, 0.7), Color.GOLD)
		_station_visual.position = ClassAbilities.STATION_POSITION


func get_player(peer_id: int) -> PlayerMovement:
	return _bodies.get(peer_id)


func get_combat(peer_id: int) -> CombatPlayer:
	return _combat_players.get(peer_id)


func get_team_score(team: int) -> int:
	return _combat.team_score[team]


func get_player_count() -> int:
	return _players.size()


func get_team_counts() -> Vector2i:
	var counts := Vector2i.ZERO
	for player: CombatPlayer in _combat_players.values():
		if player.team == 0:
			counts.x += 1
		elif player.team == 1:
			counts.y += 1
	return counts


func get_map_definition() -> MapDefinition:
	return _map_definition


func _on_peer_connected(peer_id: int) -> void:
	var index := _available_spawn()
	_add_player(peer_id, _spawn_position(index), index)
	_combat_players[peer_id].begin_life(_server_tick + 1)
	_announce_join.call_deferred(peer_id)
	print("Player %d joined (%d/%d)" % [peer_id, _players.size(), MAX_PLAYERS])


func _add_bots(count: int) -> void:
	for index in mini(count, MAX_PLAYERS):
		var bot_id := -(index + 1)
		var spawn_index := _available_spawn()
		if spawn_index < 0:
			break
		var slot := _add_player(bot_id, _spawn_position(spawn_index), spawn_index)
		slot.is_bot = true
		_combat_players[bot_id].begin_life(_server_tick + 1)
		print("Bot %d joined (%d/%d)" % [abs(bot_id), _players.size(), MAX_PLAYERS])


func _available_spawn(team: int = -1) -> int:
	var used: Array[int] = []
	for slot: PlayerSlot in _players.values():
		used.append(slot.spawn_index)
	for index in MAX_PLAYERS:
		if not used.has(index) and (team < 0 or index % 2 == team):
			return index
	return -1


func _spawn_position(index: int) -> Vector3:
	return _map_definition.spawn_for(index) if _round != null and _map_definition != null else CombatMatch.spawn_for(index)


func _on_peer_disconnected(peer_id: int) -> void:
	_remove_player(peer_id)
	if _round != null and _players.is_empty():
		var rules := _round.rules
		_round = ObjectiveRound.new()
		_round.rules = rules
		_round.configure_map(_map_definition)
		_reset_round()
	_announce_leave.call_deferred(peer_id)
	print("Player %d left (%d/%d)" % [peer_id, _players.size(), MAX_PLAYERS])


func _announce_join(peer_id: int) -> void:
	# Wait until ENet finishes polling so a batch of joins and leaves has a stable roster.
	if not _players.has(peer_id):
		return
	_configure_objective.rpc_id(peer_id, _round != null, _map_id)
	_receive_map_manifest.rpc_id(peer_id, _map_package_info)
	for other_id: int in _players:
		if other_id != peer_id:
			if other_id > 0:
				_spawn_player.rpc_id(other_id, peer_id, _players[peer_id].body.position, _players[peer_id].spawn_index)
		_spawn_player.rpc_id(peer_id, other_id, _players[other_id].body.position, _players[other_id].spawn_index)


func _announce_leave(peer_id: int) -> void:
	for other_id: int in _players:
		if other_id > 0:
			_despawn_player.rpc_id(other_id, peer_id)


@rpc("authority", "call_remote", "reliable")
func _configure_objective(enabled: bool, map_id: String) -> void:
	if enabled:
		_map_id = MapRegistry.normalize_map_id(map_id)
		_map_definition = MapRegistry.definition(_map_id)
		_round = ObjectiveRound.new()
		_round.configure_map(_map_definition)
	_add_arena()


@rpc("authority", "call_remote", "reliable")
func _receive_map_manifest(manifest: Dictionary) -> void:
	if manifest.is_empty() or not _show_client:
		return
	var package = MapPackageScript.from_dictionary(manifest)
	var reason: String = package.validate()
	if not reason.is_empty():
		printerr("Rejected map manifest: %s" % reason)
		return
	print("Server map: %s %s" % [package.display_name, package.version])
	_map_downloader = MapDownloaderScript.new()
	_map_downloader.completed.connect(_on_map_downloaded)
	_map_downloader.failed.connect(func(message: String) -> void: printerr(message))
	add_child(_map_downloader)
	_map_downloader.download(package)


func _on_map_downloaded(package, entry_scene: String) -> void:
	print("Map package ready: %s (%s)" % [package.display_name, entry_scene])


func _add_player(peer_id: int, spawn: Vector3, index: int) -> PlayerSlot:
	var body := BODY.instantiate() as PlayerMovement
	body.name = "Peer_%d" % peer_id
	body.position = spawn
	body.rotation.y = CombatMatch.spawn_yaw(index)
	var slot := PlayerSlot.new()
	slot.body = body
	slot.spawn_index = index
	slot.input.yaw = body.rotation.y
	var combat_player := CombatPlayer.new()
	combat_player.team = index % 2
	_combat_players[peer_id] = combat_player
	_bodies[peer_id] = body
	_players[peer_id] = slot
	add_child(body)
	if _server:
		CombatMatch.set_living_collision(body, true)
	else:
		CombatMatch.set_client_collision(body, true)
	return slot


func _remove_player(peer_id: int) -> void:
	if not _players.has(peer_id):
		return
	var body := _players[peer_id].body
	_players.erase(peer_id)
	_combat_players.erase(peer_id)
	_bodies.erase(peer_id)
	body.queue_free()
	player_left.emit(peer_id)


@rpc("authority", "call_remote", "reliable")
func _spawn_player(peer_id: int, spawn: Vector3, index: int) -> void:
	if _players.has(peer_id):
		return
	var slot := _add_player(peer_id, spawn, index)
	slot.motion = ClientMotion.new()
	if _show_client:
		if peer_id == multiplayer.get_unique_id():
			var view := LOCAL_VIEW.instantiate() as LocalPlayer
			view.network_controlled = true
			view.network_input.connect(send_input)
			slot.body.add_child(view)
			_hud = CombatHud.new()
			_hud.players = _combat_players
			_hud.bodies = _bodies
			_hud.local_id = peer_id
			add_child(_hud)
		else:
			var visual := FactionCharacter.new()
			visual.name = "RemoteVisual"
			slot.body.add_child(visual)
			visual.configure(_combat_players[peer_id].team, _combat_players[peer_id].role)
	player_joined.emit(peer_id)


@rpc("authority", "call_remote", "reliable")
func _despawn_player(peer_id: int) -> void:
	_remove_player(peer_id)


func send_input(
	axis: Vector2, yaw: float, jump: bool, sprint: bool, crouch: bool,
	pitch: float = 0.0, fire: bool = false, reload: bool = false, weapon: int = -1,
	role: int = -1, ability: bool = false, revive: bool = false, team: int = -1
) -> void:
	if _server or not _players.has(multiplayer.get_unique_id()):
		return
	_local_sequence += 1
	var input := NetworkInput.new()
	input.sequence = _local_sequence
	input.axis = axis
	input.yaw = wrapf(yaw, -PI, PI)
	input.jump = jump
	input.sprint = sprint
	input.crouch = crouch
	input.pitch = pitch
	input.fire = fire
	input.reload = reload
	input.weapon = weapon
	input.role = role
	input.ability = ability
	input.revive = revive
	input.team = team
	input.observed_tick = _latest_snapshot
	var local_id := multiplayer.get_unique_id()
	var slot := _players[local_id]
	if fire:
		# Aim at the displayed remote poses, subject to the server's rewind cap.
		var first_tick := mini(_combat_players[local_id].life_start, _latest_snapshot)
		input.observed_tick = clampi(roundi(_render_tick), first_tick, _latest_snapshot)
	slot.motion.queue_input(input)
	if Engine.is_in_physics_frame():
		slot.motion.predict(slot.body, get_physics_process_delta_time())
	_recent_inputs.push_back(input)
	if _recent_inputs.size() > INPUT_REDUNDANCY:
		_recent_inputs.pop_front()
	var packet := PackedFloat64Array()
	for command: NetworkInput in _recent_inputs:
		command.append_to(packet)
	_receive_inputs.rpc_id(SERVER_ID, packet)


@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func _receive_inputs(packet: PackedFloat64Array) -> void:
	if not _server or packet.size() > INPUT_REDUNDANCY * NetworkInput.WIDTH:
		return
	if packet.size() % NetworkInput.WIDTH != 0:
		return
	var peer_id := multiplayer.get_remote_sender_id()
	var slot: PlayerSlot = _players.get(peer_id)
	if slot == null:
		return
	var latest: NetworkInput
	for offset in range(0, packet.size(), NetworkInput.WIDTH):
		var input := NetworkInput.read(packet, offset)
		if input == null or input.sequence <= slot.input.sequence or input.observed_tick > _server_tick:
			continue
		if input.sequence <= slot.input.sequence + MAX_PENDING_INPUTS:
			if not slot.pending.has(input.sequence):
				slot.pending[input.sequence] = input
		elif latest == null or input.sequence > latest.sequence:
			latest = input
	# A long delivery gap should stop held movement without stranding the sequence counter.
	if latest != null and slot.pending.is_empty() and _server_tick - slot.last_input_tick > INPUT_TIMEOUT_TICKS:
		slot.pending[latest.sequence] = latest


func _physics_process(delta: float) -> void:
	if not _server:
		if not _players.is_empty():
			var local: PlayerSlot = _players.get(multiplayer.get_unique_id())
			if local != null:
				local.motion.predict(local.body, delta)
		return
	var started := Time.get_ticks_usec() if _telemetry != null else 0
	var previous_phase := _round.phase if _round != null else -1
	var previous_objective := _round.objective if _round != null else -1
	_server_tick += 1
	if _round != null and _round.advance(_server_tick, _has_both_teams()):
		_reset_round()
	var active := _round == null or _round.phase == ObjectiveRound.Phase.ACTIVE
	var actions: Dictionary[int, NetworkInput] = {}
	for peer_id: int in _players:
		var slot := _players[peer_id]
		var combat_player := _combat_players[peer_id]
		if slot.is_bot:
			slot.input = _bot_input(peer_id, combat_player)
			slot.last_input_tick = _server_tick
		if combat_player.respawn_tick > 0 and _server_tick >= combat_player.respawn_tick:
			_respawn_player(slot, combat_player)
		combat_player.advance(_server_tick, delta)
		if slot.is_bot:
			slot.body.simulate(slot.input.axis, slot.input.yaw, false, slot.input.sprint, false, delta)
			actions[peer_id] = slot.input
		elif _simulate_player(slot, delta, combat_player):
			actions[peer_id] = slot.input
		if _round != null and combat_player.is_alive() and _map_definition != null and slot.body.position.y < _map_definition.fall_y:
			if active:
				combat_player.health = 0
				combat_player.deaths += 1
				combat_player.reload_end = 0
				combat_player.respawn_tick = _combat.next_wave(_server_tick)
			else:
				_respawn_player(slot, combat_player)
	_combat.record_hitboxes(_server_tick, _bodies, _combat_players)
	for peer_id: int in actions:
		var command := actions[peer_id]
		if active and (command.fire or command.reload or command.weapon >= 0):
			var rtt: int = 0
			if peer_id > 0 and _peer.get_peer(peer_id) != null:
				rtt = _peer.get_peer(peer_id).get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME)
			_combat.resolve_shot(peer_id, command, _bodies[peer_id], _combat_players, _server_tick, rtt)
	for peer_id: int in actions:
		var command := actions[peer_id]
		if _round != null and command.team >= 0:
			_select_team(peer_id, command.team)
		if command.role >= 0 or command.ability or command.revive:
			var spawn := _spawn_position(_players[peer_id].spawn_index)
			_abilities.handle(peer_id, command, spawn, _server_tick, _bodies, _combat_players, _round)
	_abilities.advance(_server_tick, _bodies, _combat_players)
	if _objective_arena != null:
		_objective_arena.update_objective(_round.objective, _round.progress, _round.needed_work())
	for peer_id: int in _players:
		var body := _bodies[peer_id]
		if body.collision_layer != 0 and not _combat_players[peer_id].is_alive():
			CombatMatch.set_living_collision(body, false)
	if _server_tick % SNAPSHOT_INTERVAL == 0 and not _players.is_empty():
		_send_snapshot()
		_send_combat_snapshot()
	if _telemetry != null:
		_telemetry.sample(_server_tick, Time.get_ticks_usec() - started, _players.size(), _peer.host)
		if _round != null and (_round.phase != previous_phase or _round.objective != previous_objective):
			_telemetry.round_changed(
				_server_tick, _round, previous_phase, previous_objective, _combat_players, _combat.team_score
			)


func get_objective_round() -> ObjectiveRound:
	return _round


func _has_both_teams() -> bool:
	var teams := 0
	for player: CombatPlayer in _combat_players.values():
		teams |= 1 << player.team
	return teams == 3


func _select_team(peer_id: int, team: int) -> void:
	if _round.phase == ObjectiveRound.Phase.ACTIVE or _combat_players[peer_id].team == team:
		return
	var index := _available_spawn(team)
	if index >= 0:
		var slot := _players[peer_id]
		var player := _combat_players[peer_id]
		slot.spawn_index = index
		player.team = team
		_respawn_player(slot, player)


func _reset_round() -> void:
	_combat = CombatMatch.new()
	_abilities = ClassAbilities.new()
	for peer_id: int in _players:
		var player := _combat_players[peer_id]
		player.kills = 0
		player.deaths = 0
		player.shots = 0
		player.hits = 0
		_respawn_player(_players[peer_id], player)
	_objective_arena.update_objective(_round.objective, _round.progress, _round.needed_work())


func _respawn_player(slot: PlayerSlot, player: CombatPlayer) -> void:
	player.begin_life(_server_tick)
	var state := MovementState.new()
	state.position = _spawn_position(slot.spawn_index)
	state.yaw = CombatMatch.spawn_yaw(slot.spawn_index)
	slot.body.restore_state(state)
	CombatMatch.set_living_collision(slot.body, true)
	slot.pending.clear()
	slot.input.axis = Vector2.ZERO
	slot.input.yaw = state.yaw
	slot.input.sprint = false
	slot.input.crouch = false


func _simulate_player(slot: PlayerSlot, delta: float, player: CombatPlayer) -> bool:
	var next_sequence := NetworkInput.MAX_SEQUENCE + 1
	for sequence: int in slot.pending:
		next_sequence = mini(next_sequence, sequence)
	var has_command := slot.pending.has(next_sequence)
	if has_command:
		slot.input = slot.pending[next_sequence]
		slot.pending.erase(next_sequence)
		slot.last_input_tick = _server_tick
	if not player.is_alive():
		return has_command
	var command := slot.input
	var current_life := command.observed_tick >= player.life_start
	var active := current_life and _server_tick - slot.last_input_tick <= INPUT_TIMEOUT_TICKS
	slot.body.simulate(
		command.axis if active else Vector2.ZERO, command.yaw if current_life else slot.body.rotation.y,
		active and has_command and command.jump,
		active and command.sprint, active and command.crouch, delta
	)
	return has_command


func _bot_input(peer_id: int, player: CombatPlayer) -> NetworkInput:
	var command := NetworkInput.new()
	command.sequence = _server_tick
	command.observed_tick = _server_tick
	command.weapon = player.active_weapon
	command.role = player.role
	var body := _bodies[peer_id]
	var target_id := 0
	var target_distance := INF
	for other_id: int in _combat_players:
		var other := _combat_players[other_id]
		if other_id == peer_id or other.team == player.team or not other.is_alive():
			continue
		var distance := body.global_position.distance_to(_bodies[other_id].global_position)
		if distance < target_distance:
			target_distance = distance
			target_id = other_id
	var desired := Vector3.ZERO
	if target_id != 0:
		desired = _bodies[target_id].global_position - body.global_position
	else:
		var phase := float((_server_tick + abs(peer_id) * 47) % 240) / 240.0 * TAU
		desired = Vector3(cos(phase), 0.0, sin(phase))
	if desired.length_squared() > 0.001:
		var flat := Vector3(desired.x, 0.0, desired.z).normalized()
		command.yaw = atan2(-flat.x, -flat.z)
		command.axis = Vector2(0.0, -1.0)
	command.sprint = target_id == 0
	command.fire = target_id != 0 and target_distance < 42.0 and _server_tick % 8 == abs(peer_id) % 8
	return command


func _send_combat_snapshot() -> void:
	var packet := PackedInt32Array()
	for peer_id: int in _combat_players:
		var player := _combat_players[peer_id]
		packet.append_array(PackedInt32Array([
			peer_id, player.health, player.active_weapon,
			player.reload_end, player.respawn_tick, player.kills, player.deaths,
			player.shots, player.hits, player.life_start,
			player.role, player.requested_role, player.packs_used, int(player.revived_life),
			_players[peer_id].spawn_index, player.ammo_charges_used,
		]))
		for slot in WeaponDefinition.Slot.COUNT:
			packet.append(player.magazines[slot] | (player.reserve[slot] << MAGAZINE_BITS))
	var station := PackedInt32Array([_abilities.station, _abilities.work_ticks, _abilities.fuse_end])
	var packs := PackedFloat32Array()
	for pack: ClassAbilities.HealthPack in _abilities.packs:
		packs.append_array(PackedFloat32Array([pack.position.x, pack.position.y, pack.position.z, pack.team]))
	var objective := _round.packet() if _round != null else PackedInt32Array()
	var tide_sighting := PackedFloat32Array()
	var ember_sighting := PackedFloat32Array()
	if _round == null or _round.phase == ObjectiveRound.Phase.ACTIVE:
		tide_sighting = _abilities.sighting_packet(0, _server_tick, _combat_players)
		ember_sighting = _abilities.sighting_packet(1, _server_tick, _combat_players)
	if tide_sighting.is_empty() and ember_sighting.is_empty():
		_receive_combat_snapshot.rpc(_server_tick, _combat.team_score, packet, station, packs, objective, tide_sighting)
		return
	# Keep Scout information out of the opponent's packets.
	for peer_id: int in _combat_players:
		var sighting := tide_sighting if _combat_players[peer_id].team == 0 else ember_sighting
		_receive_combat_snapshot.rpc_id(
			peer_id, _server_tick, _combat.team_score, packet, station, packs, objective, sighting
		)


@rpc("authority", "call_remote", "unreliable_ordered", 3)
func _receive_combat_snapshot(
	tick: int, score: PackedInt32Array, packet: PackedInt32Array, station: PackedInt32Array,
	packs: PackedFloat32Array, objective: PackedInt32Array, sighting: PackedFloat32Array
) -> void:
	if tick <= _latest_combat_snapshot or packet.size() % COMBAT_WIDTH != 0 or score.size() != 2 or station.size() != 3 or packs.size() % 4 != 0:
		return
	_latest_combat_snapshot = tick
	_combat.team_score = score
	_abilities.station = station[0]
	_abilities.work_ticks = station[1]
	_abilities.fuse_end = station[2]
	if _round != null and objective.size() == ObjectiveRound.WIDTH:
		_round.apply_packet(objective)
		_objective_arena.update_objective(_round.objective, _round.progress, _round.needed_work())
	if _show_client:
		_update_class_visuals(packs)
	_update_scout_sighting(sighting)
	for offset in range(0, packet.size(), COMBAT_WIDTH):
		var peer_id := packet[offset]
		var player := get_combat(peer_id)
		if player == null:
			continue
		var body := _bodies[peer_id]
		var respawned := player.life_start > 0 and player.life_start != packet[offset + 9]
		var previous_shots := player.shots
		var previous_team := player.team
		player.health = packet[offset + 1]
		player.active_weapon = packet[offset + 2]
		player.reload_end = packet[offset + 3]
		player.respawn_tick = packet[offset + 4]
		player.kills = packet[offset + 5]
		player.deaths = packet[offset + 6]
		player.shots = packet[offset + 7]
		player.hits = packet[offset + 8]
		player.life_start = packet[offset + 9]
		player.role = packet[offset + 10]
		player.requested_role = packet[offset + 11]
		player.packs_used = packet[offset + 12]
		player.revived_life = bool(packet[offset + 13])
		_players[peer_id].spawn_index = packet[offset + 14]
		player.ammo_charges_used = packet[offset + 15]
		for slot in WeaponDefinition.Slot.COUNT:
			var ammo := packet[offset + COMBAT_FIELDS + slot]
			player.magazines[slot] = ammo & ((1 << MAGAZINE_BITS) - 1)
			player.reserve[slot] = ammo >> MAGAZINE_BITS
		player.team = _players[peer_id].spawn_index % 2
		_players[peer_id].motion.observe_life(body, tick, player.life_start, player.is_alive())
		if _show_client:
			var visual := body.get_node_or_null("RemoteVisual") as FactionCharacter
			if visual != null:
				visual.configure(player.team, player.role)
				visual.sync_combat(player, tick)
		var view := body.get_node_or_null("LocalPlayer") as LocalPlayer
		if view != null:
			view.specialist_weapon = player.class_config().specialist_weapon
			view.loadout = player
			if (respawned or player.team != previous_team) and not player.revived_life:
				view.reset_spawn_view(CombatMatch.spawn_yaw(_players[peer_id].spawn_index))
			if player.shots > previous_shots:
				view.add_recoil_kick(CombatPlayer.WEAPONS[player.active_weapon].recoil_degrees)
			_hud.update_status(player, tick, get_team_score(0), get_team_score(1), view, _abilities, _round)
	if _show_client:
		var local := get_combat(multiplayer.get_unique_id())
		for peer_id: int in _players:
			var visual := _bodies[peer_id].get_node_or_null("RemoteVisual") as FactionCharacter
			var player := _combat_players[peer_id]
			if visual != null:
				visual.visible = player.is_alive() or (local != null and local.team == player.team)
	combat_updated.emit(tick)


func _send_snapshot() -> void:
	var packet := PackedFloat64Array()
	for peer_id: int in _players:
		var slot := _players[peer_id]
		var state := slot.body.capture_state()
		var flags := int(state.grounded) | (int(state.crouching) << 1)
		flags |= (int(state.sprinting) << 2) | (int(state.sprint_exhausted) << 3)
		# Keep the lifecycle with its pose, without increasing the 12-player packet.
		var player := _combat_players[peer_id]
		flags |= (int(player.is_alive()) << 4) | (player.life_start << 5)
		packet.append_array(PackedFloat64Array([
			peer_id, slot.input.sequence,
			state.position.x, state.position.y, state.position.z, state.yaw,
			state.velocity.x, state.velocity.y, state.velocity.z,
			flags, state.stamina, state.recovery_delay,
		]))
	_receive_snapshot.rpc(_server_tick, packet)


@rpc("authority", "call_remote", "unreliable_ordered", 2)
func _receive_snapshot(tick: int, packet: PackedFloat64Array) -> void:
	if tick <= _latest_snapshot or packet.size() % SNAPSHOT_WIDTH != 0:
		return
	_latest_snapshot = tick
	# Correct small clock drift gradually. Rebase after stalls or first connect.
	var clock_error := tick - INTERPOLATION_DELAY - _render_tick
	if absf(clock_error) > SNAPSHOT_INTERVAL * 2:
		_render_tick = maxf(0.0, tick - INTERPOLATION_DELAY)
		_playback_speed = 1.0
	else:
		_playback_speed = clampf(1.0 + clock_error * 0.05, 0.9, 1.1)
	for offset in range(0, packet.size(), SNAPSHOT_WIDTH):
		var peer_id := int(packet[offset])
		var body := get_player(peer_id)
		if body == null:
			continue
		var state := MovementState.new()
		state.position = Vector3(packet[offset + 2], packet[offset + 3], packet[offset + 4])
		state.yaw = packet[offset + 5]
		state.velocity = Vector3(packet[offset + 6], packet[offset + 7], packet[offset + 8])
		var flags := int(packet[offset + 9])
		state.grounded = bool(flags & 1)
		state.crouching = bool(flags & 2)
		state.sprinting = bool(flags & 4)
		state.sprint_exhausted = bool(flags & 8)
		state.stamina = packet[offset + 10]
		state.recovery_delay = packet[offset + 11]
		var acknowledged := int(packet[offset + 1])
		_players[peer_id].motion.receive(
			body, peer_id == multiplayer.get_unique_id(), tick, acknowledged, state,
			flags >> 5, bool(flags & 16)
		)
		snapshot_received.emit(peer_id, tick, acknowledged, state)


func _process(delta: float) -> void:
	if _sighting_marker != null:
		_sighting_marker.visible = has_scout_sighting()
	if _players.is_empty():
		return
	_render_tick = minf(_latest_snapshot, _render_tick + delta * Engine.physics_ticks_per_second * _playback_speed)
	var local_id := multiplayer.get_unique_id()
	for peer_id: int in _players:
		if peer_id == local_id:
			continue
		var slot := _players[peer_id]
		var body := slot.body
		slot.motion.interpolate(body, _render_tick)
		if _show_client:
			var visual := body.get_node_or_null("RemoteVisual") as FactionCharacter
			if visual != null:
				var speed := Vector2(body.velocity.x, body.velocity.z).length()
				var local_velocity := body.basis.inverse() * body.velocity
				local_velocity.y = 0
				visual.update_pose(body.crouching, slot.motion.alive, speed, delta, local_velocity, body.is_grounded())


func get_station_state() -> int:
	return _abilities.station


func has_scout_sighting() -> bool:
	return Time.get_ticks_msec() < _sighting_expiry_ms


func _update_scout_sighting(sighting: PackedFloat32Array) -> void:
	if sighting.size() != 4:
		_sighting_expiry_ms = 0
		return
	scout_sighting_position = Vector3(sighting[0], sighting[1], sighting[2])
	_sighting_expiry_ms = Time.get_ticks_msec() + ceili(sighting[3] * 1000.0 / Engine.physics_ticks_per_second)
	if not _show_client:
		return
	if _sighting_marker == null:
		_sighting_marker = Label3D.new()
		_sighting_marker.text = "◆ Last sighting"
		_sighting_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_sighting_marker.no_depth_test = true
		_sighting_marker.modulate = Color.GOLD
		add_child(_sighting_marker)
	_sighting_marker.position = scout_sighting_position + Vector3.UP * 0.6


func _add_marker(size: Vector3, color: Color) -> MeshInstance3D:
	var visual := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material = material
	mesh.size = size
	visual.mesh = mesh
	add_child(visual)
	return visual


func _update_class_visuals(packs: PackedFloat32Array) -> void:
	var station_colors: Array[Color] = [Color.SLATE_GRAY, Color.GOLD, Color.FOREST_GREEN, Color.ORANGE_RED]
	if _station_visual != null:
		var material := _station_visual.mesh.material as StandardMaterial3D
		material.albedo_color = station_colors[_abilities.station]
	var count := packs.size() / 4
	while _pack_visuals.size() < count:
		_pack_visuals.push_back(_add_marker(Vector3(0.38, 0.24, 0.26), Color.WHITE))
	for index in _pack_visuals.size():
		var visual := _pack_visuals[index]
		visual.visible = index < count
		if visual.visible:
			var offset := index * 4
			visual.position = Vector3(packs[offset], packs[offset + 1], packs[offset + 2])
			var pack_material := visual.mesh.material as StandardMaterial3D
			pack_material.albedo_color = CombatMatch.FACTIONS[int(packs[offset + 3])].marker_color


func disconnect_client() -> void:
	_sighting_expiry_ms = 0
	_peer.close()
	multiplayer.multiplayer_peer = null
	for peer_id: int in _players.keys():
		_remove_player(peer_id)


func _on_connection_failed() -> void:
	disconnect_client()
	connection_ended.emit("Could not connect to the Frontline server")


func _on_server_disconnected() -> void:
	disconnect_client()
	connection_ended.emit("Disconnected from the Frontline server")
