class_name Achievements
extends RefCounted
## ACHIEVEMENTS: every achievement in ONE list (_build), saved to user://achievements.cfg.
## Unlocking one pops the AchievementToast (left side of the screen, with its artwork).
## The ACHIEVEMENTS menu (Main Menu) shows them all as a grid (AchievementsMenu).
##
## Where they come from:
##   VERSUS (MatchManager -> on_versus_win): beat every character / enemy / boss, beat them
##     with Bare Hands (no Powers, no Blocking, no G Gauge), win as each character...
##     Never in SANDBOX mode, never with the CPU playing for you.
##   STORY (StoryManager -> on_story_clear): boss + mini-boss trophies, "Pure Faith" (a boss
##     level without Blocks, Healing, G Gauge AND Powers), hard levels, Colosseum 5 SOLO,
##     whole-Colosseum challenges, and the MULTI-MULTI-MULTIVERSAL LEVEL OF POWER.
##   BADGES: every cleared Story level gives one badge per challenge kept (KINDS + "solo"),
##     saved in StoryProgress.badges and shown on the board.
##
## ADD AN ACHIEVEMENT: one _add(...) line in _build(), then call unlock("its_id") where it
## is earned (or add the check to _check_meta()). The menu and the toast pick it up.

const SAVE_PATH := "user://achievements.cfg"
## Characters with NO achievements at all (no trophies, not needed for Roster Breaker / Monster
## Hunter). Playing AS the Alpha Architect in Versus earns nothing.
const NO_ACHIEVEMENTS := ["apha", "kokusen"]
const ULTIMATE := "multiversal"

## Story challenges (= badges). "solo" is the extra Colosseum 5 badge.
const KINDS := ["no_powers", "no_blocks", "no_healing", "no_gauge"]
const KIND_USE := {"no_powers": "powers", "no_blocks": "blocks", "no_healing": "healing", "no_gauge": "gauge"}
const KIND_NAMES := {"no_powers": "NO POWERS", "no_blocks": "NO BLOCKS", "no_healing": "NO HEALING", "no_gauge": "NO G GAUGE", "solo": "SOLO"}
const KIND_TITLES := {"no_powers": "Powerless", "no_blocks": "Shieldless", "no_healing": "Unhealed", "no_gauge": "Gaugeless"}

## Story bosses + mini-bosses: [level, enemy id (portrait), name, kind]  kind: boss / mini / ext
const BOSSES := [
	[6, "blinded_lord", "The Blinded Lord", "boss"],
	[8, "architect_chorus", "The Architect Chorus", "mini"],
	[15, "blasphemy_caeser", "Blasphemy Caeser", "boss"],
	[17, "atomic", "The Atomic Creation", "mini"],
	[24, "forge_mother", "The Forge Mother", "mini"],
	[26, "arch_golem", "The Architect's Golem", "boss"],
	[28, "escapist", "The Void Escapist", "mini"],
	[31, "masker", "The Hollow Masker", "mini"],
	[34, "void_massacre", "The Void Massacre", "boss"],
	[36, "needle", "Child Wielding Needle", "boss"],
	[39, "brothers", "The Brothers", "boss"],
	[42, "animal_lord", "Animal Lord", "boss"],
	[45, "executor", "Executor", "boss"],
	[47, "mother_nature", "Mother Nature", "boss"],
	[48, "false_god", "The False God", "boss"],
	[49, "satan", "Satan", "boss"],
	[50, "the_sun", "The Sun", "boss"],
	[56, "first_prime", "The Enlightened First Prime", "mini"],
	[62, "enlightened_one", "The Enlightened One", "boss"],
	[86, "troupe_jester", "The Troupe's Jester", "boss"],
	[90, "nightmare_musician", "The Musician of Nightmares", "boss"],
	[95, "head_guard", "The Head Heavy Nightmare Guards", "boss"],
	[100, "nightmare_lord", "The Nightmare Lord", "boss"],
	[101, "nightmares_lord", "The Nightmare's Lord", "boss"],
	[110, "troupe_heart", "The Troupe's Heart", "boss"],
	[303, "caeser_grave", "The Caeser's Grave", "ext"],
	[306, "saint_golem", "The Saint Architect's Golem", "ext"],
	[309, "void_horrid", "The Void Horrids", "ext"],
	[312, "rad_chorus", "The Radioactive Chorus", "ext"],
	[315, "forge_father", "The Forge Father", "ext"],
]
## Harder normal levels: [level, achievement name]
const HARD_LEVELS := [
	[4, "Hive Breaker"], [5, "Through the Burning Tunnels"], [16, "Throne Room Ambush"],
	[21, "Bulwark Breaker"], [33, "Web Cutter"], [46, "Roots of the World"],
	[53, "Caravan Breaker"], [61, "The Gates of Light"],
]
## Story parts 1-5 are Colosseums; part 6 is THE ENLIGHTENED CHASE (not a Colosseum).
const COLOSSEUM_NAMES := ["The Ashen Depths", "The Ascent", "The Burning Crown", "The Void Below", "The Final Ascent", "The Enlightened Chase", "DemiLand", "The Caves"]
const PARTS := 8
const C5_FIRST := 35
const C5_LAST := 50

static var unlocked := {}                 # id -> unix time it was unlocked
static var galaxy_skin := true            # The Multiversal reward is worn (toggle in the menu)
static var _defs: Array[Dictionary] = []
static var _by_id := {}
static var _loaded := false


# ============================================================
# THE LIST
# ============================================================
## def = {id, name, desc, cat, art}. cat: "versus" / "story" / "challenge" / "secret".
## art (AchievementArt): script (portrait art) or enemy (Story enemy id) or hero, plus
## frame (gold / silver / bronze / purple / red / galaxy), emblem (corner icon),
## big (centre icon when there is no portrait), bg (background colour).
static func defs() -> Array[Dictionary]:
	if _defs.is_empty():
		_build()
	return _defs


static func get_def(id: String) -> Dictionary:
	defs()
	return _by_id.get(id, {})


static func _add(id: String, nm: String, desc: String, cat: String, art: Dictionary) -> void:
	var d := {"id": id, "name": nm, "desc": desc, "cat": cat, "art": art}
	_defs.append(d)
	_by_id[id] = d


