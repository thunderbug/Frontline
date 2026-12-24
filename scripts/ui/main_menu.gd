extends CanvasLayer

const Settings := preload("res://scripts/ui/client_settings.gd")
const NETWORK_SCENE := "res://scenes/networking/network_session.tscn"
const CONNECT_SECONDS: float = 12.0

var settings := Settings.new()
var _session: NetworkSession
var _in_match: bool = false
var _panel: Control
var _host: LineEdit
var _port: LineEdit
var _join: Button
var _resume: Button
var _status: Label
var _timeout: Timer
var _volume: HSlider
var _weapons_volume: HSlider
var _foley_volume: HSlider
var _objective_volume: HSlider
var _ui_volume: HSlider
var _sensitivity: HSlider
var _fullscreen: CheckButton
var _bindings: OptionButton
var _rebind: Button
var _capturing: bool = false


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.has("--server") or args.has("--client") or OS.has_feature("dedicated_server"):
		get_tree().change_scene_to_file.call_deferred(NETWORK_SCENE)
		return
	settings.load_from()
	settings.apply()
	_build_menu()


func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if _in_match and event.physical_keycode in [KEY_ESCAPE, KEY_F10]:
		_capturing = false
		if _panel.visible:
			_resume_match()
		else:
			_panel.show()
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			_resume.grab_focus()
		get_viewport().set_input_as_handled()
	elif _capturing:
		_capturing = false
		get_viewport().set_input_as_handled()
		if event.physical_keycode == KEY_ESCAPE:
			_refresh_binding()
			return
		var action := _selected_action()
		if event.physical_keycode in [0, KEY_F10, KEY_TAB]:
			_status.text = "F10 opens the match menu. Tab shows the scoreboard."
		elif _key_in_use(action, event.physical_keycode):
			_status.text = "That key is already bound to another action."
		else:
			var binding := InputEventKey.new()
			binding.physical_keycode = event.physical_keycode
			settings.bindings[action] = binding
			_status.text = "Apply settings to use this binding."
		_refresh_binding()


func _connect_or_leave() -> void:
	if is_instance_valid(_session):
		var notice := "Left the match." if _in_match else "Connection cancelled."
		_session.disconnect_client()
		_return_to_menu(notice)
		return
	var host := _host.text.strip_edges()
	var port_text := _port.text.strip_edges()
	var port := port_text.to_int()
	if host.is_empty() or not port_text.is_valid_int() or port < 1 or port > 65535:
		_status.text = "Enter a server address and a UDP port from 1 to 65535."
		return
	settings.host = host
	settings.port = port
	_save_settings()
	_session = NetworkSession.new()
	_session.name = "NetworkSession"
	get_tree().root.add_child(_session)
	_session.connection_ended.connect(_return_to_menu)
	_session.player_joined.connect(_on_player_joined)
	var result := _session.start_client(host, port, DisplayServer.get_name() != "headless")
	if result != OK:
		_return_to_menu("Could not start connection (%s)." % error_string(result))
		return
	_status.text = "Connecting to %s on UDP port %d…" % [host, port]
	_join.text = "Cancel connection"
	_host.editable = false
	_port.editable = false
	_timeout.start(CONNECT_SECONDS)


func _on_player_joined(peer_id: int) -> void:
	if peer_id != multiplayer.get_unique_id():
		return
	_timeout.stop()
	_in_match = true
	_join.text = "Leave match"
	_resume.show()
	_status.text = "Connected. Press F10 during play to open this menu."
	_resume_match()


func _resume_match() -> void:
	_capturing = false
	_panel.hide()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _return_to_menu(message: String) -> void:
	_timeout.stop()
	if is_instance_valid(_session):
		# Release the RPC node path before a retry.
		_session.name = "ClosingSession"
		_session.queue_free()
	_session = null
	_in_match = false
	_capturing = false
	_host.editable = true
	_port.editable = true
	_resume.hide()
	_join.text = "Join server"
	_status.text = message
	_panel.show()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_join.grab_focus()


func _connection_timeout() -> void:
	if is_instance_valid(_session):
		_session.disconnect_client()
		_return_to_menu("Connection timed out. Check the address and UDP port.")


