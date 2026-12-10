extends Control
## THE RHYTHM PLAYER (Friday Night Funkin' style): the torture room, the Storm Guard on the left, the
## Architect on the right, two rows of 4 receivers at the top. BARS rise from below; when a bar reaches
## its receiver, hit that lane - it goes POOF. The guards play their bars perfectly (with their growls);
## you play yours (the Architect's beeps). The health bar at the bottom is a tug of war.
## Shared by the game and the Rhythm Maker's TEST PLAY (no class_name, no autoloads).
##
## Keys: D F J K  or  the arrows  ·  controller: D-pad or X A Y B  ·  touch: the bottom of the screen, 4 columns.
##   start(song, from_beat, countdown)   -> signal finished({"result": "clear" / "dead" / "stopped", score, accuracy, misses, ...})

signal finished(result: Dictionary)

const Chart := preload("RhythmChart.gd")
const Synth := preload("RhythmSynth.gd")
const Art := preload("TortureArt.gd")
const MeshC := preload("../MeshCanvas.gd")                     # Records drawing into one mesh = ONE draw call
const FxScr := preload("RhythmFx.gd")                          # Splashes, combo milestones, hold sparks, the timeline
const HIT_WINDOWS := [[0.045, "PERFECT!!", 350, 1.0], [0.09, "GOOD!", 200, 0.75], [0.135, "BAD", 50, 0.4]]
const KEYS := [[KEY_D, KEY_LEFT], [KEY_F, KEY_DOWN], [KEY_J, KEY_UP], [KEY_K, KEY_RIGHT]]
const PADS := [[JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_X], [JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_A], [JOY_BUTTON_DPAD_UP, JOY_BUTTON_Y], [JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_B]]

