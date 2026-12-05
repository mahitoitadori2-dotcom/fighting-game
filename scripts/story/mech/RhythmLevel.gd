class_name RhythmLevel
extends Control
## THE MECHANISTS, levels 159-164: the Architect's TORTURE songs (scene: scenes/RhythmLevel.tscn).
## Plays the level's song (data/rhythm/<id>.json, made in the separate Rhythm Maker) with the shared
## RhythmStage: the guards play their bars perfectly, you play yours. Health empty = the guards win
## this one: RETRY. A robot doesn't die - he just has to get through it.
## A song's music: its "music" field, or audio/music/rhythm_<id>.(ogg/wav) once it exists.

const Chart := preload("res://scripts/rhythm/RhythmChart.gd")
const StageScr := preload("res://scripts/rhythm/RhythmStage.gd")
const Synth := preload("res://scripts/rhythm/RhythmSynth.gd")

static var test_level := 0
## FREE PLAY (Extras > TORTURE SONGS): {"id": song id, "mode": "normal" / "easy", "rate": 0.5-1.0}.
## Empty = the story level. Free play never touches the story; it saves its best in RhythmScores
## (only at full speed) and goes back to the Extras.
static var free_play := {}
const EXTRAS_SCENE := "res://scenes/ExtrasMenu.tscn"
## CHATTER between the songs (no words anyone could read: the Storm language is never shown): the guards
## murmur before a song, LAUGH when they win, grumble when he survives. In BREATH OF DEATH (164) the
## Architect answers first - and his line comes back broken (the Flu). [delay s, voice overrides]
const GUARD_VOICE := {"wave": "sing", "shift": 0.88, "growl": 0.3, "noise": 0.05, "scoop": 1.0, "vib": 0.1, "vib_rate": 5.5,
	"crush": 0.05, "dark": 0.15, "glitch": 0.0, "buzz": 0.0, "vol": 0.7}
const CHATTER := {
	"taunt": [[0.0, {"syl": 3, "len": 0.55, "note": -2.0, "vowels": "uh-eh-a", "cons": "m-n-h", "melody": "0 2 -1"}],
		[0.8, {"syl": 2, "len": 0.42, "note": -5.0, "shift": 0.8, "vowels": "o-eh", "cons": "b-d", "melody": "0 -2"}]],
	"laugh": [[0.0, {"syl": 4, "len": 0.62, "note": 5.0, "vowels": "a", "cons": "h", "melody": "0 -1 -2 -4", "vib": 0.0}],
		[0.2, {"syl": 4, "len": 0.7, "note": 0.0, "shift": 0.8, "vowels": "a-ae", "cons": "h", "melody": "0 -2 -3 -5", "vib": 0.0}],
		[1.0, {"syl": 3, "len": 0.5, "note": 3.0, "vowels": "a", "cons": "h", "melody": "0 -2 -4", "vib": 0.0}]],
	"grumble": [[0.0, {"syl": 3, "len": 0.6, "note": -4.0, "vowels": "uh-o-uh", "cons": "m-g-n", "melody": "0 -1 -3"}],
		[0.85, {"syl": 2, "len": 0.45, "note": -7.0, "shift": 0.8, "vowels": "eh-uh", "cons": "t-m", "melody": "0 -2"}]],
	"broken": [[0.0, {"shift": 0.85, "buzz": 0.15, "growl": 0.9, "noise": 0.25, "crush": 0.5, "glitch": 0.95, "syl": 4, "len": 0.95,
		"note": 4.0, "vowels": "ee-i-eh-ee", "cons": "t-k-d-t", "melody": "0 3 -4 7", "vib": 0.3, "vol": 0.75}],
		[1.4, {"syl": 4, "len": 0.62, "note": 5.0, "vowels": "a", "cons": "h", "melody": "0 -1 -2 -4", "vib": 0.0}],
		[1.6, {"syl": 3, "len": 0.6, "note": 0.0, "shift": 0.8, "vowels": "a", "cons": "h", "melody": "0 -2 -4", "vib": 0.0}]],
}

