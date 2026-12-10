class_name StoryCutscene
extends CanvasLayer
## FULL-SCREEN STORY CUTSCENES (drawn in code, like CaveFall). `finished` fires at the end.
## Any key / click / tap skips (after a short moment).
##
##   "elevator"     Colosseum 2 intro: you ride a platform elevator UP out of hell. Girders
##                  rush past, the lava falls away below, light grows above... and far
##                  below, a pair of huge eyes starts to glow (the Architect Chorus).
##   "sewer_fall"   The floor of the Enlightened city breaks: you fall into the sewers -
##                  wet bricks and pipes rushing past, green fog, a splash at the bottom.
##   "corpse_climb" After Blasphemy Caeser: the serpent's corpse crashes down into the chasm
##                  and becomes a stairway; you climb it to a shrine glowing at the top.

signal finished

const DURATION := {"elevator": 6.5, "sewer_fall": 3.4, "corpse_climb": 8.0, "throne_wake": 6.0, "cave_roll": 5.0, "void_fall": 3.6,
	"c5_intro": 6.5, "mountain_climb": 8.0, "reach_peak": 6.0, "fall_to_earth": 11.0,
	"enl_chase": 7.5, "enl_end": 10.0,
	"ls_capture": 13.0, "ls_timestop": 17.0, "ls_free": 8.0, "ls_bridge": 15.0,
	"belly_reveal": 16.0,
	"intro_walk": 4.2, "intro_fly": 4.4, "intro_fall": 3.8, "intro_gate": 4.6, "intro_boss": 4.8}
const MUSIC := {"elevator": "story_ascent", "sewer_fall": "story_sewers", "corpse_climb": "story_ascent",
	"throne_wake": "story_throne", "cave_roll": "story_darkcave", "void_fall": "story_void",
	"c5_intro": "story_ascent", "mountain_climb": "story_cave", "reach_peak": "story_altar", "fall_to_earth": "menu",
	"enl_chase": "story_chase", "enl_end": "story_altar",
	"ls_capture": "story_last_stretch", "ls_timestop": "boss_hollow_architect", "tf_the_sun": "boss_consumer", "tf_enlightened_one": "boss_enlightened", "tf_blasphemy_caeser": "boss_caeser", "tf_forge_father": "boss_forge_father", "ls_free": "story_throne", "ls_bridge": "story_soul",
	"belly_reveal": "story_belly_figures"}
## [start, end, title, subtitle]
const CAPTIONS := {
	"elevator": [[0.6, 3.2, "COLOSSEUM 2: THE ASCENT", ""], [3.4, 6.0, "THE ELEVATOR FROM HELL", "Up... out of the depths."]],
	"sewer_fall": [[0.5, 3.0, "THE SEWERS", "Down into the dark and the filth..."]],
	"corpse_climb": [[0.4, 2.8, "THE SERPENT FALLS", ""], [3.4, 7.6, "A STAIRWAY OF BONE", "You climb the corpse to the shrine above."]],
	"throne_wake": [[0.8, 3.0, "COLOSSEUM 3: THE BURNING CROWN", ""], [3.2, 5.6, "THE BURNING THRONE ROOM", "You wake up. The throne is empty... and everything is on fire."]],
	"cave_roll": [[0.6, 2.6, "COLOSSEUM 4: THE VOID BELOW", "You are the ARCHITECT now."], [2.8, 4.6, "THE OVERGROUND DARK CAVE", "Something crawls in the dark..."]],
	"void_fall": [[0.5, 3.2, "INTO THE VOID", "The floor is gone. Bones below. Nothing but dark."]],
	# Colosseum 5 (painted by C5Cutscenes)
	"c5_intro": [[0.6, 3.0, "COLOSSEUM 5: THE FINAL ASCENT", ""], [3.2, 6.0, "TWO HEROES, ONE ROAD", "At the top of the mountain... The Sun."]],
	"mountain_climb": [[0.5, 3.5, "THE CLIMB", "Mother Nature is gone. The mountain is next."], [4.0, 7.4, "A CAVE OF FIRE", "Near the top, the rock glows red. Someone is waiting."]],
	"reach_peak": [[0.5, 2.6, "THE PEAK", ""], [3.0, 5.4, "THE SUN", "No turning back."]],
	"fall_to_earth": [[0.6, 3.4, "THE CONSUMER EXPLODES", ""], [4.0, 8.0, "YOU FALL BACK TO EARTH", "...and the sky is finally quiet."],
		[8.4, 10.6, "BUT SOMEONE SAW EVERYTHING", "The Enlightened One is running.  NEXT: THE ENLIGHTENED CHASE"]],
	# The Enlightened Chase (painted by C6Cutscenes)
	"enl_chase": [[0.5, 3.4, "THE ENLIGHTENED CHASE", ""], [3.8, 7.0, "HE IS RUNNING", "Your partner is hurt and can't follow.  You go alone."]],
	"enl_end": [[0.5, 3.0, "AS HE TURNS TO LEAVE...", ""], [3.3, 6.3, "THE SKY GOES DARK", "Everything he threw rises into a DARK CLOUD."],
		[6.8, 9.6, "THE STORM", "It has seen everything."]],
	# The Last Stretch (ScenesLast)
	"ls_capture": [[0.5, 3.4, "HALCYON", "A town at last. Glass, copper... and a spiral over every door."], [3.8, 6.4, "THEY WORSHIP THE STORM", "And they know exactly who you are.  GRADE FTE."],
		[6.8, 9.2, "STORM-RODS", ""], [10.0, 12.6, "THE CELLS OF HALCYON", "Three cages.  Three prisoners."]],
	"ls_timestop": [[0.5, 3.0, "THE CELLS OF HALCYON", "The Architect opens his eyes.  He knows who he is now."], [3.4, 5.6, "TIME STOPS", ""],
		[6.2, 10.0, "NOTHING MOVES", "Not the guards.  Not the rain.  Not the Storm."], [10.4, 12.2, "A SPARK IN THE SQUARE", ""],
		[12.8, 16.4, "HALCYON BURNS", "Peace and freedom for the good.  Pain and enclosure for the evil."]],
	"ls_free": [[0.5, 3.0, "THE CELLS", "He came back for them."], [4.6, 7.4, "FREE", ""]],
	"ls_bridge": [[0.5, 3.6, "OUT OF THE FIRE", "Something builds itself, plank by plank of light."], [4.2, 7.6, "A BRIDGE INTO THE STORM", ""],
		[8.4, 11.6, "THE LAST STRETCH", "Three of them.  One road left."], [12.0, 14.6, "TO BE CONTINUED...", ""]],
	# Belly of the Monstrosity (BellyScenes)
	"belly_reveal": [[0.4, 2.8, "THE SEWERS", "Almost out...  and the ground gives way."], [13.2, 15.6, "TWO STRANGERS", "Green and gold.  Silver and blue."]],
}

## ANIMATED VIDEO versions (rendered in Blender, tools/blender/mappa_timestop.py - MAPPA-style anime):
## played instead of the 3D / 2D version when the file is there. [path, length in seconds]
## "tf_<boss id>" = a boss's MAJOR PHASE CHANGE (StoryManager._on_boss_transform plays it when it exists).
const VIDEO := {"ls_timestop": ["res://art/cutscenes/ls_timestop.ogv", 32.6],
	"ls_capture": ["res://art/cutscenes/ls_capture.ogv", 21.0],
	"tf_the_sun": ["res://art/cutscenes/tf_the_sun.ogv", 14.5],
	"tf_enlightened_one": ["res://art/cutscenes/tf_enlightened_one.ogv", 11.5],
	"tf_blasphemy_caeser": ["res://art/cutscenes/tf_blasphemy_caeser.ogv", 13.0],
	"tf_forge_father": ["res://art/cutscenes/tf_forge_father.ogv", 12.0],
	"ls_free": ["res://art/cutscenes/ls_free.ogv", 9.0],
	"ls_bridge": ["res://art/cutscenes/ls_bridge.ogv", 15.0],
	"tnff_door": ["res://art/cutscenes/tnff_door.ogv", 28.5],
	"tnff_hideout": ["res://art/cutscenes/tnff_hideout.ogv", 14.0],
	"tnff_keys": ["res://art/cutscenes/tnff_keys.ogv", 11.0],
	"tnff_storm": ["res://art/cutscenes/tnff_storm.ogv", 14.0],
	"mech_capture": ["res://art/cutscenes/mech_capture.ogv", 20.0],
	"mech_escape": ["res://art/cutscenes/mech_escape.ogv", 22.0]}