var song := {}
var autoplay := false
## PRACTICE SPEED (free play): the whole song - music, bars, the guards - runs at this rate (0.5-1.5).
## The music's pitch moves with it (it is played faster / slower, like a record).
var rate := 1.0
## PLAYER SETTINGS (Extras > TORTURE SONGS > SETTINGS; the Maker leaves them at 0 / 1):
##   hit_offset  seconds your hits land late (+) or early (-) on THIS device (speakers, Bluetooth, a TV):
##               every press is judged as if it came that much earlier - found by the CALIBRATE tap test
##   scroll_mul  how fast the bars fall (on top of the song's own speed)
static var hit_offset := 0.0
static var scroll_mul := 1.0
##   error_bar   a small bar under your receivers: a tick for each recent hit, left = early, right = late
static var error_bar := true
##   note_scale  the bars' size (bigger is easier to read on a phone)
##   hit_clap    a short click on each of YOUR hits (some players keep time better with it)
static var note_scale := 1.0
static var hit_clap := false
var _clap: AudioStream
## MODIFIERS (free play only; the game turns them off for the story): MIRROR flips your lanes (the song
## still sounds the same), HIDDEN (hidden_mod) fades your bars out before they reach the receivers.
static var mirror := false
## NO FAIL: the health bar can empty but the song plays on (practice).  SUDDEN DEATH: one miss ends it.
static var no_fail := false
static var sudden_death := false
## GHOST (free play WATCH YOUR BEST): with autoplay on, your notes are hit as YOUR best run hit them -
## early, late or missed (RhythmFx.ghost_of). Empty = the perfect autoplay.
var ghost := {}
## DUET (free play, two players): the GUARDS' bars are played by a second player, not the CPU.
##   the guards:    A S W D (left down up right), or the FIRST controller, or the left half of a screen
##   the Architect: the arrow keys, or the SECOND controller, or the right half of the screen
## Guard hits pull the health bar their way, guard misses give it back. Each side keeps its own score.
const DUET_KEYS := {"guard": [KEY_A, KEY_S, KEY_W, KEY_D], "player": [KEY_LEFT, KEY_DOWN, KEY_UP, KEY_RIGHT]}
var duet := false
var g_score := 0
var g_hits := 0
var g_misses := 0
var g_acc_sum := 0.0
var g_combo := 0
var g_max_combo := 0
var _held_g := [false, false, false, false]
var _judge_g := ""
## PACE (free play): your best run's score so far, from the outside (RhythmLevel sets it every frame);
## -1 = no best to race against. Shown as "+1200" / "-350" next to your score.
var pace_best := -1
var _judge_g_t := 0.0
static var hidden_mod := false
var playing := false
var sfx_bus := "Master"
var music_bus := "Master"
var song_t := 0.0
var beat := 0.0
var health := 0.5
var score := 0
var combo := 0
var max_combo := 0
var misses := 0
var hits := 0
var judge_counts := [0, 0, 0]             # How many PERFECT / GOOD / BAD (the result's breakdown)
var lane_hits := [0, 0, 0, 0]             # Your hits / misses per lane (which lane lets you down)
var lane_misses := [0, 0, 0, 0]
var acc_sum := 0.0
var _notes: Array = []                   # Copies with state: {b, l, s, h, t, end, done, held, missed}
var _held := [false, false, false, false]
var _recv_flash := {"guard": [0.0, 0.0, 0.0, 0.0], "player": [0.0, 0.0, 0.0, 0.0]}
var _poofs: Array = []                   # [pos, col, age]
var fxp := FxScr.new()
var _dt := 0.0                            # This frame's delta (for the hold sparks)
var _judge := ""
var _judge_t := 0.0
var _pose := {"guard": "idle", "player": "idle"}
var _pose_t := {"guard": 0.0, "player": 0.0}
var _blips: Array[AudioStreamPlayer] = []
var _blip_i := 0
var _hold_snd := {}                       # "side:lane" -> the player of a ringing LONG NOTE
var _music: AudioStreamPlayer
var _t := 0.0
var _end_t := 0.0
var _cam_x := 0.0
@warning_ignore("unused_private_class_variable")
var _speed_mul := 1.0
var _count_from := 0.0
var _finished := false
var _focus_i := 0                         # AUTO CAMERA: the next note to look at
var _auto_focus := 0.0                   # -1 the guard sings, 1 the Architect sings
var _auto_focus_b := -1e9                # (beat it switched)
static var draw_us := 0                  # Time spent building the last frame's drawing (perf checks)
var _room: Node2D                         # The room's still parts: drawn ONCE, moved with the camera
var _room_key := ""
## Phones / web: each layer (the room, its moving parts, each figure) is baked into ONE mesh = one draw call
## (their browsers can't batch hundreds of shapes); desktop draws them directly (smoother edges).
var bake := OS.has_feature("web") or OS.has_feature("mobile")
var _room_mesh: ArrayMesh
var _meshes: Array = [null, null, null]   # Kept until the next frame (draw_mesh only keeps the RID)
## THE FLU GLITCH (the "glitch" effect, and on its own in a song whose Architect voice has the Flu): the
## screen tears into shifted bands, splits its colours, drops out, flashes green code. One full-screen
## shader pass, only while it glitches (hidden otherwise = no cost).
const GLITCH_SHADER := """shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float amount = 0.0;
uniform float seed = 0.0;
float h(float n) { return fract(sin(n * 91.345 + seed * 13.17) * 47453.5453); }
void fragment() {
	vec2 uv = SCREEN_UV;
	float band = floor(uv.y * 26.0);
	float tear = step(1.0 - amount * 0.55, h(band));
	uv.x += tear * (h(band + 7.0) - 0.5) * 0.16 * amount;
	vec2 blk = floor(uv * vec2(14.0, 8.0));
	float b = h(blk.x * 3.1 + blk.y * 17.7);
	if (b > 1.0 - amount * 0.07) { uv = fract(uv + vec2(h(b + 2.0) * 0.4, h(b + 5.0) * 0.1)); }
	float sp = 0.012 * amount;
	vec3 c = vec3(texture(screen_tex, uv + vec2(sp, 0.0)).r, texture(screen_tex, uv).g, texture(screen_tex, uv - vec2(sp, 0.0)).b);
	float drop = step(1.0 - amount * 0.12, h(band + 31.0));
	c = mix(c, vec3(0.0), drop * 0.9);
	float code = step(1.0 - amount * 0.18, h(band + 53.0));
	c = mix(c, vec3(c.g * 0.3, 0.35 + c.g * 1.2, c.g * 0.45), code * 0.8);
	c *= 1.0 - 0.18 * amount * step(0.5, fract(FRAGCOORD.y * 0.5));
	COLOR = vec4(c, 1.0);
}"""
var _glitch: ColorRect
var _flu_kick := 0.0                      # Short glitches on the Architect's own notes when his voice has the Flu
var glitch_now := 0.0                     # (how hard it glitched this frame; read by tests / achievements)
var glitch_hits := 0                      # Your notes hit / missed WHILE the screen glitched (achievements)
var glitch_misses := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	for i in 10:
		var p := AudioStreamPlayer.new()
		p.bus = sfx_bus if AudioServer.get_bus_index(sfx_bus) >= 0 else "Master"
		add_child(p)
		_blips.append(p)
	_room = Node2D.new()
	_room.show_behind_parent = true
	add_child(_room)
	_room.draw.connect(_draw_room_static)
	_music = AudioStreamPlayer.new()
	_music.bus = music_bus if AudioServer.get_bus_index(music_bus) >= 0 else "Master"
	add_child(_music)
	_glitch = ColorRect.new()                                     # Last child = drawn over everything
	_glitch.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_glitch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = GLITCH_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	_glitch.material = mat
	_glitch.visible = false
	add_child(_glitch)


## Plays `s` from `from_beat` (a 4-beat count-in first when countdown).
func start(s: Dictionary, from_beat: float = 0.0, countdown: bool = true) -> void:
	song = s
	_notes.clear()
	for n: Dictionary in s["notes"]:
		if float(n["b"]) + float(n.get("h", 0.0)) < from_beat:
			continue
		var t0 := Chart.beat_to_sec(s, float(n["b"]))
		var who := String(n.get("s", "player"))
		var lane := int(n["l"])
		var shown := 3 - lane if mirror and who == "player" else lane          # "sl" keeps the lane's own sound
		_notes.append({"b": float(n["b"]), "l": shown, "sl": lane, "s": who, "h": float(n.get("h", 0.0)),
			"t": t0, "end": Chart.beat_to_sec(s, float(n["b"]) + float(n.get("h", 0.0))), "done": false, "held": false, "missed": false})
	health = 0.5
	score = 0
	combo = 0
	max_combo = 0
	misses = 0
	hits = 0
	judge_counts = [0, 0, 0]
	lane_hits = [0, 0, 0, 0]
	lane_misses = [0, 0, 0, 0]
	g_score = 0
	g_hits = 0
	g_misses = 0
	g_acc_sum = 0.0
	g_combo = 0
	g_max_combo = 0
	_held_g = [false, false, false, false]
	_judge_g_t = 0.0
	acc_sum = 0.0
	glitch_hits = 0
	glitch_misses = 0
	fxp.reset()
	_flu_kick = 0.0
	_finished = false
	_focus_i = 0
	_auto_focus = 0.0
	_auto_focus_b = -1e9
	_count_from = from_beat
	Synth.prepare(s, Chart.sec_per_beat(s) / rate)
	song_t = Chart.beat_to_sec(s, from_beat) - (4.0 * Chart.sec_per_beat(s) if countdown else 0.0)
	_end_t = Chart.beat_to_sec(s, float(s["length"]))
	playing = true
	_music.stop()
	_music.stream = null
	var mp := String(s.get("music", ""))
	if mp != "" and ResourceLoader.exists(mp):
		_music.stream = load(mp)
	grab_focus()


