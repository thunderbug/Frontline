extends Resource
class_name WeaponDefinition

enum Slot { RIDGE, RELAY, SIDEARM, HEAVY, CARBINE, MARKSMAN, PULSE, COUNT }

@export var display_name: String
@export_range(1, 200) var damage: int = 25
@export_range(1, 100) var capacity: int = 20
@export_range(0, 400) var starting_reserve: int = 60
@export_range(0.01, 2.0) var shot_interval: float = 0.18
@export_range(0.1, 10.0) var reload_seconds: float = 1.7
@export_range(1.0, 200.0) var reach: float = 60.0
@export_range(0.0, 10.0) var spread_degrees: float = 0.4
@export_range(0.0, 10.0) var recoil_degrees: float = 0.8
@export_range(0.0, 8.0) var pulse_radius: float = 0.0