## Captions over a video (its own timing; the film itself carries the story, so only a few).
const VIDEO_CAPTIONS := {
	"ls_capture": [[0.8, 3.2, "HALCYON", "A town at last.  Glass, copper... and a spiral over every door."],
		[3.6, 6.4, "THEY WORSHIP THE STORM", "And they know exactly who you are.  GRADE FTE."], [16.4, 18.8, "THE CELLS OF HALCYON", ""]],
	"tf_the_sun": [[12.0, 14.2, "THE CONSUMER", "The orange glow swallows her whole."]],
	"tf_enlightened_one": [[8.8, 11.2, "ASCENDED", "He rises into the light."]],
	"tf_forge_father": [[5.0, 7.0, "HE MELTS HIMSELF INTO THE METAL...", ""], [10.8, 11.8, "THE METALLIC ABOMINATION", ""]],
	"ls_free": [[0.5, 2.6, "THE CELLS", "He came back for them."]],
	"ls_bridge": [[1.0, 3.8, "OUT OF THE FIRE", "Something builds itself, plank by plank of light."], [4.4, 6.8, "A BRIDGE INTO THE STORM", ""],
		[8.4, 11.2, "THE LAST STRETCH", "Three of them.  One road left."], [11.8, 14.4, "TO BE CONTINUED...", ""]],
	"tf_blasphemy_caeser": [[4.2, 6.0, "IT GROWS ARMS...", ""], [7.0, 8.4, "...AND A FACE", ""], [10.9, 12.8, "THE BLASPHEMY BLADE", "Pulled from its own throat."]],
	# THE NEED FOR FREEDOM - the Storm language is never translated (StormLore.md)
	"tnff_door": [[0.8, 3.6, "THE NEED FOR FREEDOM", "The bridge ends at a door in the Storm."], [17.2, 19.0, "SHOK ISTU ENUL?", ""],
		[19.2, 21.0, "DIS, UHT SIN ILLERI", ""], [21.8, 23.6, "HUNH OP U ESRU GUIBE?", ""]],
	"tnff_hideout": [[0.8, 3.6, "THE SEWERS", "Under the Storm's own floor."]],
	"tnff_keys": [[0.6, 2.8, "THE LIVER", "Three keys.  IMMEDIATE SHUTDOWN."]],
	"tnff_storm": [[10.4, 13.6, "THE LIVER ROTS", "Under its skin: every material in the world, squished together."]],
	# THE MECHANISTS (lore by the user)
	"mech_capture": [[0.6, 3.0, "THE MECHANISTS", "Out of that part of the Storm, before anyone calls them suspects."], [8.0, 10.0, "TYUI", ""],
		[17.6, 19.8, "A SMALL CELL FOR ONE", "The machines for the other."]],
	"mech_escape": [[0.6, 2.8, "THE RIPPING ROOM", "The winches are off.  The guards walk away."], [7.6, 9.4, "THE WARRIOR", "About thirty inmates didn't make it."],
		[19.2, 21.6, "INTO THE SEWERS", "RUN."]],
	"ls_timestop": [[14.8, 17.0, "TIME STOPS", "It feeds on what they know."], [29.6, 32.0, "HALCYON BURNS", "Peace and freedom for the good.  Pain and enclosure for the evil."]],
}

var kind := "elevator"
var hero_art: Script = WarriorArt              # static draw_portrait(c, t)
var _video: VideoStreamPlayer = null           # The animated version (VIDEO), when it plays
## STANDALONE (the Red Console's "cutscene ..."): nobody waits for `finished`, so when it ends the cutscene
## un-pauses the game itself (back to `restore_pause`) and removes itself. (2026-11-30 fix: the console used
## to wait - but it deletes itself when it closes, so the game stayed paused and frozen on the last frame.)
var standalone := false
var restore_pause := false
## Level shown by the "intro_*" kinds (3D level-start cutscenes); 0 = StoryProgress.current_level.
var level := 0

var _stage: Stage3D = null                     # 3D version of this cutscene (Scenes3D), when 3D is on

var _painter: Control
var _t := 0.0
var _len := 4.0
var _done := false
var _hint: Label


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	_len = float(DURATION.get(kind, 4.0))
	if StoryManager.autoplay:
		_len = minf(_len, 2.0)                    # Tests: keep it short
	_start_video()
	_painter = Control.new()
	_painter.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_painter.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_painter)
	_painter.draw.connect(_paint)
	_hint = Label.new()                             # Tells you cutscenes can be skipped
	_hint.text = ""
	_hint.add_theme_font_size_override("font_size", 16)
	_hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.7))
	_hint.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_hint.add_theme_constant_override("outline_size", 5)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_hint.offset_left = -280
	_hint.offset_top = -40
	_hint.offset_right = -18
	_hint.offset_bottom = -12
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.modulate.a = 0.0
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hint)
	if level <= 0:
		level = StoryProgress.current_level
	if _video == null and not _fetching:
		_build_3d()
	var m := String(MUSIC.get(kind, ""))
	if kind.begins_with("intro_"):
		m = String(StoryLevels.map_of(level).get("music", ""))
		if m == "none":
			m = ""
	if m != "":
		SoundManager.play_music(m)
	match kind:
		"elevator":
			SoundManager.play_sfx("chain", -6.0)
			SoundManager.play_sfx("rumble", -8.0)
		"sewer_fall":
			SoundManager.play_sfx("stone", -2.0)
			SoundManager.play_sfx("dash")
		"corpse_climb":
			SoundManager.play_sfx("rumble")
		"throne_wake":
			SoundManager.play_sfx("flame", -4.0)
		"cave_roll":
			SoundManager.play_sfx("stone", -4.0)
		"void_fall":
			SoundManager.play_sfx("dash")
			SoundManager.play_sfx("void_goo", -4.0)
		"mountain_climb":
			SoundManager.play_sfx("whoosh", -6.0)
		"reach_peak":
			SoundManager.play_sfx("holy")
		"fall_to_earth":
			SoundManager.play_sfx("explosion")
			SoundManager.play_sfx("whoosh")
		"enl_chase":
			SoundManager.play_sfx("dash")
		"enl_end":
			SoundManager.play_sfx("rumble")
			SoundManager.play_sfx("holy", -4.0)
		"ls_capture", "ls_free":
			SoundManager.play_sfx("whoosh", -6.0)
		"ls_timestop", "ls_bridge":
			SoundManager.play_sfx("rumble", -6.0)


func _input(event: InputEvent) -> void:
	if _done or _t < 0.6:
		return
	var skip: bool = (event is InputEventKey and event.pressed and not event.echo) \
		or (event is InputEventMouseButton and event.pressed) \
		or (event is InputEventJoypadButton and event.pressed) \
		or (event is InputEventScreenTouch and event.pressed)
	if skip:
		get_viewport().set_input_as_handled()
		_finish()