func stop_song(reason: String = "stopped") -> void:
	if not playing:
		return
	playing = false
	_music.stop()
	for k: String in _hold_snd:
		(_hold_snd[k] as AudioStreamPlayer).stop()
	if not _finished:
		_finished = true
		if reason == "clear" and misses == 0 and hits > 0:
			fxp.full_combo()
		finished.emit(_result(reason))


func _result(r: String) -> Dictionary:
	var judged := hits + misses
	return {"result": r, "score": score, "misses": misses, "hits": hits, "max_combo": max_combo,
		"glitch_hits": glitch_hits, "glitch_misses": glitch_misses, "timeline": fxp.timeline_copy(), "length_s": maxf(1.0, _end_t),
		"perfect": int(judge_counts[0]), "good": int(judge_counts[1]), "bad": int(judge_counts[2]),
		"lane_hits": lane_hits.duplicate(), "lane_misses": lane_misses.duplicate(),
		"duet": duet, "g_score": g_score, "g_hits": g_hits, "g_misses": g_misses, "g_max_combo": g_max_combo,
		"g_accuracy": (g_acc_sum / float(g_hits + g_misses) * 100.0) if g_hits + g_misses > 0 else 100.0,
		"accuracy": (acc_sum / float(judged) * 100.0) if judged > 0 else 100.0}


func accuracy() -> float:
	var judged := hits + misses
	return (acc_sum / float(judged) * 100.0) if judged > 0 else 100.0


# ============================================================
# TIME
# ============================================================
func _process(delta: float) -> void:
	_t += delta
	for side: String in ["guard", "player"]:
		_pose_t[side] = float(_pose_t[side]) - delta
		if float(_pose_t[side]) <= 0.0 and _pose[side] != "idle":
			_pose[side] = "idle"
		for l in 4:
			_recv_flash[side][l] = maxf(0.0, float(_recv_flash[side][l]) - delta * 4.0)
	_judge_t -= delta
	_judge_g_t -= delta
	_dt = delta
	fxp.update(delta)
	_flu_kick = maxf(0.0, _flu_kick - delta * 3.5)
	for p: Array in _poofs:
		p[2] = float(p[2]) + delta
	_poofs = _poofs.filter(func(p: Array) -> bool: return float(p[2]) < 0.35)
	if playing:
		song_t += delta * rate
		if _music.stream != null:
			if not _music.playing and song_t >= 0.0 and song_t < _music.stream.get_length():
				_music.pitch_scale = rate
				_music.play(song_t)
			elif _music.playing:
				var mt := _music.get_playback_position() + (AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()) * rate
				if absf(mt - song_t) > 0.05:
					song_t = lerpf(song_t, mt, 0.5)
		beat = Chart.sec_to_beat(song, song_t)
		# AUTO CAMERA: a little before each note, look at the one who sings it
		var lead := 0.5 * Chart.sec_per_beat(song)
		while _focus_i < _notes.size() and float(_notes[_focus_i]["t"]) <= song_t + lead:
			var f := -1.0 if String(_notes[_focus_i]["s"]) == "guard" else 1.0
			if f != _auto_focus:
				_auto_focus = f
				_auto_focus_b = float(_notes[_focus_i]["b"]) - 0.5
			_focus_i += 1
		_update_notes()
		if (health <= 0.0 and not autoplay and not no_fail) or (sudden_death and misses > 0 and not autoplay):
			stop_song("dead")
		elif song_t > _end_t + 0.5:
			stop_song("clear")
	queue_redraw()


func _update_notes() -> void:
	var lose := float(song.get("health_loss", 0.06))
	for n: Dictionary in _notes:
		if bool(n["done"]):
			if float(n["h"]) > 0.0 and bool(n["held"]) and song_t < float(n["end"]):
				var who := String(n["s"])
				_pose[who] = Chart.LANE_NAMES[int(n["l"])].to_lower()
				_pose_t[who] = 0.15
				_recv_flash[who][int(n["l"])] = 1.0
				if who == "player":
					fxp.hold_sparks(_recv_pos(who, int(n["l"])), Chart.LANE_COLS[int(n["l"])], _dt)
				if who == "guard" and duet and not _held_g[int(n["l"])]:
					n["held"] = false                                         # DUET: the guards let go too early
					var gp: AudioStreamPlayer = _hold_snd.get("guard:%d" % int(n.get("sl", n["l"])))
					if gp != null:
						gp.stop()
					health += lose * 0.25
				if who == "player" and not autoplay and not _held[int(n["l"])]:
					n["held"] = false                                         # Let go of a hold too early
					var hp: AudioStreamPlayer = _hold_snd.get("player:%d" % int(n.get("sl", n["l"])))
					if hp != null:
						hp.stop()
					health -= lose * 0.5
			continue
		var side := String(n["s"])
		var t0 := float(n["t"])
		if side == "player" and autoplay and not ghost.is_empty():
			var g := int(ghost.get(note_key(n), 0))
			if g >= FxScr.MISS_MS:
				if song_t > t0 + float(HIT_WINDOWS[2][0]):
					n["done"] = true
					n["missed"] = true
					_miss(int(n["l"]), note_key(n))
			elif song_t >= t0 + float(g) / 1000.0:
				_hit(n, float(g) / 1000.0)
			continue
		if (side == "guard" and not duet) or autoplay:
			if song_t >= t0:
				_hit(n, 0.0)
			continue
		if song_t - hit_offset * rate > t0 + float(HIT_WINDOWS[2][0]):
			n["done"] = true
			n["missed"] = true
			if side == "guard":
				_guard_miss()
			else:
				_miss(int(n["l"]), note_key(n))


