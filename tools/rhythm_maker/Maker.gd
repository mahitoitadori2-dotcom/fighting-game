extends Control
## THE RHYTHM MAKER - Universal Beatdown's rhythm editor. Its own program (never inside the game).
## It edits the game's songs (data/rhythm/<id>.json) with the game's own shared scripts (scripts/rhythm/),
## so what you hear and see here is what the game plays.
##
## THE GRID (time goes DOWN, one row = the snap):
##   columns: the GUARD's 4 lanes | the ARCHITECT's 4 lanes (you) | EFFECTS
##   left click: place a bar (on a bar: drag down = HOLD length)      right click: delete
##   effects column: left click = add the chosen effect (or select one), right click = delete
##   wheel = scroll, Ctrl + wheel = zoom, Shift + click = move the cursor (where playing starts)
## KEYS: F6 the guards' last phrase -> the Architect (Shift+F6: all) · Space play / stop · Ctrl+S save · Ctrl+Z undo · Up / Down move the cursor · R record on / off
##   while playing: D F J K = the 4 lanes (RECORD on: they place bars for the chosen side, snapped)
## SELECTION (2026-12-04, MakerTools.gd): Alt + drag = select the bars in a box · Ctrl+A all · Esc none
##   Ctrl+C copy · Ctrl+X cut · Ctrl+V paste at the cursor · Ctrl+D duplicate after itself · Delete remove
##   Alt + Up / Down move the selection by the snap · M mirror the lanes · Tab swap guards <-> Architect
##   Q snap the selection to the grid · Ctrl+Y (or Ctrl+Shift+Z) redo
## The music's WAVEFORM runs down the left edge of the grid (WAV music only).

## Blip presets measured from FNF voices with voice_analyze.py (numbers only - no audio is used).
const PRESETS := {
	"Cyber piano - Architect (White-like)": [-8.0, -7.0, -5.0, -3.0, {"wave": "cyber", "len": 0.32, "glide": 0.0, "vib": 0.02, "vib_rate": 6.0, "noise": 0.0, "crush": 0.25, "dark": 0.4, "vol": 0.6}],
	"Cyber piano - Architect (Black-like, the Flu)": [-15.0, -18.0, -13.0, -22.0, {"wave": "cyber", "len": 0.2, "glide": -1.0, "vib": 0.35, "vib_rate": 7.0, "noise": 0.2, "crush": 0.6, "dark": 0.35, "vol": 0.7}],
	"Cyber piano - Architect (Hellclown-like)": [-19.0, -18.0, -15.0, -12.0, {"wave": "cyber", "len": 0.34, "glide": 0.6, "vib": 0.15, "vib_rate": 9.0, "noise": 0.12, "crush": 0.45, "dark": 0.3, "vol": 0.65}],
	"Dark piano - Guards (Tankman-like)": [-14.0, -10.0, -7.0, -9.0, {"wave": "piano", "len": 0.36, "glide": 0.0, "vib": 0.0, "vib_rate": 5.0, "noise": 0.0, "crush": 0.1, "dark": 0.55, "vol": 0.65}],
	"Old: White Impostor-like voice": [16.0, 17.0, 19.0, 21.0, {"wave": "voice", "len": 0.14, "glide": 0.0, "vib": 0.05, "vib_rate": 6.0, "noise": 0.05, "crush": 0.15, "dark": 0.0, "vol": 0.55}],
}
const SNAPS := [[1.0, "1/1 beat"], [0.5, "1/2"], [1.0 / 3.0, "1/3"], [0.25, "1/4"], [1.0 / 6.0, "1/6"], [0.125, "1/8"], [0.0625, "1/16"]]
const REC_KEYS := [KEY_D, KEY_F, KEY_J, KEY_K]
const PARAMS := [["note", -36.0, 36.0, 1.0, "Pitch (semitones)"], ["len", 0.03, 1.0, 0.01, "Length (s)"], ["glide", -24.0, 24.0, 0.5, "Glide (semitones)"],
	["vib", 0.0, 3.0, 0.05, "Vibrato depth"], ["vib_rate", 0.0, 20.0, 0.5, "Vibrato speed"], ["noise", 0.0, 1.0, 0.01, "Noise"],
	["crush", 0.0, 1.0, 0.01, "Crush (robot grit)"], ["dark", 0.0, 1.0, 0.01, "Dark (low-pass)"], ["vol", 0.0, 1.0, 0.01, "Volume"],
	["syl", 1.0, 4.0, 1.0, "Syllables (sing)"], ["shift", 0.5, 1.6, 0.01, "Throat size (sing)"], ["scoop", -6.0, 12.0, 0.5, "Scoop up (sing)"],
	["growl", 0.0, 1.0, 0.01, "Growl (sing)"], ["buzz", 0.0, 1.0, 0.01, "Robot buzz (sing)"], ["glitch", 0.0, 1.0, 0.01, "Glitch / the Flu (sing)"]]
const TEXT_PARAMS := [["vowels", "Vowels (a e i o u ae uh eh ee)"], ["cons", "Consonants (b d g p t k s h m n)"], ["melody", "Melody (semitones)"]]
const LANE_OWN := ["note", "vowels", "cons", "melody", "glide"]          # What each lane keeps when copying

var game_root := ""
var Chart: GDScript
var Synth: GDScript
var StageScr: GDScript
var C := {}                                    # Chart's constants
var songs_dir := ""
var song := {}
var song_path := ""
var dirty := false
var cursor := 0.0                              # Beat where playing starts
var scroll := -2.0                             # Beat at the top of the grid
var px_beat := 90.0
var snap := 0.25
var playing := false
var play_beat := 0.0
var play_t := 0.0
var recording := false
var rec_side := "player"
var fx_kind := "flash"
var sel_fx := -1
var blip_side := "player"
var blip_lane := 0
var _undo: Array = []
var _redo: Array = []
var sel: Array = []                            # The selected bars (the same Dictionaries as in song["notes"])
var clip: Array = []                           # Copied bars, beats relative to the first one
var _box_from := Vector2(-1, -1)               # Alt + drag: the selection box (grid pixels)
var _box_to := Vector2(-1, -1)
var _wave := PackedFloat32Array()              # The music's loudness per WAVE_STEP beats
var _wave_key := ""
const WAVE_STEP := 0.125
const Tools := preload("MakerTools.gd")
const Check := preload("ChartCheck.gd")        # CHART CHECK: errors / warnings / notes before testing
const Auto := preload("AutoChart.gd")          # AUTO CHART: a first draft of bars from the music
const Density := preload("DensityGraph.gd")     # The whole song at a glance (TOOLS tab)
const PLAY_RATES := [1.0, 0.75, 0.5]
const LOOPS := [0.0, 4.0, 8.0, 16.0]
var play_rate := 1.0                           # Playback speed (the music slows down with it)
var loop_len := 0.0                            # LOOP: play cursor .. cursor + loop_len over and over (0 = off)
var _taps: Array[float] = []                   # TAP TEMPO: the last taps (seconds)
## BOOKMARKS: beats you marked in a song (B), to jump between with [ and ]. Kept per song in the Maker's
## own user://maker_marks.cfg - never in the song file, so the game never sees them.
const MARKS_SAVE := "user://maker_marks.cfg"
var marks: Array[float] = []
## SNAP COLOURS (the TOOLS tab): bars coloured by WHERE they sit instead of by lane - on the beat white,
## 1/2 red, 1/4 blue, 1/3 or 1/6 purple, 1/8 yellow, finer grey. Off-beat mistakes stand out at once.
var snap_colours := false
const SNAP_COLS := [[1.0, Color(0.95, 0.95, 0.95)], [0.5, Color(1.0, 0.35, 0.35)], [0.25, Color(0.35, 0.6, 1.0)],
	[1.0 / 3.0, Color(0.75, 0.45, 1.0)], [1.0 / 6.0, Color(0.75, 0.45, 1.0)], [0.125, Color(1.0, 0.85, 0.3)]]


static func snap_colour(b: float) -> Color:
	for sc: Array in SNAP_COLS:
		var d := float(sc[0])
		if absf(b / d - roundf(b / d)) < 0.01:
			return sc[1]
	return Color(0.55, 0.55, 0.55)
var _tap_bpm := 0.0
var _onsets: Array = []
var _onsets_key := ""
var _drag_note := -1
var _last_beat := 0.0
var _flash := {}                               # "side:lane" -> time
var _players: Array[AudioStreamPlayer] = []
var _pi := 0
var _music: AudioStreamPlayer
var _test                                      # The TEST PLAY (RhythmStage) while open
var _test_box: Control

# UI
var grid: Control
var ui := {}
var status: Label


func _ready() -> void:
	game_root = ProjectSettings.globalize_path("res://").path_join("../..").simplify_path()
	var sd := game_root.path_join("scripts/rhythm")
	if not FileAccess.file_exists(sd.path_join("RhythmChart.gd")):
		var err := Label.new()
		err.text = "Can't find the game at %s\n(the Rhythm Maker must stay in fighting-game/tools/rhythm_maker)" % game_root
		add_child(err)
		return
	Chart = load(sd.path_join("RhythmChart.gd"))
	Synth = load(sd.path_join("RhythmSynth.gd"))
	StageScr = load(sd.path_join("RhythmStage.gd"))
	C = Chart.get_script_constant_map()
	songs_dir = game_root.path_join("data/rhythm")
	DirAccess.make_dir_recursive_absolute(songs_dir)
	for i in 12:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_music = AudioStreamPlayer.new()
	add_child(_music)
	_build_ui()
	_refresh_song_list()
	var ids := _song_ids()
	if ids.is_empty():
		_new_song("song_1", "chair")
	else:
		_open(ids[0])
	if "--selftest" in OS.get_cmdline_user_args():
		_selftest.call_deferred()


## Closing the window saves the song you are working on (only when something changed).
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and dirty and not song.is_empty():
		_save()