func _process(delta: float) -> void:
	if _fetching:
		_painter.queue_redraw()
		return
	_last_t = _t
	_t += delta
	if _video != null and _t > 1.0 and not _video.is_playing():
		_finish()                                                    # The film ended
		return
	_painter.queue_redraw()
	if _hint:
		_hint.modulate.a = clampf((_t - 0.6) * 2.0, 0.0, 1.0) * clampf((_len - _t) * 2.0, 0.0, 1.0)
	if _stage != null:
		_stage.update(_t * float(DURATION.get(kind, _len)) / _len)     # Story time drives the 3D scene
	# One-shot sounds along the way
	match kind:
		"sewer_fall":
			if _cross(2.6):
				SoundManager.play_sfx("splash")
				SoundManager.play_sfx("explosion", -10.0)
		"corpse_climb":
			if _cross(1.6):
				SoundManager.play_sfx("slam")
				SoundManager.play_sfx("explosion", -6.0)
			if _cross(6.6):
				SoundManager.play_sfx("holy")
		"elevator":
			if _cross(4.6):
				SoundManager.play_sfx("rumble", -4.0)
		"ls_capture":
			if _cross(6.6):
				SoundManager.play_sfx("beam")
			for c in 3:
				if _cross(10.2 + float(c) * 0.5):
					SoundManager.play_sfx("chain", -2.0)
		"ls_timestop":
			if _video != null:
				_film_sfx()                                          # The animated film: its own cues
			else:
				if _cross(3.3):
					SoundManager.play_sfx("ultimate")
				if _cross(4.4):
					SoundManager.play_sfx("slam")
				for i in 7:
					if _cross(7.0 + float(i) * 0.5):
						SoundManager.play_sfx("sword_slash", -4.0)
				if _cross(11.4):
					SoundManager.play_sfx("flame")
				if _cross(12.4):
					SoundManager.play_sfx("explosion")
					SoundManager.play_sfx("flame")
		"ls_free":
			if _cross(3.0) or _cross(3.6):
				SoundManager.play_sfx("chain")
		"ls_bridge":
			if _cross(1.5):
				SoundManager.play_sfx("holy")
		"belly_reveal":
			if _cross(0.5):
				SoundManager.play_sfx("stone")
				SoundManager.play_sfx("rumble", -2.0)
			if _cross(1.5):
				SoundManager.play_sfx("slam", -4.0)
			if _cross(BellyScenes.LINE_AT):
				SoundManager.say("figure_not_so_strong", "Not so strong now, huh?", 0.8, 0.9)
			if _cross(10.0):
				SoundManager.play_sfx("whoosh", -4.0)
			if _cross(BellyScenes.BOOM_AT):
				SoundManager.play_sfx("explosion")
				SoundManager.play_sfx("flame", -4.0)
	if _video != null and FILM_CUES.has(kind):
		for c in FILM_CUES[kind]:
			if _last_t < float(c[0]) and _t >= float(c[0]):
				SoundManager.play_sfx(String(c[1]), float(c[2]))
	if _t >= _len:
		_finish()


var _last_t := 0.0

## Sounds of the other animated films (VIDEO), on each film's own clock: [time, sfx, volume].
const FILM_CUES := {
	"ls_capture": [[1.2, "rumble", -6.0], [8.0, "slam", -8.0], [8.4, "slam", -8.0], [11.32, "slam", 0.0], [12.0, "beam", 0.0],
		[12.02, "explosion", -4.0], [12.3, "slam", -4.0], [16.4, "chain", 0.0], [17.0, "chain", 0.0], [17.9, "chain", 0.0], [19.9, "roar", -12.0]],
	"tf_the_sun": [[0.4, "holy", -4.0], [2.0, "rumble", -2.0], [4.0, "flame", -6.0], [5.8, "sword_slash", 0.0], [6.1, "sword_slash", -3.0],
		[7.0, "flame", -2.0], [8.8, "roar", -6.0], [10.8, "slam", 0.0], [10.95, "explosion", 0.0], [11.0, "roar", 0.0], [11.2, "flame", 0.0]],
	"tf_enlightened_one": [[2.2, "holy", -6.0], [3.6, "rumble", -4.0], [4.2, "whoosh", -6.0], [6.0, "holy", 0.0], [7.96, "slam", 0.0],
		[8.1, "ultimate", 0.0], [8.6, "beam", -2.0], [9.0, "beam", -4.0], [9.4, "beam", -4.0]],
	"tf_forge_father": [[0.3, "slam", 0.0], [1.6, "flame", -4.0], [3.6, "stone", -2.0], [4.8, "void_goo", 0.0], [6.4, "chain", 0.0],
		[7.0, "chain", -2.0], [8.4, "rumble", 0.0], [10.4, "slam", 0.0], [10.6, "roar", 0.0], [10.7, "explosion", -4.0]],
	"ls_free": [[0.2, "flame", -8.0], [3.2, "chain", 0.0], [3.8, "slam", -4.0], [6.2, "slam", 0.0], [6.3, "chain", -2.0]],
	"ls_bridge": [[1.6, "holy", -2.0], [4.0, "rumble", -6.0], [7.0, "whoosh", -8.0]],
	"tnff_door": [[0.3, "rumble", -8.0], [1.4, "spark", -6.0], [6.2, "ui_confirm", 0.0], [7.0, "chain", -2.0], [8.0, "slam", -4.0],
		[11.0, "geyser", -6.0], [12.7, "stone", -10.0], [13.0, "stone", -10.0], [13.3, "stone", -8.0], [16.2, "chain", -2.0],
		[22.0, "stone", -10.0], [24.2, "imp_grab_1", 0.0], [24.45, "imp_punch_2", 0.0], [25.4, "stone", -2.0], [26.0, "whoosh", -2.0]],
	"tnff_hideout": [[0.2, "splash", -10.0], [4.5, "whoosh", -6.0], [11.0, "slam", -6.0]],
	"mech_capture": [[0.3, "rumble", -8.0], [1.0, "spark", -6.0], [3.4, "spark", -6.0], [6.0, "slam", -2.0], [6.1, "telegraph", 0.0],
		[9.2, "spark", -8.0], [10.2, "chain", -4.0], [14.0, "whoosh", -6.0], [15.4, "imp_punch_1", 0.0], [16.2, "slam", 0.0],
		[16.25, "chain", -2.0], [18.0, "spark", -2.0], [18.6, "spark", -4.0], [19.2, "spark", -2.0]],
	"mech_escape": [[0.2, "rumble", -10.0], [3.1, "chain", -6.0], [6.0, "slam", -6.0], [7.0, "chain", -6.0], [9.0, "rumble", -2.0],
		[9.6, "explosion", 0.0], [9.7, "stone", 0.0], [10.0, "telegraph", 0.0], [11.0, "telegraph", -2.0], [12.0, "telegraph", -2.0],
		[13.0, "imp_metal_1", 0.0], [13.6, "imp_metal_2", 0.0], [14.0, "chain", -2.0], [15.4, "dash", -4.0], [16.4, "jump", 0.0],
		[17.0, "jump", 0.0], [18.0, "telegraph", -4.0], [19.0, "telegraph", -6.0]],
	"tnff_keys": [[0.4, "rumble", -6.0], [3.9, "imp_metal_1", 0.0], [5.5, "imp_metal_2", 0.0], [7.1, "imp_metal_3", 0.0], [7.6, "telegraph", 0.0]],
	"tnff_storm": [[1.2, "rumble", -4.0], [4.0, "explosion", -2.0], [5.2, "void_goo", 0.0], [6.6, "roar", -2.0], [7.5, "void_goo", 0.0],
		[9.1, "explosion", -2.0], [9.6, "rumble", 0.0]],
	"tf_blasphemy_caeser": [[0.5, "rumble", -2.0], [2.0, "void_goo", -2.0], [3.0, "roar", -4.0], [4.0, "slam", -2.0], [4.3, "stone", 0.0],
		[6.0, "void_goo", 0.0], [7.2, "flame", 0.0], [8.0, "roar", -4.0], [9.0, "void_goo", 0.0], [9.6, "sword_slash", -2.0],
		[10.5, "slam", 0.0], [10.7, "roar", 0.0], [10.8, "explosion", -2.0], [11.0, "flame", 0.0]],
}


