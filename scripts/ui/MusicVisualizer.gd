class_name MusicVisualizer
extends Control
## THE MUSIC ROOM's visualizer (Extras): 32 bars that dance to the track that is playing, plus a slow
## glowing ring for the bass. It listens to the "Music" bus through a spectrum analyzer that it adds when
## it appears and takes away again when it goes (so the game never pays for it anywhere else).
## Three looks - click / tap it (or press V) to change: BARS, a RING of spokes around the bass circle,
## and a MIRROR (the bars reflected up and down from the middle line). The look is remembered.
## Under the bars: the track's clock (0:42 / 2:15) and a thin line for how far it has played.
## If the analyzer cannot be added (no Music bus) the bars follow a calm made-up pulse instead, so the
## room still moves.

const BARS := 32
const MIN_HZ := 40.0
const MAX_HZ := 12000.0
const BUS := "Music"

var _analyzer: AudioEffectSpectrumAnalyzerInstance
var _bus := -1
var _effect_idx := -1
var _levels := PackedFloat32Array()
var _peaks := PackedFloat32Array()
var _bass := 0.0
var _t := 0.0
var _fake := false
var active := true                     # false = no music playing (a slow idle swell instead)
const STYLES := ["BARS", "RING", "MIRROR"]
static var style := 0
var _clock := Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	tooltip_text = "CLICK: ANOTHER LOOK"
	if custom_minimum_size == Vector2.ZERO:
		custom_minimum_size = Vector2(760, 120)
	_levels.resize(BARS)
	_peaks.resize(BARS)
	_bus = AudioServer.get_bus_index(BUS)
	_fake = _bus < 0
	if not _fake:
		var fx := AudioEffectSpectrumAnalyzer.new()
		fx.buffer_length = 0.1
		fx.fft_size = AudioEffectSpectrumAnalyzer.FFT_SIZE_1024
		AudioServer.add_bus_effect(_bus, fx)
		_effect_idx = AudioServer.get_bus_effect_count(_bus) - 1
		_analyzer = AudioServer.get_bus_effect_instance(_bus, _effect_idx) as AudioEffectSpectrumAnalyzerInstance
		if _analyzer == null:
			_fake = true


func _exit_tree() -> void:
	if _effect_idx >= 0 and _bus >= 0 and _effect_idx < AudioServer.get_bus_effect_count(_bus):
		AudioServer.remove_bus_effect(_bus, _effect_idx)
	_effect_idx = -1
	_analyzer = null


func _process(delta: float) -> void:
	_t += delta
	for i in BARS:
		var target := 0.0
		if active:
			target = _fake_level(i) if _fake else _real_level(i)
		else:
			target = _idle_level(i)
		# Fast up, slow down (it looks like a meter, not like noise)
		_levels[i] = target if target > _levels[i] else lerpf(_levels[i], target, minf(1.0, delta * 7.0))
		_peaks[i] = maxf(_levels[i], _peaks[i] - delta * 0.45)
	var b := (_levels[0] + _levels[1] + _levels[2]) / 3.0
	_bass = maxf(b, _bass - delta * 1.6)
	_clock = SoundManager.music_clock() if active else Vector2.ZERO
	queue_redraw()


## The loudness (0..1) of bar i: its frequency band, on a log scale (so the bass gets as many bars as
## the treble), in decibels mapped from -60..0.
func _real_level(i: int) -> float:
	var f0 := MIN_HZ * pow(MAX_HZ / MIN_HZ, float(i) / float(BARS))
	var f1 := MIN_HZ * pow(MAX_HZ / MIN_HZ, float(i + 1) / float(BARS))
	var m := _analyzer.get_magnitude_for_frequency_range(f0, f1, AudioEffectSpectrumAnalyzerInstance.MAGNITUDE_MAX)
	var e := maxf(m.x, m.y)
	var db := linear_to_db(maxf(e, 0.000001))
	return clampf((db + 60.0) / 60.0, 0.0, 1.0)


## No music: a slow, low swell rolling across the bars (the room breathes while it waits).
func _idle_level(i: int) -> float:
	var x := float(i) / float(BARS)
	return 0.06 + 0.05 * (0.5 + 0.5 * sin(_t * 1.3 - x * 7.0))


## The web: a believable pulse (a kick every half second, waves rolling across the bars).
func _fake_level(i: int) -> float:
	var beat := fmod(_t * 2.0, 1.0)
	var kick := exp(-beat * 6.0)
	var x := float(i) / float(BARS)
	var wave := 0.35 + 0.25 * sin(_t * 3.1 + x * 9.0) + 0.15 * sin(_t * 5.3 - x * 14.0)
	return clampf(wave * (1.0 - x * 0.5) + kick * (1.0 - x) * 0.5, 0.0, 1.0)


func next_style() -> void:
	style = (style + 1) % STYLES.size()
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if (event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT) \
			or (event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed):
		next_style()
		accept_event()


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo and (event as InputEventKey).keycode == KEY_V:
		next_style()


func _draw() -> void:
	var sz := size
	if sz.x < 10.0:
		return
	if style == 1:
		_draw_ring(sz)
	elif style == 2:
		_draw_mirror(sz)
	else:
		_draw_bars(sz)
	_draw_clock(sz)


