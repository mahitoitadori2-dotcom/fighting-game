extends RefCounted
## CHART CHECK (Rhythm Maker only, TOOLS tab): reads the whole song and lists what looks WRONG or HARD
## before you test-play it. Each finding has a beat, so the Maker can jump there (and select the bars).
## Three levels:
##   ERROR    the game would play it badly: bars past the end of the song, bars inside a long note on the
##            same lane, two bars on the very same spot, effects with no length / past the end
##   WARNING  playable but probably a mistake: 3-4 bars at once for the Architect, a lane hit faster
##            than a human can (a "jack" under JACK_MIN s), long notes too short to feel like long notes,
##            bars in the first beats before anyone can react, bars that are off the grid
##   NOTE     things to know: long silences for the Architect, one side doing almost everything,
##            the hardest stretch of the song
## It never changes the song: the Maker's own tools (REMOVE DOUBLES, FIX OVERLAPS, QUANTIZE) do the fixing.

const ERROR := 0
const WARNING := 1
const NOTE := 2
const LEVEL_NAMES := ["ERROR", "WARNING", "NOTE"]
const LEVEL_COLS := [Color(1.0, 0.35, 0.35), Color(1.0, 0.8, 0.3), Color(0.6, 0.85, 1.0)]

const JACK_MIN := 0.085                 # Seconds: the same lane twice faster than this is a jack too far
const SHORT_HOLD := 0.25                # Beats: a long note shorter than this reads as a tap
const EARLY_BEATS := 1.0                # Bars before this beat come before anyone is ready
const SILENCE_BEATS := 24.0             # The Architect waiting this long in the middle of a song
const GRID := 1.0 / 48.0                # Finest grid the Maker offers (1/12 and 1/16 both fit 1/48)
const MAX_FINDINGS := 200


## The findings: [{"lvl": ERROR/WARNING/NOTE, "b": beat, "text": what, "notes": [the bars involved]}, ...]
## sorted by level, then beat.
static func run(song: Dictionary) -> Array:
	var out: Array = []
	var notes: Array = song.get("notes", [])
	var length := float(song.get("length", 0.0))
	var spb := 60.0 / maxf(1.0, float(song.get("bpm", 120.0)))
	_bounds(notes, length, out)
	_same_spot(notes, out)
	_inside_holds(notes, out)
	_chords(notes, out)
	_jacks(notes, spb, out)
	_short_holds(notes, out)
	_early(notes, out)
	_off_grid(notes, out)
	_effects(song.get("effects", []), length, out)
	_silences(notes, length, out)
	_balance(notes, out)
	_hardest(song, spb, out)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["lvl"]) != int(b["lvl"]):
			return int(a["lvl"]) < int(b["lvl"])
		return float(a["b"]) < float(b["b"]))
	if out.size() > MAX_FINDINGS:
		out.resize(MAX_FINDINGS)
	return out


static func _add(out: Array, lvl: int, b: float, text: String, involved: Array = []) -> void:
	out.append({"lvl": lvl, "b": b, "text": text, "notes": involved})


static func _who(n: Dictionary) -> String:
	return "Architect" if String(n.get("s", "player")) == "player" else "guards"


# ------------------------------------------------------------ ERRORS
static func _bounds(notes: Array, length: float, out: Array) -> void:
	for n: Dictionary in notes:
		var b := float(n["b"])
		var h := float(n.get("h", 0.0))
		if b < 0.0:
			_add(out, ERROR, b, "A bar before the song starts (beat %.2f)" % b, [n])
		elif length > 0.0 and b >= length:
			_add(out, ERROR, b, "A bar after the song ends (beat %.2f, the song is %.0f beats)" % [b, length], [n])
		elif length > 0.0 and b + h > length + 0.01:
			_add(out, ERROR, b, "A long note runs past the end of the song", [n])


static func _same_spot(notes: Array, out: Array) -> void:
	var seen := {}
	for n: Dictionary in notes:
		var key := "%s:%d:%d" % [String(n.get("s", "player")), int(n["l"]), roundi(float(n["b"]) * 1000.0)]
		if seen.has(key):
			_add(out, ERROR, float(n["b"]), "Two bars on the same spot (%s, lane %d) - REMOVE DOUBLES" % [_who(n), int(n["l"]) + 1], [seen[key], n])
		else:
			seen[key] = n


static func _inside_holds(notes: Array, out: Array) -> void:
	var by_lane := {}
	for n: Dictionary in notes:
		var key := "%s:%d" % [String(n.get("s", "player")), int(n["l"])]
		if not by_lane.has(key):
			by_lane[key] = []
		(by_lane[key] as Array).append(n)
	for key: String in by_lane:
		var lane: Array = by_lane[key]
		lane.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["b"]) < float(b["b"]))
		for i in range(lane.size() - 1):
			var a: Dictionary = lane[i]
			var h := float(a.get("h", 0.0))
			if h <= 0.0:
				continue
			var nxt: Dictionary = lane[i + 1]
			var end := float(a["b"]) + h
			if float(nxt["b"]) < end - 0.001 and float(nxt["b"]) > float(a["b"]) + 0.001:
				_add(out, ERROR, float(nxt["b"]), "A bar inside a long note (%s, lane %d) - FIX OVERLAPS" % [_who(a), int(a["l"]) + 1], [a, nxt])


static func _effects(effects: Array, length: float, out: Array) -> void:
	for e: Dictionary in effects:
		var b := float(e.get("b", 0.0))
		var k := String(e.get("k", ""))
		if length > 0.0 and b >= length:
			_add(out, ERROR, b, "Effect \"%s\" after the song ends" % k)
		if k in ["shake", "zap", "sparks", "dark", "glitch"] and float(e.get("d", 0.0)) <= 0.0:
			_add(out, ERROR, b, "Effect \"%s\" has no length (d = 0): it will not show" % k)
		if k == "text" and String(e.get("t", "")).strip_edges() == "":
			_add(out, WARNING, b, "A TEXT effect with no text")