## The film's own boss-transform version exists and may play now (not in tests).
static func has_video(film: String) -> bool:
	return VIDEO.has(film) and not StoryManager.autoplay and (ResourceLoader.exists(String(VIDEO[film][0])) or web_films())


# ============================================================
# WEB FILMS (2026-12-08): the .ogv films are NOT in the web download (the pack was 133 MB, 85 MB of it
# films, and the whole pack sits in the phone's memory). They are served next to the game in films/ and
# fetched when one is about to play (StoryBoard starts it in the background when a level begins). Kept in
# memory only (/tmp, not the save storage) and deleted after playing.
# ============================================================
const WEB_FILM_DIR := "/tmp/ubfilms/"
static var _fetching_now := {}
static var last_fetch_error := ""                                     # (For the web test)          # film -> HTTPRequest still running


## True on the web build when the films come from the server.
static func web_films() -> bool:
	return OS.has_feature("web") and not ResourceLoader.exists(String(VIDEO["ls_timestop"][0]))


## Where film can be played from right now: res:// (PC), the web cache, or "" (not here yet).
static func film_path(film: String) -> String:
	if not VIDEO.has(film):
		return ""
	var res := String(VIDEO[film][0])
	if ResourceLoader.exists(res):
		return res
	var tmp := WEB_FILM_DIR + film + ".ogv"
	if FileAccess.file_exists(tmp) and not _fetching_now.has(film):
		return tmp
	return ""


## Every film Story level n can play (for the web prefetch).
static func films_of_level(n: int) -> Array:
	var lv := StoryLevels.get_level(n)
	var out: Array = []
	for k in ["cutscene_in", "cutscene_out"]:
		if VIDEO.has(String(lv.get(k, ""))):
			out.append(String(lv.get(k, "")))
	if VIDEO.has("tf_" + String(lv.get("boss", ""))):
		out.append("tf_" + String(lv.get("boss", "")))
	if bool(lv.get("ls_end", false)):
		out.append_array(["ls_free", "ls_bridge"])
	if StoryLevels.is_stealth(n) and bool(lv.get("finale", false)) or n == 158:
		out.append_array(["tnff_keys", "tnff_storm"])
	return out


## Downloads the films in the background (web only; nothing on PC). Others in the cache are dropped.
static func prefetch(host: Node, films: Array) -> void:
	if not web_films():
		return
	DirAccess.make_dir_recursive_absolute(WEB_FILM_DIR)
	for f in DirAccess.get_files_at(WEB_FILM_DIR):
		@warning_ignore("shadowed_variable_base_class")
		var name := f.get_basename()
		if not films.has(name) and not _fetching_now.has(name):
			DirAccess.remove_absolute(WEB_FILM_DIR + f)
	for film in films:
		if VIDEO.has(film) and film_path(String(film)) == "":
			_start_fetch(host, String(film))


static func _start_fetch(host: Node, film: String) -> HTTPRequest:
	if _fetching_now.has(film):
		return _fetching_now[film]
	DirAccess.make_dir_recursive_absolute(WEB_FILM_DIR)
	var req := HTTPRequest.new()
	req.process_mode = Node.PROCESS_MODE_ALWAYS
	req.download_chunk_size = 1 << 20                     # 1 MB a frame (the default 64 KB is slow on phones)
	req.timeout = 90.0
	host.get_tree().root.add_child(req)                     # (Survives the change to the level scene)
	_fetching_now[film] = req
	# (download_file does not land in the web build's file system: take the body, write it ourselves)
	req.request_completed.connect(func(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
		_fetching_now.erase(film)
		if result == HTTPRequest.RESULT_SUCCESS and code == 200 and body.size() > 0:
			var fa := FileAccess.open(WEB_FILM_DIR + film + ".ogv", FileAccess.WRITE)
			if fa == null:
				last_fetch_error = "FILM write failed: %s (error %d)" % [film, FileAccess.get_open_error()]
				print(last_fetch_error)
			else:
				fa.store_buffer(body)
				fa.close()
		else:
			last_fetch_error = "FILM fetch failed: %s (result %d, http %d, %d bytes)" % [film, result, code, body.size()]
			print(last_fetch_error)
		req.queue_free())
	var base := String(JavaScriptBridge.eval("window.location.href.split('?')[0].split('#')[0].replace(/[^/]*$/, '')", true))
	var err := req.request(base + "films/" + film + ".ogv")
	if err != OK:
		_fetching_now.erase(film)
		req.queue_free()
		return null
	return req


## Waits (up to secs) until film is here; starts the download if needed. Returns its path or "".
static func fetch_film(host: Node, film: String, secs: float) -> String:
	var p := film_path(film)
	if p != "" or not web_films() or not VIDEO.has(film):
		return p
	_start_fetch(host, film)
	var t := 0.0
	while _fetching_now.has(film) and t < secs and is_instance_valid(host):
		await host.get_tree().create_timer(0.1, true, false, true).timeout
		t += 0.1
	return film_path(film)


## Sounds of the animated ls_timestop film, on the film's own clock.
## (2026-11-29: opens with EXTERMINATION POINT - the green system feed, ERROR 030, KILL, the Warrior's time stop remembered)
const FILM_SFX := [[1.1, "rumble", -2.0],
	[6.0, "count_tick", -6.0], [6.4, "count_tick", -6.0], [6.9, "count_tick", -6.0], [7.3, "count_tick", -6.0], [7.6, "count_tick", -6.0],
	[7.9, "count_tick", -6.0], [8.15, "count_tick", -3.0], [8.4, "slam", 0.0], [8.42, "rumble", -2.0],
	[8.8, "count_tick", -4.0], [9.15, "count_tick", -4.0], [9.5, "count_tick", -2.0], [9.8, "roar", -4.0],
	[10.05, "slam", -8.0], [10.35, "slam", -8.0], [10.65, "slam", -8.0], [12.35, "count_tick", -4.0],
	[13.0, "whoosh", -4.0], [13.25, "holy", -4.0], [13.7, "ultimate", 0.0],
	[14.22, "slam", 0.0], [14.4, "explosion", -6.0], [17.4, "slam", -2.0],
	[20.3, "sword_slash", -3.0], [21.4, "sword_slash", -3.0], [22.2, "sword_slash", -2.0], [23.6, "sword_slash", -3.0],
	[24.6, "sword_slash", -3.0], [26.8, "flame", -8.0], [28.15, "slam", 0.0], [28.35, "explosion", 0.0], [28.4, "flame", 0.0],
	[29.2, "rumble", -2.0]]


func _film_sfx() -> void:
	for c in FILM_SFX:
		if _last_t < float(c[0]) and _t >= float(c[0]):
			SoundManager.play_sfx(String(c[1]), float(c[2]))


## True on the frame the cutscene time passes `at` (scaled when shortened for tests).
func _cross(at: float) -> bool:
	var scaled := at * _len / float(DURATION.get(kind, _len))
	return _last_t < scaled and _t >= scaled


func _finish() -> void:
	if _done:
		return
	_done = true
	set_process(false)
	if _video != null:
		_video.stop()
	finished.emit()
	if standalone:
		get_tree().paused = restore_pause
		queue_free()


func _paint() -> void:
	var sz := _painter.size
	if _fetching:
		_painter.draw_rect(Rect2(Vector2.ZERO, sz), Color.BLACK)
		@warning_ignore("integer_division")
		var dots := ".".repeat(1 + int(Time.get_ticks_msec() / 400) % 3)
		FighterArt.label(_painter, Vector2(sz.x * 0.5, sz.y * 0.5), "LOADING" + dots, 26, Color(1, 1, 1, 0.75))
		return
	if _video != null:                                            # The animated film: only its few captions
		for cap in VIDEO_CAPTIONS.get(kind, []):
			var va := clampf((_t - float(cap[0])) / 0.4, 0.0, 1.0) * (1.0 - clampf((_t - float(cap[1]) + 0.4) / 0.4, 0.0, 1.0))
			if va > 0.0:
				FighterArt.label(_painter, Vector2(sz.x * 0.5, sz.y * 0.84), String(cap[2]), 40, Color(1.0, 0.85, 0.5, va))
				if String(cap[3]) != "":
					FighterArt.label(_painter, Vector2(sz.x * 0.5, sz.y * 0.84 + 36.0), String(cap[3]), 20, Color(1, 1, 1, 0.85 * va))
		if _t > 0.8 and not StoryManager.autoplay:
			FighterArt.label(_painter, Vector2(sz.x - 120.0, sz.y - 18.0), "tap = skip" if MatchSettings.touch_enabled() else "any key = skip", 13, Color(1, 1, 1, 0.35))
		return
	var k := _t * float(DURATION.get(kind, _len)) / _len          # Story time (tests run it faster)
	if _stage == null:                                            # 2D version (3D off / POTATO)
		_paint_2d(sz, k)
	# Captions
	for cap in _captions():
		var a := clampf((k - float(cap[0])) / 0.4, 0.0, 1.0) * (1.0 - clampf((k - float(cap[1]) + 0.4) / 0.4, 0.0, 1.0))
		if a <= 0.0:
			continue
		FighterArt.label(_painter, Vector2(sz.x * 0.5, sz.y * 0.16), String(cap[2]), 44, Color(1.0, 0.85, 0.5, a))
		if String(cap[3]) != "":
			FighterArt.label(_painter, Vector2(sz.x * 0.5, sz.y * 0.16 + 40.0), String(cap[3]), 22, Color(1, 1, 1, 0.85 * a))
	if _t > 0.8 and not StoryManager.autoplay:
		FighterArt.label(_painter, Vector2(sz.x - 120.0, sz.y - 18.0), "tap = skip" if MatchSettings.touch_enabled() else "any key = skip", 13, Color(1, 1, 1, 0.35))
	# Fade in / out
	var total := float(DURATION.get(kind, _len))
	var fade := maxf(1.0 - clampf(k / 0.4, 0.0, 1.0), clampf((k - (total - 0.6)) / 0.6, 0.0, 1.0))
	if fade > 0.0:
		_painter.draw_rect(Rect2(Vector2.ZERO, sz), Color(0, 0, 0, fade))


## The animated film (VIDEO), full screen under the captions. Not in tests; any failure -> the 3D version.
func _start_video() -> void:
	if not VIDEO.has(kind) or StoryManager.autoplay:
		return
	var path := film_path(kind)
	if path == "" and web_films():
		_fetching = true                                          # Web: a black "loading" wait, the clock stands still
		_wait_for_film()
		return
	if path == "":
		return
	var stream: VideoStream = null
	if path.begins_with("res://"):
		stream = load(path) as VideoStream
	else:
		var th := VideoStreamTheora.new()
		th.file = path
		stream = th
		_web_file = path
	if stream == null:
		return
	var bg := ColorRect.new()                                     # Black bars if the window is not 16:9
	bg.color = Color.BLACK
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_video = VideoStreamPlayer.new()
	_video.stream = stream
	_video.expand = true
	_video.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_video.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_video.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_video)
	_video.play()
	_len = float(VIDEO[kind][1]) + 1.0                            # (Ends when the film ends; this is a safety limit)


