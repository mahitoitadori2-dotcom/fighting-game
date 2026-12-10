class_name SewerLand
extends Node3D
## THE MECHANISTS, levels 168-169: the NIGHTMARE LORD in the sewers under the Storm's prison (3D).
## Scene: scenes/SewerLand.tscn. World: SewerWorld (StealthWorld's grid as sewers). You: a StealthAgent.
##   168 "gather": collect the parts (3 each of putty, detonator, timer, casing) and put 3 C4 charges
##        together at the WORKBENCH (the hideout): four slots, then SEAL.
##   169 "plant": set a charge on each of the 3 marked pillars under the prison, then back to the hideout
##        grate before they go off.
## The ONLY way to die: NITROGLYCERIN. Step in a yellow puddle = soaked (for a while); soaked + fire = BOOM.
## Controls: WASD / left stick / joystick move, arrows / RMB drag / right stick camera, E / A / USE use,
## Shift / RT run, Esc / Start pause. (Same input actions as the stealth levels: st_*.)

const STORY_MENU := "res://scenes/StoryMenu.tscn"
const CAM_PITCH := 0.95
const SOAK_TIME := 12.0
const FUSE_TIME := 20.0

static var test_level := 0

var level_n := 168
var level := {}
var mode := "gather"
var world := SewerWorld.new()
var stage: Stage3D
var ag: StealthAgent
var phase := "play"                          # play / bench / fuse / done / failed
var inv := {"putty": 0, "detonator": 0, "timer": 0, "casing": 0}
var charges := 0
var slots := ["", "", "", ""]
var soaked := 0.0
var fuse := -1.0
var cam_yaw := 0.7
var cam_focus := Vector3.ZERO
var touch_move := Vector2.ZERO
var device := "kb"
var _rmb := false
var _ui: CanvasLayer
var _hud: Control
var _panel: Control
var _msg := ""
var _msg_sub := ""
var _msg_t := 0.0
var _stick := {"finger": -99, "home": Vector2.ZERO, "knob": Vector2.ZERO}
var _cam_finger := -99
var _cam_last := Vector2.ZERO
var _bot_t := 0.0
var _drip := 0.0


func _ready() -> void:
	StoryProgress.load_progress()
	level_n = test_level if test_level > 0 else StoryProgress.current_level
	level = StoryLevels.get_level(level_n)
	mode = StoryLevels.sewer_of(level_n)
	if mode == "":
		mode = "gather"
	_register_input()
	stage = Stage3D.new()
	stage.auto = false
	add_child(stage)
	stage.sky(Color(0.02, 0.03, 0.02), Color(0.06, 0.09, 0.05), Color(0.02, 0.02, 0.02))
	stage.fog(Color(0.05, 0.09, 0.05), 0.02)
	stage.env.ambient_light_color = Color(0.5, 0.65, 0.5)
	stage.env.ambient_light_energy = 0.8
	stage.env.glow_enabled = true
	stage.camera.fov = 50.0
	world.generate({"seed": level_n * 3 + 1, "grid": Vector2i(4, 3), "mode": mode}, self)
	ag = StealthAgent.new()
	add_child(ag)
	ag.setup("nl", "")
	ag.position = world.start_pos
	cam_focus = ag.position
	if mode == "plant":
		charges = 3
	_build_ui()
	SoundManager.play_music("story_sewers")
	if mode == "gather":
		_message(String(level["title"]), "Find the parts. Put three charges together at the workbench.")
	else:
		_message(String(level["title"]), "Set a charge on each of the three marked pillars.")


func _register_input() -> void:
	# The stealth levels' actions (StealthLand registers them; here too, in case this level is played first)
	var keys := {"st_fwd": KEY_W, "st_back": KEY_S, "st_left": KEY_A, "st_right": KEY_D, "st_cam_l": KEY_LEFT, "st_cam_r": KEY_RIGHT,
		"st_run": KEY_SHIFT, "st_use": KEY_E, "st_pause": KEY_ESCAPE}
	var axes := {"st_fwd": [JOY_AXIS_LEFT_Y, -1.0], "st_back": [JOY_AXIS_LEFT_Y, 1.0], "st_left": [JOY_AXIS_LEFT_X, -1.0],
		"st_right": [JOY_AXIS_LEFT_X, 1.0], "st_cam_l": [JOY_AXIS_RIGHT_X, -1.0], "st_cam_r": [JOY_AXIS_RIGHT_X, 1.0], "st_run": [JOY_AXIS_TRIGGER_RIGHT, 1.0]}
	var pads := {"st_use": JOY_BUTTON_A, "st_pause": JOY_BUTTON_START}
	for a: String in keys:
		if InputMap.has_action(a):
			continue
		InputMap.add_action(a, 0.3)
		var e := InputEventKey.new()
		e.physical_keycode = keys[a]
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


