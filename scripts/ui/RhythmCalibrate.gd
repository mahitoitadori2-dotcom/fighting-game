class_name RhythmCalibrate
extends CanvasLayer
## CALIBRATE (Extras > TORTURE SONGS): finds this device's OFFSET for the torture songs.
## A click plays on every beat (100 BPM) and a ring closes on the centre at the same moment. Tap along
## (any lane key, Space, a controller button, or tap the screen) for TAPS taps. Each tap is measured
## against the nearest beat; the first WARMUP taps are ignored (finding the beat), then the outliers
## (the two furthest from the middle) and the rest are averaged.
## Keys on the result: Enter / A = USE it, R = AGAIN, Esc / B = CANCEL. The result can be SAVED as the offset
## (RhythmSettings) or thrown away. Esc / B closes without saving.
##
## Timing is measured against the AUDIO clock (the time the click was really heard: the mix time plus
## the output latency), so what is left over is the delay of the speakers / headphones and of the hands.

signal closed

const BPM := 100.0
const TAPS := 20
const WARMUP := 4
const Synth := preload("res://scripts/rhythm/RhythmSynth.gd")

var _click: AudioStreamPlayer
var _accent: AudioStreamPlayer
var _t := -1.0                          # Seconds since the first beat (negative = the count-in)
var _next_beat := 0
var _taps: Array[float] = []            # Offsets (s) of each tap from its nearest beat
var _result := 0.0
var _done := false
var _painter: Control
var _buttons: Array = []                # [rect, text, callable]


func _ready() -> void:
	layer = 46
	process_mode = Node.PROCESS_MODE_ALWAYS
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.02, 0.04, 0.96)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_click = _player(Synth.make({"wave": "square", "note": 12, "len": 0.05}))
	_accent = _player(Synth.make({"wave": "square", "note": 19, "len": 0.06}))
	_painter = Control.new()
	_painter.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_painter.mouse_filter = Control.MOUSE_FILTER_STOP
	_painter.draw.connect(_paint)
	_painter.gui_input.connect(_on_gui)
	add_child(_painter)
	SoundManager.stop_music()
	_restart()


func _player(stream: AudioStream) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
	add_child(p)
	return p


func _restart() -> void:
	_t = -60.0 / BPM * 2.0                                           # Two silent beats to get ready
	_next_beat = 0
	_taps.clear()
	_done = false
	_result = 0.0


static func spb() -> float:
	return 60.0 / BPM


## The audio clock: when the sound you hear NOW was mixed (the output delay taken away).
func _heard_t() -> float:
	return _t - AudioServer.get_output_latency()


func _process(delta: float) -> void:
	if not _done:
		_t += delta
		while _t >= float(_next_beat) * spb():
			(_accent if _next_beat % 4 == 0 else _click).play()
			_next_beat += 1
	_painter.queue_redraw()


func _input(event: InputEvent) -> void:
	if event.is_echo() or not event.is_pressed():
		return
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and (event as InputEventKey).keycode == KEY_ESCAPE) \
			or (event is InputEventJoypadButton and (event as InputEventJoypadButton).button_index == JOY_BUTTON_B):
		get_viewport().set_input_as_handled()
		close()
		return
	if _done:
		if event is InputEventKey and (event as InputEventKey).keycode == KEY_R:
			get_viewport().set_input_as_handled()
			_restart()
			return
		if (event is InputEventKey and (event as InputEventKey).keycode in [KEY_ENTER, KEY_KP_ENTER]) \
				or (event is InputEventJoypadButton and (event as InputEventJoypadButton).button_index == JOY_BUTTON_A):
			get_viewport().set_input_as_handled()
			save_and_close()
		return
	if event is InputEventKey or event is InputEventJoypadButton:
		get_viewport().set_input_as_handled()
		tap()


func _on_gui(event: InputEvent) -> void:
	var pos := Vector2.ZERO
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		pos = (event as InputEventMouseButton).position
	elif event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		pos = (event as InputEventScreenTouch).position
	else:
		return
	for b: Array in _buttons:
		if (b[0] as Rect2).has_point(pos):
			(b[2] as Callable).call()
			return
	if not _done:
		tap()


## One tap: how far from the nearest beat (as heard).
func tap() -> void:
	if _done or _t < -spb() * 0.5:
		return
	var h := _heard_t()
	var nearest := roundf(h / spb()) * spb()
	_taps.append(h - nearest)
	if _taps.size() >= TAPS:
		_finish()


## The average of the taps after the warm-up, without the 2 furthest from the middle.
static func average(taps: Array[float], warmup: int) -> float:
	var use: Array[float] = []
	for i in range(warmup, taps.size()):
		use.append(taps[i])
	if use.is_empty():
		return 0.0
	use.sort()
	@warning_ignore("integer_division")
	var mid := use[use.size() / 2]
	for k in 2:
		if use.size() <= 4:
			break
		var far := 0
		for i in use.size():
			if absf(use[i] - mid) > absf(use[far] - mid):
				far = i
		use.remove_at(far)
	var sum := 0.0
	for v in use:
		sum += v
	return sum / float(use.size())


## How steady the taps were (ms): the spread of the used taps around their average.
static func spread_ms(taps: Array[float], warmup: int, avg: float) -> float:
	var n := 0
	var sq := 0.0
	for i in range(warmup, taps.size()):
		sq += (taps[i] - avg) * (taps[i] - avg)
		n += 1
	return sqrt(sq / float(maxi(1, n))) * 1000.0