var _fetching := false
var _web_file := ""                                              # Web: the downloaded film, deleted afterwards


func _wait_for_film() -> void:
	var p := await fetch_film(self, kind, 25.0)
	if not is_instance_valid(self) or _done:
		return
	_fetching = false
	if p != "":
		_start_video()
		if _video != null:
			move_child(_painter, -1)                                 # Captions over the film
			move_child(_hint, -1)
			return
	_build_3d()                                                  # No film after all: the drawn version


func _exit_tree() -> void:
	if _web_file != "":
		DirAccess.remove_absolute(_web_file)                     # Free the phone's memory


## The 3D version (Scenes3D) under the caption painter, when 3D is on.
func _build_3d() -> void:
	if not Three.enabled() or not Scenes3D.has(kind):
		return
	var h := StoryLevels.hero_of(level)
	_stage = Three.view(self)
	_stage.auto = false
	move_child(get_node("View3D"), 0)                             # Under the captions / fades
	Scenes3D.build(_stage, kind, {"hero": h, "other": "architect" if h == "warrior" else "warrior", "level": level})
	_stage.update(0.0)


## Captions: the table above, or (level intros) the level's number, title and intro line.
func _captions() -> Array:
	if kind.begins_with("intro_"):
		var lv := StoryLevels.get_level(level)
		var total := float(DURATION.get(kind, 4.0))
		var head := "%s  -  %s" % [StoryLevels.part_name(StoryLevels.colosseum_of(level)), StoryLevels.level_label(level)]
		if StoryLevels.is_ext(level):
			head = StoryLevels.level_label(level)
		return [[0.3, total * 0.5, head, String(lv.get("title", ""))], [total * 0.5, total - 0.3, String(lv.get("title", "")), String(lv.get("intro", ""))]]
	return CAPTIONS.get(kind, [])


## The original 2D painting (used when 3D is off).
func _paint_2d(sz: Vector2, k: float) -> void:
	match kind:
		"sewer_fall":
			_paint_sewer_fall(sz, k)
		"corpse_climb":
			_paint_corpse_climb(sz, k)
		"throne_wake":
			_paint_throne_wake(sz, k)
		"cave_roll":
			_paint_cave_roll(sz, k)
		"void_fall":
			_paint_void_fall(sz, k)
		"c5_intro", "mountain_climb", "reach_peak", "fall_to_earth":
			C5Cutscenes.paint(_painter, kind, sz, k, _t)
		"enl_chase", "enl_end":
			C6Cutscenes.paint(_painter, kind, sz, k, _t)
		"ls_capture", "ls_timestop", "ls_free", "ls_bridge":
			_paint_last(sz, k)
		"belly_reveal":
			BellyScenes.paint(_painter, kind, sz, k, _t)
		"intro_walk", "intro_fly", "intro_fall", "intro_gate", "intro_boss":
			_vgrad(Rect2(Vector2.ZERO, sz), Color(0.05, 0.04, 0.06), Color(0.2, 0.12, 0.08))   # (2D: just a backdrop)
			_hero(Vector2(sz.x * 0.5, sz.y * 0.8), 1.8)
		_:
			_paint_elevator(sz, k)


## THE LAST STRETCH without 3D (POTATO / phones on FAST): a painted backdrop + the hero, the captions tell it.
func _paint_last(sz: Vector2, k: float) -> void:
	match kind:
		"ls_capture":
			LastBackdrops.paint(_painter, "ls_gate", sz)
		"ls_timestop":
			LastBackdrops.paint(_painter, "ls_soul_core" if k < 3.4 else "ls_throne", sz)
			if k > 3.4 and k < 12.4:
				_painter.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.55, 0.6, 0.75, 0.45))      # Time stopped: grey-blue
		_:
			LastBackdrops.paint(_painter, "ls_throne", sz)
	_hero(Vector2(sz.x * 0.5, sz.y * 0.86), 1.8)


func _hero(p: Vector2, scale_v: float, rot: float = 0.0) -> void:
	_painter.draw_set_transform(p, rot, Vector2(scale_v, scale_v))
	hero_art.call("draw_portrait", _painter, _t)
	_painter.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _vgrad(r: Rect2, top: Color, bottom: Color) -> void:
	_painter.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([top, top, bottom, bottom]))