static func _build() -> void:
	# ---------------- VERSUS ----------------
	_add("vs_first", "First Blood", "Win your first Versus fight.", "versus",
		{"big": "sword", "frame": "bronze", "bg": Color(0.45, 0.12, 0.10)})
	_add("m1_full_chain", "Four Count", "Land all 4 hits of a basic-attack chain, finisher included.", "versus",
		{"big": "sword", "frame": "bronze", "bg": Color(0.38, 0.22, 0.08)})
	_add("vs_no_powers", "Powerless Victory", "Win a Versus fight without using a single Power (moves 1 / 2 / 3).", "versus",
		{"big": "no_powers", "frame": "silver", "bg": Color(0.20, 0.16, 0.40)})
	_add("vs_no_blocks", "Shieldless Victory", "Win a Versus fight without blocking even once.", "versus",
		{"big": "no_blocks", "frame": "silver", "bg": Color(0.16, 0.26, 0.40)})
	_add("vs_no_gauge", "Gaugeless Victory", "Win a Versus fight without using the G Gauge.", "versus",
		{"big": "no_gauge", "frame": "silver", "bg": Color(0.10, 0.30, 0.42)})
	for e in CharacterRoster.playable():
		var id := String(e["id"])
		if NO_ACHIEVEMENTS.has(id):
			continue
		var acc: Color = e.get("accent", Color.WHITE)
		_add("vs_beat_" + id, "%s Trophy" % e["short"], "Defeat %s in a Versus fight." % e["name"], "versus",
			{"script": e["art"], "frame": "gold", "emblem": "trophy", "bg": acc.darkened(0.6)})
		_add("vs_pure_" + id, "%s: Bare Hands" % e["short"], "Defeat %s without using Powers, Blocking or the G Gauge." % e["name"], "versus",
			{"script": e["art"], "frame": "silver", "emblem": "fist", "bg": acc.darkened(0.75)})
		_add("vs_as_" + id, "%s Main" % e["short"], "Win a Versus fight playing as %s." % e["name"], "versus",
			{"script": e["art"], "frame": "bronze", "emblem": "star", "bg": acc.darkened(0.45)})
	for e in EnemyManager.entries():                     # ALL enemies (Story ones too, before they are met)
		var id := String(e["id"])
		if NO_ACHIEVEMENTS.has(id):
			continue
		var acc: Color = e.get("accent", Color.WHITE)
		var boss := bool(e.get("boss", false))
		_add("vs_beat_" + id, "%s Trophy" % e["short"], "Defeat %s%s in a Versus fight." % [e["name"], (" (Story boss)" if e.get("story", false) else " (Fights-mode BOSS)") if boss else ""], "versus",
			{"script": e["art"], "frame": "red" if boss else "gold", "emblem": "trophy", "bg": acc.darkened(0.6)})
		_add("vs_pure_" + id, "%s: Bare Hands" % e["short"], "Defeat %s without using Powers, Blocking or the G Gauge." % e["name"], "versus",
			{"script": e["art"], "frame": "silver", "emblem": "fist", "bg": acc.darkened(0.75)})
	_add("vs_all_chars", "Roster Breaker", "Defeat EVERY playable character in Versus.", "versus",
		{"big": "crown", "frame": "gold", "bg": Color(0.35, 0.10, 0.30)})
	_add("vs_all_enemies", "Monster Hunter", "Defeat EVERY Versus enemy and Fights-mode boss.", "versus",
		{"big": "skull", "frame": "red", "bg": Color(0.35, 0.06, 0.06)})

	# ---------------- STORY: bosses, mini-bosses, extension bosses ----------------
	for b in BOSSES:
		var n: int = b[0]
		var where := "Level %d" % n if n < StoryLevels.EXT_BASE else StoryLevels.ext_code(n)
		var kind: String = b[3]
		var what := "the mini-boss " if kind == "mini" else ("the extension boss " if kind == "ext" else "")
		_add(_trophy_id(n), "%s Trophy" % _short(b[2]), "Defeat %s%s (%s)." % [what, b[2], where], "story",
			{"enemy": b[1], "frame": "gold" if kind != "mini" else "bronze", "emblem": "trophy", "bg": _level_bg(n)})
		_add(_pure_id(n), "%s: Pure Faith" % _short(b[2]), "Beat %s (%s) without Blocking, Healing, the G Gauge or Powers - all in the same run." % [b[2], where], "challenge",
			{"enemy": b[1], "frame": "silver", "emblem": "halo", "bg": _level_bg(n).darkened(0.35)})
		if n >= C5_FIRST and n <= C5_LAST:
			_add(_solo_id(n), "%s: Solo" % _short(b[2]), "Beat %s in Colosseum 5 SOLO mode (no CPU partner)." % b[2], "challenge",
				{"enemy": b[1], "frame": "purple", "emblem": "solo", "bg": Color(0.22, 0.08, 0.34)})
	for h in HARD_LEVELS:
		var n: int = h[0]
		_add("hard_%d" % n, String(h[1]), "Clear Level %d: %s." % [n, StoryLevels.get_level(n).get("title", "?")], "story",
			{"enemy": StoryLevels.tile_enemy(n), "frame": "bronze", "emblem": "sword", "bg": _level_bg(n)})
	_add("shining_killed", "Light Extinguished", "Destroy The Shining on its altar (optional Level 32).", "story",
		{"enemy": "shining", "frame": "red", "emblem": "skull", "bg": Color(0.30, 0.28, 0.10)})
	_add("shining_spared", "Mercy in the Dark", "Leave The Shining alive (optional Level 32).", "story",
		{"enemy": "shining", "frame": "gold", "emblem": "halo", "bg": Color(0.36, 0.34, 0.16)})

	# ---------------- STORY: Colosseums ----------------
	for c in range(1, PARTS + 1):
		if c == StoryLevels.DEMI_PART or c == StoryLevels.CAVES_PART:
			continue                                     # DemiLand / The Caves have their own achievements (below)
		var part := _part(c)
		var full := part if c == StoryLevels.CHASE_PART else "%s: %s" % [part, COLOSSEUM_NAMES[c - 1]]
		var art := {"big": "crown", "frame": "gold", "bg": _col_bg(c)}
		if c < StoryLevels.CHASE_PART:
			art["num"] = c
		_add("col_%d" % c, "%s Conquered" % part, "Beat %s." % full, "story", art)
		for k in KINDS:
			var cart := {"big": k, "frame": "silver" if k != "no_powers" else "gold", "bg": _col_bg(c).darkened(0.3)}
			if c < StoryLevels.CHASE_PART:
				cart["num"] = c
			_add("col_%d_%s" % [c, k], "%s: %s" % [part, KIND_TITLES[k]],
				"Earn the %s badge on every level of %s (optional levels not needed)." % [KIND_NAMES[k], part], "challenge", cart)
	_add("deep_faith", "Deep Faith", "Defeat Mother Nature to earn DEEP FAITH PAYOFF: +20% HP, +1 flask and shorter cooldowns for the Warrior and the Architect in Story Mode.", "story",
		{"enemy": "mother_nature", "frame": "gold", "emblem": "halo", "bg": Color(0.20, 0.40, 0.18)})
	_add("chase_warrior", "The Warrior's Pursuit", "Catch and beat The Enlightened One as the Warrior.", "story",
		{"hero": "warrior", "frame": "gold", "emblem": "sword", "bg": Color(0.45, 0.32, 0.12)})
	_add("chase_architect", "The Architect's Pursuit", "Catch and beat The Enlightened One as the Architect.", "story",
		{"hero": "architect", "frame": "gold", "emblem": "sword", "bg": Color(0.45, 0.32, 0.12)})
	_add("c5_solo_all", "One Hero, One Road", "Clear EVERY level of Colosseum 5 in SOLO mode.", "challenge",
		{"big": "solo", "frame": "purple", "bg": Color(0.25, 0.08, 0.40), "num": 5})
	_add("demi_clear", "The Ancient Door", "Open the Ancient Door of DemiLand with all three artifacts.", "story",
		{"big": "crown", "frame": "gold", "bg": Color(0.22, 0.20, 0.26)})
	_add("demi_tribe_master", "Tribe Master Trophy", "Defeat the Tribe Master in the Tribe Village of DemiLand.", "story",
		{"enemy": "tribe_master", "frame": "gold", "emblem": "trophy", "bg": Color(0.36, 0.14, 0.08)})
	_add("demi_last_tiger", "Last Tiger Trophy", "Defeat the Last Tiger in the Tiger Ravine of DemiLand.", "story",
		{"enemy": "last_tiger", "frame": "gold", "emblem": "trophy", "bg": Color(0.40, 0.24, 0.08)})
	_add("demi_tree_lord", "Tree Lord Trophy", "Defeat the LIVING Tree Lord in the Dead Grove of DemiLand.", "story",
		{"enemy": "tree_lord", "frame": "gold", "emblem": "trophy", "bg": Color(0.14, 0.26, 0.12)})
	for b in [["tribe_master", "Tribe Master"], ["last_tiger", "Last Tiger"], ["tree_lord", "Tree Lord"]]:
		_add("demi_pure_" + String(b[0]), "%s: Bare Will" % b[1], "Beat the %s without drinking a flask or using a Power." % b[1], "challenge",
			{"enemy": b[0], "frame": "silver", "emblem": "halo", "bg": Color(0.14, 0.13, 0.16)})
	_add("demi_explorer", "Cartographer of Ash", "Walk into every region of DemiLand.", "story",
		{"big": "star", "frame": "bronze", "bg": Color(0.18, 0.17, 0.20)})
	_add("demi_deathless", "Never Woke at a CamTon", "Open the Ancient Door without dying once in DemiLand.", "challenge",
		{"big": "skull", "frame": "red", "bg": Color(0.20, 0.06, 0.06)})
	_add("demi_no_rest", "No Rest for the Living", "Open the Ancient Door without resting at a CamTon.", "challenge",
		{"big": "no_healing", "frame": "silver", "bg": Color(0.20, 0.12, 0.06)})
	_add("demi_dodges", "Through the Blade", "Dodge 25 attacks with the invincibility of your roll in one DemiLand run.", "challenge",
		{"big": "no_blocks", "frame": "purple", "bg": Color(0.16, 0.10, 0.26)})
	# ---------------- THE CAVES (no combat: slide) ----------------
	var cave_names := ["Beyond the Door", "The Crystal Chute", "The Deep Throat"]
	var cave_bg := [Color(0.24, 0.14, 0.08), Color(0.08, 0.16, 0.24), Color(0.22, 0.06, 0.14)]
	for i in 3:
		_add("cave_%d" % (i + 1), "%s" % cave_names[i], "Slide all the way through %s (The Caves, Level %d)." % [cave_names[i], 64 + i], "story",
			{"big": "star", "frame": "bronze", "bg": cave_bg[i]})
		_add("cave_flawless_%d" % (i + 1), "%s: Not a Scratch" % cave_names[i], "Slide through %s without crashing even once." % cave_names[i], "challenge",
			{"big": "no_blocks", "frame": "silver" if i < 2 else "gold", "bg": cave_bg[i].darkened(0.3)})
	_add("col_%d" % StoryLevels.CAVES_PART, "The Caves Conquered", "Slide out of all three caves.", "story",
		{"big": "crown", "frame": "gold", "bg": _col_bg(StoryLevels.CAVES_PART)})
	_add("cave_crash", "Face, Meet Rock", "Crash 15 times in one cave... and still make it out.", "secret",
		{"big": "skull", "frame": "bronze", "bg": Color(0.20, 0.14, 0.10)})
	# ---------------- TERRA CRATERUM (open world, level 67) ----------------
	var cr_bg := Color(0.34, 0.12, 0.06)
	_add("col_%d" % StoryLevels.CRATER_PART, "Terra Craterum Conquered", "Blow up the Basalt Wall and leave Terra Craterum.", "story",
		{"big": "crown", "frame": "gold", "bg": cr_bg})
	_add("crater_clear", "Out of the Crater", "Walk through the broken Basalt Wall of Terra Craterum.", "story",
		{"big": "star", "frame": "bronze", "bg": cr_bg})
	_add("crater_lava_melter", "Lava Melter Trophy", "Defeat the Lava Melter at the War Front of Terra Craterum.", "story",
		{"enemy": "lava_melter", "frame": "gold", "emblem": "trophy", "bg": Color(0.42, 0.14, 0.04)})
	_add("crater_kharleming_lord", "Kharleming Lord Trophy", "Defeat the Kharleming Lord in the wreck of the ancient ship.", "story",
		{"enemy": "kharleming_lord", "frame": "gold", "emblem": "trophy", "bg": Color(0.14, 0.18, 0.24)})
	_add("crater_wall", "Colony Breaker", "Blow up the Basalt Wall with the Technician's Breaker and a pile of Kharleming corpses.", "story",
		{"enemy": "kharleming", "frame": "silver", "emblem": "skull", "bg": Color(0.10, 0.10, 0.12)})
	_add("crater_explorer", "Cartographer of Cinders", "Walk into every region of Terra Craterum.", "story",
		{"big": "star", "frame": "bronze", "bg": Color(0.26, 0.12, 0.08)})
	_add("crater_deathless", "Fireproof", "Leave Terra Craterum without dying once.", "challenge",
		{"big": "skull", "frame": "red", "bg": Color(0.24, 0.06, 0.04)})
	_add("crater_lore", "The Slave's Story", "Hear the whole story of the Volcano Slave.", "story",
		{"big": "star", "frame": "silver", "bg": Color(0.20, 0.14, 0.12)})
	_add("crater_free_slave", "Broken Pickaxe", "Free the Volcano Slave. (The Kharleming Sacrifice burns.)", "story",
		{"big": "crown", "frame": "red", "bg": Color(0.30, 0.16, 0.10)})
	_add("crater_free_sacrifice", "Snapped Chains", "Free the Kharleming Sacrifice. (The Volcano Slave is buried.)", "story",
		{"enemy": "kharleming", "frame": "red", "emblem": "halo", "bg": Color(0.10, 0.22, 0.26)})
	# ---------------- THE MAGMA RUN (hunted slide, levels 68-70) ----------------
	var run_names := ["The Lava Chute", "The Swarm Tunnel", "The Last Descent"]
	var run_bg := [Color(0.34, 0.10, 0.04), Color(0.08, 0.20, 0.22), Color(0.40, 0.08, 0.04)]
	for i in 3:
		_add("run_%d" % (i + 1), run_names[i], "Reach the white wall at the end of %s (The Magma Run, Level %d)." % [run_names[i], 68 + i], "story",
			{"big": "star", "frame": "bronze", "bg": run_bg[i]})
		_add("run_flawless_%d" % (i + 1), "%s: Untouched" % run_names[i], "Slide through %s without a single crash - the flood never gets close." % run_names[i], "challenge",
			{"big": "no_blocks", "frame": "silver" if i < 2 else "gold", "bg": run_bg[i].darkened(0.3)})
	_add("col_%d" % StoryLevels.RUN_PART, "The Magma Run Conquered", "Escape the lava and the Kharlemings: reach the last white wall.", "story",
		{"big": "crown", "frame": "gold", "bg": Color(0.36, 0.10, 0.04)})
	# ---------------- TERRA ORDINARIORUM (open world, level 71) ----------------
	var ord_bg := Color(0.24, 0.42, 0.62)
	_add("col_%d" % StoryLevels.ORD_PART, "Terra Ordinariorum Conquered", "Walk the bridge from Orbis Terrarum out of Terra Ordinariorum.", "story",
		{"big": "crown", "frame": "gold", "bg": ord_bg})
	_add("ord_finger", "Storm Finger Trophy", "Light the Lightning Candle in the Town and defeat the Storm Finger.", "story",
		{"enemy": "storm_finger", "frame": "gold", "emblem": "trophy", "bg": Color(0.16, 0.18, 0.28)})
	_add("ord_candle", "Light in the Dark", "Take the Lightning Candle from the top of the Mountain.", "story",
		{"big": "star", "frame": "silver", "bg": Color(0.30, 0.40, 0.55)})
	_add("ord_explorer", "Cartographer of the Ordinary", "Walk into every biome of Terra Ordinariorum (the secret one too).", "story",
		{"big": "star", "frame": "bronze", "bg": Color(0.36, 0.55, 0.30)})
	_add("ord_crazy", "Clearly Crazy", "Ask everyone in the Town about the Storm.", "secret",
		{"big": "skull", "frame": "bronze", "bg": Color(0.55, 0.45, 0.32)})
	_add("ord_snow", "The Snow Desert", "Blow up the Basalt Wall behind the Meadow with the Lightning Candle.", "secret",
		{"big": "star", "frame": "silver", "bg": Color(0.62, 0.72, 0.85)})
	_add("ord_crystal", "The Great Freezing", "Shatter the Crystal Swarm. Reward: the FROZEN EXPEDITION Story skins.", "secret",
		{"enemy": "crystal_swarm", "frame": "gold", "emblem": "trophy", "bg": Color(0.50, 0.68, 0.88)})
	_add("ord_gentle", "Gentle Giant", "Leave Terra Ordinariorum without hurting a single animal.", "challenge",
		{"big": "no_powers", "frame": "silver", "bg": Color(0.40, 0.60, 0.32)})
	_add("ord_deathless", "Ordinary Day", "Leave Terra Ordinariorum without dying once.", "challenge",
		{"big": "skull", "frame": "red", "bg": Color(0.20, 0.10, 0.10)})
	# ---------------- THE ROAD TO PEACE (running up the bridge, levels 72-74) ----------------
	var road_names := ["The First Steps", "Through the Storm", "The Road to Peace"]
	for i in 3:
		_add("road_%d" % (i + 1), road_names[i], "Run up the bridge to the white wall of %s (Level %d)." % [road_names[i], 72 + i], "story",
			{"big": "star", "frame": "bronze", "bg": Color(0.18, 0.20, 0.32).lerp(Color(0.55, 0.50, 0.36), float(i) / 2.0)})
		_add("road_flawless_%d" % (i + 1), "%s: Untouchable" % road_names[i], "Run %s without the Storm touching you once." % road_names[i], "challenge",
			{"big": "no_blocks", "frame": "silver" if i < 2 else "gold", "bg": Color(0.14, 0.15, 0.24)})
	_add("col_%d" % StoryLevels.ROAD_PART, "The Road to Peace Conquered", "Reach the end of the bridge to Orbis Terrarum.", "story",
		{"big": "crown", "frame": "gold", "bg": Color(0.50, 0.46, 0.32)})
	_add("road_swordsman", "Storm Cutter", "Cut 40 of the Storm's particles in one bridge level.", "challenge",
		{"big": "star", "frame": "purple", "bg": Color(0.16, 0.30, 0.20)})
	# ---------------- ORBIS TERRARUM (dialogue only, levels 75-79) ----------------
	var orbis_bg := Color(0.30, 0.45, 0.80)
	_add("orbis_student", "A Student at Last", "Agree to become the Trainer's Student in Orbis Terrarum.", "story",
		{"big": "star", "frame": "gold", "bg": orbis_bg})
	var lesson_names := ["The Storm", "The Organs of the Storm", "The Storm's Range", "The Storm's Weak Points"]
	_add("orbis_75", "The Free Seat", "Sit down at the Trainer's table.", "story", {"big": "star", "frame": "bronze", "bg": orbis_bg.darkened(0.2)})
	for i in 4:
		_add("orbis_%d" % (76 + i), "Lesson: %s" % lesson_names[i], "Learn the lesson about %s." % lesson_names[i].to_lower(), "story",
			{"big": "star", "frame": "silver", "bg": orbis_bg.lerp(Color(0.2, 0.2, 0.3), 0.15 * float(i))})
	_add("orbis_lessons", "Everything He Could Tell", "Learn every lesson of the Trainer in Orbis Terrarum.", "story",
		{"big": "star", "frame": "gold", "bg": orbis_bg})
	_add("col_%d" % StoryLevels.ORBIS_PART, "Orbis Terrarum Conquered", "Survive THE STORM ATTACKS: the bridge, the mountain, the corpses and the Storm Hand.", "story",
		{"big": "crown", "frame": "gold", "bg": Color(0.14, 0.16, 0.28)})
	# ---------------- THE ABANDONED TOWN (level 81) ----------------
	var town_bg := Color(0.36, 0.22, 0.12)
	_add("town_lore", "Five Hundred Years", "THE ABANDONED TOWN: hear the stories of the Oldest Judge, the Shopkeeper and the Youngest Guard.", "story",
		{"big": "badge", "frame": "silver", "bg": town_bg})
	_add("town_woke", "Thank You, Truly", "Cut the sleeping Nightmare Lord and wake him.", "story",
		{"script": FireLordArt, "frame": "red", "emblem": "skull", "bg": Color(0.45, 0.06, 0.04)})
	_add("town_carried", "A Heavy Sleeper", "Unchain the Nightmare Lord without waking him - and carry him out.", "story",
		{"script": FireLordArt, "frame": "gold", "emblem": "halo", "bg": town_bg})
	_add("town_left", "Let Sleeping Lords Lie", "Leave the Nightmare Lord asleep in his chains.", "story",
		{"script": FireLordArt, "frame": "silver", "emblem": "star", "bg": Color(0.16, 0.12, 0.12)})
	_add("col_%d" % StoryLevels.TOWN_PART, "The Abandoned Town Conquered", "Ride the Strong Wind out of THE ABANDONED TOWN.", "story",
		{"big": "crown", "frame": "gold", "bg": town_bg})
	_add("rush_daily", "Daily Grind", "Finish a BOSS RUSH daily run.", "challenge",
		{"big": "trophy", "frame": "silver", "bg": Color(0.14, 0.22, 0.32)})
	_add("daily_all", "Busy Day", "Finish all three daily challenges in one day.", "challenge",
		{"big": "star", "frame": "gold", "bg": Color(0.14, 0.22, 0.32)})
	_add("palette_first", "New Coat", "Buy a palette in the DAILY shop.", "challenge",
		{"big": "badge", "frame": "bronze", "bg": Color(0.22, 0.16, 0.28)})
	_add("photo_first", "Say Cheese", "Save a picture in PHOTO MODE (F9 / pause > PHOTO).", "challenge",
		{"big": "star", "frame": "silver", "bg": Color(0.2, 0.24, 0.32)})
	# ---------------- THE HUNT OF A NIGHTMARE (levels 82-110) ----------------
	var hunt_bg := Color(0.34, 0.04, 0.05)
	_add("hunt_aristocrat", "Not So Noble", "THE HUNT OF A NIGHTMARE: defeat an Aristocratic Nightmare.", "story",
		{"script": AristocraticNightmare, "frame": "silver", "emblem": "skull", "bg": hunt_bg})
	_add("hunt_disarmed", "Disarmed", "Hit a Head Heavy Nightmare Guard while it has nothing in its hands.", "challenge",
		{"script": HeadGuard, "frame": "bronze", "emblem": "sword", "bg": hunt_bg.darkened(0.3)})
	_add("col_%d" % StoryLevels.HUNT_PART, "The Hunt of a Nightmare Conquered", "Stop THE TROUPE'S HEART (Level 110).", "story",
		{"big": "crown", "frame": "gold", "bg": hunt_bg})
	# ---------------- THE TRUE HUNT (levels 111-138) ----------------
	var true_bg := Color(0.26, 0.08, 0.04)
	_add("disaster_dodger", "Weatherproof", "THE TRUE HUNT: clear a level without a single natural disaster touching you.", "challenge",
		{"big": "no_blocks", "frame": "silver", "bg": true_bg})
	_add("monstrosity_down", "Sixth Generation", "Break the Nightmare Monstrosity all the way down - every last golem.", "story",
		{"script": NightmareMonstrosity, "frame": "gold", "emblem": "skull", "bg": true_bg})
	_add("nl_joined", "A Nightmare on Our Side", "The Nightmare Lord joins you at the end of THE TRUE HUNT.", "story",
		{"script": FireLordArt, "frame": "gold", "emblem": "star", "bg": Color(0.36, 0.04, 0.04)})
	_add("nl_left", "The One That Got Away", "The Nightmare Lord leaves at the end of THE TRUE HUNT.", "story",
		{"script": FireLordArt, "frame": "silver", "emblem": "skull", "bg": Color(0.14, 0.06, 0.06)})
	_add("col_%d" % StoryLevels.TRUE_HUNT_PART, "The True Hunt Conquered", "Defeat THE NIGHTMARE MONSTROSITY (Level 138).", "story",
		{"big": "crown", "frame": "gold", "bg": true_bg})
	# ---------------- THE LAST STRETCH (levels 139-148) ----------------
	var last_bg := Color(0.16, 0.12, 0.26)
	_add("ls_nl_unhurt", "Fellow Traveller", "THE LAST STRETCH: clear a road level without the Nightmare Lord ever going down.", "challenge",
		{"script": FireLordArt, "frame": "silver", "emblem": "star", "bg": Color(0.30, 0.06, 0.06)})
	_add("ls_true_self", "True Self", "Beat THE HOLLOW ARCHITECT at the bottom of the Architect's soul.", "story",
		{"script": HollowArchitect, "frame": "gold", "emblem": "star", "bg": last_bg})
	_add("ls_unshaken", "Unshaken", "Beat THE HOLLOW ARCHITECT without drinking a flask during the fight.", "challenge",
		{"script": HollowArchitect, "frame": "silver", "emblem": "no_heal", "bg": last_bg.darkened(0.3)})
	_add("ls_king", "Pain and Enclosure", "Have your last word with THE KING OF HALCYON.", "story",
		{"script": HalcyonKing, "frame": "bronze", "emblem": "skull", "bg": Color(0.36, 0.12, 0.05)})
	_add("mode_015", "Melachion", "The Architect acquires MODE 015, MELACHION - a Hormone Mode, born of the sleep hormone.", "story",
		{"big": "crown", "frame": "silver", "bg": Color(0.10, 0.12, 0.26)})
	# THE ARCHITECT'S MODES, playable (ModePower.gd - key 4 in Story / Boss Rush, 2026-12-05)
	_add("mode_lullaby", "Lullaby", "MELACHION: put a boss to sleep.", "challenge",
		{"script": ArchitectArt, "frame": "silver", "emblem": "star", "bg": Color(0.10, 0.12, 0.26)})
	_add("mode_sandman", "Sandman", "MELACHION: put 5 enemies to sleep while it runs once.", "challenge",
		{"script": ArchitectArt, "frame": "gold", "emblem": "star", "bg": Color(0.06, 0.08, 0.22)})
	_add("mode_rested", "Well Rested", "MELACHION: let it run its full time without being hit once.", "challenge",
		{"script": ArchitectArt, "frame": "bronze", "emblem": "halo", "bg": Color(0.12, 0.16, 0.30)})
	_add("col_%d" % StoryLevels.LAST_PART, "The Last Stretch Conquered", "Walk onto the bridge into the Storm (Level 148).", "story",
		{"big": "crown", "frame": "gold", "bg": last_bg})
	# ---------------- THE NEED FOR FREEDOM (149-158: 3D stealth inside the Storm) ----------------
	var tnff_bg := Color(0.10, 0.06, 0.16)
	_add("tnff_sa", "Silent Assassin", "THE NEED FOR FREEDOM: finish a level never compromised, no bodies found, only the targets killed.", "challenge",
		{"big": "crown", "frame": "gold", "bg": tnff_bg})
	_add("tnff_accident", "It Looked Like an Accident", "THE NEED FOR FREEDOM: a target dies of a poisoned drink, a falling crate or the storm valve.", "story",
		{"big": "crown", "frame": "silver", "bg": tnff_bg.lightened(0.1)})
	_add("tnff_suit_only", "Suit Only", "THE NEED FOR FREEDOM: finish a level in the costume you started in.", "challenge",
		{"big": "crown", "frame": "silver", "bg": tnff_bg.darkened(0.2)})
	_add("tnff_takedown", "Operation: Takedown", "Shut down the Liver of the Storm (Level 158).", "story",
		{"big": "crown", "frame": "gold", "bg": Color(0.24, 0.10, 0.08)})
	_add("col_%d" % StoryLevels.FREEDOM_PART, "The Need For Freedom Conquered", "Finish OPERATION: TAKEDOWN (Level 158).", "story",
		{"big": "crown", "frame": "gold", "bg": tnff_bg})
	# ---------------- THE MECHANISTS (159-170) ----------------
	var mech_bg := Color(0.14, 0.12, 0.10)
	_add("mech_survivor", "Still Running", "THE MECHANISTS: survive a torture song.", "story", {"big": "crown", "frame": "bronze", "bg": mech_bg})
	_add("mech_fc", "Unbreakable Machine", "THE MECHANISTS: finish a torture song without a single miss.", "challenge", {"big": "crown", "frame": "gold", "bg": mech_bg})
	_add("mech_all_tortures", "A Robot Doesn't Die", "Survive all six torture songs (Levels 159-164).", "story", {"big": "crown", "frame": "silver", "bg": mech_bg.lightened(0.1)})
	_add("mech_perfect_pitch", "Perfect Pitch", "THE MECHANISTS: finish a torture song with 95% accuracy or more.", "challenge", {"big": "crown", "frame": "gold", "bg": mech_bg.lightened(0.05)})
	_add("mech_flu_10", "He Still Remembers", "Survive BREATH OF DEATH (Level 164) with fewer than 10 misses.", "challenge", {"big": "crown", "frame": "gold", "bg": Color(0.05, 0.16, 0.08)})
	_add("mech_flu_clean", "Through the Static", "BREATH OF DEATH (Level 164): never miss while the screen glitches.", "challenge", {"big": "skull", "frame": "red", "bg": Color(0.03, 0.12, 0.05)})
	_add("rhythm_rank_s", "Rank S", "EXTRAS: get rank S on a torture song in free play (Normal, full speed).", "challenge", {"big": "crown", "frame": "gold", "bg": Color(0.22, 0.18, 0.05)})
	_add("rhythm_all_s", "The Machine Sings", "EXTRAS: rank S on all six torture songs (Normal, full speed).", "challenge", {"big": "crown", "frame": "gold", "bg": Color(0.28, 0.22, 0.04)})
	_add("rhythm_all_fc", "Six Full Combos", "EXTRAS: a full combo on all six torture songs (Normal, full speed).", "challenge", {"big": "skull", "frame": "red", "bg": Color(0.20, 0.04, 0.10)})
	_add("rhythm_easy_fc", "Baby Steps", "EXTRAS: a full combo on a torture song in EASY.", "challenge", {"big": "crown", "frame": "bronze", "bg": Color(0.06, 0.16, 0.08)})
	_add("rhythm_medley", "Encore", "EXTRAS: survive a MEDLEY of all six torture songs.", "challenge", {"big": "crown", "frame": "silver", "bg": Color(0.14, 0.06, 0.2)})
	_add("rhythm_medley_fc", "The Whole Night Through", "EXTRAS: a MEDLEY of all six torture songs without a single miss.", "challenge", {"big": "crown", "frame": "gold", "bg": Color(0.2, 0.08, 0.26)})
	_add("rhythm_duet", "Call and Response", "EXTRAS: finish a torture song in DUET with a friend.", "story", {"big": "crown", "frame": "bronze", "bg": Color(0.12, 0.08, 0.2)})
	_add("rhythm_sudden", "No Second Chances", "EXTRAS: survive a torture song with SUDDEN DEATH on.", "challenge", {"big": "crown", "frame": "gold", "bg": Color(0.24, 0.04, 0.06)})
	_add("theatre_marathon", "Movie Night", "EXTRAS: sit through WATCH ALL in the THEATRE without stopping.", "story", {"big": "crown", "frame": "silver", "bg": Color(0.2, 0.12, 0.04)})
	_add("rhythm_hidden_s", "Sung From Memory", "EXTRAS: an S rank on a torture song with HIDDEN on.", "challenge", {"big": "crown", "frame": "gold", "bg": Color(0.1, 0.04, 0.16)})
	_add("rhythm_mirror_fc", "Through the Looking Glass", "EXTRAS: a full combo on a torture song with MIRROR on.", "challenge", {"big": "crown", "frame": "silver", "bg": Color(0.08, 0.1, 0.2)})
	_add("rhythm_regular", "Regular Customer", "EXTRAS: finish 25 torture songs in free play.", "challenge", {"big": "crown", "frame": "silver", "bg": mech_bg.lightened(0.15)})
	_add("theatre_all", "Front Row Seat", "EXTRAS: watch every film in the THEATRE.", "story", {"big": "crown", "frame": "silver", "bg": Color(0.22, 0.12, 0.06)})
	_add("music_lover", "Music Lover", "EXTRAS: listen to 20 different tracks in the MUSIC ROOM.", "story", {"big": "crown", "frame": "bronze", "bg": Color(0.06, 0.14, 0.22)})
	_add("map_tourist", "Sightseer", "MAP CATALOGUE: take a close look at 40 different maps.", "story", {"big": "crown", "frame": "bronze", "bg": Color(0.08, 0.16, 0.12)})
	_add("sound_test", "Sound Check", "EXTRAS: play 50 different sounds in the SOUND TEST.", "story", {"big": "crown", "frame": "bronze", "bg": Color(0.22, 0.08, 0.08)})
	_add("rec_hour", "Just One More", "Play for one hour in all.", "story", {"big": "crown", "frame": "bronze", "bg": Color(0.08, 0.16, 0.1)})
	_add("rec_ten_hours", "Lost Track of Time", "Play for ten hours in all.", "story", {"big": "crown", "frame": "silver", "bg": Color(0.1, 0.2, 0.12)})
	_add("rec_sitting", "One Long Night", "Play for three hours in one sitting.", "challenge", {"big": "crown", "frame": "gold", "bg": Color(0.05, 0.08, 0.16)})
	_add("rec_week", "A Week of Beatdowns", "Play on 7 different days.", "story", {"big": "crown", "frame": "bronze", "bg": Color(0.1, 0.12, 0.2)})
	_add("rec_month", "Part of the Routine", "Play on 30 different days.", "story", {"big": "crown", "frame": "gold", "bg": Color(0.12, 0.16, 0.26)})
	_add("rec_comeback", "Came Back For More", "Come back to the game 10 times.", "story", {"big": "crown", "frame": "bronze", "bg": Color(0.14, 0.1, 0.18)})
	_add("rec_versus_100", "Arena Regular", "Finish 100 Versus matches.", "challenge", {"big": "crown", "frame": "silver", "bg": Color(0.2, 0.08, 0.06)})
	_add("rhythm_in_tune", "In Tune", "EXTRAS: calibrate the torture songs' timing and keep the result.", "story", {"big": "crown", "frame": "bronze", "bg": Color(0.16, 0.08, 0.22)})
	_add("mech_thirty", "Thirty Inmates", "THE MECHANISTS: put 30 inmates down as the Warrior.", "story", {"big": "crown", "frame": "silver", "bg": Color(0.30, 0.06, 0.05)})
	_add("mech_nitro", "Too Close to the Nitro", "THE MECHANISTS: set yourself alight in nitroglycerin.", "secret", {"big": "skull", "frame": "red", "bg": Color(0.35, 0.18, 0.02)})
	_add("mech_bomber", "Distraction Ready", "THE MECHANISTS: set every C4 charge under the prison.", "story", {"big": "crown", "frame": "silver", "bg": Color(0.10, 0.18, 0.08)})
	_add("mech_escape", "Through the Ceiling", "Escape into the sewers (Level 170).", "story", {"big": "crown", "frame": "silver", "bg": Color(0.06, 0.14, 0.06)})
	_add("mech_escape_clean", "Clean Getaway", "Level 170 without a crash and without being caught.", "challenge", {"big": "crown", "frame": "gold", "bg": Color(0.06, 0.14, 0.06)})
	_add("col_%d" % StoryLevels.MECH_PART, "The Mechanists Conquered", "Get all three of you out of the Storm's prison (Level 170).", "story", {"big": "crown", "frame": "gold", "bg": mech_bg})
	# ---------------- BELLY OF THE MONSTROSITY (171-178) ----------------
	var belly_bg := Color(0.30, 0.07, 0.08)
	_add("belly_sense", "Out of Sense", "Put out THE SENSE, the yellow aura of the stomach (Level 172).", "story", {"enemy": "the_sense", "frame": "silver", "bg": belly_bg})
	_add("belly_sense_shapes", "Shape Shifter Shifted", "Beat THE SENSE after it reshaped the stomach 5 times or more.", "challenge", {"enemy": "the_sense", "frame": "gold", "bg": belly_bg})
	_add("belly_escape", "Seventy Seconds", "Get out of the stomach before it closes (Level 173).", "story", {"big": "crown", "frame": "silver", "bg": belly_bg})
	_add("belly_escape_clean", "Not a Drop", "Level 173 without a crash and without the acid catching you.", "challenge", {"big": "crown", "frame": "gold", "bg": belly_bg})
	_add("belly_escape_spare", "Time to Spare", "Level 173 with 10 or more seconds left on the clock.", "challenge", {"big": "crown", "frame": "gold", "bg": belly_bg})
	_add("spar_jester", "Beat the Jester", "Win the spar with JESTER by the fire (Level 174).", "story", {"enemy": "spar_jester", "frame": "gold", "emblem": "trophy", "bg": Color(0.10, 0.22, 0.10)})
	_add("spar_joker", "Beat the Joker", "Win the spar with JOKER by the fire (Level 174).", "story", {"enemy": "spar_joker", "frame": "gold", "emblem": "trophy", "bg": Color(0.08, 0.12, 0.26)})
	_add("jj_storm_talk", "Only Brute Force", "Ask Jester and Joker about the Storm.", "story", {"big": "crown", "frame": "bronze", "bg": Color(0.06, 0.05, 0.10)})
	_add("jj_spin_two", "Spin Cycle", "As Jester or Joker, catch 2 foes in one Bomb Spin.", "versus", {"big": "crown", "frame": "silver", "bg": Color(0.25, 0.18, 0.05)})
	_add("jj_sticky", "Stuck With It", "As Joker, land a Sticky Bomb.", "versus", {"big": "crown", "frame": "bronze", "bg": Color(0.08, 0.12, 0.26)})
	_add("jj_big_laugh", "The Big Laugh", "As Joker, throw THE BIG LAUGH.", "versus", {"big": "crown", "frame": "silver", "bg": Color(0.08, 0.12, 0.26)})
	_add("jj_finale", "The Grand Finale", "As Jester, set off THE GRAND FINALE.", "versus", {"big": "crown", "frame": "silver", "bg": Color(0.10, 0.22, 0.10)})
	_add("col_%d" % StoryLevels.BELLY_PART, "Belly of the Monstrosity Conquered", "Take the fight to the Storm's guards with Jester or Joker (Level 178).", "story", {"big": "crown", "frame": "gold", "bg": belly_bg})
	# ---------------- MADNESS (secret: XANXXE 1NT3GR1T13S) ----------------
	_add("madness_unlocked", "Integrity Compromised", "Extract Reality. Ready Infection. Engage Madness.", "secret",
		{"script": WeirdCreature, "frame": "red", "emblem": "skull", "bg": Color(0.20, 0.0, 0.0)})
	_add("madness_10", "Halfway to Nowhere", "MADNESS: beat level 10.", "secret",
		{"script": SkullSerpent, "frame": "red", "emblem": "skull", "bg": Color(0.25, 0.01, 0.01)})
	_add("madness_boss", "MadMan of the Dance Party", "MADNESS: beat THE XX0XN at level 20. (Reward: the ASSASSIN Story skin.)", "secret",
		{"script": XX0XN, "frame": "red", "emblem": "trophy", "bg": Color(0.32, 0.02, 0.02)})
	_add("run_caught", "Lava Between the Toes", "Get caught by the flood 5 times in one level... and still reach the white wall.", "secret",
		{"big": "skull", "frame": "bronze", "bg": Color(0.30, 0.08, 0.04)})
	# ---------------- THE MIMIC ----------------
	_add("mimic_steal", "Stolen Skin", "As the Mimic, bite an opponent with Stolen Skin and become them.", "versus",
		{"script": MimicArt, "frame": "silver", "emblem": "star", "bg": Color(0.30, 0.06, 0.06)})
	_add("mimic_copy_ko", "Wearing Your Face", "As the Mimic, K.O. an opponent while wearing their own skin.", "challenge",
		{"script": MimicArt, "frame": "gold", "emblem": "skull", "bg": Color(0.36, 0.04, 0.04)})
	_add("rush_three", "Gauntlet Runner", "BOSS RUSH: beat 3 bosses in one run.", "challenge",
		{"script": WarriorArt, "frame": "silver", "emblem": "skull", "bg": Color(0.3, 0.12, 0.05)})
	_add("rush_complete", "No Rest for the Brave", "BOSS RUSH: beat every boss you have unlocked in one run.", "challenge",
		{"script": WarriorArt, "frame": "gold", "emblem": "trophy", "bg": Color(0.35, 0.16, 0.04)})
	_add("rush_no_flask", "Dry Throat", "BOSS RUSH: finish a full run without drinking a single flask.", "challenge",
		{"script": ArchitectArt, "frame": "gold", "emblem": "halo", "bg": Color(0.3, 0.05, 0.05)})
	# BOSS RUSH LADDERS (2026-12-05): one stretch of the Story at a time
	_add("rush_late", "Late Arrival", "BOSS RUSH: finish THE LATE STORY ladder.", "challenge",
		{"script": WarriorArt, "frame": "silver", "emblem": "trophy", "bg": Color(0.16, 0.10, 0.26)})
	_add("rush_late_arch", "Machine Memory", "BOSS RUSH: finish THE LATE STORY ladder as the Architect.", "challenge",
		{"script": ArchitectArt, "frame": "gold", "emblem": "trophy", "bg": Color(0.10, 0.10, 0.28)})
	_add("rush_ladder_dry", "Steady Climb", "BOSS RUSH: finish a ladder of 6 or more bosses without drinking a flask.", "challenge",
		{"script": WarriorArt, "frame": "gold", "emblem": "no_heal", "bg": Color(0.26, 0.10, 0.04)})
	_add("rush_all_ladders", "Every Rung", "BOSS RUSH: finish every ladder.", "challenge",
		{"big": "trophy", "frame": "gold", "bg": Color(0.32, 0.18, 0.04)})
	# VERSUS WEAPON PICKUPS: the new families (WeaponDrops.gd, 2026-12-05)
	_add("wpn_bow", "Bullseye", "WEAPON PICKUPS: hit 5 arrows from one bow.", "versus",
		{"big": "sword", "frame": "silver", "bg": Color(0.14, 0.20, 0.10)})
	_add("wpn_whip", "Come Here", "WEAPON PICKUPS: pull someone in from far away with a whip.", "versus",
		{"big": "sword", "frame": "bronze", "bg": Color(0.26, 0.14, 0.06)})
	_add("wpn_torch", "Kindling", "WEAPON PICKUPS: K.O. someone with a torch's flames.", "versus",
		{"big": "sword", "frame": "silver", "bg": Color(0.34, 0.12, 0.02)})
	_add("wpn_staff", "Up You Go", "WEAPON PICKUPS: launch 3 people (or one, 3 times) with one staff.", "versus",
		{"big": "sword", "frame": "bronze", "bg": Color(0.16, 0.12, 0.08)})
	_add("wpn_twinned", "Two at Once", "WEAPON PICKUPS: land both hits of a twinned swords swing.", "versus",
		{"big": "sword", "frame": "bronze", "bg": Color(0.18, 0.18, 0.22)})
	_add("wpn_armoury", "Armoury", "WEAPON PICKUPS: hold 25 different weapons.", "versus",
		{"big": "sword", "frame": "gold", "bg": Color(0.24, 0.20, 0.08)})
	_add("tech_breaker", "Colony Breaker, Personal Edition", "As the Technician, throw the Technician's Breaker.", "versus",
		{"script": TechnicianArt, "frame": "silver", "emblem": "star", "bg": Color(0.10, 0.22, 0.26)})
	_add("super_boss", "Bigger Than the Sky", "STORY: defeat a SUPER BOSS (the boss of every 50th level).", "story",
		{"big": "skull", "frame": "gold", "emblem": "trophy", "bg": Color(0.40, 0.28, 0.04)})
	# ---------------- SOULS ----------------
	_add("stance_break", "Broken Stance", "Break a Story boss's stance with a flurry of hits.", "story",
		{"big": "no_blocks", "frame": "bronze", "bg": Color(0.36, 0.26, 0.08)})
	_add("lore_5", "Reader of Remains", "Find 5 lore items (bosses leave them behind; read them in the CODEX).", "story",
		{"big": "badge", "frame": "bronze", "bg": Color(0.26, 0.20, 0.12)})
	_add("lore_all", "Keeper of the Codex", "Find every lore item.", "story",
		{"big": "crown", "frame": "gold", "bg": Color(0.30, 0.22, 0.08)})
	_add("messages_10", "Seeker of Wisdom", "Read 10 different messages written on the ground.", "story",
		{"big": "star", "frame": "bronze", "bg": Color(0.34, 0.18, 0.08)})
	_add("stranger_all", "The Last Sane Man", "Hear everything the stranger of DemiLand has to say.", "secret",
		{"big": "halo", "frame": "purple", "bg": Color(0.14, 0.12, 0.20)})
	# ---------------- RETRY / SPEED ----------------
	_add("second_wind", "Second Wind", "Die to a Story boss, choose RETRY FROM BOSS... and win.", "story",
		{"big": "halo", "frame": "bronze", "bg": Color(0.20, 0.24, 0.30)})
	_add("speed_clear", "Blink and It's Over", "Clear a Story level with enemy waves in under 30 seconds of fighting, without drinking a flask.", "challenge",
		{"big": "star", "frame": "silver", "bg": Color(0.14, 0.26, 0.34)})
	# ---------------- STORY DIFFICULTY ----------------
	_add("hard_first", "No Mercy Asked", "Beat any Story boss on HARD.", "challenge",
		{"big": "skull", "frame": "silver", "bg": Color(0.36, 0.08, 0.06)})
	_add("hard_sun", "Burn Brighter", "Beat The Sun on HARD.", "challenge",
		{"enemy": "the_sun", "frame": "gold", "emblem": "skull", "bg": Color(0.42, 0.30, 0.08)})
	_add("hard_enlightened", "No More Running, No More Mercy", "Beat The Enlightened One on HARD.", "challenge",
		{"enemy": "enlightened_one", "frame": "gold", "emblem": "skull", "bg": Color(0.45, 0.32, 0.12)})
	_add("hard_caves", "Fast and Flawless", "Slide through a cave on HARD without crashing once.", "challenge",
		{"big": "star", "frame": "purple", "bg": Color(0.20, 0.06, 0.14)})
	_add("ext_all", "Deep Explorer", "Beat the final boss of all 5 Boss Extensions.", "story",
		{"big": "crown", "frame": "silver", "bg": Color(0.10, 0.22, 0.30)})

	# ---------------- BADGES / heroes ----------------
	_add("badge_1", "First Badge", "Earn your first Story challenge badge.", "challenge",
		{"big": "badge", "frame": "bronze", "bg": Color(0.30, 0.22, 0.10)})
	_add("badge_25", "Badge Collector", "Earn 25 Story challenge badges.", "challenge",
		{"big": "badge", "frame": "silver", "bg": Color(0.22, 0.24, 0.30)})
	_add("badge_100", "Badge Hoarder", "Earn 100 Story challenge badges.", "challenge",
		{"big": "badge", "frame": "gold", "bg": Color(0.35, 0.26, 0.05)})

	# ---------------- THE ULTIMATE ONE ----------------
	_add(ULTIMATE, "Multi-Multi-Multiversal Level Of Power",
		"Clear EVERY level of Colosseum 5 in SOLO mode with all four challenges: No Powers, No Blocks, No Healing and No G Gauge (can be different runs per challenge).  REWARD: GALAXY skins for the Architect and the Warrior.", "secret",
		{"big": "galaxy", "frame": "galaxy", "bg": Color(0.06, 0.02, 0.16)})


