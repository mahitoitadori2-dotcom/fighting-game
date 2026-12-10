class_name StealthLand
extends Node3D
## THE NEED FOR FREEDOM (levels 149-158): the 3D STEALTH levels. Scene: scenes/StealthLand.tscn.
## Flow: LOADOUT + BRIEFING (LoadoutScreen) -> the level (StealthWorld builds the building from the
## mission seed, StealthNpc = the people, StealthAgent = you) -> RESULTS (Silent Assassin?) -> board.
##
## CONTROLS (keyboard / controller / touch - StealthHud draws the touch buttons):
##   move          WASD              left stick        joystick (push all the way = run)
##   camera        arrows / RMB drag right stick       drag on the right half
##   run           Shift (hold)      RT
##   sneak         C (toggle)        B                 SNEAK
##   use           E                 A                 USE      (hide, drag, pick up, sabotage, blend in...)
##   subdue        F                 X                 SUBDUE   (non-lethal, from behind or unaware)
##   kill          Q / left mouse    Y                 KILL     (the illegal weapon)
##   throw / drop  G                 LB                THROW    (coin / lure radio)
##   disguise      T                 RB                CLOTHES  (take a body's clothes)
##   switch        Tab               Back / View       SWITCH   (158 only: from a safe spot)
##   pause         Esc               Start
## 158, the shutdown: A + W + N (controller A + X + B, phones: the three buttons) within 2 seconds.
##
## Rules: rooms have an ACCESS level (public / staff / secure / command); a disguise of a lower rank
## there = TRESPASSING (guards come over). Guards look closely at people in their own uniform.
## Seen doing something illegal (a takedown, dragging a body, a kill) = COMPROMISED. Bodies found =
## a search. SILENT ASSASSIN: never compromised, no bodies found, only the targets killed.

const STORY_MENU := "res://scenes/StoryMenu.tscn"
const CAM_PITCH := 0.92
const WALK := 2.6
const SNEAK := 1.45
const RUN := 4.6
const DRAG := 1.4

static var test_level := 0                       # Probes: play this level instead of the saved one
static var last_pick := {}                       # The loadout you picked last (kept for retries)

var level_n := 149
var level := {}
var mission := {}
var finale := false
var world := StealthWorld.new()
var stage: Stage3D
var hud: StealthHud
var npcs: Array[StealthNpc] = []
var agents: Array[StealthAgent] = []
var active: StealthAgent
var active_i := 0
var phase := "loadout"                           # loadout / play / cut / press / escape / results / failed
var pick := {}
var rng := RandomNumberGenerator.new()
var cam_yaw := 0.6
var cam_dist := 10.5
var cam_focus := Vector3.ZERO
var touch_move := Vector2.ZERO
var touch_cam := 0.0
var device := "kb"
var _rmb := false

# Mission state
var targets_left := 0
var compromised := false
var bodies_found := 0
var accidents := 0
var non_target_kills := 0
var team_card := false
var time_spent := 0.0
var press_set := {}
var press_t := -1.0
var escape_t := 30.0
var end_reason := ""
var _bot_t := 0.0
@warning_ignore("unused_private_class_variable")
var _bot_step := 0
var _rot := 0.0
var _alert := false
var _calm_t := 0.0


# ============================================================
# SETUP
# ============================================================
func _ready() -> void:
	StoryProgress.load_progress()
	level_n = test_level if test_level > 0 else clampi(StoryProgress.current_level, LevelsFreedom.FIRST, LevelsFreedom.LAST)
	level = StoryLevels.get_level(level_n)
	mission = level.get("mission", {})
	finale = bool(mission.get("finale", false))
	rng.seed = int(mission.get("seed", 1))
	_register_input()
	stage = Stage3D.new()
	stage.auto = false
	add_child(stage)
	stage.sky(Color(0.05, 0.03, 0.08), Color(0.16, 0.10, 0.22), Color(0.03, 0.02, 0.05))
	stage.fog(Color(0.10, 0.06, 0.16), 0.012)
	stage.env.ambient_light_color = Color(0.55, 0.5, 0.7)
	stage.env.ambient_light_energy = 0.9
	stage.env.glow_enabled = true
	stage.sun(Vector3(-60, 30, 0), Color(0.75, 0.7, 1.0), 0.55)
	stage.camera.fov = 50.0
	world.generate(mission, self)
	hud = StealthHud.new()
	hud.land = self
	add_child(hud)
	SoundManager.play_music("story_freedom")
	var lo := LoadoutScreen.new()
	lo.land = self
	add_child(lo)
	lo.chosen.connect(_begin)
	cam_focus = world.start_pos
	_update_camera(1.0)


func _register_input() -> void:
	var keys := {"st_fwd": [KEY_W], "st_back": [KEY_S], "st_left": [KEY_A], "st_right": [KEY_D],
		"st_cam_l": [KEY_LEFT], "st_cam_r": [KEY_RIGHT], "st_run": [KEY_SHIFT], "st_sneak": [KEY_C, KEY_CTRL],
		"st_use": [KEY_E], "st_subdue": [KEY_F], "st_kill": [KEY_Q], "st_throw": [KEY_G], "st_clothes": [KEY_T],
		"st_switch": [KEY_TAB], "st_pause": [KEY_ESCAPE]}
	var pads := {"st_use": JOY_BUTTON_A, "st_sneak": JOY_BUTTON_B, "st_subdue": JOY_BUTTON_X, "st_kill": JOY_BUTTON_Y,
		"st_throw": JOY_BUTTON_LEFT_SHOULDER, "st_clothes": JOY_BUTTON_RIGHT_SHOULDER, "st_switch": JOY_BUTTON_BACK,
		"st_pause": JOY_BUTTON_START}
	var axes := {"st_fwd": [JOY_AXIS_LEFT_Y, -1.0], "st_back": [JOY_AXIS_LEFT_Y, 1.0], "st_left": [JOY_AXIS_LEFT_X, -1.0],
		"st_right": [JOY_AXIS_LEFT_X, 1.0], "st_cam_l": [JOY_AXIS_RIGHT_X, -1.0], "st_cam_r": [JOY_AXIS_RIGHT_X, 1.0],
		"st_run": [JOY_AXIS_TRIGGER_RIGHT, 1.0]}
	for a: String in keys:
		if InputMap.has_action(a):
			continue
		InputMap.add_action(a, 0.3)
		for k: int in keys[a]:
			var e := InputEventKey.new()
			@warning_ignore("int_as_enum_without_cast")
			e.physical_keycode = k
			InputMap.action_add_event(a, e)
		if pads.has(a):
			var b := InputEventJoypadButton.new()
			b.button_index = pads[a]
			b.device = -1
			InputMap.action_add_event(a, b)
		if axes.has(a):
			var m := InputEventJoypadMotion.new()
			@warning_ignore("int_as_enum_without_cast")
			m.axis = int(axes[a][0])
			m.axis_value = float(axes[a][1])
			m.device = -1
			InputMap.action_add_event(a, m)


