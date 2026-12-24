extends Node


func _ready() -> void:
	_launch.call_deferred()


func _launch() -> void:
	var args := OS.get_cmdline_user_args()
	var session := get_parent() as NetworkSession
	var address := "127.0.0.1"
	var port := NetworkSession.DEFAULT_PORT
	var mode := "objective"
	var rules_path := ""
	var telemetry := false
	var bots := 0
	var serve := args.has("--server")
	var join := args.has("--client")
	if serve == join:
		_fail("Specify either --server or --client")
		return
	for argument in args:
		if argument.begins_with("--port="):
			var value := argument.trim_prefix("--port=")
			if not value.is_valid_int() or value.to_int() < 1 or value.to_int() > 65535:
				_fail("Port must be an integer from 1 to 65535")
				return
			port = value.to_int()
		elif serve and argument.begins_with("--bind="):
			address = argument.trim_prefix("--bind=")
			if not address.is_valid_ip_address():
				_fail("Bind address must be an IPv4 or IPv6 address")
				return
		elif join and argument.begins_with("--host="):
			address = argument.trim_prefix("--host=")
			if address.is_empty():
				_fail("Host must be a hostname or IP address")
				return
		elif serve and argument.begins_with("--mode="):
			mode = argument.trim_prefix("--mode=")
			if mode not in ["objective", "skirmish"]:
				_fail("Mode must be objective or skirmish")
				return
		elif serve and argument.begins_with("--objective-rules="):
			rules_path = argument.trim_prefix("--objective-rules=")
			if not rules_path.begins_with("res://") or not rules_path.ends_with(".tres"):
				_fail("Objective rules must be a res:// path to an ObjectiveRules .tres")
				return
		elif serve and argument == "--telemetry":
			telemetry = true
		elif serve and argument.begins_with("--bots="):
			var bot_text := argument.trim_prefix("--bots=")
			if not bot_text.is_valid_int() or bot_text.to_int() < 0 or bot_text.to_int() > NetworkSession.MAX_PLAYERS:
				_fail("Bots must be an integer from 0 to %d" % NetworkSession.MAX_PLAYERS)
				return
			bots = bot_text.to_int()
		elif argument not in ["--server", "--client"]:
			_fail("Unknown network option %s" % argument)
			return
	session.connection_ended.connect(_fail)
	var result: Error
	if serve:
		var rules: ObjectiveRules
		if mode == "objective":
			rules = preload("res://resources/match/siltworks.tres")
			if not rules_path.is_empty():
				rules = load(rules_path) as ObjectiveRules
				if rules == null:
					_fail("Could not load ObjectiveRules from %s" % rules_path)
					return
		elif not rules_path.is_empty():
			_fail("Objective rules require objective mode")
			return
		result = session.start_server(address, port, rules, telemetry, bots)
	else:
		if DisplayServer.get_name() != "headless":
			var settings := preload("res://scripts/ui/client_settings.gd").new()
			settings.load_from()
			settings.apply()
		result = session.start_client(address, port, DisplayServer.get_name() != "headless")
	if result != OK:
		_fail("Could not start Frontline network session (%s)" % error_string(result))


func _fail(message: String) -> void:
	printerr(message)
	get_tree().quit(1)