static func _trophy_id(n: int) -> String: return "trophy_%d" % n
static func _pure_id(n: int) -> String: return "pure_%d" % n
static func _solo_id(n: int) -> String: return "solo_%d" % n


static func _short(nm: String) -> String:
	return nm.trim_prefix("The ")


static func _col_bg(c: int) -> Color:
	return [Color(0.40, 0.12, 0.06), Color(0.32, 0.28, 0.10), Color(0.40, 0.20, 0.06), Color(0.14, 0.08, 0.26), Color(0.42, 0.32, 0.10),
		Color(0.55, 0.42, 0.16), Color(0.18, 0.17, 0.20), Color(0.08, 0.12, 0.18)][clampi(c - 1, 0, 7)]


## "Colosseum 3" / "The Enlightened Chase" (the 6th part is NOT a Colosseum).
static func _part(c: int) -> String:
	if c == StoryLevels.CAVES_PART:
		return "The Caves"
	if c == StoryLevels.DEMI_PART:
		return "DemiLand"
	return "The Enlightened Chase" if c == StoryLevels.CHASE_PART else "Colosseum %d" % c


static func _level_bg(n: int) -> Color:
	if n >= StoryLevels.EXT_BASE:
		return Color(0.16, 0.20, 0.24)
	return _col_bg(StoryLevels.colosseum_of(n))


