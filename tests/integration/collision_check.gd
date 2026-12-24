extends SceneTree

var _failed := false
var _a: PlayerMovement
var _b: PlayerMovement


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_add_floor()
	var arena := SiltworksArena.new()
	arena.show_geometry = false
	root.add_child(arena)
	await physics_frame
	var rail_query := PhysicsRayQueryParameters3D.create(
		Vector3(0, 0.8, 0), Vector3(3.0, 0.8, 0), CombatMatch.WORLD_LAYER
	)
	var rail_hit := root.get_world_3d().direct_space_state.intersect_ray(rail_query)
	_check(not rail_hit.is_empty() and rail_hit["collider"] is StaticBody3D,
		"Bridge rail blocks world raycasts")
	_a = preload("res://scenes/player/movement_body.tscn").instantiate() as PlayerMovement
	_b = preload("res://scenes/player/movement_body.tscn").instantiate() as PlayerMovement
	_a.position = Vector3(0, 0.12, -2.0)
	_b.position = Vector3(0, 0.12, 2.0)
	root.add_child(_a)
	root.add_child(_b)
	await process_frame
	CombatMatch.set_living_collision(_a, true)
	CombatMatch.set_living_collision(_b, true)
	_check(_a.collision_mask == (CombatMatch.WORLD_LAYER | CombatMatch.PLAYER_LAYER), "Living players include player collision")

	for index in 120:
		await physics_frame
		_a.simulate(Vector2(0, -1), PI, false, false, false, 1.0 / 60.0)
		_b.simulate(Vector2(0, -1), 0.0, false, false, false, 1.0 / 60.0)
	var separation := _a.global_position.distance_to(_b.global_position)
	_check(separation >= PlayerMovement.BODY_RADIUS * 2.0 - 0.04, "Living players do not overlap")

	var blocked_position := _b.global_position
	CombatMatch.set_living_collision(_b, false)
	for index in 90:
		await physics_frame
		_a.simulate(Vector2(0, -1), PI, false, false, false, 1.0 / 60.0)
	_check(_b.collision_layer == 0 and _b.collision_mask == 0, "Dead players are non-collidable")
	_check(_a.global_position.z > blocked_position.z, "Living player can pass a dead player")
	if not _failed:
		print("PASS: player-player collision and dead-player pass-through")
	quit(1 if _failed else 0)


func _add_floor() -> void:
	var floor := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(20, 1, 20)
	shape.shape = box
	floor.add_child(shape)
	floor.position = Vector3(0, -0.5, 0)
	root.add_child(floor)


func _check(passed: bool, description: String) -> void:
	if not passed:
		_failed = true
		printerr("FAIL: " + description)