var level_n := 159
var level := {}
var song := {}
var stage                                     # RhythmStage
var _panel: Control
var _panel_box: VBoxContainer                 # (the panel's column: the free-play graph goes in it)
var _card: Control
var _t := 0.0
var _jobs: Array = []                         # The voices still to build (a few per frame, behind the title card)
var _started := false
var _start_t := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	StoryProgress.load_progress()
	level_n = test_level if test_level > 0 else StoryProgress.current_level
	if _free():
		level_n = maxi(RhythmScores.level_of(String(free_play["id"])), LevelsMechanists.FIRST)
	level = StoryLevels.get_level(level_n)
	var id := String(free_play["id"]) if _free() else String(level.get("rhythm", "chair_1"))
	song = Chart.load_song(id)
	if song.is_empty():
		song = Chart.default_song(id)
	if _free() and String(free_play.get("mode", "normal")) == "easy":
		song = Chart.easy_version(song)
	if String(song.get("music", "")) == "":
		for ext in ["ogg", "wav", "mp3"]:
			var mp := "res://audio/music/rhythm_%s.%s" % [id, ext]
			if ResourceLoader.exists(mp):
				song["music"] = mp
				break
	if String(song.get("music", "")) != "":
		MusicLog.heard("rhythm_" + id)                          # (opens it in the Extras' MUSIC ROOM)
	SoundManager.stop_music()
	stage = StageScr.new()
	stage.sfx_bus = "SFX"
	stage.music_bus = "Music"
	stage.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(stage)
	stage.autoplay = StoryManager.autoplay
	stage.duet = _duet()                                        # DUET: a second player sings the guards
	if _free() and not _duet() and not _watching() and _rate() >= 0.999 and _from() <= 0.0:
		_pace = RhythmScores.ghost(String(free_play["id"]), _mode())
	if _watching():                                             # WATCH YOUR BEST: the stage plays your ghost
		stage.autoplay = true
		stage.ghost = RhythmScores.ghost(String(free_play["id"]), _mode())
	stage.rate = _rate()
	stage.finished.connect(_on_finished)
	_title_card()


func _title_card() -> void:
	var card := Control.new()
	_card = card
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(card)
	card.draw.connect(func() -> void:
		var sz := card.size
		var a := clampf(1.0 - (_t - _start_t) / 0.5, 0.0, 1.0) if _started else 1.0     # Fades when the song really starts
		card.draw_rect(Rect2(Vector2.ZERO, sz), Color(0, 0, 0, 0.75 * a))
		var head := "FREE PLAY:  %s" % String(level.get("title", "")) if _free() else "LEVEL %d:  %s" % [level_n, String(level.get("title", ""))]
		FighterArt.label(card, Vector2(sz.x * 0.5, sz.y * 0.42), head, 40, Color(1.0, 0.85, 0.5, a))
		FighterArt.label(card, Vector2(sz.x * 0.5, sz.y * 0.42 + 44), String(Chart.STAGE_NAMES.get(String(song["stage"]), "")), 22, Color(0.75, 0.6, 1.0, a))
		FighterArt.label(card, Vector2(sz.x * 0.5, sz.y * 0.42 + 80), _mode_text() if _free() else String(level.get("intro", "")), 18, Color(1, 1, 1, a)))
	Synth.clear_cache()                                       # Only this song's voices stay in memory
	_jobs = Synth.jobs(song, Chart.sec_per_beat(song) / _rate())
	_chatter("taunt", 0.35)


## Plays one CHATTER phrase set (built now, a few ms each), `delay` seconds from now.
func _chatter(kind: String, delay: float = 0.0) -> void:
	if StoryManager.autoplay:
		return
	for line: Array in CHATTER[kind]:
		var p := GUARD_VOICE.duplicate()
		p.merge(line[1] as Dictionary, true)
		var snd := Synth.make(p)
		var pl := AudioStreamPlayer.new()
		pl.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
		pl.stream = snd
		add_child(pl)
		get_tree().create_timer(delay + float(line[0]), true).timeout.connect(func() -> void:
			if is_instance_valid(pl):
				pl.play())
		pl.finished.connect(pl.queue_free)