# ============================================================
# EVERY FRAME
# ============================================================
func _process(delta: float) -> void:
	_msg_t -= delta
	_update_camera(delta)
	_hud.queue_redraw()
	if phase in ["done", "failed"]:
		return
	if StoryManager.autoplay:
		_bot(delta)
	if phase == "play" or phase == "fuse":
		_move(delta)
		_hazards(delta)
	if phase == "fuse":
		fuse -= delta
		if fuse <= 0.0:
			if world.room_at(ag.position) == 0:
				_boom_success()
			else:
				_die("CAUGHT IN THE BLAST", "Get back to the hideout before the charges go off.")
	# Fire flicker
	_drip += delta


func _move(delta: float) -> void:
	var v := Input.get_vector("st_left", "st_right", "st_fwd", "st_back")
	if touch_move.length() > 0.05:
		v = touch_move
	cam_yaw += Input.get_axis("st_cam_l", "st_cam_r") * -2.2 * delta
	if v.length() < 0.15:
		ag.model.pose = "idle"
		ag.moving = false
		return
	var fwd := Vector3(-sin(cam_yaw), 0, -cos(cam_yaw))
	var right := Vector3(cos(cam_yaw), 0, -sin(cam_yaw))
	var dir := right * v.x - fwd * v.y
	if dir.length() > 1.0:
		dir = dir.normalized()
	var run := Input.is_action_pressed("st_run") or touch_move.length() > 0.95
	var spd := 4.6 if run else 2.8
	ag.position = world.push_out(ag.position + dir * spd * delta, 0.35)
	ag.face_dir(dir)
	ag.moving = true
	ag.model.pose = "run" if run else "walk"


## NITROGLYCERIN: step in it and you're soaked for a while; soaked and too close to fire = BOOM.
func _hazards(delta: float) -> void:
	soaked = maxf(0.0, soaked - delta)
	for n in world.nitro:
		if (n["pos"] as Vector3).distance_to(ag.position) < float(n["r"]):
			if soaked <= 0.0:
				_message("SOAKED IN NITROGLYCERIN", "Stay away from the fire.")
				SoundManager.play_sfx("splash", -4.0)
			soaked = SOAK_TIME
	if soaked > 0.0:
		for f in world.fires:
			if (f["pos"] as Vector3).distance_to(ag.position) < float(f["r"]) + 0.6:
				_nitro_death()
				return


func _update_camera(delta: float) -> void:
	cam_focus = cam_focus.lerp(ag.position, clampf(delta * 6.0, 0.0, 1.0))
	var off := Vector3(sin(cam_yaw), 0, cos(cam_yaw)) * cos(CAM_PITCH) * 10.0 + Vector3(0, sin(CAM_PITCH) * 10.0, 0)
	stage.camera.position = cam_focus + off
	stage.camera.look_at(cam_focus + Vector3(0, 1.0, 0), Vector3.UP)


# ============================================================
# USE
# ============================================================
func use_option() -> Array:
	if phase != "play" and phase != "fuse":
		return ["", Callable()]
	for i in world.items.size():
		var it: Dictionary = world.items[i]
		if not bool(it["taken"]) and (it["pos"] as Vector3).distance_to(ag.position) < 1.4:
			return ["TAKE THE " + String(SewerWorld.PART_NAMES[String(it["kind"])]), _take.bind(i)]
	if mode == "gather" and ag.position.distance_to(world.bench) < 1.9:
		return ["USE THE WORKBENCH", _open_bench]
	if mode == "plant":
		for i in world.pillars.size():
			var pl: Dictionary = world.pillars[i]
			if not bool(pl["done"]) and (pl["pos"] as Vector3).distance_to(ag.position) < 1.6:
				return ["SET A CHARGE", _plant.bind(i)]
	return ["", Callable()]


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		device = "pad"
	elif event is InputEventKey or event is InputEventMouseButton:
		device = "kb"
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT:
		_rmb = (event as InputEventMouseButton).pressed
	elif event is InputEventMouseMotion and _rmb:
		cam_yaw -= (event as InputEventMouseMotion).relative.x * 0.006
	if event.is_action_pressed("st_pause") and _panel == null and phase in ["play", "fuse"]:
		get_tree().paused = true
		_make_panel("PAUSED", String(level["title"]), Color(0.6, 1.0, 0.55), [], [["RESUME", _resume], ["RESTART", _retry], ["BACK TO THE BOARD", _board]])
		return
	if event.is_action_pressed("st_use") and _panel == null:
		do_use()


