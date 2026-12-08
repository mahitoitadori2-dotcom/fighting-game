class_name StoryProgress
extends RefCounted
## STORY MODE save data (user://story.cfg - on Web it lives in the browser).
##   current_level   the level being played (1..AVAILABLE_LEVELS)
##   unlocked_level  highest level you may start
##   colosseums_done how many Colosseums are beaten (their sizes are in StoryLevels.COLOSSEUM_SIZES)
##   shining_choice  Colosseum 4's optional level: "" (never played = skipped), "killed" or "spared"
##   optional_done   optional levels that were played (board check marks)
##
## LAYOUT 2 (Colosseums of 6 / 9 / 11 / 8 levels). Saves from layout 1 (four Colosseums of 6)
## are moved to the matching level of the new layout when they load.

const SAVE_PATH := "user://story.cfg"
const TOTAL_LEVELS := 80                 # Level 50 = The Sun, 51-62 = THE ENLIGHTENED CHASE, 63 = DEMILAND, 64-66 = THE CAVES, 67 = TERRA CRATERUM, 68-70 = THE MAGMA RUN, 71 = TERRA ORDINARIORUM, 72-74 = THE ROAD TO PEACE, 75-80 = ORBIS TERRARUM (80 = THE STORM ATTACKS)
const AVAILABLE_LEVELS := 178             # + Belly of the Monstrosity (171-178). + The Mechanists (159-170). + The Need For Freedom (149-158). + The Last Stretch (139-148). + The True Hunt (111-138). + The Hunt of a Nightmare (82-110). + The Abandoned Town (81). Colosseums 1-5 + The Enlightened Chase + DemiLand + The Caves + Terra Craterum + The Magma Run + Terra Ordinariorum + The Road to Peace + Orbis Terrarum
const LAYOUT := 2
## Layout 1 level (index) -> the same content in layout 2.
const OLD_TO_NEW := [0, 1, 2, 2, 3, 4, 6, 8, 9, 10, 12, 13, 15, 16, 17, 19, 20, 24, 26, 27, 28, 29, 30, 31, 34]

static var current_level := 1
static var unlocked_level := 1
static var colosseums_done := 0
static var shining_choice := ""
static var optional_done: Array = []
## Orbis Terrarum's LESSONS learned (any order; all needed to go on).
static var lessons_done: Array = []
## Colosseum 5: the hero you picked ("warrior" / "architect"); the other one is your CPU partner.
static var c5_hero := ""
## BELLY OF THE MONSTROSITY: who came with you when you left the fire ("jester" / "joker"; "" = not yet).
static var jj_hero := ""
## BOSS EXTENSIONS: how many levels of each extension are beaten ("BC" -> 0..3) and the hero
## used for extension levels ("warrior" / "architect").
static var ext_done := {}
static var ext_hero := ""
## Colosseum 5 SOLO mode: no CPU partner (toggled on the board). Achievements + the SOLO badge.
static var c5_solo := false
## CHALLENGE BADGES per level: "level" -> ["no_powers", "no_blocks", "no_healing", "no_gauge",
## "solo", "solo_no_powers"...]. The "solo_" ones = that challenge was done in SOLO mode.
static var badges := {}
## ENEMIES MET in Story Mode (class name -> true). Story enemies / bosses appear in Versus only
## once they are in here (BaseEnemy marks itself the first time it shows up in a Story level).
static var seen := {}
## DEMILAND run in progress (DemiLand._save_run): CamTons, bosses, artifacts... {} = none.
static var demi := {}
## STORY DIFFICULTY: 0 = EASY, 1 = NORMAL, 2 = HARD (StoryDifficulty.gd). Picked on the board.
static var difficulty := 1
## BEST TIMES per level ("level" -> seconds of fighting), shown on the board and on LEVEL CLEAR.
static var best_times := {}
## LORE ITEMS found (boss ids, StoryLore.gd), read in the CODEX.
static var lore: Array = []
## GROUND MESSAGES read (message keys): achievement + they stay read.
static var messages_read: Array = []
## DemiLand's stranger: how many of its talks you heard.
static var npc_talks := 0
## TERRA CRATERUM run in progress (CraterLand._save_run) - {} = none.
static var crater := {}
## TERRA CRATERUM's choice, KEPT FOR LATER PARTS: "slave" (freed the Volcano Slave - the
## Kharleming Sacrifice burned), "sacrifice" (freed the Sacrifice - the Slave was buried), "" = none.
static var crater_choice := ""


