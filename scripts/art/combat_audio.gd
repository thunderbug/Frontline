extends Node3D
## Effects are driven by the same snapshot and animation clocks as the models.
const REPORT := preload("res://resources/audio/report.wav")
const CRACK := preload("res://resources/audio/crack.wav")
const AUTO := preload("res://resources/audio/auto.wav")
const GUNS := [CRACK, AUTO, CRACK, AUTO, CRACK, REPORT, REPORT]
const PITCH := [0.94, 1.07, 1.31, 0.79, 1.12, 0.84, 1.56]
const STEPS := [preload("res://resources/audio/step_l.wav"), preload("res://resources/audio/step_r.wav")]
const METAL := [preload("res://resources/audio/release.wav"), preload("res://resources/audio/seat.wav"), preload("res://resources/audio/rack.wav")]
const Settings := preload("res://scripts/ui/client_settings.gd")
var slot: int
var local: bool
var _foot := 0
var _cue := 0


func _play(clip: AudioStream, db: float, pitch: float, distance: float, bus_name: String) -> void:
	if DisplayServer.get_name() == "headless" or not is_inside_tree():
		return
	var voice: Variant
	if local:
		voice = AudioStreamPlayer.new()
	else:
		voice = AudioStreamPlayer3D.new()
		voice.unit_size = 3.0
		voice.max_distance = distance
		voice.max_db = db
		voice.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
	voice.stream = clip
	voice.bus = bus_name if AudioServer.get_bus_index(bus_name) >= 0 else "Master"
	voice.volume_db = db
	voice.pitch_scale = pitch
	add_child(voice)
	voice.finished.connect(voice.queue_free)
	voice.play()


func fire(count: int) -> void:
	Settings.ensure_audio_buses()
	_play(GUNS[slot], -8.0, PITCH[slot] + 0.012 * (count % 5 - 2), 95.0, "Weapons")


func stride(phase: float, speed: float) -> void:
	var foot := int(phase >= 0.5)
	if foot != _foot and speed > 0.05:
		Settings.ensure_audio_buses()
		_play(STEPS[foot], -23 + minf(speed,5.0), 0.89 + 0.04 * minf(speed,5.0), 16.0, "Foley")
	_foot = foot


func reload_progress(t: float, marks: Vector3, active: bool) -> void:
	if not active:
		_cue = 0
		return
	while _cue < 3 and t >= marks[_cue]:
		if t - marks[_cue] < 0.12:
			Settings.ensure_audio_buses()
			_play(METAL[_cue], -14.0, 0.65 + PITCH[slot]*0.34, 12.0, "Foley")
		_cue += 1

