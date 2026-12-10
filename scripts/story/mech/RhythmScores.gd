class_name RhythmScores
extends RefCounted
## TORTURE SONGS (Extras): the best result of every torture song played in FREE PLAY, and the RANKS.
## Saved in user://rhythm_scores.cfg, one section per song id, one key set per mode:
##   normal  - the song as charted, at full speed (only these count for the S-rank achievements)
##   easy    - EASY: the Architect's fastest runs thinned out (RhythmChart.easy_version)
## A slower PRACTICE speed is never saved (you can't set a record at 0.75x).
##
## Rank (from the accuracy, like the result screen):  S  95%+   A  90%+   B  80%+   C  70%+   D  below
## FC (a FULL COMBO) = no misses at all; it shows next to the rank.
## HISTORY: the last HISTORY_MAX free-play runs of any song (date, song, mode, score, accuracy, rank).
## GHOST: the best run also keeps how every note was hit ({note key: ms}), for WATCH YOUR BEST.
## MEDLEY: every open song back to back; its best total is kept under the id "medley" (same modes).

const SAVE_PATH := "user://rhythm_scores.cfg"
const FxScr := preload("res://scripts/rhythm/RhythmFx.gd")
const MODES := ["normal", "easy"]
const RANKS := [[95.0, "S"], [90.0, "A"], [80.0, "B"], [70.0, "C"], [0.0, "D"]]
const RANK_COLS := {"S": Color(1.0, 0.85, 0.25), "A": Color(0.45, 1.0, 0.55), "B": Color(0.45, 0.8, 1.0),
	"C": Color(0.85, 0.7, 1.0), "D": Color(0.85, 0.5, 0.45), "-": Color(0.5, 0.5, 0.55)}
## The six songs in story order: [song id, level]
const SONGS := [["chair_1", 159], ["chair_2", 160], ["cross_1", 161], ["rip_1", 162], ["rip_2", 163], ["rip_3", 164]]

const HISTORY_MAX := 12
static var _data := {}                 # id -> mode -> {score, accuracy, misses, max_combo, rank, fc, plays}
static var _loaded := false


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	_data = {}
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	for id: String in cfg.get_sections():
		var per := {}
		for mode: String in MODES:
			var v: Variant = cfg.get_value(id, mode, null)
			if v is Dictionary or (id == "history" and v is Array):
				per[mode] = v
		_data[id] = per


static func _save() -> void:
	var cfg := ConfigFile.new()
	for id: String in _data:
		for mode: String in (_data[id] as Dictionary):
			cfg.set_value(id, mode, _data[id][mode])
	cfg.save(SAVE_PATH)


## The letter for an accuracy (0-100).
static func rank_of(accuracy: float) -> String:
	for r: Array in RANKS:
		if accuracy >= float(r[0]):
			return String(r[1])
	return "D"


static func rank_color(rank: String) -> Color:
	return RANK_COLS.get(rank, RANK_COLS["-"])


## The best saved result of a song in a mode ({} = never finished).
static func best(id: String, mode: String = "normal") -> Dictionary:
	_load()
	return ((_data.get(id, {}) as Dictionary).get(mode, {}) as Dictionary)


## How many times a song was finished in a mode.
static func plays(id: String, mode: String = "normal") -> int:
	return int(best(id, mode).get("plays", 0))


## A finished free-play run: keeps the best (by score) and counts the play. Returns true on a NEW BEST.
static func record(id: String, mode: String, r: Dictionary) -> bool:
	_load()
	if not MODES.has(mode):
		return false
	var acc := float(r.get("accuracy", 0.0))
	var run := {"score": int(r.get("score", 0)), "accuracy": snappedf(acc, 0.01), "misses": int(r.get("misses", 0)),
		"max_combo": int(r.get("max_combo", 0)), "rank": rank_of(acc), "fc": int(r.get("misses", 0)) == 0 and int(r.get("hits", 0)) > 0}
	_add_history(id, mode, run)
	var per: Dictionary = _data.get(id, {})
	var old: Dictionary = per.get(mode, {})
	var n := int(old.get("plays", 0)) + 1
	var better := old.is_empty() or int(run["score"]) > int(old.get("score", -1))
	if better:
		run["plays"] = n
		var tl: Array = r.get("timeline", [])
		if not tl.is_empty():
			run["ghost"] = FxScr.ghost_of(tl)
		per[mode] = run
	else:
		old["plays"] = n
		if bool(run["fc"]):                              # A full combo is never lost, even on a lower score
			old["fc"] = true
		per[mode] = old
	_data[id] = per
	_save()
	return better