## The loadout is chosen: build the people and you, then play.
func _begin(p: Dictionary) -> void:
	pick = p
	last_pick = p.duplicate()
	var role := String(StealthData.COSTUMES[String(p["costume"])]["role"])
	var whos: Array = StealthData.CHAR_ORDER if finale else [String(p["who"])]
	for w: String in whos:
		var ag := StealthAgent.new()
		add_child(ag)
		ag.setup(w, role)
		ag.weapon = String(p["weapon"])
		ag.ammo = int(StealthData.WEAPONS[ag.weapon].get("ammo", 0))
		var prop := String(p["prop"])
		if StealthData.PROPS[prop]["uses"] > 0:
			ag.inv[prop] = int(StealthData.PROPS[prop]["uses"])
		agents.append(ag)
	if finale:
		for i in agents.size():
			var hi: int = world.sewer_spots[i % world.sewer_spots.size()]
			_enter_hide(agents[i], hi, true)
	else:
		agents[0].position = world.start_pos
		agents[0].face_dir(Vector3(1, 0, 0))
	active_i = 0
	active = agents[0]
	_spawn_people()
	phase = "play"
	cam_focus = active.position
	if finale:
		hud.message("OPERATION: TAKEDOWN", "A keycard from a GRADE CONTROLLER. The 3 LIVER KEYS. Then THE LIVER.", Color(1.0, 0.8, 0.3))
	else:
		hud.message(String(level["title"]), String(level.get("intro", "")), Color(0.75, 0.6, 1.0))


func _spawn_people() -> void:
	var total := int(mission.get("npcs", 10))
	var specs: Array = []
	for t: Dictionary in mission.get("targets", []):
		specs.append({"role": String(t["role"]), "target": true, "name": String(t["name"]), "title": String(t["title"]), "opp": String(t.get("opp", ""))})
	if finale:
		for i in 3:
			specs.append({"role": "controller", "card": true, "name": "GRADE CONTROLLER " + ["I", "II", "III"][i], "title": "Grade Controller"})
	var armed := float(mission.get("armed", 0.0))
	var guns := float(mission.get("guns", 0.0))
	while specs.size() < total:
		var r := rng.randf()
		var role := "guard" if r < 0.36 else ("employee" if r < 0.68 else "visitor")
		if level_n >= 154 and rng.randf() < 0.08:
			role = "officer"
		specs.append({"role": role, "name": StealthData.NAMES[rng.randi() % StealthData.NAMES.size()], "title": StealthData.role_name(role)})
	for s: Dictionary in specs:
		var n := StealthNpc.new()
		n.land = self
		n.world = world
		n.role = String(s["role"])
		n.target = bool(s.get("target", false))
		n.card = bool(s.get("card", false))
		n.npc_name = String(s["name"])
		n.title = String(s["title"])
		if n.role == "guard" and rng.randf() < armed:
			if rng.randf() < guns:
				n.wkind = "gun"
				n.weapon = StealthData.GUARD_GUNS[rng.randi() % StealthData.GUARD_GUNS.size()]
			else:
				n.wkind = "melee"
				n.weapon = StealthData.GUARD_MELEE[rng.randi() % StealthData.GUARD_MELEE.size()]
		add_child(n)
		n.build()
		n.route = _make_route(n, String(s.get("opp", "")))
		var first: Dictionary = n.route[0]
		n.position = first["pos"]
		# Nobody starts right on top of you
		if n.position.distance_to(world.start_pos) < 6.0 and not finale and n.route.size() > 1:
			n.route_i = 1
			n.position = (n.route[1] as Dictionary)["pos"]
		n.back_to_routine()
		if n.target:
			targets_left += 1
		npcs.append(n)


## A round of stations through rooms this role may be in; a target's round passes their opportunity.
func _make_route(n: StealthNpc, opp: String) -> Array:
	var acc := StealthData.access_of(n.role)
	var pool := world.rooms_with_access(0, acc)
	if n.role == "visitor":
		pool = world.rooms_with_access(0, 0)
	elif n.role == "controller":
		pool = world.rooms_with_access(2, 3)
		if pool.is_empty():
			pool = world.rooms_with_access(0, 3)
	if pool.is_empty():
		pool = [0]
	var out: Array = []
	var guard := n.is_guard() and n.role == "guard"
	var home := pool[rng.randi() % pool.size()]
	var count := 5 if guard else 4
	for i in count:
		var room := pool[rng.randi() % pool.size()] if (guard or rng.randf() < 0.5) else home
		var sts: Array = world.rooms[room]["stations"]
		out.append({"pos": sts[rng.randi() % sts.size()], "wait": rng.randf_range(1.5, 3.0) if guard else rng.randf_range(3.0, 8.0), "opp": -1})
	if opp != "":
		var oi := world.opp_of(opp)
		if oi >= 0:
			out.insert(2, {"pos": world.opps[oi]["pos"], "wait": 6.0, "opp": oi})
			out.insert(0, {"pos": world.opps[oi]["pos"], "wait": 6.0, "opp": oi})
	return out