## TERRA ORDINARIORUM run in progress (OrdLand._save_run) - {} = none.
static var ord_run := {}
## STORY SKINS (the Story Skins catalogue): "" = normal, "galaxy", "frozen" (Frozen Expedition).
static var story_skin := ""
## Frozen Expedition skins earned (beat the Crystal Swarm in the Snow Desert).
static var frozen_skins := false
## THE ABANDONED TOWN's choice, KEPT FOR LATER PARTS: what you did with the sleeping Nightmare Lord.
##   "woke"    cut him and woke him: he thanked you, walked out, and the town burned
##   "carried" unchained him without waking him and carried him out on your shoulder (the town lives)
##   "left"    left him asleep in his chains (the town lives)
##   ""        not played yet
static var town_choice := ""
## THE TRUE HUNT's ending (NightmareOffer): "joined" = the Nightmare Lord joined you (he is unlocked in
## Versus - CharacterRoster), "left" = he left, "" = not reached yet. Once he joined, he stays.
static var nl_fate := ""


static func set_nl_fate(f: String) -> void:
	load_progress()
	if nl_fate != "joined":
		nl_fate = f
	save_progress()


## The Nightmare Lord is on your side (his Versus card is unlocked).
static func nl_recruited() -> bool:
	load_progress()
	return nl_fate == "joined"


static func set_town_choice(c: String) -> void:
	load_progress()
	town_choice = c
	save_progress()


static func save_ord(state: Dictionary) -> void:
	load_progress()
	ord_run = state
	save_progress()


static func clear_ord() -> void:
	load_progress()
	ord_run = {}
	save_progress()


static func set_story_skin(id: String) -> void:
	load_progress()
	story_skin = id
	save_progress()


static func unlock_frozen_skins() -> void:
	load_progress()
	frozen_skins = true
	save_progress()


static func save_crater(state: Dictionary) -> void:
	load_progress()
	crater = state
	save_progress()


static func clear_crater() -> void:
	load_progress()
	crater = {}
	save_progress()


static func set_crater_choice(choice: String) -> void:
	load_progress()
	crater_choice = choice
	save_progress()
static var _loaded := false


static func best_time(level: int) -> float:
	load_progress()
	return float(best_times.get(str(level), 0.0))


## Saves the time if it beats the old best (or is the first). True = it was saved.
static func record_time(level: int, sec: float) -> bool:
	load_progress()
	var old := best_time(level)
	if sec <= 0.5 or (old > 0.0 and sec >= old):
		return false
	best_times[str(level)] = sec
	save_progress()
	return true


static func set_difficulty(d: int) -> void:
	load_progress()
	difficulty = clampi(d, 0, 2)
	save_progress()


static func save_demi(state: Dictionary) -> void:
	load_progress()
	demi = state
	save_progress()


static func clear_demi() -> void:
	load_progress()
	demi = {}
	save_progress()


## An enemy class was met in a Story level (saved the first time).
static func mark_seen(class_id: String) -> void:
	load_progress()
	if class_id == "" or seen.has(class_id):
		return
	seen[class_id] = true
	save_progress()


static func seen_enemy(class_id: String) -> bool:
	load_progress()
	return seen.has(class_id)


