extends Resource
class_name ObjectiveRules

@export_range(0.1, 60.0) var warmup_seconds: float = 12.0
@export_range(1.0, 900.0) var round_seconds: float = 240.0
@export_range(0.1, 60.0) var result_seconds: float = 12.0
@export_range(0.1, 30.0) var build_seconds: float = 4.0
@export_range(0.1, 30.0) var arm_seconds: float = 3.0
@export_range(0.1, 30.0) var defuse_seconds: float = 3.5
@export_range(0.1, 60.0) var fuse_seconds: float = 14.0
