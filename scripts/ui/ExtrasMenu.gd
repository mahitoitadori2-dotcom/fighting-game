extends Control
## EXTRAS (Main Menu): five tabs.
##   THEATRE        every animated film of the story, once you have reached it - watch it again, or
##                  WATCH ALL of them back to back in story order.
##   MUSIC ROOM     every track you have heard somewhere in the game (MusicLog) - listen to it again,
##                  one at a time, all in order (PLAY ALL) or SHUFFLE; a visualizer dances to it.
##                  Star your FAVOURITES (the small * button) and play just those.
##   TORTURE SONGS  the Architect's six songs (THE MECHANISTS) in FREE PLAY once their level is beaten:
##                  NORMAL or EASY, a practice speed, a start point (SECTION PRACTICE), ranks S-D and
##                  your best (RhythmScores); the player SETTINGS: scroll speed and timing OFFSET, with
##                  a CALIBRATE tap test (RhythmSettings / RhythmCalibrate); MEDLEY, WATCH (your best
##                  run replayed) and DUET (two players: one sings the guards).
##   SOUNDS         the SOUND TEST: every sound effect of the game, grouped, to play one by one.
##   RECORDS        your lifetime numbers: play time, story, Versus, achievements, films, music, songs.
## Nothing here changes the story. Locked things just show as locked.

const TABS := ["THEATRE", "MUSIC ROOM", "TORTURE SONGS", "SOUNDS", "RECORDS"]
const TAB_COLS := [Color(1.0, 0.75, 0.4), Color(0.55, 0.85, 1.0), Color(0.75, 0.55, 1.0), Color(1.0, 0.6, 0.6), Color(0.6, 1.0, 0.7)]
const SFX_DIR := "res://audio/sfx"
## The sound test's groups: [file name prefix, title] (first match wins; the rest go to OTHER SOUNDS)
const SFX_GROUPS := [["ui_", "MENUS"], ["imp_", "IMPACTS"], ["blk", "BLOCKS"]]
## The films, in story order: [film kind, title, part, how it opens]
##   ["lv", n]   story level n reached          ["ext", n]  Boss Extensions level n reached
const FILMS := [
	["tf_blasphemy_caeser", "Blasphemy Caeser", "COLOSSEUM 2", ["lv", 15]],
	["tf_the_sun", "The Consumer", "COLOSSEUM 5", ["lv", 50]],
	["tf_enlightened_one", "Ascended", "THE ENLIGHTENED CHASE", ["lv", 62]],
	["tf_forge_father", "The Metallic Abomination", "BOSS EXTENSIONS", ["ext", 315]],
	["ls_capture", "Halcyon", "THE LAST STRETCH", ["lv", 143]],
	["ls_timestop", "Time Stops", "THE LAST STRETCH", ["lv", 147]],
	["ls_free", "The Cells", "THE LAST STRETCH", ["lv", 148]],
	["ls_bridge", "A Bridge Into the Storm", "THE LAST STRETCH", ["lv", 149]],
	["tnff_door", "The Door in the Storm", "THE NEED FOR FREEDOM", ["lv", 149]],
	["tnff_hideout", "The Sewers", "THE NEED FOR FREEDOM", ["lv", 158]],
	["tnff_keys", "Three Keys", "THE NEED FOR FREEDOM", ["lv", 159]],
	["tnff_storm", "The Liver Rots", "THE NEED FOR FREEDOM", ["lv", 159]],
	["mech_capture", "TYUI", "THE MECHANISTS", ["lv", 159]],
	["mech_escape", "Through the Ceiling", "THE MECHANISTS", ["lv", 170]],
]
const SPEEDS := [1.0, 0.75, 0.5]
const FROMS := [0.0, 0.25, 0.5, 0.75]
const THEATRE_SAVE := "user://theatre.cfg"

## The tab to open on (the free-play songs come back here on TORTURE SONGS).
static var start_tab := 0
static var speed_i := 0                       # Practice speed (SPEEDS), remembered while the game runs
static var from_i := 0                        # SECTION PRACTICE start (FROMS)
static var mod_mirror := false                # MODIFIERS: MIRROR (your lanes flipped)
static var practice_loop := false             # PRACTICE LOOP: a quarter of the song from START, over and over
static var mod_hidden := false                #            HIDDEN (your bars fade before the receivers)
static var mod_no_fail := false               #            NO FAIL (practice: the song never stops)
static var mod_sudden := false                #            SUDDEN DEATH (one miss and it is over)
static var sound_pitch := 1.0                 # The SOUND TEST's pitch

var _tab := 0
var _tab_btns: Array[Button] = []
var _list: VBoxContainer
var _scroll: ScrollContainer
var _info: Label
var _now_playing := ""
var _queue: Array[String] = []          # PLAY ALL / SHUFFLE: the tracks still to come
var _queue_mode := ""                   # "" (one track, looping) / "all" / "shuffle" / "favs"
var _last_pos := 0.0
var _np_label: Label
var _film: Node = null
var _back: Button
var _marathon: Array[String] = []         # WATCH ALL: the films still to come


## NEW (the Main Menu's EXTRAS button): films / tracks / songs opened since you last came in here.
const SEEN_SAVE := "user://extras_seen.cfg"


static func _open_counts() -> Vector3i:
	var films := 0
	for f: Array in FILMS:
		if film_open(f) and StoryCutscene.VIDEO.has(String(f[0])):
			films += 1
	var songs := 0
	for s: Array in RhythmScores.SONGS:
		if RhythmScores.unlocked(String(s[0])):
			songs += 1
	return Vector3i(films, MusicLog.progress().x, songs)


## True when something opened since the last visit (the Main Menu shows "NEW").
static func has_new() -> bool:
	StoryProgress.load_progress()
	var cfg := ConfigFile.new()
	cfg.load(SEEN_SAVE)
	var seen: Vector3i = cfg.get_value("extras", "seen", Vector3i.ZERO)
	var now := _open_counts()
	return now.x > seen.x or now.y > seen.y or now.z > seen.z


