extends CanvasLayer
class_name CombatHud

const INK := Color("#10181bee")
const PAPER := Color("#f3f0de")
const GOLD := Color("#f3c46a")
const GREEN := Color("#a7d791")
const MUTED := Color("#bcc7c4")
const FONT_SIZE := 14
const BOT_CALLSIGNS := [
	"Kestrel", "Flint", "Rook", "Copper", "Badger", "Pike",
	"Heron", "Slate", "Fox", "Cedar", "Finch", "Wolf",
]

var players: Dictionary[int, CombatPlayer] = {}
var bodies: Dictionary[int, PlayerMovement] = {}
var local_id: int
var _panel := Control.new()
var _hands := preload("res://scripts/art/first_person.gd").new()
var _hit_time := 0.0
var _previous_hits := 0
var _view: LocalPlayer
var _player: CombatPlayer
var _round: ObjectiveRound
var _scores := Vector2i.ZERO
var _clock := ""
var _task := ""
var _notice := ""
var _weapon_time := 0.0
var _last_slot := -1
var _board := false
var _show_debug := false
var _frame_ms := 16.7
var _last_objective_signature := ""


func _ready() -> void:
	var layout := Control.new()
	layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layout)
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout.add_child(_hands)
	layout.add_child(_panel)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.draw.connect(_draw_hud)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F3:
		_show_debug = not _show_debug
		_panel.queue_redraw()


func update_status(player: CombatPlayer, tick: int, attack_score: int, defend_score: int,
		view: LocalPlayer, abilities: ClassAbilities, round_state: ObjectiveRound = null) -> void:
	_view = view
	_player = player
	_round = round_state
	_scores = Vector2i(attack_score, defend_score)
	_hands.sync(player, tick, view)
	if player.hits > _previous_hits:
		_hit_time = 0.20
	_previous_hits = player.hits
	if _last_slot != player.active_weapon:
		_last_slot = player.active_weapon
		_weapon_time = 1.65
	_notice = ""
	var rate := float(Engine.physics_ticks_per_second)
	if not player.is_alive():
		_notice = "Respawn in %.1f s" % (maxi(0, player.respawn_tick - tick) / rate)
	elif player.reload_end > tick:
		_notice = "Reloading"
	elif view.is_leaning():
		_notice = "Centre your view to fire"
	elif player.requested_role != player.role:
		_notice = "Next wave  /  " + CombatPlayer.CLASSES[player.requested_role].display_name
	_task = ""
	_clock = ""
	if _round != null:
		var signature := "%d:%d:%d" % [_round.number, _round.phase, _round.objective]
		if not _last_objective_signature.is_empty() and signature != _last_objective_signature:
			_notice = "OBJECTIVE UPDATE"
		_last_objective_signature = signature
		_update_objective(tick, rate)
	elif player.role == ClassDefinition.Role.ENGINEER:
		var station := abilities.station
		_task = ClassAbilities.STATION_NAMES[station]
		if player.team == int(station == ClassAbilities.Station.ARMED):
			var progress := abilities.work_ticks / maxf(1, player.class_config().work_seconds * rate)
			_task += "   F  %s  %d%%" % [["Build", "Repair", "Arm", "Defuse"][station], roundi(progress * 100)]
		if station == ClassAbilities.Station.ARMED:
			_task += "   %.1f s" % (maxi(0, abilities.fuse_end - tick) / rate)


func _update_objective(tick: int, rate: float) -> void:
	var seconds := ceili(maxi(0, _round.deadline - tick) / rate)
	_clock = "%02d:%02d" % [floori(seconds / 60.0), seconds % 60]
	match _round.phase:
		ObjectiveRound.Phase.WAITING:
			_task = "Waiting for both teams"
			_clock = ""
		ObjectiveRound.Phase.WARMUP:
			_task = "Round %d starts" % _round.number
		ObjectiveRound.Phase.ACTIVE:
			var team := _round.working_team()
			var tasks := ["Build bridge", "Arm relay", "Defuse relay", "Relay destroyed"]
			if team != _player.team:
				tasks = ["Defend bridge", "Defend relay", "Guard charge", "Relay destroyed"]
			_task = tasks[_round.objective]
			if _round.objective == ObjectiveRound.Objective.ARMED:
				_task += "  %.1fs" % (maxi(0, _round.fuse_end - tick) / rate)
			if _player.role == ClassDefinition.Role.ENGINEER and team == _player.team:
				_task += "  F %d%%" % roundi(100.0 * _round.progress / _round.needed_work())
		ObjectiveRound.Phase.RESULT:
			_task = CombatMatch.FACTIONS[_round.winner].display_name + " wins"


