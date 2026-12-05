extends RefCounted
## RHYTHM FX: the small things that make a hit FEEL like a hit (shared by the game and the Rhythm Maker's
## TEST PLAY; no class_name, no autoloads). Owned and drawn by RhythmStage.
##   SPLASH      a PERFECT hit bursts into a ring of shards in the lane's colour
##   MILESTONE   every 50 combo a big "50 COMBO!" rises over the Architect's receivers
##   HOLD SPARKS while you hold a long note, sparks fly off its receiver
##   ERROR BAR   under your receivers: the last ERROR_BAR_N hits as ticks (left = early, right = late),
##               fading with age, and an arrow at their average - so you can feel if you hit late
##   TIMELINE    every one of your notes: when it was and how early / late you hit it (or a miss),
##               for the accuracy graph on the result screen (draw_timeline)
## Everything is capped (a few dozen shapes at most) so phones keep their frame rate.

const MAX_SHARDS := 72
const SPLASH_LIFE := 0.42
const SPARK_LIFE := 0.3
const MILESTONE_EVERY := 50
const MILESTONE_LIFE := 1.1
const MISS := 9.99                       # (a miss in the timeline)
const ERROR_BAR_N := 16

var shards: Array = []                   # [pos, vel, col, age, life, size]
var milestones: Array = []               # [text, age]
var timeline: Array = []                 # [song_t, offset s, note key] (offset = MISS for a miss)
var _spark_t := 0.0
var _rng := RandomNumberGenerator.new()


func reset() -> void:
	shards.clear()
	milestones.clear()
	timeline.clear()
	_rng.seed = 1234


## A PERFECT (or GOOD, smaller) hit at `pos`.
func splash(pos: Vector2, col: Color, big: bool) -> void:
	var n := 10 if big else 5
	for i in n:
		var a := TAU * (float(i) + _rng.randf() * 0.5) / float(n)
		var sp := _rng.randf_range(260.0, 420.0) if big else _rng.randf_range(160.0, 260.0)
		_add([pos, Vector2.from_angle(a) * sp, col.lightened(0.25), 0.0, SPLASH_LIFE, 7.0 if big else 5.0])


## Your combo just went up to `combo`: every MILESTONE_EVERY a milestone.
func combo(c: int) -> void:
	if c > 0 and c % MILESTONE_EVERY == 0:
		milestones.append(["%d COMBO!" % c, 0.0])


## Called every frame for each lane you are holding a long note on.
func hold_sparks(pos: Vector2, col: Color, delta: float) -> void:
	_spark_t += delta
	if _spark_t < 0.035:
		return
	_spark_t = 0.0
	var a := _rng.randf_range(-PI * 0.85, -PI * 0.15)                  # Upwards, in a fan
	_add([pos + Vector2(_rng.randf_range(-12, 12), 0), Vector2.from_angle(a) * _rng.randf_range(120.0, 260.0), col.lightened(0.5), 0.0, SPARK_LIFE, 4.0])


## One of your notes was judged: `offset` seconds early (<0) / late (>0), or MISS. `key` names the note
## ("ms:lane", see RhythmStage.note_key) so a GHOST can replay the run note by note.
func judged(song_t: float, offset: float, key: String = "") -> void:
	timeline.append([song_t, offset, key])


## A run's timeline as a GHOST: {note key: offset in whole ms (MISS_MS = a miss)} - small enough to save.
const MISS_MS := 9999


static func ghost_of(tl: Array) -> Dictionary:
	var g := {}
	for e: Array in tl:
		if e.size() < 3 or String(e[2]) == "":
			continue
		var off := float(e[1])
		g[String(e[2])] = MISS_MS if off >= MISS - 0.01 else roundi(off * 1000.0)
	return g


func _add(s: Array) -> void:
	if shards.size() >= MAX_SHARDS:
		shards.pop_front()
	shards.append(s)


func update(delta: float) -> void:
	for s: Array in shards:
		s[3] = float(s[3]) + delta
		s[0] = (s[0] as Vector2) + (s[1] as Vector2) * delta
		s[1] = (s[1] as Vector2) * (1.0 - 4.0 * delta) + Vector2(0, 420.0) * delta     # Drag + a little gravity
	shards = shards.filter(func(s: Array) -> bool: return float(s[3]) < float(s[4]))
	for m: Array in milestones:
		m[1] = float(m[1]) + delta
	milestones = milestones.filter(func(m: Array) -> bool: return float(m[1]) < MILESTONE_LIFE)


## The song ended without a single miss: a big FULL COMBO! (shown like the combo milestones).
func full_combo() -> void:
	milestones.append(["FULL COMBO!", 0.0])


## Draws the shards and the milestones (screen space). `anchor` = where milestones rise from.
func draw(ci: CanvasItem, anchor: Vector2, font: Font) -> void:
	for s: Array in shards:
		var k := float(s[3]) / float(s[4])
		var c: Color = s[2]
		var p: Vector2 = s[0]
		var v: Vector2 = s[1]
		var r := float(s[5]) * (1.0 - k)
		if v.length() > 1.0:
			ci.draw_line(p, p - v.normalized() * r * 2.2, Color(c.r, c.g, c.b, 1.0 - k), maxf(1.0, r * 0.8))
		else:
			ci.draw_circle(p, r, Color(c.r, c.g, c.b, 1.0 - k))
	for m: Array in milestones:
		var k := float(m[1]) / MILESTONE_LIFE
		var a := minf(1.0, (1.0 - k) * 3.0)
		var sc := 1.0 + 0.35 * maxf(0.0, 1.0 - float(m[1]) * 6.0)        # Pops in, then floats
		var y := anchor.y - 60.0 * k
		var fs := int(40.0 * sc)
		ci.draw_string_outline(font, Vector2(anchor.x - 300.0, y), String(m[0]), HORIZONTAL_ALIGNMENT_CENTER, 600.0, fs, 8, Color(0, 0, 0, a))
		ci.draw_string(font, Vector2(anchor.x - 300.0, y), String(m[0]), HORIZONTAL_ALIGNMENT_CENTER, 600.0, fs, Color(1.0, 0.85, 0.3, a))


