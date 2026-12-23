extends Node3D
class_name LocalPlayer

signal network_input(
	axis: Vector2, yaw: float, jump: bool, sprint: bool, crouch: bool
)

const STANDING_EYE: float = 1.60
const CROUCH_EYE: float = 0.93
const EYE_RECOVERY_SPEED: float = 5.0
const CAMERA_RADIUS: float = 0.14
const LOOK_LIMIT: float = deg_to_rad(89.0)

var _yaw: float = 0.0
var _pitch: float = 0.0
var _eye_height: float = STANDING_EYE
var _lean_offset: float = 0.0
var _camera_query := PhysicsShapeQueryParameters3D.new()
var network_controlled: bool = false
@onready var body: PlayerMovement = get_parent() as PlayerMovement
@onready var camera: Camera3D = $Camera3D


func _ready() -> void:
	_yaw = body.rotation.y
	var camera_sphere := SphereShape3D.new()
	camera_sphere.radius = CAMERA_RADIUS
	_camera_query.shape = camera_sphere
	_camera_query.exclude = [body.get_rid()]
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var sensitivity := deg_to_rad(body.tuning.mouse_sensitivity)
		_yaw = wrapf(_yaw - event.screen_relative.x * sensitivity, -PI, PI)
		# Keep mouse pitch responsive between physics ticks. Simulation uses yaw only.
		_pitch = clampf(_pitch - event.screen_relative.y * sensitivity, -LOOK_LIMIT, LOOK_LIMIT)
		camera.rotation.x = _pitch


func _physics_process(delta: float) -> void:
	var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	var axis := Vector2.ZERO
	var lean: float = 0.0
	if captured:
		axis = Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
		lean = Input.get_axis(&"lean_left", &"lean_right")
	var jump := captured and Input.is_action_just_pressed(&"jump")
	var sprint := captured and Input.is_action_pressed(&"sprint")
	var crouch := captured and Input.is_action_pressed(&"crouch")
	if network_controlled:
		network_input.emit(axis, _yaw, jump, sprint, crouch)
		rotation.y = angle_difference(body.rotation.y, _yaw)
	else:
		body.simulate(axis, _yaw, jump, sprint, crouch, delta)
	update_view(lean, delta)


func update_view(lean: float, delta: float) -> void:
	# Lower immediately so entry into a crouch-height space cannot clip the camera.
	_eye_height = CROUCH_EYE if body.crouching else move_toward(
		_eye_height, STANDING_EYE, EYE_RECOVERY_SPEED * delta
	)
	var target := lean * body.tuning.lean_distance
	_lean_offset = move_toward(_lean_offset, target, body.tuning.lean_speed * delta)
	_lean_offset *= _lean_clearance(_lean_offset)
	camera.position = Vector3(_lean_offset, _eye_height, 0.0)
	var lean_ratio := _lean_offset / maxf(body.tuning.lean_distance, 0.001)
	camera.rotation.z = deg_to_rad(-lean_ratio * body.tuning.lean_angle)


func _lean_clearance(offset: float) -> float:
	var start := global_position + Vector3.UP * _eye_height
	var motion := global_basis.x * offset
	if motion.is_zero_approx():
		return 1.0
	var space := get_world_3d().direct_space_state
	_camera_query.collision_mask = body.collision_mask
	_camera_query.transform = Transform3D(Basis.IDENTITY, start)
	_camera_query.motion = motion
	# cast_motion ignores shapes already intersecting its start.
	if not space.intersect_shape(_camera_query, 1).is_empty():
		return 0.0
	var cast := space.cast_motion(_camera_query)
	return cast[0] if not cast.is_empty() else 0.0