## A note's name for the timeline and ghosts: its time in ms and its own (unmirrored) lane.
static func note_key(n: Dictionary) -> String:
	return "%d:%d" % [roundi(float(n["t"]) * 1000.0), int(n.get("sl", n["l"]))]


func _hit(n: Dictionary, dt: float) -> void:
	n["done"] = true
	n["held"] = float(n["h"]) > 0.0
	var side := String(n["s"])
	var l := int(n["l"])
	var snd := int(n.get("sl", l))                                   # (MIRROR: the bar moved, its note did not)
	if float(n["h"]) > 0.0:
		_play_hold(side, snd, float(n["h"]) * Chart.sec_per_beat(song) / rate)   # Its full length: built before the song
	else:
		_play_blip(side, snd, dt)
	_pose[side] = Chart.LANE_NAMES[l].to_lower()
	_pose_t[side] = 0.32 + float(n["h"]) * Chart.sec_per_beat(song) / rate
	_recv_flash[side][l] = 1.0
	_poofs.append([_recv_pos(side, l), Chart.LANE_COLS[l], 0.0])
	if side != "player":
		if duet:
			_guard_judged(dt)
		return
	if glitch_now > 0.02:
		glitch_hits += 1
	if hit_clap and not autoplay:
		if _clap == null:
			_clap = Synth.tick(true)
		_play_stream(_clap)
	fxp.judged(song_t, dt, note_key(n))
	if Art.flu > 0.0 and (hits + l) % 3 == 0:                        # The Flu: his own code stutters as he sings
		_flu_kick = maxf(_flu_kick, minf(1.0, Art.flu * 1.7))
	var w: Array = HIT_WINDOWS[0]
	for hw: Array in HIT_WINDOWS:
		if absf(dt) <= float(hw[0]):
			w = hw
			break
	_judge = String(w[1])
	_judge_t = 0.6
	score += int(w[2])
	acc_sum += float(w[3])
	judge_counts[HIT_WINDOWS.find(w)] = int(judge_counts[HIT_WINDOWS.find(w)]) + 1
	lane_hits[l] = int(lane_hits[l]) + 1
	hits += 1
	combo += 1
	max_combo = maxi(max_combo, combo)
	fxp.combo(combo)
	if w == HIT_WINDOWS[0] or w == HIT_WINDOWS[1]:
		fxp.splash(_recv_pos(side, l), Chart.LANE_COLS[l], w == HIT_WINDOWS[0])
	health = minf(1.0, health + float(song.get("health_gain", 0.023)) * (1.2 if w == HIT_WINDOWS[0] else 1.0))


## DUET: the guards' player hit a bar `dt` s off.
func _guard_judged(dt: float) -> void:
	var w: Array = HIT_WINDOWS[HIT_WINDOWS.size() - 1]
	for hw: Array in HIT_WINDOWS:
		if absf(dt) <= float(hw[0]):
			w = hw
			break
	_judge_g = String(w[1])
	_judge_g_t = 0.6
	g_score += int(w[2])
	g_acc_sum += float(w[3])
	g_hits += 1
	g_combo += 1
	g_max_combo = maxi(g_max_combo, g_combo)
	health = maxf(0.0, health - float(song.get("health_gain", 0.023)) * 0.8)


func _guard_miss() -> void:
	_judge_g = "MISS"
	_judge_g_t = 0.6
	g_misses += 1
	g_combo = 0
	health = minf(1.0, health + float(song.get("health_loss", 0.06)) * 0.5)


func _miss(l: int, key: String = "") -> void:
	if glitch_now > 0.02:
		glitch_misses += 1
	if l >= 0 and l < 4:
		lane_misses[l] = int(lane_misses[l]) + 1
	fxp.judged(song_t, FxScr.MISS, key)
	misses += 1
	combo = 0
	_judge = "MISS"
	_judge_t = 0.6
	health -= float(song.get("health_loss", 0.06))
	if no_fail:
		health = maxf(0.0, health)
	_pose["player"] = "miss"
	_pose_t["player"] = 0.4
	if Art.flu > 0.0:
		_flu_kick = maxf(_flu_kick, minf(1.0, Art.flu * 2.4))
	var p := Synth.make({"wave": "noise", "note": -12, "len": 0.12, "vol": 0.35, "crush": 0.6})
	_play_stream(p)


