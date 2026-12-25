extends SceneTree

const Menu := preload("res://scenes/ui/main_menu.tscn")
const Settings := preload("res://scripts/ui/client_settings.gd")
const SETTINGS_FILE := "user://menu-check.cfg"
const PORT: int = 24635


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var original := Settings.new()
	original.host = "test.example"
	original.port = 30202
	original.volume = 0.4
	original.fullscreen = true
	Settings.sensitivity = 1.75
	var binding := InputEventKey.new()
	binding.physical_keycode = KEY_P
	original.bindings[&"jump"] = binding
	if original.save_to(SETTINGS_FILE) != OK:
		_fail("Settings write failed")
		return
	var loaded := Settings.new()
	Settings.sensitivity = 1.0
	loaded.load_from(SETTINGS_FILE)
	if loaded.host != "test.example" or loaded.port != 30202 or not loaded.fullscreen:
		_fail("Connection or display setting did not persist")
		return
	if not is_equal_approx(loaded.volume, 0.4) or not is_equal_approx(Settings.sensitivity, 1.75):
		_fail("Audio or mouse setting did not persist")
		return
	loaded.apply()
	var jump := InputMap.action_get_events(&"jump")[0] as InputEventKey
	if jump.physical_keycode != KEY_P:
		_fail("Saved binding was not applied")
		return
	loaded.bindings.clear()
	loaded.apply()
	jump = InputMap.action_get_events(&"jump")[0] as InputEventKey
	if jump.physical_keycode != KEY_SPACE:
		_fail("Reset did not restore project binding")
		return

	var server_root := Node.new()
	root.add_child(server_root)
	set_multiplayer(SceneMultiplayer.new(), server_root.get_path())
	var server := NetworkSession.new()
	server.name = "NetworkSession"
	server_root.add_child(server)
	if server.start_server("127.0.0.1", PORT, ObjectiveRules.new()) != OK:
		_fail("Could not start the menu test server")
		return
	var menu := Menu.instantiate()
	root.add_child(menu)
	if menu.get("_limbo_team") == null or menu.get("_limbo_class") == null or menu.get("_limbo_deploy") == null:
		_fail("Limbo team, class and deploy controls were not built")
		return
	if menu.get("_limbo_team").item_count != 2 or menu.get("_limbo_class").item_count != CombatPlayer.CLASSES.size():
		_fail("Limbo controls did not expose the current factions and classes")
		return
	menu.get("_port").text = "0"
	menu.call("_connect_or_leave")
	if menu.get("_session") != null or not String(menu.get("_status").text).contains("65535"):
		_fail("Menu did not reject an invalid port")
		return
	menu.get("_host").text = "127.0.0.1"
	menu.get("_port").text = str(PORT)
	for attempt in 2:
		menu.call("_connect_or_leave")
		for frame in 120:
			if menu.get("_in_match") == true:
				break
			await physics_frame
		if menu.get("_in_match") != true:
			_fail("Menu could not join the match on attempt %d" % (attempt + 1))
			return
		if attempt == 0:
			menu.get("_panel").show()
			menu.get("_limbo_team").select(1)
			menu.get("_limbo_class").select(ClassDefinition.Role.MEDIC)
			for frame in 8:
				await physics_frame
			if menu.get("_limbo_team").selected != 1 or menu.get("_limbo_class").selected != ClassDefinition.Role.MEDIC:
				_fail("Limbo selection changed while the menu was open")
				return
			menu.call("_deploy_limbo_selection")
			for frame in 18:
				await physics_frame
			var peer_id: int = menu.get("_session").multiplayer.get_unique_id()
			var selected := server.get_combat(peer_id)
			if selected == null or selected.team != 1 or selected.requested_role != ClassDefinition.Role.MEDIC:
				_fail("Server did not accept the limbo team and class selection")
				return
		menu.call("_connect_or_leave")
		await process_frame
		await process_frame
		if menu.get("_session") != null or menu.get("_in_match") == true:
			_fail("Leaving the match did not restore the menu")
			return
	print("PASS: saved client settings, binding reset, limbo selection, menu validation, join, leave and rejoin")
	quit()


func _fail(message: String) -> void:
	printerr("FAIL: " + message)
	quit(1)
