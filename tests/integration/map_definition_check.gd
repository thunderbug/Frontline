extends SceneTree

var _failed := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var registry := preload("res://scripts/maps/map_registry.gd")
	var definition = registry.definition("siltworks")
	_check(definition != null, "Siltworks has a map definition")
	_check(definition.map_id == "siltworks", "Map definition preserves its ID")
	_check(definition.spawn_positions.size() == NetworkSession.MAX_PLAYERS,
		"Map definition provides all player spawn slots")
	_check(registry.normalize_map_id("missing") == "siltworks", "Unknown maps use the safe default")
	var round := ObjectiveRound.new()
	round.configure_map(definition)
	_check(round.map_id == "siltworks", "Objective round receives the map ID")
	_check(round.work_point() == definition.build_point, "Objective round receives map build point")
	if not _failed:
		print("PASS: map definition registry and objective configuration")
	quit(1 if _failed else 0)


func _check(passed: bool, description: String) -> void:
	if not passed:
		_failed = true
		printerr("FAIL: " + description)