# ============================================================
# SAVE / LOAD
# ============================================================
static func load_data() -> void:
	if _loaded:
		return
	_loaded = true
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	unlocked = cfg.get_value("achievements", "unlocked", {})
	for n in [103, 106, 109, 112, 115]:                  # 2026-11-22: extension bosses moved to 303-315
		for pre in ["trophy_", "pure_"]:
			if unlocked.has(pre + str(n)):
				unlocked[pre + str(n + 200)] = unlocked[pre + str(n)]
				unlocked.erase(pre + str(n))
	galaxy_skin = bool(cfg.get_value("achievements", "galaxy_skin", true))


static func save_data() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("achievements", "unlocked", unlocked)
	cfg.set_value("achievements", "galaxy_skin", galaxy_skin)
	cfg.save(SAVE_PATH)


static func is_unlocked(id: String) -> bool:
	load_data()
	return unlocked.has(id)


static func unlocked_count() -> int:
	load_data()
	var n := 0
	for d in defs():
		if unlocked.has(d["id"]):
			n += 1
	return n


## Unlock + show the toast. Does nothing if it's already unlocked or unknown.
static func unlock(id: String) -> void:
	load_data()
	if unlocked.has(id) or get_def(id).is_empty():
		return
	unlocked[id] = int(Time.get_unix_time_from_system())
	save_data()
	AchievementToast.show_achievement(get_def(id))