static func _mark_seen() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("extras", "seen", _open_counts())
	cfg.save(SEEN_SAVE)


func _ready() -> void:
	StoryProgress.load_progress()
	_mark_seen.call_deferred()
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.05, 0.08)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_top = 22
	col.offset_bottom = -16
	col.add_theme_constant_override("separation", 10)
	add_child(col)
	col.add_child(UiStyle.label("EXTRAS", 56, Color(1.0, 0.85, 0.45), 12))
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 14)
	col.add_child(tabs)
	for i in TABS.size():
		var b := UiStyle.make_button(String(TABS[i]), Vector2(212, 52), 18)
		b.add_theme_color_override("font_color", TAB_COLS[i])
		var k := i
		b.pressed.connect(func() -> void: _show(k))
		tabs.add_child(b)
		_tab_btns.append(b)
	_info = UiStyle.label("", 17, UiStyle.TEXT_DIM, 5)
	col.add_child(_info)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(_scroll)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(center)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 8)
	center.add_child(_list)
	var bottom := HBoxContainer.new()
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_theme_constant_override("separation", 14)
	col.add_child(bottom)
	_np_label = UiStyle.label("", 16, Color(0.55, 0.85, 1.0), 5)
	bottom.add_child(_np_label)
	_back = UiStyle.make_button("BACK", Vector2(260, 54), 22)
	_back.pressed.connect(_go_back)
	bottom.add_child(_back)
	_show(clampi(start_tab, 0, TABS.size() - 1))
	if _tab != 1:
		SoundManager.play_music("menu")


func _show(i: int) -> void:
	_tab = i
	start_tab = i
	for k in _tab_btns.size():
		_tab_btns[k].modulate = Color(1, 1, 1, 1) if k == i else Color(1, 1, 1, 0.55)
	for c in _list.get_children():
		c.queue_free()
	_scroll.scroll_vertical = 0
	match i:
		0:
			_fill_theatre()
		1:
			_fill_music()
		2:
			_fill_songs()
		3:
			_fill_sounds()
		4:
			_fill_records()
	UiStyle.focus_later(_first_button())
	_update_np()


# ============================================================
# THEATRE
# ============================================================
static func film_open(f: Array) -> bool:
	var how: Array = f[3]
	if String(how[0]) == "ext":
		return StoryProgress.ext_level_unlocked(int(how[1]))
	return StoryProgress.unlocked_level >= int(how[1])


static func _watched() -> Dictionary:
	var cfg := ConfigFile.new()
	if cfg.load(THEATRE_SAVE) != OK:
		return {}
	var out := {}
	for k: String in (cfg.get_value("theatre", "watched", []) as Array):
		out[k] = true
	return out


static func _mark_watched(kind: String) -> int:
	var w := _watched()
	w[kind] = true
	var cfg := ConfigFile.new()
	cfg.set_value("theatre", "watched", w.keys())
	cfg.save(THEATRE_SAVE)
	return w.size()


func _fill_theatre() -> void:
	var w := _watched()
	var open := 0
	var part := ""
	for f: Array in FILMS:
		var ok := film_open(f) and StoryCutscene.VIDEO.has(String(f[0]))
		if ok:
			open += 1
		if String(f[2]) != part:
			part = String(f[2])
			_list.add_child(_header(part, Color(1.0, 0.75, 0.4)))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var secs := float(StoryCutscene.VIDEO[String(f[0])][1]) if StoryCutscene.VIDEO.has(String(f[0])) else 0.0
		var nm := String(f[1]).to_upper() if ok else "? ? ?"
		var l := UiStyle.label(nm, 20, UiStyle.TEXT if ok else UiStyle.TEXT_DIM, 5)
		l.custom_minimum_size.x = 480
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.add_child(l)
		var len_l := UiStyle.label("%d s" % roundi(secs) if ok else "", 16, UiStyle.TEXT_DIM, 4)
		len_l.custom_minimum_size.x = 70
		row.add_child(len_l)
		if ok:
			l.tooltip_text = _chapter_list(String(f[0]))
			l.mouse_filter = Control.MOUSE_FILTER_PASS              # (so the tooltip shows)
		var seen := UiStyle.label("SEEN" if w.has(String(f[0])) else "", 14, Color(0.5, 1.0, 0.55), 4)
		seen.custom_minimum_size.x = 60
		row.add_child(seen)
		var b := UiStyle.make_button("WATCH" if ok else "LOCKED", Vector2(160, 44), 18)
		b.disabled = not ok
		var kind := String(f[0])
		var lv := int((f[3] as Array)[1])
		b.pressed.connect(func() -> void: _watch(kind, lv))
		row.add_child(b)
		_list.add_child(row)
	_info.text = "%d of %d films open   -   %d watched here" % [open, FILMS.size(), w.size()]
	var all := UiStyle.make_button("WATCH ALL %d" % open if open >= 2 else "WATCH ALL", Vector2(300, 46), 17)
	all.disabled = open < 2
	all.pressed.connect(_watch_all)
	_list.add_child(all)


## A film's chapters (its captions' titles) for the tooltip: "CHAPTERS: TYUI, A SMALL CELL FOR ONE".
static func _chapter_list(kind: String) -> String:
	var names := []
	for cap: Array in StoryCutscene.VIDEO_CAPTIONS.get(kind, []):
		names.append(String(cap[2]))
	return ("CHAPTERS:  " + ",  ".join(names)) if not names.is_empty() else ""


## WATCH ALL: every open film in story order, one after another (Esc / CLOSE stops the marathon).
func _watch_all() -> void:
	_marathon.clear()
	for f: Array in FILMS:
		if film_open(f) and StoryCutscene.VIDEO.has(String(f[0])):
			_marathon.append(String(f[0]))
	if _marathon.is_empty():
		return
	_watch(_marathon.pop_front(), 0)


func _film_title(kind: String) -> String:
	for f: Array in FILMS:
		if String(f[0]) == kind:
			return "%s   -   %s" % [String(f[1]).to_upper(), String(f[2])]
	return kind.to_upper()