# ============================================================
# ELEVATOR FROM HELL
# ============================================================
func _paint_elevator(sz: Vector2, k: float) -> void:
	var p := _painter
	var rise := k / float(DURATION["elevator"])                      # 0 -> 1 over the ride
	# Shaft: hell-red below, cold darkness above, light growing at the top
	_vgrad(Rect2(Vector2.ZERO, sz), Color(0.03, 0.03, 0.05).lerp(Color(0.2, 0.18, 0.22), rise), Color(0.35, 0.06, 0.03).lerp(Color(0.05, 0.03, 0.04), rise))
	p.draw_circle(Vector2(sz.x * 0.5, -sz.y * 0.3), sz.y * (0.4 + 0.5 * rise), Color(0.9, 0.9, 1.0, 0.06 + 0.12 * rise))
	# Lava far below, falling away
	var lava_y := sz.y * 0.82 + rise * sz.y * 1.2
	if lava_y < sz.y + 40.0:
		p.draw_rect(Rect2(0, lava_y, sz.x, sz.y), Color(0.9, 0.3, 0.05))
		for i in 10:
			p.draw_circle(Vector2(fmod(float(i) * 173.0 + k * 30.0, sz.x), lava_y + 6.0), 20.0, Color(1.0, 0.6, 0.15, 0.7))
	# The two shaft walls with girders rushing DOWN (we go up)
	var speed := 260.0 + 140.0 * rise
	for side in [0, 1]:
		var x0 := 0.0 if side == 0 else sz.x * 0.8
		p.draw_rect(Rect2(x0, 0, sz.x * 0.2, sz.y), Color(0.10, 0.10, 0.12))
		var gap := 160.0
		for i in int(sz.y / gap) + 2:
			var y := fmod(float(i) * gap + k * speed, sz.y + gap) - gap
			p.draw_rect(Rect2(x0, y, sz.x * 0.2, 22.0), Color(0.22, 0.20, 0.20))
			p.draw_line(Vector2(x0, y), Vector2(x0 + sz.x * 0.2, y + gap), Color(0.16, 0.15, 0.15), 6.0)       # Cross brace
			p.draw_circle(Vector2(x0 + sz.x * (0.17 if side == 0 else 0.03), y + 11.0), 5.0, Color(1.0, 0.5, 0.15, 0.8))   # Warning lamp
		p.draw_line(Vector2(sz.x * (0.2 if side == 0 else 0.8), 0), Vector2(sz.x * (0.2 if side == 0 else 0.8), sz.y), Color(0, 0, 0), 6.0)
	# Embers / sparks falling past
	for i in 24:
		var ex := sz.x * (0.22 + 0.56 * fmod(float(i) * 0.618, 1.0))
		var ey := fmod(float(i) * 97.0 + k * speed * 1.6, sz.y + 60.0) - 30.0
		p.draw_line(Vector2(ex, ey), Vector2(ex, ey - 16.0), Color(1.0, 0.6, 0.25, 0.5 * (1.0 - rise * 0.6)), 2.0)
	# THE EYES far below (foreshadowing the Architect Chorus)
	if k > 4.2:
		var e := clampf((k - 4.2) / 1.2, 0.0, 1.0)
		for ex in [-60.0, -20.0, 20.0, 60.0]:
			p.draw_circle(Vector2(sz.x * 0.5 + ex * 1.6, sz.y * 0.97), 16.0 * e, Color(0.35, 0.9, 1.0, 0.25 * e))
			p.draw_circle(Vector2(sz.x * 0.5 + ex * 1.6, sz.y * 0.97), 6.0 * e, Color(0.85, 1.0, 1.0, e))
	# The platform (static on screen) with its cables
	var py := sz.y * 0.68 + sin(k * 3.0) * 3.0
	var pw := sz.x * 0.46
	var px := sz.x * 0.5 - pw * 0.5
	for cx in [px + 20.0, px + pw - 20.0]:
		p.draw_line(Vector2(cx, py), Vector2(cx, -10.0), Color(0, 0, 0), 7.0)
		p.draw_line(Vector2(cx, py), Vector2(cx, -10.0), Color(0.45, 0.45, 0.5), 3.0)
	p.draw_rect(Rect2(px, py, pw, 34.0), Color(0.32, 0.33, 0.36))
	p.draw_rect(Rect2(px, py + 34.0, pw, 18.0), Color(0.18, 0.18, 0.2))
	var stripe := 0.0
	while stripe < pw:                                               # Hazard stripes on the lip
		p.draw_colored_polygon(PackedVector2Array([Vector2(px + stripe, py + 34.0), Vector2(px + stripe + 16.0, py + 34.0),
			Vector2(px + stripe + 8.0, py + 52.0), Vector2(px + stripe - 8.0, py + 52.0)]), Color(0.95, 0.75, 0.1))
		stripe += 32.0
	p.draw_rect(Rect2(px, py, pw, 52.0), Color(0, 0, 0), false, 4.0)
	_hero(Vector2(sz.x * 0.5, py), 1.5)


# ============================================================
# COLOSSEUM 3: WAKING UP IN THE BURNING THRONE ROOM
# ============================================================
func _paint_throne_wake(sz: Vector2, k: float) -> void:
	var p := _painter
	var wake := clampf(k / 2.5, 0.0, 1.0)                           # Eyes opening: the view brightens
	_vgrad(Rect2(Vector2.ZERO, sz), Color(0.12, 0.04, 0.02), Color(0.55, 0.18, 0.04))
	# The empty throne in the back, burning
	var tc := Vector2(sz.x * 0.62, sz.y * 0.72)
	p.draw_rect(Rect2(tc.x - 130, tc.y, 260, 26), Color(0.22, 0.10, 0.06))
	p.draw_colored_polygon(PackedVector2Array([tc + Vector2(-50, 0), tc + Vector2(-50, -170), tc + Vector2(-24, -210), tc + Vector2(0, -186),
		tc + Vector2(24, -210), tc + Vector2(50, -170), tc + Vector2(50, 0)]), Color(0.30, 0.12, 0.06))
	p.draw_rect(Rect2(tc.x - 30, tc.y - 160, 60, 80), Color(0.45, 0.06, 0.06))
	# Flames everywhere (flickering)
	for i in 14:
		var fx := sz.x * (0.04 + 0.07 * float(i))
		var fh := 70.0 + 50.0 * absf(sin(_t * 3.0 + float(i) * 1.7))
		var fy := sz.y * 0.82
		p.draw_colored_polygon(PackedVector2Array([Vector2(fx - 26, fy), Vector2(fx - 8, fy - fh * 0.6), Vector2(fx, fy - fh), Vector2(fx + 10, fy - fh * 0.5), Vector2(fx + 26, fy)]), Color(1.0, 0.35, 0.05, 0.85))
		p.draw_colored_polygon(PackedVector2Array([Vector2(fx - 12, fy), Vector2(fx, fy - fh * 0.55), Vector2(fx + 12, fy)]), Color(1.0, 0.85, 0.35, 0.9))
	# Smoke rolling under the ceiling
	for i in 6:
		var sx := fmod(float(i) * 260.0 + _t * 30.0, sz.x + 300.0) - 150.0
		p.draw_set_transform(Vector2(sx, sz.y * 0.12), 0.0, Vector2(1.0, 0.35))
		p.draw_circle(Vector2.ZERO, 160.0, Color(0.06, 0.04, 0.04, 0.55))
	p.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Embers falling
	for i in 30:
		var ex := fmod(float(i) * 97.0, sz.x)
		var ey := fmod(float(i) * 53.0 + _t * (40.0 + float(i % 5) * 12.0), sz.y)
		p.draw_circle(Vector2(ex + sin(_t + float(i)) * 10.0, ey), 2.0 + float(i % 3), Color(1.0, 0.6, 0.2, 0.8))
	# The floor + the hero lying down, then getting up
	p.draw_rect(Rect2(0, sz.y * 0.82, sz.x, sz.y * 0.18), Color(0.18, 0.09, 0.06))
	var up := clampf((k - 3.0) / 1.0, 0.0, 1.0)
	_hero(Vector2(sz.x * 0.3, sz.y * 0.82), 1.4, lerpf(-PI * 0.5, 0.0, up))
	# Blinking eyelids at the start
	var lid := (1.0 - wake) * sz.y * 0.5
	if lid > 1.0:
		p.draw_rect(Rect2(0, 0, sz.x, lid), Color(0, 0, 0))
		p.draw_rect(Rect2(0, sz.y - lid, sz.x, lid), Color(0, 0, 0))