func _exit_tree() -> void:
	Synth.clear_cache()


func _process(delta: float) -> void:
	_t += delta
	if not _started:
		var t0 := Time.get_ticks_msec()
		while not _jobs.is_empty() and Time.get_ticks_msec() - t0 < 12:
			Synth.run_job(_jobs.pop_back())
		if _jobs.is_empty() and _t >= (0.3 if StoryManager.autoplay else 1.6):
			_started = true
			_start_t = _t
			if StoryManager.autoplay:
				RhythmSettings.reset_stage()                         # (CPU runs: no player settings)
			else:
				RhythmSettings.apply()                               # OFFSET + SCROLL (Extras > TORTURE SONGS)
				StageScr.mirror = _free() and bool(free_play.get("mirror", false))
				StageScr.hidden_mod = _free() and bool(free_play.get("hidden", false))
				StageScr.no_fail = _free() and bool(free_play.get("no_fail", false))
				StageScr.sudden_death = _free() and bool(free_play.get("sudden", false))
			stage.start(song, _from_beat(), true)
	if _started and not _pace.is_empty() and stage.playing:
		stage.pace_best = RhythmScores.ghost_score_at(_pace, stage.get("_notes"), stage.song_t, StageScr.HIT_WINDOWS)
	if _started and _looping() and stage.playing and stage.beat >= _loop_end():
		_loops += 1                                                  # PRACTICE LOOP: the same part again
		stage.start(song, _from_beat(), true)
		_show_loop_count()
	if _card != null:
		_card.queue_redraw()
		if _started and _t > _start_t + 0.6:
			_card.queue_free()
			_card = null


## AUTO-PAUSE: the window / browser tab loses the focus (or the phone app goes to the background) in the
## middle of a song -> the pause menu opens, so a song is never lost to a notification. (Not CPU runs.)
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_auto_pause.call_deferred()


func _auto_pause() -> void:
	if not is_inside_tree() or StoryManager.autoplay or stage == null or not stage.playing or _panel != null:
		return
	if TextEntry.just_asked():
		return                                                    # (only the phone's text box took the focus)
	get_tree().paused = true
	_pause_panel()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and (event as InputEventKey).pressed and (event as InputEventKey).keycode == KEY_ESCAPE) \
			or (event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_START):
		if _panel == null and stage.playing:
			get_viewport().set_input_as_handled()
			get_tree().paused = true
			_pause_panel()