func _watch(kind: String, _lv: int) -> void:
	if _film != null and is_instance_valid(_film):
		return
	SoundManager.stop_music()
	_now_playing = ""
	_queue_mode = ""
	_queue.clear()
	var tp := TheatrePlayer.new()
	tp.kind = kind
	tp.film_title = _film_title(kind)
	if not _marathon.is_empty():
		tp.auto_next = true
		tp.up_next = _film_title(_marathon[0]).get_slice("   -   ", 0)
	tp.closed.connect(_film_done.bind(kind, tp))
	_film = tp
	get_tree().root.add_child(tp)


func _film_done(kind: String, tp: TheatrePlayer = null) -> void:
	_film = null
	if tp != null:
		PlayRecords.add("theatre_secs", int(tp.watched_secs))
	if not is_inside_tree():
		return
	# WATCH ALL: a film that ran to its end moves on; closing one early ends the marathon
	var went_on := tp != null and tp.ran_out()
	_mark_watched(kind)
	if went_on and not _marathon.is_empty():
		_watch(_marathon.pop_front(), 0)
		return
	if went_on and _marathon.is_empty():
		Achievements.unlock("theatre_marathon")                 # The last film of a WATCH ALL ran to its end
	_marathon.clear()
	UiStyle.focus_later(_first_button())
	var n := _mark_watched(kind)
	var all := 0
	for f: Array in FILMS:
		if StoryCutscene.VIDEO.has(String(f[0])):
			all += 1
	if n >= all:
		Achievements.unlock("theatre_all")
	SoundManager.play_music("menu")
	if _tab == 0:
		_show(0)


# ============================================================
# MUSIC ROOM
# ============================================================
func _fill_music() -> void:
	var p := MusicLog.progress()
	_info.text = "%d of %d tracks heard   -   %d listened to here" % [p.x, p.y, MusicLog.listened_count()]
	var vis := MusicVisualizer.new()
	vis.active = _now_playing != ""
	vis.custom_minimum_size = Vector2(760, 110)
	_list.add_child(vis)
	var pad := Control.new()
	pad.custom_minimum_size = Vector2(0, 30)                    # (room for the clock under the bars)
	_list.add_child(pad)
	for g: Array in MusicLog.grouped():
		var tracks: Array = g[1]
		var open := 0
		@warning_ignore("shadowed_variable_base_class")
		for tr: String in tracks:
			if MusicLog.was_heard(tr):
				open += 1
		_list.add_child(_header("%s   %d / %d" % [String(g[0]), open, tracks.size()], Color(0.55, 0.85, 1.0)))
		var grid := GridContainer.new()
		grid.columns = 3
		grid.add_theme_constant_override("h_separation", 10)
		grid.add_theme_constant_override("v_separation", 8)
		_list.add_child(grid)
		@warning_ignore("shadowed_variable_base_class")
		for tr: String in tracks:
			var ok := MusicLog.was_heard(tr)
			var cell := HBoxContainer.new()
			cell.add_theme_constant_override("separation", 2)
			var b := UiStyle.make_button(MusicLog.pretty(tr).to_upper() if ok else "? ? ?", Vector2(252, 44), 15)
			b.disabled = not ok
			b.clip_text = true
			if tr == _now_playing:
				b.add_theme_color_override("font_color", Color(0.55, 0.85, 1.0))
			var t := tr
			b.pressed.connect(func() -> void: _play_track(t))
			cell.add_child(b)
			var star := UiStyle.make_button("*" if MusicLog.is_fav(tr) else "-", Vector2(44, 44), 18)
			star.disabled = not ok
			star.tooltip_text = "FAVOURITE"
			if MusicLog.is_fav(tr):
				star.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
			star.pressed.connect(func() -> void:
				var on := MusicLog.toggle_fav(t)
				star.text = "*" if on else "-"
				star.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3) if on else UiStyle.TEXT))
			cell.add_child(star)
			grid.add_child(cell)
	var ctl := HBoxContainer.new()
	ctl.alignment = BoxContainer.ALIGNMENT_CENTER
	ctl.add_theme_constant_override("separation", 10)
	var all := UiStyle.make_button("PLAY ALL" + ("  *" if _queue_mode == "all" else ""), Vector2(180, 46), 17)
	all.pressed.connect(func() -> void: _start_queue("all"))
	ctl.add_child(all)
	var shuf := UiStyle.make_button("SHUFFLE" + ("  *" if _queue_mode == "shuffle" else ""), Vector2(180, 46), 17)
	shuf.pressed.connect(func() -> void: _start_queue("shuffle"))
	ctl.add_child(shuf)
	var favs := UiStyle.make_button("FAVOURITES" + ("  *" if _queue_mode == "favs" else ""), Vector2(200, 46), 17)
	favs.disabled = MusicLog.favourites().is_empty()
	favs.pressed.connect(func() -> void: _start_queue("favs"))
	ctl.add_child(favs)
	var rnd := UiStyle.make_button("RANDOM", Vector2(150, 46), 17)
	rnd.pressed.connect(func() -> void:
		var heard: Array = Array(MusicLog.all_tracks()).filter(func(t: String) -> bool: return MusicLog.was_heard(t) and t != _now_playing)
		if not heard.is_empty():
			_play_track(String(heard.pick_random())))
	ctl.add_child(rnd)
	var nxt := UiStyle.make_button("NEXT", Vector2(140, 46), 17)
	nxt.disabled = _queue_mode == ""
	nxt.pressed.connect(_next_in_queue)
	ctl.add_child(nxt)
	var stop := UiStyle.make_button("STOP THE MUSIC", Vector2(240, 46), 17)
	stop.pressed.connect(func() -> void:
		_now_playing = ""
		_queue_mode = ""
		_queue.clear()
		SoundManager.stop_music()
		var keep := _focused_text()
		_show(1)
		_refocus(keep))
	ctl.add_child(stop)
	_list.add_child(ctl)


