extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var visual := FactionCharacter.new()
	root.add_child(visual)
	var names := {}
	var bodies := {}
	var fabrics := {}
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
			var rigs := visual.find_children("*", "Skeleton3D", true, false)
			if rigs.size() != 1 or visual.get_child_count() != parts:
				_fail("The visual needs a complete, stable setup for each team and role.")
				return
			var rig := rigs[0] as Skeleton3D
			var model := rig.get_child(0) as MeshInstance3D
			var uniform := model.material_override as ShaderMaterial
			bodies[team] = model.mesh
			fabrics[team] = uniform.get_shader_parameter("fabric")
			if team == 1 and (bodies[0] == bodies[1] or fabrics[0] == fabrics[1]):
				_fail("Factions must have distinct bodies and uniform textures.")
				return
			if rig.get_bone_count() != 14 or model.skin.get_bind_count() != 14 or model.mesh.get_surface_count() == 0:
				_fail("Each character needs a skinned infantry mesh and all fourteen joint bindings.")
				return
			var weapon := visual.get_node("Weapon") as Node3D
			for slot in WeaponDefinition.Slot.COUNT:
				visual.equip(slot)
				var grip := weapon.get_child(0)
				visual.equip(slot)
				if weapon.get_child_count() < 2 or weapon.get_child(0) != grip:
					_fail("Weapon geometry must persist between identical snapshots.")
					return
			visual.update_pose(true, true, 3.0, 0.1)
			if not weapon.visible:
				_fail("Living characters should carry their weapon.")
				return
			if visual.scale.y >= 1.0:
				_fail("A crouching visual needs to lower.")
				return
			visual.update_pose(false, false, 0.0, 0.0)
			if weapon.visible:
				_fail("Downed characters should hide their weapon.")
				return
			if not is_equal_approx(visual.rotation.x, -PI * 0.5):
				_fail("A downed visual needs to lie down.")
				return
	print("PASS: ten faction characters, role changes and stance poses")
	quit(0)


func _fail(message: String) -> void:
	printerr("FAIL: ", message)
	quit(1)
