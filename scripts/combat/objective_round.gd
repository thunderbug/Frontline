extends RefCounted
class_name ObjectiveRound

enum Phase { WAITING, WARMUP, ACTIVE, RESULT }
enum Objective { BRIDGE, TARGET, ARMED, DESTROYED }

const ATTACKERS: int = 0
const DEFENDERS: int = 1
const BUILD_POINT := Vector3(0, 0.75, 4.55)
const ARM_POINT := Vector3(0, 0.85, -13.1)
const WIDTH: int = 8

var rules: ObjectiveRules = preload("res://resources/match/siltworks.tres")
var phase: int = Phase.WAITING
var objective: int = Objective.BRIDGE
var deadline: int = 0
var fuse_end: int = 0
var progress: int = 0
var winner: int = -1
var number: int = 1
var _last_work: int = -1
var _replicated_work: int = 0
var build_point: Vector3 = BUILD_POINT
var arm_point: Vector3 = ARM_POINT
var map_id: String = "siltworks"


func configure_map(definition) -> void:
	if definition == null:
		return
	map_id = definition.map_id
	build_point = definition.build_point
	arm_point = definition.arm_point


func advance(tick: int, both_teams: bool) -> bool:
	match phase:
		Phase.WAITING:
			if both_teams:
				_start_warmup(tick)
		Phase.WARMUP:
			if not both_teams:
				phase = Phase.WAITING
				deadline = 0
			elif tick >= deadline:
				phase = Phase.ACTIVE
				deadline = tick + _ticks(rules.round_seconds)
				print("Siltworks round %d started" % number)
				return true
		Phase.ACTIVE:
			if tick >= deadline:
				_finish(DEFENDERS, tick)
			elif objective == Objective.ARMED and tick >= fuse_end:
				objective = Objective.DESTROYED
				_finish(ATTACKERS, tick)
		Phase.RESULT:
			if tick >= deadline:
				number += 1
				objective = Objective.BRIDGE
				progress = 0
				fuse_end = 0
				winner = -1
				_last_work = -1
				if both_teams:
					_start_warmup(tick)
				else:
					phase = Phase.WAITING
					deadline = 0
				return true
	return false


func try_work(team: int, tick: int) -> void:
	if phase != Phase.ACTIVE or _last_work == tick or team != working_team():
		return
	_last_work = tick
	progress += 1
	if progress < needed_work():
		return
	progress = 0
	match objective:
		Objective.BRIDGE:
			objective = Objective.TARGET
			print("Siltworks bridge built")
		Objective.TARGET:
			objective = Objective.ARMED
			fuse_end = tick + _ticks(rules.fuse_seconds)
			print("Siltworks target armed")
		Objective.ARMED:
			objective = Objective.TARGET
			fuse_end = 0
			print("Siltworks target defused")


func working_team() -> int:
	return DEFENDERS if objective == Objective.ARMED else ATTACKERS


func work_point() -> Vector3:
	return build_point if objective == Objective.BRIDGE else arm_point


func needed_work() -> int:
	if _replicated_work > 0:
		return _replicated_work
	match objective:
		Objective.BRIDGE: return _ticks(rules.build_seconds)
		Objective.TARGET: return _ticks(rules.arm_seconds)
		_: return _ticks(rules.defuse_seconds)


func packet() -> PackedInt32Array:
	return PackedInt32Array([phase, objective, deadline, fuse_end, progress, winner, number, needed_work()])


func apply_packet(values: PackedInt32Array) -> void:
	phase = values[0]
	objective = values[1]
	deadline = values[2]
	fuse_end = values[3]
	progress = values[4]
	winner = values[5]
	number = values[6]
	_replicated_work = values[7]


func _start_warmup(tick: int) -> void:
	phase = Phase.WARMUP
	deadline = tick + _ticks(rules.warmup_seconds)


func _finish(team: int, tick: int) -> void:
	winner = team
	phase = Phase.RESULT
	deadline = tick + _ticks(rules.result_seconds)
	fuse_end = 0
	progress = 0
	print("Siltworks round %d won by %s" % [number, CombatMatch.FACTIONS[team].display_name])


func _ticks(seconds: float) -> int:
	return maxi(1, ceili(seconds * Engine.physics_ticks_per_second))