static func set_galaxy_skin(on: bool) -> void:
	galaxy_skin = on
	save_data()


## Draw this Architect / Warrior in GALAXY colours? (Multiversal reward, worn by YOUR
## heroes: the human player in Versus, you + your partner in Story Mode.)
static func galaxy_for(f: Fighter) -> bool:
	if not is_unlocked(ULTIMATE) or f == null:
		return false
	if StoryManager.active:                          # Story: picked in the STORY SKINS catalogue
		return f.team == 1 and StoryProgress.story_skin == "galaxy"
	if not galaxy_skin:                              # Versus: the toggle in the ACHIEVEMENTS menu
		return false
	return f is ControlledFighter and (f as ControlledFighter).is_human()


# ============================================================
# VERSUS
# ============================================================
## P1 (you) won a Versus fight. MatchManager calls this.
static func on_versus_win(mine_id: String, opp_id: String, used: Dictionary) -> void:
	if MatchSettings.sandbox or ArenaManager.p1_cpu or opp_id == "" or opp_id == CharacterRoster.DUMMY_ID:
		return
	if NO_ACHIEVEMENTS.has(mine_id):
		return                                          # Playing AS the Alpha Architect: no achievements
	PlayRecords.add("versus_wins")
	unlock("vs_first")
	if not used.get("powers", false):
		unlock("vs_no_powers")
	if not used.get("blocks", false):
		unlock("vs_no_blocks")
	if not used.get("gauge", false):
		unlock("vs_no_gauge")
	unlock("vs_beat_" + opp_id)
	if not used.get("powers", false) and not used.get("blocks", false) and not used.get("gauge", false):
		unlock("vs_pure_" + opp_id)
	unlock("vs_as_" + mine_id)
	var all_chars := true
	for e in CharacterRoster.playable():
		if not NO_ACHIEVEMENTS.has(String(e["id"])) and not is_unlocked("vs_beat_" + String(e["id"])):
			all_chars = false
	if all_chars:
		unlock("vs_all_chars")
	var all_enemies := true
	for e in EnemyManager.entries():
		if not NO_ACHIEVEMENTS.has(String(e["id"])) and not is_unlocked("vs_beat_" + String(e["id"])):
			all_enemies = false
	if all_enemies:
		unlock("vs_all_enemies")


