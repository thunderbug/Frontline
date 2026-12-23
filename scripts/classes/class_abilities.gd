extends RefCounted
class_name ClassAbilities

enum Station { UNBUILT, DAMAGED, READY, ARMED }

const STATION_POSITION := Vector3(0, 0.65, 0)
const STATION_NAMES: Array[String] = ["Unbuilt", "Damaged", "Ready", "Armed"]
const MAX_PACKS: int = 32
const PICKUP_RANGE: float = 0.85
const SPAWN_SELECTION_RANGE: float = 2.5

class HealthPack:
	var position: Vector3
	var owner_id: int
	var team: int
	var healing: int
	var expiry: int

var station: int = Station.UNBUILT
var work_ticks: int = 0
var fuse_end: int = 0
var packs: Array[HealthPack] = []
var _last_work_tick: int = -1
var _query := PhysicsRayQueryParameters3D.new()


func advance(
	tick: int, bodies: Dictionary[int, PlayerMovement], players: Dictionary[int, CombatPlayer]
) -> void:
	if station == Station.ARMED and tick >= fuse_end:
		station = Station.UNBUILT
		fuse_end = 0
		work_ticks = 0
	for index in range(packs.size() - 1, -1, -1):
		var pack := packs[index]
		if tick >= pack.expiry:
			packs.remove_at(index)
			continue
		for peer_id: int in players:
			var player := players[peer_id]
			var body := bodies[peer_id]
			if peer_id == pack.owner_id or player.team != pack.team or not player.is_alive():
				continue
			if player.health >= player.class_config().max_health:
				continue
			var position := body.global_position + Vector3.UP * 0.15
			if position.distance_to(pack.position) <= PICKUP_RANGE and _clear(body, position, pack.position):
				player.health = mini(player.health + pack.healing, player.class_config().max_health)
				packs.remove_at(index)
				break


func handle(
	peer_id: int, command: NetworkInput, spawn: Vector3, tick: int,
	bodies: Dictionary[int, PlayerMovement], players: Dictionary[int, CombatPlayer],
	round: ObjectiveRound = null
) -> void:
	var player := players[peer_id]
	var body := bodies[peer_id]
	if command.role >= 0:
		player.requested_role = command.role
		if player.is_alive() and body.global_position.distance_to(spawn) <= SPAWN_SELECTION_RANGE:
			player.change_role(command.role, tick)
	if not player.is_alive() or command.observed_tick < player.life_start or tick < player.next_ability_tick:
		return
	if round != null and round.phase != ObjectiveRound.Phase.ACTIVE:
		return
	var succeeded := false
	var config := player.class_config()
	match player.role:
		ClassDefinition.Role.MEDIC:
			if command.revive:
				succeeded = _revive(player, body, command, tick, bodies, players)
			elif command.ability:
				succeeded = _deploy_pack(peer_id, player, body, command, tick)
		ClassDefinition.Role.ENGINEER:
			if command.ability:
				if round == null:
					succeeded = _work(player.team, body, command, tick, config)
				elif _can_reach(body, command, round.work_point(), config.interaction_range):
					round.try_work(player.team, tick)
	if succeeded:
		player.next_ability_tick = tick + _ticks(config.ability_cooldown)


func _deploy_pack(
	peer_id: int, player: CombatPlayer, body: PlayerMovement, command: NetworkInput, tick: int
) -> bool:
	var config := player.class_config()
	if player.packs_used >= config.health_packs or packs.size() >= MAX_PACKS:
		return false
	var point := body.global_position + Basis(Vector3.UP, command.yaw) * Vector3.FORWARD
	var floor_hit := _ray(body, point + Vector3.UP * 0.6, point - Vector3.UP * 1.2)
	if floor_hit.is_empty():
		return false
	var position: Vector3 = floor_hit["position"] + Vector3.UP * 0.15
	if not _clear(body, _eye(body), position):
		return false
	var pack := HealthPack.new()
	pack.position = position
	pack.owner_id = peer_id
	pack.team = player.team
	pack.healing = config.pack_healing
	pack.expiry = tick + _ticks(config.pack_seconds)
	packs.append(pack)
	player.packs_used += 1
	return true


func _revive(
	medic: CombatPlayer, body: PlayerMovement, command: NetworkInput, tick: int,
	bodies: Dictionary[int, PlayerMovement], players: Dictionary[int, CombatPlayer]
) -> bool:
	var config := medic.class_config()
	var target_id := 0
	var nearest := config.interaction_range
	for peer_id: int in players:
		var candidate := players[peer_id]
		if candidate.team != medic.team or candidate.is_alive() or candidate.respawn_tick <= tick:
			continue
		var point := bodies[peer_id].global_position + Vector3.UP * 0.25
		var distance := body.global_position.distance_to(point)
		if distance < nearest and _can_reach(body, command, point, config.interaction_range):
			nearest = distance
			target_id = peer_id
	if target_id == 0:
		return false
	var target := players[target_id]
	target.health = mini(config.revive_health, target.class_config().max_health)
	target.life_start = tick
	target.revived_life = true
	target.respawn_tick = 0
	target.reload_end = 0
	target.cooldown_end = tick + _ticks(0.35)
	CombatMatch.set_living_collision(bodies[target_id], true)
	return true


func _work(
	team: int, body: PlayerMovement, command: NetworkInput, tick: int, config: ClassDefinition
) -> bool:
	if _last_work_tick == tick or team != int(station == Station.ARMED):
		return false
	if not _can_reach(body, command, STATION_POSITION, config.interaction_range):
		return false
	_last_work_tick = tick
	work_ticks += 1
	if work_ticks < _ticks(config.work_seconds):
		return false
	work_ticks = 0
	match station:
		Station.UNBUILT: station = Station.DAMAGED
		Station.DAMAGED: station = Station.READY
		Station.READY:
			station = Station.ARMED
			fuse_end = tick + _ticks(config.charge_seconds)
		Station.ARMED:
			station = Station.READY
			fuse_end = 0
	return true


func _can_reach(body: PlayerMovement, command: NetworkInput, position: Vector3, reach: float) -> bool:
	var eye := _eye(body)
	var aim := Basis(Vector3.UP, command.yaw) * Vector3(0, sin(command.pitch), -cos(command.pitch))
	var offset := position - eye
	return offset.length() <= reach and aim.dot(offset.normalized()) > 0.60 and _clear(body, eye, position)


func _eye(body: PlayerMovement) -> Vector3:
	var height := PlayerMovement.CROUCH_EYE if body.crouching else PlayerMovement.STANDING_EYE
	return body.global_position + Vector3.UP * height


func _clear(body: PlayerMovement, start: Vector3, end: Vector3) -> bool:
	return _ray(body, start, end).is_empty()


func _ray(body: PlayerMovement, start: Vector3, end: Vector3) -> Dictionary:
	_query.from = start
	_query.to = end
	_query.collision_mask = CombatMatch.WORLD_LAYER
	_query.hit_from_inside = true
	return body.get_world_3d().direct_space_state.intersect_ray(_query)


func _ticks(seconds: float) -> int:
	return maxi(1, ceili(seconds * Engine.physics_ticks_per_second))