# ============================================================
# UI
# ============================================================
func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.09, 0.08, 0.12)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 4)
	add_child(root)
	# Row 1: the song
	var r1 := HBoxContainer.new()
	root.add_child(r1)
	_lbl(r1, " SONG")
	ui["songs"] = OptionButton.new()
	(ui["songs"] as OptionButton).custom_minimum_size.x = 170
	(ui["songs"] as OptionButton).item_selected.connect(func(i: int) -> void: _open((ui["songs"] as OptionButton).get_item_text(i)))
	r1.add_child(ui["songs"])
	_btn(r1, "NEW", _ask_new)
	_btn(r1, "SAVE (Ctrl+S)", _save)
	_btn(r1, "TEST PLAY", _test_play.bind(false))
	_btn(r1, "WATCH", _test_play.bind(true))
	_lbl(r1, "  Title")
	ui["title"] = _line(r1, 200, func(v: String) -> void: _set_field("title", v))
	_lbl(r1, "  Torture")
	ui["stage"] = OptionButton.new()
	for st: String in C["STAGES"]:
		(ui["stage"] as OptionButton).add_item(String(C["STAGE_NAMES"][st]))
	(ui["stage"] as OptionButton).item_selected.connect(func(i: int) -> void: _set_field("stage", String(C["STAGES"][i])))
	r1.add_child(ui["stage"])
	_lbl(r1, "  BPM")
	ui["bpm"] = _spin(r1, 30, 400, 0.5, func(v: float) -> void: _set_field("bpm", v))
	_lbl(r1, "  Beats")
	ui["length"] = _spin(r1, 4, 2000, 1, func(v: float) -> void: _set_field("length", v))
	_lbl(r1, "  Offset s")
	ui["offset"] = _spin(r1, -5, 30, 0.01, func(v: float) -> void: _set_field("offset", v))
	_lbl(r1, "  Scroll")
	ui["speed"] = _spin(r1, 0.3, 4, 0.05, func(v: float) -> void: _set_field("speed", v))
	# Row 2: editing
	var r2 := HBoxContainer.new()
	root.add_child(r2)
	_lbl(r2, " SNAP")
	ui["snap"] = OptionButton.new()
	for s: Array in SNAPS:
		(ui["snap"] as OptionButton).add_item(String(s[1]))
	(ui["snap"] as OptionButton).select(3)
	(ui["snap"] as OptionButton).item_selected.connect(func(i: int) -> void: snap = float(SNAPS[i][0]); grid.queue_redraw())
	r2.add_child(ui["snap"])
	ui["play"] = _btn(r2, "PLAY (Space)", _toggle_play)
	ui["metro"] = CheckBox.new()
	(ui["metro"] as CheckBox).text = "Metronome"
	(ui["metro"] as CheckBox).button_pressed = true
	r2.add_child(ui["metro"])
	_lbl(r2, " SPEED")
	ui["rate"] = OptionButton.new()
	for r: float in PLAY_RATES:
		(ui["rate"] as OptionButton).add_item("%d%%" % roundi(r * 100.0))
	(ui["rate"] as OptionButton).item_selected.connect(func(i: int) -> void:
		play_rate = float(PLAY_RATES[i])
		_music.pitch_scale = play_rate)
	r2.add_child(ui["rate"])
	_lbl(r2, " LOOP")
	ui["loop"] = OptionButton.new()
	for l: float in LOOPS:
		(ui["loop"] as OptionButton).add_item("off" if l <= 0.0 else "%d beats" % int(l))
	(ui["loop"] as OptionButton).item_selected.connect(func(i: int) -> void: loop_len = float(LOOPS[i]))
	r2.add_child(ui["loop"])
	ui["rec"] = CheckButton.new()
	(ui["rec"] as CheckButton).text = "RECORD (R)"
	(ui["rec"] as CheckButton).toggled.connect(func(on: bool) -> void: recording = on)
	r2.add_child(ui["rec"])
	_lbl(r2, " for")
	ui["rec_side"] = OptionButton.new()
	(ui["rec_side"] as OptionButton).add_item("the ARCHITECT (you)")
	(ui["rec_side"] as OptionButton).add_item("the GUARDS")
	(ui["rec_side"] as OptionButton).item_selected.connect(func(i: int) -> void: rec_side = "player" if i == 0 else "guard")
	r2.add_child(ui["rec_side"])
	_lbl(r2, "   Effect to place")
	ui["fx_kind"] = OptionButton.new()
	for k: String in C["EFFECTS"]:
		(ui["fx_kind"] as OptionButton).add_item(k)
	(ui["fx_kind"] as OptionButton).item_selected.connect(func(i: int) -> void: fx_kind = (ui["fx_kind"] as OptionButton).get_item_text(i))
	r2.add_child(ui["fx_kind"])
	_lbl(r2, "   Music file")
	ui["music"] = _line(r2, 260, func(v: String) -> void: _set_field("music", v))
	(ui["music"] as LineEdit).placeholder_text = "res://audio/music/....wav (later)"
	# Middle: the grid + the side panel
	var mid := HBoxContainer.new()
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(mid)
	grid = Control.new()
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.clip_contents = true
	grid.mouse_filter = Control.MOUSE_FILTER_STOP
	grid.focus_mode = Control.FOCUS_CLICK
	grid.draw.connect(_draw_grid)
	grid.gui_input.connect(_grid_input)
	mid.add_child(grid)
	var side := TabContainer.new()
	side.custom_minimum_size.x = 360
	mid.add_child(side)
	_build_blip_tab(side)
	_build_fx_tab(side)
	_build_tools_tab(side)
	_build_help_tab(side)
	status = Label.new()
	status.text = ""
	root.add_child(status)


func _lbl(p: Control, t: String) -> Label:
	var l := Label.new()
	l.text = t
	p.add_child(l)
	return l


