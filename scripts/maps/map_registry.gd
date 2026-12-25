extends RefCounted

const DEFAULT_MAP_ID := "siltworks"
const MapDefinitionScript := preload("res://scripts/maps/map_definition.gd")
const SILTWORKS_DEFINITION := preload("res://resources/maps/siltworks.tres")
const SILTWORKS_ARENA := preload("res://scripts/networking/siltworks_arena.gd")


static func definition(map_id: String):
	return SILTWORKS_DEFINITION if map_id == DEFAULT_MAP_ID else null


static func arena(map_id: String, show_geometry: bool) -> Node3D:
	var result: Node3D
	match map_id:
		DEFAULT_MAP_ID:
			result = SILTWORKS_ARENA.new()
		_:
			result = SILTWORKS_ARENA.new()
	result.show_geometry = show_geometry
	return result


static func normalize_map_id(map_id: String) -> String:
	return map_id if definition(map_id) != null else DEFAULT_MAP_ID