# ============================================================
# COLOSSEUM 4: THE ARCHITECT ROLLS INTO THE CAVE
# ============================================================
func _paint_cave_roll(sz: Vector2, k: float) -> void:
	var p := _painter
	var total := float(DURATION["cave_roll"])
	_vgrad(Rect2(Vector2.ZERO, sz), Color(0.35, 0.40, 0.48), Color(0.20, 0.22, 0.25))
	# Hillside sloping down into a dark cave mouth on the right
	var slope := PackedVector2Array([Vector2(0, sz.y * 0.45), Vector2(sz.x * 0.62, sz.y * 0.82), Vector2(sz.x, sz.y * 0.82), Vector2(sz.x, sz.y), Vector2(0, sz.y)])
	p.draw_colored_polygon(slope, Color(0.16, 0.16, 0.17))
	var mouth := Vector2(sz.x * 0.8, sz.y * 0.82)
	p.draw_colored_polygon(PackedVector2Array([mouth + Vector2(-140, 0), mouth + Vector2(-110, -180), mouth + Vector2(0, -240), mouth + Vector2(120, -190), mouth + Vector2(160, 0)]), Color(0.08, 0.08, 0.09))
	p.draw_colored_polygon(PackedVector2Array([mouth + Vector2(-100, 0), mouth + Vector2(-80, -150), mouth + Vector2(0, -190), mouth + Vector2(90, -150), mouth + Vector2(110, 0)]), Color(0.01, 0.01, 0.015))
	for i in 5:                                                   # Rocks bouncing along
		var rx := fmod(float(i) * 180.0 + k * 220.0, sz.x * 0.7)
		var ry := sz.y * 0.45 + (rx / (sz.x * 0.62)) * sz.y * 0.37
		p.draw_circle(Vector2(rx, ry - 8), 6.0, Color(0.3, 0.3, 0.32))
	# The ARCHITECT tumbling down the slope, spinning, into the cave
	var u := clampf(k / (total * 0.75), 0.0, 1.0)
	var start := Vector2(sz.x * 0.05, sz.y * 0.45)
	var end := mouth + Vector2(-10, 0)
	var hp := start.lerp(end, u) + Vector2(0, -absf(sin(u * PI * 5.0)) * 40.0)
	var into := clampf((k - total * 0.75) / (total * 0.15), 0.0, 1.0)
	if into < 1.0:
		_hero(hp, 1.0 * (1.0 - into * 0.6), u * TAU * 3.0)
	# Dust puffs behind
	for i in 4:
		var du := u - float(i) * 0.05
		if du > 0.0:
			var dp := start.lerp(end, du)
			p.draw_circle(dp, 14.0 + float(i) * 6.0, Color(0.5, 0.5, 0.52, 0.3 - float(i) * 0.06))
	# Darkness swallows the screen at the end
	if into > 0.0:
		p.draw_rect(Rect2(Vector2.ZERO, sz), Color(0, 0, 0, into * 0.9))


# ============================================================
# COLOSSEUM 4: FALLING INTO THE VOID
# ============================================================
func _paint_void_fall(sz: Vector2, k: float) -> void:
	var p := _painter
	_vgrad(Rect2(Vector2.ZERO, sz), Color(0.0, 0.0, 0.01), Color(0.08, 0.02, 0.14))
	var speed := 700.0 + 900.0 * (k / float(DURATION["void_fall"]))
	# Broken floor chunks falling with you
	for i in 10:
		var cx := sz.x * fmod(float(i) * 0.37 + 0.1, 1.0)
		var cy := fmod(float(i) * 120.0 - k * speed * 0.4, sz.y + 200.0)
		if cy < -100.0:
			cy += sz.y + 200.0
		var r := 16.0 + float(i % 4) * 8.0
		p.draw_colored_polygon(PackedVector2Array([Vector2(cx - r, cy), Vector2(cx, cy - r * 0.8), Vector2(cx + r, cy - r * 0.2), Vector2(cx + r * 0.6, cy + r * 0.7)]), Color(0.12, 0.12, 0.13))
	# Bones and skulls rushing UP past you (you fall fast)
	for i in 16:
		var bx := sz.x * fmod(float(i) * 0.618, 1.0)
		var by := fmod(float(i) * 97.0 - k * speed, sz.y + 120.0)
		if by < -60.0:
			by += sz.y + 120.0
		if i % 3 == 0:
			p.draw_circle(Vector2(bx, by), 10.0, Color(0.32, 0.30, 0.36))
			p.draw_circle(Vector2(bx - 3, by - 1), 2.5, Color(0, 0, 0))
			p.draw_circle(Vector2(bx + 3, by - 1), 2.5, Color(0, 0, 0))
		else:
			p.draw_line(Vector2(bx - 14, by), Vector2(bx + 14, by + 6), Color(0.32, 0.30, 0.36), 5.0)
	# Purple void streaks
	for i in 10:
		var sx := sz.x * (0.2 + 0.6 * fmod(float(i) * 0.41, 1.0))
		var sy := fmod(float(i) * 173.0 - k * speed * 1.3, sz.y + 200.0)
		if sy < -200.0:
			sy += sz.y + 200.0
		p.draw_line(Vector2(sx, sy), Vector2(sx, sy + 90.0), Color(0.6, 0.3, 1.0, 0.4), 2.0)
	_hero(Vector2(sz.x * 0.5, sz.y * 0.45 + sin(k * 6.0) * 10.0 + 64.0), 1.4, sin(k * 4.0) * 0.9)


# ============================================================
# FALLING INTO THE SEWERS
# ============================================================
func _paint_sewer_fall(sz: Vector2, k: float) -> void:
	var p := _painter
	var total := float(DURATION["sewer_fall"])
	var speed := 900.0 + 1300.0 * (k / total)
	_vgrad(Rect2(Vector2.ZERO, sz), Color(0.02, 0.04, 0.03), Color(0.05, 0.12, 0.07))
	# Brick shaft walls rushing up
	for side in [0, 1]:
		var x0 := 0.0 if side == 0 else sz.x * 0.72
		p.draw_rect(Rect2(x0, 0, sz.x * 0.28, sz.y), Color(0.10, 0.13, 0.10))
		var row := 0
		var y := -fmod(k * speed, 40.0)
		while y < sz.y:
			var off := 30.0 if row % 2 == 0 else 0.0
			var bx := x0 - off
			while bx < x0 + sz.x * 0.28:
				p.draw_rect(Rect2(bx + 2.0, y + 2.0, 56.0, 36.0), Color(0.16, 0.20, 0.15))
				bx += 60.0
			y += 40.0
			row += 1
		# Pipes passing by, dripping
		for i in 3:
			var py := fmod(float(i) * 320.0 - k * speed * 0.9, sz.y + 300.0)
			if py < -200.0:
				py += sz.y + 300.0
			var px0 := sz.x * (0.0 if side == 0 else 0.72)
			p.draw_rect(Rect2(px0, py, sz.x * 0.28, 30.0), Color(0.25, 0.30, 0.22))
			p.draw_rect(Rect2(px0, py, sz.x * 0.28, 30.0), Color(0, 0, 0), false, 3.0)
			p.draw_line(Vector2(px0 + sz.x * (0.25 if side == 0 else 0.03), py + 30.0), Vector2(px0 + sz.x * (0.25 if side == 0 else 0.03), py + 60.0), Color(0.5, 0.8, 0.4, 0.7), 4.0)
	# Green fog bands
	for i in 5:
		var fy := fmod(float(i) * 230.0 - k * speed * 0.6, sz.y + 300.0) - 100.0
		p.draw_set_transform(Vector2(sz.x * 0.5, fy), 0.0, Vector2(1.0, 0.25))
		p.draw_circle(Vector2.ZERO, sz.x * 0.4, Color(0.35, 0.7, 0.3, 0.12))
		p.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Water rushing up at the end, splash
	var water_k := clampf((k - 2.2) / 0.4, 0.0, 1.0)
	var water_y := sz.y * (1.0 - 0.35 * water_k)
	# The hero tumbling down
	var hy := sz.y * 0.42 + sin(k * 6.0) * 10.0
	if water_k < 1.0:
		_hero(Vector2(sz.x * 0.5, hy + 64.0), 1.4, sin(k * 5.0) * 0.8)
	if water_k > 0.0:
		p.draw_rect(Rect2(0, water_y, sz.x, sz.y), Color(0.12, 0.25, 0.14))
		p.draw_line(Vector2(0, water_y), Vector2(sz.x, water_y), Color(0.5, 0.8, 0.45), 4.0)
		if k > 2.6:
			var s := clampf((k - 2.6) / 0.6, 0.0, 1.0)
			for i in 9:                                        # Splash
				var a := PI + PI * (float(i) + 0.5) / 9.0
				var d := Vector2.from_angle(a) * (40.0 + 220.0 * s)
				p.draw_circle(Vector2(sz.x * 0.5, water_y) + d * Vector2(1.0, 1.4), 10.0 * (1.0 - s), Color(0.6, 0.9, 0.55, 1.0 - s))
			p.draw_set_transform(Vector2(sz.x * 0.5, water_y), 0.0, Vector2(1.0, 0.25))
			p.draw_arc(Vector2.ZERO, 40.0 + 260.0 * s, 0.0, TAU, 32, Color(0.7, 1.0, 0.65, 1.0 - s), 6.0, FighterArt.AA)
			p.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ============================================================
