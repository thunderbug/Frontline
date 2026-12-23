extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var visual := FactionCharacter.new()
	root.add_child(visual)
	var names := {}
	for team in CombatMatch.FACTIONS.size():
		var faction := CombatMatch.FACTIONS[team]
		if faction.character_names.size() != ClassDefinition.COUNT or faction.complexions.size() != ClassDefinition.COUNT:
			_fail("Each faction needs a character and complexion for every class.")
			return
		for role in ClassDefinition.COUNT:
			var character_name := faction.character_names[role]
			if character_name.is_empty() or names.has(character_name):
				_fail("Every character needs a unique name.")
				return
			names[character_name] = true
			visual.configure(team, role)
			var parts := visual.get_child_count()
			visual.configure(team, role)
			if parts < 10 or visual.get_child_count() != parts:
				_fail("The visual needs a complete, stable setup for each team and role.")
				return
			visual.update_pose(true, true, 3.0, 0.1)
			if visual.scale.y >= 1.0:
				_fail("A crouching visual needs to lower.")
				return
			visual.update_pose(false, false, 0.0, 0.0)
			if not is_equal_approx(visual.rotation.x, -PI * 0.5):
				_fail("A downed visual needs to lie down.")
				return
	print("PASS: ten faction characters, role changes and stance poses")
	quit(0)


func _fail(message: String) -> void:
	printerr("FAIL: ", message)
	quit(1)