## The level of a song (0 = not one of the six).
static func level_of(id: String) -> int:
	for s: Array in SONGS:
		if String(s[0]) == id:
			return int(s[1])
	return 0


## Free play opens a song once its story level is beaten.
static func unlocked(id: String) -> bool:
	var lv := level_of(id)
	return lv > 0 and StoryProgress.unlocked_level > lv


## Every song with rank S (normal mode)?
static func all_s() -> bool:
	for s: Array in SONGS:
		if String(best(String(s[0]), "normal").get("rank", "-")) != "S":
			return false
	return true


## Every song with a full combo (normal mode)?
static func all_fc() -> bool:
	for s: Array in SONGS:
		if not bool(best(String(s[0]), "normal").get("fc", false)):
			return false
	return true


## The sum of the best normal scores (shown on the TORTURE SONGS tab).
## The best run's score at song time `t` (s) - for the "pace" on screen. `notes` = the stage's notes.
static func ghost_score_at(g: Dictionary, notes: Array, t: float, windows: Array) -> int:
	var sc := 0
	for n: Dictionary in notes:
		if String(n["s"]) != "player" or float(n["t"]) > t:
			continue
		var off := int(g.get("%d:%d" % [roundi(float(n["t"]) * 1000.0), int(n.get("sl", n["l"]))], FxScr.MISS_MS))
		if off >= FxScr.MISS_MS:
			continue
		for w: Array in windows:
			if absf(float(off) / 1000.0) <= float(w[0]):
				sc += int(w[2])
				break
	return sc


static func total_score() -> int:
	var t := 0
	for s: Array in SONGS:
		t += int(best(String(s[0]), "normal").get("score", 0))
	return t


static func _add_history(id: String, mode: String, run: Dictionary) -> void:
	if not _data.has("history"):
		_data["history"] = {}
	var h: Array = (_data["history"] as Dictionary).get("normal", [])
	h.push_front({"id": id, "mode": mode, "score": int(run["score"]), "accuracy": float(run["accuracy"]), "rank": String(run["rank"]),
		"fc": bool(run["fc"]), "date": Time.get_date_string_from_system()})
	if h.size() > HISTORY_MAX:
		h.resize(HISTORY_MAX)
	_data["history"]["normal"] = h


## The last runs, newest first.
static func history() -> Array:
	_load()
	return ((_data.get("history", {}) as Dictionary).get("normal", []) as Array).duplicate()


## The best run's ghost ({} if none was kept: runs saved before ghosts existed).
static func ghost(id: String, mode: String = "normal") -> Dictionary:
	return best(id, mode).get("ghost", {})


## A finished MEDLEY: keeps the best total. Returns true for a new best.
static func record_medley(mode: String, total: int, songs: int, misses: int) -> bool:
	_load()
	if not _data.has("medley"):
		_data["medley"] = {}
	var old: Dictionary = (_data["medley"] as Dictionary).get(mode, {})
	@warning_ignore("shadowed_variable")
	var plays := int(old.get("plays", 0)) + 1
	var better := old.is_empty() or total > int(old.get("score", 0))
	var keep := {"score": total, "songs": songs, "misses": misses, "plays": plays} if better else old.duplicate()
	keep["plays"] = plays
	_data["medley"][mode] = keep
	_save()
	return better


## Forget everything (the Red Console / tests).
static func reset() -> void:
	_data = {}
	_loaded = true
	_save()