func _finish() -> void:
	_done = true
	_result = average(_taps, WARMUP)


func save_and_close() -> void:
	if _done:
		RhythmSettings.calibrated(roundi(_result * 1000.0))
		Achievements.unlock("rhythm_in_tune")
	close()


func close() -> void:
	closed.emit()
	queue_free()


# ============================================================
# DRAWING
# ============================================================
func _paint() -> void:
	var sz := _painter.size
	var font := ThemeDB.fallback_font
	var c := Vector2(sz.x * 0.5, sz.y * 0.45)
	_painter.draw_string(font, Vector2(0, 70), "CALIBRATE", HORIZONTAL_ALIGNMENT_CENTER, sz.x, 44, Color(0.75, 0.55, 1.0))
	_buttons.clear()
	if not _done:
		var line := "TAP ON THE BEAT" if _t >= 0.0 else "GET READY"
		_painter.draw_string(font, Vector2(0, 112), line, HORIZONTAL_ALIGNMENT_CENTER, sz.x, 22, Color(1, 1, 1, 0.85))
		# The ring that closes on each beat
		var ph := fposmod(_heard_t(), spb()) / spb()
		var r := lerpf(150.0, 46.0, ph)
		_painter.draw_arc(c, 46.0, 0.0, TAU, 48, Color(1, 1, 1, 0.5), 3.0, true)
		_painter.draw_arc(c, r, 0.0, TAU, 64, Color(0.75, 0.55, 1.0, 0.35 + 0.6 * ph), 4.0, true)
		var flash := clampf(1.0 - ph * 5.0, 0.0, 1.0) if _t >= 0.0 else 0.0
		_painter.draw_circle(c, 40.0, Color(0.75, 0.55, 1.0, 0.15 + 0.6 * flash))
		_painter.draw_string(font, Vector2(0, sz.y * 0.45 + 200), "%d / %d" % [_taps.size(), TAPS], HORIZONTAL_ALIGNMENT_CENTER, sz.x, 20, Color(1, 1, 1, 0.7))
		RhythmSettings.load_settings()
		if RhythmSettings.last_calibration != "":
			_painter.draw_string(font, Vector2(0, 140), "LAST TIME:  %s" % RhythmSettings.last_calibration, HORIZONTAL_ALIGNMENT_CENTER, sz.x, 15, Color(1, 1, 1, 0.45))
	_draw_taps(Rect2(sz.x * 0.2, sz.y * 0.45 + 120, sz.x * 0.6, 40))
	if _done:
		var ms := roundi(_result * 1000.0)
		var spread := spread_ms(_taps, WARMUP, _result)
		var word := "ON TIME" if absi(ms) < 15 else ("LATE" if ms > 0 else "EARLY")
		_painter.draw_string(font, Vector2(0, c.y - 30), "%+d ms" % ms, HORIZONTAL_ALIGNMENT_CENTER, sz.x, 64, Color(1, 1, 1))
		_painter.draw_string(font, Vector2(0, c.y + 14), "YOUR TAPS LAND %s   -   STEADY TO %.0f ms" % [word, spread], HORIZONTAL_ALIGNMENT_CENTER, sz.x, 18, Color(1, 1, 1, 0.75))
		_painter.draw_string(font, Vector2(0, c.y + 44), "NOW: %s" % RhythmSettings.offset_text(), HORIZONTAL_ALIGNMENT_CENTER, sz.x, 16, Color(1, 1, 1, 0.5))
		_button(Vector2(sz.x * 0.5 - 330, sz.y - 120), "USE %+d ms" % ms, save_and_close)
		_button(Vector2(sz.x * 0.5 - 100, sz.y - 120), "AGAIN", _restart)
		_button(Vector2(sz.x * 0.5 + 130, sz.y - 120), "CANCEL", close)
	else:
		_button(Vector2(sz.x * 0.5 - 100, sz.y - 120), "CANCEL", close)


## Every tap as a tick: centre = on the beat, left = early, right = late (+-150 ms across).
func _draw_taps(r: Rect2) -> void:
	_painter.draw_rect(r, Color(1, 1, 1, 0.06))
	_painter.draw_line(Vector2(r.get_center().x, r.position.y), Vector2(r.get_center().x, r.end.y), Color(1, 1, 1, 0.5), 2.0)
	for i in _taps.size():
		var x := r.get_center().x + clampf(_taps[i] / 0.15, -1.0, 1.0) * r.size.x * 0.5
		var col := Color(1, 1, 1, 0.3) if i < WARMUP else Color(0.75, 0.55, 1.0, 0.95)
		_painter.draw_line(Vector2(x, r.position.y + 6), Vector2(x, r.end.y - 6), col, 3.0)


func _button(at: Vector2, text: String, cb: Callable) -> void:
	var r := Rect2(at, Vector2(200, 48))
	_painter.draw_rect(r, Color(1, 1, 1, 0.12))
	_painter.draw_rect(r, Color(1, 1, 1, 0.4), false, 1.0)
	_painter.draw_string(ThemeDB.fallback_font, Vector2(r.position.x, r.position.y + 31), text, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 18, Color(1, 1, 1))
	_buttons.append([r, text, cb])