# ============================================================
# INPUT
# ============================================================
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.4):
		device = "pad"
	elif event is InputEventKey or event is InputEventMouseButton:
		device = "kb"
	elif event is InputEventScreenTouch:
		device = "touch"
	if phase == "press":
		_press_input(event)
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			_rmb = mb.pressed
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and phase == "play" and not MatchSettings.touch_enabled():
			do_action("kill")
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			cam_dist = maxf(6.0, cam_dist - 0.7)
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			cam_dist = minf(15.0, cam_dist + 0.7)
	elif event is InputEventMouseMotion and _rmb:
		cam_yaw -= (event as InputEventMouseMotion).relative.x * 0.006
	if event.is_action_pressed("st_pause"):
		if phase in ["play", "escape"]:
			hud.open_pause()
		return
	if phase != "play" and phase != "escape":
		return
	for a in ["use", "subdue", "kill", "throw", "clothes", "switch", "sneak"]:
		if event.is_action_pressed("st_" + a):
			do_action(a)
			get_viewport().set_input_as_handled()
			return


func _press_input(event: InputEvent) -> void:
	var g := -1
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		match (event as InputEventKey).physical_keycode:
			KEY_A:
				g = 0
			KEY_W:
				g = 1
			KEY_N:
				g = 2
	elif event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed:
		match (event as InputEventJoypadButton).button_index:
			JOY_BUTTON_A:
				g = 0
			JOY_BUTTON_X:
				g = 1
			JOY_BUTTON_B:
				g = 2
	if g >= 0:
		press_glyph(g)


## One of the three shutdown inputs (A / W / N - one for each of the three of you).
func press_glyph(g: int) -> void:
	if phase != "press" or press_set.has(g):
		return
	press_set[g] = true
	SoundManager.play_sfx("imp_metal_%d" % (g + 1), -2.0)
	if press_t < 0.0:
		press_t = 0.0
	if press_set.size() >= 3:
		_shutdown_done()


# ============================================================
# EVERY FRAME
# ============================================================
func _process(delta: float) -> void:
	_update_camera(delta)
	if phase == "cut" or phase == "loadout" or phase == "results" or phase == "failed":
		return
	if phase == "press":
		if StoryManager.autoplay:
			bot_press()
			return
		if press_t >= 0.0:
			press_t += delta
			if press_t > 2.0:
				fail("THE SHUTDOWN FAILED", "The three keys must turn together.")
		return
	time_spent += delta
	if StoryManager.autoplay:
		_bot(delta)
	_move_active(delta)
	for ag in agents:
		ag.crime_t = maxf(0.0, ag.crime_t - delta)
		ag.busy_t = maxf(0.0, ag.busy_t - delta)
		ag.hurt_t += delta
		if ag.hurt_t > 6.0 and ag.hp < ag.max_hp:
			ag.hp = minf(ag.max_hp, ag.hp + 5.0 * delta)
		if ag.dragging != null:
			var b := ag.dragging
			b.position = world.push_out(ag.position - ag.facing * 0.95, 0.2, false)
			b.facing = ag.facing
			b.model.face(-ag.facing)
	var hunted := false
	for n in npcs:
		n.tick(delta)
		if n.state == "combat":
			hunted = true
	# The music calms down again once nobody has hunted you for a while
	_calm_t = 0.0 if hunted else _calm_t + delta
	if _alert and _calm_t > 10.0 and phase == "play":
		_alert = false
		SoundManager.play_music("story_freedom")
	if finale and phase == "play":
		_check_shutdown_ready()
	if phase == "escape":
		escape_t -= delta
		_rot = minf(1.0, _rot + delta * 0.08)
		if world.liver_node != null:
			world.liver_node.scale = Vector3.ONE * (1.0 - 0.25 * _rot) + Vector3(0, -0.2 * _rot, 0)
		if active.safe() and world.room_at(active.position) != world.liver_room:
			_finale_success()
		elif escape_t <= 0.0:
			fail("THEY FOUND YOU", "Nobody can be near the Liver when it rots.")
	if world.exit_light != null and targets_left == 0 and not finale:
		var em := world.exit_light.material_override as StandardMaterial3D
		em.albedo_color = Color(0.3, 1.0, 0.4)
		em.emission = Color(0.3, 1.0, 0.4)


func _move_active(delta: float) -> void:
	var v := Input.get_vector("st_left", "st_right", "st_fwd", "st_back")
	if touch_move.length() > 0.05:
		v = touch_move
	cam_yaw += (Input.get_axis("st_cam_l", "st_cam_r") * -2.2 + touch_cam) * delta
	touch_cam = 0.0
	var ag := active
	ag.moving = false
	ag.running = false
	if ag.busy_t > 0.0 or phase not in ["play", "escape"] or ag.hidden():
		if ag.model != null and not ag.hidden():
			ag.model.pose = "idle"
		return
	if v.length() < 0.15:
		if ag.blend_i < 0:
			ag.model.pose = "idle"
		return
	if ag.blend_i >= 0:
		ag.blend_i = -1                                      # Walking away = no longer blending in
	var fwd := Vector3(-sin(cam_yaw), 0, -cos(cam_yaw))
	var right := Vector3(cos(cam_yaw), 0, -sin(cam_yaw))
	var dir := (right * v.x - fwd * v.y)
	if dir.length() > 1.0:
		dir = dir.normalized()
	var spd := WALK
	ag.running = (Input.is_action_pressed("st_run") or touch_move.length() > 0.95) and ag.dragging == null
	if ag.dragging != null:
		spd = DRAG
	elif ag.running:
		spd = RUN
		ag.sneaking = false
	elif ag.sneaking:
		spd = SNEAK
	ag.moving = true
	ag.position = world.push_out(ag.position + dir * spd * delta, 0.35)
	ag.face_dir(dir)
	ag.model.pose = "run" if spd >= RUN else "walk"
	ag.model.speed = 0.6 if spd <= SNEAK else (0.9 if spd < RUN else 1.0)
	ag.model.hunch = 0.35 if ag.sneaking and not ag.running else 0.0