func _btn(p: Control, t: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	p.add_child(b)
	return b


func _line(p: Control, w: float, cb: Callable) -> LineEdit:
	var l := LineEdit.new()
	l.custom_minimum_size.x = w
	l.text_changed.connect(cb)
	p.add_child(l)
	return l


func _spin(p: Control, lo: float, hi: float, step: float, cb: Callable) -> SpinBox:
	var s := SpinBox.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.custom_minimum_size.x = 90
	s.value_changed.connect(cb)
	p.add_child(s)
	return s


func _build_blip_tab(tabs: TabContainer) -> void:
	var v := VBoxContainer.new()
	v.name = "BLIPS"
	tabs.add_child(v)
	_lbl(v, "The sound each lane makes when it is hit.")
	var h := HBoxContainer.new()
	v.add_child(h)
	ui["b_side"] = OptionButton.new()
	(ui["b_side"] as OptionButton).add_item("ARCHITECT (you)")
	(ui["b_side"] as OptionButton).add_item("GUARDS")
	(ui["b_side"] as OptionButton).item_selected.connect(func(i: int) -> void: blip_side = "player" if i == 0 else "guard"; _show_blip())
	h.add_child(ui["b_side"])
	ui["b_lane"] = OptionButton.new()
	for i in 4:
		(ui["b_lane"] as OptionButton).add_item("Lane %d  %s" % [i + 1, String(C["LANE_NAMES"][i])])
	(ui["b_lane"] as OptionButton).item_selected.connect(func(i: int) -> void: blip_lane = i; _show_blip())
	h.add_child(ui["b_lane"])
	var hw := HBoxContainer.new()
	v.add_child(hw)
	_lbl(hw, "Voice")
	ui["b_wave"] = OptionButton.new()
	for w: String in Synth.get_script_constant_map()["WAVES"]:
		(ui["b_wave"] as OptionButton).add_item(w)
	(ui["b_wave"] as OptionButton).item_selected.connect(func(i: int) -> void: _blip_set("wave", (ui["b_wave"] as OptionButton).get_item_text(i)))
	hw.add_child(ui["b_wave"])
	for p: Array in PARAMS:
		var row := HBoxContainer.new()
		v.add_child(row)
		var l := _lbl(row, String(p[4]))
		l.custom_minimum_size.x = 140
		var sl := HSlider.new()
		sl.min_value = float(p[1])
		sl.max_value = float(p[2])
		sl.step = float(p[3])
		sl.custom_minimum_size.x = 140
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var val := Label.new()
		val.custom_minimum_size.x = 44
		var key := String(p[0])
		sl.value_changed.connect(func(x: float) -> void: val.text = str(snappedf(x, 0.01)); _blip_set(key, x))
		sl.drag_ended.connect(func(_c: bool) -> void: _audition())
		row.add_child(sl)
		row.add_child(val)
		ui["b_" + key] = sl
	for tp: Array in TEXT_PARAMS:
		var trow := HBoxContainer.new()
		v.add_child(trow)
		var tl := _lbl(trow, String(tp[1]))
		tl.custom_minimum_size.x = 140
		var le := LineEdit.new()
		le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var tkey := String(tp[0])
		le.text_submitted.connect(func(x: String) -> void: _blip_set(tkey, x); _audition())
		le.focus_exited.connect(func() -> void: _blip_set(tkey, le.text))
		trow.add_child(le)
		ui["b_" + tkey] = le
	var hb := HBoxContainer.new()
	v.add_child(hb)
	_btn(hb, "HEAR IT", _audition)
	_btn(hb, "HEAR ALL 4", _audition_all)
	var hb2 := HBoxContainer.new()
	v.add_child(hb2)
	_btn(hb2, "Copy to all 4 lanes", _blip_copy_all)
	_btn(hb2, "Reset this lane", _blip_reset)
	_lbl(v, "Copied lanes keep their own pitch, vowels, consonants and melody.")
	var hp := HBoxContainer.new()
	v.add_child(hp)
	_lbl(hp, "Preset (all 4 lanes)")
	var pr := OptionButton.new()
	pr.add_item("-")
	for k: String in (C["VOICES"] as Dictionary):
		pr.add_item(k)
	for k: String in PRESETS:
		pr.add_item(k)
	pr.item_selected.connect(func(i: int) -> void:
		if i > 0:
			_apply_preset(pr.get_item_text(i))
			pr.select(0))
	hp.add_child(pr)


func _build_fx_tab(tabs: TabContainer) -> void:
	var v := VBoxContainer.new()
	v.name = "EFFECT"
	tabs.add_child(v)
	ui["fx_info"] = _lbl(v, "Click an effect in the EFFECTS column.")
	var rows := [["Beat", 0.0, 4000.0, 0.0625, "b"], ["Length (beats)", 0.05, 64.0, 0.05, "d"], ["Strength", 0.0, 1.0, 0.01, "v"]]
	for r: Array in rows:
		var h := HBoxContainer.new()
		v.add_child(h)
		var l := _lbl(h, String(r[0]))
		l.custom_minimum_size.x = 120
		var sp := SpinBox.new()
		sp.min_value = float(r[1])
		sp.max_value = float(r[2])
		sp.step = float(r[3])
		var key := String(r[4])
		sp.value_changed.connect(func(x: float) -> void: _fx_set(key, x))
		h.add_child(sp)
		ui["fx_" + key] = sp
	var hc := HBoxContainer.new()
	v.add_child(hc)
	_lbl(hc, "Colour")
	ui["fx_c"] = ColorPickerButton.new()
	(ui["fx_c"] as ColorPickerButton).custom_minimum_size = Vector2(80, 30)
	(ui["fx_c"] as ColorPickerButton).color_changed.connect(func(c: Color) -> void: _fx_set("c", "#" + c.to_html(false)))
	hc.add_child(ui["fx_c"])
	var ht := HBoxContainer.new()
	v.add_child(ht)
	_lbl(ht, "Text")
	ui["fx_t"] = _line(ht, 220, func(s: String) -> void: _fx_set("t", s))
	_btn(v, "DELETE THIS EFFECT", _fx_delete)
	_lbl(v, "\nEffects:")
	for k: String in C["EFFECTS"]:
		var l2 := _lbl(v, "  %s - %s" % [k, String(C["EFFECTS"][k])])
		l2.add_theme_font_size_override("font_size", 12)


func _build_help_tab(tabs: TabContainer) -> void:
	var v := VBoxContainer.new()
	v.name = "HELP"
	tabs.add_child(v)
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 340
	l.text = """THE GRID - time goes down.
Left: the GUARDS' 4 lanes (they play them perfectly).
Middle: the ARCHITECT's 4 lanes (the player).
Right: EFFECTS.

Left click: place a bar. Drag a bar down: hold.
Right click: delete.
Shift + click: move the cursor (playing starts there).
Wheel: scroll.  Ctrl + wheel: zoom.

Space: play / stop.  Up / Down: move the cursor.
SPEED: play slower (the music too).  LOOP: replay a few
beats from the cursor over and over while you chart.
T: TAP TEMPO - tap along to find the BPM.
B: bookmark the cursor's beat.  [ / ]: jump between them.
R: record on / off. While playing with RECORD on,
D F J K place bars for the chosen side (snapped).
Without RECORD, D F J K just play the sounds.

F6: copy the guards' last phrase onto the Architect,
right after it ends (FNF call and response).
Shift+F6: do that for EVERY guard phrase.

Ctrl+S: save (straight into the game's songs).
Closing the window also saves.
Ctrl+Z: undo.  Ctrl+Y (or Ctrl+Shift+Z): redo.

MANY BARS AT ONCE:
Alt + drag: select the bars in a box
(Shift: add to the selection).  Ctrl+A: all.  Esc: none.
Ctrl+C / Ctrl+X: copy / cut.  Ctrl+V: paste at the cursor.
Ctrl+D: duplicate right after itself.  Delete: remove.
Alt + Up / Down: move the selection by the snap.
M: mirror the lanes.  S: shuffle them (chords kept).
Tab: swap guards <-> Architect.
Q: snap the selection to the grid.
More in the TOOLS tab (stats, half / double time...).

AUTO CHART (TOOLS tab): bars from the music's own
hits, from the cursor on - a first draft to fix by hand.

The blue strip on the left: the music (WAV only).

TEST PLAY: play it like the game (D F J K / arrows).
WATCH: the Architect plays it by himself.
Esc closes the test."""
	v.add_child(l)


# ============================================================
# SONGS
# ============================================================
func _song_ids() -> Array[String]:
	var out: Array[String] = []
	for f in DirAccess.get_files_at(songs_dir):
		if f.ends_with(".json"):
			out.append(f.get_basename())
	out.sort()
	return out


func _refresh_song_list() -> void:
	var ob := ui["songs"] as OptionButton
	ob.clear()
	var ids := _song_ids()
	for i in ids.size():
		ob.add_item(ids[i])
		if songs_dir.path_join(ids[i] + ".json") == song_path:
			ob.select(i)


func _open(id: String) -> void:
	if dirty:
		_save()
	_stop()
	song_path = songs_dir.path_join(id + ".json")
	var s: Dictionary = Chart.load_file(song_path)
	if s.is_empty():
		s = Chart.default_song(id)
	song = s
	_undo.clear()
	_redo.clear()
	sel.clear()
	_wave = PackedFloat32Array()
	_wave_key = ""
	dirty = false
	cursor = 0.0
	scroll = -2.0
	sel_fx = -1
	_sync_ui()
	_refresh_song_list()
	_refresh_stats()
	_load_marks()
	_say("Opened %s" % id)


func _ask_new() -> void:
	var d := AcceptDialog.new()
	d.title = "New song"
	var v := VBoxContainer.new()
	var id := LineEdit.new()
	id.placeholder_text = "id, like chair_1"
	v.add_child(id)
	var st := OptionButton.new()
	for s: String in C["STAGES"]:
		st.add_item(String(C["STAGE_NAMES"][s]))
	v.add_child(st)
	d.add_child(v)
	d.confirmed.connect(func() -> void:
		var clean := id.text.strip_edges().to_lower().replace(" ", "_")
		if clean != "":
			_new_song(clean, String(C["STAGES"][st.selected])))
	add_child(d)
	d.popup_centered(Vector2i(320, 140))


func _new_song(id: String, stage: String) -> void:
	if dirty:
		_save()
	song = Chart.default_song(id, stage)
	song_path = songs_dir.path_join(id + ".json")
	_save()
	_open(id)


func _save() -> void:
	if song.is_empty() or song_path == "":
		return
	var e: int = Chart.save_file(song_path, song)
	dirty = e != OK
	_say(("Saved %s" % song_path.get_file()) if e == OK else ("SAVE FAILED (%d)" % e))
	_refresh_song_list()


func _set_field(key: String, v: Variant) -> void:
	if song.is_empty() or song.get(key) == v:
		return
	song[key] = v
	dirty = true
	grid.queue_redraw()


func _sync_ui() -> void:
	(ui["title"] as LineEdit).text = String(song["title"])
	(ui["stage"] as OptionButton).select(maxi(0, (C["STAGES"] as Array).find(String(song["stage"]))))
	(ui["bpm"] as SpinBox).set_value_no_signal(float(song["bpm"]))
	(ui["length"] as SpinBox).set_value_no_signal(float(song["length"]))
	(ui["offset"] as SpinBox).set_value_no_signal(float(song["offset"]))
	(ui["speed"] as SpinBox).set_value_no_signal(float(song["speed"]))
	(ui["music"] as LineEdit).text = String(song["music"])
	_show_blip()
	_show_fx()
	grid.queue_redraw()


func _snapshot() -> String:
	return JSON.stringify({"n": song["notes"], "e": song["effects"]})


func _push_undo() -> void:
	_undo.append(_snapshot())
	if _undo.size() > 200:
		_undo.pop_front()
	_redo.clear()                                   # A new change: what was undone can't come back
	dirty = true
	_refresh_stats.call_deferred()                  # (after the change itself)


func _restore(snap_txt: String) -> void:
	var d: Dictionary = JSON.parse_string(snap_txt)
	song["notes"] = d["n"]
	song["effects"] = d["e"]
	sel.clear()                                     # (the restored bars are new Dictionaries)
	sel_fx = -1
	_show_fx()
	_refresh_stats()
	grid.queue_redraw()


func _do_undo() -> void:
	if _undo.is_empty():
		_say("Nothing to undo")
		return
	_redo.append(_snapshot())
	_restore(String(_undo.pop_back()))
	dirty = true
	_say("Undo  (%d more)" % _undo.size())


func _do_redo() -> void:
	if _redo.is_empty():
		_say("Nothing to redo")
		return
	_undo.append(_snapshot())
	_restore(String(_redo.pop_back()))
	dirty = true
	_say("Redo  (%d more)" % _redo.size())


func _say(t: String) -> void:
	status.text = "  " + t + ("   (not saved)" if dirty else "")


# ============================================================
# BLIPS
# ============================================================
func _blip() -> Dictionary:
	return (song["blips"][blip_side] as Array)[blip_lane]


func _show_blip() -> void:
	if song.is_empty():
		return
	var b := _blip()
	var waves: Array = Synth.get_script_constant_map()["WAVES"]
	(ui["b_wave"] as OptionButton).select(maxi(0, waves.find(String(b["wave"]))))
	for p: Array in PARAMS:
		(ui["b_" + String(p[0])] as HSlider).set_value_no_signal(float(b.get(String(p[0]), 1.0 if String(p[0]) in ["syl", "shift"] else 0.0)))
	for tp: Array in TEXT_PARAMS:
		(ui["b_" + String(tp[0])] as LineEdit).text = String(b.get(String(tp[0]), ""))


func _blip_set(k: String, v: Variant) -> void:
	_blip()[k] = v
	dirty = true


func _blip_copy_all() -> void:
	var b := _blip()
	for l in 4:
		if l == blip_lane:
			continue
		var o: Dictionary = (song["blips"][blip_side] as Array)[l]
		var nb := b.duplicate()
		for k: String in LANE_OWN:
			if o.has(k):
				nb[k] = o[k]
		song["blips"][blip_side][l] = nb
	dirty = true
	_say("Copied to all 4 lanes")


func _apply_preset(name: String) -> void:
	if (C["VOICES"] as Dictionary).has(name):
		for l in 4:
			song["blips"][blip_side][l] = Chart.voice_blip(name, l)
		dirty = true
		_show_blip()
		_audition_all()
		_say("Voice: " + name)
		return
	var p: Array = PRESETS[name]
	for l in 4:
		var d: Dictionary = (p[4] as Dictionary).duplicate()
		d["note"] = float(p[l])
		song["blips"][blip_side][l] = d
	dirty = true
	_show_blip()
	_audition_all()
	_say("Preset: " + name)


func _blip_reset() -> void:
	song["blips"][blip_side][blip_lane] = Chart.default_blip(blip_side, blip_lane)
	dirty = true
	_show_blip()
	_audition()


func _audition() -> void:
	_play(Synth.make(_blip()))


func _audition_all() -> void:
	for l in 4:
		get_tree().create_timer(0.22 * l).timeout.connect(func() -> void: _play(Synth.make((song["blips"][blip_side] as Array)[l])))


func _play(s: AudioStream) -> void:
	var p := _players[_pi]
	_pi = (_pi + 1) % _players.size()
	p.stream = s
	p.play()


# ============================================================
# EFFECTS
# ============================================================
func _show_fx() -> void:
	var fxs: Array = song.get("effects", [])
	if sel_fx < 0 or sel_fx >= fxs.size():
		(ui["fx_info"] as Label).text = "Click an effect in the EFFECTS column."
		return
	var e: Dictionary = fxs[sel_fx]
	(ui["fx_info"] as Label).text = "%s  -  %s" % [String(e["k"]), String(C["EFFECTS"].get(String(e["k"]), ""))]
	(ui["fx_b"] as SpinBox).set_value_no_signal(float(e["b"]))
	(ui["fx_d"] as SpinBox).set_value_no_signal(float(e.get("d", 1.0)))
	(ui["fx_v"] as SpinBox).set_value_no_signal(float(e.get("v", 1.0)))
	(ui["fx_c"] as ColorPickerButton).color = Chart.color_of(String(e.get("c", "")), Color.WHITE)
	(ui["fx_t"] as LineEdit).text = String(e.get("t", ""))


func _fx_set(k: String, v: Variant) -> void:
	var fxs: Array = song["effects"]
	if sel_fx < 0 or sel_fx >= fxs.size():
		return
	fxs[sel_fx][k] = v
	dirty = true
	grid.queue_redraw()


func _fx_delete() -> void:
	var fxs: Array = song["effects"]
	if sel_fx < 0 or sel_fx >= fxs.size():
		return
	_push_undo()
	fxs.remove_at(sel_fx)
	sel_fx = -1
	_show_fx()
	grid.queue_redraw()


# ============================================================
# THE GRID
# ============================================================
func _col_w() -> float:
	return minf(70.0, (grid.size.x - 80.0) / 10.5)


## Column x (left edge): 0-3 guard, 4-7 player, 8 effects.
func _col_x(col: int) -> float:
	var w := _col_w()
	var x := 60.0 + float(col) * w
	if col >= 4:
		x += w * 0.5
	if col >= 8:
		x += w * 0.5
	return x


func _col_at(x: float) -> int:
	for c in 9:
		var x0 := _col_x(c)
		if x >= x0 and x < x0 + _col_w() * (1.5 if c == 8 else 1.0):
			return c
	return -1


func _beat_at(y: float) -> float:
	return scroll + y / px_beat


func _y_of(b: float) -> float:
	return (b - scroll) * px_beat


func _snapped(b: float) -> float:
	return maxf(0.0, round(b / snap) * snap)


func _draw_grid() -> void:
	if song.is_empty():
		return
	var g := grid
	var h := g.size.y
	var w := _col_w()
	var font := ThemeDB.fallback_font
	g.draw_rect(Rect2(Vector2.ZERO, g.size), Color(0.06, 0.055, 0.08))
	# Column backgrounds
	for c in 9:
		var cw := w * (1.5 if c == 8 else 1.0)
		var col := Color(0.12, 0.09, 0.16) if c < 4 else (Color(0.08, 0.13, 0.10) if c < 8 else Color(0.13, 0.11, 0.07))
		g.draw_rect(Rect2(_col_x(c), 0, cw - 2, h), col)
	var b0 := floorf(scroll)
	var b1 := _beat_at(h) + 1.0
	var slen := float(song["length"])
	# Rows: the snap (faint), beats, bars of 4 (numbered)
	var sb := b0
	while sb <= b1:
		var y := _y_of(sb)
		var on_beat := absf(sb - round(sb)) < 0.001
		var on_bar := on_beat and int(round(sb)) % 4 == 0
		var lc := Color(1, 1, 1, 0.5) if on_bar else (Color(1, 1, 1, 0.22) if on_beat else Color(1, 1, 1, 0.07))
		g.draw_line(Vector2(_col_x(0), y), Vector2(_col_x(8) + w * 1.5, y), lc, 2.0 if on_bar else 1.0)
		if on_bar:
			g.draw_string(font, Vector2(6, y + 5), str(int(round(sb))), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, 0.7))
		sb += snap
	g.draw_rect(Rect2(0, _y_of(slen), g.size.x, 3), Color(1.0, 0.3, 0.3, 0.7))          # The end of the song
	# Headers
	g.draw_string(font, Vector2(_col_x(0), 14), "GUARDS", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.75, 0.55, 1.0))
	g.draw_string(font, Vector2(_col_x(4), 14), "ARCHITECT (you)", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.5, 1.0, 0.55))
	g.draw_string(font, Vector2(_col_x(8), 14), "EFFECTS", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.8, 0.4))
	# The bars
	var cols: Array = C["LANE_COLS"]
	for n: Dictionary in song["notes"]:
		var b := float(n["b"])
		var hh := float(n.get("h", 0.0))
		if b + hh < b0 - 1.0 or b > b1:
			continue
		var c2 := int(n["l"]) + (4 if String(n["s"]) == "player" else 0)
		var x := _col_x(c2)
		var y2 := _y_of(b)
		var lcol: Color = snap_colour(b) if snap_colours else cols[int(n["l"])]
		if String(n["s"]) == "guard":
			lcol = lcol.darkened(0.25)
		var key := "%s:%d" % [String(n["s"]), int(n["l"])]
		if _flash.has(key) and float(_flash[key]) > 0.0:
			lcol = lcol.lightened(0.6)
		if hh > 0.0:
			g.draw_rect(Rect2(x + w * 0.38, y2, w * 0.24, hh * px_beat), Color(lcol.r, lcol.g, lcol.b, 0.55))
		if not sel.is_empty() and Tools.has_note(sel, n):
			g.draw_rect(Rect2(x + 3.0, y2 - minf(w * 0.32, 14.0) - 4.0, w - 8.0, minf(w * 0.64, 28.0) + 8.0), Color(1, 1, 1, 0.9), false, 2.0)
		Chart.draw_shape(g, int(n["l"]), Vector2(x + w * 0.5 - 1.0, y2), minf(w * 0.32, 14.0), lcol)
	# Effects
	var fxs: Array = song["effects"]
	for i in fxs.size():
		var e: Dictionary = fxs[i]
		var y3 := _y_of(float(e["b"]))
		if y3 < -20 or y3 > h + 20:
			continue
		var dl := float(e.get("d", 1.0)) * px_beat
		var sel := i == sel_fx
		g.draw_rect(Rect2(_col_x(8) + 2, y3, w * 1.5 - 6, maxf(3.0, dl)), Color(1.0, 0.75, 0.3, 0.18 if not sel else 0.4))
		g.draw_rect(Rect2(_col_x(8) + 2, y3 - 8, w * 1.5 - 6, 16), Color(1.0, 0.8, 0.35) if sel else Color(0.75, 0.55, 0.25))
		g.draw_string(font, Vector2(_col_x(8) + 6, y3 + 5), String(e["k"]), HORIZONTAL_ALIGNMENT_LEFT, w * 1.5 - 10, 12, Color(0, 0, 0))
	# The music's waveform (left edge) and the selection box
	_ensure_wave()
	Tools.draw_wave(g, _wave, WAVE_STEP, 30.0, 26.0, _y_of, b0, b1)
	if _box_from.x >= 0.0:
		var r := Rect2(_box_from, _box_to - _box_from).abs()
		g.draw_rect(r, Color(0.5, 0.8, 1.0, 0.12))
		g.draw_rect(r, Color(0.5, 0.8, 1.0, 0.8), false, 1.5)
	# Bookmarks, cursor + playhead
	for mb in marks:
		var my := _y_of(mb)
		if my >= 0.0 and my <= h:
			g.draw_line(Vector2(0, my), Vector2(g.size.x, my), Color(1.0, 0.55, 0.9, 0.55), 1.0)
			g.draw_colored_polygon(PackedVector2Array([Vector2(0, my - 6), Vector2(10, my), Vector2(0, my + 6)]), Color(1.0, 0.55, 0.9))
	g.draw_line(Vector2(0, _y_of(cursor)), Vector2(g.size.x, _y_of(cursor)), Color(0.4, 0.8, 1.0, 0.8), 2.0)
	if playing:
		g.draw_line(Vector2(0, _y_of(play_beat)), Vector2(g.size.x, _y_of(play_beat)), Color(1.0, 0.3, 0.3), 3.0)
	var info := "%s  |  %s  |  %.1f BPM  |  bars: %d (guards %d, you %d)  |  effects: %d  |  cursor beat %.2f%s" % [
		String(song["id"]), String(C["STAGE_NAMES"].get(String(song["stage"]), "")), float(song["bpm"]), (song["notes"] as Array).size(),
		_count("guard"), _count("player"), fxs.size(), cursor, ("   ● RECORDING" if recording else "") + ("   |  %d selected" % sel.size() if not sel.is_empty() else "")]
	g.draw_string(font, Vector2(_col_x(8) + w * 1.6, 20), info, HORIZONTAL_ALIGNMENT_LEFT, g.size.x - _col_x(8) - w * 1.7, 13, Color(1, 1, 1, 0.75))
	_draw_mini_stage(g)