func _on_finished(r: Dictionary) -> void:
	var result := String(r["result"])
	if result == "stopped":
		return
	if not _watching():
		_count_records(r)
	if _duet():
		_duet_result(r)
		return
	if result == "dead":
		print("RHYTHM: level %d LOST (accuracy %.1f)" % [level_n, float(r["accuracy"])])
		SoundManager.play_sfx("death", -4.0)
		_chatter("laugh", 0.5)
		_make_panel("THE GUARDS WIN THIS ONE", "He can't die. He can try again.", Color(1.0, 0.35, 0.3),
			[["ACCURACY %.1f%%   -   MISSES %d" % [float(r["accuracy"]), int(r["misses"])], 18, Color(0.9, 0.9, 0.9)]] +
			([["THE MEDLEY STOPS AT SONG %d - TOTAL SO FAR %d" % [int(free_play.get("medley_i", 0)) + 1, int(free_play.get("medley_total", 0))], 16, Color(0.75, 0.55, 1.0)]] if _medley() else []),
			[["RETRY", _retry]] + ([["PRACTISE WHERE YOU FELL", _practise_here.bind(float(stage.beat))]] if _free() and not _medley() else []) + [[_back_text(), _board]])
		return
	if _free():
		_free_result(r)
		return
	print("RHYTHM: level %d SURVIVED  score %d  accuracy %.1f  misses %d" % [level_n, int(r["score"]), float(r["accuracy"]), int(r["misses"])])
	if not StoryManager.autoplay:
		Achievements.unlock("mech_survivor")
		if int(r["misses"]) == 0 and int(r["hits"]) > 0:
			Achievements.unlock("mech_fc")
		if level_n == LevelsMechanists.FIRST + 5:
			Achievements.unlock("mech_all_tortures")
		if float(r["accuracy"]) >= 95.0:
			Achievements.unlock("mech_perfect_pitch")
		if level_n == LevelsMechanists.FIRST + 5:                         # BREATH OF DEATH (the Flu)
			if int(r["misses"]) < 10:
				Achievements.unlock("mech_flu_10")
			if int(r.get("glitch_misses", 1)) == 0 and int(r.get("glitch_hits", 0)) >= 10:
				Achievements.unlock("mech_flu_clean")
	StoryProgress.complete_level(level_n)
	SoundManager.play_sfx("ultimate", -4.0)
	_chatter("broken" if level_n == LevelsMechanists.FIRST + 5 else "grumble", 0.9)
	var lines := [["SCORE %d" % int(r["score"]), 26, Color(1.0, 0.85, 0.3)],
		["ACCURACY %.1f%%" % float(r["accuracy"]), 20, Color(1, 1, 1)],
		["MISSES %d   -   BEST COMBO %d" % [int(r["misses"]), int(r["max_combo"])], 18, Color(0.85, 0.85, 0.85)]]
	_make_panel("SURVIVED", String(level.get("title", "")), Color(0.5, 1.0, 0.55), lines, [["CONTINUE", _continue]])
	if StoryManager.autoplay:
		_continue()


func _continue() -> void:
	get_tree().paused = false
	StoryBoard.advance_from = level_n
	if level_n < StoryProgress.AVAILABLE_LEVELS:
		StoryProgress.current_level = level_n + 1
	if StoryManager.autoplay or test_level > 0:
		return
	get_tree().change_scene_to_file(StoryManager.STORY_MENU)


## The pause menu: RESUME / RESTART / BACK, and the timing OFFSET (-10 / +10 ms) to fix late or early hits
## without leaving the song (it applies at once).
func _pause_panel() -> void:
	var lines := [["BEAT %d OF %d   -   SCORE %d   -   %d MISSES" % [int(stage.beat), int(song.get("length", 0)), stage.score, stage.misses], 16, Color(0.9, 0.9, 0.9)],
		["TIMING OFFSET   %s" % RhythmSettings.offset_text(), 16, Color(0.8, 0.7, 1.0)]]
	_make_panel("PAUSED", String(level.get("title", "")), Color(0.75, 0.6, 1.0), lines,
		[["RESUME", _resume], ["RESTART THE SONG", _retry], ["OFFSET  -10 ms  (HITS FEEL LATE)", _offset_by.bind(-10)],
		["OFFSET  +10 ms  (HITS FEEL EARLY)", _offset_by.bind(10)], [_back_text(), _board]])


func _offset_by(ms: int) -> void:
	RhythmSettings.set_offset(RhythmSettings.offset_ms + ms)
	if not StoryManager.autoplay:
		RhythmSettings.apply()
		StageScr.mirror = _free() and bool(free_play.get("mirror", false))
		StageScr.hidden_mod = _free() and bool(free_play.get("hidden", false))
	_pause_panel()


## "LEFT 100%   DOWN 96%   UP 100%   RIGHT 88%" - how many of each lane's bars you hit (the weakest is
## the lane to practise). Lanes as you SAW them (MIRROR flips them).
static func _lane_text(r: Dictionary) -> String:
	var h: Array = r.get("lane_hits", [])
	var m: Array = r.get("lane_misses", [])
	if h.size() < 4 or m.size() < 4:
		return ""
	var parts := []
	for l in 4:
		var n := int(h[l]) + int(m[l])
		parts.append("%s %s" % [String(StageScr.Chart.LANE_NAMES[l]), ("%d%%" % roundi(100.0 * float(h[l]) / float(n))) if n > 0 else "-"])
	return "   ".join(parts)


