class_name MusicLog
extends RefCounted
## MUSIC ROOM (Extras): which tracks you have HEARD in the game. A track opens in the Music Room the
## first time it plays anywhere (SoundManager.play_music, or a torture song's own music), so nothing is
## spoiled before you get there. Saved in user://music_heard.cfg.
##
## Also: how many different tracks you listened to IN the Music Room (an achievement), and nice names.

const SAVE_PATH := "user://music_heard.cfg"
## Tracks never listed (silence / test files).
const HIDDEN := ["", "none", "silence"]
## The groups the Music Room shows, in this order: [prefix, title]
const GROUPS := [["menu", "MENUS"], ["fight", "VERSUS"], ["story_", "STORY"], ["boss", "BOSSES"], ["rhythm_", "TORTURE SONGS"],
	["madness", "MADNESS"]]
## Names that read better than the file name.
const NAMES := {"menu": "Main Menu", "fight": "Versus", "boss": "Boss (classic)", "madness_level": "Madness",
	"rhythm_chair_1": "The Electric Chair", "rhythm_chair_2": "The Electric Chair II", "rhythm_cross_1": "The Cross",
	"rhythm_rip_1": "The Ripping Machine", "rhythm_rip_2": "The Ripping Machine II", "rhythm_rip_3": "Breath of Death",
	"story_freedom_alert": "The Need For Freedom (hunted)", "story_freedom": "The Need For Freedom",
	"story_demiland_night": "DemiLand (night)", "boss_xx0xn": "XX0XN",
	"story_belly_figures": "The Sewers' End", "story_belly_stomach": "The Stomach", "boss_the_sense": "The Sense",
	"story_belly_escape": "Seventy Seconds", "story_belly_fire": "By the Fire", "story_belly_guards": "Havoc in the Storm",
	"boss_jj_spar": "The Spar"}

static var _heard := {}
static var _listened := {}            # Played from the Music Room itself
static var _favs := {}                # Starred in the Music Room (FAVOURITES)
static var _plays := {}               # How many times each track was started in the Music Room
static var _loaded := false
static var _dirty := false


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	for k: String in (cfg.get_value("music", "heard", []) as Array):
		_heard[k] = true
	for k: String in (cfg.get_value("music", "listened", []) as Array):
		_listened[k] = true
	for k: String in (cfg.get_value("music", "favs", []) as Array):
		_favs[k] = true
	var pl: Variant = cfg.get_value("music", "plays", {})
	if pl is Dictionary:
		_plays = pl


static func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("music", "heard", _heard.keys())
	cfg.set_value("music", "listened", _listened.keys())
	cfg.set_value("music", "favs", _favs.keys())
	cfg.set_value("music", "plays", _plays)
	cfg.save(SAVE_PATH)
	_dirty = false


## How many times a track was played in the Music Room.
static func plays(track: String) -> int:
	_load()
	return int(_plays.get(track, 0))


## The track played most in the Music Room ("" = none yet).
static func most_played() -> String:
	_load()
	var best := ""
	var n := 0
	for k: String in _plays:
		if int(_plays[k]) > n:
			n = int(_plays[k])
			best = k
	return best


## FAVOURITES: star / unstar a track (Music Room). Returns the new state.
static func toggle_fav(track: String) -> bool:
	_load()
	if _favs.has(track):
		_favs.erase(track)
	else:
		_favs[track] = true
	_save()
	return _favs.has(track)


static func is_fav(track: String) -> bool:
	_load()
	return _favs.has(track)


## The starred tracks you have heard, in the Music Room's order.
static func favourites() -> Array[String]:
	_load()
	var out: Array[String] = []
	for g: Array in grouped():
		@warning_ignore("shadowed_variable_base_class")
		for tr: String in (g[1] as Array):
			if _favs.has(tr) and _heard.has(tr):
				out.append(tr)
	return out


## A track started playing somewhere in the game.
static func heard(track: String) -> void:
	if HIDDEN.has(track):
		return
	_load()
	if _heard.has(track):
		return
	_heard[track] = true
	_save()


static func was_heard(track: String) -> bool:
	_load()
	return _heard.has(track)


## A track played from the Music Room (counts for "Music Lover").
static func listened(track: String) -> int:
	_load()
	_plays[track] = int(_plays.get(track, 0)) + 1
	_save()
	if not _listened.has(track):
		_listened[track] = true
		_save()
	return _listened.size()


static func listened_count() -> int:
	_load()
	return _listened.size()


## Every music file of the game (by name, without the extension), sorted.
static func all_tracks() -> PackedStringArray:
	var out := {}
	var d := DirAccess.open(SoundManager.MUSIC_DIR)
	if d == null:
		return PackedStringArray()
	for f: String in d.get_files():
		var f2 := f.trim_suffix(".import").trim_suffix(".remap")
		var ext := f2.get_extension()
		if not SoundManager.MUSIC_EXTS.has(ext):
			continue
		var nm := f2.get_basename()
		if not HIDDEN.has(nm):
			out[nm] = true
	var arr := PackedStringArray(out.keys())
	arr.sort()
	return arr


## The group title a track belongs to.
static func group_of(track: String) -> String:
	for g: Array in GROUPS:
		var p := String(g[0])
		if track == p or track.begins_with(p):
			return String(g[1])
	return "OTHER"


## A readable name: "story_true_hunt" -> "True Hunt", "boss_forge_father" -> "Forge Father".
static func pretty(track: String) -> String:
	if NAMES.has(track):
		return String(NAMES[track])
	var t := track
	for p: String in ["story_", "boss_", "rhythm_"]:
		if t.begins_with(p):
			t = t.substr(p.length())
			break
	var words := t.split("_", false)
	var out := PackedStringArray()
	for w: String in words:
		out.append(w.capitalize())
	return " ".join(out)


## Tracks per group, in GROUPS order: [[title, [tracks...]], ...]
static func grouped() -> Array:
	var by := {}
	@warning_ignore("shadowed_variable_base_class")
	for tr: String in all_tracks():
		var g := group_of(tr)
		if not by.has(g):
			by[g] = []
		(by[g] as Array).append(tr)
	var out := []
	for g: Array in GROUPS:
		if by.has(String(g[1])):
			out.append([String(g[1]), by[String(g[1])]])
	if by.has("OTHER"):
		out.append(["OTHER", by["OTHER"]])
	return out


## How many tracks are open / how many exist.
static func progress() -> Vector2i:
	var all := all_tracks()
	var n := 0
	@warning_ignore("shadowed_variable_base_class")
	for tr: String in all:
		if was_heard(tr):
			n += 1
	return Vector2i(n, all.size())
