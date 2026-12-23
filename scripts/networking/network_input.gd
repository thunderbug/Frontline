extends RefCounted
class_name NetworkInput

const WIDTH: int = 10
const MAX_SEQUENCE: int = 2147483647

var sequence: int = 0
var axis := Vector2.ZERO
var yaw: float = 0.0
var jump: bool = false
var sprint: bool = false
var crouch: bool = false
var pitch: float = 0.0
var fire: bool = false
var reload: bool = false
var weapon: int = -1
var observed_tick: int = 0
var role: int = -1
var ability: bool = false
var revive: bool = false
var team: int = -1


func append_to(packet: PackedFloat64Array) -> void:
	var buttons := int(jump) | (int(sprint) << 1) | (int(crouch) << 2)
	buttons |= (int(fire) << 3) | (int(reload) << 4)
	buttons |= (int(ability) << 5) | (int(revive) << 6)
	packet.append_array(PackedFloat64Array([sequence, axis.x, axis.y, yaw, buttons, pitch, weapon, observed_tick, role, team]))


static func read(packet: PackedFloat64Array, offset: int) -> NetworkInput:
	var sequence_value := packet[offset]
	var x := packet[offset + 1]
	var y := packet[offset + 2]
	var look := packet[offset + 3]
	var buttons := packet[offset + 4]
	var aim := packet[offset + 5]
	var selection := packet[offset + 6]
	var observed := packet[offset + 7]
	var class_choice := packet[offset + 8]
	var team_choice := packet[offset + 9]
	if not is_finite(sequence_value) or sequence_value < 1 or sequence_value > MAX_SEQUENCE:
		return null
	if sequence_value != floorf(sequence_value):
		return null
	if not is_finite(x) or not is_finite(y) or absf(x) > 1 or absf(y) > 1:
		return null
	if not is_finite(look) or absf(look) > PI:
		return null
	if not is_finite(buttons) or buttons < 0 or buttons > 127 or buttons != floorf(buttons):
		return null
	if not is_finite(aim) or absf(aim) > PI * 0.5:
		return null
	if not is_finite(selection) or selection < -1 or selection >= WeaponDefinition.Slot.COUNT or selection != floorf(selection):
		return null
	if not is_finite(observed) or observed < 0 or observed > MAX_SEQUENCE or observed != floorf(observed):
		return null
	if not is_finite(class_choice) or class_choice < -1 or class_choice >= ClassDefinition.COUNT or class_choice != floorf(class_choice):
		return null
	if not is_finite(team_choice) or team_choice < -1 or team_choice > 1 or team_choice != floorf(team_choice):
		return null
	var input := NetworkInput.new()
	input.sequence = int(sequence_value)
	input.axis = Vector2(x, y).limit_length()
	input.yaw = look
	input.jump = bool(int(buttons) & 1)
	input.sprint = bool(int(buttons) & 2)
	input.crouch = bool(int(buttons) & 4)
	input.pitch = aim
	input.fire = bool(int(buttons) & 8)
	input.reload = bool(int(buttons) & 16)
	input.weapon = int(selection)
	input.observed_tick = int(observed)
	input.role = int(class_choice)
	input.ability = bool(int(buttons) & 32)
	input.revive = bool(int(buttons) & 64)
	input.team = int(team_choice)
	return input