func _count(side: String) -> int:
	var k := 0
	for n: Dictionary in song["notes"]:
		if String(n["s"]) == side:
			k += 1
	return k


## A small live picture of the torture (right of the grid): the guard and the Architect, posing with the bars.
func _draw_mini_stage(g: Control) -> void:
	var art: GDScript = StageScr.get_script_constant_map()["Art"]
	var x0 := _col_x(8) + _col_w() * 1.6
	var area := Rect2(x0, 40, g.size.x - x0 - 10, g.size.y - 50)
	if area.size.x < 200:
		return
	var t := Time.get_ticks_msec() / 1000.0
	g.draw_rect(area, Color(0.07, 0.06, 0.1))
	var s := minf(area.size.y / 900.0, area.size.x / 1100.0) * 0.9
	var stage := String(song["stage"])
	var gp := _pose_now("guard")
	var pp := _pose_now("player")
	art.set("beat", t * float(song["bpm"]) / 60.0)                      # The idle bop, at the song's tempo
	art.set("flu", float(((song["blips"]["player"] as Array)[0] as Dictionary).get("glitch", 0.0)))
	g.draw_set_transform(area.position + Vector2(area.size.x * 0.25, area.size.y * 0.92), 0.0, Vector2(s, s))
	art.draw_guard(g, stage, gp, t)
	g.draw_set_transform(area.position + Vector2(area.size.x * 0.68, area.size.y * 0.92), 0.0, Vector2(s, s))
	art.draw_architect(g, stage, pp, t, 0.0)
	g.draw_set_transform_matrix(Transform2D.IDENTITY)


