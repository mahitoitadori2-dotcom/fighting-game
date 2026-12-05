extends RefCounted
## RHYTHM SONGS (the torture levels: Friday Night Funkin' style, "bars" instead of arrows).
## SHARED with the separate RHYTHM MAKER program (tools/rhythm_maker/ - it is its own Godot project and
## is never part of the game): the maker loads this folder (scripts/rhythm/) by its file path, so the
## format, the blips and the art are the SAME in both. No class_name, no autoloads in this folder.
##
## A song = one JSON file in data/rhythm/<id>.json:
##   id, title, stage ("chair" / "cross" / "rip"), bpm, offset (seconds before beat 0), length (beats),
##   speed (scroll speed), music ("" or a res:// path), health_gain / health_loss,
##   notes:   [{"b": beat, "l": lane 0-3, "s": "guard" / "player", "h": hold length in beats (0 = tap)}]
##   effects: [{"b": beat, "k": kind, "d": length in beats, "v": strength 0-1, "c": "#rrggbb", "t": text}]
##   blips:   {"guard": [4 sounds], "player": [4 sounds]}   (RhythmSynth parameters, one per lane)
## The guards play their notes perfectly (FNF opponent); you play yours. Health bar: tug of war.

const LANES := 4
const SIDES := ["guard", "player"]
const STAGES := ["chair", "cross", "rip"]
const STAGE_NAMES := {"chair": "THE ELECTRIC CHAIR", "cross": "THE CROSS", "rip": "THE RIPPING MACHINE"}
const LANE_NAMES := ["LEFT", "DOWN", "UP", "RIGHT"]
## Each lane's note has its own SHAPE (the "bars"): triangle, square, diamond, circle.
const LANE_SHAPES := ["triangle", "square", "diamond", "circle"]
const LANE_COLS := [Color(0.76, 0.32, 1.0), Color(0.2, 0.85, 1.0), Color(0.3, 1.0, 0.45), Color(1.0, 0.28, 0.32)]
## On-screen effects (the maker's effect column). v = strength, d = length (beats).
const EFFECTS := {
	"flash": "Screen flash (colour c)",
	"shake": "Screen shake",
	"zoom": "Camera bump / zoom in",
	"zap": "Electric bolts over the screen",
	"sparks": "Sparks burst from the torture machine",
	"dark": "Lights go down (v = how dark)",
	"focus_guard": "Camera moves to the guard",
	"focus_player": "Camera moves to the Architect",
	"focus_both": "Camera back to both",
	"text": "Big text on screen (t)",
	"speed": "Scroll speed becomes v x 2",
	"hurt": "The Architect flinches (torture hits)",
	"glitch": "The Flu: the screen tears, splits and drops out (v = how hard)",
}
const GAME_DIR := "res://data/rhythm"


## SINGING VOICES (RhythmSynth "sing"), shaped on measurements of FNF singers (syllables per note, vowels,
## pitch contour, consonant noise; tools/rhythm_maker/voice_shape.py). Each: the common settings + one per lane.
const VOICES := {
	"Architect - White-like voice (chair, cross)": {
		"common": {"wave": "sing", "syl": 2, "len": 0.15, "shift": 1.15, "buzz": 0.3, "growl": 0.0, "noise": 0.05, "scoop": 1.0,
			"glide": 0.0, "vib": 0.05, "vib_rate": 6.0, "crush": 0.12, "dark": 0.0, "glitch": 0.0, "vol": 0.6},
		"lanes": [{"note": 16.0, "vowels": "eh-eh", "cons": "b-d", "melody": "0 0"}, {"note": 18.0, "vowels": "eh-i", "cons": "d-b", "melody": "0 0"},
			{"note": 19.0, "vowels": "e-i", "cons": "b-b", "melody": "0 0"}, {"note": 17.0, "vowels": "eh-e", "cons": "d-d", "melody": "0 -1"}]},
	"Architect - Hellclown-like voice (rip 1, 2)": {
		"common": {"wave": "sing", "syl": 1, "len": 0.24, "shift": 0.78, "buzz": 0.0, "growl": 0.85, "noise": 0.3, "scoop": 2.5,
			"glide": 0.0, "vib": 0.25, "vib_rate": 7.0, "crush": 0.3, "dark": 0.2, "glitch": 0.0, "vol": 0.65},
		"lanes": [{"note": -7.0, "vowels": "a-o", "cons": "h", "melody": "0"}, {"note": -5.0, "vowels": "o-u", "cons": "g", "melody": "0"},
			{"note": -2.0, "vowels": "a-ae", "cons": "h", "melody": "0"}, {"note": -9.0, "vowels": "uh-a", "cons": "k", "melody": "0"}]},
	"Architect - Black-like voice, the Flu (rip 3)": {
		"common": {"wave": "sing", "syl": 1, "len": 0.16, "shift": 0.85, "buzz": 0.15, "growl": 0.9, "noise": 0.25, "scoop": 1.0,
			"glide": 0.0, "vib": 0.2, "vib_rate": 6.0, "crush": 0.35, "dark": 0.1, "glitch": 0.35, "vol": 0.7},
		"lanes": [{"note": 4.0, "vowels": "ee", "cons": "t", "melody": "0"}, {"note": 4.0, "vowels": "eh-ee", "cons": "d", "glide": 3.5, "melody": "0"},
			{"note": 4.0, "vowels": "ee-i", "cons": "k", "glide": 3.0, "melody": "0"}, {"note": 4.0, "vowels": "ae-ee", "cons": "h", "melody": "0"}]},
	"Guards - Tankman-like voice": {
		"common": {"wave": "sing", "syl": 1, "len": 0.16, "shift": 0.88, "buzz": 0.0, "growl": 0.3, "noise": 0.05, "scoop": 1.0,
			"glide": 0.0, "vib": 0.1, "vib_rate": 5.5, "crush": 0.05, "dark": 0.15, "glitch": 0.0, "vol": 0.7},
		"lanes": [{"note": 0.0, "vowels": "eh", "cons": "", "glide": -2.0, "melody": "0"}, {"note": 2.0, "vowels": "ae-eh", "cons": "", "melody": "0"},
			{"note": 5.0, "vowels": "a-eh", "cons": "", "glide": 4.0, "melody": "0"}, {"note": 3.0, "vowels": "uh-eh", "cons": "", "melody": "0"}]},
}


