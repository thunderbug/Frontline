extends SceneTree

const Motion := preload("res://scripts/art/weapon_motion.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var model := FactionCharacter.new()
	root.add_child(model)
	model.configure(0, 0)
	var player := CombatPlayer.new()
	player.begin_life(1)
	var gun := model.get_node("Weapon") as Motion
	var withdrawals := {}
	var rate := Engine.physics_ticks_per_second
	for slot in WeaponDefinition.Slot.COUNT:
		player.switch_weapon(slot, 1, rate)
		model.sync_combat(player, 1)
		model.update_pose(false, true, 0, 0)
		if gun.kick != 0 or gun.magazine.get_child_count() == 0:
			_fail("Missing magazine or unexpected kick on equip")
			return
		player.shots += 1
		model.sync_combat(player, 2)
		model.update_pose(false, true, 0, 0.045)
		if gun.kick <= 0:
			_fail("Shot did not trigger recoil")
			return
		model.sync_combat(player, 3)
		model.update_pose(false, true, 0, 0.6)
		if gun.action.position.z < 0.03:
			_fail("Action did not cycle or duplicate snapshot restarted recoil")
			return
		player.reload_end = 10 + roundi(CombatPlayer.WEAPONS[slot].reload_seconds * rate / 2)
		model.sync_combat(player, 10)
		model.update_pose(false, true, 0, 0.01)
		if absf(gun.kick) > 0.002 or gun.magazine.position.y > -0.25 or gun.hand_offset.y > -0.25:
			_fail("Recoil did not settle or reload did not withdraw the magazine")
			return
		withdrawals[gun.magazine.position] = true
		if gun.audio.slot != slot or gun.audio._cue != 1:
			_fail("Reload missed its release marker")
			return
		player.reload_end = 0
		model.sync_combat(player, 11)
		model.update_pose(false, true, 0, 0.01)
		if gun.audio._cue != 0 or not gun.hand_offset.is_zero_approx() or not gun.magazine.position.is_zero_approx() or gun.tilt != 0:
			_fail("Cancelled reload left the hand or magazine displaced")
			return

	if withdrawals.size() != WeaponDefinition.Slot.COUNT:
		_fail("Weapons must have distinct reload travel")
		return
	var left := model.get_node("LeftHip/Shin/Boot") as Node3D
	var right := model.get_node("RightHip/Shin/Boot") as Node3D
	var lifted := Vector2.ZERO
	for frame in 60:
		model.update_pose(false, true, 3.2, 1.0 / 60)
		lifted.x = maxf(lifted.x, left.global_position.y)
		lifted.y = maxf(lifted.y, right.global_position.y)
		if absf(minf(left.global_position.y, right.global_position.y) - 0.11) > 0.001:
			_fail("Walk cycle lost ground contact")
			return
	model.update_pose(true, true, 0, 0.3)
	if minf(lifted.x, lifted.y) < 0.22 or absf(left.global_position.y - 0.11) > 0.001:
		_fail("Alternating steps or crouch placement failed")
		return
	print("PASS: seven weapon actions, recoil recovery, reload cancellation, walking and crouching")
	quit()


func _fail(reason: String) -> void:
	printerr("FAIL: ", reason)
	quit(1)

