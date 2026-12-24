extends SceneTree

var _failed := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var arena := SiltworksArena.new()
	arena.show_geometry = true
	root.add_child(arena)
	await process_frame
	_check(arena.get_node_or_null("BridgeConstructionFrame") != null, "Siltworks bridge presentation exists")
	_check(arena.get_node_or_null("RelayPresentation") != null, "Siltworks relay presentation exists")

	arena.update_objective(ObjectiveRound.Objective.BRIDGE, 1, 4)
	await physics_frame
	_check(not _has_bridge(arena), "Bridge collision stays closed during staged construction")

	arena.update_objective(ObjectiveRound.Objective.TARGET, 4, 4)
	await physics_frame
	_check(_has_bridge(arena), "Bridge collision opens after construction")

	arena.update_objective(ObjectiveRound.Objective.ARMED, 0, 1)
	_check(arena.get_node("RelayPresentation").visible, "Relay remains visible while armed")
	arena.update_objective(ObjectiveRound.Objective.DESTROYED, 0, 1)
	_check(not arena.get_node("RelayPresentation").visible, "Relay presentation hides after detonation")
	if not _failed:
		print("PASS: Siltworks visual presentation and objective state transitions")
	quit(1 if _failed else 0)


func _has_bridge(arena: SiltworksArena) -> bool:
	var query := PhysicsRayQueryParameters3D.create(Vector3(0, 1, 0), Vector3(0, -1, 0), CombatMatch.WORLD_LAYER)
	return not arena.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _check(passed: bool, description: String) -> void:
	if not passed:
		_failed = true
		printerr("FAIL: " + description)