static func voice_blip(name: String, lane: int) -> Dictionary:
	var v: Dictionary = VOICES[name]
	var d: Dictionary = (v["common"] as Dictionary).duplicate()
	d.merge((v["lanes"] as Array)[lane], true)
	return d


static func default_blip(side: String, lane: int) -> Dictionary:
	# Singing voices (FNF style): the Architect = the White-like voice, the Storm Guards = the Tankman-like one
	if side == "player":
		return voice_blip("Architect - White-like voice (chair, cross)", lane)
	return voice_blip("Guards - Tankman-like voice", lane)


static func default_song(id: String, stage: String = "chair") -> Dictionary:
	var bl := {"guard": [], "player": []}
	for s: String in SIDES:
		for l in LANES:
			(bl[s] as Array).append(default_blip(s, l))
	return {"id": id, "title": id.to_upper().replace("_", " "), "stage": stage, "bpm": 120.0, "offset": 0.0, "length": 64.0,
		"speed": 1.0, "music": "", "health_gain": 0.023, "health_loss": 0.06, "notes": [], "effects": [], "blips": bl}


## Fills in anything a song file is missing (older files keep working).
static func normalize(s: Dictionary) -> Dictionary:
	var d := default_song(String(s.get("id", "song")), String(s.get("stage", "chair")))
	for k: String in d:
		if not s.has(k):
			s[k] = d[k]
	for side: String in SIDES:
		var arr: Array = (s["blips"] as Dictionary).get(side, [])
		while arr.size() < LANES:
			arr.append(default_blip(side, arr.size()))
		for l in LANES:
			var bd := default_blip(side, l)
			for k: String in bd:
				if not (arr[l] as Dictionary).has(k):
					arr[l][k] = bd[k]
		s["blips"][side] = arr
	for n: Dictionary in s["notes"]:
		if not n.has("h"):
			n["h"] = 0.0
		if not n.has("s"):
			n["s"] = "player"
	sort(s)
	return s


static func sort(s: Dictionary) -> void:
	(s["notes"] as Array).sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["b"]) < float(b["b"]))
	(s["effects"] as Array).sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["b"]) < float(b["b"]))


static func load_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var txt := FileAccess.get_file_as_string(path)
	var data: Variant = JSON.parse_string(txt)
	if not (data is Dictionary):
		return {}
	return normalize(data as Dictionary)


static func save_file(path: String, s: Dictionary) -> Error:
	sort(s)
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(JSON.stringify(s, "\t"))
	f.close()
	return OK


## The game: a song by id (data/rhythm/<id>.json).
static func load_song(id: String) -> Dictionary:
	return load_file(GAME_DIR.path_join(id + ".json"))


static func sec_per_beat(s: Dictionary) -> float:
	return 60.0 / maxf(1.0, float(s["bpm"]))


static func beat_to_sec(s: Dictionary, b: float) -> float:
	return float(s["offset"]) + b * sec_per_beat(s)


static func sec_to_beat(s: Dictionary, t: float) -> float:
	return (t - float(s["offset"])) / sec_per_beat(s)


## The outline points of a lane's shape around `c` (r = half its size).
## NOTE SKIN (the player's setting; the Maker keeps "shapes"): "shapes" = the lane's own shape (above),
## "arrows" = an arrow pointing the lane's way (LEFT DOWN UP RIGHT).
static var skin := "shapes"
const ARROW_TURN := [-PI * 0.5, PI, 0.0, PI * 0.5]


