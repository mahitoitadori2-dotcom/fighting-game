class_name TheatrePlayer
extends CanvasLayer
## THE THEATRE's own film player (Extras > THEATRE): plays one of the story's animated films
## (StoryCutscene.VIDEO) with its captions and sound cues - and, unlike in the story, with controls:
##   PAUSE / PLAY       Space, Enter, controller A, or the button
##   BACK / FORWARD 5 s Left / Right, controller D-pad or LB / RB, or the buttons
##   RESTART            Home, controller Y
##   CAPTIONS on / off  C, controller X        CAPTION SIZE  + / -  (normal, big, bigger)
##   CHAPTERS           Page Up / Page Down, or the |< >| buttons: jump to the previous / next caption
##   JUMP               number keys 0-9: to 0%, 10% ... 90% of the film
##   MUTE               M (the film's own sound cues keep playing)
##   AUTO-PAUSE         the window / tab / phone app losing the focus pauses the film
##   CLOSE              Esc, controller B / Start
##   the bar at the bottom: click / tap it to jump there
## The controls fade out after a few seconds without input and come back on any input (or a tap).
## When the film ends it stays on the last frame with the controls up (WATCH AGAIN / CLOSE) - or, in a
## WATCH ALL marathon (`auto_next`), closes by itself after AUTO_NEXT_WAIT seconds for the next film.

signal closed

const SEEK_STEP := 5.0
const UI_FADE_AFTER := 2.6
const AUTO_NEXT_WAIT := 2.5

var kind := ""
var film_title := ""              # Shown on the control panel ("TYUI   -   THE MECHANISTS")
var auto_next := false            # WATCH ALL: close by itself at the end (ExtrasMenu starts the next film)
var up_next := ""                 # (its title, shown at the end)
var _end_wait := 0.0
var watched_secs := 0.0           # How long the film actually ran (Extras > RECORDS)
var _video: VideoStreamPlayer
var _len := 1.0
var _t := 0.0                     # The film's clock (follows the video; drives captions and sounds)
var _last_t := 0.0
var _paused := false
var _ended := false
var _captions_on := true
static var caption_scale := 1.0                # (kept while the game runs)
var _ui_t := 0.0                  # Time since the last input (the controls fade)
var _painter: Control
var _bar_rect := Rect2()
var _buttons: Array = []          # [rect, label, callable]
var _hover := -1
var _cues: Array = []


func _ready() -> void:
	layer = 45
	process_mode = Node.PROCESS_MODE_ALWAYS
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	if StoryCutscene.VIDEO.has(kind):
		_len = float(StoryCutscene.VIDEO[kind][1])
		var path := StoryCutscene.film_path(kind)
		if path != "":
			_make_video(path)
		elif StoryCutscene.web_films():
			_loading = true                                # Web: the film downloads first (StoryCutscene.fetch_film)
			_load_web()
	_cues = _cue_list()
	_painter = Control.new()
	_painter.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_painter.mouse_filter = Control.MOUSE_FILTER_STOP
	_painter.draw.connect(_paint)
	_painter.gui_input.connect(_on_gui)
	add_child(_painter)
	if _video == null and not _loading:
		_ended = true                                  # (no film file: just the controls, to close)


var _loading := false
var _web_file := ""


func _make_video(path: String) -> void:
	var stream: VideoStream = null
	if path.begins_with("res://"):
		stream = load(path) as VideoStream
	else:
		var th := VideoStreamTheora.new()
		th.file = path
		stream = th
		_web_file = path
	if stream == null:
		return
	_video = VideoStreamPlayer.new()
	_video.stream = stream
	_video.expand = true
	_video.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_video.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_video.finished.connect(_on_end)
	add_child(_video)
	if _painter != null:
		move_child(_video, 1)                          # Under the controls
	_video.play()


func _load_web() -> void:
	var p := await StoryCutscene.fetch_film(self, kind, 60.0)
	if not is_instance_valid(self):
		return
	_loading = false
	if p != "":
		_make_video(p)
	if _video == null:
		_ended = true


func _exit_tree() -> void:
	if _web_file != "":
		DirAccess.remove_absolute(_web_file)           # Free the phone's memory


## The film's sounds: its own FILM_CUES list (ls_timestop keeps its cues in FILM_SFX).
func _cue_list() -> Array:
	if kind == "ls_timestop":
		return StoryCutscene.FILM_SFX
	return StoryCutscene.FILM_CUES.get(kind, [])


