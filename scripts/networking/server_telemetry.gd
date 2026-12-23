extends RefCounted

const WINDOW_SECONDS: int = 5

var _window_started: int = Time.get_ticks_usec()
var _ticks: int = 0
var _total_us: int = 0
var _max_us: int = 0
var _over_budget: int = 0
var _round_started: int = 0


func sample(tick: int, elapsed_us: int, clients: int, host: ENetConnection) -> void:
	_ticks += 1
	_total_us += elapsed_us
	_max_us = maxi(_max_us, elapsed_us)
	if elapsed_us > 1000000.0 / Engine.physics_ticks_per_second:
		_over_budget += 1
	var now := Time.get_ticks_usec()
	var window := float(now - _window_started) / 1000000.0
	if window < WINDOW_SECONDS:
		return
	var sent := host.pop_statistic(ENetConnection.HOST_TOTAL_SENT_DATA)
	var received := host.pop_statistic(ENetConnection.HOST_TOTAL_RECEIVED_DATA)
	_log({
		"event": "server_window",
		"tick": tick,
		"clients": clients,
		"ticks_per_second": snappedf(_ticks / window, 0.1),
		"avg_session_tick_us": snappedf(float(_total_us) / _ticks, 0.1),
		"max_session_tick_us": _max_us,
		"session_ticks_over_budget": _over_budget,
		"sent_bytes_per_second": roundi(sent / window),
		"received_bytes_per_second": roundi(received / window),
	})
	_window_started = now
	_ticks = 0
	_total_us = 0
	_max_us = 0
	_over_budget = 0


func round_changed(
	tick: int, round_state: ObjectiveRound, previous_phase: int, previous_objective: int,
	players: Dictionary[int, CombatPlayer], score: PackedInt32Array
) -> void:
	if round_state.phase == ObjectiveRound.Phase.ACTIVE and previous_phase != round_state.phase:
		_round_started = tick
	var event := {
		"event": "objective_state",
		"tick": tick,
		"round": round_state.number,
		"phase": ObjectiveRound.Phase.keys()[round_state.phase],
		"objective": ObjectiveRound.Objective.keys()[round_state.objective],
		"clients": players.size(),
	}
	if round_state.phase == ObjectiveRound.Phase.RESULT:
		var team_counts := [0, 0]
		var role_counts: Array[PackedInt32Array] = []
		for team in team_counts.size():
			var counts := PackedInt32Array()
			counts.resize(ClassDefinition.COUNT)
			role_counts.append(counts)
		for player: CombatPlayer in players.values():
			team_counts[player.team] += 1
			role_counts[player.team][player.role] += 1
		event["winner"] = CombatMatch.FACTIONS[round_state.winner].display_name
		event["reason"] = "relay_destroyed" if round_state.winner == 0 else "deadline"
		event["active_seconds"] = float(tick - _round_started) / Engine.physics_ticks_per_second
		event["team_counts"] = team_counts
		event["role_counts"] = role_counts
		event["team_kills"] = [score[0], score[1]]
	elif previous_objective == ObjectiveRound.Objective.ARMED and round_state.objective == ObjectiveRound.Objective.TARGET:
		event["reason"] = "defused"
	_log(event)


func _log(event: Dictionary) -> void:
	print("FRONTLINE_TELEMETRY " + JSON.stringify(event))