## Old saves: everything in the levels you already CLEARED counts as met (waves, boss, the coin
## flip's extras, cleared Boss Extension levels, DemiLand's camps + bosses).
static func _backfill_seen() -> void:
	var add := func(id: String) -> void:
		if id != "":
			seen[String(StoryLevels.enemy_script(id).get_global_name())] = true
	for n in range(1, StoryLevels.count() + 1):
		if not level_cleared(n):
			continue
		var lv := StoryLevels.get_level(n)
		for wave in lv.get("waves", []):
			for id in wave:
				add.call(String(id))
		add.call(String(lv.get("boss", "")))
		if bool(lv.get("coin_flip", false)):
			for id in ["ambusher", "grin", "pained"]:
				add.call(id)
		if StoryLevels.is_open_world(n):
			var w: Script = StoryLevels.world_of(n)
			for c in w.CAMPS:
				for id in c["ids"]:
					add.call(String(id))
			for b in w.BOSSES:
				add.call(String(b["id"]))
	for k in StoryLevels.EXTENSIONS:
		var first := int(StoryLevels.EXTENSIONS[k]["first"])
		for i in ext_cleared(k):
			var lv2 := StoryLevels.get_level(first + i)
			for wave in lv2.get("waves", []):
				for id in wave:
					add.call(String(id))
			add.call(String(lv2.get("boss", "")))


## Old saves: the lore items of every boss you already beat.
static func _backfill_lore() -> void:
	for n in range(1, StoryLevels.count() + 1):
		if not level_cleared(n):
			continue
		var b := String(StoryLevels.get_level(n).get("boss", ""))
		if b != "" and not lore.has(b) and not StoryLore.item(b).is_empty():
			lore.append(b)
	for k in StoryLevels.EXT_ORDER:                    # Boss Extensions: the 3rd level is the boss
		if ext_cleared(k) >= 3:
			var eb := String(StoryLevels.get_level(int(StoryLevels.EXTENSIONS[k]["first"]) + 2).get("boss", ""))
			if eb != "" and not lore.has(eb) and not StoryLore.item(eb).is_empty():
				lore.append(eb)
	var beaten: Array = demi.get("bosses", []) if demi.get("bosses", []) is Array else []   # (a DemiLand run in progress)
	for b2 in ["tribe_master", "last_tiger", "tree_lord"]:
		if (beaten.has(b2) or level_cleared(StoryLevels.DEMI_LEVEL)) and not lore.has(b2):
			lore.append(b2)


static func load_progress() -> void:
	if _loaded:
		return
	_loaded = true
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	unlocked_level = maxi(int(cfg.get_value("story", "unlocked_level", 1)), 1)
	colosseums_done = int(cfg.get_value("story", "colosseums_done", 0))
	shining_choice = String(cfg.get_value("story", "shining_choice", ""))
	optional_done = cfg.get_value("story", "optional_done", [])
	lessons_done = cfg.get_value("story", "lessons_done", [])
	c5_hero = String(cfg.get_value("story", "c5_hero", ""))
	jj_hero = String(cfg.get_value("story", "jj_hero", ""))
	if not jj_hero in ["", "jester", "joker"]:
		jj_hero = ""
	ext_done = cfg.get_value("story", "ext_done", {})
	ext_hero = String(cfg.get_value("story", "ext_hero", ""))
	if not ext_hero in ["", "warrior", "architect"]:
		ext_hero = ""                                  # Story Mode is Warrior / Architect only
	c5_solo = bool(cfg.get_value("story", "c5_solo", false))
	badges = cfg.get_value("story", "badges", {})
	seen = cfg.get_value("story", "seen", {})
	demi = cfg.get_value("story", "demi", {})
	difficulty = clampi(int(cfg.get_value("story", "difficulty", 1)), 0, 2)
	best_times = cfg.get_value("story", "best_times", {})
	lore = cfg.get_value("story", "lore", [])
	messages_read = cfg.get_value("story", "messages_read", [])
	npc_talks = int(cfg.get_value("story", "npc_talks", 0))
	crater = cfg.get_value("story", "crater", {})
	crater_choice = String(cfg.get_value("story", "crater_choice", ""))
	ord_run = cfg.get_value("story", "ord", {})
	story_skin = String(cfg.get_value("story", "story_skin", "galaxy" if Achievements.galaxy_skin else ""))
	frozen_skins = bool(cfg.get_value("story", "frozen_skins", false))
	town_choice = String(cfg.get_value("story", "town_choice", ""))
	nl_fate = String(cfg.get_value("story", "nl_fate", ""))
	if not bool(cfg.get_value("story", "ext_301", false)):
		_move_ext_keys()                                 # (Once: Boss Extensions moved from 101-115 to 301-315)
	if int(cfg.get_value("story", "layout", 1)) < LAYOUT:
		# Old save: the next level after the last one beaten, in the new numbering
		var last_beaten: int = OLD_TO_NEW[clampi(unlocked_level - 1, 0, OLD_TO_NEW.size() - 1)]
		unlocked_level = last_beaten + 1
	# Every beaten Colosseum unlocks the first level of the next one
	unlocked_level = clampi(maxi(unlocked_level, StoryLevels.first_of(colosseums_done + 1)), 1, AVAILABLE_LEVELS)
	current_level = unlocked_level
	_backfill_seen()
	_backfill_lore()
	save_progress()


