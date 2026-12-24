extends RefCounted
class_name ServerConfig

const MapPackageScript := preload("res://scripts/maps/map_package.gd")
const DEFAULT_PORT: int = 24580

var hostname: String = "Frontline Server"
var bind_address: String = "127.0.0.1"
var port: int = DEFAULT_PORT
var mode: String = "objective"
var bots: int = 0
var telemetry: bool = false
var map_rotation: Array[String] = ["siltworks"]
var map_rules: Dictionary = {}
var map_packages: Dictionary = {}

func load_from(path: String) -> String:
	if not FileAccess.file_exists(path):
		return ""
	var config := ConfigFile.new()
	var result := config.load(path)
	if result != OK:
		return "Could not read server config %s (%s)." % [path, error_string(result)]
	hostname = str(config.get_value("server", "hostname", hostname)).strip_edges()
	bind_address = str(config.get_value("server", "bind", bind_address)).strip_edges()
	port = int(config.get_value("server", "port", port))
	mode = str(config.get_value("server", "mode", mode)).strip_edges()
	bots = int(config.get_value("server", "bots", bots))
	telemetry = bool(config.get_value("server", "telemetry", telemetry))
	var rotation_value: Variant = config.get_value("maps", "rotation", ",".join(map_rotation))
	map_rotation.clear()
	for map_id in str(rotation_value).split(","):
		map_id = map_id.strip_edges()
		if not map_id.is_empty():
			map_rotation.append(map_id)
	if map_rotation.is_empty():
		return "Map rotation must contain at least one map ID."
	for map_id in map_rotation:
		var section := "map." + map_id
		map_rules[map_id] = str(config.get_value(section, "rules", "res://resources/match/siltworks.tres"))
		map_packages[map_id] = {"map_id": map_id, "display_name": str(config.get_value(section, "name", map_id.capitalize())), "version": str(config.get_value(section, "version", "1.0.0")), "package_url": str(config.get_value(section, "download_url", "")), "sha256": str(config.get_value(section, "sha256", "")), "entry_scene": str(config.get_value(section, "entry_scene", "res://scenes/networking/network_session.tscn"))}
	return validate()

func validate() -> String:
	if hostname.is_empty() or hostname.length() > 80:
		return "Server hostname must contain 1 to 80 characters."
	if not bind_address.is_valid_ip_address():
		return "Server bind must be an IPv4 or IPv6 address."
	if port < 1 or port > 65535:
		return "Server port must be between 1 and 65535."
	if mode not in ["objective", "skirmish"]:
		return "Server mode must be objective or skirmish."
	if bots < 0 or bots > 12:
		return "Server bots must be between 0 and 12."
	return ""

func rules_for(map_id: String) -> ObjectiveRules:
	return load(map_rules.get(map_id, "res://resources/match/siltworks.tres")) as ObjectiveRules

func package_for(map_id: String) -> MapPackage:
	var data: Dictionary = map_packages.get(map_id, {})
	if data.is_empty() or str(data.get("package_url", "")).is_empty():
		return null
	return MapPackageScript.from_dictionary(data)
