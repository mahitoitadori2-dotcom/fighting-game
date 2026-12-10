class_name StoryManager
extends Node2D
## STORY MODE director. Put ONE in the Story arena scene (instead of ArenaManager).
## Runs the current level (StoryProgress.current_level) from StoryLevels:
##
##   intro (you drop in, level title)
##   -> GROUP BATTLES: each wave of enemies drops in; next wave when all are dead
##   -> (boss level) BOSS INTRO cutscene (letterbox, camera on the boss, title card,
##      FLASKS REFILLED) -> BOSS FIGHT (big HP bar at the top) -> BOSS DEATH cutscene
##   -> LEVEL CLEAR: progress saved, then you FALL into the caves to the next level.
##   You die -> YOU DIED (retry the level / menus).
##
## FLASKS (Story only): FLASKS_PER_LEVEL per level, each heals FLASK_HEAL of max HP.
## R key / controller Back / touch "+" button. Refilled after the boss intro.
## GROUP AI: at most MAX_ATTACKERS enemies attack at the same time (may_attack()).

signal wave_cleared
signal boss_defeated

const FLASKS_PER_LEVEL := 2
const FLASK_HEAL := 0.5
const PARTNER_FLASKS := 1                    # Colosseum 5 CPU partner (refilled with yours)
## DEEP FAITH PAYOFF (Story only): a small buff for the WARRIOR and the ARCHITECT - as you or as the Colosseum 5 partner. More HP, +1 flask, shorter move cooldowns.
## ONLY AFTER MOTHER NATURE: she (level DEEP_FAITH_AFTER) must be beaten, and it only works in the
## main Story levels AFTER her (48+: Colosseum 5's end, The Enlightened Chase, the open world...).
## Never in earlier levels (replays) or the Boss Extensions.
const DEEP_FAITH_AFTER := 47
const DEEP_FAITH_HP_MULT := 1.2
const DEEP_FAITH_EXTRA_FLASKS := 1
const DEEP_FAITH_COOLDOWN_MULT := 0.85
const MAX_ATTACKERS := 2
const ARENA_SCENE := "res://scenes/StoryArena.tscn"
const STORY_MENU := "res://scenes/StoryMenu.tscn"

## Static so enemies / touch controls can ask without a reference.
static var active := false
static var has_walls := false
static var wall_left_x := -100000.0
static var wall_right_x := 100000.0


## The arena's real LEFT / RIGHT limits for enemy attacks: the cave walls in Story Mode, the
## floating island's edges in Versus (Story enemies and bosses can also fight in Versus).
## Enemies use these instead of wall_left_x / wall_right_x directly.
static func arena_left() -> float:
	if has_walls:
		return wall_left_x
	var g := _arena_ground()
	return g.left_edge() if g != null else -100000.0


static func arena_right() -> float:
	if has_walls:
		return wall_right_x
	var g := _arena_ground()
	return g.right_edge() if g != null else 100000.0


static func _arena_ground() -> ArenaGround:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.get_first_node_in_group("arena_ground") as ArenaGround if tree != null else null
## TESTING ONLY: the Warrior is played by its CPU brain and takes 25% damage,
## so a whole Colosseum can run by itself. Never on in normal play.
static var autoplay := false

@export var player_spawn := Vector2(330, 525)

var level_number := 1
var level: Dictionary = {}
var player: ControlledFighter               # Warrior (Colosseums 1-3) or Architect (Colosseum 4); C5: your pick
var hero := "warrior"
## Colosseum 5: the other hero, played by a MEDIUM CPU, fighting beside you (revives when it falls).
var partner: ControlledFighter = null
## THE LAST STRETCH: the Nightmare Lord as a third CPU ally (levels with "nl_ally").
var nl_ally: ControlledFighter = null
var _nl_fell := false                        # The Nightmare Lord went down in this level ("Fellow Traveller")
var flasks := FLASKS_PER_LEVEL
var partner_flasks := PARTNER_FLASKS
var max_flasks := FLASKS_PER_LEVEL           # + DEEP_FAITH_EXTRA_FLASKS for the Warrior / Architect
var max_partner_flasks := PARTNER_FLASKS
## Colosseum 4: "" = no effect, "killed" = The Shining died (Void weaker), "spared" = you
## walked past it or skipped its optional level (Void Massacre stronger). Set on the altar
## level (32) and saved; the "void_mod" levels after it (33, 34) read it back.
var shining_choice := ""
var boss: BaseEnemy
var boss_bar_visible := false
var wave_text := ""

var _alive := 0
var _wave_index := 0
var _center_x := 576.0
var _fog: StoryFog
var _over := false
var _saved_sandbox := false
var _ground_y := 525.0
var _hud: StoryHUD
var _ui: CanvasLayer
var _banner: Label
var _sub: Label
var _bar_top: ColorRect
var _bar_bottom: ColorRect

## BOSS CHECKPOINT: "RETRY FROM BOSS" on the death screen sets this to the level number; the
## reloaded level then skips its waves (and the opening talk) and starts at the boss.
static var boss_retry := 0
var _from_boss := false                     # This run started at the boss (no best time recorded)
var _reached_boss := false                  # The waves are cleared: the boss checkpoint is open
## LEVEL STATS (shown on LEVEL CLEAR): fight time (only while fighting, not paused / in talks),
## damage taken, flasks drunk. Best times are saved (StoryProgress.best_times).
var _rush_rec: ReplayRecorder = null
var stats_time := 0.0
var stats_damage := 0
var stats_flasks := 0
@warning_ignore("unused_private_class_variable")    # (Read + written by the StatsClock inner class)
var _stat_hp := -1


## Counts the level stats (its own node: works in DemiLand too, stops while paused).
class StatsClock extends Node:
	var m: StoryManager
	func _process(delta: float) -> void:
		if m == null or m._over or m.player == null:
			return
		if CombatManager.fight_active:
			m.stats_time += delta
		if m._stat_hp >= 0 and m.player.hp < m._stat_hp:
			m.stats_damage += m._stat_hp - m.player.hp
		m._stat_hp = m.player.hp


## GROUND MESSAGES (Souls): most levels have one glowing message on the floor; DemiLand has one
## near every CamTon. Same place and text every time (seeded by the level).
func _place_messages() -> void:
	if player == null:
		return
	if StoryLevels.is_open_world(level_number):
		var w: Script = StoryLevels.world_of(level_number)
		for i in w.SHRINES.size():
			GroundMessage.place(self, Vector2(float(w.SHRINES[i]["x"]) + 260.0, _ground_y), level_number, i, player)
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = level_number * 7919
	if rng.randf() > 0.75 and not GroundMessage.SPECIAL.has(level_number):
		return                                          # Not every level has one
	var x := player.global_position.x + rng.randf_range(260.0, 620.0)
	if has_walls:
		x = clampf(x, wall_left_x + 140.0, wall_right_x - 140.0)
	GroundMessage.place(self, Vector2(x, _ground_y), level_number, 0, player)


static func time_text(sec: float) -> String:
	return "%d:%02d" % [floori(sec / 60.0), int(sec) % 60]


# ============================================================
# GROUP BATTLE RULE
# ============================================================
## True if this enemy may start an attack now (Versus / Enemy Test: always true).
static func may_attack(e: BaseEnemy) -> bool:
	if not active or e == null or not e.is_inside_tree() or e.team == 1:
		return true                                    # (Allies on your side - the Trainer - always may)
	var busy := 0
	for n in e.get_tree().get_nodes_in_group("fighters"):
		var o := n as BaseEnemy
		if o == null or o == e or o.is_dead or o.team == 1:
			continue
		if o.estate == BaseEnemy.EState.TELEGRAPH or o.estate == BaseEnemy.EState.ATTACK:
			busy += 1
	return busy < max_attackers


## Colosseum 5 (you have a partner): one more enemy may attack at the same time.
static var max_attackers := MAX_ATTACKERS