## Lifetime numbers for Extras > RECORDS (not for CPU runs).
func _count_records(r: Dictionary) -> void:
	if StoryManager.autoplay:
		return
	PlayRecords.add("rhythm_songs")
	if String(r["result"]) == "clear" and not _duet():                 # DAILY challenges
		Daily.progress("rhythm_songs")
		if RhythmScores.rank_of(float(r["accuracy"])) == "S" and _rate() >= 0.999:
			Daily.progress("rhythm_s")
	PlayRecords.add("rhythm_perfect", int(r.get("perfect", 0)))
	PlayRecords.add("rhythm_hits", int(r.get("hits", 0)))
	PlayRecords.add("rhythm_misses", int(r.get("misses", 0)))
	PlayRecords.keep_max("rhythm_best_combo", int(r.get("max_combo", 0)))
	if _duet():
		PlayRecords.add("rhythm_duets")


func _resume() -> void:
	get_tree().paused = false
	_panel.queue_free()
	_panel = null
	stage.grab_focus()


# ============================================================
# MEDLEY (free play): the open songs back to back, one running total
# ============================================================
## free_play: {"medley": [ids], "medley_i": n, "medley_total": score, "medley_misses": n}
## DUET (free play, 2 players): the guards' player against the Architect's. Nothing is recorded.
func _duet() -> bool:
	return _free() and bool(free_play.get("duet", false))


## The DUET's end: the health bar decides if it ran out (the guards pulled it all the way), else the
## higher score wins.
func _duet_result(r: Dictionary) -> void:
	var gs := int(r.get("g_score", 0))
	var ps := int(r["score"])
	var guards_win := String(r["result"]) == "dead" or gs > ps
	var tie := String(r["result"]) != "dead" and gs == ps
	var title := "A DRAW" if tie else ("THE GUARDS WIN" if guards_win else "THE ARCHITECT WINS")
	var col := Color(1, 1, 1) if tie else (Color(0.8, 0.6, 1.0) if guards_win else Color(0.5, 1.0, 0.55))
	var why := "The guards pulled the bar all the way." if String(r["result"]) == "dead" else "The higher score wins."
	print("RHYTHM DUET: %s  guards %d  architect %d" % [title, gs, ps])
	SoundManager.play_sfx("ultimate", -4.0)
	if not StoryManager.autoplay and String(r["result"]) != "dead":
		Achievements.unlock("rhythm_duet")
	var lines := [["GUARDS   %d   -   %.1f%%   -   %d MISSES   -   BEST COMBO %d" % [gs, float(r.get("g_accuracy", 0.0)), int(r.get("g_misses", 0)), int(r.get("g_max_combo", 0))], 18, Color(0.8, 0.6, 1.0)],
		["THE ARCHITECT   %d   -   %.1f%%   -   %d MISSES   -   BEST COMBO %d" % [ps, float(r["accuracy"]), int(r["misses"]), int(r["max_combo"])], 18, Color(0.5, 1.0, 0.55)],
		[why, 15, Color(0.8, 0.8, 0.85)]]
	_make_panel(title, "%s  -  DUET" % String(level.get("title", "")), col, lines, [["PLAY AGAIN", _retry], ["BACK TO THE EXTRAS", _board]])
	if StoryManager.autoplay:
		_board_later()


## WATCH YOUR BEST (free play): the best run played back; nothing is recorded.
func _watching() -> bool:
	return _free() and bool(free_play.get("watch", false))


func _medley() -> bool:
	return _free() and free_play.has("medley")


func _medley_last() -> bool:
	return int(free_play.get("medley_i", 0)) >= (free_play["medley"] as Array).size() - 1


func _medley_next() -> void:
	var i := int(free_play.get("medley_i", 0)) + 1
	var ids: Array = free_play["medley"]
	if i >= ids.size():
		_board()
		return
	free_play["medley_i"] = i
	free_play["id"] = String(ids[i])
	LoadingScreen.goto(get_tree(), "res://scenes/RhythmLevel.tscn", "MEDLEY  %d / %d" % [i + 1, ids.size()], "THE MECHANISTS")


