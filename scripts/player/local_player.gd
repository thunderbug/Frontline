extends Node3D
class_name LocalPlayer

signal network_input(
	axis: Vector2, yaw: float, jump: bool, sprint: bool, crouch: bool,
	pitch: float, fire: bool, reload: bool, weapon: int, role: int, ability: bool, revive: bool,
	team: int
)

const EYE_RECOVERY_SPEED: float = 5.0
const Settings := preload("res://scripts/ui/client_settings.gd")
const CAMERA_RADIUS: float = 0.14
const LOOK_LIMIT: float = deg_to_rad(89.0)

var _yaw: float = 0.0
var _pitch: float = 0.0
var _eye_height: float = PlayerMovement.STANDING_EYE
var _lean_offset: float = 0.0
var _recoil_kick: float = 0.0
var _camera_query := PhysicsShapeQueryParameters3D.new()
var network_controlled: bool = false
var specialist_weapon: int = -1
var loadout: CombatPlayer
var _wheel_slot := -1
var _wheel_pending := false
var _wheel_until := 0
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


func reset_spawn_view(yaw: float) -> void:
	_yaw = yaw
	_pitch = 0.0
	_recoil_kick = 0.0
	_lean_offset = 0.0


func add_recoil_kick(degrees: float) -> void:
	_recoil_kick = minf(_recoil_kick + deg_to_rad(degrees), deg_to_rad(5.0))


func is_leaning() -> bool:
	return absf(_lean_offset) > 0.02


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and loadout != null and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			if loadout.is_alive():
				_cycle_weapon(1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)
			return
	if event.is_action_pressed(&"ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var sensitivity := deg_to_rad(body.tuning.mouse_sensitivity * Settings.sensitivity)
		_yaw = wrapf(_yaw - event.screen_relative.x * sensitivity, -PI, PI)
		# Keep mouse pitch responsive between physics ticks. Simulation uses yaw only.
		_pitch = clampf(_pitch - event.screen_relative.y * sensitivity, -LOOK_LIMIT, LOOK_LIMIT)
		camera.rotation.x = _pitch + _recoil_kick


func _cycle_weapon(direction: int) -> void:
	# Accumulate rapid wheel ticks even before the next server snapshot.
	var now := Time.get_ticks_msec()
	if _wheel_slot < 0 or now >= _wheel_until:
		_wheel_slot = loadout.active_weapon
	for step in WeaponDefinition.Slot.COUNT:
		_wheel_slot = posmod(_wheel_slot + direction, WeaponDefinition.Slot.COUNT)
		if loadout.class_config().allows_weapon(_wheel_slot):
			_wheel_pending = true
			_wheel_until = now + 300
			return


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
		var weapon := -1
		if captured and Input.is_action_just_pressed(&"weapon_rifle"):
			weapon = WeaponDefinition.Slot.RIDGE
		elif captured and Input.is_action_just_pressed(&"weapon_smg"):
			weapon = WeaponDefinition.Slot.RELAY
		elif captured and Input.is_action_just_pressed(&"weapon_sidearm"):
			weapon = WeaponDefinition.Slot.SIDEARM
		elif captured and Input.is_action_just_pressed(&"weapon_specialist"):
			weapon = specialist_weapon
		elif captured and Input.is_action_just_pressed(&"weapon_pulse"):
			weapon = WeaponDefinition.Slot.PULSE
		if weapon >= 0 or not captured:
			_wheel_slot = -1
		elif _wheel_pending:
			weapon = _wheel_slot
		_wheel_pending = false
		var role := -1
		if captured and Input.is_action_just_pressed(&"class_soldier"):
			role = ClassDefinition.Role.SOLDIER
		elif captured and Input.is_action_just_pressed(&"class_medic"):
			role = ClassDefinition.Role.MEDIC
		elif captured and Input.is_action_just_pressed(&"class_engineer"):
			role = ClassDefinition.Role.ENGINEER
		elif captured and Input.is_action_just_pressed(&"class_support"):
			role = ClassDefinition.Role.SUPPORT
		elif captured and Input.is_action_just_pressed(&"class_scout"):
			role = ClassDefinition.Role.SCOUT
		var team := -1
		if captured and Input.is_action_just_pressed(&"team_tide"):
			team = 0
		elif captured and Input.is_action_just_pressed(&"team_ember"):
			team = 1
		network_input.emit(
			axis, _yaw, jump, sprint, crouch, _pitch,
			captured and Input.is_action_pressed(&"fire") and is_zero_approx(lean) and not is_leaning(),
			captured and Input.is_action_just_pressed(&"reload"), weapon, role,
			captured and Input.is_action_pressed(&"class_ability"),
			captured and Input.is_action_just_pressed(&"class_revive"), team
		)
		rotation.y = angle_difference(body.rotation.y, _yaw)
	else:
		body.simulate(axis, _yaw, jump, sprint, crouch, delta)
	update_view(lean, delta)


func update_view(lean: float, delta: float) -> void:
	# Lower immediately so entry into a crouch-height space cannot clip the camera.
	_eye_height = PlayerMovement.CROUCH_EYE if body.crouching else move_toward(
		_eye_height, PlayerMovement.STANDING_EYE, EYE_RECOVERY_SPEED * delta
	)
	_recoil_kick = move_toward(_recoil_kick, 0.0, deg_to_rad(3.0) * delta)
	camera.rotation.x = _pitch + _recoil_kick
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
