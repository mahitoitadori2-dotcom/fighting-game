extends Control
## THE DENSITY GRAPH (Rhythm Maker, TOOLS tab): the whole song at a glance - how many bars the guards
## (purple, upwards) and the Architect (green, downwards) have in every BUCKET beats, the effects as
## small yellow ticks, the selection in white, and where the cursor / the playhead are.
## Click (or drag) on it to move the cursor there; the grid follows.
## `maker` is the Maker (song, cursor, scroll, sel, playing, play_beat are read from it).

const BUCKET := 4.0
const H := 90.0

var maker: Node


func _ready() -> void:
	custom_minimum_size = Vector2(330, H)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _process(_d: float) -> void:
	if is_visible_in_tree():
		queue_redraw()


## Bars per bucket for one side.
static func counts(song: Dictionary, side: String, bucket: float = BUCKET) -> PackedInt32Array:
	var n := maxi(1, ceili(float(song.get("length", 0.0)) / bucket))
	var out := PackedInt32Array()
	out.resize(n)
	for note: Dictionary in song.get("notes", []):
		if String(note.get("s", "player")) != side:
			continue
		var i := int(floorf(float(note["b"]) / bucket))
		if i >= 0 and i < n:
			out[i] += 1
	return out


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.05, 0.07))
	if maker == null:
		return
	var song: Dictionary = maker.get("song")
	if song.is_empty():
		return
	var length := maxf(1.0, float(song.get("length", 0.0)))
	var g := counts(song, "guard")
	var p := counts(song, "player")
	var peak := 1
	for v in g:
		peak = maxi(peak, v)
	for v in p:
		peak = maxi(peak, v)
	var mid := size.y * 0.5
	var bw := size.x / float(g.size())
	for i in g.size():
		var x := float(i) * bw
		var gh := float(g[i]) / float(peak) * (mid - 4.0)
		var ph := float(p[i]) / float(peak) * (mid - 4.0)
		draw_rect(Rect2(x, mid - gh, maxf(1.0, bw - 1.0), gh), Color(0.62, 0.4, 1.0, 0.85))
		draw_rect(Rect2(x, mid, maxf(1.0, bw - 1.0), ph), Color(0.35, 1.0, 0.5, 0.85))
	draw_line(Vector2(0, mid), Vector2(size.x, mid), Color(1, 1, 1, 0.25), 1.0)
	for e: Dictionary in song.get("effects", []):
		var ex := float(e["b"]) / length * size.x
		draw_line(Vector2(ex, 0), Vector2(ex, 6), Color(1.0, 0.85, 0.3, 0.9), 1.0)
	for n: Dictionary in (maker.get("sel") as Array):
		var sx := float(n["b"]) / length * size.x
		draw_line(Vector2(sx, size.y - 6), Vector2(sx, size.y), Color(1, 1, 1, 0.8), 1.0)
	# What the grid shows, the cursor, the playhead
	var grid_c: Control = maker.get("grid")
	var top := float(maker.get("scroll"))
	var shown := grid_c.size.y / float(maker.get("px_beat")) if grid_c != null else 16.0
	draw_rect(Rect2(maxf(0.0, top) / length * size.x, 0, shown / length * size.x, size.y), Color(1, 1, 1, 0.08))
	var cx := float(maker.get("cursor")) / length * size.x
	draw_line(Vector2(cx, 0), Vector2(cx, size.y), Color(1.0, 0.85, 0.3), 2.0)
	if bool(maker.get("playing")):
		var px := float(maker.get("play_beat")) / length * size.x
		draw_line(Vector2(px, 0), Vector2(px, size.y), Color(1, 1, 1), 1.0)
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(4, 12), "GUARDS", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.75, 0.6, 1.0, 0.8))
	draw_string(font, Vector2(4, size.y - 4), "ARCHITECT", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.5, 1.0, 0.6, 0.8))
	draw_string(font, Vector2(size.x - 110, 12), "peak %d / %d beats" % [peak, int(BUCKET)], HORIZONTAL_ALIGNMENT_RIGHT, 106, 10, Color(1, 1, 1, 0.5))


func _gui_input(event: InputEvent) -> void:
	var pressed := event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT
	var drag := event is InputEventMouseMotion and ((event as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT) != 0
	if not (pressed or drag) or maker == null:
		return
	var song: Dictionary = maker.get("song")
	if song.is_empty():
		return
	var x := (event as InputEventMouse).position.x
	var b := clampf(x / size.x, 0.0, 1.0) * float(song.get("length", 0.0))
	b = floorf(b / float(maker.get("snap"))) * float(maker.get("snap"))
	maker.set("cursor", b)
	maker.set("scroll", b - 2.0)
	(maker.get("grid") as Control).queue_redraw()
	accept_event()