func do_use() -> void:
	var o := use_option()
	if (o[1] as Callable).is_valid():
		(o[1] as Callable).call()


func _take(i: int) -> void:
	var it: Dictionary = world.items[i]
	it["taken"] = true
	(it["node"] as Node3D).queue_free()
	inv[String(it["kind"])] = int(inv[String(it["kind"])]) + 1
	SoundManager.play_sfx("ui_confirm", -6.0)


func _plant(i: int) -> void:
	var pl: Dictionary = world.pillars[i]
	pl["done"] = true
	charges -= 1
	var c4 := Three.box(self, Vector3(0.4, 0.3, 0.12), (pl["pos"] as Vector3) + Vector3(0, 1.0, -0.42), Color(0.85, 0.82, 0.7), 0.2, 0.015)
	Three.box(c4, Vector3(0.12, 0.06, 0.02), Vector3(0, 0.06, 0.07), Color(1.0, 0.2, 0.15), 3.0, 0.0)
	SoundManager.play_sfx("chain", -4.0)
	var left := 0
	for p in world.pillars:
		if not bool(p["done"]):
			left += 1
	if left > 0:
		_message("CHARGE SET", "%d to go." % left)
	else:
		phase = "fuse"
		fuse = FUSE_TIME
		_message("ALL CHARGES SET", "The timers are running. BACK TO THE HIDEOUT.")
		SoundManager.play_sfx("telegraph", 0.0)


# ============================================================
# THE WORKBENCH (168): four slots, then SEAL
# ============================================================
func _open_bench() -> void:
	phase = "bench"
	_bench_panel()


func _bench_panel() -> void:
	var lines: Array = []
	for i in 4:
		var part := String(SewerWorld.PARTS[i])
		lines.append(["%s   %s   (you have %d)" % ["[X]" if slots[i] != "" else "[  ]", String(SewerWorld.PART_NAMES[part]), int(inv[part])], 18,
			Color(0.6, 1.0, 0.55) if slots[i] != "" else Color(0.9, 0.9, 0.9)])
	lines.append(["CHARGES READY: %d / 3" % charges, 22, Color(1.0, 0.85, 0.3)])
	var buttons: Array = []
	for i in 4:
		var part2 := String(SewerWorld.PARTS[i])
		if slots[i] == "" and int(inv[part2]) > 0:
			buttons.append(["PUT IN THE " + String(SewerWorld.PART_NAMES[part2]), _slot.bind(i)])
	var full := true
	for s in slots:
		if String(s) == "":
			full = false
	if full:
		buttons.push_front(["SEAL THE CHARGE", _seal])
	buttons.append(["STEP AWAY", _close_bench])
	_make_panel("THE WORKBENCH", "One charge: a putty block, a detonator, a timer, a casing.", Color(1.0, 0.85, 0.5), lines, buttons)


func _slot(i: int) -> void:
	var part := String(SewerWorld.PARTS[i])
	inv[part] = int(inv[part]) - 1
	slots[i] = part
	SoundManager.play_sfx("ui_move", -4.0)
	_bench_panel()


func _seal() -> void:
	slots = ["", "", "", ""]
	charges += 1
	SoundManager.play_sfx("chain", -2.0)
	if charges >= 3:
		_close_panel()
		_complete()
		return
	_bench_panel()


func _close_bench() -> void:
	_close_panel()
	phase = "play"


# ============================================================
# END
# ============================================================
func _nitro_death() -> void:
	if not StoryManager.autoplay:
		Achievements.unlock("mech_nitro")
	SoundManager.play_sfx("explosion", 0.0)
	var flash := Three.ball(self, 1.0, ag.position + Vector3(0, 1.0, 0), Color(1.0, 0.7, 0.2), 6.0, 0.0)
	var tw := create_tween()
	tw.tween_property(flash, "scale", Vector3.ONE * 5.0, 0.35)
	ag.model.visible = false
	_die("BOOM", "Nitroglycerin and fire. The Nightmare Lord will be back.")