static func shape_points(lane: int, c: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	if skin == "arrows":
		var base := [Vector2(0, -1.1), Vector2(1.0, -0.05), Vector2(0.42, -0.05), Vector2(0.42, 1.0), Vector2(-0.42, 1.0), Vector2(-0.42, -0.05), Vector2(-1.0, -0.05)]
		for p: Vector2 in base:
			pts.append(c + p.rotated(float(ARROW_TURN[clampi(lane, 0, 3)])) * r)
		return pts
	match LANE_SHAPES[clampi(lane, 0, 3)]:
		"triangle":
			for i in 3:
				pts.append(c + Vector2.from_angle(-PI * 0.5 + TAU * float(i) / 3.0) * r * 1.15 + Vector2(0, r * 0.12))
		"square":
			r *= 0.86
			pts = PackedVector2Array([c + Vector2(-r, -r), c + Vector2(r, -r), c + Vector2(r, r), c + Vector2(-r, r)])
		"diamond":
			pts = PackedVector2Array([c + Vector2(0, -r * 1.1), c + Vector2(r, 0), c + Vector2(0, r * 1.1), c + Vector2(-r, 0)])
		_:
			for i in 24:
				pts.append(c + Vector2.from_angle(TAU * float(i) / 24.0) * r)
	return pts


## Draws a lane's shape: black edge, fill, a light shine (alpha a). fill_a < 1 = a hollow receiver.
static func draw_shape(ci: CanvasItem, lane: int, c: Vector2, r: float, col: Color, a: float = 1.0, fill_a: float = 1.0) -> void:
	var outer := shape_points(lane, c, r + 4.0)
	var inner := shape_points(lane, c, r)
	ci.draw_colored_polygon(outer, Color(0, 0, 0, a))
	ci.draw_colored_polygon(inner, Color(col.r, col.g, col.b, a * fill_a))
	var ring := PackedVector2Array(inner)
	ring.append(inner[0])
	ci.draw_polyline(ring, Color(col.lightened(0.35).r, col.lightened(0.35).g, col.lightened(0.35).b, a), 2.5, true)
	if fill_a >= 1.0:
		ci.draw_colored_polygon(shape_points(lane, c + Vector2(-r * 0.18, -r * 0.2), r * 0.38), Color(1, 1, 1, 0.3 * a))


static func color_of(hex: String, fallback: Color = Color.WHITE) -> Color:
	if hex == "" or not Color.html_is_valid(hex):
		return fallback
	return Color.html(hex)


## EASY (free play): the same song with the Architect's fastest runs thinned out. Your notes closer
## than `gap` beats to the last one you KEEP are dropped (holds always stay, chords keep one note).
## The guards' part is untouched (they sing the song as written). Also: health drains slower and fills faster.
static func easy_version(s: Dictionary, gap: float = 0.5) -> Dictionary:
	var out := s.duplicate(true)
	var keep: Array = []
	var last_b := -1e9
	var notes: Array = (out["notes"] as Array).duplicate()
	notes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["b"]) < float(b["b"]))
	for n: Dictionary in notes:
		if String(n.get("s", "player")) != "player":
			keep.append(n)
			continue
		var b := float(n["b"])
		var hold := float(n.get("h", 0.0)) > 0.0
		if b - last_b < 0.001:
			continue                                             # A chord: one note of it is enough
		if not hold and b - last_b < gap - 0.001:
			continue
		keep.append(n)
		last_b = b + (float(n.get("h", 0.0)) if hold else 0.0)
	out["notes"] = keep
	out["health_loss"] = float(s.get("health_loss", 0.06)) * 0.6
	out["health_gain"] = float(s.get("health_gain", 0.023)) * 1.4
	return out


## How many of the Architect's notes a song has (shown in free play).
static func player_notes(s: Dictionary) -> int:
	var n := 0
	for e: Dictionary in s.get("notes", []):
		if String(e.get("s", "player")) == "player":
			n += 1
	return n


## The song's length in seconds (from its "length" in beats).
## A rough difficulty from 1 to 10 for the Architect's part (shown in Extras > TORTURE SONGS): how many
## of his bars come per second on average and in the busiest 8 beats, and how often two come at once.
static func difficulty_of(s: Dictionary) -> float:
	var beats := PackedFloat32Array()
	var at := {}
	for n: Dictionary in s.get("notes", []):
		if String(n.get("s", "player")) == "player":
			beats.append(float(n["b"]))
			var k := roundi(float(n["b"]) * 1000.0)
			at[k] = int(at.get(k, 0)) + 1
	if beats.size() < 2:
		return 1.0
	beats.sort()
	var spb := sec_per_beat(s)
	var secs := maxf(1.0, (beats[beats.size() - 1] - beats[0]) * spb)
	var avg := float(beats.size()) / secs
	var peak := 0
	var j := 0
	for i in beats.size():
		while beats[i] - beats[j] >= 8.0:
			j += 1
		peak = maxi(peak, i - j + 1)
	var peak_nps := float(peak) / (8.0 * spb)
	var chords := 0
	for k: int in at:
		if int(at[k]) > 1:
			chords += 1
	var d := avg * 0.9 + peak_nps * 0.55 + float(chords) * 0.02 + float(beats.size()) * 0.004
	return clampf(snappedf(d, 0.1), 1.0, 10.0)


static func length_sec(s: Dictionary) -> float:
	return beat_to_sec(s, float(s.get("length", 0.0))) - float(s.get("offset", 0.0))