# ============================================================
# SETUP
# ============================================================
func _ready() -> void:
	active = true
	add_to_group("story_manager")
	StoryProgress.load_progress()
	if StoryLevels.is_ext(StoryProgress.current_level) or Madness.is_madness(StoryProgress.current_level):
		level_number = StoryProgress.current_level          # Boss extension level (BC2...) / MADNESS level (501-520)
	else:
		level_number = clampi(StoryProgress.current_level, 1, StoryLevels.count())
	if BossRush.active:
		level_number = BossRush.current_level()            # BOSS RUSH: the next boss in the run
	level = StoryLevels.get_level(level_number)
	SoundManager.set_madness(Madness.is_madness(level_number))   # MADNESS: dark, deep-fried sound
	SoulsRules.active = bool(level.get("open_world", false)) or SoulsRules.test_force   # Open world: roll + stamina
	if bool(level.get("void_mod", false)):
		# Skipping the optional Shining level counts as leaving it alive
		shining_choice = StoryProgress.shining_choice if StoryProgress.shining_choice != "" else "spared"
	_saved_sandbox = MatchSettings.sandbox
	MatchSettings.sandbox = false                  # Story is always played with normal rules
	OptimizationManager.clear_pools()
	Effects.clear_hitstop()
	CombatManager.fight_active = false
	ArenaCamera.focus = null
	_register_input()
	_setup_arena()
	if NetLink.is_guest():                         # ONLINE GUEST: the map only - the host plays the level
		add_to_group("net_world")
		var ng := NetGuest.new()
		ng.name = "NetGuest"
		add_child(ng)
		if MatchSettings.touch_enabled():
			var tcg := TouchControls.new()
			tcg.name = "TouchControls"
			add_child(tcg)
		SoundManager.play_music(String(level.get("music", StoryLevels.map_of(level_number).get("music", "fight"))))
		return
	_spawn_player()
	max_attackers = MAX_ATTACKERS
	var online := NetLink.is_host() and NetLink.mode == "story" and not BossRush.active
	var seat := NetLink.bot and NetLink.mode == "story"          # (A filled seat: the partner hero, CPU-driven)
	if (StoryLevels.has_partner(level_number) or online or seat) and not BossRush.active:
		_spawn_partner()
		max_attackers = MAX_ATTACKERS + 1
		if online:
			partner.ctl = NetLink.net_input                 # ONLINE: the guest plays the other hero
	if bool(level.get("trainer_ally", false)) and not BossRush.active:          # Level 80: the Trainer fights with you
		_spawn_trainer_ally()
		max_attackers += 1
	if bool(level.get("nl_ally", false)) and not BossRush.active:              # THE LAST STRETCH: the Nightmare Lord walks with you
		_spawn_nl_ally()
		max_attackers += 1
	_place_messages()
	if bool(level.get("folk", false)):                                          # THE LAST STRETCH: people + animals along the road
		var fl := wall_left_x + 60.0 if has_walls else _center_x - 800.0
		var fr := wall_right_x - 60.0 if has_walls else _center_x + 800.0
		RoadFolk.spawn(self, fl, fr, _ground_y, level_number)
	if Madness.is_madness(level_number):
		MadnessFX.install_level(self)                    # Grey world, blood red, grain, whispers
	_hud = StoryHUD.new()
	_hud.manager = self
	add_child(_hud)
	if MatchSettings.touch_enabled():
		var tc := TouchControls.new()
		tc.name = "TouchControls"
		add_child(tc)
	if MatchSettings.fps_counter_active():            # SETTINGS > FPS Counter
		var fps := FpsCounter.new()
		fps.name = "FpsCounter"
		add_child(fps)
	_build_ui()
	if boss_retry == level_number and String(level.get("boss", "")) != "":
		_from_boss = true                          # RETRY FROM BOSS: straight to the boss
	boss_retry = 0
	if BossRush.active:
		_from_boss = true                          # Boss Rush: straight to the boss
	var clock := StatsClock.new()
	clock.m = self
	add_child(clock)
	if BossRush.active:
		_rush_rec = ReplayRecorder.new()                # This fight, for the ghost of a new best run
		add_child(_rush_rec)
		_rush_rec.track(player, hero)
		GhostRunner.spawn_for(self, hero, BossRush.index, BossRush.order, BossRush.ghost_key())
	SoundManager.play_music(String(level.get("music", StoryLevels.map_of(level_number).get("music", "fight"))))   # Fits the area
	if autoplay:
		print("STORY autoplay: level %d start" % level_number)
	if online:                                         # ONLINE: stream this level to the guest
		add_to_group("net_world")
		var nh := NetHost.new()
		nh.name = "NetHost"
		nh.start_msg = {"k": "start", "kind": "story", "scene": get_tree().current_scene.scene_file_path if get_tree().current_scene else ARENA_SCENE,
			"level": level_number, "end_text": "THE HOST IS ON THE STORY BOARD"}
		add_child(nh)
	_run.call_deferred()


func _exit_tree() -> void:
	SoundManager.set_madness(false)
	active = false
	SoulsRules.active = false
	has_walls = false
	wall_left_x = -100000.0                        # Never carry this level's walls into Versus
	wall_right_x = 100000.0
	max_attackers = MAX_ATTACKERS
	Companion.leader = null
	NightmareMonstrosity.clear_waiting()          # Golems that never got their turn
	MatchSettings.sandbox = _saved_sandbox
	ArenaCamera.focus = null
	Engine.time_scale = 1.0


func _register_input() -> void:
	if not InputMap.has_action("use_flask"):
		InputMap.add_action("use_flask")
		var k := InputEventKey.new()
		k.physical_keycode = KEY_R
		InputMap.action_add_event("use_flask", k)
		var b := InputEventJoypadButton.new()
		b.button_index = JOY_BUTTON_BACK
		b.device = -1
		InputMap.action_add_event("use_flask", b)


## Applies this level's MAP (StoryLevels.MAPS): backdrop, floor, wall style, arena width.
func _setup_arena() -> void:
	_apply_map(StoryLevels.map_of(level_number))


func _apply_map(map: Dictionary) -> void:
	NetHost.event({"k": "map", "m": map})            # ONLINE: the guest switches its map too (and builds it itself)
	NetHost.mute = true
	(func() -> void: NetHost.mute = false).call_deferred()
	var bg := get_parent().get_node_or_null("Background") as HellBackground
	if bg != null:
		bg.theme = map.get("bg", "surface")
	var ground := get_tree().get_first_node_in_group("arena_ground") as ArenaGround
	var center_x := 576.0
	if ground != null:
		_ground_y = ground.global_position.y
		center_x = ground.global_position.x
		ground.ground_theme = int(map.get("ground", 2))
		ground.solid = bool(map.get("solid", false))     # Caves / sewers: no floating island
		if String(map.get("bg", "")) == "madness":
			ground.modulate = Color(0.62, 0.16, 0.14)        # MADNESS: blood-red rock
	_center_x = center_x
	# Sewers: drifting green fog in front of the floor
	if bool(map.get("fog", false)):
		if _fog == null:
			_fog = StoryFog.new()
			add_child(_fog)
		_fog.global_position = Vector2(center_x, _ground_y)
		_fog.half_width = float(map.get("half_width", 850.0))
	elif _fog != null:
		_fog.queue_free()
		_fog = null
	var wl := get_parent().get_node_or_null("WallLeft") as CaveWall
	var wr := get_parent().get_node_or_null("WallRight") as CaveWall
	has_walls = wl != null and wr != null
	if has_walls:
		var hw: float = map.get("half_width", 850.0)
		wl.global_position.x = center_x - hw                # Tighter maps just move the walls in
		wr.global_position.x = center_x + hw
		wl.style = map.get("walls", "lava")
		wr.style = wl.style
		wall_left_x = wl.inner_x()
		wall_right_x = wr.inner_x()
		player_spawn.x = clampf(player_spawn.x, wall_left_x + 120.0, wall_right_x - 120.0)
	# IMPORTANT maps (boss arenas): a 3D background behind the 2D fight (Backdrop3D)
	Backdrop3D.apply(get_parent(), String(map.get("bg", "")), center_x)
	# THE TRUE HUNT: one-way rock LEDGES above the floor (removed again on the next map)
	for old in get_tree().get_nodes_in_group("story_platform"):
		old.queue_free()
	for pl: Array in map.get("platforms", []):
		StoryPlatform.build(self, Vector2(center_x + float(pl[0]), _ground_y - float(pl[1])), float(pl[2]), Color(0.30, 0.16, 0.12))


func _spawn_player() -> void:
	hero = BossRush.hero if BossRush.active else StoryLevels.hero_of(level_number)
	if hero == "architect":
		player = Player.new()                    # The Mighty Architect: own moves, look, animations
		player.name = "P1_Architect"
	elif hero == "warrior":
		player = Warrior.new()
		player.name = "P1_Warrior"
	else:
		# MADNESS: any roster fighter (not APHA) with its own Versus kit
		var e := CharacterRoster.get_entry(hero)
		var fs: Script = e.get("fighter", Warrior)
		player = fs.new() as ControlledFighter
		if player == null:
			player = Warrior.new()
			hero = "warrior"
		player.name = "P1_%s" % String(e.get("short", hero)).replace(" ", "")
	player.position = player_spawn
	player.spawn_position = player_spawn
	player.slot = 1
	player.team = 1
	player.default_facing = 1
	player.facing = 1
	player.respawn_enabled = false               # Story: death = retry the level
	if autoplay:
		match hero:
			"architect":
				player.ctl = ArchitectAI.new()
			"warrior":
				player.ctl = WarriorAI.new()
			_:
				var ai: Script = CharacterRoster.get_entry(hero).get("ai", WarriorAI)
				player.ctl = ai.new()
	else:
		player.ctl = FighterInput.new()
	add_child(player)
	_story_buff(player)
	if _deep_faith(player):
		max_flasks = FLASKS_PER_LEVEL + DEEP_FAITH_EXTRA_FLASKS
		flasks = max_flasks
	if hero == "architect":
		# Story only (own data copy, Versus unchanged): the punch box reaches head to toes,
		# like the Warrior's sword, so it also hits short enemies (Black Crawlings...).
		player.data.punch_offset = Vector2(44, -58)
		player.data.punch_size = Vector2(70, 114)
	if autoplay:
		player.damage_taken_mult = 0.25
	if BossRush.active:
		# One stock of flasks for the whole run; HP carried over from the last boss
		max_flasks = BossRush.RUSH_FLASKS
		flasks = BossRush.flasks
		if BossRush.hp_carry > 0:
			player.hp = mini(BossRush.hp_carry, player.data.max_hp)
			player.health_changed.emit(player.hp, player.data.max_hp)
		BossRush.daily_player(player)                    # DAILY RUN modifier (GLASS CANNON / HALF HEALTH)
	player.died.connect(_on_player_died)