## A track button: plays that one track on a loop (and ends PLAY ALL / SHUFFLE).
@warning_ignore("shadowed_variable_base_class")
func _play_track(tr: String) -> void:
	_queue_mode = ""
	_queue.clear()
	_play_now(tr)


@warning_ignore("shadowed_variable_base_class")
func _play_now(tr: String) -> void:
	_now_playing = tr
	_last_pos = 0.0
	SoundManager.play_music(tr)
	if MusicLog.listened(tr) >= 20:
		Achievements.unlock("music_lover")
	if _tab != 1:
		_update_np()                                           # (the queue moved on while you look elsewhere)
		return
	var keep := _focused_text()
	_show(1)
	_refocus(keep)


## PLAY ALL (in the Music Room's order) / SHUFFLE: every track you have heard, one after another.
func _start_queue(mode: String) -> void:
	_queue.clear()
	if mode == "favs":
		_queue = MusicLog.favourites()
		_queue.shuffle()
	else:
		for g: Array in MusicLog.grouped():
			@warning_ignore("shadowed_variable_base_class")
			for tr: String in (g[1] as Array):
				if MusicLog.was_heard(tr):
					_queue.append(tr)
	if _queue.is_empty():
		return
	if mode == "shuffle":
		_queue.shuffle()
		if _queue.size() > 1 and _queue[0] == _now_playing:
			_queue.append(_queue.pop_front())                  # (not the same track again first)
	_queue_mode = mode
	_next_in_queue()


func _next_in_queue() -> void:
	if _queue_mode == "":
		return
	if _queue.is_empty():
		_start_queue(_queue_mode)                              # The end of the list: round again
		return
	_play_now(_queue.pop_front())


## The queue moves on when the track comes round to its start again (tracks loop) or stops.
func _process(_delta: float) -> void:
	if _queue_mode == "" or _now_playing == "" or (_film != null and is_instance_valid(_film)):
		return
	var c := SoundManager.music_clock()
	if (c.y > 0.0 and c.x + 1.0 < _last_pos) or (c == Vector2.ZERO and _last_pos > 3.0):
		_next_in_queue()
		return
	_last_pos = c.x


func _update_np() -> void:
	var tag := ""
	if _queue_mode == "all":
		tag = "   (ALL, %d MORE)" % _queue.size()
	elif _queue_mode == "shuffle":
		tag = "   (SHUFFLE, %d MORE)" % _queue.size()
	elif _queue_mode == "favs":
		tag = "   (FAVOURITES, %d MORE)" % _queue.size()
	_np_label.text = "NOW PLAYING:  %s%s" % [MusicLog.pretty(_now_playing).to_upper(), tag] if _now_playing != "" else ""


