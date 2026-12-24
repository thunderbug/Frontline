extends RefCounted

const PATH := "user://client.cfg"
const DEFAULT_HOST := "127.0.0.1"
const DEFAULT_PORT := 24580
const ACTIONS := {
	&"move_forward": "Move forward",
	&"move_back": "Move back",
	&"move_left": "Move left",
	&"move_right": "Move right",
	&"jump": "Jump",
	&"sprint": "Sprint",
	&"crouch": "Crouch",
	&"lean_left": "Lean left",
	&"lean_right": "Lean right",
	&"fire": "Fire",
	&"reload": "Reload",
	&"weapon_rifle": "Select rifle",
	&"weapon_smg": "Select SMG",
	&"weapon_sidearm": "Select sidearm",
	&"weapon_specialist": "Select specialist weapon",
	&"weapon_pulse": "Select Echo Pulse",
	&"class_soldier": "Select Soldier",
	&"class_medic": "Select Medic",
	&"class_engineer": "Select Engineer",
	&"class_support": "Select Support",
	&"class_scout": "Select Scout",
	&"class_ability": "Class ability",
	&"class_revive": "Revive",
	&"team_tide": "Join Breakwater",
	&"team_ember": "Join Ironbank",
}

static var sensitivity: float = 1.0
var volume: float = 1.0
var weapons_volume: float = 1.0
var foley_volume: float = 1.0
var objective_volume: float = 1.0
var ui_volume: float = 1.0
var fullscreen: bool = false
var host: String = DEFAULT_HOST
var port: int = DEFAULT_PORT
var bindings: Dictionary[StringName, InputEvent] = {}


func load_from(path: String = PATH) -> void:
	var config := ConfigFile.new()
	if config.load(path) != OK:
		return
	var saved_sensitivity: Variant = config.get_value("controls", "sensitivity", 1.0)
	if _is_number(saved_sensitivity):
		sensitivity = clampf(float(saved_sensitivity), 0.1, 4.0)
	var saved_volume: Variant = config.get_value("audio", "volume", 1.0)
	if _is_number(saved_volume):
		volume = clampf(float(saved_volume), 0.0, 1.0)
	weapons_volume = _audio_value(config, "weapons", weapons_volume)
	foley_volume = _audio_value(config, "foley", foley_volume)
	objective_volume = _audio_value(config, "objective", objective_volume)
	ui_volume = _audio_value(config, "ui", ui_volume)
	fullscreen = config.get_value("video", "fullscreen", false) == true
	var saved_host: Variant = config.get_value("connection", "host", DEFAULT_HOST)
	if saved_host is String and not saved_host.strip_edges().is_empty():
		host = saved_host.strip_edges().left(253)
	var saved_port: Variant = config.get_value("connection", "port", DEFAULT_PORT)
	if saved_port is int and saved_port >= 1 and saved_port <= 65535:
		port = saved_port
	for action: StringName in ACTIONS:
		if not InputMap.has_action(action):
			continue
		var key: Variant = config.get_value("bindings", String(action), 0)
		if key is int and key != 0 and key not in [KEY_ESCAPE, KEY_F10, KEY_TAB]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			bindings[action] = event


func save_to(path: String = PATH) -> Error:
	var config := ConfigFile.new()
	config.set_value("controls", "sensitivity", sensitivity)
	config.set_value("audio", "volume", volume)
	config.set_value("audio", "weapons", weapons_volume)
	config.set_value("audio", "foley", foley_volume)
	config.set_value("audio", "objective", objective_volume)
	config.set_value("audio", "ui", ui_volume)
	config.set_value("video", "fullscreen", fullscreen)
	config.set_value("connection", "host", host)
	config.set_value("connection", "port", port)
	for action: StringName in bindings:
		var event := bindings[action] as InputEventKey
		config.set_value("bindings", String(action), event.physical_keycode)
	return config.save(path)


func apply() -> void:
	for action: StringName in ACTIONS:
		if InputMap.has_action(action):
			Input.action_release(action)
			InputMap.action_erase_events(action)
			InputMap.action_add_event(action, binding_for(action))
	ensure_audio_buses()
	_set_bus_volume("Master", volume)
	_set_bus_volume("Weapons", weapons_volume)
	_set_bus_volume("Foley", foley_volume)
	_set_bus_volume("Objective", objective_volume)
	_set_bus_volume("UI", ui_volume)
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(
			DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		)


func binding_for(action: StringName) -> InputEvent:
	if bindings.has(action):
		return bindings[action]
	var setting: Dictionary = ProjectSettings.get_setting("input/" + String(action))
	var events: Array = setting["events"]
	return events[0] as InputEvent


static func ensure_audio_buses() -> void:
	for bus_name in ["Weapons", "Foley", "Objective", "UI"]:
		var index := AudioServer.get_bus_index(bus_name)
		if index < 0:
			AudioServer.add_bus()
			index = AudioServer.get_bus_count() - 1
			AudioServer.set_bus_name(index, bus_name)
		AudioServer.set_bus_send(index, "Master")


func _set_bus_volume(bus_name: String, value: float) -> void:
	var index := AudioServer.get_bus_index(bus_name)
	if index < 0:
		return
	AudioServer.set_bus_mute(index, is_zero_approx(value))
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(value, 0.001)))


func _audio_value(config: ConfigFile, key: String, fallback: float) -> float:
	var value: Variant = config.get_value("audio", key, fallback)
	return clampf(float(value), 0.0, 1.0) if _is_number(value) else fallback


func _is_number(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(float(value))
