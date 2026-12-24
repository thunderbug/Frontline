extends RefCounted
class_name CombatMatch

const WORLD_LAYER: int = 1
const PLAYER_LAYER: int = 2
const FACTIONS: Array[FactionDefinition] = [
	preload("res://resources/factions/breakwater.tres"),
	preload("res://resources/factions/ironbank.tres"),
]

class HitboxFrame:
	var tick: int = 0
	var bounds: Dictionary[int, AABB] = {}

var rules: CombatRules = preload("res://resources/match/skirmish.tres")
var team_score := PackedInt32Array([0, 0])
var _history: Array[HitboxFrame] = []
var _query := PhysicsRayQueryParameters3D.new()
var _rng := RandomNumberGenerator.new()


static func spawn_for(index: int) -> Vector3:
	var lane := floori(index / 2.0)
	var distance := floori(lane / 2.0) * 3.0 + 1.5
	return Vector3(distance if lane % 2 == 0 else -distance, 0.12, 12.0 if index % 2 == 0 else -12.0)


static func spawn_yaw(index: int) -> float:
	return 0.0 if index % 2 == 0 else PI


static func set_living_collision(body: PlayerMovement, alive: bool) -> void:
	body.collision_layer = PLAYER_LAYER if alive else 0
	# Living players collide with map geometry and other living player bodies.
	# Shooting still uses the separate lag-compensated hitbox history below.
	body.collision_mask = WORLD_LAYER | PLAYER_LAYER if alive else 0


static func set_client_collision(body: PlayerMovement, alive: bool) -> void:
	# Client replicas must never become physical blockers for the authoritative
	# server or for other client replicas in a shared test process. The local
	# predicted body still collides with map geometry.
	body.collision_layer = 0
	body.collision_mask = WORLD_LAYER if alive else 0


func record_hitboxes(tick: int, bodies: Dictionary[int, PlayerMovement], players: Dictionary[int, CombatPlayer]) -> void:
	var frame := HitboxFrame.new()
	frame.tick = tick
	for peer_id: int in players:
		if not players[peer_id].is_alive():
			continue
		var body := bodies[peer_id]
		var height := PlayerMovement.CROUCH_HEIGHT if body.crouching else PlayerMovement.STANDING_HEIGHT
		var radius := PlayerMovement.BODY_RADIUS
		frame.bounds[peer_id] = AABB(
			body.global_position - Vector3(radius, 0.0, radius),
			Vector3(radius * 2.0, height, radius * 2.0)
		)
	_history.push_back(frame)
	if _history.size() > _max_rewind_ticks() + 1:
		_history.pop_front()


func resolve_shot(
	peer_id: int, command: NetworkInput, body: PlayerMovement,
	players: Dictionary[int, CombatPlayer], tick: int, rtt_ms: float
) -> void:
	var player := players[peer_id]
	var rate := float(Engine.physics_ticks_per_second)
	var weapon := player.request_actions(command, tick, rate)
	if weapon == null:
		return
	var spread := deg_to_rad(weapon.spread_degrees)
	var yaw := body.rotation.y + _rng.randf_range(-spread, spread)
	var pitch := clampf(
		command.pitch + player.recoil + _rng.randf_range(-spread, spread), -PI * 0.5, PI * 0.5
	)
	player.recoil = minf(deg_to_rad(5.0), player.recoil + deg_to_rad(weapon.recoil_degrees))
	var direction := Basis(Vector3.UP, yaw) * Vector3(0, sin(pitch), -cos(pitch))
	var eye_height := PlayerMovement.CROUCH_EYE if body.crouching else PlayerMovement.STANDING_EYE
	var origin := body.global_position + Vector3.UP * eye_height
	var end := origin + direction * weapon.reach
	_query.from = origin
	_query.to = end
	_query.collision_mask = WORLD_LAYER
	_query.hit_from_inside = true
	var wall := body.get_world_3d().direct_space_state.intersect_ray(_query)
	var nearest := weapon.reach
	if not wall.is_empty():
		nearest = origin.distance_to(wall["position"])
	# Snapshot age accounts for the round trip, snapshot interval and a little scheduling slack.
	var allowed_age := mini(_max_rewind_ticks(), ceili(rtt_ms * 0.001 * rate) + 5)
	var frame_tick := clampi(command.observed_tick, tick - allowed_age, tick)
	var frame := _history[maxi(0, frame_tick - _history[0].tick)]
	var target_id := 0
	for candidate_id: int in frame.bounds:
		if candidate_id == peer_id or not players.has(candidate_id):
			continue
		var candidate := players[candidate_id]
		if not candidate.is_alive() or candidate.life_start > frame.tick:
			continue
		var box := frame.bounds[candidate_id]
		var contact: Variant = box.intersects_segment(origin, end)
		if box.has_point(origin):
			contact = origin
		if contact is Vector3:
			var distance := origin.distance_to(contact)
			if distance < nearest:
				nearest = distance
				target_id = candidate_id
	if weapon.pulse_radius > 0.0:
		var centre := origin + direction * maxf(0.0, nearest - 0.05)
		_resolve_pulse(centre, weapon, body, player, players, tick)
		return
	if target_id == 0 or players[target_id].team == player.team:
		return
	player.hits += 1
	_apply_damage(player, players[target_id], weapon.damage, tick)


func _resolve_pulse(
	centre: Vector3, weapon: WeaponDefinition, body: PlayerMovement, player: CombatPlayer,
	players: Dictionary[int, CombatPlayer], tick: int
) -> void:
	# Pulse damage checks current targets and clear paths from the impact point.
	var current := _history.back() as HitboxFrame
	var world := body.get_world_3d().direct_space_state
	var hit := false
	for peer_id: int in current.bounds:
		var target := players[peer_id]
		if not target.is_alive() or target.team == player.team:
			continue
		var point := current.bounds[peer_id].get_center()
		var distance := centre.distance_to(point)
		if distance >= weapon.pulse_radius:
			continue
		_query.from = centre
		_query.to = point
		if distance > 0.01 and not world.intersect_ray(_query).is_empty():
			continue
		var scale := 1.0 - 0.65 * distance / weapon.pulse_radius
		_apply_damage(player, target, maxi(1, roundi(weapon.damage * scale)), tick)
		hit = true
	if hit:
		player.hits += 1


func _apply_damage(player: CombatPlayer, target: CombatPlayer, damage: int, tick: int) -> void:
	target.health = maxi(0, target.health - damage)
	if target.is_alive():
		return
	player.kills += 1
	target.deaths += 1
	target.reload_end = 0
	team_score[player.team] += 1
	target.respawn_tick = next_wave(tick)


func next_wave(tick: int) -> int:
	var rate := float(Engine.physics_ticks_per_second)
	var wave := maxi(1, ceili(rules.wave_seconds * rate))
	var eligible := tick + maxi(1, ceili(rules.minimum_respawn_seconds * rate))
	return ceili(float(eligible) / wave) * wave


func _max_rewind_ticks() -> int:
	return ceili(rules.max_rewind_seconds * Engine.physics_ticks_per_second)
