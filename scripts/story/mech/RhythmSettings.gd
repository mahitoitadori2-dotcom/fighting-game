class_name RhythmSettings
extends RefCounted
## The TORTURE SONGS' player settings (THE MECHANISTS' rhythm levels and Extras free play), saved in
## user://rhythm_settings.cfg and handed to the shared RhythmStage (which has no saves of its own):
##   OFFSET   ms your hits land late (+) / early (-) on this device - set by hand or by the CALIBRATE
##            tap test (RhythmCalibrate). Bluetooth headphones are often +150 ms or more.
##   SCROLL   how fast the bars fall: 0.75x to 2x on top of each song's own speed.
##   ERROR BAR the early / late ticks under your receivers, on or off.
##   NOTES    the bars' look (SHAPES = each lane its own shape, ARROWS) and SIZE (85% - 120%)
##   HIT SOUND a click on each of your hits, on or off

const SAVE := "user://rhythm_settings.cfg"
const SCROLLS := [0.75, 1.0, 1.25, 1.5, 2.0]
const OFFSET_MIN := -300
const OFFSET_MAX := 400
const StageScr := preload("res://scripts/rhythm/RhythmStage.gd")
const ChartScr := preload("res://scripts/rhythm/RhythmChart.gd")
const SKINS := ["shapes", "arrows"]
const SIZES := [0.85, 1.0, 1.2]

static var offset_ms := 0
static var scroll_i := 1
static var error_bar := true
static var skin_i := 0
static var size_i := 1
static var clap := false
static var last_calibration := ""          # "+40 ms  -  4 DEC 2026" (the CALIBRATE screen shows it)
static var _loaded := false


static func load_settings() -> void:
	if _loaded:
		return
	_loaded = true
	var cfg := ConfigFile.new()
	if cfg.load(SAVE) == OK:
		offset_ms = clampi(int(cfg.get_value("rhythm", "offset_ms", 0)), OFFSET_MIN, OFFSET_MAX)
		scroll_i = clampi(int(cfg.get_value("rhythm", "scroll_i", 1)), 0, SCROLLS.size() - 1)
		error_bar = bool(cfg.get_value("rhythm", "error_bar", true))
		skin_i = clampi(int(cfg.get_value("rhythm", "skin_i", 0)), 0, SKINS.size() - 1)
		size_i = clampi(int(cfg.get_value("rhythm", "size_i", 1)), 0, SIZES.size() - 1)
		clap = bool(cfg.get_value("rhythm", "clap", false))
		last_calibration = String(cfg.get_value("rhythm", "last_calibration", ""))


static func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("rhythm", "offset_ms", offset_ms)
	cfg.set_value("rhythm", "scroll_i", scroll_i)
	cfg.set_value("rhythm", "error_bar", error_bar)
	cfg.set_value("rhythm", "skin_i", skin_i)
	cfg.set_value("rhythm", "size_i", size_i)
	cfg.set_value("rhythm", "clap", clap)
	cfg.set_value("rhythm", "last_calibration", last_calibration)
	cfg.save(SAVE)


## Before a song starts: the stage judges and scrolls with these.
static func apply() -> void:
	load_settings()
	StageScr.hit_offset = float(offset_ms) / 1000.0
	StageScr.scroll_mul = float(SCROLLS[scroll_i])
	StageScr.error_bar = error_bar
	StageScr.note_scale = float(SIZES[size_i])
	StageScr.hit_clap = clap
	ChartScr.skin = String(SKINS[skin_i])
	StageScr.mirror = false                                          # (free play turns these on itself)
	StageScr.no_fail = false
	StageScr.sudden_death = false
	StageScr.hidden_mod = false


## CPU runs and the story's tests: everything back to how the songs were made.
static func reset_stage() -> void:
	StageScr.hit_offset = 0.0
	StageScr.scroll_mul = 1.0
	StageScr.mirror = false
	StageScr.hidden_mod = false
	StageScr.note_scale = 1.0
	StageScr.hit_clap = false
	StageScr.no_fail = false
	StageScr.sudden_death = false
	ChartScr.skin = "shapes"


static func next_skin() -> void:
	load_settings()
	skin_i = (skin_i + 1) % SKINS.size()
	save_settings()


static func next_size() -> void:
	load_settings()
	size_i = (size_i + 1) % SIZES.size()
	save_settings()


static func toggle_clap() -> void:
	load_settings()
	clap = not clap
	save_settings()


static func skin_text() -> String:
	load_settings()
	return String(SKINS[skin_i]).to_upper()


static func size_text() -> String:
	load_settings()
	return "%d%%" % roundi(float(SIZES[size_i]) * 100.0)


static func toggle_error_bar() -> void:
	load_settings()
	error_bar = not error_bar
	save_settings()


## A CALIBRATE result was kept: remember it (and when) for the next time.
static func calibrated(ms: int) -> void:
	load_settings()
	var d := Time.get_date_dict_from_system()
	const MONTHS := ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"]
	last_calibration = "%+d ms  -  %d %s %d" % [ms, int(d["day"]), MONTHS[int(d["month"]) - 1], int(d["year"])]
	set_offset(ms)


static func set_offset(ms: int) -> void:
	load_settings()
	offset_ms = clampi(ms, OFFSET_MIN, OFFSET_MAX)
	save_settings()


static func next_scroll() -> void:
	load_settings()
	scroll_i = (scroll_i + 1) % SCROLLS.size()
	save_settings()


static func scroll_text() -> String:
	load_settings()
	return "%sx" % str(SCROLLS[scroll_i])


static func offset_text() -> String:
	load_settings()
	return "%+d ms" % offset_ms if offset_ms != 0 else "0 ms"