# ============================================================
# TORTURE SONGS (free play)
# ============================================================
func _fill_songs() -> void:
	var any := false
	for s: Array in RhythmScores.SONGS:
		if RhythmScores.unlocked(String(s[0])):
			any = true
	_info.text = "TOTAL SCORE  %d" % RhythmScores.total_score() if any else "THE MECHANISTS"
	var sp := HBoxContainer.new()
	sp.alignment = BoxContainer.ALIGNMENT_CENTER
	sp.add_theme_constant_override("separation", 10)
	sp.add_child(UiStyle.label("SPEED", 18, UiStyle.TEXT, 5))
	var speed := UiStyle.make_button(_speed_text(), Vector2(220, 44), 17)
	speed.pressed.connect(func() -> void:
		speed_i = (speed_i + 1) % SPEEDS.size()
		speed.text = _speed_text())
	sp.add_child(speed)
	sp.add_child(UiStyle.label("  START", 18, UiStyle.TEXT, 5))
	var from := UiStyle.make_button(_from_text(), Vector2(200, 44), 17)
	from.pressed.connect(func() -> void:
		from_i = (from_i + 1) % FROMS.size()
		from.text = _from_text())
	sp.add_child(from)
	var lp := UiStyle.make_button(_onoff("LOOP", practice_loop), Vector2(150, 44), 17)
	lp.tooltip_text = "PRACTICE LOOP: A QUARTER OF THE SONG FROM START, OVER AND OVER"
	lp.pressed.connect(func() -> void:
		practice_loop = not practice_loop
		lp.text = _onoff("LOOP", practice_loop))
	sp.add_child(lp)
	_list.add_child(sp)
	var st := HBoxContainer.new()
	st.alignment = BoxContainer.ALIGNMENT_CENTER
	st.add_theme_constant_override("separation", 10)
	st.add_child(UiStyle.label("SCROLL", 18, UiStyle.TEXT, 5))
	var scr := UiStyle.make_button(RhythmSettings.scroll_text(), Vector2(110, 44), 17)
	scr.pressed.connect(func() -> void:
		RhythmSettings.next_scroll()
		scr.text = RhythmSettings.scroll_text())
	st.add_child(scr)
	st.add_child(UiStyle.label("  OFFSET", 18, UiStyle.TEXT, 5))
	var off_l := UiStyle.label(RhythmSettings.offset_text(), 18, Color(0.75, 0.55, 1.0), 5)
	off_l.custom_minimum_size.x = 100
	var minus := UiStyle.make_button("-10", Vector2(70, 44), 17)
	minus.pressed.connect(func() -> void:
		RhythmSettings.set_offset(RhythmSettings.offset_ms - 10)
		off_l.text = RhythmSettings.offset_text())
	var plus := UiStyle.make_button("+10", Vector2(70, 44), 17)
	plus.pressed.connect(func() -> void:
		RhythmSettings.set_offset(RhythmSettings.offset_ms + 10)
		off_l.text = RhythmSettings.offset_text())
	st.add_child(minus)
	st.add_child(off_l)
	st.add_child(plus)
	var cal := UiStyle.make_button("CALIBRATE", Vector2(170, 44), 17)
	cal.pressed.connect(_calibrate)
	st.add_child(cal)
	_list.add_child(st)
	var md := HBoxContainer.new()
	md.alignment = BoxContainer.ALIGNMENT_CENTER
	md.add_theme_constant_override("separation", 10)
	var mir := UiStyle.make_button(_onoff("MIRROR", mod_mirror), Vector2(190, 44), 17)
	mir.pressed.connect(func() -> void:
		mod_mirror = not mod_mirror
		mir.text = _onoff("MIRROR", mod_mirror))
	md.add_child(mir)
	var hid := UiStyle.make_button(_onoff("HIDDEN", mod_hidden), Vector2(190, 44), 17)
	hid.pressed.connect(func() -> void:
		mod_hidden = not mod_hidden
		hid.text = _onoff("HIDDEN", mod_hidden))
	md.add_child(hid)
	var nf := UiStyle.make_button(_onoff("NO FAIL", mod_no_fail), Vector2(190, 44), 17)
	var sd := UiStyle.make_button(_onoff("SUDDEN DEATH", mod_sudden), Vector2(250, 44), 17)
	nf.pressed.connect(func() -> void:
		mod_no_fail = not mod_no_fail
		if mod_no_fail:
			mod_sudden = false                                    # (the two cancel each other out)
		nf.text = _onoff("NO FAIL", mod_no_fail)
		sd.text = _onoff("SUDDEN DEATH", mod_sudden))
	sd.pressed.connect(func() -> void:
		mod_sudden = not mod_sudden
		if mod_sudden:
			mod_no_fail = false
		nf.text = _onoff("NO FAIL", mod_no_fail)
		sd.text = _onoff("SUDDEN DEATH", mod_sudden))
	md.add_child(nf)
	md.add_child(sd)
	RhythmSettings.load_settings()
	var eb := UiStyle.make_button(_onoff("ERROR BAR", RhythmSettings.error_bar), Vector2(220, 44), 17)
	eb.pressed.connect(func() -> void:
		RhythmSettings.toggle_error_bar()
		eb.text = _onoff("ERROR BAR", RhythmSettings.error_bar))
	md.add_child(eb)
	_list.add_child(md)
	var lk := HBoxContainer.new()
	lk.alignment = BoxContainer.ALIGNMENT_CENTER
	lk.add_theme_constant_override("separation", 10)
	var sk := UiStyle.make_button("NOTES: " + RhythmSettings.skin_text(), Vector2(210, 44), 17)
	sk.pressed.connect(func() -> void:
		RhythmSettings.next_skin()
		sk.text = "NOTES: " + RhythmSettings.skin_text())
	lk.add_child(sk)
	var sz := UiStyle.make_button("SIZE: " + RhythmSettings.size_text(), Vector2(170, 44), 17)
	sz.pressed.connect(func() -> void:
		RhythmSettings.next_size()
		sz.text = "SIZE: " + RhythmSettings.size_text())
	lk.add_child(sz)
	var cl := UiStyle.make_button(_onoff("HIT SOUND", RhythmSettings.clap), Vector2(220, 44), 17)
	cl.pressed.connect(func() -> void:
		RhythmSettings.toggle_clap()
		cl.text = _onoff("HIT SOUND", RhythmSettings.clap))
	lk.add_child(cl)
	_list.add_child(lk)
	for s: Array in RhythmScores.SONGS:
		var id := String(s[0])
		var lv := int(s[1])
		var ok := RhythmScores.unlocked(id)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var title := String(StoryLevels.get_level(lv).get("title", id)) if ok else "? ? ?"
		var tbox := VBoxContainer.new()
		tbox.add_theme_constant_override("separation", 0)
		tbox.custom_minimum_size.x = 330
		var l := UiStyle.label(title, 19, UiStyle.TEXT if ok else UiStyle.TEXT_DIM, 5)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		tbox.add_child(l)
		if ok:
			var d := _song_info(id)
			var dl := UiStyle.label(d, 12, UiStyle.TEXT_DIM, 3)
			dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			tbox.add_child(dl)
		row.add_child(tbox)
		row.add_child(_rank_box(id, "normal", ok))
		row.add_child(_rank_box(id, "easy", ok))
		var play := UiStyle.make_button("PLAY" if ok else "LOCKED", Vector2(130, 44), 18)
		play.disabled = not ok
		play.pressed.connect(func() -> void: _free_play(id, "normal"))
		row.add_child(play)
		var easy := UiStyle.make_button("EASY", Vector2(110, 44), 16)
		easy.disabled = not ok
		easy.add_theme_color_override("font_color", Color(0.6, 1.0, 0.7))
		easy.pressed.connect(func() -> void: _free_play(id, "easy"))
		row.add_child(easy)
		var watch := UiStyle.make_button("WATCH", Vector2(100, 44), 15)
		watch.disabled = not ok or RhythmScores.ghost(id, "normal").is_empty()
		watch.tooltip_text = "WATCH YOUR BEST RUN"
		watch.pressed.connect(func() -> void: _watch_best(id))
		row.add_child(watch)
		var duet := UiStyle.make_button("DUET", Vector2(96, 44), 15)
		duet.disabled = not ok
		duet.tooltip_text = "TWO PLAYERS: ONE SINGS THE GUARDS"
		duet.add_theme_color_override("font_color", Color(0.8, 0.6, 1.0))
		duet.pressed.connect(func() -> void: _duet_play(id))
		row.add_child(duet)
		_list.add_child(row)
	var med := HBoxContainer.new()
	med.alignment = BoxContainer.ALIGNMENT_CENTER
	med.add_theme_constant_override("separation", 10)
	var open_ids := _open_songs()
	var mb := RhythmScores.best("medley", "normal")
	var ml := UiStyle.label("MEDLEY   BEST %d" % int(mb.get("score", 0)) if not mb.is_empty() else "MEDLEY", 18, Color(0.75, 0.55, 1.0), 5)
	ml.custom_minimum_size.x = 330
	ml.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	med.add_child(ml)
	var mplay := UiStyle.make_button("PLAY ALL %d" % open_ids.size() if open_ids.size() >= 2 else "LOCKED", Vector2(200, 44), 17)
	mplay.disabled = open_ids.size() < 2
	mplay.pressed.connect(func() -> void: _medley("normal"))
	med.add_child(mplay)
	var rs := UiStyle.make_button("RANDOM SONG", Vector2(180, 44), 16)
	rs.disabled = open_ids.is_empty()
	rs.pressed.connect(func() -> void: _free_play(String(open_ids.pick_random()), "normal"))
	med.add_child(rs)
	var measy := UiStyle.make_button("EASY", Vector2(110, 44), 16)
	measy.disabled = open_ids.size() < 2
	measy.add_theme_color_override("font_color", Color(0.6, 1.0, 0.7))
	measy.pressed.connect(func() -> void: _medley("easy"))
	med.add_child(measy)
	_list.add_child(med)
	var legend := UiStyle.label("S 95%+   A 90%+   B 80%+   C 70%+   D", 14, UiStyle.TEXT_DIM, 4)
	_list.add_child(legend)
	var hist := RhythmScores.history()
	if not hist.is_empty():
		_list.add_child(_header("YOUR LAST RUNS", Color(0.75, 0.55, 1.0)))
		for h: Dictionary in hist:
			var lv := RhythmScores.level_of(String(h["id"]))
			var nm := String(StoryLevels.get_level(lv).get("title", h["id"])) if lv > 0 else String(h["id"])
			var line := "%s   %s   %s%s   %d   %.1f%%   %s" % [String(h["date"]), nm, String(h["rank"]), " FC" if bool(h["fc"]) else "",
				int(h["score"]), float(h["accuracy"]), String(h["mode"]).to_upper()]
			var hl := UiStyle.label(line, 14, RhythmScores.rank_color(String(h["rank"])), 3)
			hl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			_list.add_child(hl)