func _save_settings() -> void:
	Settings.sensitivity = _sensitivity.value
	settings.volume = _volume.value
	settings.weapons_volume = _weapons_volume.value
	settings.foley_volume = _foley_volume.value
	settings.objective_volume = _objective_volume.value
	settings.ui_volume = _ui_volume.value
	settings.fullscreen = _fullscreen.button_pressed
	settings.apply()
	var result := settings.save_to()
	_status.text = "Settings saved." if result == OK else "Could not save settings (%s)." % error_string(result)


func _selected_action() -> StringName:
	return Settings.ACTIONS.keys()[_bindings.selected]


func _key_in_use(action: StringName, key: Key) -> bool:
	for other: StringName in Settings.ACTIONS:
		if other != action:
			var binding := settings.binding_for(other) as InputEventKey
			if binding != null and binding.physical_keycode == key:
				return true
	return false


func _refresh_binding(_index: int = 0) -> void:
	_rebind.text = "Change %s" % settings.binding_for(_selected_action()).as_text()


func _start_rebind() -> void:
	_capturing = true
	_rebind.text = "Press a key"
	_status.text = "Press a key to bind it, or Escape to cancel."


func _reset_bindings() -> void:
	settings.bindings.clear()
	_refresh_binding()
	_status.text = "Default bindings selected. Apply settings to use them."


func _build_menu() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = Color("#10171d")
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel = backdrop
	var scroll := ScrollContainer.new()
	backdrop.add_child(scroll)
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	var card := PanelContainer.new()
	center.add_child(card)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#202b33")
	style.border_color = Color("#456473")
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	for side: Side in [SIDE_TOP, SIDE_LEFT, SIDE_BOTTOM, SIDE_RIGHT]:
		style.set_content_margin(side, 24.0)
	card.add_theme_stylebox_override("panel", style)
	var fields := VBoxContainer.new()
	fields.custom_minimum_size.x = 980
	fields.add_theme_constant_override("separation", 10)
	card.add_child(fields)
	var title := _label(fields, "Frontline")
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", Color("#79d2dc"))
	_label(fields, "Siltworks  |  Western Europe, 1944")
	for faction: FactionDefinition in CombatMatch.FACTIONS:
		var caption := _label(fields, "%s  ·  %s" % [faction.unit_name, faction.coalition])
		caption.add_theme_color_override("font_color", faction.marker_color)
	_add_limbo_dashboard(fields)
	fields.add_child(HSeparator.new())
	var connection_title := _label(fields, "SERVER CONNECTION")
	connection_title.add_theme_font_size_override("font_size", 16)
	_host = LineEdit.new()
	_host.text = settings.host
	_host.max_length = 253
	_row(fields, "Server address", _host)
	_port = LineEdit.new()
	_port.text = str(settings.port)
	_port.max_length = 5
	_row(fields, "UDP port", _port)
	_join = _button(fields, "Join server", _connect_or_leave)
	_host.text_submitted.connect(func(_value: String) -> void: _connect_or_leave())
	_port.text_submitted.connect(func(_value: String) -> void: _connect_or_leave())
	_resume = _button(fields, "Resume match", _resume_match)
	_resume.hide()
	fields.add_child(HSeparator.new())
	_sensitivity = _slider(fields, "Mouse sensitivity", 0.1, 4.0, 0.05, Settings.sensitivity)
	_volume = _slider(fields, "Master volume", 0.0, 1.0, 0.05, settings.volume)
	_weapons_volume = _slider(fields, "Weapons volume", 0.0, 1.0, 0.05, settings.weapons_volume)
	_foley_volume = _slider(fields, "Footsteps / reload volume", 0.0, 1.0, 0.05, settings.foley_volume)
	_objective_volume = _slider(fields, "Objective volume", 0.0, 1.0, 0.05, settings.objective_volume)
	_ui_volume = _slider(fields, "UI volume", 0.0, 1.0, 0.05, settings.ui_volume)
	_fullscreen = CheckButton.new()
	_fullscreen.button_pressed = settings.fullscreen
	_row(fields, "Fullscreen", _fullscreen)
	var binding_controls := HBoxContainer.new()
	fields.add_child(binding_controls)
	_bindings = OptionButton.new()
	for label: String in Settings.ACTIONS.values():
		_bindings.add_item(label)
	_bindings.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	binding_controls.add_child(_bindings)
	_rebind = _button(binding_controls, "", _start_rebind)
	_bindings.item_selected.connect(_refresh_binding)
	_refresh_binding()
	var buttons := HBoxContainer.new()
	fields.add_child(buttons)
	_button(buttons, "Apply settings", _save_settings)
	_button(buttons, "Reset bindings", _reset_bindings)
	_button(buttons, "Quit", get_tree().quit)
	_status = _label(fields, "")
	_status.custom_minimum_size.y = 42
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_timeout = Timer.new()
	_timeout.one_shot = true
	_timeout.timeout.connect(_connection_timeout)
	add_child(_timeout)
	_host.grab_focus()