func _die(title: String, sub: String) -> void:
	if phase == "failed":
		return
	phase = "failed"
	print("SEWER: level %d FAILED: %s" % [level_n, title])
	_make_panel(title, sub, Color(1.0, 0.45, 0.2), [], [["RETRY", _retry], ["BACK TO THE BOARD", _board]])


func _boom_success() -> void:
	phase = "done"
	SoundManager.play_sfx("explosion", 0.0)
	SoundManager.play_sfx("rumble", 0.0)
	_message("THE PRISON SHAKES", "Somewhere above, every guard runs to the noise.")
	if not StoryManager.autoplay:
		Achievements.unlock("mech_bomber")
	await get_tree().create_timer(0.3 if StoryManager.autoplay else 2.4).timeout
	_complete()


func _complete() -> void:
	phase = "done"
	print("SEWER: level %d COMPLETE" % level_n)
	StoryProgress.complete_level(level_n)
	StoryBoard.advance_from = level_n
	if level_n < StoryProgress.AVAILABLE_LEVELS:
		StoryProgress.current_level = level_n + 1
	if StoryManager.autoplay or test_level > 0:
		return
	_make_panel("DONE", "Three charges ready." if mode == "gather" else "The distraction is set.", Color(0.6, 1.0, 0.55), [], [["CONTINUE", _board]])


func _resume() -> void:
	get_tree().paused = false
	_close_panel()


func _retry() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _board() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(STORY_MENU)


# ============================================================
# UI
# ============================================================
func _build_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 15
	_ui.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_ui)
	_hud = Control.new()
	_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.draw.connect(_paint)
	_hud.gui_input.connect(_touch)
	_ui.add_child(_hud)
	if MatchSettings.touch_enabled():
		_hud.mouse_filter = Control.MOUSE_FILTER_PASS


func _message(t: String, s: String) -> void:
	_msg = t
	_msg_sub = s
	_msg_t = 3.0


func _paint() -> void:
	var c := _hud
	var sz := c.size
	if soaked > 0.0:
		c.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.9, 0.8, 0.1, 0.10 + 0.05 * sin(_drip * 6.0)))
	var y := 34.0
	if mode == "gather":
		FighterArt.label(c, Vector2(22, y), "C4 CHARGES  %d / 3" % charges, 18, Color(1.0, 0.85, 0.3), false)
		for p: String in SewerWorld.PARTS:
			y += 22.0
			FighterArt.label(c, Vector2(22, y), "%s  x%d" % [String(SewerWorld.PART_NAMES[p]), int(inv[p])], 15, SewerWorld.PART_COLS[p], false)
	else:
		var left := 0
		for p2 in world.pillars:
			if not bool(p2["done"]):
				left += 1
		FighterArt.label(c, Vector2(22, y), "PILLARS LEFT  %d" % left, 18, Color(1.0, 0.4, 0.3), false)
	if soaked > 0.0:
		FighterArt.label(c, Vector2(sz.x * 0.5, 70), "SOAKED IN NITROGLYCERIN  %d" % int(ceil(soaked)), 22, Color(1.0, 0.85, 0.2))
	if phase == "fuse":
		FighterArt.label(c, Vector2(sz.x * 0.5, 110), "%02d" % int(ceil(maxf(0.0, fuse))), 48, Color(1.0, 0.3, 0.2))
	var opt := use_option()
	if String(opt[0]) != "":
		var key := "E" if device == "kb" else ("A" if device == "pad" else "USE")
		FighterArt.label(c, Vector2(sz.x * 0.5, sz.y - 70.0), "[%s]  %s" % [key, String(opt[0])], 18, Color(1, 1, 1))
	if _msg_t > 0.0:
		var a := clampf(_msg_t * 1.5, 0.0, 1.0)
		c.draw_rect(Rect2(0, sz.y * 0.2 - 40, sz.x, 78), Color(0, 0, 0, 0.45 * a))
		FighterArt.label(c, Vector2(sz.x * 0.5, sz.y * 0.2), _msg, 32, Color(0.6, 1.0, 0.55, a))
		FighterArt.label(c, Vector2(sz.x * 0.5, sz.y * 0.2 + 28), _msg_sub, 16, Color(1, 1, 1, a))
	if MatchSettings.touch_enabled() and _panel == null:
		var home: Vector2 = _stick["home"] if _stick["finger"] != -99 else Vector2(140, sz.y - 140)
		c.draw_circle(home, 78.0, Color(1, 1, 1, 0.12))
		c.draw_circle(_stick["knob"] if _stick["finger"] != -99 else home, 34.0, Color(1, 1, 1, 0.35))
		c.draw_circle(sz - Vector2(100, 105), 54.0, Color(1, 1, 1, 0.18))
		FighterArt.label(c, sz - Vector2(100, 100), "USE", 15, Color(1, 1, 1))
		c.draw_circle(Vector2(sz.x * 0.5, 34), 24.0, Color(1, 1, 1, 0.18))
		FighterArt.label(c, Vector2(sz.x * 0.5, 39), "II", 12, Color(1, 1, 1))