func _process(delta: float) -> void:
	_ui_t += delta
	if _ended and auto_next:
		_end_wait += delta
		if _end_wait >= AUTO_NEXT_WAIT:
			close()
			return
	if _video != null and not _paused and not _ended:
		watched_secs += delta
		var vp := _video.stream_position
		_t = vp if vp > 0.0 else _t + delta
		for c: Array in _cues:
			if _last_t < float(c[0]) and _t >= float(c[0]):
				SoundManager.play_sfx(String(c[1]), float(c[2]))
		_last_t = _t
	_painter.queue_redraw()


## The window / tab / phone app loses the focus: the film pauses (and waits with its controls up).
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		if _video != null and not _paused and not _ended:
			toggle_pause()


func _on_end() -> void:
	_ended = true
	_end_wait = 0.0
	_t = _len
	_ui_t = 0.0


# ============================================================
# CONTROLS
# ============================================================
func toggle_pause() -> void:
	if _video == null:
		return
	if _ended:
		restart()
		return
	_paused = not _paused
	_video.paused = _paused
	_ui_t = 0.0


func seek(to: float) -> void:
	if _video == null:
		return
	to = clampf(to, 0.0, maxf(0.0, _len - 0.1))
	if _ended:
		_ended = false
		_video.play()
	_video.stream_position = to
	_t = to
	_last_t = to                                       # (no replaying the sounds we jumped over)
	_ui_t = 0.0


## WATCH ALL: true when the film closed by itself at its end (not by the player).
func ran_out() -> bool:
	return auto_next and _ended and _end_wait >= AUTO_NEXT_WAIT


## The caption starts: the film's chapters.
func chapters() -> Array[float]:
	var out: Array[float] = [0.0]
	for cap: Array in StoryCutscene.VIDEO_CAPTIONS.get(kind, []):
		if float(cap[0]) > 0.5:
			out.append(float(cap[0]))
	return out


func next_chapter() -> void:
	for c in chapters():
		if c > _t + 0.3:
			seek(c)
			return
	seek(_len - 0.2)


func prev_chapter() -> void:
	var ch := chapters()
	for i in range(ch.size() - 1, -1, -1):
		if ch[i] < _t - 1.0:                                    # (pressed just after a chapter: the one before)
			seek(ch[i])
			return
	seek(0.0)


func restart() -> void:
	if _video == null:
		return
	_ended = false
	_paused = false
	_video.paused = false
	_video.stop()
	_video.play()
	_t = 0.0
	_last_t = 0.0
	_ui_t = 0.0


func close() -> void:
	if _video != null:
		_video.stop()
	closed.emit()
	queue_free()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_ui_t = 0.0
		return
	if not event.is_pressed() or event.is_echo():
		return
	_ui_t = 0.0
	var handled := true
	if event.is_action_pressed("ui_cancel") or _is_key(event, KEY_ESCAPE) or _is_pad(event, JOY_BUTTON_B) or _is_pad(event, JOY_BUTTON_START):
		close()
	elif _is_key(event, KEY_SPACE) or _is_key(event, KEY_ENTER) or _is_pad(event, JOY_BUTTON_A):
		toggle_pause()
	elif _is_key(event, KEY_LEFT) or _is_pad(event, JOY_BUTTON_DPAD_LEFT) or _is_pad(event, JOY_BUTTON_LEFT_SHOULDER):
		seek(_t - SEEK_STEP)
	elif _is_key(event, KEY_RIGHT) or _is_pad(event, JOY_BUTTON_DPAD_RIGHT) or _is_pad(event, JOY_BUTTON_RIGHT_SHOULDER):
		seek(_t + SEEK_STEP)
	elif _is_key(event, KEY_HOME) or _is_pad(event, JOY_BUTTON_Y):
		restart()
	elif _is_key(event, KEY_C) or _is_pad(event, JOY_BUTTON_X):
		_captions_on = not _captions_on
	elif _is_key(event, KEY_EQUAL) or _is_key(event, KEY_KP_ADD):
		caption_scale = minf(1.6, caption_scale + 0.3)
	elif _is_key(event, KEY_MINUS) or _is_key(event, KEY_KP_SUBTRACT):
		caption_scale = maxf(1.0, caption_scale - 0.3)
	elif _is_key(event, KEY_M) and _video != null:
		_video.volume_db = 0.0 if _video.volume_db < -40.0 else -80.0
	elif _is_key(event, KEY_PAGEDOWN):
		next_chapter()
	elif _is_key(event, KEY_PAGEUP):
		prev_chapter()
	elif event is InputEventKey and (event as InputEventKey).keycode >= KEY_0 and (event as InputEventKey).keycode <= KEY_9:
		seek(_len * float((event as InputEventKey).keycode - KEY_0) / 10.0)
	else:
		handled = false
	if handled:
		get_viewport().set_input_as_handled()