func _process(delta: float) -> void:
	if _player == null:
		return
	_board = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and Input.is_key_pressed(KEY_TAB)
	_frame_ms = lerpf(_frame_ms, delta * 1000.0, 0.12)
	_hit_time = maxf(0, _hit_time - delta)
	_weapon_time = maxf(0, _weapon_time - delta)
	_panel.queue_redraw()


func _text(at: Vector2, value: String, color := PAPER, size := FONT_SIZE,
		align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	_panel.draw_string(ThemeDB.fallback_font, at, value, align, width, size, color)


func _draw_hud() -> void:
	if _player == null or not is_instance_valid(_view):
		return
	var screen := _panel.size
	var center := (screen * 0.5).floor()
	if _board:
		_draw_board(screen)
		return
	if _player.is_alive() and not _view.is_leaning():
		var square := Rect2(center - Vector2(9, 9), Vector2(18, 18))
		var tint := Color("#ff964c") if _hit_time > 0 else Color.WHITE
		_panel.draw_rect(square, Color(0, 0, 0, 0.8), false, 4)
		_panel.draw_rect(square, tint, false, 2)
		_panel.draw_circle(center, 2.5, Color.BLACK)
		_panel.draw_circle(center, 1.5, tint)
	_draw_map(Vector2(screen.x - 80, 80))
	_draw_vitals(Vector2(16, screen.y - 78))
	_draw_ammo(screen - Vector2(156, 78))
	if _show_debug:
		_draw_debug()
	if _notice != "":
		var at := Vector2(center.x - 108, screen.y - 118)
		_panel.draw_rect(Rect2(at, Vector2(216, 30)), INK)
		_text(at + Vector2(0, 20), _notice, GOLD, 14, HORIZONTAL_ALIGNMENT_CENTER, 216)


func _draw_vitals(at: Vector2) -> void:
	var config := _player.class_config()
	var ratio := clampf(float(_player.health) / config.max_health, 0, 1)
	var tint := GREEN if ratio > 0.3 else Color("#ff7961")
	_panel.draw_rect(Rect2(at, Vector2(184, 62)), INK)
	_panel.draw_rect(Rect2(at + Vector2(10, 10), Vector2(6, 42)), Color("#404947"))
	_panel.draw_rect(Rect2(at + Vector2(10, 52 - 42 * ratio), Vector2(6, 42 * ratio)), tint)
	_text(at + Vector2(25, 30), "+ %d" % _player.health, tint, 23)
	_text(at + Vector2(93, 28), config.display_name, PAPER, 14)
	var detail := CombatMatch.FACTIONS[_player.team].display_name
	match _player.role:
		ClassDefinition.Role.MEDIC:
			detail = "F Packs %d   G Revive" % (config.health_packs - _player.packs_used)
		ClassDefinition.Role.SUPPORT:
			detail = "F Resupply  %d" % (config.ammo_charges - _player.ammo_charges_used)
		ClassDefinition.Role.SCOUT:
			detail = "F Mark target"
	_text(at + Vector2(26, 50), detail, MUTED, 13)


func _draw_ammo(at: Vector2) -> void:
	var slot := _player.active_weapon
	var rounds := _player.magazines[slot]
	var ratio := float(rounds) / CombatPlayer.WEAPONS[slot].capacity
	var tint := GOLD if ratio > 0.2 else Color("#ff7961")
	_panel.draw_rect(Rect2(at, Vector2(140, 62)), INK)
	_text(at + Vector2(0, 35), str(rounds), tint, 28, HORIZONTAL_ALIGNMENT_RIGHT, 65)
	_text(at + Vector2(72, 33), "/ %d" % _player.reserve[slot], MUTED, 16)
	for i in 12:
		_panel.draw_rect(Rect2(at + Vector2(11 + i * 10, 45), Vector2(7, 7)), tint if i < ratio * 12 else Color("#404947"))
	if _weapon_time > 0:
		var fade := minf(1, _weapon_time * 4)
		var origin := at + Vector2(-60, -35)
		_panel.draw_rect(Rect2(origin, Vector2(200, 30)), Color(INK, fade * 0.9))
		_text(origin + Vector2(0, 20), CombatPlayer.WEAPONS[slot].display_name, Color(PAPER, fade), 14, HORIZONTAL_ALIGNMENT_CENTER, 200)


func _draw_debug() -> void:
	var at := Vector2(16, 16)
	_panel.draw_rect(Rect2(at, Vector2(260, 74)), Color("10181bd9"))
	_text(at + Vector2(10, 20), "PRESENTATION DEBUG  [F3]", GOLD, 12)
	_text(at + Vector2(10, 40), "FPS %d   FRAME %.1f ms" % [Engine.get_frames_per_second(), _frame_ms], PAPER, 12)
	_text(at + Vector2(10, 60), "PLAYERS %d   CLASS %s" % [players.size(), _player.class_config().display_name], MUTED, 12)


func _map_point(pos: Vector3) -> Vector2:
	return Vector2(pos.x, pos.z) * 2.0


func _draw_map(c: Vector2) -> void:
	_panel.draw_circle(c, 65, INK)
	_panel.draw_circle(c, 61, Color("#65706a"), false, 1)
	for i in 36:
		var ray := Vector2.RIGHT.rotated(TAU * i / 36)
		_panel.draw_line(c + ray * 56, c + ray * 60, MUTED if i % 9 == 0 else Color("#646e69"))
	if _round != null:
		_panel.draw_rect(Rect2(c - Vector2(34, 48), Vector2(68, 96)), Color("#53584c"))
		_panel.draw_rect(Rect2(c - Vector2(34, 8), Vector2(68, 16)), Color("#284754"))
		for x in [-26, 26]:
			_panel.draw_rect(Rect2(c + Vector2(x - 4, -8), Vector2(8, 16)), MUTED)
		if _round.objective != ObjectiveRound.Objective.BRIDGE:
			_panel.draw_rect(Rect2(c - Vector2(4, 8), Vector2(8, 16)), MUTED)
		var target := c + _map_point(_round.work_point())
		_panel.draw_circle(target, 6, GOLD, false, 2)
		_panel.draw_circle(target, 2, GOLD)
	for id in players:
		if id != local_id and players[id].team == _player.team and players[id].is_alive() and bodies.has(id):
			_panel.draw_circle(c + _map_point(bodies[id].global_position).limit_length(54), 3, GREEN)
	var here := c + _map_point(_view.body.global_position).limit_length(54)
	var forward := -_view.camera.global_basis.z
	var dir := Vector2(forward.x, forward.z).normalized()
	_panel.draw_colored_polygon(PackedVector2Array([here + dir * 8, here - dir * 5 + dir.orthogonal() * 5,
			here - dir * 3, here - dir * 5 - dir.orthogonal() * 5]), Color.WHITE)
	_text(c + Vector2(-5, -50), "N", PAPER, 11)
	var bar := c + Vector2(-131, 69)
	_panel.draw_rect(Rect2(bar, Vector2(196, 50 if _task else 26)), INK)
	_text(bar + Vector2(10, 18), "%d    /    %d" % [_scores.x, _scores.y], GREEN)
	_text(bar + Vector2(0, 18), _clock, PAPER, 15, HORIZONTAL_ALIGNMENT_RIGHT, 185)
	_text(bar + Vector2(0, 40), _task, GOLD, 13, HORIZONTAL_ALIGNMENT_CENTER, 196)


func _draw_board(screen: Vector2) -> void:
	var width := minf(590, screen.x - 24)
	var line := minf(28, floorf((screen.y - 86) / (players.size() + 2)))
	var height := 62 + line * (players.size() + 2)
	var at := ((screen - Vector2(width, height)) / 2).floor()
	_panel.draw_rect(Rect2(Vector2.ZERO, screen), Color(0, 0, 0, 0.37))
	_panel.draw_rect(Rect2(at, Vector2(width, height)), INK)
	_text(at + Vector2(16, 25), "FRONTLINE    /    %d ONLINE" % players.size(), PAPER, 17)
	_text(at + Vector2(width - 103, 24), "K          D", MUTED, 13)
	var y := 36.0
	for team in 2:
		var tint := GREEN if team == 0 else Color("#a3c6e4")
		_panel.draw_rect(Rect2(at + Vector2(0, y), Vector2(width, line)), Color(tint, 0.13))
		_text(at + Vector2(16, y + line * 0.72), "%s    /    %d" % [CombatMatch.FACTIONS[team].unit_name.to_upper(), _scores[team]], tint)
		y += line
		for id in players:
			var p := players[id]
			if p.team != team:
				continue
			var row := at + Vector2(0, y + line * 0.72)
			var tag := "BOT %02d" % abs(id) if id < 0 else "P %d" % id
			if id == local_id:
				tag = "YOU"
				_panel.draw_rect(Rect2(at + Vector2(0, y), Vector2(width, line)), Color(GOLD, 0.12))
			_text(row + Vector2(16, 0), tag, GOLD if id == local_id else MUTED, 12)
			var display_name := CombatMatch.FACTIONS[team].character_names[p.role]
			if id < 0:
				display_name = BOT_CALLSIGNS[(-id - 1) % BOT_CALLSIGNS.size()]
			_text(row + Vector2(124, 0), display_name, PAPER)
			_text(row + Vector2(width - 224, 0), p.class_config().display_name, MUTED)
			_text(row + Vector2(width - 103, 0), str(p.kills))
			_text(row + Vector2(width - 51, 0), str(p.deaths))
			y += line
	_text(at + Vector2(16, height - 8), "3 Support   4 Scout   5 Soldier   6 Medic   7 Engineer      8 / 9 Team", MUTED, 12)
