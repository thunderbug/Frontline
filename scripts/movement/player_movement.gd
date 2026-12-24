extends CharacterBody3D
class_name PlayerMovement

const BODY_RADIUS: float = 0.34
const STANDING_HEIGHT: float = 1.82
const CROUCH_HEIGHT: float = 1.12
const STANDING_EYE: float = 1.60
const CROUCH_EYE: float = 0.93

@export var tuning: MovementConfig = preload("res://resources/movement/default_movement.tres")

var stamina: float = 1.0
var crouching: bool = false
var sprinting: bool = false
var _grounded: bool = false
var _sprint_exhausted: bool = false
var _recovery_delay: float = 0.0
var _capsule := CapsuleShape3D.new()
var _stand_query := PhysicsShapeQueryParameters3D.new()
@onready var _collision: CollisionShape3D = $CollisionShape3D


func _ready() -> void:
	_capsule.radius = BODY_RADIUS
	_collision.shape = _capsule
	_set_crouching(false)
	# Check the entire extra volume of the standing capsule, above its shared base.
	var clearance := CapsuleShape3D.new()
	clearance.radius = BODY_RADIUS
	clearance.height = STANDING_HEIGHT - CROUCH_HEIGHT + 2.0 * BODY_RADIUS
	_stand_query.shape = clearance
	_stand_query.exclude = [get_rid()]


## Includes ground contact restored from a remote movement snapshot.
func is_grounded() -> bool:
	return _grounded


## Advance the body by one physics tick using input sampled by its caller.
func simulate(
	axis: Vector2, yaw: float, jump: bool, sprint: bool, crouch: bool, delta: float
) -> void:
	rotation.y = yaw
	if crouch and not crouching:
		_set_crouching(true)
	elif not crouch and crouching and _has_standing_clearance():
		_set_crouching(false)

	var grounded := _grounded
	var wish := Basis(Vector3.UP, yaw) * Vector3(axis.x, 0.0, axis.y)
	wish = wish.limit_length(1.0)
	_update_stamina(sprint, grounded and not crouching and axis.y < -0.1, delta)
	var speed := tuning.run_speed
	if crouching:
		speed = tuning.crouch_speed
	elif sprinting:
		speed = tuning.sprint_speed

	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	if grounded:
		var acceleration := tuning.ground_acceleration
		if wish.is_zero_approx():
			acceleration = tuning.ground_deceleration
		horizontal = horizontal.move_toward(wish * speed, acceleration * delta)
	elif not wish.is_zero_approx():
		# Steer at a limited rate and preserve momentum when no direction is held.
		var air_speed := maxf(speed, horizontal.length())
		horizontal = horizontal.move_toward(wish * air_speed, tuning.air_acceleration * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	# A small downward velocity maintains floor contact when idle.
	if grounded:
		velocity.y = -1.0
		if jump and not crouching:
			velocity.y = tuning.jump_speed
	else:
		velocity.y -= tuning.gravity * delta
	move_and_slide()
	_grounded = is_on_floor()


func capture_state() -> MovementState:
	var state := MovementState.new()
	state.position = global_position
	state.velocity = velocity
	state.yaw = rotation.y
	state.stamina = stamina
	state.recovery_delay = _recovery_delay
	state.grounded = _grounded
	state.crouching = crouching
	state.sprinting = sprinting
	state.sprint_exhausted = _sprint_exhausted
	return state


func restore_state(state: MovementState) -> void:
	global_position = state.position
	velocity = state.velocity
	rotation.y = state.yaw
	stamina = state.stamina
	_recovery_delay = state.recovery_delay
	_grounded = state.grounded
	sprinting = state.sprinting
	_sprint_exhausted = state.sprint_exhausted
	if crouching != state.crouching:
		_set_crouching(state.crouching)


func _set_crouching(enabled: bool) -> void:
	crouching = enabled
	var height := CROUCH_HEIGHT if enabled else STANDING_HEIGHT
	_capsule.height = height
	_collision.position.y = height * 0.5
	# Clearance queries in the same tick use the changed collision transform.
	_collision.force_update_transform()


func _has_standing_clearance() -> bool:
	var center := (STANDING_HEIGHT + CROUCH_HEIGHT) * 0.5 - BODY_RADIUS
	_stand_query.transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP * center)
	_stand_query.collision_mask = collision_mask
	return get_world_3d().direct_space_state.intersect_shape(_stand_query, 1).is_empty()


func _update_stamina(requested: bool, allowed: bool, delta: float) -> void:
	if not requested:
		_sprint_exhausted = false
	sprinting = requested and allowed and not _sprint_exhausted and stamina > 0.0
	if sprinting:
		stamina = maxf(0.0, stamina - tuning.stamina_drain_per_second * delta)
		_recovery_delay = tuning.stamina_recovery_delay
		_sprint_exhausted = is_zero_approx(stamina)
	else:
		_recovery_delay = maxf(0.0, _recovery_delay - delta)
		if _recovery_delay == 0.0:
			stamina = minf(1.0, stamina + tuning.stamina_recovery_per_second * delta)