func _is_key(e: InputEvent, k: Key) -> bool:
	return e is InputEventKey and (e as InputEventKey).keycode == k


func _is_pad(e: InputEvent, b: JoyButton) -> bool:
	return e is InputEventJoypadButton and (e as InputEventJoypadButton).button_index == b


## Mouse / touch: the buttons, the bar; a tap anywhere else shows the controls (or pauses if they show).
func _on_gui(event: InputEvent) -> void:
	var pos := Vector2.ZERO
	var press := false
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		pos = (event as InputEventMouseButton).position
		press = true
	elif event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		pos = (event as InputEventScreenTouch).position
		press = true
	elif event is InputEventMouseMotion:
		_hover = _button_at((event as InputEventMouseMotion).position)
	if not press:
		return
	var was_hidden := _ui_alpha() < 0.5
	_ui_t = 0.0
	if was_hidden:
		return
	var b := _button_at(pos)
	if b >= 0:
		(_buttons[b][2] as Callable).call()
		return
	if _bar_rect.grow(10.0).has_point(pos):
		seek((pos.x - _bar_rect.position.x) / _bar_rect.size.x * _len)
		return
	toggle_pause()


func _button_at(p: Vector2) -> int:
	for i in _buttons.size():
		if (_buttons[i][0] as Rect2).has_point(p):
			return i
	return -1


func _ui_alpha() -> float:
	if _paused or _ended:
		return 1.0
	return clampf(1.0 - (_ui_t - UI_FADE_AFTER) / 0.5, 0.0, 1.0)