## Colosseum 5: the hero you did NOT pick fights beside you (CPU, hard). It has a G Gauge
## and uses ultimates (its Time Stop never freezes you), carries PARTNER_FLASKS flasks,
## shows no big move names and revives next to you.
func _spawn_partner() -> void:
	var other := "warrior" if hero == "architect" else "architect"
	if other == "architect":
		partner = Player.new()
		partner.name = "Partner_Architect"
		partner.ctl = PartnerArchitectAI.new()
	else:
		partner = Warrior.new()
		partner.name = "Partner_Warrior"
		partner.ctl = PartnerWarriorAI.new()
	partner.position = player_spawn + Vector2(-90, 0)
	partner.spawn_position = partner.position
	partner.slot = 3
	partner.team = 1
	partner.default_facing = 1
	partner.facing = 1
	partner.respawn_enabled = true
	partner.quiet_announce = true
	add_child(partner)
	_story_buff(partner)
	if _deep_faith(partner):
		max_partner_flasks = PARTNER_FLASKS + DEEP_FAITH_EXTRA_FLASKS
		partner_flasks = max_partner_flasks
	partner.data.respawn_delay = Companion.REVIVE_TIME
	if other == "architect":
		partner.data.punch_offset = Vector2(44, -58)     # Same Story reach as when you play him
		partner.data.punch_size = Vector2(70, 114)
	partner.died.connect(_on_partner_died)
	partner.respawned.connect(_on_partner_revived)
	Companion.leader = player


## Level 80 (THE STORM ATTACKS): THE TRAINER fights on your side (a CPU ally, TrainerAlly.gd).
func _spawn_trainer_ally() -> void:
	var ally := TrainerAlly.new()
	ally.name = "TrainerAlly"
	ally.slot = 3
	ally.team = 1
	ally.default_facing = 1
	ally.facing = 1
	ally.position = player_spawn + Vector2(-180, -10)
	ally.spawn_position = ally.position
	add_child(ally)


## THE LAST STRETCH (levels with "nl_ally"): THE NIGHTMARE LORD fights beside you and your partner -
## his Versus kit (FireLord) with a partner brain (PartnerFireLordAI); he revives like the partner.
func _spawn_nl_ally() -> void:
	nl_ally = FireLord.new()
	nl_ally.name = "Ally_NightmareLord"
	nl_ally.ctl = PartnerFireLordAI.new()
	nl_ally.position = player_spawn + Vector2(-180, 0)
	nl_ally.spawn_position = nl_ally.position
	nl_ally.slot = 3
	nl_ally.team = 1
	nl_ally.default_facing = 1
	nl_ally.facing = 1
	nl_ally.respawn_enabled = true
	nl_ally.quiet_announce = true
	add_child(nl_ally)
	StoryBuff.apply(nl_ally)
	nl_ally.data.respawn_delay = Companion.REVIVE_TIME
	nl_ally.died.connect(func() -> void: _nl_fell = true)


## Story Mode buff for the heroes (WarriorData / ArchitectData.apply_story_buff). Each
## fighter has its own data copy, so Versus keeps the normal numbers.
func _story_buff(f: Fighter) -> void:
	if f != null and f.data != null and f.data.has_method("apply_story_buff"):
		f.data.call("apply_story_buff")
		if f.hp > f.data.max_hp:                     # Spawned with the Versus HP (120): back to Story's
			f.hp = f.data.max_hp
			f.health_changed.emit(f.hp, f.data.max_hp)
	StoryBuff.apply(f)                              # + the small HIDDEN buff every Story character gets


## Deep Faith Payoff is earned by beating Mother Nature.
static func deep_faith_unlocked() -> bool:
	return StoryProgress.level_cleared(DEEP_FAITH_AFTER)


## Deep Faith Payoff works in THIS level: Mother Nature beaten AND a main Story level after her.
static func deep_faith_in(n: int) -> bool:
	return deep_faith_unlocked() and n > DEEP_FAITH_AFTER and not StoryLevels.is_ext(n)


## DEEP FAITH PAYOFF: Warrior / Architect only (own data copy, Versus unchanged).
## More max HP (starts full) and every move cooldown shorter. Returns true if it applied.
func _deep_faith(f: Fighter) -> bool:
	if not deep_faith_in(level_number) or f == null or f.data == null:
		return false
	if not (f.data is WarriorData or f.data is ArchitectData):
		return false
	f.data.max_hp = roundi(float(f.data.max_hp) * DEEP_FAITH_HP_MULT)
	f.hp = f.data.max_hp
	for prop in f.data.get_property_list():
		var n := String(prop["name"])
		if n.contains("cooldown") and not n.ends_with("_mult") and int(prop["type"]) == TYPE_FLOAT:
			f.data.set(n, float(f.data.get(n)) * DEEP_FAITH_COOLDOWN_MULT)
	return true


func _on_partner_died() -> void:
	if partner != null and not _over:
		Effects.popup(partner, partner.global_position + Vector2(0, -160), "%s IS DOWN  -  BACK IN %d s" % [partner.data.character_name.to_upper(), int(Companion.REVIVE_TIME)], Color(1.0, 0.6, 0.5), 20)


func _on_partner_revived() -> void:
	if partner != null:
		Effects.popup(partner, partner.global_position + Vector2(0, -170), "BACK IN THE FIGHT!", Color(0.6, 1.0, 0.6), 20)
		Effects.gold_burst(partner, partner.global_position + Vector2(0, -60), 70.0)


## Put you (and the partner next to you) on the floor at x (map changes, boss arenas).
func _place_party(x: float) -> void:
	player.global_position = Vector2(x, _ground_y)
	player.velocity = Vector2.ZERO
	player.facing = 1
	if partner != null and is_instance_valid(partner) and not partner.is_dead:
		partner.global_position = Vector2(x - 90.0, _ground_y)
		partner.velocity = Vector2.ZERO
		partner.facing = 1
	if nl_ally != null and is_instance_valid(nl_ally) and not nl_ally.is_dead:
		nl_ally.global_position = Vector2(x - 180.0, _ground_y)
		nl_ally.velocity = Vector2.ZERO
		nl_ally.facing = 1


# ============================================================
# LEVEL FLOW
# ============================================================
func _run() -> void:
	await _intro()
	if bool(level.get("altar", false)) and not BossRush.active:
		await _altar_stage()                       # Colosseum 4: the optional Shining
		if _over:
			return
		StoryProgress.set_shining_choice(shining_choice)
		var sm := String(level.get("stage_map", ""))
		if sm != "":
			await _switch_map(sm, String(level.get("stage_title", "")), String(level.get("stage_sub", "")), Color(0.75, 0.6, 1.0))
	if bool(level.get("bombard", false)) and not _from_boss:
		await _enl_bombard(false)                  # The Enlightened Chase: he flies over and throws things
		if _over:
			return
	var waves: Array = (level.get("waves", []) as Array).duplicate(true)
	if _from_boss:
		waves = []                                 # Boss checkpoint: no waves this time
	if bool(level.get("coin_flip", false)) and not bool(level.get("quick_boss", false)) and not _from_boss:
		# Colosseum 5: the coin decides who ELSE joins this level (added to the first wave)
		var extra := _coin_flip()
		if waves.is_empty():
			waves.append(extra)
		else:
			(waves[0] as Array).append_array(extra)
	_waves_now = waves
	if not (level.get("disasters", []) as Array).is_empty() and not BossRush.active:
		_disaster = NatureDisaster.start(self, level["disasters"])     # THE TRUE HUNT: natural disasters
	for i in waves.size():
		_wave_index = i
		await _spawn_wave(waves[i], i, waves.size())
		await wave_cleared
		if _over:
			return
		if i < waves.size() - 1:
			_show_banner("WAVE CLEARED", "", Color(0.6, 1.0, 0.6))
			await _wait(1.3)
			_hide_banner()
	if _disaster != null:
		_disaster.stop()                           # The land calms down when the last wave falls
	if String(level.get("boss", "")) != "":
		_reached_boss = true                       # Dying from here on offers RETRY FROM BOSS
		await _boss_intro()
		await boss_defeated
		if _over:
			return
		if BossRush.active:
			await _rush_next()
			return
		if bool(level.get("finale", false)):
			# The Sun / The Enlightened One: straight to the ending cutscene. Stop the fight first and
			# clear everything still falling / flying, so nothing can hit you after the boss is dead.
			CombatManager.fight_active = false
			_clear_hazards()
			await SoulsBanner.felled(self, true).finished  # The Sun / The Enlightened One
			await _dialogue("after")                       # The Enlightened One: spared
			if String(level.get("cutscene_out", "")) != "":
				await _play_cutscene(String(level["cutscene_out"]))
			if _over:
				return
			await _dialogue("storm")                       # ...the dark cloud: the legend of the Storm
		else:
			await _boss_death_cutscene()
			await _dialogue("after")                       # The First Prime falls: now he is scared
			if String(level.get("acquire", "")) != "" and not _over:
				await AcquireScreen.play(self, String(level["acquire"])).finished   # The Architect acquires a MODE
			if bool(level.get("nl_offer", false)) and not _over:
				await NightmareOffer.play(self)            # THE TRUE HUNT: the Nightmare Lord joins you... or leaves
				if _over:
					return
	elif String(level.get("cutscene_out", "")) != "":
		# Normal level that ends in a cutscene (Colosseum 4: the floor breaks, you fall into the void)
		if bool(level.get("floor_break", false)):
			await _floor_break()
		await _play_cutscene(String(level["cutscene_out"]))
	if bool(level.get("bombard", false)) and not _over:
		await _enl_bombard(true)                   # ...and again as he runs on to the next level
		if _over:
			return
	if bool(level.get("ls_end", false)) and not _over:
		await LastStretch.play(self)               # THE LAST STRETCH: the king, the rescue, the bridge into the Storm
		if _over:
			return
	if bool(level.get("fireside", false)) and not _over and not BossRush.active:
		await BellyFire.play(self)                 # BELLY OF THE MONSTROSITY: Jester + Joker by the fire
		if _over:
			return
	await _level_clear()


## Removes enemy projectiles / falling objects / lasers / boss hazards still in the arena.
func _clear_hazards() -> void:
	for n in get_tree().current_scene.find_children("*", "", true, false):
		if n is EnemyProjectile:
			(n as EnemyProjectile).recycle()
		elif n is EnlightenedFx.Laser or n is BossHazard or n is NatureDisaster.Strike:
			n.queue_free()