## THE ERROR BAR (while you play): centred at `c`, `w` wide. The bands are the hit windows.
func draw_error_bar(ci: CanvasItem, c: Vector2, w: float, windows: Array) -> void:
	var maxw := float((windows[windows.size() - 1] as Array)[0])
	var half := w * 0.5
	var cols := [Color(1.0, 0.85, 0.3, 0.35), Color(0.5, 1.0, 0.5, 0.25), Color(0.8, 0.8, 0.8, 0.18)]
	for i in range(windows.size() - 1, -1, -1):
		var ww := float((windows[i] as Array)[0]) / maxw * half
		ci.draw_rect(Rect2(c.x - ww, c.y - 3.0, ww * 2.0, 6.0), cols[mini(i, cols.size() - 1)])
	ci.draw_line(Vector2(c.x, c.y - 9.0), Vector2(c.x, c.y + 9.0), Color(1, 1, 1, 0.8), 2.0)
	var n := 0
	var sum := 0.0
	var k := 0
	for i in range(timeline.size() - 1, -1, -1):
		var off := float((timeline[i] as Array)[1])
		if off >= MISS - 0.01:
			continue
		var x := c.x + clampf(off / maxw, -1.0, 1.0) * half
		var age := float(k) / float(ERROR_BAR_N)
		ci.draw_line(Vector2(x, c.y - 7.0), Vector2(x, c.y + 7.0), Color(1, 1, 1, 0.9 * (1.0 - age)), 2.0)
		sum += off
		n += 1
		k += 1
		if k >= ERROR_BAR_N:
			break
	if n >= 4:
		var ax := c.x + clampf(sum / float(n) / maxw, -1.0, 1.0) * half
		ci.draw_colored_polygon(PackedVector2Array([Vector2(ax, c.y + 9.0), Vector2(ax - 6.0, c.y + 17.0), Vector2(ax + 6.0, c.y + 17.0)]), Color(0.75, 0.55, 1.0, 0.9))


## The timeline as plain numbers for the result: [[t, offset], ...] (copies).
func timeline_copy() -> Array:
	return timeline.duplicate(true)


## THE ACCURACY GRAPH (result screens): every note as a dot - x = when in the song, y = how early (up) or
## late (down); misses as red ticks at the bottom. The bands are the hit windows (PERFECT / GOOD / BAD).
static func draw_timeline(ci: CanvasItem, rect: Rect2, tl: Array, length_s: float, windows: Array) -> void:
	ci.draw_rect(rect, Color(0.04, 0.04, 0.06, 0.92))
	var mid := rect.position.y + rect.size.y * 0.45
	var half := rect.size.y * 0.4
	var maxw := float((windows[windows.size() - 1] as Array)[0])
	var band_cols := [Color(1.0, 0.85, 0.3, 0.13), Color(0.5, 1.0, 0.5, 0.08), Color(0.8, 0.8, 0.8, 0.05)]
	for i in range(windows.size() - 1, -1, -1):
		var w := float((windows[i] as Array)[0]) / maxw * half
		ci.draw_rect(Rect2(rect.position.x, mid - w, rect.size.x, w * 2.0), band_cols[mini(i, band_cols.size() - 1)])
	ci.draw_line(Vector2(rect.position.x, mid), Vector2(rect.end.x, mid), Color(1, 1, 1, 0.35), 1.0)
	var font := ThemeDB.fallback_font
	ci.draw_string(font, rect.position + Vector2(6, 14), "EARLY", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 1, 1, 0.5))
	ci.draw_string(font, Vector2(rect.position.x + 6, mid + half - 2), "LATE", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 1, 1, 0.5))
	if tl.is_empty() or length_s <= 0.0:
		return
	var early := 0
	var late := 0
	var sum := 0.0
	var n := 0
	for e: Array in tl:
		var x := rect.position.x + clampf(float(e[0]) / length_s, 0.0, 1.0) * rect.size.x
		var off := float(e[1])
		if off >= MISS - 0.01:
			ci.draw_line(Vector2(x, rect.end.y - 14), Vector2(x, rect.end.y - 2), Color(1.0, 0.3, 0.3, 0.9), 2.0)
			continue
		var y := mid - clampf(-off / maxw, -1.0, 1.0) * half             # Early (negative offset) = up
		var col := Color(1.0, 0.85, 0.3) if absf(off) <= float((windows[0] as Array)[0]) else (Color(0.5, 1.0, 0.5) if absf(off) <= float((windows[1] as Array)[0]) else Color(0.8, 0.8, 0.8))
		ci.draw_circle(Vector2(x, y), 2.5, col)
		sum += off
		n += 1
		if off < -0.01:
			early += 1
		elif off > 0.01:
			late += 1
	if n > 0:
		var avg_ms := sum / float(n) * 1000.0
		var txt := "AVERAGE %+.0f ms   -   %d early, %d late" % [avg_ms, early, late]
		ci.draw_string(font, Vector2(rect.position.x, rect.end.y + 16), txt, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 13, Color(1, 1, 1, 0.75))
