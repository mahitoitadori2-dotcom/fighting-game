class_name AcquireScreen
extends CanvasLayer
## THE ACQUIREMENT SCREEN (like Hollow Knight's: the world fades to black, a glowing emblem, ornate white
## filigree, the name of what you got, a few lines about it). Used when the ARCHITECT acquires a MODE
## (ArchitectModes): "THE ARCHITECT ACQUIRED THE POWER OF  -  MELACHION  -  MODE 015".
##   await AcquireScreen.play(host, "015").finished
## Any key / click / tap closes it (after a moment). Standalone (console): it un-pauses + removes itself.

signal finished

var mode_num := "015"
var standalone := false
var restore_pause := false
var _t := 0.0
var _closing := -1.0
var _done := false
var _painter: Control


static func play(host: Node, num: String) -> AcquireScreen:
	var a := AcquireScreen.new()
	a.mode_num = num
	host.add_child(a)
	return a


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	_painter = Control.new()
	_painter.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_painter.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_painter)
	_painter.draw.connect(_paint)
	SoundManager.play_sfx("holy", -2.0)
	SoundManager.play_sfx("ultimate", -8.0)
	if not StoryManager.autoplay:
		Achievements.unlock("mode_" + mode_num)


func _input(event: InputEvent) -> void:
	if _closing >= 0.0 or _t < 1.6:
		return
	var pressed: bool = (event is InputEventKey and event.pressed and not event.echo) \
		or (event is InputEventMouseButton and event.pressed) \
		or (event is InputEventJoypadButton and event.pressed) \
		or (event is InputEventScreenTouch and event.pressed)
	if pressed:
		get_viewport().set_input_as_handled()
		_closing = 0.0
		SoundManager.play_sfx("ui_select", -6.0)


func _process(delta: float) -> void:
	_t += delta
	if StoryManager.autoplay and _t > 1.0 and _closing < 0.0:
		_closing = 0.0
	if _closing >= 0.0:
		_closing += delta
		if _closing >= 0.7 and not _done:
			_done = true
			finished.emit()
			if standalone:
				get_tree().paused = restore_pause
			queue_free()
	_painter.queue_redraw()


func _paint() -> void:
	var sz := _painter.size
	var m: Dictionary = ArchitectModes.MODES.get(mode_num, {"name": "MODE " + mode_num, "title": "MODE " + mode_num,
		"kind": ArchitectModes.kind_of(mode_num), "source": "", "text": "", "emblem": "moon", "col": Color.WHITE})
	var col: Color = m["col"]
	var fade_in := clampf(_t / 0.9, 0.0, 1.0)
	var out := 1.0 - clampf(_closing / 0.7, 0.0, 1.0) if _closing >= 0.0 else 1.0
	var a := fade_in * out
	_painter.draw_rect(Rect2(Vector2.ZERO, sz), Color(0, 0, 0, 0.92 * a))
	var c := Vector2(sz.x * 0.5, sz.y * 0.36)
	# The emblem: rings of light, then the Mode's own sign, breathing
	@warning_ignore("shadowed_variable_base_class")
	var show := clampf((_t - 0.4) / 0.8, 0.0, 1.0) * out
	var breathe := 1.0 + 0.04 * sin(_t * 2.2)
	for i in 4:
		_painter.draw_circle(c, (90.0 - float(i) * 16.0) * breathe, Color(col.r, col.g, col.b, 0.05 * show))
	_painter.draw_arc(c, 62.0 * breathe, 0.0, TAU, 64, Color(1, 1, 1, 0.85 * show), 2.0, true)
	_painter.draw_arc(c, 70.0 * breathe, 0.0, TAU, 64, Color(col.r, col.g, col.b, 0.5 * show), 1.0, true)
	_emblem(String(m["emblem"]), c, 40.0 * breathe, col, show)
	# Filigree: thin white lines with curls, above and below the text (Hollow Knight style)
	var lw := minf(sz.x * 0.34, 420.0)
	for y_ in [sz.y * 0.53, sz.y * 0.80]:
		_filigree(Vector2(sz.x * 0.5, y_), lw * clampf((_t - 0.6) / 0.7, 0.0, 1.0), Color(1, 1, 1, 0.8 * a))
	var ta := clampf((_t - 0.8) / 0.6, 0.0, 1.0) * out
	FighterArt.label(_painter, Vector2(sz.x * 0.5, sz.y * 0.585), "THE ARCHITECT ACQUIRED THE POWER OF", 18, Color(0.85, 0.85, 0.85, ta))
	FighterArt.label(_painter, Vector2(sz.x * 0.5, sz.y * 0.66), String(m["name"]), 50, Color(1, 1, 1, ta))
	FighterArt.label(_painter, Vector2(sz.x * 0.5, sz.y * 0.715), "MODE %s   -   %s" % [mode_num, String(m["kind"])], 18, Color(col.r, col.g, col.b, ta))
	var da := clampf((_t - 1.2) / 0.6, 0.0, 1.0) * out
	if String(m["source"]) != "":
		FighterArt.label(_painter, Vector2(sz.x * 0.5, sz.y * 0.75), String(m["source"]), 16, Color(0.8, 0.8, 0.8, da))
	FighterArt.label(_painter, Vector2(sz.x * 0.5, sz.y * 0.855), String(m["text"]), 17, Color(0.92, 0.92, 0.92, da))
	if _t > 1.6 and _closing < 0.0 and not StoryManager.autoplay:
		var pa := (0.5 + 0.5 * sin(_t * 3.0)) * 0.6
		FighterArt.label(_painter, Vector2(sz.x * 0.5, sz.y * 0.94), "tap the screen" if MatchSettings.touch_enabled() else "press any key", 14, Color(1, 1, 1, pa))