# THE CORPSE CLIMB (after Blasphemy Caeser)
# ============================================================
func _paint_corpse_climb(sz: Vector2, k: float) -> void:
	var p := _painter
	_vgrad(Rect2(Vector2.ZERO, sz), Color(0.10, 0.05, 0.08), Color(0.35, 0.08, 0.04))
	# Chasm cliffs
	p.draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(sz.x * 0.16, 0), Vector2(sz.x * 0.2, sz.y * 0.5), Vector2(sz.x * 0.12, sz.y), Vector2(0, sz.y)]), Color(0.08, 0.04, 0.05))
	p.draw_colored_polygon(PackedVector2Array([Vector2(sz.x, 0), Vector2(sz.x * 0.72, 0), Vector2(sz.x * 0.70, sz.y * 0.16), Vector2(sz.x * 0.84, sz.y * 0.3),
		Vector2(sz.x * 0.8, sz.y), Vector2(sz.x, sz.y)]), Color(0.08, 0.04, 0.05))
	# Magma at the bottom
	p.draw_rect(Rect2(0, sz.y * 0.9, sz.x, sz.y * 0.1), Color(0.95, 0.4, 0.08))
	for i in 8:
		p.draw_circle(Vector2(fmod(float(i) * 211.0 + k * 20.0, sz.x), sz.y * 0.9), 16.0, Color(1.0, 0.7, 0.25, 0.6))
	# THE SHRINE at the top right (glows brighter as you get close)
	var shrine := Vector2(sz.x * 0.78, sz.y * 0.16)
	var glow := 0.3 + 0.7 * clampf((k - 3.0) / 4.0, 0.0, 1.0)
	p.draw_circle(shrine + Vector2(0, -40), 120.0 * glow + 20.0 * sin(_t * 2.0), Color(1.0, 0.85, 0.4, 0.15 * glow))
	p.draw_circle(shrine + Vector2(0, -40), 50.0, Color(1.0, 0.9, 0.55, 0.3 * glow))
	p.draw_rect(Rect2(shrine.x - 60, shrine.y - 6, 120, 14), Color(0.55, 0.5, 0.45))           # Steps
	for cx in [-40.0, 40.0]:                                                               # Pillars
		p.draw_rect(Rect2(shrine.x + cx - 8, shrine.y - 84, 16, 80), Color(0.75, 0.7, 0.62))
		p.draw_rect(Rect2(shrine.x + cx - 8, shrine.y - 84, 16, 80), Color(0, 0, 0), false, 3.0)
	p.draw_colored_polygon(PackedVector2Array([shrine + Vector2(-60, -84), shrine + Vector2(0, -122), shrine + Vector2(60, -84)]), Color(0.75, 0.7, 0.62))
	p.draw_circle(shrine + Vector2(0, -40), 14.0, Color(1.0, 0.95, 0.7, glow))               # The flame inside
	# The serpent's CORPSE: falls from the top-left and crashes into a slope up to the shrine
	var fall := clampf(k / 1.6, 0.0, 1.0)
	fall = fall * fall
	var low := Vector2(sz.x * 0.18, sz.y * 0.88)
	var high := shrine + Vector2(-80, 6)
	var drop := (1.0 - fall) * sz.y * 1.1
	var body := PackedVector2Array()
	for i in 13:
		var u := float(i) / 12.0
		var pt := low.lerp(high, u) + Vector2(0, sin(u * PI * 2.0) * 26.0 - drop * (1.0 - u * 0.4))
		body.append(pt)
	for i in body.size() - 1:                                     # Outline, scales, belly, magma going cold
		p.draw_line(body[i], body[i + 1], Color(0, 0, 0), 76.0)
	for i in body.size() - 1:
		var u := float(i) / 12.0
		p.draw_line(body[i], body[i + 1], Color(0.45, 0.07, 0.07).lerp(Color(0.3, 0.06, 0.06), u), 66.0)
		p.draw_line(body[i] + Vector2(0, 20), body[i + 1] + Vector2(0, 20), Color(0.75, 0.55, 0.34), 18.0)
		var cool := clampf((k - 2.0) / 3.0, 0.0, 1.0)
		p.draw_circle(body[i] + Vector2(0, -16), 7.0, Color(1.0, 0.45, 0.1, 0.8 * (1.0 - cool)))
	# Dead head lying at the bottom, crown fallen off
	var head := body[0] + Vector2(-40, 10)
	p.draw_colored_polygon(PackedVector2Array([head + Vector2(-70, -10), head + Vector2(0, -40), head + Vector2(50, -6), head + Vector2(0, 30), head + Vector2(-70, 20)]), Color(0.45, 0.07, 0.07))
	p.draw_line(head + Vector2(-50, -6), head + Vector2(-36, 6), Color(0, 0, 0), 4.0)              # X eye
	p.draw_line(head + Vector2(-50, 6), head + Vector2(-36, -6), Color(0, 0, 0), 4.0)
	# Impact dust
	if k > 1.6 and k < 3.2:
		var d := clampf((k - 1.6) / 1.6, 0.0, 1.0)
		for i in 10:
			var a := PI + PI * float(i) / 9.0
			p.draw_circle(low.lerp(high, 0.3) + Vector2.from_angle(a) * (60.0 + 260.0 * d), 30.0 * (1.0 - d), Color(0.4, 0.3, 0.28, 0.5 * (1.0 - d)))
	# The hero climbing the corpse to the shrine
	var climb := clampf((k - 2.8) / 4.2, 0.0, 1.0)
	var idx := climb * 12.0
	var i0 := mini(int(idx), 11)
	var hp := body[i0].lerp(body[i0 + 1], idx - float(i0)) + Vector2(0, -34)
	if climb >= 1.0:
		hp = shrine + Vector2(-30, 0)
	var step := absf(sin(_t * 8.0)) * 4.0 * (1.0 if climb > 0.0 and climb < 1.0 else 0.0)
	_hero(hp + Vector2(0, -step), 0.9)