## THE ENLIGHTENED CHASE: the Enlightened One flies over the arena throwing explosive barrels
## and holy hand grenades (start and end of every level except the last). Dodge them!
func _enl_bombard(at_end: bool) -> void:
	wave_text = ""
	_show_banner("THE ENLIGHTENED ONE!", "He throws everything he has at you!  Dodge!" if not at_end else "He got away again... and he left you a present!", Color(1.0, 0.85, 0.4))
	SoundManager.play_sfx("holy")
	await _wait(1.0)
	_hide_banner()
	CombatManager.fight_active = true             # You can move (and must dodge)
	var left := wall_left_x if has_walls else player.global_position.x - 700.0
	var right := wall_right_x if has_walls else player.global_position.x + 700.0
	var th := EnlightenedFx.Thrower.new()
	th.target = player
	th.floor_y = _ground_y
	var from_right := randf() < 0.5
	th.from_x = right + 120.0 if from_right else left - 120.0
	th.to_x = left - 160.0 if from_right else right + 160.0
	th.throws = 8 if not at_end else 6
	th.damage = 5
	add_child(th)
	await th.done
	if _over:
		return
	if not at_end:
		_show_banner("HE FLED!", "His guards block the road.", Color(1.0, 0.85, 0.4))
		await _wait(1.0)
		_hide_banner()


func _play_cutscene(kind: String) -> void:
	var cs := StoryCutscene.new()
	cs.kind = kind
	cs.hero_art = StoryLevels.hero_art(hero)
	add_child(cs)
	await cs.finished
	cs.queue_free()


## Fade to another map in the middle of a level (boss arena, the Spider Lair after the altar).
func _switch_map(map_key: String, title: String, sub: String, col: Color) -> void:
	CombatManager.fight_active = false
	ChemicalPool.dry_all()
	await _fade(true)
	_apply_map(StoryLevels.MAPS.get(map_key, {}))
	_place_party(player_spawn.x)
	for n in get_tree().get_nodes_in_group("fighters"):
		var f := n as BaseEnemy
		if f != null and f.is_dead:
			f.visible = false                          # Corpses stay behind
	if title != "":
		_show_banner(title, sub, col)
	await _fade(false)
	await _wait(1.8)
	_hide_banner()
	CombatManager.fight_active = true