func _update_camera(delta: float) -> void:
	if active != null:
		cam_focus = cam_focus.lerp(active.position, clampf(delta * 6.0, 0.0, 1.0))
	var off := Vector3(sin(cam_yaw), 0, cos(cam_yaw)) * cos(CAM_PITCH) * cam_dist + Vector3(0, sin(CAM_PITCH) * cam_dist, 0)
	stage.camera.position = cam_focus + off
	stage.camera.look_at(cam_focus + Vector3(0, 1.0, 0), Vector3.UP)


# ============================================================
# ACTIONS
# ============================================================
## What USE (E / A) would do right now: [label, callable] ("" = nothing).
func use_option() -> Array:
	var ag := active
	if ag == null or phase not in ["play", "escape"]:
		return ["", Callable()]
	if ag.hidden():
		return ["LEAVE THE HIDING SPOT", _leave_hide.bind(ag)]
	if ag.blend_i >= 0:
		return ["STOP", func() -> void: ag.blend_i = -1]
	if ag.dragging != null:
		var hi := _near_hide(ag.position, true)
		if hi >= 0:
			return ["HIDE THE BODY", _hide_body.bind(hi)]
		return ["DROP THE BODY", _drop_body]
	if finale:
		for i: int in world.locked:
			if (world.doors[i]["pos"] as Vector3).distance_to(ag.position) < 2.2:
				if team_card:
					return ["OPEN WITH THE KEYCARD", _open_door.bind(i)]
				return ["LOCKED - A GRADE CONTROLLER'S KEYCARD", Callable()]
	for i in world.items.size():
		var it: Dictionary = world.items[i]
		if not bool(it["taken"]) and (it["pos"] as Vector3).distance_to(ag.position) < 1.4:
			var names := {"vial": "TAKE THE LETHAL VIAL", "coins": "TAKE THE COINS", "liver_key": "TAKE THE LIVER KEY"}
			return [String(names.get(String(it["kind"]), "TAKE IT")), _take_item.bind(i)]
	for i in world.opps.size():
		var o: Dictionary = world.opps[i]
		if not bool(o["armed"]) and not bool(o["done"]) and (o["use_pos"] as Vector3).distance_to(ag.position) < 1.5:
			if String(o["needs"]) == "vial" and int(ag.inv.get("vial", 0)) <= 0:
				return [String(o["label"]) + " (NEEDS A LETHAL VIAL)", Callable()]
			return [String(o["label"]), _arm_opp.bind(i)]
	var body := _near_body(ag.position, 1.5)
	if body != null:
		if body.card:
			return ["TAKE THE KEYCARD", _take_card.bind(body)]
		return ["DRAG THE BODY", _start_drag.bind(body)]
	var h := _near_hide(ag.position, false)
	if h >= 0:
		return ["HIDE", _enter_hide.bind(ag, h, false)]
	for i in world.blends.size():
		var bl: Dictionary = world.blends[i]
		if (bl["pos"] as Vector3).distance_to(ag.position) < 1.3:
			if StealthData.access_of(ag.disguise) >= int(bl["access"]):
				return [String(bl["label"]), _start_blend.bind(i)]
	if not finale and targets_left == 0 and ag.position.distance_to(world.exit_pos) < 2.2:
		return ["LEAVE THROUGH THE DECONTAMINATION DOOR", _complete]
	return ["", Callable()]


func do_action(a: String) -> void:
	var ag := active
	if ag == null or ag.busy_t > 0.0:
		return
	match a:
		"use":
			var o := use_option()
			if (o[1] as Callable).is_valid():
				(o[1] as Callable).call()
			elif String(o[0]) != "":
				hud.toast(String(o[0]))
		"sneak":
			ag.sneaking = not ag.sneaking
		"subdue":
			_takedown(false)
		"kill":
			_takedown(true)
		"throw":
			_throw()
		"clothes":
			_take_clothes()
		"switch":
			_switch()


func _front_npc(range_m: float, awake_only: bool = true) -> StealthNpc:
	var best: StealthNpc = null
	var bd := range_m
	for n in npcs:
		if awake_only and not n.awake():
			continue
		if not awake_only and n.awake():
			continue
		var to := n.position - active.position
		to.y = 0.0
		var d := to.length()
		if d > bd:
			continue
		if d > 0.9 and active.facing.dot(to.normalized()) < 0.2:
			continue
		if n.target:
			d -= 0.6                                     # Two people close together: the target first
		best = n
		bd = maxf(d, 0.01)
	return best


func _takedown(lethal: bool) -> void:
	var ag := active
	if ag.hidden() or ag.blend_i >= 0 or ag.dragging != null:
		return
	var wk := String(StealthData.WEAPONS[ag.weapon]["kind"])
	if lethal and (wk == "gun" or wk == "bow"):
		_shoot()
		return
	if lethal and wk == "none":
		hud.toast("NO WEAPON - SUBDUE INSTEAD")
		return
	var n := _front_npc(1.7)
	if n == null:
		hud.toast("NOBODY CLOSE ENOUGH")
		return
	var to := (ag.position - n.position).normalized()
	if not lethal and n.state == "combat" and n.facing.dot(to) > 0.3:
		hud.toast("THEY SEE IT COMING")
		return
	ag.face_dir(n.position - ag.position)
	ag.busy_t = 0.5 if ag.who == "warrior" else 0.9
	ag.crime_t = 1.3
	ag.model.pose = "menace"
	if lethal:
		SoundManager.play_sfx("imp_sword_%d" % (1 + rng.randi() % 2), -3.0)
		_down(n, "dead")
	else:
		SoundManager.play_sfx("imp_punch_%d" % (1 + rng.randi() % 3), -5.0)
		_down(n, "ko")