func _add_limbo_dashboard(parent: VBoxContainer) -> void:
	var dashboard := HBoxContainer.new()
	dashboard.custom_minimum_size.y = 410
	dashboard.add_theme_constant_override("separation", 16)
	parent.add_child(dashboard)
	var map_panel := PanelContainer.new()
	map_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_panel.size_flags_stretch_ratio = 1.8
	dashboard.add_child(map_panel)
	var map_style := StyleBoxFlat.new()
	map_style.bg_color = Color("#293940")
	map_style.border_color = Color("#78939a")
	map_style.set_border_width_all(2)
	map_style.set_content_margin_all(12)
	map_panel.add_theme_stylebox_override("panel", map_style)
	var map_stack := VBoxContainer.new()
	map_panel.add_child(map_stack)
	var map_title := _label(map_stack, "COMMAND MAP  ·  SILTWORKS")
	map_title.add_theme_font_size_override("font_size", 18)
	map_title.add_theme_color_override("font_color", Color("#d9e7d5"))
	var grid := GridContainer.new()
	grid.columns = 9
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 2)
	grid.add_theme_constant_override("v_separation", 2)
	map_stack.add_child(grid)
	for row in range(9):
		for column in range(9):
			var cell := ColorRect.new()
			cell.custom_minimum_size = Vector2(42, 30)
			cell.color = Color("#354b4a") if (row + column) % 3 else Color("#405954")
			if row == 4 and column in range(2, 8):
				cell.color = Color("#857653")
			if row == 4 and column == 5:
				cell.color = Color("#d4a84c")
			grid.add_child(cell)
	var map_note := _label(map_stack, "Tide build point  ·  relay core  ·  two open crossings")
	map_note.add_theme_color_override("font_color", Color("#b9c9c1"))
	var setup := PanelContainer.new()
	setup.custom_minimum_size.x = 300
	dashboard.add_child(setup)
	var setup_style := StyleBoxFlat.new()
	setup_style.bg_color = Color("#1b252b")
	setup_style.border_color = Color("#5b7276")
	setup_style.set_border_width_all(1)
	setup_style.set_content_margin_all(14)
	setup.add_theme_stylebox_override("panel", setup_style)
	var setup_box := VBoxContainer.new()
	setup.add_child(setup_box)
	var setup_title := _label(setup_box, "PLAYER SETUP")
	setup_title.add_theme_font_size_override("font_size", 18)
	var role := _label(setup_box, "ROLE  ·  SELECT BEFORE DEPLOY")
	role.add_theme_color_override("font_color", Color("#a6c2c2"))
	for entry in ["SOLDIER  ·  heavy loadout", "MEDIC  ·  revive and restore", "ENGINEER  ·  build and arm", "SUPPORT  ·  resupply", "SCOUT  ·  mark sightings"]:
		var card := Button.new()
		card.text = entry
		card.alignment = HORIZONTAL_ALIGNMENT_LEFT
		card.custom_minimum_size.y = 34
		setup_box.add_child(card)
	var objective := _label(setup_box, "OBJECTIVE\nBuild the bridge, reach the relay and hold the charge until detonation.\n\nREINFORCEMENTS  10\nMISSION TIME  12:00")
	objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	objective.add_theme_color_override("font_color", Color("#e1d7b4"))


func _row(parent: Control, label: String, field: Control) -> void:
	var row := HBoxContainer.new()
	parent.add_child(row)
	_label(row, label).custom_minimum_size.x = 145
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(field)


func _slider(parent: Control, label: String, minimum: float, maximum: float, step: float, value: float) -> HSlider:
	var slider := HSlider.new()
	slider.min_value = minimum
	slider.max_value = maximum
	slider.step = step
	slider.value = value
	_row(parent, label, slider)
	return slider


func _label(parent: Control, title: String) -> Label:
	var label := Label.new()
	label.text = title
	parent.add_child(label)
	return label


func _button(parent: Control, title: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = title
	button.pressed.connect(action)
	parent.add_child(button)
	return button
