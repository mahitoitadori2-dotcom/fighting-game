class_name PlayRecords
extends RefCounted
## PLAY RECORDS: the small lifetime numbers shown on Extras > RECORDS - how long you have played, how
## many times you came back, your longest sitting, your Versus wins and Story clears, and when you first
## started. Saved in user://records.cfg (separate from the story save, so nothing here can break it).
##
## The clock: SoundManager (always loaded) calls tick() every TICK seconds with a Timer that keeps going
## while the game is paused - but a window in the background does not count (no focus = no tick), and
## neither do CPU test runs (StoryManager.autoplay). It saves at most every SAVE_EVERY seconds of play,
## so a crash loses a minute at most.

const SAVE := "user://records.cfg"
const TICK := 15.0
const SAVE_EVERY := 60.0

static var _data := {}
static var _loaded := false
static var _session := 0.0               # Seconds played since the game started
static var _unsaved := 0.0
static var _counted_session := false


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	var cfg := ConfigFile.new()
	if cfg.load(SAVE) == OK:
		for k: String in cfg.get_section_keys("records") if cfg.has_section("records") else PackedStringArray():
			_data[k] = cfg.get_value("records", k)
	if not _data.has("first_played"):
		_data["first_played"] = int(Time.get_unix_time_from_system())


static func _save() -> void:
	if WebSaves.restoring:                                       # (A save copy is being loaded: hands off)
		return
	var cfg := ConfigFile.new()
	for k: String in _data:
		cfg.set_value("records", k, _data[k])
	cfg.save(SAVE)
	_unsaved = 0.0


## `secs` of play went by (called by SoundManager's timer). `focused` = the window has the focus.
static func tick(secs: float, focused: bool) -> void:
	if not focused or StoryManager.autoplay:
		return
	_load()
	if not _counted_session:
		_counted_session = true
		_data["sessions"] = int(_data.get("sessions", 0)) + 1
	var today := Time.get_date_string_from_system()
	if String(_data.get("last_day", "")) != today:                   # A new day you played on
		_data["last_day"] = today
		_data["days"] = int(_data.get("days", 0)) + 1
	_session += secs
	_data["play_time"] = float(_data.get("play_time", 0.0)) + secs
	_data["longest_session"] = maxf(float(_data.get("longest_session", 0.0)), _session)
	_unsaved += secs
	if _unsaved >= SAVE_EVERY:
		_save()
		_check_achievements()                                       # (once a minute is plenty)


## +1 on a counter ("versus_wins", "versus_matches", "story_clears", "boss_kills", ...).
static func add(key: String, n: int = 1) -> void:
	if StoryManager.autoplay:
		return
	_load()
	_data[key] = int(_data.get(key, 0)) + n
	_save()
	_check_achievements()


## Keeps the highest value ever seen ("rhythm_best_combo", ...).
static func keep_max(key: String, v: int) -> void:
	if StoryManager.autoplay:
		return
	_load()
	if v > int(_data.get(key, 0)):
		_data[key] = v
		_save()


## Adds `id` to the list `key` (once). Returns how many different ids the list holds.
static func add_to_set(key: String, id: String) -> int:
	_load()
	var arr: Array = _data.get(key, []) if _data.get(key, []) is Array else []
	if not arr.has(id) and not StoryManager.autoplay:
		arr.append(id)
		_data[key] = arr
		_save()
	return arr.size()


static func get_int(key: String) -> int:
	_load()
	return int(_data.get(key, 0))


static func play_time() -> float:
	_load()
	return float(_data.get("play_time", 0.0))


static func longest_session() -> float:
	_load()
	return float(_data.get("longest_session", 0.0))


static func session_time() -> float:
	return _session


static func first_played() -> String:
	_load()
	var d := Time.get_date_dict_from_unix_time(int(_data.get("first_played", 0)))
	const MONTHS := ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"]
	return "%d %s %d" % [int(d.get("day", 1)), MONTHS[clampi(int(d.get("month", 1)) - 1, 0, 11)], int(d.get("year", 2026))]


## "12 h 05 min" / "42 min" / "under a minute"
static func duration(secs: float) -> String:
	var m := int(secs / 60.0)
	if m < 1:
		return "UNDER A MINUTE"
	if m < 60:
		return "%d MIN" % m
	@warning_ignore("integer_division")
	return "%d H %02d MIN" % [m / 60, m % 60]


## The RECORDS achievements (play time, sittings, coming back, Versus matches).
static func _check_achievements() -> void:
	var t := float(_data.get("play_time", 0.0))
	if t >= 3600.0:
		Achievements.unlock("rec_hour")
	if t >= 36000.0:
		Achievements.unlock("rec_ten_hours")
	if _session >= 10800.0:
		Achievements.unlock("rec_sitting")
	if int(_data.get("sessions", 0)) >= 11:
		Achievements.unlock("rec_comeback")
	if int(_data.get("versus_matches", 0)) >= 100:
		Achievements.unlock("rec_versus_100")
	if int(_data.get("days", 0)) >= 7:
		Achievements.unlock("rec_week")
	if int(_data.get("days", 0)) >= 30:
		Achievements.unlock("rec_month")


## Writes what is not saved yet (the game is closing).
static func flush() -> void:
	if _loaded and _unsaved > 0.0:
		_save()