## Adds a song's result to the medley; returns the lines for the panel.
func _medley_add(r: Dictionary) -> Array:
	free_play["medley_total"] = int(free_play.get("medley_total", 0)) + int(r["score"])
	free_play["medley_misses"] = int(free_play.get("medley_misses", 0)) + int(r["misses"])
	var ids: Array = free_play["medley"]
	var lines := [["MEDLEY  %d / %d   -   TOTAL %d" % [int(free_play.get("medley_i", 0)) + 1, ids.size(), int(free_play["medley_total"])], 18, Color(0.75, 0.55, 1.0)]]
	if _medley_last() and not StoryManager.autoplay:
		var best := RhythmScores.record_medley(_mode(), int(free_play["medley_total"]), ids.size(), int(free_play["medley_misses"]))
		lines.append(["THE MEDLEY IS OVER%s" % ("   -   NEW BEST!" if best else ""), 20, Color(0.5, 1.0, 0.55)])
		if ids.size() >= RhythmScores.SONGS.size() and _mode() == "normal" and _rate() >= 0.999:
			Achievements.unlock("rhythm_medley")
			if int(free_play["medley_misses"]) == 0:
				Achievements.unlock("rhythm_medley_fc")
	return lines


## Free play, after a fall: the PRACTICE LOOP from the quarter of the song where it happened.
func _practise_here(at_beat: float) -> void:
	var length := maxf(1.0, float(song.get("length", 1.0)))
	free_play["from"] = clampf(floorf(at_beat / length * 4.0) / 4.0, 0.0, 0.75)
	free_play["loop"] = true
	_retry()


func _retry() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _board() -> void:
	get_tree().paused = false
	if _free():
		free_play = {}
		get_tree().change_scene_to_file(EXTRAS_SCENE)
		return
	get_tree().change_scene_to_file(StoryManager.STORY_MENU)


# ============================================================
# FREE PLAY
# ============================================================
## The accuracy graph (RhythmFx.draw_timeline) under the result's numbers.
func _add_graph(r: Dictionary) -> void:
	var tl: Array = r.get("timeline", [])
	if tl.is_empty() or _panel_box == null:
		return
	var g := Control.new()
	g.custom_minimum_size = Vector2(520, 130)
	var length := float(r.get("length_s", 1.0))
	g.draw.connect(func() -> void:
		StageScr.FxScr.draw_timeline(g, Rect2(Vector2.ZERO, Vector2(g.size.x, 110)), tl, length, StageScr.HIT_WINDOWS))
	_panel_box.add_child(g)
	_panel_box.move_child(g, _panel_box.get_child_count() - 3)          # Above the two buttons
	_panel_box.position.y -= 70.0
func _free() -> bool:
	return not free_play.is_empty()


func _rate() -> float:
	return clampf(float(free_play.get("rate", 1.0)), 0.5, 1.5) if _free() else 1.0


## PRACTICE LOOP (free play): the quarter of the song from the start point plays over and over (a fresh
## start each time, health and score too) until you pause and leave. Never recorded.
var _loops := 0
var _pace := {}                     # Free play: the best run's ghost to race (BEST PACE on screen)
var _loop_label: Label


func _looping() -> bool:
	return _free() and bool(free_play.get("loop", false)) and not _watching() and not _medley()


func _loop_end() -> float:
	var quarter := maxf(8.0, floorf(float(song.get("length", 0.0)) * 0.25 / 4.0) * 4.0)
	return minf(float(song.get("length", 0.0)), _from_beat() + quarter)


func _show_loop_count() -> void:
	if _loop_label == null:
		_loop_label = Label.new()
		_loop_label.add_theme_font_size_override("font_size", 18)
		_loop_label.add_theme_color_override("font_color", Color(0.75, 0.55, 1.0))
		_loop_label.position = Vector2(16, 12)
		add_child(_loop_label)
	_loop_label.text = "LOOP %d   -   BEATS %d-%d" % [_loops + 1, int(_from_beat()), int(_loop_end())]