# ============================================================
# STORY
# ============================================================
## Challenges kept in this run (no powers / blocks / healing / gauge).
static func kept_kinds(used: Dictionary) -> Array:
	var out: Array = []
	for k in KINDS:
		if not used.get(KIND_USE[k], false):
			out.append(k)
	return out


## A Story level (or Boss Extension level) was beaten. Gives the BADGES and achievements.
## Returns the badge kinds earned (for the LEVEL CLEAR banner).
static func on_story_clear(n: int, player: Fighter, solo: bool, hero: String) -> Array:
	PlayRecords.add("story_clears")
	var kinds := kept_kinds(player.used if player != null else {})
	var earned := kinds.duplicate()
	if solo:
		earned.append("solo")
	StoryProgress.add_badges(n, earned, solo)
	if StoryDifficulty.is_hard() and String(StoryLevels.get_level(n).get("boss", "")) != "":
		unlock("hard_first")
		if n == 50:
			unlock("hard_sun")
		elif n == StoryLevels.last_of(StoryLevels.CHASE_PART):
			unlock("hard_enlightened")
	for b in BOSSES:
		if int(b[0]) != n:
			continue
		unlock(_trophy_id(n))
		if kinds.size() == KINDS.size():
			unlock(_pure_id(n))
		if solo and n >= C5_FIRST and n <= C5_LAST:
			unlock(_solo_id(n))
	for h in HARD_LEVELS:
		if int(h[0]) == n:
			unlock("hard_%d" % n)
	if n == 32:
		if StoryProgress.shining_choice == "killed":
			unlock("shining_killed")
		elif StoryProgress.shining_choice == "spared":
			unlock("shining_spared")
	if n == StoryManager.DEEP_FAITH_AFTER:
		unlock("deep_faith")                            # Deep Faith Payoff is now active
	if n == StoryLevels.last_of(StoryLevels.CHASE_PART) and (hero == "warrior" or hero == "architect"):
		unlock("chase_" + hero)                         # Caught The Enlightened One
	if n < StoryLevels.EXT_BASE:
		var c := StoryLevels.colosseum_of(n)
		if n == StoryLevels.last_of(c):
			unlock("col_%d" % c)
	_check_meta()
	return earned


