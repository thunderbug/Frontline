extends Node3D
class_name NetworkSession

signal player_joined(peer_id: int)
signal player_left(peer_id: int)
signal snapshot_received(peer_id: int, tick: int, acknowledged: int, state: MovementState)
signal connection_ended(reason: String)

const BODY := preload("res://scenes/player/movement_body.tscn")
const LOCAL_VIEW := preload("res://scenes/player/local_view.tscn")
const Arena := preload("res://scripts/networking/network_arena.gd")
const SERVER_ID: int = 1
const MAX_PLAYERS: int = 12
const DEFAULT_PORT: int = 24580
const SNAPSHOT_INTERVAL: int = 3
const SNAPSHOT_WIDTH: int = 12
const INPUT_REDUNDANCY: int = 6
const MAX_PENDING_INPUTS: int = 12
const INPUT_TIMEOUT_TICKS: int = 10

class PlayerSlot:
	var body: PlayerMovement
	var spawn_index: int = 0
	var input := NetworkInput.new()
	var pending: Dictionary[int, NetworkInput] = {}
	var last_input_tick: int = 0

var _players: Dictionary[int, PlayerSlot] = {}
var _server: bool = false
var _peer: ENetMultiplayerPeer
var _server_tick: int = 0
var _latest_snapshot: int = 0
var _local_sequence: int = 0
var _recent_inputs: Array[NetworkInput] = []
var _show_client: bool = false


func start_server(bind_ip: String, port: int) -> Error:
	var peer := ENetMultiplayerPeer.new()
	peer.set_bind_ip(bind_ip)
	var result := peer.create_server(port, MAX_PLAYERS, 2)
	if result != OK:
		return result
	_server = true
	_add_arena()
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	_install_peer(peer)
	print("Frontline server listening on %s:%d/udp" % [bind_ip, port])
	return OK


func start_client(address: String, port: int, show_client: bool) -> Error:
	var peer := ENetMultiplayerPeer.new()
	var result := peer.create_client(address, port, 2)
	if result != OK:
		return result
	_show_client = show_client
	_add_arena()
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
	var arena := Arena.new()
	arena.name = "Arena"
	arena.show_geometry = _show_client
	add_child(arena)


func get_player(peer_id: int) -> PlayerMovement:
	var slot: PlayerSlot = _players.get(peer_id)
	return null if slot == null else slot.body


func _on_peer_connected(peer_id: int) -> void:
	var used: Array[int] = []
	for slot: PlayerSlot in _players.values():
		used.append(slot.spawn_index)
	var index := 0
	while used.has(index):
		index += 1
	var spawn := Vector3((index - 5.5) * 2.0, 0.12, 12.0)
	_add_player(peer_id, spawn).spawn_index = index
	_announce_join.call_deferred(peer_id)
	print("Player %d joined (%d/%d)" % [peer_id, _players.size(), MAX_PLAYERS])


func _on_peer_disconnected(peer_id: int) -> void:
	_remove_player(peer_id)
	_announce_leave.call_deferred(peer_id)
	print("Player %d left (%d/%d)" % [peer_id, _players.size(), MAX_PLAYERS])


func _announce_join(peer_id: int) -> void:
	# Wait until ENet finishes polling so a batch of joins and leaves has a stable roster.
	if not _players.has(peer_id):
		return
	for other_id: int in _players:
		if other_id != peer_id:
			_spawn_player.rpc_id(other_id, peer_id, _players[peer_id].body.position)
		_spawn_player.rpc_id(peer_id, other_id, _players[other_id].body.position)


func _announce_leave(peer_id: int) -> void:
	for other_id: int in _players:
		_despawn_player.rpc_id(other_id, peer_id)


func _add_player(peer_id: int, spawn: Vector3) -> PlayerSlot:
	var body := BODY.instantiate() as PlayerMovement
	body.name = "Peer_%d" % peer_id
	body.position = spawn
	var slot := PlayerSlot.new()
	slot.body = body
	_players[peer_id] = slot
	add_child(body)
	return slot