# ============================================================
# DRAWING
# ============================================================
func _paint() -> void:
	var sz := _painter.size
	if _loading:
		@warning_ignore("integer_division")
		FighterArt.label(_painter, Vector2(sz.x * 0.5, sz.y * 0.5), "LOADING" + ".".repeat(1 + int(Time.get_ticks_msec() / 400) % 3), 26, Color(1, 1, 1, 0.75))
	if _captions_on:
		for cap: Array in StoryCutscene.VIDEO_CAPTIONS.get(kind, []):
			var va := clampf((_t - float(cap[0])) / 0.4, 0.0, 1.0) * (1.0 - clampf((_t - float(cap[1]) + 0.4) / 0.4, 0.0, 1.0))
			if va > 0.0:
				FighterArt.label(_painter, Vector2(sz.x * 0.5, sz.y * 0.8), String(cap[2]), int(40 * caption_scale), Color(1.0, 0.85, 0.5, va))
				if String(cap[3]) != "":
					FighterArt.label(_painter, Vector2(sz.x * 0.5, sz.y * 0.8 + 36.0 * caption_scale), String(cap[3]), int(20 * caption_scale), Color(1, 1, 1, 0.85 * va))
	var a := _ui_alpha()
	_buttons.clear()
	if a <= 0.0:
		return
	var font := ThemeDB.fallback_font
	# The panel at the bottom
	var panel := Rect2(0, sz.y - 96.0, sz.x, 96.0)
	_painter.draw_rect(panel, Color(0, 0, 0, 0.62 * a))
	var title := _title()
	_painter.draw_string(font, Vector2(24, panel.position.y + 24), title, HORIZONTAL_ALIGNMENT_LEFT, sz.x * 0.6, 18, Color(1.0, 0.85, 0.5, a))
	var tt := "%s / %s" % [_clock(_t), _clock(_len)]
	_painter.draw_string(font, Vector2(sz.x - 24 - 200, panel.position.y + 24), tt, HORIZONTAL_ALIGNMENT_RIGHT, 200, 16, Color(1, 1, 1, 0.85 * a))
	# The bar
	_bar_rect = Rect2(24, panel.position.y + 36, sz.x - 48, 8)
	_painter.draw_rect(_bar_rect, Color(1, 1, 1, 0.18 * a))
	var k := clampf(_t / maxf(0.01, _len), 0.0, 1.0)
	_painter.draw_rect(Rect2(_bar_rect.position, Vector2(_bar_rect.size.x * k, _bar_rect.size.y)), Color(1.0, 0.75, 0.35, 0.95 * a))
	_painter.draw_circle(Vector2(_bar_rect.position.x + _bar_rect.size.x * k, _bar_rect.get_center().y), 8.0, Color(1, 1, 1, a))
	for cap: Array in StoryCutscene.VIDEO_CAPTIONS.get(kind, []):         # Caption marks on the bar
		var cx := _bar_rect.position.x + _bar_rect.size.x * clampf(float(cap[0]) / _len, 0.0, 1.0)
		_painter.draw_rect(Rect2(cx - 1, _bar_rect.position.y - 4, 2, 4), Color(1.0, 0.85, 0.5, 0.7 * a))
	# The buttons
	var labels: Array = [["|<", prev_chapter], ["-5 s", seek.bind(_t - SEEK_STEP)], ["WATCH AGAIN" if _ended else ("PLAY" if _paused else "PAUSE"), toggle_pause],
		["+5 s", seek.bind(_t + SEEK_STEP)], ["CAPTIONS: %s" % ("ON" if _captions_on else "OFF"), func() -> void: _captions_on = not _captions_on],
		[">|", next_chapter], ["CLOSE", close]]
	var bw := 118.0
	var gap := 12.0
	var total := bw * labels.size() + gap * (labels.size() - 1)
	var x := (sz.x - total) * 0.5
	var y := panel.position.y + 54.0
	for i in labels.size():
		var r := Rect2(x, y, bw, 32)
		var hot := i == _hover
		_painter.draw_rect(r, Color(1, 1, 1, (0.22 if hot else 0.1) * a))
		_painter.draw_rect(r, Color(1, 1, 1, 0.35 * a), false, 1.0)
		_painter.draw_string(font, Vector2(r.position.x, r.position.y + 22), String(labels[i][0]), HORIZONTAL_ALIGNMENT_CENTER, bw, 15, Color(1, 1, 1, a))
		_buttons.append([r, String(labels[i][0]), labels[i][1]])
		x += bw + gap
	if _ended and auto_next and up_next != "":
		var left := maxf(0.0, AUTO_NEXT_WAIT - _end_wait)
		_painter.draw_string_outline(font, Vector2(0, sz.y * 0.42), "UP NEXT:  %s" % up_next, HORIZONTAL_ALIGNMENT_CENTER, sz.x, 30, 6, Color(0, 0, 0, 0.8))
		_painter.draw_string(font, Vector2(0, sz.y * 0.42), "UP NEXT:  %s" % up_next, HORIZONTAL_ALIGNMENT_CENTER, sz.x, 30, Color(1.0, 0.85, 0.5))
		_painter.draw_string(font, Vector2(0, sz.y * 0.42 + 34), "in %.0f" % ceilf(left), HORIZONTAL_ALIGNMENT_CENTER, sz.x, 18, Color(1, 1, 1, 0.7))
	if _paused:
		_painter.draw_string_outline(font, Vector2(0, sz.y * 0.45), "PAUSED", HORIZONTAL_ALIGNMENT_CENTER, sz.x, 48, 8, Color(0, 0, 0, 0.8))
		_painter.draw_string(font, Vector2(0, sz.y * 0.45), "PAUSED", HORIZONTAL_ALIGNMENT_CENTER, sz.x, 48, Color(1, 1, 1, 0.9))


func _title() -> String:
	var t := film_title if film_title != "" else kind.to_upper()
	var caps: Array = StoryCutscene.VIDEO_CAPTIONS.get(kind, [])
	var now := ""
	var n := 0
	for i in caps.size():
		if _t >= float((caps[i] as Array)[0]) - 0.05:
			now = String((caps[i] as Array)[2])
			n = i + 1
	return t if now == "" else "%s      %d / %d   %s" % [t, n, caps.size(), now]


static func _clock(s: float) -> String:
	var n := maxi(0, int(s))
	@warning_ignore("integer_division")
	return "%d:%02d" % [n / 60, n % 60]