## A long note: its blip rings for the whole hold (on its own player, so nothing cuts it off).
func _play_hold(side: String, l: int, seconds: float) -> void:
	var bl: Array = (song["blips"] as Dictionary).get(side, [])
	if l >= bl.size():
		return
	var key := "%s:%d" % [side, l]
	var p: AudioStreamPlayer = _hold_snd.get(key)
	if p == null:
		p = AudioStreamPlayer.new()
		p.bus = _blips[0].bus
		add_child(p)
		_hold_snd[key] = p
	p.stream = Synth.make_hold(bl[l], seconds)
	p.play()


@warning_ignore("shadowed_variable")
func _play_blip(side: String, l: int, _dt: float) -> void:
	var bl: Array = (song["blips"] as Dictionary).get(side, [])
	if l < bl.size():
		_play_stream(Synth.make(bl[l]))


func _play_stream(s: AudioStream) -> void:
	var p := _blips[_blip_i]
	_blip_i = (_blip_i + 1) % _blips.size()
	p.stream = s
	p.play()


# ============================================================
# INPUT
# ============================================================
func _lane_of(event: InputEvent) -> int:
	if event is InputEventKey:
		var k := (event as InputEventKey).physical_keycode
		for l in 4:
			if (KEYS[l] as Array).has(k):
				return l
	elif event is InputEventJoypadButton:
		var b := (event as InputEventJoypadButton).button_index
		for l in 4:
			if (PADS[l] as Array).has(b):
				return l
	return -1


## DUET: which side and lane an input is for: Vector2i(0 = guards / 1 = the Architect, lane), or lane -1.
func _duet_lane(event: InputEvent) -> Vector2i:
	if event is InputEventKey:
		var k := (event as InputEventKey).physical_keycode
		for l in 4:
			if int((DUET_KEYS["guard"] as Array)[l]) == k:
				return Vector2i(0, l)
			if int((DUET_KEYS["player"] as Array)[l]) == k:
				return Vector2i(1, l)
	elif event is InputEventJoypadButton:
		var e := event as InputEventJoypadButton
		for l in 4:
			if (PADS[l] as Array).has(e.button_index):
				return Vector2i(0 if e.device == 0 else 1, l)
	elif event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.position.y > size.y * 0.35:
			var half := 0 if t.position.x < size.x * 0.5 else 1
			var x := t.position.x - (0.0 if half == 0 else size.x * 0.5)
			return Vector2i(half, clampi(int(x / (size.x * 0.5) * 4.0), 0, 3))
	return Vector2i(0, -1)


func _duet_input(event: InputEvent) -> void:
	if event is InputEventKey and (event as InputEventKey).echo:
		return
	var sl := _duet_lane(event)
	if sl.y < 0:
		return
	accept_event()
	var pressed := event.is_pressed()
	var side := "guard" if sl.x == 0 else "player"
	if sl.x == 0:
		_held_g[sl.y] = pressed
	else:
		_held[sl.y] = pressed
	if not pressed:
		return
	_recv_flash[side][sl.y] = 0.6
	var best: Dictionary = {}
	var bd := 1e9
	for n: Dictionary in _notes:
		if bool(n["done"]) or String(n["s"]) != side or int(n["l"]) != sl.y:
			continue
		var dt := song_t - hit_offset * rate - float(n["t"])
		if absf(dt) <= float(HIT_WINDOWS[2][0]) and absf(dt) < bd:
			bd = absf(dt)
			best = n
	if not best.is_empty():
		_hit(best, song_t - hit_offset * rate - float(best["t"]))


func _gui_input(event: InputEvent) -> void:
	if not playing or autoplay:
		return
	if duet:
		_duet_input(event)
		return
	var l := -1
	var pressed := false
	if event is InputEventScreenTouch:
		var e := event as InputEventScreenTouch
		if e.position.y > size.y * 0.35:
			l = clampi(int(e.position.x / size.x * 4.0), 0, 3)
			pressed = e.pressed
	elif event is InputEventKey and not (event as InputEventKey).echo:
		l = _lane_of(event)
		pressed = (event as InputEventKey).pressed
	elif event is InputEventJoypadButton:
		l = _lane_of(event)
		pressed = (event as InputEventJoypadButton).pressed
	if l < 0:
		return
	accept_event()
	_held[l] = pressed
	if not pressed:
		return
	_recv_flash["player"][l] = 0.6
	var best: Dictionary = {}
	var bd := 1e9
	for n: Dictionary in _notes:
		if bool(n["done"]) or String(n["s"]) != "player" or int(n["l"]) != l:
			continue
		var dt := song_t - hit_offset * rate - float(n["t"])
		if absf(dt) <= float(HIT_WINDOWS[2][0]) and absf(dt) < bd:
			bd = absf(dt)
			best = n
	if not best.is_empty():
		_hit(best, song_t - hit_offset * rate - float(best["t"]))


func _unhandled_input(event: InputEvent) -> void:
	if has_focus():
		return
	_gui_input(event)