## The last Void Escapist breaks the floor under you (Colosseum 4, level 28).
func _floor_break() -> void:
	CombatManager.fight_active = false
	_show_banner("THE FLOOR BREAKS!", "The last Void Escapist tore the ground open...", Color(0.75, 0.55, 1.0))
	SoundManager.play_sfx("rumble")
	SoundManager.play_sfx("stone")
	for i in 4:
		Effects.shake(self, 8.0 + float(i) * 4.0)
		Effects.void_burst(self, player.global_position + Vector2(randf_range(-160.0, 160.0), -10.0), 90.0)
		await _wait(0.35)
	SoundManager.play_sfx("explosion")
	_hide_banner()
	var tw := create_tween()
	tw.tween_property(player, "global_position", player.global_position + Vector2(0, 700), 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished


# ============================================================
# COLOSSEUM 4: THE ALTAR (optional fight against The Shining)
# ============================================================
## TESTING ONLY (autoplay): force the altar choice ("killed" / "spared").
static var test_shining_choice := ""


func _altar_stage() -> void:
	shining_choice = ""
	var right := (wall_right_x if has_walls else player.global_position.x + 900.0)
	var gate := AltarGate.new()
	add_child(gate)
	gate.global_position = Vector2(right - 70.0, _ground_y)
	var shining := _spawn_enemy("shining", Vector2(_center_x + 120.0, _ground_y - 200.0))
	_alive = 0                                     # The Shining is optional: it doesn't block the level
	_show_banner("THE SHINING", "Kill The Shining to weaken the Void?\nOr leave it and face a stronger Void Massacre?", Color(1.0, 0.9, 0.5))
	SoundManager.play_sfx("holy")
	await _wait(3.4)
	_hide_banner()
	wave_text = "KILL IT = weaker Void   |   DARK GATE -> = stronger Massacre"
	while not _over:
		if test_shining_choice == "spared" or (not autoplay and player.global_position.x >= gate.global_position.x - 50.0):
			shining_choice = "spared"
			break
		if shining == null or not is_instance_valid(shining) or shining.is_dead:
			shining_choice = "killed"
			break
		await _wait(0.1)
	wave_text = ""
	if _over:
		return
	if shining_choice == "killed":
		Effects.gold_burst(self, player.global_position + Vector2(0, -80), 160.0)
		SoundManager.play_sfx("ultimate")
		_show_banner("THE SHINING IS GONE", "Its light poured into the Void.  The Void is WEAKER now.", Color(1.0, 0.9, 0.5))
	else:
		if shining != null and is_instance_valid(shining) and not shining.is_dead:
			var tw := create_tween()
			tw.tween_property(shining, "modulate:a", 0.0, 0.8)
			tw.tween_callback(shining.queue_free)
		SoundManager.play_sfx("roar", -4.0)
		_show_banner("YOU LEFT THE SHINING", "Somewhere below, the Void Massacre grows STRONGER...", Color(1.0, 0.35, 0.35))
	await _wait(2.6)
	_hide_banner()
	gate.queue_free()


## STORY BOSS BUFF (2026-11-10, to match the Story-only hero buffs): every level boss gets
## more HP, attacks more often and moves faster - but does NOT hit harder.
const BOSS_HP_MULT := 1.35
const BOSS_CD_MULT := 0.8                    # Cooldowns x0.8 = attacks 25% more often
const BOSS_SPEED_MULT := 1.12
const STANCE_SHARE := 0.18                   # Poise = 18% of the boss's (first form) HP


func buff_boss(e: BaseEnemy) -> void:
	if e == null or e.data == null:
		return
	e.boss_hp_mult = BOSS_HP_MULT * StoryDifficulty.hp()   # (Max HP was already scaled by the difficulty on spawn)
	e.boss_cd_mult = BOSS_CD_MULT
	e.boss_speed_mult = BOSS_SPEED_MULT
	e.data.max_hp = roundi(float(e.data.max_hp) * BOSS_HP_MULT)
	BossRush.daily_boss(e)                               # DAILY RUN modifier (GLASS CANNON / FAST BOSSES)
	e.hp = e.data.max_hp
	e.poise_max = maxf(float(e.data.max_hp) * STANCE_SHARE, 40.0)   # STANCE: ~1/5 of its HP in quick hits breaks it
	e.health_changed.emit(e.hp, e.data.max_hp)
	StoryDifficulty.apply_super_boss(e)                  # Every 50th level: SUPER BOSS (milestone rule)


## Weaken / strengthen void enemies after the altar choice (Colosseum 4 only).
func _apply_void_mod(e: BaseEnemy, id: String) -> void:
	if shining_choice == "" or not (id in ["void_soul", "tentacle", "masker", "void_massacre", "escapist", "crawling"]):
		return
	var mode := "weak" if shining_choice == "killed" else ("strong" if id == "void_massacre" else "")
	if mode == "":
		return                                       # Skipping The Shining only empowers the Massacre
	var hp_mult := 0.7 if mode == "weak" else 1.35
	e.data.max_hp = roundi(float(e.data.max_hp) * hp_mult)
	e.hp = e.data.max_hp
	e.damage_mult = 0.7 if mode == "weak" else 1.25
	if e.has_method("apply_void_mod"):
		e.call("apply_void_mod", mode)              # Speed / aggression (the Massacre)
	e.health_changed.emit(e.hp, e.data.max_hp)


## The dark gate out of the altar: walk into it to leave The Shining alive.
class AltarGate extends Node2D:
	var _t := 0.0

	func _ready() -> void:
		z_index = -1

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _paint_all() -> void:
		var pulse := 0.5 + 0.5 * sin(_t * 3.0)
		_cv.draw_rect(Rect2(-46, -220, 92, 220), Color(0.02, 0.0, 0.05))
		_cv.draw_circle(Vector2(0, -110), 70.0 + 8.0 * pulse, Color(0.5, 0.2, 0.9, 0.15))
		_cv.draw_rect(Rect2(-46, -220, 92, 220), Color(0.55, 0.3, 0.95, 0.6 + 0.4 * pulse), false, 5.0)
		for i in 6:
			var k := fmod(_t * 0.6 + float(i) / 6.0, 1.0)
			_cv.draw_circle(Vector2(sin(float(i) * 2.0) * 28.0, -20.0 - k * 180.0), 3.0 * (1.0 - k), Color(0.8, 0.6, 1.0, 1.0 - k))
		FighterArt.label(_cv, Vector2(0, -236), "LEAVE  ->", 18, Color(0.85, 0.7, 1.0))

	var _cv: Variant                       # This node, or the MeshCanvas recorder (GraphicsSettings.bake_art)
	var _baked: Array = []

	func _draw() -> void:
		if not GraphicsSettings.bake_art():
			_baked = []
			_cv = self
			_paint_all()
			return
		_baked = MeshCanvas.paint(self, func(c: Variant) -> void:
			_cv = c
			_paint_all())
		_cv = self


func _intro() -> void:
	CombatManager.fight_active = false
	if String(level.get("arrive", "drop")) == "stand":
		await _wait(0.4)                               # Already here (rode the elevator up)
		SoundManager.play_sfx("spawn", -6.0)
	else:
		# Drop in from above (the partner lands next to you)
		var land := player.global_position
		player.global_position = land + Vector2(0, -520)
		var tw := create_tween()
		tw.tween_property(player, "global_position", land, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		if partner != null:
			var pland := partner.global_position
			partner.global_position = pland + Vector2(0, -600)
			tw.parallel().tween_property(partner, "global_position", pland, 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		if nl_ally != null:
			var nland := nl_ally.global_position
			nl_ally.global_position = nland + Vector2(0, -660)
			tw.parallel().tween_property(nl_ally, "global_position", nland, 0.72).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await tw.finished
		Effects.shake(self, 9.0)
		Effects.hit_sparks(player, land + Vector2(0, -8), 10, 1.2)
		SoundManager.play_sfx("spawn")
	var intro := "%s\n%s" % [level.get("title", ""), level.get("intro", "")]
	if shining_choice == "killed":
		intro += "\nThe Shining is dead: the Void is WEAKER."
	elif shining_choice == "spared" and String(level.get("boss", "")) == "void_massacre":
		intro += "\nThe Shining lives: the Void Massacre is STRONGER."
	if partner != null:
		intro += "\nYour partner: %s (CPU)" % partner.data.character_name.to_upper()
	if _from_boss:
		intro = "%s\nRETRY FROM THE BOSS" % level.get("title", "")
	if BossRush.active:
		intro = "%s\n%s" % [BossRush.progress_text(), level.get("title", "")]
	if bool(level.get("slide_fight", false)):
		# THE MAGMA RUN, level 70: the slide stopped - a fresh start for the 3 waves
		player.cooldowns.clear()
		flasks = max_flasks
		player.health_changed.emit(player.hp, player.data.max_hp)
		Effects.gold_burst(player, player.global_position + Vector2(0, -80), 120.0)
		SoundManager.play_sfx("heal")
		intro = "THE SLIDE STOPS!  3 WAVES OF THEM.\nCOOLDOWNS RESET  -  FLASKS REFILLED"
	var tag := StoryDifficulty.milestone_tag(level_number)       # Milestone rule: every 10th / 25th / 50th level
	if tag != "" and not BossRush.active:
		intro = "%s\n%s" % [tag, intro]
	_show_banner(StoryLevels.level_label(level_number), intro, Color(1.0, 0.7, 0.3))
	await _wait(1.2 if bool(level.get("quick_boss", false)) or _from_boss else 2.4)
	_hide_banner()
	if not _from_boss:
		await _dialogue("opening")                     # Colosseum openings + the Enlightened Chase
	CombatManager.fight_active = true


## Undertale-style DIALOGUE (StoryDialogue lines, DialogueBox): the game is frozen until it ends.
func _dialogue(kind: String) -> bool:
	if BossRush.active:
		return false                                   # Boss Rush: no talking, just fighting
	var pid := ""
	if partner != null:
		pid = "architect" if hero == "warrior" else "warrior"
	var lines := StoryDialogue.lines_for(level_number, kind, hero, pid)
	if lines.is_empty():
		return false
	for l in [_banner, _sub]:                          # No title banner frozen behind the box
		l.modulate.a = 0.0
	var box := DialogueBox.play(self, lines)
	await box.finished
	return true


func _spawn_wave(group: Array, idx: int, total: int) -> void:
	var ambush := bool(level.get("ambush", false)) and idx == 0
	if ambush:
		# They fall from the ceiling (Colosseum 3: the Burning Throne Room)
		_show_banner("AMBUSH!", "They drop from the ceiling!", Color(1.0, 0.35, 0.2))
		SoundManager.play_sfx("rumble", -4.0)
		Effects.shake(self, 8.0)
	else:
		_show_banner("WAVE %d / %d" % [idx + 1, total] if total > 1 else "FIGHT!", "", Color(1.0, 0.45, 0.3))
	await _wait(0.8)
	_hide_banner()
	_alive = 0
	var lo := (wall_left_x if has_walls else player.global_position.x - 700.0) + 70.0
	var hi := (wall_right_x if has_walls else player.global_position.x + 700.0) - 70.0
	for j in group.size():
		# Spread around the player: mostly in front, every 3rd one behind
		var behind := j % 3 == 2
		var x := player.global_position.x + (-1.0 if behind else 1.0) * (300.0 + float(j) * 85.0)
		if x > hi or x < lo:
			x = player.global_position.x - signf(x - player.global_position.x) * (300.0 + float(j) * 60.0)
		x = clampf(x, lo, hi)
		var drop_h := 680.0 if ambush else 280.0
		_spawn_enemy(String(group[j]), Vector2(x, _ground_y - drop_h - float(j) * 30.0))
	_update_wave_text()


func _spawn_enemy(id: String, pos: Vector2) -> BaseEnemy:
	var e := StoryLevels.make_enemy(id)
	e.slot = 2
	e.team = 2
	e.default_facing = -1 if pos.x > player.global_position.x else 1
	e.facing = e.default_facing
	e.respawn_enabled = false
	e.position = pos
	add_child(e)
	_apply_void_mod(e, id)
	if bool(level.get("soul", false)):                   # THE LAST STRETCH: memories inside the Architect's soul
		e.set_deferred("modulate", HollowArchitect.SOUL_TINT)
	if bool(level.get("possessed", false)):              # Level 80: CORPSES the Storm controls
		e.set_deferred("modulate", Color(0.55, 0.62, 0.95))     # (Deferred: after the enemy's own setup)
		Effects.hit_sparks(e, pos + Vector2(0, -60), 10, 1.2)
	Effects.hit_sparks(e, pos + Vector2(0, -40), 8, 1.0)
	e.died.connect(_on_enemy_died.bind(e))
	_alive += 1
	return e


func _on_enemy_died(_e: BaseEnemy) -> void:
	if _over:
		return
	_alive = maxi(_alive - 1, 0)
	_update_wave_text()
	if _alive == 0:
		await _wait(0.6)                           # Let the last death animation breathe
		wave_cleared.emit()


func _update_wave_text() -> void:
	var waves: Array = _waves_now if not _waves_now.is_empty() else level.get("waves", [])
	wave_text = "WAVE %d / %d     ENEMIES LEFT: %d" % [_wave_index + 1, waves.size(), _alive] if _alive > 0 else ""


var _waves_now: Array = []


## Colosseum 5 coin flip, done silently in the background (nothing is shown):
## HEADS = 2 Ambushers, TAILS = a Devilish Grin and a Pained One, added to the first wave.
var coin_result := ""
## TESTING ONLY: force the coin ("heads" / "tails"). Never set in normal play.
static var test_coin := ""


func _coin_flip() -> Array:
	coin_result = test_coin if test_coin != "" else ("heads" if randf() < 0.5 else "tails")
	if autoplay:
		print("STORY autoplay: coin flip %s" % coin_result)
	return ["ambusher", "ambusher"] if coin_result == "heads" else ["grin", "pained"]


# ============================================================
# BOSS
# ============================================================
func _boss_intro() -> void:
	if bool(level.get("quick_boss", false)):
		await _quick_boss_intro()
		return
	CombatManager.fight_active = false
	wave_text = ""
	ChemicalPool.dry_all()
	_letterbox(true)
	SoundManager.stop_music()
	# The boss has his own arena (Blinded Lord: the LAB): fade out, swap the map, fade in
	var boss_map := String(level.get("boss_map", ""))
	if boss_map != "":
		await _fade(true)
		_apply_map(StoryLevels.MAPS.get(boss_map, {}))
		_place_party(player_spawn.x)
		for n in get_tree().get_nodes_in_group("fighters"):
			var f := n as BaseEnemy
			if f != null and f.is_dead:
				f.visible = false                          # Old corpses stay behind in the caves
		_show_banner(String(level.get("boss_map_title", "")), String(level.get("boss_map_sub", "")), Color(0.6, 1.0, 0.4))
		await _fade(false)
		await _wait(1.6)
		_hide_banner()
	elif String(level.get("boss_map_title", "")) != "":
		# Same arena: just name it while the ground starts to shake
		_show_banner(String(level["boss_map_title"]), String(level.get("boss_map_sub", "")), Color(1.0, 0.55, 0.3))
		SoundManager.play_sfx("rumble")
		Effects.shake(self, 6.0)
		await _wait(2.0)
		_hide_banner()
	var bx := 0.0
	if String(level.get("boss_pos", "right")) == "center":
		bx = _center_x                                   # Giant bosses tower over the middle
	else:
		var hi := (wall_right_x if has_walls else player.global_position.x + 600.0) - 120.0
		bx = clampf(player.global_position.x + 460.0, player.global_position.x + 200.0, hi)
		if bx - player.global_position.x < 200.0:
			bx = player.global_position.x - 460.0         # No room on the right: come from the left
	var land := Vector2(bx, _ground_y)
	var rise := String(level.get("boss_intro", "drop")) == "rise"
	boss = StoryLevels.make_enemy(String(level["boss"]))
	boss.slot = 2
	boss.team = 2
	boss.default_facing = -1 if bx > player.global_position.x else 1
	boss.facing = boss.default_facing
	boss.respawn_enabled = false
	boss.position = land + (Vector2(0, 760) if rise else Vector2(0, -620))
	var z_before := boss.z_index
	if rise:
		boss.z_index = -3                                  # Climbs up from BEHIND the floor
	add_child(boss)
	_apply_void_mod(boss, String(level["boss"]))
	buff_boss(boss)
	boss.died.connect(_on_boss_died)
	_spawn_boss_group()
	if boss.has_signal("transform_started"):
		boss.connect("transform_started", _on_boss_transform)
	if boss.has_signal("finale_started"):
		boss.connect("finale_started", _on_finale)
	var boss_color: Color = level.get("boss_color", Color(0.6, 1.0, 0.3))
	if rise:
		# Camera on the spot it climbs out of (not on the boss far below the floor)
		var mark := Node2D.new()
		add_child(mark)
		mark.global_position = land + Vector2(0, -120)
		ArenaCamera.focus = mark
		ArenaCamera.focus_zoom = 0.72
		ArenaCamera.focus_offset = Vector2(0, -110)
		SoundManager.play_sfx("rumble")
		Effects.shake(self, 8.0)
		await _wait(0.9)
		SoundManager.play_sfx("rumble", -2.0)
		var tw := create_tween()
		tw.tween_property(boss, "global_position", land, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		for i in 4:
			await _wait(0.4)
			Effects.shake(self, 7.0 + float(i) * 2.0)
		if tw.is_running():
			await tw.finished
		if boss.has_method("on_intro_landed"):
			boss.call("on_intro_landed")                   # Architect Chorus: hands GRAB the elevator
		Effects.shake(self, 18.0)
		SoundManager.play_sfx("slam")
		SoundManager.play_sfx("explosion", -4.0)
		mark.queue_free()
		ArenaCamera.focus = boss
		ArenaCamera.focus_zoom = 0.72
	else:
		ArenaCamera.focus = boss
		ArenaCamera.focus_zoom = 1.05
		SoundManager.play_sfx("rumble")                    # The ground shakes before he drops in
		await _wait(0.8)
		SoundManager.play_sfx("whoosh")
		var tw := create_tween()
		tw.tween_property(boss, "global_position", land, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await tw.finished
		Effects.shake(self, 16.0)
		Effects.hit_sparks(boss, land + Vector2(0, -10), 14, 1.6)
		SoundManager.play_sfx("slam")
		SoundManager.play_sfx("explosion", -4.0)
	if rise and boss.z_index == -3 and not boss.has_method("stays_behind_floor"):
		boss.z_index = z_before
	SoundManager.play_music(String(level.get("boss_music", "boss")))
	await _wait(0.3)
	SoundManager.play_sfx("roar")                      # Boss roar
	await _wait(0.2)
	_show_banner(boss.enemy_name.to_upper(), String(level.get("boss_sub", "")), boss_color)
	var line := String(level.get("boss_line", ""))
	var talks := StoryDialogue.BOSS.has(level_number)
	if line != "" and not talks:
		Effects.popup(boss, boss.global_position + Vector2(0, -boss.data.body_size.y - 60.0), line, boss_color.lightened(0.5), 20)
	await _wait(2.6)
	_hide_banner()
	await _dialogue("boss")                            # The boss talks before the fight
	ArenaCamera.focus_offset = Vector2(0, -110)
	# Flasks refill after the boss intro (not in a Boss Rush: one stock for the whole run)
	if not BossRush.active:
		flasks = max_flasks
		partner_flasks = max_partner_flasks
		Effects.popup(player, player.global_position + Vector2(0, -170), "FLASKS REFILLED!", Color(0.5, 1.0, 0.5), 24)
		SoundManager.play_sfx("heal")
	ArenaCamera.focus = null
	_letterbox(false)
	await _wait(0.6)
	boss_bar_visible = true
	SoundManager.play_sfx("count_go")
	Effects.shake(self, 12.0)
	_show_banner("FIGHT!", "", Color(1.0, 0.45, 0.3))
	CombatManager.fight_active = true
	if bool(level.get("sword_power", false)) and player is Warrior:
		(player as Warrior).set_sword_power(1, "YOUR SWORD GROWS!")      # Caeser fight: the blade answers the challenge
	await _wait(0.7)
	_hide_banner()


## THE SUN: no pre-fight. A flash of light, she is there, the fight starts at once.
func _quick_boss_intro() -> void:
	wave_text = ""
	var bx := _center_x if String(level.get("boss_pos", "right")) == "center" else player.global_position.x + 460.0
	boss = StoryLevels.make_enemy(String(level["boss"]))
	boss.slot = 2
	boss.team = 2
	boss.default_facing = -1 if bx > player.global_position.x else 1
	boss.facing = boss.default_facing
	boss.respawn_enabled = false
	boss.position = Vector2(bx, _ground_y)
	add_child(boss)
	buff_boss(boss)
	boss.died.connect(_on_boss_died)
	if boss.has_signal("transform_started"):
		boss.connect("transform_started", _on_boss_transform)
	if boss.has_signal("finale_started"):
		boss.connect("finale_started", _on_finale)
	Effects.gold_burst(self, Vector2(bx, _ground_y - 160.0), 260.0)
	Effects.shake(self, 14.0)
	SoundManager.play_sfx("holy")
	SoundManager.play_sfx("ultimate", -4.0)
	SoundManager.play_music(String(level.get("boss_music", "boss")))
	var talked: bool = await _dialogue("boss")         # The First Prime / The Enlightened One / The Sun talk first
	if not BossRush.active:
		flasks = max_flasks
		partner_flasks = max_partner_flasks
	boss_bar_visible = true
	var col: Color = level.get("boss_color", Color(1, 1, 1))
	_show_banner(boss.enemy_name.to_upper(), String(level.get("boss_sub", "")), col)
	var line := String(level.get("boss_line", ""))
	if line != "" and not talked:
		Effects.popup(boss, boss.global_position + Vector2(0, -boss.data.body_size.y - 60.0), line, col.lightened(0.5), 20)
	CombatManager.fight_active = true
	await _wait(1.4)
	_hide_banner()


## The Consumer hit 0 HP: the bomb + escape finale (SunFinale), then it dies for real.
func _on_finale() -> void:
	if _over or boss == null or not is_instance_valid(boss):
		return
	boss_bar_visible = false
	var fin := SunFinale.new()
	fin.manager = self
	fin.boss = boss as TheSun
	add_child(fin)
	await fin.done
	if _over or boss == null or not is_instance_valid(boss):
		return
	boss.visible = false
	boss.die()


func _on_boss_died() -> void:
	if _over:
		return
	for m in boss_group:                                # Group boss (Void Horrids): ALL must die
		if m != null and is_instance_valid(m) and not (m as BaseEnemy).is_dead:
			return
	if String(level.get("boss", "")) == "head_guard" and HeadGuard.spawned < HeadGuard.TOTAL:
		return                                          # More Head Guards are still coming through the ceiling
	boss_bar_visible = false
	if StoryDifficulty.milestone(level_number) == 3 and not autoplay:
		Achievements.unlock("super_boss")                # Milestone rule: a SUPER BOSS (every 50th level) is down
	boss_defeated.emit()


## GROUP BOSS (boss extension VM4: three Void Horrids): a boss with spawn_group() brings its
## siblings. Each gets the Story boss buff and its own HP bar; the level ends when all are dead.
var boss_group: Array = []
## THE TRUE HUNT's natural disasters (NatureDisaster), null in every other level.
var _disaster: NatureDisaster = null


## A boss that SPLITS (the Nightmare Monstrosity): a new piece joins the boss group the moment it is
## born, so the level only ends with the very last one. The big HP bar goes away (the HUD counter
## "... LEFT" takes over); the last piece to die is the one the death cutscene looks at.
func add_boss_member(e: BaseEnemy) -> void:
	if boss_group.is_empty() and boss != null:
		boss_group.append(boss)
	boss_group.append(e)
	boss_bar_visible = false
	e.died.connect(func() -> void:
		if _over:
			return
		boss = e
		_on_boss_died())


func _spawn_boss_group() -> void:
	boss_group.clear()
	if boss == null or not boss.has_method("spawn_group"):
		return
	boss_group.append(boss)
	for m in boss.call("spawn_group"):
		var e := m as BaseEnemy
		if e == null:
			continue
		buff_boss(e)
		e.died.connect(_on_boss_died)
		boss_group.append(e)


## Phase 1 of a two-form boss hit 0 HP (Blasphemy Caeser): TRANSFORM cutscene, then phase 2.
func _on_boss_transform() -> void:
	if _over or boss == null or not is_instance_valid(boss):
		return
	CombatManager.fight_active = false
	boss_bar_visible = false
	ChemicalPool.dry_all()
	_letterbox(true)
	ArenaCamera.focus = boss
	ArenaCamera.focus_zoom = 0.85
	Engine.time_scale = 0.4                         # The killing blow in slow motion
	SoundManager.play_sfx("roar", 0.0, 0.0)
	await _wait(0.35)
	Engine.time_scale = 1.0
	SoundManager.stop_music()
	var film := "tf_" + String(level.get("boss", ""))
	if StoryCutscene.has_video(film):
		await _play_cutscene(film)                     # A MAJOR PHASE CHANGE: the boss's animated film
		if _over:
			return
	else:
		SoundManager.play_sfx("rumble")
		var tb = boss.get("transform_banner")
		_show_banner(String(tb) if tb != null else "THE SERPENT SHEDS ITS SKIN", "", Color(1.0, 0.55, 0.25))
		for i in 5:
			Effects.shake(self, 6.0 + float(i) * 3.0)
			Effects.explosion(boss, boss.global_position + Vector2(randf_range(-90.0, 90.0), randf_range(-200.0, -40.0)), 70.0, true, true)
			await _wait(0.35)
		_hide_banner()
	SoundManager.play_sfx("ultimate")
	SoundManager.play_sfx("explosion")
	Effects.shake(self, 20.0)
	Effects.explosion(boss, boss.global_position + Vector2(0, -120), 220.0, true, true)
	if boss.has_method("finish_transform"):
		boss.call("finish_transform")
	await _wait(0.5)
	var fm = boss.get("form_music")                     # Colosseum 5: some forms have their own theme
	SoundManager.play_music(String(fm) if fm != null and String(fm) != "" else String(level.get("boss_music", "boss")))
	SoundManager.play_sfx("roar")
	_show_banner(boss.enemy_name.to_upper(), String(boss.get("phase2_subtitle")) if boss.get("phase2_subtitle") != null else "PHASE 2", Color(1.0, 0.45, 0.2))
	var line = boss.get("phase2_line")
	if line != null and String(line) != "":
		Effects.popup(boss, boss.global_position + Vector2(0, -boss.data.body_size.y - 60.0), String(line), Color(1.0, 0.8, 0.6), 20)
	await _wait(2.6)
	_hide_banner()
	if _over:
		return
	ArenaCamera.focus = null
	_letterbox(false)
	await _wait(0.5)
	boss_bar_visible = true
	SoundManager.play_sfx("count_go")
	Effects.shake(self, 12.0)
	_show_banner("FIGHT!", "", Color(1.0, 0.45, 0.3))
	CombatManager.fight_active = true
	if bool(level.get("sword_power", false)) and player is Warrior:
		(player as Warrior).set_sword_power(2, "YOUR SWORD AWAKENS!")    # Phase 2: even bigger and stronger
	await _wait(0.7)
	_hide_banner()


func _boss_death_cutscene() -> void:
	ChemicalPool.dry_all()
	_letterbox(true)
	var style := String(level.get("boss_death", "explode"))
	ArenaCamera.focus = boss
	ArenaCamera.focus_zoom = 1.2 if style == "explode" else 0.8
	await _wait(0.15)
	Engine.time_scale = 0.35                       # Slow motion
	SoundManager.play_sfx("roar", 0.0, 0.0)        # Death cry
	SoundManager.play_sfx("rumble")
	Effects.explosion(boss, boss.global_position + Vector2(0, -90), 150.0)
	Effects.shake(self, 14.0)
	await _wait(0.5)                               # ~1.4 s real time
	Engine.time_scale = 1.0
	CombatManager.fight_active = false
	SoundManager.stop_music()
	if style == "fall" or style == "sink":
		# The body stays (no K.O. animation): it lets go and FALLS away / SINKS into the magma
		var mark := Node2D.new()
		add_child(mark)
		mark.global_position = boss.global_position + Vector2(0, -120)
		ArenaCamera.focus = mark                      # Camera stays put while the body drops away
		boss.visuals.visible = true
		if boss.has_method("on_death_cutscene"):
			boss.call("on_death_cutscene")
		boss.z_index = -3                             # Behind the floor
		var drop := 1100.0 if style == "fall" else 760.0
		var tw := create_tween()
		tw.tween_property(boss, "global_position", boss.global_position + Vector2(0, drop), 2.6 if style == "fall" else 3.0) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		for i in 6:
			Effects.explosion(boss, mark.global_position + Vector2(randf_range(-160.0, 160.0), randf_range(-80.0, 120.0)), 80.0, style == "sink", style == "sink")
			Effects.shake(self, 8.0)
			SoundManager.play_sfx("explosion" if i % 2 == 0 else "stone", -5.0)
			await _wait(0.42)
		if tw.is_running():
			await tw.finished
		boss.visuals.visible = false
		mark.queue_free()
		SoundManager.play_sfx("rumble", -4.0)
	# Souls: "GREAT ENEMY FELLED" (mini-bosses: "ENEMY FELLED"), the old title line under it
	var title := String(level.get("boss_death_title", "%s HAS FALLEN" % boss.enemy_name.to_upper()))
	var is_mini := String(level.get("boss_sub", "")).begins_with("Mini-Boss")
	await SoulsBanner.felled(self, not is_mini, title.capitalize()).finished
	var after := String(level.get("boss_death_sub", ""))
	if after != "":
		_show_banner("", after, Color(1.0, 0.85, 0.3))
		await _wait(1.6)
		_hide_banner()
	ArenaCamera.focus = null
	_letterbox(false)
	# Full-screen ending cutscene (Blasphemy Caeser: climbing the serpent's corpse to the shrine)
	var out := String(level.get("cutscene_out", ""))
	if out != "":
		await _play_cutscene(out)


# ============================================================
# LEVEL END
# ============================================================
func _level_clear() -> void:
	CombatManager.fight_active = false
	wave_text = ""
	if Madness.is_madness(level_number):
		# MADNESS: its own progress, then back to the Madness board
		Madness.complete(level_number)
		var last := Madness.local(level_number) == Madness.COUNT
		_show_banner("%s CLEAR!" % Madness.label(level_number), _stats_text() + ("\nTHE XX0XN IS DOWN.  ASSASSIN SKIN UNLOCKED (Story board > SKINS)" if last else "\nProgress saved"), Madness.RED_HI)
		SoundManager.play_sfx("ultimate")
		if autoplay:
			print("STORY autoplay: %s CLEAR (player hp %d)" % [Madness.label(level_number), player.hp])
		await _wait(3.0)
		_hide_banner()
		get_tree().change_scene_to_file(Madness.BOARD_SCENE)
		return
	if bool(level.get("slide_fight", false)):
		# THE MAGMA RUN, level 70: the waves are beaten - back to the slide for the last run
		_show_banner("THE WAVES ARE BEATEN!", "More are coming.  SLIDE!", Color(1.0, 0.6, 0.3))
		SoundManager.play_sfx("ultimate")
		if autoplay:
			print("STORY autoplay: level %d waves beaten -> slide" % level_number)
		await _wait(2.4)
		_hide_banner()
		CaveSlide.resume_after_fight = level_number
		get_tree().change_scene_to_file("res://scenes/CaveSlide.tscn")
		return
	# ACHIEVEMENTS + challenge BADGES (no powers / blocks / healing / G Gauge, Colosseum 5 solo)
	var badges := Achievements.on_story_clear(level_number, player, StoryLevels.is_solo(level_number), hero)
	var badge_text := ""
	if not badges.is_empty():
		var names: Array = []
		for k in badges:
			names.append(Achievements.KIND_NAMES.get(k, String(k)))
		badge_text = "    |    BADGES: " + ", ".join(names)
	if _disaster != null and _disaster.player_hits == 0 and not autoplay:
		Achievements.unlock("disaster_dodger")          # THE TRUE HUNT: not one disaster touched you
	if level_number == LevelsMechanists.FIRST + 8 and not autoplay:
		Achievements.unlock("mech_thirty")              # THE MECHANISTS: about 30 inmates down over levels 165-167
	if nl_ally != null and not _nl_fell and not autoplay:
		Achievements.unlock("ls_nl_unhurt")             # THE LAST STRETCH: the Nightmare Lord never went down
	var lore_name := StoryLore.collect(String(level.get("boss", "")))
	if lore_name != "":
		badge_text += "\nITEM FOUND: %s  (read it in the CODEX on the board)" % lore_name
	if level_number == DEEP_FAITH_AFTER:
		badge_text += "\nDEEP FAITH PAYOFF UNLOCKED!  Warrior + Architect: +20% HP, +1 flask, shorter cooldowns"
	if autoplay:
		print("STORY autoplay: badges %s, used %s" % [str(badges), str(player.used)])
	if StoryLevels.is_ext(level_number):
		# BOSS EXTENSION level: saved, then back to the board with the extension menu open
		StoryProgress.complete_ext(level_number)
		if autoplay:
			print("STORY autoplay: %s CLEAR (player hp %d)" % [StoryLevels.ext_code(level_number), player.hp])
		var last := StoryLevels.ext_index(level_number) == 2
		_show_banner("%s CLEAR!" % StoryLevels.ext_code(level_number), _stats_text() + "\n" + ("Extension complete!  Progress saved" if last else "Progress saved") + badge_text, Color(0.6, 1.0, 0.6))
		SoundManager.play_sfx("ultimate")
		await _wait(3.0)
		_hide_banner()
		StoryBoard.ext_return = StoryLevels.ext_of(level_number)
		StoryProgress.current_level = int(StoryLevels.EXTENSIONS[StoryBoard.ext_return]["parent"])
		get_tree().change_scene_to_file(STORY_MENU)
		return
	StoryProgress.complete_level(level_number)     # SAVED here
	if not autoplay:
		Daily.progress("story_clear")                   # DAILY challenges
		if flasks >= max_flasks:
			Daily.progress("no_flask")
	if autoplay:
		print("STORY autoplay: level %d CLEAR (player hp %d, flasks %d)" % [level_number, player.hp, flasks])
	_show_banner("LEVEL CLEAR!", _stats_text() + "\nProgress saved" + badge_text, Color(0.6, 1.0, 0.6))
	SoundManager.play_sfx("ultimate")
	await _wait(3.0)
	_hide_banner()
	# Back to the BOARD: the pawn hops forward to the next space, then (from the board)
	# you fall into the caves to the next level. After the boss: Colosseum complete.
	StoryBoard.advance_from = level_number
	if level_number < StoryProgress.AVAILABLE_LEVELS:
		StoryProgress.current_level = level_number + 1
	get_tree().change_scene_to_file(STORY_MENU)


## "TIME 1:23   DAMAGE TAKEN 54   FLASKS 1   NEW BEST TIME!" (best time saved; not after a boss retry).
func _stats_text() -> String:
	var t := "TIME %s     DAMAGE TAKEN %d     FLASKS %d" % [time_text(stats_time), stats_damage, stats_flasks]
	if not autoplay:
		if _from_boss:
			Achievements.unlock("second_wind")
		elif stats_time < 30.0 and stats_flasks == 0 and not (level.get("waves", []) as Array).is_empty():
			Achievements.unlock("speed_clear")
	if _from_boss:
		return t + "     (from the boss checkpoint)"
	var old := StoryProgress.best_time(level_number)
	if StoryProgress.record_time(level_number, stats_time):
		t += "     NEW BEST TIME!" if old > 0.0 else ""
	else:
		t += "     BEST %s" % time_text(old)
	return t


func _on_player_died() -> void:
	if _over:
		return
	_over = true
	boss_bar_visible = false
	if BossRush.active:
		await _rush_over()
		return
	if autoplay:
		print("STORY autoplay: player DIED on level %d" % level_number)
	await _wait(1.0)
	CombatManager.fight_active = false
	Engine.time_scale = 1.0
	await SoulsBanner.died(self).finished                # The Souls "YOU DIED"
	var panel := _panel()
	panel.add_child(UiStyle.label("%s: %s" % [StoryLevels.level_label(level_number).capitalize(), level.get("title", "")], 22, UiStyle.TEXT_DIM, 8))
	if _reached_boss and not (level.get("waves", []) as Array).is_empty():
		# BOSS CHECKPOINT: the waves were cleared, so you may start again right at the boss
		var lv := level_number
		_panel_button(panel, "RETRY FROM BOSS", func() -> void:
			StoryManager.boss_retry = lv
			LoadingScreen.goto(get_tree(), ARENA_SCENE, StoryLevels.level_label(level_number), "TRY AGAIN"))
	_panel_button(panel, "RETRY LEVEL", func() -> void: LoadingScreen.goto(get_tree(), ARENA_SCENE, StoryLevels.level_label(level_number), "TRY AGAIN"))
	_panel_button(panel, "MADNESS BOARD" if Madness.is_madness(level_number) else "STORY MENU", func() -> void:
		get_tree().change_scene_to_file(Madness.BOARD_SCENE if Madness.is_madness(level_number) else STORY_MENU))
	_panel_button(panel, "MAIN MENU", func() -> void: get_tree().change_scene_to_file(CharacterRoster.MAIN_MENU))


# ============================================================
# BOSS RUSH
# ============================================================
## A boss is down: on to the next one (HP carried + a breather), or the run is complete.
func _rush_next() -> void:
	CombatManager.fight_active = false
	_clear_hazards()
	if _rush_rec != null:
		_rush_rec.stop()
		BossRush.run_tracks.append(_rush_rec.frames)
		BossRush.run_hz = 1.0 / _rush_rec._step
	var nxt := BossRush.boss_beaten(stats_time, player.hp, player.data.max_hp, flasks, stats_damage)
	if nxt == 0:
		_show_banner("BOSS RUSH COMPLETE!", "%d BOSSES     TIME %s" % [BossRush.order.size(), time_text(BossRush.total_time)], Color(1.0, 0.85, 0.35))
		SoundManager.play_sfx("ultimate")
		await _wait(3.2)
		get_tree().change_scene_to_file(BossRush.MENU_SCENE)
		return
	_show_banner("BOSS DOWN!  %d / %d" % [BossRush.index, BossRush.order.size()], "TIME %s     FLASKS %d\nCatch your breath  (+%d%% HP)" % [time_text(BossRush.total_time), flasks, int(BossRush.BREATHER_HEAL * 100.0)], Color(0.6, 1.0, 0.6))
	SoundManager.play_sfx("ultimate")
	await _wait(2.4)
	LoadingScreen.goto(get_tree(), ARENA_SCENE, StoryLevels.level_label(level_number), "TRY AGAIN")


## You died in a Boss Rush: the run ends here.
func _rush_over() -> void:
	BossRush.player_died(stats_time, stats_damage)
	await _wait(1.0)
	CombatManager.fight_active = false
	Engine.time_scale = 1.0
	await SoulsBanner.died(self).finished
	var r := BossRush.last_result
	var panel := _panel()
	panel.add_child(UiStyle.label("BOSS RUSH OVER", 30, Color(1.0, 0.55, 0.45), 8))
	panel.add_child(UiStyle.label("Bosses beaten: %d / %d     Time: %s" % [int(r["beaten"]), int(r["total"]), time_text(float(r["time"]))], 20, UiStyle.TEXT_DIM, 6))
	var h := BossRush.hero
	_panel_button(panel, "TRY AGAIN", func() -> void:
		if BossRush.start(h):
			LoadingScreen.goto(get_tree(), ARENA_SCENE, StoryLevels.level_label(level_number), "TRY AGAIN"))
	_panel_button(panel, "BOSS RUSH MENU", func() -> void: get_tree().change_scene_to_file(BossRush.MENU_SCENE))
	_panel_button(panel, "MAIN MENU", func() -> void: get_tree().change_scene_to_file(CharacterRoster.MAIN_MENU))


# ============================================================
# FLASKS
# ============================================================
func _process(_delta: float) -> void:
	# The partner always revives right next to you
	if partner != null and is_instance_valid(partner) and player != null and not player.is_dead:
		var px := player.global_position.x - 80.0 * float(player.facing)
		if has_walls:
			px = clampf(px, wall_left_x + 60.0, wall_right_x - 60.0)
		partner.spawn_position = Vector2(px, _ground_y - 10.0)
	if Input.is_action_just_pressed("use_flask"):
		use_flask()
	elif autoplay and player != null and not player.is_dead and flasks > 0 and player.hp < player.data.max_hp * 0.4:
		use_flask()                                # Testing: the CPU drinks like a player would
	_partner_flask_check()


## Colosseum 5: the CPU partner drinks its own flask when it gets low.
func _partner_flask_check() -> void:
	if partner == null or not is_instance_valid(partner) or partner.is_dead or partner_flasks <= 0:
		return
	if _over or not CombatManager.fight_active or partner.hp >= partner.data.max_hp * Companion.FLASK_AT:
		return
	partner_flasks -= 1
	SoundManager.play_sfx("flask_drink", -4.0)
	partner.heal(roundi(partner.data.max_hp * FLASK_HEAL))
	Effects.gold_burst(partner, partner.global_position + Vector2(0, -64), 60.0)
	Effects.popup(partner, partner.global_position + Vector2(0, -200), "PARTNER FLASK!", Color(0.5, 1.0, 0.5), 18)


func use_flask() -> void:
	if _over or not CombatManager.fight_active or player == null or player.is_dead:
		return
	if flasks <= 0:
		Effects.popup(player, player.global_position + Vector2(0, -170), "NO FLASKS LEFT", Color(0.8, 0.8, 0.8), 20)
		return
	if player.hp >= player.data.max_hp:
		Effects.popup(player, player.global_position + Vector2(0, -170), "HP IS FULL", Color(0.8, 0.8, 0.8), 20)
		return
	flasks -= 1
	stats_flasks += 1
	if BossRush.active:
		BossRush.flasks_used += 1
	SoundManager.play_sfx("flask_drink")             # Glug glug + sparkle
	player.heal(roundi(player.data.max_hp * FLASK_HEAL))
	Effects.gold_burst(player, player.global_position + Vector2(0, -64), 70.0)
	Effects.popup(player, player.global_position + Vector2(0, -200), "FLASK!  (%d LEFT)" % flasks, Color(0.5, 1.0, 0.5), 22)


# ============================================================
# UI: banner, letterbox, panels
# ============================================================
func _build_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 15
	add_child(_ui)
	_bar_top = ColorRect.new()
	_bar_bottom = ColorRect.new()
	for b in [_bar_top, _bar_bottom]:
		b.color = Color(0, 0, 0)
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ui.add_child(b)
	_bar_top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_bar_bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_bar_top.offset_bottom = 0.0
	_bar_bottom.offset_top = 0.0
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(col)
	_banner = UiStyle.label("", 76, UiStyle.TEXT, 18)
	_sub = UiStyle.label("", 24, UiStyle.TEXT, 8)
	_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_banner)
	col.add_child(_sub)


## Public helpers for level sequences (SunFinale).
func show_banner(text: String, sub: String, col: Color) -> void:
	_show_banner(text, sub, col)


func hide_banner() -> void:
	_hide_banner()


func fade(to_black: bool) -> void:
	await _fade(to_black)


func ground_y() -> float:
	return _ground_y


func _show_banner(text: String, sub: String, col: Color) -> void:
	NetHost.event({"k": "banner", "text": text})
	_banner.text = text
	_banner.add_theme_color_override("font_color", col)
	_sub.text = sub
	for l in [_banner, _sub]:
		l.modulate.a = 0.0
		create_tween().tween_property(l, "modulate:a", 1.0, 0.25)


func _hide_banner() -> void:
	for l in [_banner, _sub]:
		create_tween().tween_property(l, "modulate:a", 0.0, 0.25)


var _black: ColorRect


## Full-screen fade to / from black (arena change).
func _fade(to_black: bool) -> void:
	if _black == null:
		_black = ColorRect.new()
		_black.color = Color(0, 0, 0, 0)
		_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_ui.add_child(_black)
		_ui.move_child(_black, 0)                     # Under the banner text
	if to_black:
		SoundManager.play_sfx("whoosh", -4.0)
	var tw := create_tween()
	tw.tween_property(_black, "color:a", 1.0 if to_black else 0.0, 0.6)
	await tw.finished


func _letterbox(on: bool) -> void:
	SoundManager.play_sfx("whoosh", -6.0 if on else -10.0)   # Cutscene bars slide in / out
	var h := 90.0 if on else 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_bar_top, "offset_bottom", h, 0.4)
	tw.tween_property(_bar_bottom, "offset_top", -h, 0.4)


func _panel() -> VBoxContainer:
	var layer := CanvasLayer.new()
	layer.layer = 25
	add_child(layer)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 14)
	layer.add_child(col)
	return col


func _panel_button(panel: VBoxContainer, text: String, action: Callable) -> void:
	var b := UiStyle.make_button(text)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(action)
	panel.add_child(b)
	if not panel.has_meta("focused"):              # First button gets keyboard / controller focus
		panel.set_meta("focused", true)
		UiStyle.focus_later(b)


## A wait that dies with this node (a scene change never resumes a dead coroutine).
func _wait(seconds: float) -> void:
	var t := Timer.new()
	t.one_shot = true
	t.wait_time = maxf(seconds, 0.01)
	add_child(t)
	t.start()
	await t.timeout
	t.queue_free()
