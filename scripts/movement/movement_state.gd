extends RefCounted
class_name MovementState

var position := Vector3.ZERO
var velocity := Vector3.ZERO
var yaw: float = 0.0
var stamina: float = 1.0
var recovery_delay: float = 0.0
var grounded: bool = false
var crouching: bool = false
var sprinting: bool = false
var sprint_exhausted: bool = false