# ============================================================
# EFFECTS (from the song's effect list)
# ============================================================
func _fx() -> Dictionary:
	var out := {"flash": Color(0, 0, 0, 0), "shake": 0.0, "zoom": 0.0, "zap": 0.0, "sparks": 0.0, "dark": 0.0,
		"focus": 0.0, "focus_b": -1e9, "text": "", "text_a": 0.0, "speed": 1.0, "hurt": 0.0, "glitch": 0.0}
	if song.is_empty():
		return out
	for e: Dictionary in song["effects"]:
		var b0 := float(e["b"])
		if b0 > beat:
			break
		var d := maxf(0.05, float(e.get("d", 1.0)))
		var k := (beat - b0) / d
		var v := float(e.get("v", 1.0))
		match String(e["k"]):
			"focus_guard":
				out["focus"] = -1.0
				out["focus_b"] = b0
			"focus_player":
				out["focus"] = 1.0
				out["focus_b"] = b0
			"focus_both":
				out["focus"] = 0.0
				out["focus_b"] = b0
			"speed":
				out["speed"] = maxf(0.2, v * 2.0)
		if k > 1.0:
			continue
		var fade := 1.0 - k
		match String(e["k"]):
			"flash":
				var c := Chart.color_of(String(e.get("c", "")), Color.WHITE)
				out["flash"] = Color(c.r, c.g, c.b, v * fade * 0.85)
			"shake":
				out["shake"] = maxf(float(out["shake"]), v * fade)
			"zoom":
				out["zoom"] = maxf(float(out["zoom"]), v * fade)
			"zap":
				out["zap"] = maxf(float(out["zap"]), v * (0.6 + 0.4 * fade))
			"sparks":
				out["sparks"] = maxf(float(out["sparks"]), v * fade)
			"dark":
				out["dark"] = maxf(float(out["dark"]), v * minf(1.0, minf(k * 6.0, (1.0 - k) * 6.0)))
			"text":
				out["text"] = String(e.get("t", ""))
				out["text_a"] = minf(1.0, minf(k * 8.0, (1.0 - k) * 4.0))
			"hurt":
				out["hurt"] = maxf(float(out["hurt"]), v * fade)
			"glitch":                                              # Stutters on and off for its whole length
				var on := 1.0 if fmod(beat * 4.0 + b0 * 7.0, 1.0) < 0.6 else 0.35
				out["glitch"] = maxf(float(out["glitch"]), v * on * minf(1.0, (1.0 - k) * 4.0))
	return out


# ============================================================
# DRAWING
# ============================================================
func _lane_x(side: String, l: int) -> float:
	var base := size.x * (0.07 if side == "guard" else 0.57)
	return base + float(l) * size.x * 0.095


func _recv_pos(side: String, l: int) -> Vector2:
	return Vector2(_lane_x(side, l) + size.x * 0.04, size.y * 0.12)


func _draw_room_static() -> void:
	if not bake:
		Art.draw_room_static(_room, String(song.get("stage", "chair")), size)
		return
	var mc := MeshC.new()
	mc.view_size = size
	Art.draw_room_static(mc, String(song.get("stage", "chair")), size)
	_room_mesh = mc.build()
	if _room_mesh != null:
		_room.draw_mesh(_room_mesh, null)


## Draws one layer: straight onto the stage, or (bake) recorded into a mesh and drawn in one go.
func _layer(i: int, xf: Transform2D, painter: Callable) -> void:
	draw_set_transform_matrix(xf)
	if not bake:
		painter.call(self)
		return
	var mc := MeshC.new()
	mc.view_size = size
	painter.call(mc)
	_meshes[i] = mc.build()
	if _meshes[i] != null:
		draw_mesh(_meshes[i], null)


func _draw() -> void:
	var t_us := Time.get_ticks_usec()
	_draw_all()
	draw_us = Time.get_ticks_usec() - t_us