func _shoot() -> void:
	var ag := active
	if ag.ammo <= 0:
		hud.toast("OUT OF AMMO")
		return
	var best: StealthNpc = null
	var bd := 18.0
	for n in npcs:
		if not n.awake():
			continue
		var to := n.position - ag.position
		var d := to.length()
		if d > bd or ag.facing.dot(to.normalized()) < 0.85 or world.blocked(ag.position + Vector3.UP, n.position + Vector3.UP):
			continue
		best = n
		bd = d
	ag.ammo -= 1
	var gun := String(StealthData.WEAPONS[ag.weapon]["kind"]) == "gun"
	SoundManager.play_sfx("console_gunshot" if gun else "whoosh", -2.0 if gun else -4.0)
	ag.crime_t = 0.8
	noise(ag.position, 30.0 if gun else 3.0, "gun" if gun else "soft")
	if best != null:
		ag.face_dir(best.position - ag.position)
		_down(best, "dead")
	else:
		hud.toast("MISSED")


func _down(n: StealthNpc, kind: String) -> void:
	n.knock_down(kind)
	if kind == "dead":
		if n.target:
			_target_gone(n, false)
		else:
			non_target_kills += 1
	elif n.target:
		hud.toast("%s IS ONLY UNCONSCIOUS - THE TARGET MUST DIE" % n.npc_name)


func _target_gone(n: StealthNpc, by_accident: bool) -> void:
	targets_left -= 1
	hud.message("TARGET ELIMINATED", n.npc_name + ("  (an accident)" if by_accident else ""), Color(1.0, 0.35, 0.3))
	SoundManager.play_sfx("telegraph", -4.0)
	if by_accident and not StoryManager.autoplay:
		Achievements.unlock("tnff_accident")
	if targets_left == 0 and not finale:
		hud.message("ALL TARGETS DOWN", "Get back to the decontamination door.", Color(0.4, 1.0, 0.5))


## An "accident" (poisoned drink, falling crate, storm gas): the body looks like nobody did it.
func accident_kill(n: StealthNpc, _how: String) -> void:
	if not n.awake():
		return
	n.accident = true
	n.knock_down("dead")
	accidents += 1
	if n.target:
		_target_gone(n, true)