## 2026-11-22: The Hunt of a Nightmare took level numbers 82-110, so the Boss Extensions moved from
## 101-115 to 301-315. Old saves keep their extension badges + best times (keyed by level number).
static func _move_ext_keys() -> void:
	for d: Dictionary in [badges, best_times]:
		for n in range(101, 116):
			if d.has(str(n)):
				d[str(n + 200)] = d[str(n)]
				d.erase(str(n))


static func save_progress() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("story", "layout", LAYOUT)
	cfg.set_value("story", "ext_301", true)
	cfg.set_value("story", "unlocked_level", unlocked_level)
	cfg.set_value("story", "colosseums_done", colosseums_done)
	cfg.set_value("story", "shining_choice", shining_choice)
	cfg.set_value("story", "optional_done", optional_done)
	cfg.set_value("story", "lessons_done", lessons_done)
	cfg.set_value("story", "c5_hero", c5_hero)
	cfg.set_value("story", "jj_hero", jj_hero)
	cfg.set_value("story", "ext_done", ext_done)
	cfg.set_value("story", "ext_hero", ext_hero)
	cfg.set_value("story", "c5_solo", c5_solo)
	cfg.set_value("story", "badges", badges)
	cfg.set_value("story", "seen", seen)
	cfg.set_value("story", "demi", demi)
	cfg.set_value("story", "difficulty", difficulty)
	cfg.set_value("story", "best_times", best_times)
	cfg.set_value("story", "lore", lore)
	cfg.set_value("story", "messages_read", messages_read)
	cfg.set_value("story", "npc_talks", npc_talks)
	cfg.set_value("story", "crater", crater)
	cfg.set_value("story", "crater_choice", crater_choice)
	cfg.set_value("story", "ord", ord_run)
	cfg.set_value("story", "story_skin", story_skin)
	cfg.set_value("story", "frozen_skins", frozen_skins)
	cfg.set_value("story", "town_choice", town_choice)
	cfg.set_value("story", "nl_fate", nl_fate)
	cfg.save(SAVE_PATH)


static func set_c5_solo(on: bool) -> void:
	c5_solo = on
	save_progress()


## Adds challenge badges for a beaten level (solo = also the "solo_<kind>" versions). Saved.
static func add_badges(level: int, kinds: Array, solo: bool) -> void:
	var key := str(level)
	var have: Array = badges.get(key, [])
	for k in kinds:
		if not have.has(k):
			have.append(k)
		if solo and k != "solo" and not have.has("solo_" + String(k)):
			have.append("solo_" + String(k))
	badges[key] = have
	save_progress()


static func has_badge(level: int, kind: String) -> bool:
	return (badges.get(str(level), []) as Array).has(kind)


## Badges shown on the board (no "solo_" duplicates).
static func badges_of(level: int) -> Array:
	var out: Array = []
	for k in badges.get(str(level), []):
		if not String(k).begins_with("solo_"):
			out.append(k)
	return out