func _draw_all() -> void:
	var sz := size
	var fx := _fx()
	var stage := String(song.get("stage", "chair"))
	var shake := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 22.0 * float(fx["shake"])
	# The camera follows whoever sings (FNF); a focus effect wins until the other side starts singing
	var want := float(fx["focus"]) if float(fx["focus_b"]) >= _auto_focus_b else _auto_focus
	_cam_x = lerpf(_cam_x, want, 0.07)
	var zoom := 1.0 + 0.08 * float(fx["zoom"]) + 0.08 * absf(_cam_x)
	# Room + characters (they move with the camera)
	var base := Transform2D(0.0, Vector2(zoom, zoom), 0.0, sz * 0.5 + shake - Vector2(_cam_x * sz.x * 0.16, 0)) * Transform2D(0.0, -sz * 0.5)
	Art.beat = beat if playing else _t * 2.0                                  # The idle bop follows the song (120 BPM before it)
	var pb: Array = (song.get("blips", {}) as Dictionary).get("player", [])
	Art.flu = float((pb[0] as Dictionary).get("glitch", 0.0)) if not pb.is_empty() else 0.0
	var key := "%s|%s" % [stage, sz]
	if key != _room_key:
		_room_key = key
		_room.queue_redraw()
	_room.transform = base
	_layer(0, base, func(cv: Variant) -> void: Art.draw_room_anim(cv, stage, sz, _t))
	var s := sz.y / 900.0 * 0.95
	var inten := maxf(float(fx["zap"]), maxf(float(fx["sparks"]), float(fx["hurt"])))
	var ppose := String(_pose["player"])
	if float(fx["hurt"]) > 0.3 and ppose == "idle":
		ppose = "hurt"
	var gpose := String(_pose["guard"])
	_layer(1, base * Transform2D(0.0, Vector2(s, s), 0.0, Vector2(sz.x * 0.26, sz.y * 0.86)), func(cv: Variant) -> void: Art.draw_guard(cv, stage, gpose, _t))
	_layer(2, base * Transform2D(0.0, Vector2(s, s), 0.0, Vector2(sz.x * 0.7, sz.y * 0.86)), func(cv: Variant) -> void: Art.draw_architect(cv, stage, ppose, _t, inten))
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if float(fx["dark"]) > 0.0:
		draw_rect(Rect2(Vector2.ZERO, sz), Color(0, 0, 0, clampf(float(fx["dark"]), 0.0, 0.92)))
	if float(fx["zap"]) > 0.05:
		_zaps(sz, float(fx["zap"]))
	# The receivers and the bars
	var font := ThemeDB.fallback_font
	var speed := float(song.get("speed", 1.0)) * float(fx["speed"])
	var px_per_s := sz.y * 0.62 * speed * scroll_mul
	var bw := minf(sz.x * 0.085, sz.y * 0.11) * note_scale       # The notes: big shapes (one per lane)
	var nr := bw * 0.5
	for side: String in ["guard", "player"]:
		for l in 4:
			var rp := _recv_pos(side, l)
			var col: Color = Chart.LANE_COLS[l]
			var fl := float(_recv_flash[side][l])
			Chart.draw_shape(self, l, rp, nr * (1.0 + 0.12 * fl), col, 0.85, 0.2 + 0.7 * fl)
	for n: Dictionary in _notes:
		var side2 := String(n["s"])
		var l2 := int(n["l"])
		var col2: Color = Chart.LANE_COLS[l2]
		var x := _recv_pos(side2, l2).x
		var y := sz.y * 0.12 + (float(n["t"]) - song_t) * px_per_s
		var y_end := sz.y * 0.12 + (float(n["end"]) - song_t) * px_per_s
		if y_end < -nr * 2.0 or y > sz.y + nr * 2.0:
			continue
		if float(n["h"]) > 0.0 and not bool(n["missed"]):                    # The hold's tail
			var top := maxf(y, sz.y * 0.12) if bool(n["done"]) else y
			if y_end > top:
				draw_rect(Rect2(x - bw * 0.16, top, bw * 0.32, y_end - top), Color(col2.r, col2.g, col2.b, 0.6))
		if bool(n["done"]):
			continue
		var a := 0.35 if bool(n["missed"]) else 1.0
		if hidden_mod and side2 == "player" and not bool(n["missed"]):          # HIDDEN: gone before the receivers
			a *= clampf((y - sz.y * 0.36) / (sz.y * 0.16), 0.0, 1.0)
			if a <= 0.01:
				continue
		Chart.draw_shape(self, l2, Vector2(x, y), nr, col2, a)
	for p: Array in _poofs:                                                   # POOF
		var k := float(p[2]) / 0.35
		var pc: Color = p[1]
		draw_arc(p[0], bw * (0.4 + 0.6 * k), 0.0, TAU, 24, Color(pc.r, pc.g, pc.b, 1.0 - k), 4.0, true)
		for i in 6:
			var d := Vector2.from_angle(TAU * float(i) / 6.0) * bw * (0.3 + 0.7 * k)
			draw_circle(p[0] + d, 4.0 * (1.0 - k), Color(1, 1, 1, 1.0 - k))
	fxp.draw(self, Vector2((_recv_pos("player", 0).x + _recv_pos("player", 3).x) * 0.5, sz.y * 0.34), font)
	if error_bar and not autoplay:
		var ex := (_recv_pos("player", 0).x + _recv_pos("player", 3).x) * 0.5
		fxp.draw_error_bar(self, Vector2(ex, sz.y * 0.12 + nr + 22.0), (_recv_pos("player", 3).x - _recv_pos("player", 0).x) * 0.8, HIT_WINDOWS)
	# Health bar (tug of war: the guards on the left, the Architect on the right)
	var hb := Rect2(sz.x * 0.25, sz.y * 0.93, sz.x * 0.5, 14)
	draw_rect(hb.grow(3), Color(0, 0, 0, 0.8))
	var split := hb.position.x + hb.size.x * (1.0 - clampf(health, 0.0, 1.0))
	draw_rect(Rect2(hb.position, Vector2(split - hb.position.x, hb.size.y)), Art.TRIM)
	draw_rect(Rect2(Vector2(split, hb.position.y), Vector2(hb.end.x - split, hb.size.y)), Art.GREEN)
	draw_circle(Vector2(split - 16, hb.get_center().y), 14, Art.CLOUD)
	draw_circle(Vector2(split - 16 - 5, hb.get_center().y), 3, Color(0.8, 0.55, 1.0))
	draw_circle(Vector2(split - 16 + 5, hb.get_center().y), 3, Color(0.8, 0.55, 1.0))
	draw_circle(Vector2(split + 16, hb.get_center().y), 14, Art.WHITE)
	draw_rect(Rect2(split + 6, hb.get_center().y - 4, 20, 7), Art.VISOR)
	var info := "SCORE %d   |   MISSES %d   |   ACCURACY %.1f%%" % [score, misses, accuracy()]
	if pace_best >= 0 and not autoplay:
		info += "   |   BEST PACE %+d" % (score - pace_best)
	if hits + misses > 0 and not autoplay:                                # The rank you are on right now
		var acc := accuracy()
		var rk := "S" if acc >= 95.0 else ("A" if acc >= 90.0 else ("B" if acc >= 80.0 else ("C" if acc >= 70.0 else "D")))
		draw_string_outline(font, Vector2(sz.x - 70, 52), rk, HORIZONTAL_ALIGNMENT_CENTER, 50, 40, 6, Color(0, 0, 0, 0.8))
		draw_string(font, Vector2(sz.x - 70, 52), rk, HORIZONTAL_ALIGNMENT_CENTER, 50, 40, Color(1.0, 0.85, 0.3) if rk == "S" else Color(1, 1, 1, 0.85))
	# The song's progress: a thin line along the top
	if _end_t > 0.0:
		var k := clampf(song_t / _end_t, 0.0, 1.0)
		draw_rect(Rect2(0, 0, sz.x, 3), Color(1, 1, 1, 0.12))
		draw_rect(Rect2(0, 0, sz.x * k, 3), Color(0.75, 0.55, 1.0, 0.8))
	if duet:
		info = "GUARDS %d  (%d MISSES)      -      THE ARCHITECT %d  (%d MISSES)" % [g_score, g_misses, score, misses]
		if _judge_g_t > 0.0:
			var ga := clampf(_judge_g_t * 3.0, 0.0, 1.0)
			var gc := Color(1.0, 0.35, 0.3) if _judge_g == "MISS" else Color(0.8, 0.6, 1.0)
			var gy := sz.y * 0.42 - (0.6 - _judge_g_t) * 30.0
			draw_string_outline(font, Vector2(sz.x * 0.15, gy), _judge_g, HORIZONTAL_ALIGNMENT_CENTER, sz.x * 0.3, 34, 6, Color(0, 0, 0, ga))
			draw_string(font, Vector2(sz.x * 0.15, gy), _judge_g, HORIZONTAL_ALIGNMENT_CENTER, sz.x * 0.3, 34, Color(gc.r, gc.g, gc.b, ga))
			if g_combo > 2:
				draw_string(font, Vector2(sz.x * 0.15, gy + 34), "%d COMBO" % g_combo, HORIZONTAL_ALIGNMENT_CENTER, sz.x * 0.3, 20, Color(1, 1, 1, ga))
	draw_string(font, Vector2(0, sz.y * 0.985), info, HORIZONTAL_ALIGNMENT_CENTER, sz.x, 16, Color(1, 1, 1, 0.9))
	if _judge_t > 0.0:
		var ja := clampf(_judge_t * 3.0, 0.0, 1.0)
		var jc := Color(1.0, 0.85, 0.3) if _judge.begins_with("PERFECT") else (Color(0.5, 1.0, 0.5) if _judge == "GOOD!" else (Color(1.0, 0.35, 0.3) if _judge == "MISS" else Color(0.8, 0.8, 0.8)))
		var jy := sz.y * 0.42 - (0.6 - _judge_t) * 30.0
		draw_string_outline(font, Vector2(sz.x * 0.55, jy), _judge, HORIZONTAL_ALIGNMENT_CENTER, sz.x * 0.3, 34, 6, Color(0, 0, 0, ja))
		draw_string(font, Vector2(sz.x * 0.55, jy), _judge, HORIZONTAL_ALIGNMENT_CENTER, sz.x * 0.3, 34, Color(jc.r, jc.g, jc.b, ja))
		if combo > 2:
			draw_string(font, Vector2(sz.x * 0.55, jy + 34), "%d COMBO" % combo, HORIZONTAL_ALIGNMENT_CENTER, sz.x * 0.3, 20, Color(1, 1, 1, ja))
	# The count-in
	if playing and song_t < Chart.beat_to_sec(song, _count_from):
		var left := (Chart.beat_to_sec(song, _count_from) - song_t) / Chart.sec_per_beat(song)
		var words := ["GO!", "1", "2", "3"]
		var wi := clampi(int(floor(left)), 0, 3)
		draw_string_outline(font, Vector2(0, sz.y * 0.5), String(words[wi]), HORIZONTAL_ALIGNMENT_CENTER, sz.x, 72, 8, Color.BLACK)
		draw_string(font, Vector2(0, sz.y * 0.5), String(words[wi]), HORIZONTAL_ALIGNMENT_CENTER, sz.x, 72, Color(1.0, 0.9, 0.5))
	if String(fx["text"]) != "" and float(fx["text_a"]) > 0.0:
		var ta := float(fx["text_a"])
		draw_string_outline(font, Vector2(0, sz.y * 0.55), String(fx["text"]), HORIZONTAL_ALIGNMENT_CENTER, sz.x, 60, 8, Color(0, 0, 0, ta))
		draw_string(font, Vector2(0, sz.y * 0.55), String(fx["text"]), HORIZONTAL_ALIGNMENT_CENTER, sz.x, 60, Color(1, 1, 1, ta))
	var fc: Color = fx["flash"]
	if fc.a > 0.0:
		draw_rect(Rect2(Vector2.ZERO, sz), fc)
	glitch_now = clampf(maxf(float(fx["glitch"]), _flu_kick), 0.0, 1.0)
	_glitch.visible = glitch_now > 0.02
	if _glitch.visible:
		var gm := _glitch.material as ShaderMaterial
		gm.set_shader_parameter("amount", glitch_now)
		gm.set_shader_parameter("seed", floorf(_t * 14.0))           # New tears ~14 times a second (a stutter, not a blur)


func _zaps(sz: Vector2, v: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(_t * 20.0)
	for i in int(2 + 4 * v):
		var p := Vector2(rng.randf() * sz.x, 0)
		var pts := PackedVector2Array([p])
		while p.y < sz.y * 0.85:
			p += Vector2(rng.randf_range(-40, 40), rng.randf_range(30, 70))
			pts.append(p)
		draw_polyline(pts, Color(0.6, 0.8, 1.0, 0.5 * v), 6.0, true)
		draw_polyline(pts, Color(1, 1, 1, 0.9 * v), 2.0, true)
