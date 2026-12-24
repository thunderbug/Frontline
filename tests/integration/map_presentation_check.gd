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
	var headless_arena := SiltworksArena.new()
	headless_arena.show_geometry = false
	root.add_child(headless_arena)
	await process_frame
	_check(_has_solid_prop(headless_arena.get_node("BridgeConstructionFrame")), "Headless map retains solid bridge props")
	_check(_count_meshes(headless_arena) == 0, "Headless map creates no render meshes")
	var practice := preload("res://scripts/networking/network_arena.gd").new()
	practice.show_geometry = true
	root.add_child(practice)
	await process_frame
	_check(_has_pbr_mesh(practice), "Skirmish presentation uses imported PBR materials")
	if not _failed:
		print("PASS: Siltworks visual presentation and objective state transitions")
	quit(1 if _failed else 0)


func _has_bridge(arena: SiltworksArena) -> bool:
	var query := PhysicsRayQueryParameters3D.create(Vector3(0, 1, 0), Vector3(0, -1, 0), CombatMatch.WORLD_LAYER)
	return not arena.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _has_pbr_mesh(root_node: Node) -> bool:
	for child in root_node.get_children():
		if child is MeshInstance3D:
			var material := child.get_active_material(0) as StandardMaterial3D
			if material != null and material.albedo_texture != null and material.normal_enabled \
				and material.normal_texture != null and material.roughness_texture != null:
				_check(material.albedo_texture.get_image().has_mipmaps(), "Imported PBR albedo has mipmaps")
				return true
		if _has_pbr_mesh(child):
			return true
	return false


func _has_solid_prop(root_node: Node) -> bool:
	for child in root_node.get_children():
		if child is StaticBody3D:
			for part in child.get_children():
				if part is CollisionShape3D and part.shape != null:
					return true
		if _has_solid_prop(child):
			return true
	return false


func _count_meshes(root_node: Node) -> int:
	var count := 0
	for child in root_node.get_children():
		if child is MeshInstance3D:
			count += 1
		count += _count_meshes(child)
	return count


func _check(passed: bool, description: String) -> void:
	if not passed:
		_failed = true
		printerr("FAIL: " + description)