## Achievements that depend on ALL the badges / trophies so far.
static func _check_meta() -> void:
	var total := StoryProgress.badge_count()
	if total >= 1:
		unlock("badge_1")
	if total >= 25:
		unlock("badge_25")
	if total >= 100:
		unlock("badge_100")
	for c in range(1, PARTS + 1):
		if c == StoryLevels.DEMI_PART or c == StoryLevels.CAVES_PART:
			continue
		for k in KINDS:
			if _colosseum_has(c, k):
				unlock("col_%d_%s" % [c, k])
	if _colosseum_has(5, "solo"):
		unlock("c5_solo_all")
	var ultimate := true
	for k in KINDS:
		if not _colosseum_has(5, "solo_" + k):
			ultimate = false
	if ultimate:
		unlock(ULTIMATE)
	var ext_done := true
	for b in BOSSES:
		if String(b[3]) == "ext" and not is_unlocked(_trophy_id(int(b[0]))):
			ext_done = false
	if ext_done:
		unlock("ext_all")


## Every (non-optional) level of Colosseum c has badge `kind`.
static func _colosseum_has(c: int, kind: String) -> bool:
	for n in range(StoryLevels.first_of(c), StoryLevels.last_of(c) + 1):
		if StoryLevels.is_optional(n):
			continue
		if not StoryProgress.has_badge(n, kind):
			return false
	return true