## SECTION PRACTICE (free play): where in the song to start, as a part of it (0, 0.25, 0.5, 0.75).
func _from() -> float:
	return clampf(float(free_play.get("from", 0.0)), 0.0, 0.9) if _free() else 0.0


## That start as a beat, on a bar line (4 beats), so the count-in lands on the music's own bars.
func _from_beat() -> float:
	if _from() <= 0.0:
		return 0.0
	return floorf(float(song.get("length", 0.0)) * _from() / 4.0) * 4.0


func _mode() -> String:
	return String(free_play.get("mode", "normal")) if _free() else "normal"


func _mode_text() -> String:
	var t := "EASY" if _mode() == "easy" else "NORMAL"
	if _watching():
		return t + "   -   YOUR BEST RUN"
	if _duet():
		t += "   -   DUET: GUARDS  A S W D / PAD 1     THE ARCHITECT  ARROWS / PAD 2"
	if _rate() < 0.999:
		t += "   -   PRACTICE %d%% SPEED" % roundi(_rate() * 100.0)
	if _from() > 0.0:
		t += "   -   FROM %d%%" % roundi(_from() * 100.0)
	if bool(free_play.get("mirror", false)):
		t += "   -   MIRROR"
	if bool(free_play.get("hidden", false)):
		t += "   -   HIDDEN"
	if bool(free_play.get("no_fail", false)):
		t += "   -   NO FAIL"
	if bool(free_play.get("sudden", false)):
		t += "   -   SUDDEN DEATH"
	if _looping():
		t += "   -   PRACTICE LOOP"
	if _rate() < 0.999 or _from() > 0.0 or _looping() or bool(free_play.get("no_fail", false)):
		t += "   (no records)"
	return t


func _back_text() -> String:
	return "BACK TO THE EXTRAS" if _free() else "BACK TO THE BOARD"