# ------------------------------------------------------------ WARNINGS
## Bars the Architect has to hit at the same moment.
static func _chords(notes: Array, out: Array) -> void:
	var at := {}
	for n: Dictionary in notes:
		if String(n.get("s", "player")) != "player":
			continue
		var key := roundi(float(n["b"]) * 1000.0)
		if not at.has(key):
			at[key] = []
		(at[key] as Array).append(n)
	for key: int in at:
		var group: Array = at[key]
		if group.size() >= 3:
			_add(out, WARNING, float(key) / 1000.0, "%d bars at once for the Architect (hard on a keyboard, harder on a phone)" % group.size(), group)


## The same lane twice, too fast.
static func _jacks(notes: Array, spb: float, out: Array) -> void:
	var last := {}
	var sorted := notes.duplicate()
	sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["b"]) < float(b["b"]))
	for n: Dictionary in sorted:
		if String(n.get("s", "player")) != "player":
			continue
		var l := int(n["l"])
		if last.has(l):
			var p: Dictionary = last[l]
			var gap := (float(n["b"]) - (float(p["b"]) + float(p.get("h", 0.0)))) * spb
			if gap > 0.001 and gap < JACK_MIN:                    # (0 = a double: an ERROR already)
				_add(out, WARNING, float(n["b"]), "Lane %d twice in %.0f ms (a jack too fast to hit)" % [l + 1, gap * 1000.0], [p, n])
		last[l] = n


static func _short_holds(notes: Array, out: Array) -> void:
	for n: Dictionary in notes:
		var h := float(n.get("h", 0.0))
		if h > 0.0 and h < SHORT_HOLD:
			_add(out, WARNING, float(n["b"]), "A long note only %.2f beats long (it plays like a tap)" % h, [n])


static func _early(notes: Array, out: Array) -> void:
	var early := []
	for n: Dictionary in notes:
		if String(n.get("s", "player")) == "player" and float(n["b"]) >= 0.0 and float(n["b"]) < EARLY_BEATS:
			early.append(n)
	if not early.is_empty():
		_add(out, WARNING, 0.0, "%d Architect bar(s) in the first beat: nobody is ready yet" % early.size(), early)


static func _off_grid(notes: Array, out: Array) -> void:
	var off := []
	for n: Dictionary in notes:
		var b := float(n["b"])
		if absf(b - snappedf(b, GRID)) > 0.004:
			off.append(n)
	if not off.is_empty():
		_add(out, WARNING, float((off[0] as Dictionary)["b"]), "%d bar(s) off the grid (select them and QUANTIZE)" % off.size(), off)


# ------------------------------------------------------------ NOTES
static func _silences(notes: Array, length: float, out: Array) -> void:
	var beats := PackedFloat32Array()
	for n: Dictionary in notes:
		if String(n.get("s", "player")) == "player":
			beats.append(float(n["b"]) + float(n.get("h", 0.0)))
	if beats.size() < 2:
		return
	beats.sort()
	for i in range(1, beats.size()):
		var gap := beats[i] - beats[i - 1]
		if gap >= SILENCE_BEATS:
			_add(out, NOTE, beats[i - 1], "The Architect waits %.0f beats (beats %.0f-%.0f)" % [gap, beats[i - 1], beats[i]])
	if length > 0.0 and length - beats[beats.size() - 1] >= SILENCE_BEATS:
		_add(out, NOTE, beats[beats.size() - 1], "Nothing for the Architect in the last %.0f beats" % (length - beats[beats.size() - 1]))


static func _balance(notes: Array, out: Array) -> void:
	var g := 0
	var p := 0
	for n: Dictionary in notes:
		if String(n.get("s", "player")) == "player":
			p += 1
		else:
			g += 1
	if g + p < 20:
		return
	var k := float(p) / float(g + p)
	if k > 0.8:
		_add(out, NOTE, 0.0, "The Architect has %d%% of the bars: the guards barely sing" % roundi(k * 100.0))
	elif k < 0.2:
		_add(out, NOTE, 0.0, "The guards have %d%% of the bars: the Architect barely plays" % roundi((1.0 - k) * 100.0))


## The hardest 8 beats of the Architect's part (where to test first).
static func _hardest(song: Dictionary, spb: float, out: Array) -> void:
	var beats := PackedFloat32Array()
	for n: Dictionary in song.get("notes", []):
		if String(n.get("s", "player")) == "player":
			beats.append(float(n["b"]))
	if beats.size() < 16:
		return
	beats.sort()
	var best := 0
	var at := 0.0
	var j := 0
	for i in beats.size():
		while beats[i] - beats[j] >= 8.0:
			j += 1
		if i - j + 1 > best:
			best = i - j + 1
			at = beats[j]
	_add(out, NOTE, at, "The hardest stretch: %d bars in 8 beats from beat %.0f (%.1f per second)" % [best, at, float(best) / (8.0 * spb)])


## One line per level ("2 ERRORS   5 WARNINGS   3 NOTES") for the Maker's status line.
static func summary(findings: Array) -> String:
	var c := [0, 0, 0]
	for f: Dictionary in findings:
		c[int(f["lvl"])] = int(c[int(f["lvl"])]) + 1
	if int(c[0]) + int(c[1]) == 0:
		return "CHART CHECK: no problems found (%d notes)" % int(c[2])
	return "CHART CHECK: %d error%s, %d warning%s, %d note%s" % [c[0], "" if int(c[0]) == 1 else "s", c[1], "" if int(c[1]) == 1 else "s", c[2], "" if int(c[2]) == 1 else "s"]