func _onoff(what: String, on: bool) -> String:
	return "%s: %s" % [what, "ON" if on else "OFF"]


func _from_text() -> String:
	var f := float(FROMS[from_i])
	return "THE START" if f <= 0.0 else "%d%% IN" % roundi(f * 100.0)


func _calibrate() -> void:
	if _film != null and is_instance_valid(_film):
		return
	var c := RhythmCalibrate.new()
	c.closed.connect(func() -> void:
		_film = null
		if is_inside_tree():
			SoundManager.play_music("menu")
			if _tab == 2:
				_show(2)
				_refocus("CALIBRATE"))
	_film = c                                                    # (blocks the menu's own input while open)
	get_tree().root.add_child(c)


func _speed_text() -> String:
	var r := float(SPEEDS[speed_i])
	return "100%" if r >= 0.999 else "%d%%  (PRACTICE)" % roundi(r * 100.0)


## "S  123 450  99.1%" (or "-" before the first clear), coloured by the rank.
func _rank_box(id: String, mode: String, ok: bool) -> Control:
	var b := RhythmScores.best(id, mode)
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 170
	box.add_theme_constant_override("separation", 0)
	var head := UiStyle.label(mode.to_upper(), 11, UiStyle.TEXT_DIM, 3)
	box.add_child(head)
	var rank := String(b.get("rank", "-")) if ok else "-"
	var txt := rank
	if ok and not b.is_empty():
		txt = "%s%s   %d   %.1f%%" % [rank, " FC" if bool(b.get("fc", false)) else "", int(b.get("score", 0)), float(b.get("accuracy", 0.0))]
	var l := UiStyle.label(txt, 15, RhythmScores.rank_color(rank), 4)
	box.add_child(l)
	return box


## "DIFFICULTY 6.2   -   2:14   -   312 BARS" for a song (cached: songs are read once per visit).
var _info_cache := {}
const ChartScr := preload("res://scripts/rhythm/RhythmChart.gd")


func _song_info(id: String) -> String:
	if _info_cache.has(id):
		return String(_info_cache[id])
	var s: Dictionary = ChartScr.load_song(id)
	var txt := ""
	if not s.is_empty():
		var secs := int(ChartScr.length_sec(s))
		@warning_ignore("integer_division")
		txt = "DIFFICULTY %.1f   -   %d:%02d   -   %d BARS" % [ChartScr.difficulty_of(s), secs / 60, secs % 60, ChartScr.player_notes(s)]
	_info_cache[id] = txt
	return txt


func _open_songs() -> Array:
	var out := []
	for s: Array in RhythmScores.SONGS:
		if RhythmScores.unlocked(String(s[0])):
			out.append(String(s[0]))
	return out


## MEDLEY: every open song in story order, back to back (the speed and modifiers apply; it starts at
## the top of each song).
func _medley(mode: String) -> void:
	var ids := _open_songs()
	if ids.size() < 2:
		return
	RhythmLevel.free_play = {"id": String(ids[0]), "mode": mode, "rate": float(SPEEDS[speed_i]), "from": 0.0,
		"mirror": mod_mirror, "hidden": mod_hidden, "medley": ids, "medley_i": 0, "medley_total": 0, "medley_misses": 0}
	start_tab = 2
	LoadingScreen.goto(get_tree(), "res://scenes/RhythmLevel.tscn", "MEDLEY  1 / %d" % ids.size(), "THE MECHANISTS")


## DUET: two players on one song (the speed applies; no records).
func _duet_play(id: String) -> void:
	RhythmLevel.free_play = {"id": id, "mode": "normal", "rate": float(SPEEDS[speed_i]), "from": float(FROMS[from_i]), "duet": true}
	start_tab = 2
	LoadingScreen.goto(get_tree(), "res://scenes/RhythmLevel.tscn", "DUET", "THE MECHANISTS")


## WATCH YOUR BEST: the best NORMAL run of a song, replayed note by note (full speed, no modifiers).
func _watch_best(id: String) -> void:
	RhythmLevel.free_play = {"id": id, "mode": "normal", "rate": 1.0, "from": 0.0, "watch": true}
	start_tab = 2
	LoadingScreen.goto(get_tree(), "res://scenes/RhythmLevel.tscn", "YOUR BEST RUN", "THE MECHANISTS")