## The end of a FREE PLAY run: the rank, the best, the records; the story is not touched.
func _free_result(r: Dictionary) -> void:
	var id := String(free_play["id"])
	var acc := float(r["accuracy"])
	var rank := RhythmScores.rank_of(acc)
	var fc := int(r["misses"]) == 0 and int(r["hits"]) > 0
	var counts := _rate() >= 0.999 and _from() <= 0.0 and not _watching() and not _looping() and not bool(free_play.get("no_fail", false))
	var old := RhythmScores.best(id, _mode())
	var new_best := false
	if counts and not StoryManager.autoplay:
		new_best = RhythmScores.record(id, _mode(), r)
		if _mode() == "normal":
			Achievements.unlock("mech_survivor")
			if fc:
				Achievements.unlock("mech_fc")
			if acc >= 95.0:
				Achievements.unlock("mech_perfect_pitch")
			if rank == "S":
				Achievements.unlock("rhythm_rank_s")
				if bool(free_play.get("hidden", false)):
					Achievements.unlock("rhythm_hidden_s")
			if bool(free_play.get("mirror", false)) and fc:
				Achievements.unlock("rhythm_mirror_fc")
			if bool(free_play.get("sudden", false)):
				Achievements.unlock("rhythm_sudden")
			if RhythmScores.all_s():
				Achievements.unlock("rhythm_all_s")
			if RhythmScores.all_fc():
				Achievements.unlock("rhythm_all_fc")
			if id == "rip_3":
				if int(r["misses"]) < 10:
					Achievements.unlock("mech_flu_10")
				if int(r.get("glitch_misses", 1)) == 0 and int(r.get("glitch_hits", 0)) >= 10:
					Achievements.unlock("mech_flu_clean")
		elif _mode() == "easy" and fc:
			Achievements.unlock("rhythm_easy_fc")
		var total := 0
		for s: Array in RhythmScores.SONGS:
			total += RhythmScores.plays(String(s[0]), "normal") + RhythmScores.plays(String(s[0]), "easy")
		if total >= 25:
			Achievements.unlock("rhythm_regular")
	print("RHYTHM FREE PLAY: %s %s x%.2f  score %d  accuracy %.1f  rank %s%s" % [id, _mode(), _rate(), int(r["score"]), acc, rank, " FC" if fc else ""])
	SoundManager.play_sfx("ultimate", -4.0)
	_chatter("broken" if id == "rip_3" else "grumble", 0.9)
	var lines := [["RANK  %s%s" % [rank, "   FULL COMBO" if fc else ""], 34, RhythmScores.rank_color(rank)],
		["SCORE %d" % int(r["score"]), 26, Color(1.0, 0.85, 0.3)],
		["ACCURACY %.1f%%" % acc, 20, Color(1, 1, 1)],
		["PERFECT %d   -   GOOD %d   -   BAD %d" % [int(r.get("perfect", 0)), int(r.get("good", 0)), int(r.get("bad", 0))], 16, Color(0.9, 0.85, 0.6)],
		[_lane_text(r), 14, Color(0.8, 0.8, 0.85)],
		["MISSES %d   -   BEST COMBO %d" % [int(r["misses"]), int(r["max_combo"])], 18, Color(0.85, 0.85, 0.85)]]
	if not counts:
		lines.append(["PRACTICE SPEED: NOT SAVED", 16, Color(0.7, 0.7, 0.75)])
	elif new_best:
		lines.append(["NEW BEST!" if not old.is_empty() else "FIRST CLEAR!", 22, Color(0.5, 1.0, 0.55)])
	elif not old.is_empty():
		var gap := int(r["score"]) - int(old.get("score", 0))
		lines.append(["BEST  %d  (%s)   -   %d SHORT" % [int(old.get("score", 0)), String(old.get("rank", "-")), absi(gap)], 16, Color(0.75, 0.75, 0.8)])
		var acc_gap := acc - float(old.get("accuracy", 0.0))
		if absf(acc_gap) >= 0.05:
			lines.append(["ACCURACY %+.1f%% AGAINST YOUR BEST" % acc_gap, 14, Color(0.5, 1.0, 0.55) if acc_gap > 0.0 else Color(1.0, 0.6, 0.5)])
	var buttons := [["PLAY AGAIN", _retry], ["BACK TO THE EXTRAS", _board]]
	if _medley():
		lines.append_array(_medley_add(r))
		buttons = [["BACK TO THE EXTRAS", _board]] if _medley_last() else [["NEXT SONG", _medley_next], ["STOP THE MEDLEY", _board]]
	_make_panel("SURVIVED", "%s  -  %s" % [String(level.get("title", "")), _mode_text()], Color(0.5, 1.0, 0.55), lines, buttons)
	_add_graph(r)
	if StoryManager.autoplay:
		_board_later()


## Tests: leave free play by themselves (no scene change while a test drives the scene).
func _board_later() -> void:
	free_play = {}


func _make_panel(title: String, sub: String, col: Color, lines: Array, buttons: Array) -> void:
	if _panel != null:
		_panel.queue_free()
	var root := ColorRect.new()
	root.color = Color(0, 0, 0, 0.72)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	_panel = root
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 10)
	box.custom_minimum_size = Vector2(520, 0)
	box.position -= Vector2(260, 170)
	root.add_child(box)
	_panel_box = box
	var all := [[title, 40, col]]
	if sub != "":
		all.append([sub, 18, Color(0.9, 0.9, 0.9)])
	all.append_array(lines)
	for l: Array in all:
		var lb := Label.new()
		lb.text = String(l[0])
		lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lb.add_theme_font_size_override("font_size", int(l[1]))
		lb.add_theme_color_override("font_color", l[2])
		box.add_child(lb)
	var first: Button = null
	for b: Array in buttons:
		var bt := Button.new()
		bt.text = String(b[0])
		bt.custom_minimum_size = Vector2(320, 48)
		bt.add_theme_font_size_override("font_size", 20)
		bt.pressed.connect(b[1])
		bt.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(bt)
		if first == null:
			first = bt
	if first != null:
		first.call_deferred("grab_focus")