func _filigree(c: Vector2, half: float, col: Color) -> void:
	if half < 2.0:
		return
	_painter.draw_line(c - Vector2(half, 0), c + Vector2(half, 0), col, 1.5, true)
	for s in [-1.0, 1.0]:
		var e := c + Vector2(s * half, 0)
		_painter.draw_arc(e + Vector2(s * 7.0, -6.0), 7.0, 0.0, TAU, 16, col, 1.2, true)       # Curls at the ends
		_painter.draw_arc(e + Vector2(s * 16.0, -11.0), 4.0, 0.0, TAU, 12, col, 1.0, true)
	var d := 7.0                                                                              # A diamond in the middle
	_painter.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -d), c + Vector2(d, 0), c + Vector2(0, d), c + Vector2(-d, 0)]), col)


func _emblem(kind: String, c: Vector2, r: float, col: Color, a: float) -> void:
	var w := Color(1, 1, 1, a)
	var g := Color(col.r, col.g, col.b, a)
	match kind:
		"moon":                                                       # MELACHION: a crescent moon + sleeping stars
			_painter.draw_circle(c, r, w)
			_painter.draw_circle(c + Vector2(r * 0.42, -r * 0.22), r * 0.86, Color(0, 0, 0, a))
			for i in 3:
				var p := c + Vector2(r * 0.55 + float(i) * 10.0, -r * 0.6 + float(i) * 18.0)
				_star(p, 4.0 + float(i % 2) * 2.0, g)
		"bolt":
			_painter.draw_colored_polygon(PackedVector2Array([c + Vector2(-6, -r), c + Vector2(14, -r), c + Vector2(2, -4), c + Vector2(16, -4),
				c + Vector2(-12, r), c + Vector2(-2, 4), c + Vector2(-16, 4)]), g)
		"fist":
			_painter.draw_rect(Rect2(c - Vector2(r * 0.6, r * 0.5), Vector2(r * 1.2, r)), w)
		"gear":
			for i in 8:
				var an := TAU * float(i) / 8.0
				_painter.draw_rect(Rect2(c + Vector2.from_angle(an) * r * 0.85 - Vector2(5, 5), Vector2(10, 10)), g)
			_painter.draw_circle(c, r * 0.7, g)
		_:
			_painter.draw_circle(c, r * 0.6, g)


func _star(p: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 8:
		pts.append(p + Vector2.from_angle(TAU * float(i) / 8.0 - PI / 2) * (r if i % 2 == 0 else r * 0.4))
	_painter.draw_colored_polygon(pts, col)
