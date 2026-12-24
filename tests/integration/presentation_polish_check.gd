extends SceneTree

var _failed := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var settings := preload("res://scripts/ui/client_settings.gd").new()
	settings.ensure_audio_buses()
	for bus_name in ["Weapons", "Foley", "Objective", "UI"]:
		_check(AudioServer.get_bus_index(bus_name) >= 0, "%s audio bus exists" % bus_name)

	var character := FactionCharacter.new()
	root.add_child(character)
	character.configure(0, ClassDefinition.Role.MEDIC)
	await process_frame
	_check(character.get_node_or_null("RoleMarker") != null, "Class character has a role marker")

	var arena := SiltworksArena.new()
	arena.show_geometry = false
	root.add_child(arena)
	await physics_frame
	_check(_count_meshes(arena) == 0, "Headless presentation creates no meshes")

	if not _failed:
		print("PASS: presentation polish audio buses, class marker and headless budget")
	quit(1 if _failed else 0)


func _count_meshes(node: Node) -> int:
	var count := 0
	for child in node.get_children():
		if child is MeshInstance3D:
			count += 1
		count += _count_meshes(child)
	return count


func _check(passed: bool, description: String) -> void:
	if not passed:
		_failed = true
		printerr("FAIL: " + description)