func _pose_now(side: String) -> String:
	for l in 4:
		var k := "%s:%d" % [side, l]
		if _flash.has(k) and float(_flash[k]) > 0.0:
			return String(C["LANE_NAMES"][l]).to_lower()
	return "idle"


func _grid_input(event: InputEvent) -> void:
	if song.is_empty():
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and (mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN):
			var dir := -1.0 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0
			if mb.ctrl_pressed:
				px_beat = clampf(px_beat * (1.15 if dir < 0.0 else 1.0 / 1.15), 20.0, 400.0)
			else:
				scroll = maxf(-4.0, scroll + dir * 2.0 * 90.0 / px_beat)
			grid.queue_redraw()
			return
		var col := _col_at(mb.position.x)
		var b := _snapped(_beat_at(mb.position.y))
		if not mb.pressed:
			if _drag_note >= 0:
				_drag_note = -1
				_refresh_stats()
			if _box_from.x >= 0.0 and mb.button_index == MOUSE_BUTTON_LEFT:
				_finish_box(mb.shift_pressed)
			return
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.alt_pressed:
			_box_from = mb.position
			_box_to = mb.position
			grid.queue_redraw()
			return
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.shift_pressed:
			cursor = b
			grid.queue_redraw()
			return
		if col < 0:
			return
		if col == 8:
			var near := _fx_near(_beat_at(mb.position.y))
			if mb.button_index == MOUSE_BUTTON_RIGHT:
				if near >= 0:
					sel_fx = near
					_fx_delete()
				return
			if near >= 0:
				sel_fx = near
			else:
				_push_undo()
				(song["effects"] as Array).append({"b": b, "k": fx_kind, "d": 1.0, "v": 1.0, "c": "#ffffff", "t": "TEXT" if fx_kind == "text" else ""})
				Chart.sort(song)
				sel_fx = _fx_near(b)
			_show_fx()
			grid.queue_redraw()
			return
		var side := "guard" if col < 4 else "player"
		var lane := col % 4
		var hit := _note_at(side, lane, _beat_at(mb.position.y))
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			if hit >= 0:
				_push_undo()
				sel = sel.filter(func(x: Dictionary) -> bool: return not is_same(x, (song["notes"] as Array)[hit]))
				(song["notes"] as Array).remove_at(hit)
				_refresh_stats()
				grid.queue_redraw()
			return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if hit < 0:
				_push_undo()
				_add_note(side, lane, b)
				hit = _note_at(side, lane, b)
				_play(Synth.make((song["blips"][side] as Array)[lane]))
			else:
				_push_undo()
			_drag_note = hit
	elif event is InputEventMouseMotion and _box_from.x >= 0.0:
		_box_to = (event as InputEventMouseMotion).position
		grid.queue_redraw()
	elif event is InputEventMouseMotion and _drag_note >= 0:
		var n: Dictionary = (song["notes"] as Array)[_drag_note]
		var end := _snapped(_beat_at((event as InputEventMouseMotion).position.y))
		n["h"] = maxf(0.0, end - float(n["b"]))
		grid.queue_redraw()


func _note_at(side: String, lane: int, b: float) -> int:
	var tol := maxf(snap * 0.5, 0.1)
	var notes: Array = song["notes"]
	for i in notes.size():
		var n: Dictionary = notes[i]
		if String(n["s"]) == side and int(n["l"]) == lane and absf(float(n["b"]) - b) <= tol:
			return i
	return -1


func _fx_near(b: float) -> int:
	var fxs: Array = song["effects"]
	for i in fxs.size():
		if absf(float(fxs[i]["b"]) - b) <= maxf(snap * 0.5, 0.12):
			return i
	return -1


func _add_note(side: String, lane: int, b: float) -> void:
	if _note_at(side, lane, b) >= 0:
		return
	(song["notes"] as Array).append({"b": b, "l": lane, "s": side, "h": 0.0})
	Chart.sort(song)
	dirty = true


# ============================================================
# F6: THE ANSWER (FNF call and response)
# ============================================================
## The guards' phrases: runs of guard bars with no gap of 2+ beats and no Architect bar in between.
func _guard_phrases() -> Array:
	var notes: Array = song["notes"]
	var phrases: Array = []
	var cur: Array = []
	var last_end := -1e9
	for n: Dictionary in notes:
		var b := float(n["b"])
		if String(n["s"]) == "player":
			if not cur.is_empty():
				phrases.append(cur)
				cur = []
			continue
		if not cur.is_empty() and b - last_end >= 2.0:
			phrases.append(cur)
			cur = []
		cur.append(n)
		last_end = b + float(n.get("h", 0.0)) if cur.size() == 1 else maxf(last_end, b + float(n.get("h", 0.0)))
	if not cur.is_empty():
		phrases.append(cur)
	return phrases


## F6: the guards' last phrase (the one starting at / before the cursor, else the last one) is pasted onto
## the Architect's lanes starting one row (the snap) after it ends, holds included. Shift+F6: every phrase.
func _answer_guards(all: bool) -> void:
	var phrases := _guard_phrases()
	if phrases.is_empty():
		_say("F6: the guards have no bars yet")
		return
	var todo: Array = []
	if all:
		todo = phrases
	else:
		var pick: Array = phrases[phrases.size() - 1]
		for ph: Array in phrases:
			if float((ph[0] as Dictionary)["b"]) <= cursor + 0.001:
				pick = ph
		todo = [pick]
	_push_undo()
	var added := 0
	var last_end := 0.0
	for ph: Array in todo:
		var start := float((ph[0] as Dictionary)["b"])
		var end := start
		for n: Dictionary in ph:
			end = maxf(end, float(n["b"]) + float(n.get("h", 0.0)))
		# The answer starts ONE ROW (the snap) after the guards end - holds included - same rhythm
		var span := ceilf((end - 0.001) / snap) * snap + snap - start
		for n: Dictionary in ph:
			var nb := float(n["b"]) + span
			if _note_at("player", int(n["l"]), nb) >= 0:
				continue
			(song["notes"] as Array).append({"b": nb, "l": int(n["l"]), "s": "player", "h": float(n.get("h", 0.0))})
			added += 1
		last_end = maxf(last_end, end + span)
	Chart.sort(song)
	dirty = true
	cursor = minf(last_end, maxf(0.0, float(song["length"]) - 4.0))
	grid.queue_redraw()
	_say("F6: %d bars copied to the Architect (%d phrase%s)" % [added, todo.size(), "" if todo.size() == 1 else "s"])


# ============================================================
# PLAYING (in the editor) + RECORD
# ============================================================
## Where playing / TEST PLAY / WATCH start: the cursor, or the start of the song when the cursor is at
## (or past) the end, or after every bar.
func _start_beat() -> float:
	var last := 0.0
	for n: Dictionary in song["notes"]:
		last = maxf(last, float(n["b"]))
	if cursor >= float(song["length"]) - 0.5 or cursor > last:
		cursor = 0.0
	return cursor


func _toggle_play() -> void:
	if playing:
		_stop()
	else:
		playing = true
		play_beat = _start_beat()
		_last_beat = cursor - 0.0001
		play_t = Chart.beat_to_sec(song, cursor)
		(ui["play"] as Button).text = "STOP (Space)"
		var st := _music_stream()
		if st != null:
			_music.stream = st
			_music.pitch_scale = play_rate
			_music.play(maxf(0.0, play_t))


func _stop() -> void:
	playing = false
	_music.stop()
	if ui.has("play"):
		(ui["play"] as Button).text = "PLAY (Space)"
	if grid != null:
		grid.queue_redraw()


func _process(delta: float) -> void:
	for k: String in _flash.keys():
		_flash[k] = float(_flash[k]) - delta
	if _test != null:
		return
	if playing:
		play_t += delta * play_rate
		play_beat = Chart.sec_to_beat(song, play_t)
		if loop_len > 0.0 and play_beat >= cursor + loop_len:           # LOOP: back to the cursor
			play_beat = cursor
			_last_beat = cursor - 0.0001
			play_t = Chart.beat_to_sec(song, cursor)
			if _music.stream != null:
				_music.play(maxf(0.0, play_t))
		for n: Dictionary in song["notes"]:
			var b := float(n["b"])
			if b > _last_beat and b <= play_beat:
				var bp: Dictionary = (song["blips"][String(n["s"])] as Array)[int(n["l"])]
				var hl := float(n.get("h", 0.0))
				_play(Synth.make_hold(bp, hl * Chart.sec_per_beat(song)) if hl > 0.0 else Synth.make(bp))
				_flash["%s:%d" % [String(n["s"]), int(n["l"])]] = 0.25 + float(n.get("h", 0.0)) * Chart.sec_per_beat(song)
		if (ui["metro"] as CheckBox).button_pressed and floorf(play_beat) > floorf(_last_beat):
			_play(Synth.tick(int(floorf(play_beat)) % 4 == 0))
		_last_beat = play_beat
		if _y_of(play_beat) > grid.size.y * 0.7 or _y_of(play_beat) < 0.0:
			scroll = play_beat - grid.size.y * 0.3 / px_beat
		if play_beat > float(song["length"]) + 1.0:
			_stop()
	grid.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not (event as InputEventKey).pressed or (event as InputEventKey).echo:
		return
	var k := event as InputEventKey
	var focus := get_viewport().gui_get_focus_owner()
	if focus is LineEdit or focus is SpinBox:
		return
	if _test != null:
		if k.keycode == KEY_ESCAPE:
			_close_test()
		return
	if k.ctrl_pressed and k.keycode == KEY_S:
		_save()
	elif k.ctrl_pressed and (k.keycode == KEY_Y or (k.keycode == KEY_Z and k.shift_pressed)):
		_do_redo()
	elif k.ctrl_pressed and k.keycode == KEY_Z:
		_do_undo()
	elif _sel_key(k):
		pass
	elif k.keycode == KEY_SPACE:
		_toggle_play()
	elif k.keycode == KEY_R:
		(ui["rec"] as CheckButton).button_pressed = not recording
	elif k.keycode == KEY_T:
		tap_tempo(Time.get_ticks_usec() / 1000000.0)
	elif k.keycode == KEY_B:
		toggle_mark(_snapped(cursor))
	elif k.keycode == KEY_BRACKETRIGHT:
		jump_mark(1)
	elif k.keycode == KEY_BRACKETLEFT:
		jump_mark(-1)
	elif k.keycode == KEY_UP:
		cursor = maxf(0.0, cursor - snap)
	elif k.keycode == KEY_DOWN:
		cursor += snap
	elif k.keycode == KEY_DELETE:
		if sel.is_empty():
			_fx_delete()
		else:
			_sel_delete()
	elif k.keycode == KEY_HOME:
		cursor = 0.0
		scroll = -2.0
	elif k.keycode == KEY_F6:
		_answer_guards(k.shift_pressed)
	else:
		var lane := REC_KEYS.find(k.physical_keycode)
		if lane >= 0:
			var side := rec_side if recording else blip_side
			_play(Synth.make((song["blips"][side] as Array)[lane]))
			_flash["%s:%d" % [side, lane]] = 0.25
			if recording and playing:
				_push_undo()
				_add_note(side, lane, _snapped(play_beat))
	get_viewport().set_input_as_handled()
	grid.queue_redraw()


