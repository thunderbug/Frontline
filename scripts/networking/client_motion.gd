extends RefCounted

## One client-side track per peer. Local commands and remote frames have different
## lifetimes from the short redundancy window used to send input over ENet.
const HISTORY_LIMIT := 64
const FRAME_LIMIT := 8
const TELEPORT_DISTANCE := 4.0

class Frame:
	var tick: int
	var state: MovementState

var alive := false
var _life_start := 0
var _life_tick := 0
var _inputs: Array[NetworkInput] = []
var _correction: MovementState
var _applied_sequence := 0
var _ready_for_input := false
var _frames: Array[Frame] = []


## Movement and combat packets travel on independent channels. A delayed packet
## may describe an earlier life, even if it is the newest one on its channel.
func observe_life(body: PlayerMovement, tick: int, life_start: int, living: bool) -> void:
	if tick < _life_tick:
		return
	_life_tick = tick
	if life_start == _life_start and alive == living:
		return
	_life_start = life_start
	alive = living
	CombatMatch.set_living_collision(body, living)
	_inputs.clear()
	_correction = null
	_ready_for_input = false
	_frames.clear()


func receive(
	body: PlayerMovement, local: bool, tick: int, acknowledged: int, state: MovementState,
	life_start: int, living: bool
) -> void:
	observe_life(body, tick, life_start, living)
	if _life_start != life_start or alive != living:
		return
	if local:
		while not _inputs.is_empty() and _inputs.front().sequence <= acknowledged:
			_inputs.pop_front()
		_correction = state
		_applied_sequence = acknowledged
		_ready_for_input = living
		return
	if not _frames.is_empty():
		var previous: Frame = _frames.back()
		if previous.state.position.distance_to(state.position) > TELEPORT_DISTANCE:
			_frames.clear()
	var frame := Frame.new()
	frame.state = state
	frame.tick = tick
	_frames.append(frame)
	if _frames.size() > FRAME_LIMIT:
		_frames.pop_front()


func queue_input(command: NetworkInput) -> void:
	if not _ready_for_input or command.observed_tick < _life_start:
		return
	if _inputs.size() >= HISTORY_LIMIT:
		# A long outage has lost the replay baseline. Wait for a fresh snapshot.
		_inputs.clear()
		_ready_for_input = false
		return
	_inputs.append(command)


## Called exclusively from physics. Replays movement only, never weapon or class actions.
func predict(body: PlayerMovement, delta: float) -> void:
	if _correction != null:
		body.restore_state(_correction)
		_correction = null
	for command in _inputs:
		if command.sequence > _applied_sequence:
			body.simulate(command.axis, command.yaw, command.jump, command.sprint, command.crouch, delta)
			_applied_sequence = command.sequence


## Hold the last known pose when a packet is late. Never extrapolate through cover.
func interpolate(body: PlayerMovement, tick: float) -> void:
	if _frames.is_empty():
		return
	while _frames.size() > 1 and _frames[1].tick <= tick:
		_frames.pop_front()
	var start := _frames[0]
	body.restore_state(start.state)
	if _frames.size() > 1 and tick > start.tick:
		var finish := _frames[1]
		var weight := (tick - start.tick) / float(finish.tick - start.tick)
		body.global_position = start.state.position.lerp(finish.state.position, weight)
		body.rotation.y = lerp_angle(start.state.yaw, finish.state.yaw, weight)
