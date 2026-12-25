extends Node

const CONFIG_SCRIPT := preload("res://scripts/networking/server_config.gd")
const MapPackageScript := preload("res://scripts/maps/map_package.gd")

func _ready() -> void:
	_launch.call_deferred()

func _launch() -> void:
	var args := OS.get_cmdline_user_args()
	var session := get_parent() as NetworkSession
	var serve := args.has("--server")
	var join := args.has("--client")
	if serve == join:
		_fail("Specify either --server or --client")
		return
	var config := CONFIG_SCRIPT.new()
	var config_path := _argument_value(args, "--config=")
	if config_path.is_empty() and serve:
		config_path = "res://server.cfg"
	if not config_path.is_empty():
		var config_error := config.load_from(config_path)
		if not config_error.is_empty():
			_fail(config_error)
			return
	var address: String = config.bind_address if serve else "127.0.0.1"
	var port: int = config.port
	var mode: String = config.mode
	var telemetry: bool = config.telemetry
	var bots: int = config.bots
	var rules_path := ""
	var map_package = MapPackageScript.new()
	var map_package_configured := false
	if serve and not config.map_rotation.is_empty():
		var selected_map: String = config.map_rotation[0]
		rules_path = config.map_rules.get(selected_map, "")
		var configured_package = config.package_for(selected_map)
		if configured_package != null:
			map_package = configured_package
			map_package_configured = true
	for argument in args:
		if argument.begins_with("--config="):
			continue
		elif argument.begins_with("--port="):
			port = _integer_argument(argument, "--port=", 1, 65535, "port")
		elif serve and argument.begins_with("--bind="):
			address = argument.trim_prefix("--bind=")
		elif join and argument.begins_with("--host="):
			address = argument.trim_prefix("--host=")
		elif serve and argument.begins_with("--mode="):
			mode = argument.trim_prefix("--mode=")
		elif serve and argument.begins_with("--objective-rules="):
			rules_path = argument.trim_prefix("--objective-rules=")
		elif serve and argument == "--telemetry":
			telemetry = true
		elif serve and argument.begins_with("--bots="):
			bots = _integer_argument(argument, "--bots=", 0, NetworkSession.MAX_PLAYERS, "bots")
		elif serve and argument.begins_with("--map-id="):
			map_package.map_id = argument.trim_prefix("--map-id=")
			map_package_configured = true
		elif serve and argument.begins_with("--map-name="):
			map_package.display_name = argument.trim_prefix("--map-name=")
		elif serve and argument.begins_with("--map-version="):
			map_package.version = argument.trim_prefix("--map-version=")
		elif serve and argument.begins_with("--map-url="):
			map_package.package_url = argument.trim_prefix("--map-url=")
		elif serve and argument.begins_with("--map-sha256="):
			map_package.sha256 = argument.trim_prefix("--map-sha256=")
		elif serve and argument.begins_with("--map-entry="):
			map_package.entry_scene = argument.trim_prefix("--map-entry=")
		elif argument not in ["--server", "--client"]:
			_fail("Unknown network option %s" % argument)
			return
	if serve and not address.is_valid_ip_address():
		_fail("Bind address must be an IPv4 or IPv6 address")
		return
	if join and address.is_empty():
		_fail("Host must not be empty")
		return
	if port < 1 or port > 65535 or mode not in ["objective", "skirmish"]:
		_fail("Invalid server port or mode")
		return
	session.connection_ended.connect(_fail)
	var result: Error
	if serve:
		var rules: ObjectiveRules = null
		if mode == "objective":
			rules = config.rules_for(config.map_rotation[0] if not config.map_rotation.is_empty() else "siltworks")
			if not rules_path.is_empty():
				rules = load(rules_path) as ObjectiveRules
			if rules == null:
				_fail("Could not load objective rules")
				return
		if map_package_configured:
			var map_error: String = map_package.validate()
			if not map_error.is_empty():
				_fail("Invalid map package manifest: %s" % map_error)
				return
		print("Server '%s' rotation: %s" % [config.hostname, ", ".join(config.map_rotation)])
		var selected_map_id := config.map_rotation[0] if not config.map_rotation.is_empty() else "siltworks"
		result = session.start_server(address, port, rules, telemetry, bots,
			map_package if map_package_configured else null, selected_map_id)
	else:
		if DisplayServer.get_name() != "headless":
			var settings := preload("res://scripts/ui/client_settings.gd").new()
			settings.load_from()
			settings.apply()
		result = session.start_client(address, port, DisplayServer.get_name() != "headless")
	if result != OK:
		_fail("Could not start Frontline network session (%s)" % error_string(result))

func _argument_value(args: PackedStringArray, prefix: String) -> String:
	for argument in args:
		if argument.begins_with(prefix):
			return argument.trim_prefix(prefix)
	return ""

func _integer_argument(argument: String, prefix: String, minimum: int, maximum: int, label: String) -> int:
	var value := argument.trim_prefix(prefix)
	if not value.is_valid_int() or value.to_int() < minimum or value.to_int() > maximum:
		_fail("%s must be between %d and %d" % [label, minimum, maximum])
	return value.to_int()

func _fail(message: String) -> void:
	printerr(message)
	get_tree().quit(1)