# ============================================================
# MUSIC (playing + the waveform)
# ============================================================
## The song's music file on disk ("" = none): its "music" field, else the game's rhythm_<id> file.
func _music_path() -> String:
	var mp := String(song.get("music", ""))
	if mp == "":                                  # The game's default: audio/music/rhythm_<id>.ogg / .wav
		for ext in ["ogg", "wav", "mp3"]:
			var dp := "res://audio/music/rhythm_%s.%s" % [String(song["id"]), ext]
			if FileAccess.file_exists(game_root.path_join(dp.replace("res://", ""))):
				mp = dp
				break
	if mp == "":
		return ""
	var abs_mp := game_root.path_join(mp.replace("res://", "")) if mp.begins_with("res://") else mp
	return abs_mp if FileAccess.file_exists(abs_mp) else ""


func _music_stream() -> AudioStream:
	var abs_mp := _music_path()
	if abs_mp == "":
		return null
	if abs_mp.ends_with(".wav"):
		return AudioStreamWAV.load_from_file(abs_mp)
	if abs_mp.ends_with(".ogg"):
		return AudioStreamOggVorbis.load_from_file(abs_mp)
	if abs_mp.ends_with(".mp3"):
		return AudioStreamMP3.load_from_file(abs_mp)
	return null


## Builds the waveform once per music file / tempo / offset / length (reading a whole WAV takes a moment).
func _ensure_wave() -> void:
	var key := "%s|%s|%s|%s" % [_music_path(), song.get("bpm", 0), song.get("offset", 0), song.get("length", 0)]
	if key == _wave_key:
		return
	_wave_key = key
	_wave = PackedFloat32Array()
	if _music_path().ends_with(".wav"):
		var st := _music_stream()
		if st != null:
			_wave = Tools.wave_peaks(st, song, WAVE_STEP)


# ============================================================
# SELECTION (MakerTools)
# ============================================================
func _finish_box(add: bool) -> void:
	var r := Rect2(_box_from, _box_to - _box_from).abs()
	_box_from = Vector2(-1, -1)
	var c0 := _col_at(r.position.x)
	var c1 := _col_at(r.end.x)
	if c0 < 0:
		c0 = 0
	if c1 < 0 or c1 > 7:
		c1 = 7
	c0 = mini(c0, 7)
	var found := Tools.in_box(song, c0, c1, _beat_at(r.position.y), _beat_at(r.end.y))
	if add:
		for n: Dictionary in found:
			if not Tools.has_note(sel, n):
				sel.append(n)
	else:
		sel = found
	_say("%d bars selected" % sel.size())
	grid.queue_redraw()


## The selection keys. Returns true when the key was one of them (handled).
func _sel_key(k: InputEventKey) -> bool:
	if k.ctrl_pressed and k.keycode == KEY_A:
		sel = Tools.all_of(song)
		_say("All %d bars selected" % sel.size())
	elif k.keycode == KEY_ESCAPE and not sel.is_empty():
		sel.clear()
		_say("Selection cleared")
	elif k.ctrl_pressed and k.keycode == KEY_C:
		_sel_copy()
	elif k.ctrl_pressed and k.keycode == KEY_X:
		if _sel_copy():
			_sel_delete()
	elif k.ctrl_pressed and k.keycode == KEY_V:
		_sel_paste()
	elif k.ctrl_pressed and k.keycode == KEY_D:
		_sel_duplicate()
	elif k.alt_pressed and (k.keycode == KEY_UP or k.keycode == KEY_DOWN):
		_sel_shift(-snap if k.keycode == KEY_UP else snap)
	elif k.keycode == KEY_M and not k.ctrl_pressed:
		_sel_mirror()
	elif k.keycode == KEY_TAB:
		_sel_swap()
	elif k.keycode == KEY_S and not k.ctrl_pressed and not sel.is_empty():
		_sel_shuffle()
	elif k.keycode == KEY_Q and not k.ctrl_pressed:
		_sel_quantize()
	else:
		return false
	grid.queue_redraw()
	return true


func _need_sel() -> bool:
	if sel.is_empty():
		_say("Select some bars first (Alt + drag, or Ctrl+A)")
		return false
	return true


func _sel_copy() -> bool:
	if not _need_sel():
		return false
	clip = Tools.copy(sel)
	_say("Copied %d bars" % clip.size())
	return true


func _sel_delete() -> void:
	if not _need_sel():
		return
	_push_undo()
	var n := Tools.remove(song, sel)
	sel.clear()
	_say("Removed %d bars" % n)
	grid.queue_redraw()


func _sel_paste() -> void:
	if clip.is_empty():
		_say("Nothing copied yet (Ctrl+C)")
		return
	_push_undo()
	sel = Tools.paste(song, clip, cursor)
	_say("Pasted %d bars at beat %.2f" % [sel.size(), cursor])
	grid.queue_redraw()


func _sel_duplicate() -> void:
	if not _need_sel():
		return
	_push_undo()
	sel = Tools.duplicate_after(song, sel)
	_say("Duplicated: %d bars" % sel.size())


func _sel_shift(db: float) -> void:
	if not _need_sel():
		return
	_push_undo()
	Tools.shift(song, sel, db)
	_say("Moved %d bars by %.3f beats" % [sel.size(), db])


## SHUFFLE (S on the grid): new lanes for the selection, chords kept (press again for another mix).
var _shuffle_n := 0


func _sel_shuffle() -> void:
	if not _need_sel():
		return
	_push_undo()
	_shuffle_n += 1
	Tools.shuffle_lanes(sel, hash(song.get("id", "")) + _shuffle_n)
	_say("Shuffled the lanes of %d bars (again for another mix, Ctrl+Z to undo)" % sel.size())


func _sel_mirror() -> void:
	if not _need_sel():
		return
	_push_undo()
	Tools.mirror(sel)
	_say("Mirrored %d bars" % sel.size())


func _sel_swap() -> void:
	if not _need_sel():
		return
	_push_undo()
	Tools.swap_side(sel)
	_say("Swapped %d bars to the other side" % sel.size())


func _sel_quantize() -> void:
	if not _need_sel():
		return
	_push_undo()
	_say("Snapped: %d bars moved onto the grid" % Tools.quantize(song, sel, snap))


func _sel_echo() -> void:
	if not _need_sel():
		return
	_push_undo()
	var sp := Tools.span(sel)
	var delay := maxf(1.0, ceilf(sp.y - sp.x + 0.001))
	sel = Tools.echo_other_side(song, sel, delay)
	_say("Echoed onto the other side, %d beats later: %d bars" % [int(delay), sel.size()])


func _sel_stretch(k: float) -> void:
	if not _need_sel():
		return
	_push_undo()
	Tools.stretch(song, sel, k)
	_say("%s: %d bars" % ["Half time" if k > 1.0 else "Double time", sel.size()])