func _free_play(id: String, mode: String) -> void:
	RhythmLevel.free_play = {"id": id, "mode": mode, "rate": float(SPEEDS[speed_i]), "from": float(FROMS[from_i]),
		"mirror": mod_mirror, "hidden": mod_hidden, "loop": practice_loop, "no_fail": mod_no_fail, "sudden": mod_sudden}
	start_tab = 2
	LoadingScreen.goto(get_tree(), "res://scenes/RhythmLevel.tscn", "FREE PLAY", "THE MECHANISTS")


# ============================================================
# SOUNDS (the sound test)
# ============================================================
static var _sounds_played := {}               # Different sounds played here this run (the achievement)


## Every sound effect file's name (no extension), sorted. Works in exported games too, where the folder
## holds .import / .remap files instead of the sounds themselves.
static func sound_names() -> Array[String]:
	var seen := {}
	for f: String in DirAccess.get_files_at(SFX_DIR):
		var n := f.trim_suffix(".import").trim_suffix(".remap")
		var ext := n.get_extension()
		if ext in ["ogg", "wav", "mp3"]:
			seen[n.get_basename()] = true
	var out: Array[String] = []
	for k: String in seen:
		out.append(k)
	out.sort()
	return out


static func _sound_group(n: String) -> String:
	for g: Array in SFX_GROUPS:
		if n.begins_with(String(g[0])):
			return String(g[1])
	return "OTHER SOUNDS"


func _fill_sounds() -> void:
	var names := sound_names()
	_info.text = "%d SOUNDS" % names.size()
	var pr := HBoxContainer.new()
	pr.alignment = BoxContainer.ALIGNMENT_CENTER
	pr.add_theme_constant_override("separation", 10)
	pr.add_child(UiStyle.label("PITCH", 18, UiStyle.TEXT, 5))
	for p: Array in [[0.5, "LOW"], [1.0, "NORMAL"], [1.6, "HIGH"]]:
		var pb := UiStyle.make_button(String(p[1]) + ("  *" if is_equal_approx(sound_pitch, float(p[0])) else ""), Vector2(150, 44), 16)
		var v := float(p[0])
		pb.pressed.connect(func() -> void:
			sound_pitch = v
			_show(3))
		pr.add_child(pb)
	_list.add_child(pr)
	var groups := {}
	var order: Array[String] = []
	for g: Array in SFX_GROUPS:
		order.append(String(g[1]))
	order.append("OTHER SOUNDS")
	for n in names:
		var g := _sound_group(n)
		if not groups.has(g):
			groups[g] = []
		(groups[g] as Array).append(n)
	for g in order:
		if not groups.has(g):
			continue
		_list.add_child(_header("%s   %d" % [g, (groups[g] as Array).size()], Color(1.0, 0.6, 0.6)))
		var grid := GridContainer.new()
		grid.columns = 4
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 6)
		_list.add_child(grid)
		for n: String in groups[g]:
			var b := UiStyle.make_button(n.replace("_", " ").to_upper(), Vector2(220, 40), 14)
			b.clip_text = true
			var nm := n
			b.pressed.connect(func() -> void: _play_sound(nm))
			grid.add_child(b)


func _play_sound(n: String) -> void:
	SoundManager.play_sfx_pitched(n, sound_pitch)
	_sounds_played[n] = true
	_info.text = "%d SOUNDS   -   %d PLAYED" % [sound_names().size(), _sounds_played.size()]
	if _sounds_played.size() >= 50:
		Achievements.unlock("sound_test")