static func badge_count() -> int:
	var n := 0
	for key in badges:
		for k in badges[key]:
			if not String(k).begins_with("solo_"):
				n += 1
	return n


# ============================================================
# BOSS EXTENSIONS
# ============================================================
## An extension is open once its parent boss level is beaten.
static func ext_open(key: String) -> bool:
	return level_cleared(int(StoryLevels.EXTENSIONS[key]["parent"]))


## How many of the 3 levels of an extension are beaten.
static func ext_cleared(key: String) -> int:
	return int(ext_done.get(key, 0))


## May this extension level (internal number) be played? (open + the one before it beaten)
static func ext_level_unlocked(n: int) -> bool:
	var key := StoryLevels.ext_of(n)
	return key != "" and ext_open(key) and StoryLevels.ext_index(n) <= ext_cleared(key)


## Extension level beaten: SAVED (after every level, so also after each extension boss).
static func complete_ext(n: int) -> void:
	var key := StoryLevels.ext_of(n)
	if key == "":
		return
	ext_done[key] = maxi(ext_cleared(key), StoryLevels.ext_index(n) + 1)
	save_progress()


static func set_ext_hero(hero: String) -> void:
	ext_hero = hero
	save_progress()


## Level beaten: unlock the next one (an OPTIONAL next level also unlocks the one after it,
## so it can be skipped) and mark the Colosseum done after its boss.
static func complete_level(level: int) -> void:
	if StoryLevels.is_lesson(level):                  # A LESSON (any order): all of them = the part is done
		if not lessons_done.has(level):
			lessons_done.append(level)
		var c2 := StoryLevels.ORBIS_PART
		var all := true
		for n in range(StoryLevels.first_of(c2) + 1, StoryLevels.STORM_LEVEL):
			if not lessons_done.has(n):
				all = false
		if all:                                         # Every lesson learned: THE STORM ATTACKS opens
			unlocked_level = clampi(maxi(unlocked_level, StoryLevels.STORM_LEVEL), 1, AVAILABLE_LEVELS)
		save_progress()
		return
	if StoryLevels.is_orbis(level):                   # The arrival opens ALL the lessons at once
		unlocked_level = clampi(maxi(unlocked_level, StoryLevels.STORM_LEVEL - 1), 1, AVAILABLE_LEVELS)
		save_progress()
		return
	var nxt := level + 1
	if StoryLevels.is_optional(nxt):
		nxt += 1
	unlocked_level = clampi(maxi(unlocked_level, nxt), 1, AVAILABLE_LEVELS)
	if StoryLevels.is_optional(level) and not optional_done.has(level):
		optional_done.append(level)
	var c := StoryLevels.colosseum_of(level)
	if level == StoryLevels.last_of(c):
		colosseums_done = maxi(colosseums_done, c)
	save_progress()


## True once a level is beaten (board check marks).
static func level_cleared(level: int) -> bool:
	if StoryLevels.is_lesson(level):
		return lessons_done.has(level)
	if StoryLevels.is_orbis(level):
		return unlocked_level > level
	if StoryLevels.is_optional(level):
		return optional_done.has(level)
	if level < unlocked_level:
		return true
	var c := StoryLevels.colosseum_of(level)
	return level == StoryLevels.last_of(c) and colosseums_done >= c


static func set_shining_choice(choice: String) -> void:
	shining_choice = choice
	save_progress()


static func set_c5_hero(hero: String) -> void:
	c5_hero = hero
	save_progress()


static func reset() -> void:
	current_level = 1
	unlocked_level = 1
	colosseums_done = 0
	shining_choice = ""
	optional_done = []
	lessons_done = []
	c5_hero = ""
	jj_hero = ""
	ext_done = {}
	ext_hero = ""
	c5_solo = false
	badges = {}
	seen = {}                                          # Story enemies leave Versus again until met
	demi = {}
	crater = {}
	crater_choice = ""
	ord_run = {}
	town_choice = ""
	save_progress()