# ============================================================
# TOOLS TAB
# ============================================================
func _build_tools_tab(tabs: TabContainer) -> void:
	var sc := ScrollContainer.new()
	sc.name = "TOOLS"
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tabs.add_child(sc)
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 340
	sc.add_child(v)
	_lbl(v, "SELECTION  (Alt + drag on the grid)")
	var r1 := HBoxContainer.new()
	v.add_child(r1)
	_btn(r1, "ALL", func() -> void: sel = Tools.all_of(song); grid.queue_redraw())
	_btn(r1, "GUARDS", func() -> void: sel = Tools.all_of(song, "guard"); grid.queue_redraw())
	_btn(r1, "ARCHITECT", func() -> void: sel = Tools.all_of(song, "player"); grid.queue_redraw())
	_btn(r1, "NONE", func() -> void: sel.clear(); grid.queue_redraw())
	var r2 := HBoxContainer.new()
	v.add_child(r2)
	_btn(r2, "COPY", func() -> void: _sel_copy())
	_btn(r2, "CUT", func() -> void:
		if _sel_copy():
			_sel_delete())
	_btn(r2, "PASTE", _sel_paste)
	_btn(r2, "DUPLICATE", _sel_duplicate)
	var r3 := HBoxContainer.new()
	v.add_child(r3)
	_btn(r3, "MIRROR", _sel_mirror)
	_btn(r3, "SWAP SIDE", _sel_swap)
	_btn(r3, "ECHO", _sel_echo)
	_btn(r3, "DELETE", _sel_delete)
	_btn(r3, "SHUFFLE", _sel_shuffle)
	var r4 := HBoxContainer.new()
	v.add_child(r4)
	_btn(r4, "SNAP TO GRID", _sel_quantize)
	_btn(r4, "HALF TIME", _sel_stretch.bind(2.0))
	_btn(r4, "DOUBLE TIME", _sel_stretch.bind(0.5))
	var r5 := HBoxContainer.new()
	v.add_child(r5)
	_btn(r5, "EARLIER", func() -> void: _sel_shift(-snap); grid.queue_redraw())
	_btn(r5, "LATER", func() -> void: _sel_shift(snap); grid.queue_redraw())
	_lbl(v, "\nCLEAN UP (the whole song)")
	var r6 := HBoxContainer.new()
	v.add_child(r6)
	_btn(r6, "REMOVE DOUBLES", func() -> void:
		_push_undo()
		sel.clear()
		_say("Removed %d stacked bars" % Tools.remove_doubles(song))
		grid.queue_redraw())
	_btn(r6, "FIX HOLDS", func() -> void:
		_push_undo()
		_say("Shortened %d holds that ran into the next bar" % Tools.fix_overlaps(song))
		grid.queue_redraw())
	_lbl(v, "\nAUTO CHART  (a first draft from the music, WAV only)")
	var a1 := HBoxContainer.new()
	v.add_child(a1)
	_lbl(a1, "For")
	ui["auto_side"] = OptionButton.new()
	for t: String in ["both (call + response)", "the ARCHITECT", "the GUARDS"]:
		(ui["auto_side"] as OptionButton).add_item(t)
	a1.add_child(ui["auto_side"])
	var a2 := HBoxContainer.new()
	v.add_child(a2)
	_lbl(a2, "Beats from the cursor")
	ui["auto_len"] = _spin(a2, 4, 512, 4, func(_x: float) -> void: pass)
	(ui["auto_len"] as SpinBox).value = 32
	var a3 := HBoxContainer.new()
	v.add_child(a3)
	_lbl(a3, "Phrase (beats)")
	ui["auto_phrase"] = _spin(a3, 1, 32, 1, func(_x: float) -> void: pass)
	(ui["auto_phrase"] as SpinBox).value = 8
	_lbl(a3, " Max per beat")
	ui["auto_max"] = _spin(a3, 1, 4, 0.5, func(_x: float) -> void: pass)
	(ui["auto_max"] as SpinBox).value = 2
	var a4 := HBoxContainer.new()
	v.add_child(a4)
	_lbl(a4, "Sensitivity")
	ui["auto_sens"] = HSlider.new()
	(ui["auto_sens"] as HSlider).min_value = 0.0
	(ui["auto_sens"] as HSlider).max_value = 1.0
	(ui["auto_sens"] as HSlider).step = 0.05
	(ui["auto_sens"] as HSlider).value = 0.5
	(ui["auto_sens"] as HSlider).custom_minimum_size.x = 160
	a4.add_child(ui["auto_sens"])
	ui["auto_replace"] = CheckBox.new()
	(ui["auto_replace"] as CheckBox).text = "Replace the bars in that range"
	(ui["auto_replace"] as CheckBox).button_pressed = true
	v.add_child(ui["auto_replace"])
	var a5 := HBoxContainer.new()
	v.add_child(a5)
	_btn(a5, "AUTO CHART", _auto_chart)
	_btn(a5, "GUESS THE BPM", _auto_bpm)
	_lbl(v, "\nTHE WHOLE SONG  (click to jump)")
	var dg: Control = Density.new()
	dg.set("maker", self)
	v.add_child(dg)
	var tt := HBoxContainer.new()
	v.add_child(tt)
	_btn(tt, "USE TAPPED BPM", _use_tapped_bpm)
	var tt2 := HBoxContainer.new()
	v.add_child(tt2)
	_btn(tt2, "TEST EASY", func() -> void: _test_play(false, true))
	_btn(tt2, "COPY SUMMARY", func() -> void:
		DisplayServer.clipboard_set(Tools.summary_text(song))
		_say("The song's summary is on the clipboard"))
	_lbl(tt, " (tap T with the music)")
	var gb := HBoxContainer.new()
	v.add_child(gb)
	_lbl(gb, "GO TO BEAT")
	var gb_spin := _spin(gb, 0, 4096, 1, func(_x: float) -> void: pass)
	_btn(gb, "GO", func() -> void: go_to_beat(gb_spin.value))
	_btn(gb, "BOOKMARK (B)", func() -> void: toggle_mark(_snapped(cursor)))
	var scb := CheckBox.new()
	scb.text = "Colour the bars by their beat division"
	scb.toggled.connect(func(on: bool) -> void:
		snap_colours = on
		grid.queue_redraw())
	v.add_child(scb)
	_lbl(v, "\nCHART CHECK")
	var c1 := HBoxContainer.new()
	v.add_child(c1)
	_btn(c1, "CHECK THE CHART", _run_check)
	_btn(c1, "SELECT ALL FOUND", _select_found)
	var found := ItemList.new()
	found.custom_minimum_size = Vector2(330, 180)
	found.add_theme_font_size_override("font_size", 12)
	found.item_selected.connect(_goto_finding)
	v.add_child(found)
	ui["check_list"] = found
	_lbl(v, "\nTHE SONG")
	ui["stats"] = _lbl(v, "")
	(ui["stats"] as Label).add_theme_font_size_override("font_size", 12)
	(ui["stats"] as Label).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	(ui["stats"] as Label).custom_minimum_size.x = 330


## BOOKMARKS ----------------------------------------------------------------
func toggle_mark(b: float) -> void:
	for i in marks.size():
		if absf(marks[i] - b) < 0.001:
			marks.remove_at(i)
			_save_marks()
			_say("Bookmark at beat %.2f removed" % b)
			return
	marks.append(b)
	marks.sort()
	_save_marks()
	_say("Bookmark at beat %.2f  ([ and ] jump between bookmarks)" % b)


func jump_mark(dir: int) -> void:
	if marks.is_empty():
		_say("No bookmarks yet: B marks the cursor's beat")
		return
	var to := -1.0
	if dir > 0:
		for mb in marks:
			if mb > cursor + 0.001:
				to = mb
				break
		if to < 0.0:
			to = marks[0]                                          # (round to the first one)
	else:
		for i in range(marks.size() - 1, -1, -1):
			if marks[i] < cursor - 0.001:
				to = marks[i]
				break
		if to < 0.0:
			to = marks[marks.size() - 1]
	cursor = to
	scroll = to - 2.0
	grid.queue_redraw()


func _load_marks() -> void:
	marks.clear()
	var cfg := ConfigFile.new()
	if cfg.load(MARKS_SAVE) == OK:
		for v: Variant in (cfg.get_value("marks", String(song.get("id", "")), []) as Array):
			marks.append(float(v))
	marks.sort()


func _save_marks() -> void:
	var cfg := ConfigFile.new()
	cfg.load(MARKS_SAVE)
	cfg.set_value("marks", String(song.get("id", "")), Array(marks))
	cfg.save(MARKS_SAVE)


## GO TO BEAT (TOOLS tab): the cursor straight to a beat number.
func go_to_beat(b: float) -> void:
	cursor = clampf(b, 0.0, float(song.get("length", 0.0)))
	scroll = cursor - 2.0
	grid.queue_redraw()


## TAP TEMPO (T): tap along with the music; after 4 taps the BPM shows (the average gap without the
## shortest and longest, so one bad tap does not matter). 2 s without a tap starts over. USE TAPPED BPM sets it.
func tap_tempo(now: float) -> float:
	if not _taps.is_empty() and now - _taps[_taps.size() - 1] > 2.0:
		_taps.clear()
	_taps.append(now)
	if _taps.size() > 12:
		_taps.pop_front()
	if _taps.size() < 4:
		_say("TAP TEMPO: keep tapping (%d)" % _taps.size())
		return 0.0
	var gaps: Array[float] = []
	for i in range(1, _taps.size()):
		gaps.append(_taps[i] - _taps[i - 1])
	gaps.sort()
	if gaps.size() >= 5:                                         # A trimmed mean: one bad tap does not count
		gaps.pop_front()
		gaps.pop_back()
	var g := 0.0
	for x in gaps:
		g += x
	g /= float(gaps.size())
	_tap_bpm = snappedf(60.0 / maxf(0.05, g), 0.5)
	_say("TAP TEMPO: about %.1f BPM from %d taps (this song: %.1f)  -  TOOLS > USE TAPPED BPM" % [_tap_bpm, _taps.size(), float(song.get("bpm", 0.0))])
	return _tap_bpm


func _use_tapped_bpm() -> void:
	if _tap_bpm <= 0.0:
		_say("Tap T along with the music first (4 taps or more)")
		return
	_push_undo()
	_set_field("bpm", _tap_bpm)
	_sync_ui()
	_say("BPM set to %.1f (Ctrl+Z to undo)" % _tap_bpm)


## The music's onsets (cached per file + sensitivity). Empty when there is no WAV.
func _get_onsets() -> Array:
	var sens := float((ui["auto_sens"] as HSlider).value) if ui.has("auto_sens") else 0.5
	var key := "%s|%.2f" % [_music_path(), sens]
	if key == _onsets_key:
		return _onsets
	_onsets_key = key
	_onsets = []
	if _music_path().ends_with(".wav"):
		var st := _music_stream() as AudioStreamWAV
		if st != null:
			_onsets = Auto.onsets(st, sens)
	return _onsets


func _auto_chart() -> void:
	var ons := _get_onsets()
	if ons.is_empty():
		_say("AUTO CHART needs the song's music as a WAV file (none found, or it has no clear hits)")
		return
	var side := ["both", "player", "guard"][(ui["auto_side"] as OptionButton).selected] as String
	var from_b := _snapped(cursor)
	var to_b := minf(from_b + float((ui["auto_len"] as SpinBox).value), float(song["length"]))
	var fresh: Array = Auto.chart(song, ons, from_b, to_b, snap, side, float((ui["auto_phrase"] as SpinBox).value), float((ui["auto_max"] as SpinBox).value))
	_push_undo()
	if (ui["auto_replace"] as CheckBox).button_pressed:
		var old := []
		for n: Dictionary in song["notes"]:
			var b := float(n["b"])
			if b >= from_b and b < to_b and (side == "both" or String(n["s"]) == side):
				old.append(n)
		Tools.remove(song, old)
	var notes: Array = song["notes"]
	sel.clear()
	for n: Dictionary in fresh:
		if Tools.find_same_spot(song, n) < 0:
			notes.append(n)
			sel.append(n)
	Tools.sort_notes(song)
	var cov := Auto.coverage(song, ons)
	_say("AUTO CHART: %d bars in beats %.0f-%.0f (selected; Ctrl+Z to undo).  The music has %d hits over %d beats." % [sel.size(), from_b, to_b, int(cov.x), int(cov.y)])
	grid.queue_redraw()