# ============================================================
# RECORDS
# ============================================================
func _fill_records() -> void:
	_info.text = "SINCE %s" % PlayRecords.first_played()
	var lv := StoryProgress.unlocked_level
	var total_lv := StoryLevels.count()
	var mus := MusicLog.progress()
	var films_open := 0
	var films_all := 0
	for f: Array in FILMS:
		if StoryCutscene.VIDEO.has(String(f[0])):
			films_all += 1
			if film_open(f):
				films_open += 1
	var songs_open := 0
	var plays := 0
	var s_ranks := 0
	var fcs := 0
	for so: Array in RhythmScores.SONGS:
		var id := String(so[0])
		if RhythmScores.unlocked(id):
			songs_open += 1
		for mode: String in ["normal", "easy"]:
			plays += RhythmScores.plays(id, mode)
			var b := RhythmScores.best(id, mode)
			if String(b.get("rank", "")) == "S":
				s_ranks += 1
			if bool(b.get("fc", false)):
				fcs += 1
	var ach := Achievements.unlocked_count()
	var ach_all := Achievements.defs().size()
	_record_section("TIME", [
		["PLAYED IN ALL", PlayRecords.duration(PlayRecords.play_time())],
		["THIS TIME", PlayRecords.duration(PlayRecords.session_time())],
		["LONGEST SITTING", PlayRecords.duration(PlayRecords.longest_session())],
		["TIMES YOU CAME BACK", str(maxi(0, PlayRecords.get_int("sessions") - 1))],
		["DAYS YOU PLAYED", str(PlayRecords.get_int("days"))],
	])
	_record_section("STORY", [
		["FURTHEST LEVEL", "%d / %d" % [mini(lv, total_lv), total_lv]],
		["LEVELS CLEARED", str(PlayRecords.get_int("story_clears"))],
	], float(mini(lv, total_lv)) / float(maxi(1, total_lv)))
	var vm := PlayRecords.get_int("versus_matches")
	var vw := PlayRecords.get_int("versus_wins")
	_record_section("VERSUS", [
		["MATCHES", str(vm)],
		["WINS", "%d%s" % [vw, ("   (%d%%)" % roundi(100.0 * float(vw) / float(vm))) if vm > 0 else ""]],
	])
	var ach_rows := [["UNLOCKED", "%d / %d" % [ach, ach_all]]]
	var by_cat := {}
	for d: Dictionary in Achievements.defs():
		var cat := String(d.get("cat", "other")).to_upper()
		if not by_cat.has(cat):
			by_cat[cat] = Vector2i.ZERO
		var v: Vector2i = by_cat[cat]
		v.y += 1
		if Achievements.is_unlocked(String(d["id"])):
			v.x += 1
		by_cat[cat] = v
	for cat: String in by_cat:
		var v: Vector2i = by_cat[cat]
		ach_rows.append(["   " + cat, "%d / %d" % [v.x, v.y]])
	_record_section("ACHIEVEMENTS", ach_rows, float(ach) / float(maxi(1, ach_all)))
	_record_section("THEATRE", [
		["FILMS OPEN", "%d / %d" % [films_open, films_all]],
		["WATCHED HERE", str(_watched().size())],
		["TIME IN THE THEATRE", PlayRecords.duration(float(PlayRecords.get_int("theatre_secs")))],
	], float(films_open) / float(maxi(1, films_all)))
	_record_section("MUSIC", [
		["TRACKS HEARD", "%d / %d" % [mus.x, mus.y]],
		["LISTENED TO HERE", str(MusicLog.listened_count())],
		["MOST PLAYED HERE", ("%s  (%dx)" % [MusicLog.pretty(MusicLog.most_played()).to_upper(), MusicLog.plays(MusicLog.most_played())]) if MusicLog.most_played() != "" else "-"],
	], float(mus.x) / float(maxi(1, mus.y)))
	var rh := PlayRecords.get_int("rhythm_hits")
	var rm := PlayRecords.get_int("rhythm_misses")
	_record_section("TORTURE SONGS", [
		["SONGS OPEN", "%d / %d" % [songs_open, RhythmScores.SONGS.size()]],
		["SONGS PLAYED (STORY + EXTRAS)", str(PlayRecords.get_int("rhythm_songs"))],
		["BARS HIT", "%d   (%d PERFECT)" % [rh, PlayRecords.get_int("rhythm_perfect")]],
		["BARS MISSED", "%d%s" % [rm, ("   (%d%% HIT)" % roundi(100.0 * float(rh) / float(rh + rm))) if rh + rm > 0 else ""]],
		["BEST COMBO EVER", str(PlayRecords.get_int("rhythm_best_combo"))],
		["DUETS", str(PlayRecords.get_int("rhythm_duets"))],
		["FREE PLAY RECORDS", str(plays)],
		["S RANKS", str(s_ranks)],
		["FULL COMBOS", str(fcs)],
		["TOTAL SCORE", str(RhythmScores.total_score())],
		["BEST MEDLEY", str(int(RhythmScores.best("medley", "normal").get("score", 0)))],
	])
	var close := UiStyle.make_button("BACK TO THE THEATRE", Vector2(300, 46), 17)   # (something to focus on a pad)
	close.pressed.connect(func() -> void: _show(0))
	_list.add_child(close)


## One block of records: a header, then "NAME ....... value" rows, and an optional progress bar (0..1).
func _record_section(title: String, rows: Array, progress: float = -1.0) -> void:
	_list.add_child(_header(title, Color(0.6, 1.0, 0.7)))
	for r: Array in rows:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var l := UiStyle.label(String(r[0]), 18, UiStyle.TEXT_DIM, 4)
		l.custom_minimum_size.x = 380
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.add_child(l)
		var v := UiStyle.label(String(r[1]), 20, UiStyle.TEXT, 5)
		v.custom_minimum_size.x = 300
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(v)
		_list.add_child(row)
	if progress >= 0.0:
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(690, 10)
		bar.show_percentage = false
		bar.min_value = 0.0
		bar.max_value = 1.0
		bar.value = clampf(progress, 0.0, 1.0)
		var fill := StyleBoxFlat.new()
		fill.bg_color = Color(0.6, 1.0, 0.7, 0.85)
		var back := StyleBoxFlat.new()
		back.bg_color = Color(1, 1, 1, 0.1)
		bar.add_theme_stylebox_override("fill", fill)
		bar.add_theme_stylebox_override("background", back)
		_list.add_child(bar)


# ============================================================
# SHARED
# ============================================================
func _header(text: String, col: Color) -> Label:
	var l := UiStyle.label(text, 18, col, 5)
	l.custom_minimum_size = Vector2(0, 34)
	l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	return l


func _first_button() -> Button:
	var stack: Array = [_list]
	while not stack.is_empty():
		var n: Node = stack.pop_front()
		for c in n.get_children():
			if c is Button and not (c as Button).disabled and not c.is_queued_for_deletion():
				return c
			stack.append(c)
	return _back


func _focused_text() -> String:
	var f := get_viewport().gui_get_focus_owner()
	return (f as Button).text if f is Button else ""


## After a list rebuild: focus the button with this text again (controller players keep their place).
func _refocus(text: String) -> void:
	if text == "":
		return
	await get_tree().process_frame
	var stack: Array = [_list]
	while not stack.is_empty():
		var n: Node = stack.pop_front()
		for c in n.get_children():
			if c is Button and (c as Button).text == text and not c.is_queued_for_deletion():
				(c as Button).grab_focus()
				return
			stack.append(c)


func _go_back() -> void:
	if _film != null and is_instance_valid(_film):
		return
	start_tab = 0
	get_tree().change_scene_to_file(CharacterRoster.MAIN_MENU)


func _unhandled_input(event: InputEvent) -> void:
	if _film != null and is_instance_valid(_film):
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause_menu"):
		get_viewport().set_input_as_handled()
		_go_back()
	elif event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo \
			and (event as InputEventKey).keycode >= KEY_1 and (event as InputEventKey).keycode < KEY_1 + TABS.size():
		get_viewport().set_input_as_handled()                                       # 1-5: straight to a tab
		_show(int((event as InputEventKey).keycode - KEY_1))
	elif event.is_action_pressed("ui_page_down") or (event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_RIGHT_SHOULDER):
		get_viewport().set_input_as_handled()
		_show((_tab + 1) % TABS.size())
	elif event.is_action_pressed("ui_page_up") or (event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_LEFT_SHOULDER):
		get_viewport().set_input_as_handled()
		_show((_tab + TABS.size() - 1) % TABS.size())