func _touch(event: InputEvent) -> void:
	var sz := _hud.size
	if event is InputEventScreenTouch:
		var e := event as InputEventScreenTouch
		device = "touch"
		if e.pressed:
			if e.position.distance_to(sz - Vector2(100, 105)) < 60.0:
				do_use()
			elif e.position.distance_to(Vector2(sz.x * 0.5, 34)) < 30.0 and _panel == null:
				get_tree().paused = true
				_make_panel("PAUSED", String(level["title"]), Color(0.6, 1.0, 0.55), [], [["RESUME", _resume], ["RESTART", _retry], ["BACK TO THE BOARD", _board]])
			elif e.position.x < sz.x * 0.45 and e.position.y > sz.y * 0.4 and _stick["finger"] == -99:
				_stick = {"finger": e.index, "home": e.position, "knob": e.position}
			elif _cam_finger == -99:
				_cam_finger = e.index
				_cam_last = e.position
		else:
			if e.index == _stick["finger"]:
				_stick = {"finger": -99, "home": Vector2.ZERO, "knob": Vector2.ZERO}
				touch_move = Vector2.ZERO
			if e.index == _cam_finger:
				_cam_finger = -99
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == _stick["finger"]:
			var off := (d.position - (_stick["home"] as Vector2)).limit_length(78.0)
			_stick["knob"] = (_stick["home"] as Vector2) + off
			touch_move = off / 78.0
		elif d.index == _cam_finger:
			cam_yaw -= (d.position.x - _cam_last.x) * 0.008
			_cam_last = d.position


func _make_panel(title: String, sub: String, col: Color, lines: Array, buttons: Array) -> void:
	_close_panel()
	var root := ColorRect.new()
	root.color = Color(0, 0, 0, 0.72)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui.add_child(root)
	_panel = root
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 8)
	box.custom_minimum_size = Vector2(560, 0)
	box.position -= Vector2(280, 220)
	root.add_child(box)
	var all := [[title, 36, col]]
	if sub != "":
		all.append([sub, 17, Color(0.9, 0.9, 0.9)])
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
		bt.custom_minimum_size = Vector2(340, 44)
		bt.add_theme_font_size_override("font_size", 18)
		bt.pressed.connect(b[1])
		bt.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(bt)
		if first == null:
			first = bt
	if first != null:
		first.call_deferred("grab_focus")


func _close_panel() -> void:
	if _panel != null:
		_panel.queue_free()
		_panel = null


# ============================================================
# AUTOPLAY (tests): teleports to each part / pillar
# ============================================================
func _bot(delta: float) -> void:
	_bot_t -= delta
	if _bot_t > 0.0:
		return
	_bot_t = 0.2
	if phase == "bench":
		for i in 4:
			if slots[i] == "" and int(inv[String(SewerWorld.PARTS[i])]) > 0:
				_slot(i)
				return
		if not slots.has(""):
			_seal()
		elif charges < 3:
			_close_bench()
		return
	if mode == "gather":
		var need_parts := false
		for p: String in SewerWorld.PARTS:
			if int(inv[p]) + charges < 3:
				need_parts = true
		if need_parts:
			for i in world.items.size():
				var it: Dictionary = world.items[i]
				if not bool(it["taken"]):
					ag.position = (it["pos"] as Vector3) + Vector3(0.3, 0, 0.3)
					_take(i)
					return
		ag.position = world.bench + Vector3(0, 0, 1.2)
		_open_bench()
		return
	if phase == "fuse":
		ag.position = world.start_pos
		return
	for i in world.pillars.size():
		if not bool(world.pillars[i]["done"]):
			ag.position = world.pillars[i]["pos"]
			_plant(i)
			return