func _auto_bpm() -> void:
	var ons := _get_onsets()
	var bpm: float = Auto.guess_bpm(ons)
	if bpm <= 0.0:
		_say("Can't guess: no WAV music, or too few clear hits")
		return
	_say("The music sounds like about %.0f BPM (this song is set to %.1f). Check it by ear before changing it." % [bpm, float(song["bpm"])])


## CHART CHECK: fills the list; a click on a finding jumps there and selects its bars.
var _findings: Array = []


func _run_check() -> void:
	if song.is_empty():
		return
	_findings = Check.run(song)
	var list := ui.get("check_list") as ItemList
	if list != null:
		list.clear()
		for f: Dictionary in _findings:
			var i := list.add_item("%s  b%.2f  %s" % [String(Check.LEVEL_NAMES[int(f["lvl"])]), float(f["b"]), String(f["text"])])
			list.set_item_custom_fg_color(i, Check.LEVEL_COLS[int(f["lvl"])])
			list.set_item_tooltip(i, String(f["text"]))
	_say(Check.summary(_findings))


func _goto_finding(i: int) -> void:
	if i < 0 or i >= _findings.size():
		return
	var f: Dictionary = _findings[i]
	cursor = maxf(0.0, float(f["b"]))
	scroll = cursor - 2.0
	sel.clear()
	for n: Dictionary in (f["notes"] as Array):
		if (song["notes"] as Array).has(n):
			sel.append(n)
	_say(String(f["text"]))
	grid.queue_redraw()


func _select_found() -> void:
	sel.clear()
	for f: Dictionary in _findings:
		for n: Dictionary in (f["notes"] as Array):
			if not Tools.has_note(sel, n) and (song["notes"] as Array).has(n):
				sel.append(n)
	_say("%d bars selected from the chart check" % sel.size())
	grid.queue_redraw()


func _refresh_stats() -> void:
	if not ui.has("stats") or song.is_empty():
		return
	(ui["stats"] as Label).text = Tools.stats_text(song)


# ============================================================
# TEST PLAY (the game's own player)
# ============================================================
func _test_play(watch: bool, easy: bool = false) -> void:
	_stop()
	_test_box = Control.new()
	_test_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_test_box)
	_test = StageScr.new()
	_test_box.add_child(_test)
	_test.autoplay = watch
	_test.finished.connect(_test_done)
	_test.start(Chart.easy_version(song) if easy else song, _start_beat(), true)       # TEST EASY: the game's EASY
	var tip := Label.new()
	tip.text = "  TEST PLAY%s - %s   (Esc = back to the editor)" % [" (EASY)" if easy else "", "WATCH" if watch else "D F J K / arrows"]
	_test_box.add_child(tip)


func _test_done(r: Dictionary) -> void:
	_say("Test: %s  -  score %d, accuracy %.1f%%, misses %d" % [String(r["result"]), int(r["score"]), float(r["accuracy"]), int(r["misses"])])
	_close_test.call_deferred()


func _close_test() -> void:
	if _test != null:
		_test.stop_song("stopped")
	if _test_box != null:
		_test_box.queue_free()
	_test = null
	_test_box = null


# ============================================================
# SELF TEST (headless: Godot --headless --path tools/rhythm_maker -- --selftest)
# ============================================================
func _selftest() -> void:
	var path := OS.get_temp_dir().path_join("rm_selftest.json")
	song = Chart.default_song("selftest", "rip")
	song_path = path
	for i in 16:
		_add_note("guard" if i % 2 == 0 else "player", i % 4, float(i) * 0.5)
	(song["notes"] as Array)[3]["h"] = 1.0
	(song["effects"] as Array).append({"b": 2.0, "k": "zap", "d": 2.0, "v": 1.0, "c": "#ffffff", "t": ""})
	song["length"] = 10.0
	var before := _count("player")
	cursor = 8.0
	(song["notes"] as Array).append({"b": 12.0, "l": 1, "s": "guard", "h": 0.0})
	(song["notes"] as Array).append({"b": 12.5, "l": 2, "s": "guard", "h": 0.5})
	Chart.sort(song)
	cursor = 13.0
	_answer_guards(false)
	print("SELFTEST F6: player bars %d -> %d (expect +2 at beats 13.25, 13.75)" % [before, _count("player")])
	# Selection tools: copy the guards, paste at 20, undo, redo, mirror, stats
	var n0 := (song["notes"] as Array).size()
	sel = Tools.all_of(song, "guard")
	var ng := sel.size()
	_sel_copy()
	cursor = 20.0
	_sel_paste()
	var n1 := (song["notes"] as Array).size()
	_do_undo()
	var nu := (song["notes"] as Array).size()
	_do_redo()
	var n3 := (song["notes"] as Array).size()
	print("SELFTEST select+paste: %d -> %d (+%d guard bars), undo %d, redo %d" % [n0, n1, ng, nu, n3])
	sel = Tools.in_box(song, 0, 7, 20.0, 40.0)
	var lanes_before := sel.map(func(x: Dictionary) -> int: return int(x["l"]))
	_sel_mirror()
	var lanes_after := sel.map(func(x: Dictionary) -> int: return int(x["l"]))
	print("SELFTEST mirror: %s -> %s" % [str(lanes_before), str(lanes_after)])
	_sel_delete()
	print("SELFTEST delete selection: %d bars left (expect %d)" % [(song["notes"] as Array).size(), n0])
	print("SELFTEST stats:\n" + Tools.stats_text(song))
	# CHART CHECK on a song with known problems: a double, a bar inside a hold, a 3-bar chord, a late bar
	var bad := {"bpm": 120.0, "length": 16.0, "notes": [
		{"b": 4.0, "l": 0, "s": "player", "h": 2.0}, {"b": 5.0, "l": 0, "s": "player", "h": 0.0},
		{"b": 8.0, "l": 1, "s": "player", "h": 0.0}, {"b": 8.0, "l": 1, "s": "player", "h": 0.0},
		{"b": 10.0, "l": 0, "s": "player", "h": 0.0}, {"b": 10.0, "l": 2, "s": "player", "h": 0.0}, {"b": 10.0, "l": 3, "s": "player", "h": 0.0},
		{"b": 20.0, "l": 2, "s": "guard", "h": 0.0}], "effects": []}
	var tb := 0.0
	for i in 8:
		tb = tap_tempo(100.0 + float(i) * 0.5 + (0.01 if i % 2 == 0 else -0.01))
	print("SELFTEST tap tempo: %.1f BPM (expect 120)" % tb)
	var dens: PackedInt32Array = Density.counts({"length": 16.0, "notes": bad["notes"]}, "player")
	print("SELFTEST density: %s (expect [0, 2, 5, 0])" % str(Array(dens)))
	marks.clear()
	toggle_mark(4.0)
	toggle_mark(12.0)
	cursor = 5.0
	jump_mark(1)
	var m1 := cursor
	jump_mark(-1)
	print("SELFTEST bookmarks: next %.0f, back %.0f (expect 12, 4)" % [m1, cursor])
	toggle_mark(4.0)
	toggle_mark(12.0)
	var shuf: Array = (bad["notes"] as Array).duplicate(true)
	Tools.shuffle_lanes(shuf, 7)
	var chord_ok := int(shuf[4]["l"]) != int(shuf[5]["l"]) and int(shuf[5]["l"]) != int(shuf[6]["l"]) and int(shuf[4]["l"]) != int(shuf[6]["l"])
	print("SELFTEST shuffle lanes: chord kept apart %s" % str(chord_ok))
	print("SELFTEST summary:\n" + Tools.summary_text(song))
	var found: Array = Check.run(bad)
	print("SELFTEST chart check: %s (expect 3 errors, 1 warning)" % Check.summary(found))
	# AUTO CHART on a made-up WAV: a plucked note every half second at 120 BPM = one hit per beat
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 22050
	var pcm := PackedByteArray()
	pcm.resize(22050 * 8 * 2)
	for i in 22050 * 8:
		var tt := float(i) / 22050.0
		var ph := fmod(tt, 0.5)
		var v := sin(tt * TAU * (220.0 if int(tt * 2.0) % 2 == 0 else 880.0)) * exp(-ph * 30.0) * 0.8
		pcm.encode_s16(i * 2, int(v * 32000.0))
	wav.data = pcm
	var ons2: Array = Auto.onsets(wav, 0.5)
	var drafted: Array = Auto.chart({"bpm": 120.0, "offset": 0.0}, ons2, 0.0, 16.0, 0.25, "both", 4.0, 2.0)
	print("SELFTEST auto chart: %d onsets (expect ~16), %d bars, bpm guess %.0f (expect 120)" % [ons2.size(), drafted.size(), Auto.guess_bpm(ons2)])
	_save()
	var back: Dictionary = Chart.load_file(path)
	print("SELFTEST saved+loaded notes=%d effects=%d stage=%s" % [(back["notes"] as Array).size(), (back["effects"] as Array).size(), String(back["stage"])])
	for w: String in Synth.get_script_constant_map()["WAVES"]:
		var s: AudioStreamWAV = Synth.make({"wave": w, "note": 0, "len": 0.2})
		print("SELFTEST blip %s: %d bytes" % [w, s.data.size()])
		var hs: AudioStreamWAV = Synth.make_hold({"wave": w, "note": 0, "len": 0.2}, 2.0)
		var n2 := hs.data.size() / 2
		var late := 0.0
		for i in range(int(n2 * 0.6), int(n2 * 0.8)):
			late = maxf(late, absf(float(hs.data.decode_s16(i * 2))))
		print("SELFTEST hold %s: %.2f s, loudness at 60-80%%: %d" % [w, float(n2) / 22050.0, int(late)])
	cursor = 0.0
	_test_play(true)
	_test.song_t = 0.0
	var res := {}
	_test.finished.connect(func(r: Dictionary) -> void: res.merge(r))
	for i in 400:
		await get_tree().process_frame
		if not res.is_empty():
			break
		_test.song_t += 0.05
	print("SELFTEST test play: ", res)
	for st: String in C["STAGES"]:
		song["stage"] = st
		grid.queue_redraw()
		await get_tree().process_frame
	song["title"] = "CLOSE SAVE TEST"
	dirty = true
	_notification(NOTIFICATION_WM_CLOSE_REQUEST)
	var again: Dictionary = Chart.load_file(path)
	print("SELFTEST close saves: %s" % str(String(again["title"]) == "CLOSE SAVE TEST"))
	print("SELFTEST DONE")
	get_tree().quit()
