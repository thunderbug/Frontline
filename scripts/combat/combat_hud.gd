extends CanvasLayer
class_name CombatHud

var _status := Label.new()
var _reticle := Label.new()
var _hit_time: float = 0.0
var _previous_hits: int = 0
var _alive: bool = false
var _view: LocalPlayer


func _ready() -> void:
	var layout := Control.new()
	layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layout)
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_status.position = Vector2(16.0, 12.0)
	_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
	_status.add_theme_constant_override("shadow_offset_x", 2)
	_status.add_theme_constant_override("shadow_offset_y", 2)
	layout.add_child(_status)
	_reticle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reticle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_reticle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_reticle.text = "+"
	layout.add_child(_reticle)
	_reticle.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)
	_reticle.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_reticle.grow_vertical = Control.GROW_DIRECTION_BOTH
	_reticle.hide()


func update_status(
	player: CombatPlayer, tick: int, attack_score: int, defend_score: int, view: LocalPlayer,
	abilities: ClassAbilities, round_state: ObjectiveRound = null
) -> void:
	_view = view
	_alive = player.is_alive()
	if player.hits > _previous_hits:
		_hit_time = 0.20
	_previous_hits = player.hits
	var index := player.active_weapon
	var faction := CombatMatch.FACTIONS[player.team]
	_status.text = "%s  |  %s\n%s %d – %d %s\n%d HP  •  %s  %d / %d  •  %d K / %d D" % [
		faction.character_names[player.role], faction.unit_name,
		CombatMatch.FACTIONS[0].display_name, attack_score,
		defend_score, CombatMatch.FACTIONS[1].display_name, player.health,
		CombatPlayer.WEAPONS[index].display_name, player.magazines[index], player.reserve[index],
		player.kills, player.deaths,
	]
	if not _alive:
		var remaining := float(maxi(0, player.respawn_tick - tick)) / Engine.physics_ticks_per_second
		_status.text += "\nNext respawn wave in %.1f s" % remaining
	elif player.reload_end > tick:
		_status.text += "\nReloading"
	elif view.is_leaning():
		_status.text += "\nCentre your view to fire"
	var config := player.class_config()
	_status.text += "\n2 SMG / Z Sidearm / V Echo Pulse"
	if config.specialist_weapon != WeaponDefinition.Slot.COUNT:
		_status.text += " / X %s" % CombatPlayer.WEAPONS[config.specialist_weapon].display_name
	if config.allows_weapon(WeaponDefinition.Slot.RIDGE):
		_status.text += " / 1 Ridge Rifle"
	_status.text += "\n%s  |  3 Support / 4 Scout / 5 Soldier / 6 Medic / 7 Engineer" % config.display_name
	if player.requested_role != player.role:
		_status.text += "\nNext wave: %s" % CombatPlayer.CLASSES[player.requested_role].display_name
	match player.role:
		ClassDefinition.Role.MEDIC:
			_status.text += "\nF Health pack (%d left) / G Revive ally" % (config.health_packs - player.packs_used)
		ClassDefinition.Role.SUPPORT:
			_status.text += "\nFace an ally and press F to resupply (%d left)" % (config.ammo_charges - player.ammo_charges_used)
		ClassDefinition.Role.SCOUT:
			_status.text += "\nAim at a visible opponent and press F to share a sighting"
		ClassDefinition.Role.ENGINEER:
			if round_state != null:
				_update_objective(round_state, player, tick)
				return
			var station := abilities.station
			var actions: Array[String] = ["Build", "Repair", "Arm", "Defuse"]
			var progress := float(abilities.work_ticks) / maxf(1, config.work_seconds * Engine.physics_ticks_per_second)
			_status.text += "\nStation: %s" % ClassAbilities.STATION_NAMES[station]
			if player.team == int(station == ClassAbilities.Station.ARMED):
				_status.text += "  |  Hold F to %s (%d%%)" % [actions[station], roundi(progress * 100)]
			if station == ClassAbilities.Station.ARMED:
				_status.text += "  |  %.1f s" % (float(maxi(0, abilities.fuse_end - tick)) / Engine.physics_ticks_per_second)
	if round_state != null:
		_update_objective(round_state, player, tick)


func _update_objective(round_state: ObjectiveRound, player: CombatPlayer, tick: int) -> void:
	var seconds := float(maxi(0, round_state.deadline - tick)) / Engine.physics_ticks_per_second
	var team_selection := "8 %s / 9 %s" % [
		CombatMatch.FACTIONS[0].display_name, CombatMatch.FACTIONS[1].display_name,
	]
	_status.text += "\nSiltworks  |  Round %d" % round_state.number
	match round_state.phase:
		ObjectiveRound.Phase.WAITING:
			_status.text += "\nWaiting for both teams  |  " + team_selection
		ObjectiveRound.Phase.WARMUP:
			_status.text += "\nRound starts in %.0fs  |  %s" % [ceilf(seconds), team_selection]
		ObjectiveRound.Phase.ACTIVE:
			var tasks: Array[String] = [
				"Build the bridge", "Arm the relay core", "Defuse the relay core", "Relay core destroyed",
			]
			var team := round_state.working_team()
			_status.text += "\n%.0fs  |  %s • %s" % [
				ceilf(seconds), CombatMatch.FACTIONS[team].display_name, tasks[round_state.objective],
			]
			if round_state.objective == ObjectiveRound.Objective.ARMED:
				var fuse := float(maxi(0, round_state.fuse_end - tick)) / Engine.physics_ticks_per_second
				_status.text += " (%.1fs fuse)" % fuse
			if player.role == ClassDefinition.Role.ENGINEER and player.team == team:
				var percent := roundi(100.0 * round_state.progress / round_state.needed_work())
				_status.text += "\nFace the objective and hold F  |  %d%%" % percent
		ObjectiveRound.Phase.RESULT:
			_status.text += "\n%s wins  |  Next round in %.0fs  |  %s" % [
				CombatMatch.FACTIONS[round_state.winner].display_name, ceilf(seconds), team_selection,
			]


func _process(delta: float) -> void:
	_hit_time = maxf(0.0, _hit_time - delta)
	_reticle.visible = _alive and _view != null and not _view.is_leaning()
	_reticle.modulate = Color(1.0, 0.57, 0.28) if _hit_time > 0.0 else Color.WHITE
