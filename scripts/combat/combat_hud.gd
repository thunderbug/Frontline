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


func update_status(player: CombatPlayer, tick: int, tide: int, ember: int, view: LocalPlayer) -> void:
	_view = view
	_alive = player.is_alive()
	if player.hits > _previous_hits:
		_hit_time = 0.20
	_previous_hits = player.hits
	var index := player.active_weapon
	_status.text = "%s  |  Tide %d – %d Ember\n%d HP  •  %s  %d / %d  •  %d K / %d D" % [
		CombatMatch.TEAM_NAMES[player.team], tide, ember, player.health,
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


func _process(delta: float) -> void:
	_hit_time = maxf(0.0, _hit_time - delta)
	_reticle.visible = _alive and _view != null and not _view.is_leaning()
	_reticle.modulate = Color(1.0, 0.57, 0.28) if _hit_time > 0.0 else Color.WHITE
