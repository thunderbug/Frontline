extends SceneTree

const BODY := preload("res://scenes/player/movement_body.tscn")

var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var player := CombatPlayer.new()
	_check(CombatPlayer.WEAPONS.size() == WeaponDefinition.Slot.COUNT, "Catalog and slot count agree")
	for config: ClassDefinition in CombatPlayer.CLASSES:
		_check(config.allows_weapon(WeaponDefinition.Slot.SIDEARM), "Each class can select the sidearm")
		_check(config.allows_weapon(WeaponDefinition.Slot.PULSE), "Each class can select Echo Pulse")
	_check(player.class_config().allows_weapon(WeaponDefinition.Slot.HEAVY), "Soldier gets the Breaker")
	player.requested_role = ClassDefinition.Role.ENGINEER
	player.begin_life(1)
	var command := NetworkInput.new()
	command.sequence = 1
	command.observed_tick = 1
	command.weapon = WeaponDefinition.Slot.HEAVY
	player.request_actions(command, 1, 60.0)
	_check(player.active_weapon == WeaponDefinition.Slot.RELAY, "Engineer cannot equip the Breaker")
	command.weapon = WeaponDefinition.Slot.CARBINE
	player.request_actions(command, 2, 60.0)
	_check(player.active_weapon == WeaponDefinition.Slot.CARBINE, "Engineer can equip the Spindle")
	command.weapon = WeaponDefinition.Slot.MARKSMAN
	var packet := PackedFloat64Array()
	command.append_to(packet)
	var decoded := NetworkInput.read(packet, 0)
	_check(decoded != null and decoded.weapon == command.weapon, "Input accepts the new weapon slots")
	player.change_role(ClassDefinition.Role.SCOUT, 3)
	player.request_actions(command, 3, 60.0)
	_check(player.active_weapon == WeaponDefinition.Slot.MARKSMAN, "Scout can equip the Surveyor")

	var positions: Array[Vector3] = [
		Vector3.ZERO, Vector3(0, 0, -8), Vector3(1, 0, -8),
		Vector3(-1, 0, -8), Vector3(5, 0, -8), Vector3(-1.5, 0, -8),
	]
	var bodies: Dictionary[int, PlayerMovement] = {}
	var players: Dictionary[int, CombatPlayer] = {}
	for index in positions.size():
		var body := BODY.instantiate() as PlayerMovement
		root.add_child(body)
		body.position = positions[index]
		bodies[index] = body
		players[index] = CombatPlayer.new()
		players[index].team = 0 if index in [0, 3] else 1
		players[index].begin_life(1)
	var screen := StaticBody3D.new()
	screen.position = Vector3(-0.9, 1.2, -8.0)
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.2, 2.4, 1.5)
	collider.shape = shape
	screen.add_child(collider)
	root.add_child(screen)
	await physics_frame
	var pulse := NetworkInput.new()
	pulse.observed_tick = 30
	pulse.weapon = WeaponDefinition.Slot.PULSE
	players[0].request_actions(pulse, 1, 60.0)
	pulse.fire = true
	var match_state := CombatMatch.new()
	match_state.record_hitboxes(30, bodies, players)
	match_state.resolve_shot(0, pulse, bodies[0], players, 30, 0.0)
	_check(players[0].magazines[WeaponDefinition.Slot.PULSE] == 0, "Pulse consumes its only charge")
	_check(players[1].health < 100 and players[2].health < 100, "Pulse affects targets near the impact")
	_check(players[3].health == 100 and players[4].health == 100, "Pulse excludes allies and distant targets")
	_check(players[5].health == 100, "Solid cover blocks the pulse")
	_check(players[0].shots == 1 and players[0].hits == 1, "Pulse counts as one shot and one hit")
	if _failures == 0:
		print("PASS: expanded weapon permissions, input and area damage")
	quit(0 if _failures == 0 else 1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		printerr("FAIL: " + message)
		_failures += 1
