extends Resource
class_name MovementConfig

@export_group("Speed (m/s)")
@export_range(0.1, 20.0) var run_speed: float = 6.4
@export_range(0.1, 20.0) var sprint_speed: float = 9.0
@export_range(0.1, 20.0) var crouch_speed: float = 2.8
@export_group("Acceleration (m/s²)")
@export_range(0.1, 100.0) var ground_acceleration: float = 44.0
@export_range(0.1, 100.0) var ground_deceleration: float = 52.0
@export_range(0.1, 100.0) var air_acceleration: float = 8.0
@export_range(0.1, 60.0) var gravity: float = 24.0
@export_range(0.1, 20.0, 0.1, "suffix:m/s") var jump_speed: float = 7.0
@export_group("Stamina (0–1)")
@export_range(0.01, 2.0) var stamina_drain_per_second: float = 0.22
@export_range(0.01, 2.0) var stamina_recovery_per_second: float = 0.29
@export_range(0.0, 3.0, 0.05, "suffix:s") var stamina_recovery_delay: float = 0.65
@export_group("View")
@export_range(0.01, 1.0, 0.01, "suffix:°/px") var mouse_sensitivity: float = 0.11
@export_range(0.0, 1.0, 0.01, "suffix:m") var lean_distance: float = 0.62
@export_range(0.0, 25.0, 0.1, "suffix:°") var lean_angle: float = 11.0
@export_range(0.1, 20.0, 0.1, "suffix:m/s") var lean_speed: float = 4.5