func _remove_player(peer_id: int) -> void:
	if not _players.has(peer_id):
		return
	var body := _players[peer_id].body
	_players.erase(peer_id)
	body.queue_free()
	player_left.emit(peer_id)


@rpc("authority", "call_remote", "reliable")
func _spawn_player(peer_id: int, spawn: Vector3) -> void:
	if _players.has(peer_id):
		return
	var slot := _add_player(peer_id, spawn)
	if _show_client:
		if peer_id == multiplayer.get_unique_id():
			var view := LOCAL_VIEW.instantiate() as LocalPlayer
			view.network_controlled = true
			view.network_input.connect(send_input)
			slot.body.add_child(view)
		else:
			_add_remote_visual(slot.body)
	player_joined.emit(peer_id)


func _add_remote_visual(body: PlayerMovement) -> void:
	var visual := MeshInstance3D.new()
	visual.name = "RemoteVisual"
	var capsule := CapsuleMesh.new()
	capsule.height = PlayerMovement.STANDING_HEIGHT
	capsule.radius = PlayerMovement.BODY_RADIUS
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.23, 0.68, 0.64)
	capsule.material = material
	visual.mesh = capsule
	visual.position.y = capsule.height * 0.5
	body.add_child(visual)


@rpc("authority", "call_remote", "reliable")
func _despawn_player(peer_id: int) -> void:
	_remove_player(peer_id)


func send_input(axis: Vector2, yaw: float, jump: bool, sprint: bool, crouch: bool) -> void:
	if _server or not _players.has(multiplayer.get_unique_id()):
		return
	_local_sequence += 1
	var input := NetworkInput.new()
	input.sequence = _local_sequence
	input.axis = axis
	input.yaw = yaw
	input.jump = jump
	input.sprint = sprint
	input.crouch = crouch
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
		if input == null or input.sequence <= slot.input.sequence:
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
		return
	_server_tick += 1
	for slot: PlayerSlot in _players.values():
		_simulate_player(slot, delta)
	if _server_tick % SNAPSHOT_INTERVAL == 0 and not _players.is_empty():
		_send_snapshot()


func _simulate_player(slot: PlayerSlot, delta: float) -> void:
	var next_sequence := NetworkInput.MAX_SEQUENCE + 1
	for sequence: int in slot.pending:
		next_sequence = mini(next_sequence, sequence)
	var has_command := slot.pending.has(next_sequence)
	if has_command:
		slot.input = slot.pending[next_sequence]
		slot.pending.erase(next_sequence)
		slot.last_input_tick = _server_tick
	var active := _server_tick - slot.last_input_tick <= INPUT_TIMEOUT_TICKS
	var command := slot.input
	slot.body.simulate(
		command.axis if active else Vector2.ZERO, command.yaw, has_command and command.jump,
		active and command.sprint, active and command.crouch, delta
	)


func _send_snapshot() -> void:
	var packet := PackedFloat64Array()
	for peer_id: int in _players:
		var slot := _players[peer_id]
		var state := slot.body.capture_state()
		var flags := int(state.grounded) | (int(state.crouching) << 1)
		flags |= (int(state.sprinting) << 2) | (int(state.sprint_exhausted) << 3)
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
		body.restore_state(state)
		var visual := body.get_node_or_null("RemoteVisual") as MeshInstance3D
		if visual != null:
			visual.scale.y = (
				PlayerMovement.CROUCH_HEIGHT / PlayerMovement.STANDING_HEIGHT if state.crouching else 1.0
			)
			visual.position.y = PlayerMovement.STANDING_HEIGHT * visual.scale.y * 0.5
		snapshot_received.emit(peer_id, tick, int(packet[offset + 1]), state)


func disconnect_client() -> void:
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