## RING: spokes all round the bass circle, the low notes at the top, going round to the high ones.
func _draw_ring(sz: Vector2) -> void:
	var c := sz * 0.5
	var r0 := sz.y * (0.22 + 0.08 * _bass)
	draw_circle(c, r0, Color(0.35, 0.6, 1.0, 0.1 + 0.2 * _bass))
	draw_arc(c, r0, 0.0, TAU, 48, Color(0.55, 0.85, 1.0, 0.4 + 0.4 * _bass), 2.0, true)
	# All 64 spokes in ONE draw call, all the peak dots in another (phones: 229 -> ~100 draw calls)
	var segs := PackedVector2Array()
	var cols := PackedColorArray()
	var dots := PackedVector2Array()
	for i in BARS:
		var col := Color.from_hsv(lerpf(0.58, 0.83, float(i) / float(BARS)), 0.55, 0.7 + 0.3 * _levels[i])
		var ln := 4.0 + _levels[i] * sz.y * 0.3
		var pk := r0 + 6.0 + _peaks[i] * sz.y * 0.3
		for side in 2:                                                    # (both halves, mirrored)
			var a := -PI * 0.5 + (PI * (float(i) + 0.5) / float(BARS)) * (1.0 if side == 0 else -1.0)
			var d := Vector2.from_angle(a)
			segs.append(c + d * (r0 + 4.0))
			segs.append(c + d * (r0 + 4.0 + ln))
			cols.append(col)
			dots.append(c + d * pk)
			dots.append(c + d * (pk + 3.0))
	draw_multiline_colors(segs, cols, 3.0)
	draw_multiline(dots, Color(1, 1, 1, 0.7), 3.0)


## MIRROR: the bars grow up AND down from the middle line.
func _draw_mirror(sz: Vector2) -> void:
	var mid := sz.y * 0.5
	var gap := 4.0
	var bw := (sz.x - gap * float(BARS - 1)) / float(BARS)
	draw_line(Vector2(0, mid), Vector2(sz.x, mid), Color(1, 1, 1, 0.15 + 0.3 * _bass), 1.0)
	for i in BARS:
		var x := float(i) * (bw + gap)
		var h := maxf(1.0, _levels[i] * sz.y * 0.46)
		var col := Color.from_hsv(lerpf(0.58, 0.83, float(i) / float(BARS)), 0.55, 0.65 + 0.35 * _levels[i])
		draw_rect(Rect2(x, mid - h, bw, h), col)
		draw_rect(Rect2(x, mid, bw, h), Color(col.r, col.g, col.b, 0.45))
		var ph := _peaks[i] * sz.y * 0.46
		draw_rect(Rect2(x, mid - ph - 2.0, bw, 2.0), Color(1, 1, 1, 0.7))


func _draw_bars(sz: Vector2) -> void:
	# The bass ring behind the bars
	var c := Vector2(sz.x * 0.5, sz.y * 0.55)
	var r := sz.y * (0.25 + 0.2 * _bass)
	draw_circle(c, r, Color(0.35, 0.6, 1.0, 0.06 + 0.12 * _bass))
	draw_arc(c, r, 0.0, TAU, 48, Color(0.55, 0.85, 1.0, 0.25 + 0.4 * _bass), 2.0, true)
	var gap := 4.0
	var bw := (sz.x - gap * float(BARS - 1)) / float(BARS)
	for i in BARS:
		var x := float(i) * (bw + gap)
		var h := maxf(2.0, _levels[i] * sz.y * 0.92)
		var hue := lerpf(0.58, 0.83, float(i) / float(BARS))           # Blue -> violet across the room
		var col := Color.from_hsv(hue, 0.55, 0.65 + 0.35 * _levels[i])
		draw_rect(Rect2(x, sz.y - h, bw, h), col)
		var py := sz.y - _peaks[i] * sz.y * 0.92
		draw_rect(Rect2(x, py - 3.0, bw, 3.0), Color(1, 1, 1, 0.75))


func _draw_clock(sz: Vector2) -> void:
	draw_string(ThemeDB.fallback_font, Vector2(0, sz.y + 26.0), String(STYLES[style]), HORIZONTAL_ALIGNMENT_LEFT, sz.x, 12, Color(1, 1, 1, 0.35))
	if _clock.y > 0.0:
		var k := clampf(_clock.x / _clock.y, 0.0, 1.0)
		draw_rect(Rect2(0, sz.y + 6.0, sz.x, 3.0), Color(1, 1, 1, 0.15))
		draw_rect(Rect2(0, sz.y + 6.0, sz.x * k, 3.0), Color(0.55, 0.85, 1.0, 0.9))
		var txt := "%s / %s" % [_mmss(_clock.x), _mmss(_clock.y)]
		draw_string(ThemeDB.fallback_font, Vector2(0, sz.y + 26.0), txt, HORIZONTAL_ALIGNMENT_RIGHT, sz.x, 14, Color(1, 1, 1, 0.7))


static func _mmss(s: float) -> String:
	var n := maxi(0, int(s))
	@warning_ignore("integer_division")
	return "%d:%02d" % [n / 60, n % 60]