func target_at_opp(n: StealthNpc, i: int) -> void:
	var o: Dictionary = world.opps[i]
	if not bool(o["armed"]) or bool(o["done"]) or not n.target:
		return
	o["done"] = true
	match String(o["kind"]):
		"drink":
			n.state = "drink"
			n.timer = 3.0
			n.say("*drinks*")
		"vent":
			n.state = "drink"
			n.timer = 1.8
			n.say("*cough* *cough*")
		"crate":
			var crate: MeshInstance3D = o.get("drop")
			if crate != null:
				var tw := create_tween()
				tw.tween_property(crate, "position:y", 0.55, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			SoundManager.play_sfx("slam", -2.0)
			accident_kill(n, "crate")


func _arm_opp(i: int) -> void:
	var o: Dictionary = world.opps[i]
	if String(o["needs"]) == "vial":
		active.inv["vial"] = int(active.inv["vial"]) - 1
	o["armed"] = true
	active.busy_t = 1.0
	active.crime_t = 0.9                                     # Sabotage is illegal if someone watches
	SoundManager.play_sfx("chain", -6.0)
	hud.toast("DONE. NOW WAIT FOR THE TARGET.")


func _take_item(i: int) -> void:
	var it: Dictionary = world.items[i]
	var kind := String(it["kind"])
	if kind == "liver_key":
		if active.has_key:
			hud.toast("EACH OF YOU CAN CARRY ONLY ONE LIVER KEY")
			return
		active.has_key = true
		hud.message("LIVER KEY", "%d of 3" % _keys_held(), Color(1.0, 0.85, 0.3))
	elif kind == "coins":
		active.inv["coins"] = int(active.inv["coins"]) + 2
	else:
		active.inv[kind] = int(active.inv.get(kind, 0)) + 1
	it["taken"] = true
	(it["node"] as Node3D).queue_free()
	SoundManager.play_sfx("ui_confirm", -6.0)


func _keys_held() -> int:
	var k := 0
	for ag in agents:
		if ag.has_key:
			k += 1
	return k


func _take_card(n: StealthNpc) -> void:
	n.card = false
	team_card = true
	hud.message("KEYCARD", "It opens the way to the Liver.", Color(0.9, 0.9, 1.0))
	SoundManager.play_sfx("ui_confirm", -4.0)


func _open_door(i: int) -> void:
	world.unlock_door(i)
	SoundManager.play_sfx("chain", -3.0)
	hud.toast("THE DOOR OPENS")


func _start_drag(n: StealthNpc) -> void:
	active.dragging = n
	n.dragged = true


func _drop_body() -> void:
	if active.dragging != null:
		active.dragging.dragged = false
	active.dragging = null


func _hide_body(hi: int) -> void:
	var b := active.dragging
	if b == null:
		return
	world.hides[hi]["bodies"] = int(world.hides[hi]["bodies"]) + 1
	b.hidden_body = true
	b.dragged = false
	b.visible = false
	active.dragging = null
	SoundManager.play_sfx("stone", -6.0)


func _near_hide(p: Vector3, for_body: bool) -> int:
	for i in world.hides.size():
		var h: Dictionary = world.hides[i]
		if (h["pos"] as Vector3).distance_to(p) > 1.4:
			continue
		if for_body:
			if int(h["bodies"]) < int(h["cap"]) and String(h["who"]) == "" and String(h["kind"]) != "grate":
				return i
		elif bool(h["player"]) and int(h["bodies"]) == 0 and String(h["who"]) == "":
			return i
	return -1


func _near_body(p: Vector3, r: float) -> StealthNpc:
	for n in npcs:
		if not n.awake() and not n.hidden_body and not n.dragged and n.position.distance_to(p) < r:
			return n
	return null


func _enter_hide(ag: StealthAgent, hi: int, quiet: bool) -> void:
	if not quiet:
		for n in npcs:
			if n.awake() and n.state == "combat" and can_see(n, ag.position, true):
				hud.toast("THEY ARE WATCHING YOU")
				return
	world.hides[hi]["who"] = ag.who
	ag.hide_i = hi
	ag.blend_i = -1
	ag.position = world.hides[hi]["pos"]
	ag.model.visible = false
	if not quiet:
		SoundManager.play_sfx("ui_move", -6.0)


func _leave_hide(ag: StealthAgent) -> void:
	if ag.hide_i >= 0:
		world.hides[ag.hide_i]["who"] = ""
	ag.hide_i = -1
	ag.model.visible = true


func _start_blend(i: int) -> void:
	var bl: Dictionary = world.blends[i]
	active.blend_i = i
	active.position = bl["pos"]
	active.face_dir(bl["face"])
	active.model.pose = "idle"


func _throw() -> void:
	var ag := active
	if ag.hidden() or ag.dragging != null:
		return
	if int(ag.inv.get("coins", 0)) > 0:
		ag.inv["coins"] = int(ag.inv["coins"]) - 1
		var land_at := ag.position
		for i in 16:                                       # Flies until a wall, at most 8 m
			var nxt := ag.position + ag.facing * (0.5 * float(i + 1))
			if world.blocked(ag.position + Vector3.UP * 0.5, nxt + Vector3.UP * 0.5):
				break
			land_at = nxt
		var coin := Three.cyl(self, 0.07, 0.02, land_at + Vector3(0, 0.02, 0), Color(1.0, 0.85, 0.3), 1.5, 0.0, 8)
		get_tree().create_timer(6.0).timeout.connect(coin.queue_free)
		SoundManager.play_sfx("spark", -6.0)
		noise(land_at, 8.0, "coin")
	elif int(ag.inv.get("radio", 0)) > 0:
		ag.inv["radio"] = int(ag.inv["radio"]) - 1
		var radio := Three.box(self, Vector3(0.25, 0.18, 0.12), ag.position + ag.facing * 0.6 + Vector3(0, 0.09, 0), Color(0.3, 0.3, 0.32), 0.0, 0.02)
		Three.ball(radio, 0.04, Vector3(0.08, 0.12, 0), Color(1.0, 0.2, 0.2), 3.0, 0.0)
		_radio_loop(radio, 6)
		hud.toast("THE RADIO WILL CALL THEM OVER")
	else:
		hud.toast("NOTHING TO THROW")


func _radio_loop(radio: Node3D, times: int) -> void:
	for i in times:
		await get_tree().create_timer(5.0).timeout
		if not is_instance_valid(radio):
			return
		SoundManager.play_sfx("telegraph", -10.0)
		noise(radio.position, 10.0, "radio")


func _take_clothes() -> void:
	var ag := active
	var b := _near_body(ag.position, 1.5)
	if b == null:
		hud.toast("NO BODY CLOSE ENOUGH")
		return
	if b.stripped:
		hud.toast("ALREADY TAKEN")
		return
	b.stripped = true
	ag.disguise = b.role
	ag.busy_t = 1.0
	ag.crime_t = 1.0
	ag.rebuild()
	if b.card:
		_take_card(b)
	hud.message("NEW DISGUISE", StealthData.role_name(b.role), Color(0.75, 0.6, 1.0))
	SoundManager.play_sfx("whoosh", -6.0)
	# Anybody now in combat loses you if they cannot see you change
	for n in npcs:
		if n.state == "combat" and not can_see(n, ag.position, true):
			n.state = "search"
			n.timer = 10.0


## 158: SWITCH to the next of the three (only from a safe spot - hidden or blending in).
func _switch() -> void:
	if not finale or agents.size() < 2:
		return
	if not active.safe():
		hud.toast("SWITCH ONLY FROM A SAFE SPOT (HIDDEN OR BLENDING IN)")
		return
	for n in npcs:
		if n.state == "combat":
			hud.toast("NOT WHILE THEY HUNT YOU")
			return
	active_i = (active_i + 1) % agents.size()
	active = agents[active_i]
	SoundManager.play_sfx("whoosh", -4.0)
	hud.message("SWITCH", StealthData.CHARACTERS[active.who]["name"], Color(0.6, 0.9, 1.0))


# ============================================================
# RULES (called by the people)
# ============================================================
func can_see(n: StealthNpc, p: Vector3, wide: bool = false) -> bool:
	var to := p - n.position
	to.y = 0.0
	var d := to.length()
	var rng_m := 15.0 if n.is_guard() else 12.0
	if d > rng_m:
		return false
	if d > 1.3 and not wide and n.facing.dot(to / maxf(d, 0.001)) < 0.55:
		return false
	return not world.blocked(n.position + Vector3.UP * 1.5, p + Vector3.UP * 1.5)


## What this person would object to, if they see you: crime / trespass / enforcer / stranger / running / "".
func threat_kind(n: StealthNpc) -> String:
	var ag := active
	if ag.crime_t > 0.0 or ag.dragging != null:
		return "crime"
	if ag.blend_i >= 0:
		return ""
	if n.is_guard():
		if world.access_at(ag.position) > StealthData.access_of(ag.disguise):
			return "trespass"
		if ag.disguise == n.role and n.position.distance_to(ag.position) < 5.0:
			return "enforcer"
	elif ag.disguise == "":
		return "stranger"
	if ag.running:
		return "running"
	return ""


func perceive(n: StealthNpc, delta: float) -> void:
	# Bodies lying around
	if n.state in ["routine", "investigate", "search", "confront"]:
		for b in npcs:
			if b.awake() or b.hidden_body or b.found or b.dragged:
				continue
			if n.position.distance_to(b.position) < 11.0 and can_see(n, b.position):
				_body_found(n, b)
				break
	if n.state == "combat":
		return
	var ag := active
	if ag.hidden():
		n.suspicion = maxf(0.0, n.suspicion - delta * 0.3)
		return
	var d := n.position.distance_to(ag.position)
	# Hearing: footsteps right behind them (sneak!) or running nearby
	if ag.moving and not ag.sneaking and n.state == "routine" and n.look_t <= 0.0 and d < (5.5 if ag.running else 1.9):
		n.look_t = 1.6
		n.look_dir = ag.position - n.position
	var kind := threat_kind(n)
	if kind == "" or not can_see(n, ag.position):
		n.suspicion = maxf(0.0, n.suspicion - delta * 0.25)
		return
	var rate := 0.0
	match kind:
		"crime":
			if d < 12.0:
				_spotted(n)
				return
			rate = 2.0
		"trespass":
			rate = 0.9
		"enforcer":
			rate = 0.35
		"stranger":
			rate = 0.5
		"running":
			rate = 0.25 if n.suspicion < 0.6 else 0.0
	if ag.who == "nl":
		rate *= 0.65
	if d < 4.0:
		rate *= 1.5
	n.suspicion = minf(1.0, n.suspicion + rate * delta)
	if n.suspicion >= 1.0:
		n.suspicion = 0.6
		if kind == "crime":
			_spotted(n)
		elif n.is_guard():
			n.confront(ag.position)
		elif kind == "stranger":
			n.report(ag.position)


## Seen doing something illegal: COMPROMISED.
func _spotted(n: StealthNpc) -> void:
	if n.is_guard():
		start_combat(n, "crime")
	else:
		compromised = true
		n.report(active.position)


@warning_ignore("unused_parameter")
func start_combat(n: StealthNpc, why: String) -> void:
	compromised = true
	var was := false
	for o in npcs:
		if o.state == "combat":
			was = true
	n.state = "combat"
	n.last_known = active.position
	n.lost_t = 0.0
	n.say("!!", 1.5)
	if not was:
		hud.message("COMPROMISED", "They are hunting you.", Color(1.0, 0.25, 0.2))
		SoundManager.play_music("story_freedom_alert")
		_alert = true
	# Guards close by join in; others come looking
	for o in npcs:
		if o == n or not o.awake() or not o.is_guard() or o.state == "combat":
			continue
		var d := o.position.distance_to(active.position)
		if d < 14.0 and can_see(o, active.position, true):
			o.state = "combat"
			o.last_known = active.position
			o.lost_t = 0.0
		elif d < 24.0:
			o.alarm(active.position)


func _body_found(n: StealthNpc, b: StealthNpc) -> void:
	b.found = true
	if b.accident:
		n.say("...?")
		n.investigate(b.position)
		return
	bodies_found += 1
	hud.message("A BODY WAS FOUND", "They are searching.", Color(1.0, 0.6, 0.2))
	if n.is_guard():
		n.alarm(b.position)
	else:
		n.report(b.position)


func noise(p: Vector3, r: float, kind: String) -> void:
	for n in npcs:
		if not n.awake() or n.state in ["combat", "report", "panic", "drink"]:
			continue
		if n.position.distance_to(p) > r:
			continue
		if kind == "gun":
			if n.is_guard():
				n.alarm(p)
			else:
				n.state = "panic"
				n.timer = 15.0
		else:
			n.investigate(p)


func nearest_guard(p: Vector3) -> StealthNpc:
	var best: StealthNpc = null
	var bd := 1e9
	for n in npcs:
		if n.awake() and n.is_guard() and n.state != "combat":
			var d := n.position.distance_to(p)
			if d < bd:
				bd = d
				best = n
	return best


func shoot_player(n: StealthNpc) -> void:
	SoundManager.play_sfx("console_gunshot", -6.0)
	noise(n.position, 20.0, "gun")
	var d := n.position.distance_to(active.position)
	if randf() < clampf(0.75 - d * 0.03, 0.25, 0.75):
		_hurt(14.0)


func melee_player(n: StealthNpc) -> void:
	SoundManager.play_sfx("swing", -4.0)
	_hurt(18.0 if n.wkind == "melee" else 9.0)


func _hurt(dmg: float) -> void:
	var ag := active
	ag.hp -= dmg * (0.8 if ag.who == "warrior" else 1.0)
	ag.hurt_t = 0.0
	SoundManager.play_sfx("hit", -4.0)
	hud.flash()
	if ag.hp <= 0.0:
		ag.hp = 0.0
		ag.model.pose = "lie"
		fail("YOU WERE KILLED", "The Storm keeps what it catches.")


# ============================================================
# 158: OPERATION: TAKEDOWN
# ============================================================
func _check_shutdown_ready() -> void:
	if _keys_held() < 3:
		return
	for ag in agents:
		if world.room_at(ag.position) != world.liver_room:
			return
	_start_shutdown()


func _start_shutdown() -> void:
	phase = "cut"
	for i in agents.size():
		var ag := agents[i]
		if ag.hidden():
			_leave_hide(ag)
		ag.blend_i = -1
		ag.dragging = null
		ag.position = world.key_slots[i] + Vector3(0, -1.02, 0.85)
		ag.face_dir(Vector3(0, 0, -1))
		ag.model.pose = "idle"
	cam_focus = world.key_slots[1] - Vector3(0, 1.0, 0)
	if StoryCutscene.has_video("tnff_keys"):
		var cs := StoryCutscene.new()
		cs.kind = "tnff_keys"
		add_child(cs)
		await cs.finished
		cs.queue_free()
	else:
		hud.message("IMMEDIATE SHUTDOWN", "Three keys in three slots.", Color(1.0, 0.3, 0.25))
		await get_tree().create_timer(0.5 if StoryManager.autoplay else 2.2).timeout
	phase = "press"
	press_set.clear()
	press_t = -1.0


func _shutdown_done() -> void:
	phase = "escape"
	escape_t = 30.0
	hud.message("THE LIVER IS ROTTING", "30 seconds. Get somewhere nobody would look twice.", Color(0.6, 1.0, 0.4))
	SoundManager.play_sfx("rumble", 0.0)
	SoundManager.play_music("story_freedom_alert")
	# The other two slip away into hiding spots outside the Liver's room
	for ag in agents:
		if ag == active:
			continue
		var best := -1
		var bd := 1e9
		for i in world.hides.size():
			var h: Dictionary = world.hides[i]
			if int(h["room"]) == world.liver_room or String(h["who"]) != "" or not bool(h["player"]) or int(h["bodies"]) > 0:
				continue
			var d := (h["pos"] as Vector3).distance_to(ag.position)
			if d < bd:
				bd = d
				best = i
		if best >= 0:
			_enter_hide(ag, best, true)
	# Everybody comes running to the Liver
	var lc: Rect2 = world.rooms[world.liver_room]["rect"]
	for n in npcs:
		if n.awake() and n.is_guard() and n.state != "combat":
			n.alarm(Vector3(lc.get_center().x, 0, lc.get_center().y))
	for m: Node in world.liver_node.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		var mt := mi.material_override as StandardMaterial3D
		if mt != null and mt.albedo_color.r > 0.3:
			var tw := create_tween()
			tw.tween_property(mt, "albedo_color", Color(0.24, 0.28, 0.12), 20.0)


func _finale_success() -> void:
	phase = "cut"
	hud.message("SAFE", "Behind you, the Liver of the Storm rots.", Color(0.6, 1.0, 0.4))
	if not StoryManager.autoplay:
		Achievements.unlock("tnff_takedown")
	if StoryCutscene.has_video("tnff_storm"):
		var cs := StoryCutscene.new()
		cs.kind = "tnff_storm"
		add_child(cs)
		await cs.finished
		cs.queue_free()
	else:
		await get_tree().create_timer(0.3 if StoryManager.autoplay else 2.0).timeout
	_complete()


# ============================================================
# END
# ============================================================
func silent_assassin() -> bool:
	return not compromised and bodies_found == 0 and non_target_kills == 0


func _complete() -> void:
	if phase == "results":
		return
	phase = "results"
	var sa := silent_assassin()
	if not StoryManager.autoplay:
		if sa:
			Achievements.unlock("tnff_sa")
		if agents.size() == 1 and agents[0].disguise == agents[0].start_costume and agents[0].start_costume != "":
			Achievements.unlock("tnff_suit_only")
		if level_n == LevelsFreedom.LAST:
			Achievements.unlock("col_%d" % StoryLevels.FREEDOM_PART)
	print("TNFF: level %d COMPLETE  sa=%s  bodies=%d  kills=%d  accidents=%d  time=%.1f" % [level_n, str(sa), bodies_found, non_target_kills, accidents, time_spent])
	SoundManager.play_sfx("ultimate", -4.0)
	hud.show_results()


## RESULTS -> saved, back to the board (the pawn hops on).
func finish_level() -> void:
	StoryProgress.complete_level(level_n)
	StoryBoard.advance_from = level_n
	if level_n < StoryProgress.AVAILABLE_LEVELS:
		StoryProgress.current_level = level_n + 1
	get_tree().paused = false
	if StoryManager.autoplay or test_level > 0:
		return
	get_tree().change_scene_to_file(STORY_MENU)


func fail(title: String, sub: String) -> void:
	if phase == "failed" or phase == "results":
		return
	phase = "failed"
	end_reason = title
	print("TNFF: level %d FAILED: %s" % [level_n, title])
	SoundManager.play_sfx("death", -2.0)
	hud.show_failed(title, sub)


func retry() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func quit_to_board() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(STORY_MENU)


# ============================================================
# AUTOPLAY (headless tests): a blunt bot that teleports to each objective
# ============================================================
func _bot(delta: float) -> void:
	_bot_t -= delta
	if _bot_t > 0.0 or active.busy_t > 0.0:
		return
	_bot_t = 0.35
	if not finale:
		for n in npcs:
			if n.target and n.awake():
				_bot_behind(n)
				do_action("kill" if String(StealthData.WEAPONS[active.weapon]["kind"]) == "melee" else "subdue")
				return
		if targets_left == 0:
			active.position = world.exit_pos + Vector3(0.6, 0, 0)
			do_action("use")
		return
	# 158
	if phase == "escape":
		if active.safe():
			return
		for i in world.hides.size():
			var h: Dictionary = world.hides[i]
			if int(h["room"]) != world.liver_room and bool(h["player"]) and String(h["who"]) == "" and int(h["bodies"]) == 0:
				active.position = h["pos"]
				_enter_hide(active, i, true)
				return
		return
	if not team_card:
		for n in npcs:
			if n.card:
				if n.awake():
					_bot_behind(n)
					do_action("subdue")
				else:
					active.position = n.position + Vector3(0.4, 0, 0)
					do_action("use")
				return
	for ag_i in agents.size():
		if not agents[ag_i].has_key:
			_bot_switch_to(ag_i)
			for i in world.items.size():
				var it: Dictionary = world.items[i]
				if String(it["kind"]) == "liver_key" and not bool(it["taken"]):
					active.position = (it["pos"] as Vector3) + Vector3(0.3, 0, 0.3)
					_take_item(i)
					return
			return
	if not world.locked.is_empty():
		var di: int = world.locked.keys()[0]
		_open_door(di)
		return
	var lr: Rect2 = world.rooms[world.liver_room]["rect"]
	for ag_i in agents.size():
		if world.room_at(agents[ag_i].position) != world.liver_room:
			_bot_switch_to(ag_i)
			active.position = Vector3(lr.get_center().x + 2.0, 0, lr.get_center().y + 3.0)
			return


func _bot_behind(n: StealthNpc) -> void:
	if active.hidden():
		_leave_hide(active)
	active.position = n.position - n.facing * 1.0
	active.face_dir(n.position - active.position)


func _bot_switch_to(i: int) -> void:
	if active_i == i:
		if active.hidden():
			_leave_hide(active)
		return
	active_i = i
	active = agents[i]
	if active.hidden():
		_leave_hide(active)


## Test hook: the bot presses the three shutdown inputs.
func bot_press() -> void:
	for g in 3:
		press_glyph(g)
