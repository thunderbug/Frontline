extends Resource
class_name CombatRules

@export_range(1, 200) var max_health: int = 100
@export_range(1.0, 15.0) var wave_seconds: float = 6.0
@export_range(0.0, 5.0) var minimum_respawn_seconds: float = 0.75
@export_range(0.0, 0.2) var max_rewind_seconds: float = 0.15
