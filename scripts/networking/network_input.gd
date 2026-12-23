extends RefCounted
class_name NetworkInput

const WIDTH: int = 5
const MAX_SEQUENCE: int = 2147483647

var sequence: int = 0
var axis := Vector2.ZERO
var yaw: float = 0.0
var jump: bool = false
var sprint: bool = false
var crouch: bool = false


func append_to(packet: PackedFloat64Array) -> void:
	var buttons := int(jump) | (int(sprint) << 1) | (int(crouch) << 2)
	packet.append_array(PackedFloat64Array([sequence, axis.x, axis.y, yaw, buttons]))


static func read(packet: PackedFloat64Array, offset: int) -> NetworkInput:
	var sequence_value := packet[offset]
	var x := packet[offset + 1]
	var y := packet[offset + 2]
	var look := packet[offset + 3]
	var buttons := packet[offset + 4]
	if not is_finite(sequence_value) or sequence_value < 1 or sequence_value > MAX_SEQUENCE:
		return null
	if sequence_value != floorf(sequence_value):
		return null
	if not is_finite(x) or not is_finite(y) or absf(x) > 1 or absf(y) > 1:
		return null
	if not is_finite(look) or absf(look) > PI:
		return null
	if not is_finite(buttons) or buttons < 0 or buttons > 7 or buttons != floorf(buttons):
		return null
	var input := NetworkInput.new()
	input.sequence = int(sequence_value)
	input.axis = Vector2(x, y).limit_length()
	input.yaw = look
	input.jump = bool(int(buttons) & 1)
	input.sprint = bool(int(buttons) & 2)
	input.crouch = bool(int(buttons) & 4)
	return input
