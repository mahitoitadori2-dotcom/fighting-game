class_name StealthHud
extends CanvasLayer
## THE NEED FOR FREEDOM: the HUD of the stealth levels. Targets / objectives (top left), the map +
## your disguise and status (top right), health and kit (bottom left), what USE would do (bottom
## middle), suspicion meters and words over people's heads, big messages, the 158 shutdown prompt
## and escape timer, the TOUCH controls (phones), and the PAUSE / RESULTS / FAILED panels.

const TOUCH_BTNS := [
	["use", "USE", Vector2(-100, -105), 54.0],
	["subdue", "SUBDUE", Vector2(-215, -70), 40.0],
	["kill", "KILL", Vector2(-95, -225), 40.0],
	["clothes", "CLOTHES", Vector2(-205, -175), 34.0],
	["throw", "THROW", Vector2(-305, -60), 32.0],
	["sneak", "SNEAK", Vector2(-300, -150), 32.0],
	["switch", "SWITCH", Vector2(-190, -275), 34.0],
]

var land: StealthLand
var _painter: Control
var _panel: Control
var _msg := {}
var _msg_t := 0.0
var _toast := ""
var _toast_t := 0.0
var _flash := 0.0
var _t := 0.0
var _stick := {"finger": -99, "home": Vector2.ZERO, "knob": Vector2.ZERO}
var _cam_finger := -99
var _cam_last := Vector2.ZERO
var _pressed := {}                        # touch finger -> button id (lit)


func _ready() -> void:
	layer = 15
	process_mode = Node.PROCESS_MODE_ALWAYS
	_painter = Control.new()
	_painter.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_painter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_painter)
	_painter.draw.connect(_paint)


func message(title: String, sub: String, col: Color) -> void:
	_msg = {"title": title, "sub": sub, "col": col}
	_msg_t = 3.2


func toast(s: String) -> void:
	_toast = s
	_toast_t = 2.2


func flash() -> void:
	_flash = 0.35


func _process(delta: float) -> void:
	_t += delta
	_msg_t -= delta
	_toast_t -= delta
	_flash = maxf(0.0, _flash - delta)
	_painter.queue_redraw()


func _touch_on() -> bool:
	return MatchSettings.touch_enabled()


# ============================================================
# DRAWING
# ============================================================
func _paint() -> void:
	if land == null or land.active == null:
		return
	var c := _painter
	var sz := c.size
	if _flash > 0.0:
		c.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.8, 0.0, 0.0, _flash * 0.6))
	_paint_people(c)
	# ---- Top left: targets / objectives
	var y := 34.0
	if land.finale:
		FighterArt.label(c, Vector2(22, y), "OPERATION: TAKEDOWN", 18, Color(1.0, 0.8, 0.3), false)
		y += 26.0
		var objs := [["A GRADE CONTROLLER'S KEYCARD", land.team_card],
			["THE LIVER KEYS  %d / 3" % land._keys_held(), land._keys_held() >= 3],
			["THE LIVER  (all three in its room)", land.phase in ["press", "escape", "results"]]]
		for o: Array in objs:
			var done := bool(o[1])
			FighterArt.label(c, Vector2(22, y), ("[X]  " if done else "[ ]  ") + String(o[0]), 15, Color(0.6, 1.0, 0.6) if done else Color(0.92, 0.92, 0.92), false)
			y += 22.0
	else:
		FighterArt.label(c, Vector2(22, y), "TARGETS", 18, Color(1.0, 0.4, 0.35), false)
		y += 26.0
		for n in land.npcs:
			if not n.target:
				continue
			var dead := n.down == "dead"
			FighterArt.label(c, Vector2(22, y), ("X  " if dead else "o  ") + n.npc_name, 16, Color(0.5, 0.5, 0.5) if dead else Color(1, 1, 1), false)
			FighterArt.label(c, Vector2(48, y + 17), n.title, 12, Color(0.7, 0.7, 0.75, 0.8 if not dead else 0.4), false)
			y += 40.0
		if land.targets_left == 0:
			FighterArt.label(c, Vector2(22, y), "EXIT: THE DECONTAMINATION DOOR", 15, Color(0.4, 1.0, 0.5), false)
	# ---- Top right: the map, the disguise, the status
	var mw := 210.0
	var ww := float(land.world.gw) * StealthWorld.RW
	var wd := float(land.world.gh) * StealthWorld.RD
	var s := mw / ww
	var mh := wd * s
	var mo := Vector2(sz.x - mw - 20.0, 20.0)
	c.draw_rect(Rect2(mo - Vector2(4, 4), Vector2(mw + 8, mh + 8)), Color(0, 0, 0, 0.55))
	for r in land.world.rooms:
		var rr: Rect2 = r["rect"]
		var col: Color = StealthWorld.ACCESS_COL[int(r["access"])]
		if int(r["id"]) == land.world.liver_room:
			col = Color(1.0, 0.3, 0.25)
		c.draw_rect(Rect2(mo + rr.position * s + Vector2(1, 1), rr.size * s - Vector2(2, 2)), Color(col.r, col.g, col.b, 0.22))
	for w in land.world.walls:
		c.draw_rect(Rect2(mo + w.position * s, (w.size * s).max(Vector2(1.2, 1.2))), Color(0.75, 0.7, 0.9, 0.7))
	for k: int in land.world.locked:
		var lr: Rect2 = land.world.locked[k]
		c.draw_rect(Rect2(mo + lr.position * s, (lr.size * s).max(Vector2(2, 2))), Color(1.0, 0.25, 0.2))
	for it in land.world.items:
		if String(it["kind"]) == "liver_key" and not bool(it["taken"]):
			var ip: Vector3 = it["pos"]
			c.draw_circle(mo + Vector2(ip.x, ip.z) * s, 3.0, Color(1.0, 0.85, 0.3))
	var see_all := land.active.who == "architect"
	for n in land.npcs:
		if n.hidden_body:
			continue
		var np := mo + Vector2(n.position.x, n.position.z) * s
		var near := n.position.distance_to(land.active.position) < 14.0
		if n.target and n.awake():
			c.draw_circle(np, 3.6, Color(1.0, 0.2, 0.2))
		elif near or see_all:
			var nc := Color(0.6, 0.4, 1.0) if n.is_guard() else Color(0.8, 0.8, 0.8)
			if n.state == "combat":
				nc = Color(1.0, 0.2, 0.2)
			if not n.awake():
				nc = Color(0.4, 0.4, 0.4)
			c.draw_circle(np, 2.4, nc)
	if not land.finale:
		var ep := mo + Vector2(land.world.exit_pos.x, land.world.exit_pos.z) * s
		c.draw_rect(Rect2(ep - Vector2(3, 5), Vector2(6, 10)), Color(0.4, 1.0, 0.5) if land.targets_left == 0 else Color(0.5, 0.5, 0.5))
	for ag in land.agents:
		var ap := mo + Vector2(ag.position.x, ag.position.z) * s
		var f := Vector2(ag.facing.x, ag.facing.z) * 7.0
		var pc := Color(1, 1, 1) if ag == land.active else Color(0.6, 0.9, 1.0, 0.8)
		c.draw_colored_polygon(PackedVector2Array([ap + f, ap + Vector2(-f.y, f.x) * 0.55 - f * 0.4, ap - Vector2(-f.y, f.x) * 0.55 - f * 0.4]), pc)
	var sy := mo.y + mh + 26.0
	var ag2 := land.active
	var role := StealthData.role_name(ag2.disguise)                # (Right-aligned under the map: it used to start AT its right edge, off the screen)
	FighterArt.label(c, Vector2(mo.x + mw - ThemeDB.fallback_font.get_string_size(role, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x, sy), role, 15, Color(0.85, 0.8, 1.0), false)
	var st := _status()
	FighterArt.label(c, Vector2(mo.x, sy + 22.0), String(st[0]), 16, st[1], false)
	# ---- Bottom left: health + kit
	var by := sz.y - 34.0
	if _touch_on():
		by = sz.y - 250.0
	c.draw_rect(Rect2(22, by - 14, 180, 10), Color(0, 0, 0, 0.6))
	c.draw_rect(Rect2(22, by - 14, 180.0 * ag2.hp / ag2.max_hp, 10), Color(0.85, 0.2, 0.2).lerp(Color(0.4, 0.9, 0.5), ag2.hp / ag2.max_hp))
	var kit := String(StealthData.WEAPONS[ag2.weapon]["name"])
	if StealthData.WEAPONS[ag2.weapon].has("ammo"):
		kit += " (%d)" % ag2.ammo
	for k in ["coins", "vial", "radio"]:
		if int(ag2.inv.get(k, 0)) > 0:
			kit += "   %s x%d" % [String(StealthData.PROPS[k]["name"]), int(ag2.inv[k])]
	if ag2.has_key:
		kit += "   LIVER KEY"
	if land.team_card:
		kit += "   KEYCARD"
	FighterArt.label(c, Vector2(22, by + 12), kit, 14, Color(0.9, 0.9, 0.9), false)
	if land.finale:
		FighterArt.label(c, Vector2(22, by - 26), StealthData.CHARACTERS[ag2.who]["name"], 14, Color(0.6, 0.9, 1.0), false)
	# ---- Bottom middle: what USE would do
	var opt := land.use_option()
	if String(opt[0]) != "":
		var key := "E" if land.device == "kb" else ("A" if land.device == "pad" else "USE")
		FighterArt.label(c, Vector2(sz.x * 0.5, sz.y - 70.0), "[%s]  %s" % [key, String(opt[0])], 18, Color(1, 1, 1, 0.95) if (opt[1] as Callable).is_valid() else Color(1.0, 0.6, 0.5, 0.9))
	if _toast_t > 0.0:
		FighterArt.label(c, Vector2(sz.x * 0.5, sz.y - 104.0), _toast, 15, Color(1.0, 0.85, 0.5, clampf(_toast_t * 2.0, 0.0, 1.0)))
	# ---- Middle: messages
	if _msg_t > 0.0 and not _msg.is_empty():
		var a := clampf(_msg_t * 1.5, 0.0, 1.0)
		var mc: Color = _msg["col"]
		c.draw_rect(Rect2(0, sz.y * 0.2 - 40, sz.x, 78), Color(0, 0, 0, 0.45 * a))
		FighterArt.label(c, Vector2(sz.x * 0.5, sz.y * 0.2), String(_msg["title"]), 34, Color(mc.r, mc.g, mc.b, a))
		FighterArt.label(c, Vector2(sz.x * 0.5, sz.y * 0.2 + 28), String(_msg["sub"]), 16, Color(1, 1, 1, a))
	# ---- 158: the escape timer and the shutdown prompt
	if land.phase == "escape":
		FighterArt.label(c, Vector2(sz.x * 0.5, 64), "%02d" % int(ceil(maxf(0.0, land.escape_t))), 48, Color(0.7, 1.0, 0.4) if land.escape_t > 10.0 else Color(1.0, 0.3, 0.2))
	if land.phase == "press":
		_paint_press(c, sz)
	if _touch_on() and land.phase in ["play", "escape"]:
		_paint_touch(c, sz)


func _status() -> Array:
	var ag := land.active
	for n in land.npcs:
		if n.state == "combat":
			return ["HUNTED", Color(1.0, 0.2, 0.2)]
	if ag.hidden():
		return ["HIDDEN", Color(0.4, 1.0, 0.5)]
	if ag.blend_i >= 0:
		return ["BLENDING IN", Color(0.4, 1.0, 0.8)]
	if land.world.access_at(ag.position) > StealthData.access_of(ag.disguise):
		return ["TRESPASSING", Color(1.0, 0.6, 0.2)]
	for n in land.npcs:
		if n.state == "search":
			return ["SEARCHING", Color(1.0, 0.8, 0.3)]
	if land.compromised:
		return ["COMPROMISED", Color(1.0, 0.45, 0.35)]
	if ag.sneaking:
		return ["SNEAKING", Color(0.75, 0.75, 0.9)]
	return ["", Color.WHITE]


func _paint_people(c: Control) -> void:
	var cam := land.stage.camera
	for n in land.npcs:
		if not n.awake() or not n.visible:
			continue
		var head := n.global_position + Vector3(0, 2.35, 0)
		if cam.is_position_behind(head):
			continue
		var p := cam.unproject_position(head)
		if n.state == "combat":
			FighterArt.label(c, p, "!", 30, Color(1.0, 0.2, 0.2))
		elif n.state == "confront" or n.state == "search":
			FighterArt.label(c, p, "?", 26, Color(1.0, 0.7, 0.2))
		elif n.suspicion > 0.03:
			c.draw_arc(p - Vector2(0, 8), 11.0, -PI * 0.5, -PI * 0.5 + TAU * n.suspicion, 20, Color(1.0, 1.0 - n.suspicion * 0.7, 0.3), 4.0, true)
		if n.say_t > 0.0 and n.say_text != "":
			FighterArt.label(c, p - Vector2(0, 24), n.say_text, 14, Color(0.85, 0.75, 1.0, clampf(n.say_t, 0.0, 1.0)))


func _paint_press(c: Control, sz: Vector2) -> void:
	c.draw_rect(Rect2(Vector2.ZERO, sz), Color(0, 0, 0, 0.35))
	var glyphs := ["A", "W", "N"] if land.device == "kb" else (["A", "X", "B"] if land.device == "pad" else ["A", "W", "N"])
	FighterArt.label(c, Vector2(sz.x * 0.5, sz.y * 0.34), "IMMEDIATE SHUTDOWN", 30, Color(1.0, 0.3, 0.25))
	for i in 3:
		var p := Vector2(sz.x * 0.5 + (float(i) - 1.0) * 150.0, sz.y * 0.55)
		var lit := land.press_set.has(i)
		c.draw_circle(p, 56.0, Color(1.0, 0.85, 0.3, 0.9) if lit else Color(0.1, 0.1, 0.14, 0.85))
		c.draw_arc(p, 56.0, 0.0, TAU, 40, Color(1.0, 0.85, 0.3), 3.0, true)
		FighterArt.label(c, p + Vector2(0, 14), String(glyphs[i]), 44, Color(0.1, 0.05, 0.0) if lit else Color(1, 1, 1))


## The touch layout: a joystick (bottom left) and round buttons (bottom right).
func _touch_buttons(sz: Vector2) -> Array:
	var out: Array = []
	for b: Array in TOUCH_BTNS:
		if String(b[0]) == "switch" and not land.finale:
			continue
		out.append([String(b[0]), String(b[1]), sz + (b[2] as Vector2), float(b[3])])
	out.append(["pause", "II", Vector2(sz.x * 0.5, 34), 24.0])
	return out


func _paint_touch(c: Control, sz: Vector2) -> void:
	var home := Vector2(140, sz.y - 140)
	if _stick["finger"] != -99:
		home = _stick["home"]
	c.draw_circle(home, 78.0, Color(1, 1, 1, 0.12))
	c.draw_arc(home, 78.0, 0.0, TAU, 40, Color(1, 1, 1, 0.3), 2.0, true)
	var knob: Vector2 = _stick["knob"] if _stick["finger"] != -99 else home
	c.draw_circle(knob, 34.0, Color(1, 1, 1, 0.35))
	for b: Array in _touch_buttons(sz):
		var lit := _pressed.values().has(String(b[0]))
		c.draw_circle(b[2], float(b[3]), Color(1, 1, 1, 0.42 if lit else 0.18))
		c.draw_arc(b[2], float(b[3]), 0.0, TAU, 32, Color(1, 1, 1, 0.45), 2.0, true)
		FighterArt.label(c, (b[2] as Vector2) + Vector2(0, 5), String(b[1]), 12 if float(b[3]) < 40.0 else 15, Color(1, 1, 1, 0.9))


func _input(event: InputEvent) -> void:
	if land == null or not _touch_on() or _panel != null:
		return
	var sz := _painter.size
	if event is InputEventScreenTouch:
		var e := event as InputEventScreenTouch
		land.device = "touch"
		if land.phase == "press" and e.pressed:
			for i in 3:
				if e.position.distance_to(Vector2(sz.x * 0.5 + (float(i) - 1.0) * 150.0, sz.y * 0.55)) < 60.0:
					land.press_glyph(i)
			return
		if land.phase not in ["play", "escape"]:
			return
		if e.pressed:
			for b: Array in _touch_buttons(sz):
				if e.position.distance_to(b[2]) < float(b[3]) + 6.0:
					_pressed[e.index] = String(b[0])
					if String(b[0]) == "pause":
						open_pause()
					else:
						land.do_action(String(b[0]))
					get_viewport().set_input_as_handled()
					return
			if e.position.x < sz.x * 0.45 and e.position.y > sz.y * 0.4 and _stick["finger"] == -99:
				_stick = {"finger": e.index, "home": e.position, "knob": e.position}
			elif _cam_finger == -99:
				_cam_finger = e.index
				_cam_last = e.position
		else:
			_pressed.erase(e.index)
			if e.index == _stick["finger"]:
				_stick = {"finger": -99, "home": Vector2.ZERO, "knob": Vector2.ZERO}
				land.touch_move = Vector2.ZERO
			if e.index == _cam_finger:
				_cam_finger = -99
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == _stick["finger"]:
			var home: Vector2 = _stick["home"]
			var off := (d.position - home).limit_length(78.0)
			_stick["knob"] = home + off
			land.touch_move = off / 78.0
		elif d.index == _cam_finger:
			land.cam_yaw -= (d.position.x - _cam_last.x) * 0.008
			_cam_last = d.position


# ============================================================
# PANELS (pause / results / failed)
# ============================================================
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
	box.position -= Vector2(260, 200)
	root.add_child(box)
	var t := Label.new()
	t.text = title
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 40)
	t.add_theme_color_override("font_color", col)
	box.add_child(t)
	if sub != "":
		var su := Label.new()
		su.text = sub
		su.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		su.add_theme_font_size_override("font_size", 18)
		box.add_child(su)
	for l: Array in lines:
		var ll := Label.new()
		ll.text = String(l[0])
		ll.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ll.add_theme_font_size_override("font_size", int(l[1]))
		ll.add_theme_color_override("font_color", l[2])
		box.add_child(ll)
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


func close_panel() -> void:
	if _panel != null:
		_panel.queue_free()
		_panel = null


func open_pause() -> void:
	if _panel != null:
		return
	get_tree().paused = true
	_make_panel("PAUSED", String(land.level.get("title", "")), Color(0.75, 0.6, 1.0), [], [
		["RESUME", _resume],
		["RESTART THE MISSION", land.retry],
		["BACK TO THE BOARD", land.quit_to_board]])


func _resume() -> void:
	close_panel()
	get_tree().paused = false


func _unhandled_input(event: InputEvent) -> void:
	if _panel != null and land.phase in ["play", "escape"] and (event.is_action_pressed("st_pause") or event.is_action_pressed("ui_cancel")):
		close_panel()
		get_tree().paused = false
		get_viewport().set_input_as_handled()


func show_results() -> void:
	var sa := land.silent_assassin()
	var lines: Array = []
	if sa:
		lines.append(["SILENT ASSASSIN", 30, Color(1.0, 0.85, 0.3)])
	lines.append(["TIME  %d:%02d" % [int(land.time_spent / 60.0), int(land.time_spent) % 60], 18, Color(0.9, 0.9, 0.9)])
	lines.append(["COMPROMISED: %s" % ("YES" if land.compromised else "NO"), 16, Color(0.85, 0.85, 0.85)])
	lines.append(["BODIES FOUND: %d" % land.bodies_found, 16, Color(0.85, 0.85, 0.85)])
	lines.append(["OTHER KILLS: %d" % land.non_target_kills, 16, Color(0.85, 0.85, 0.85)])
	lines.append(["ACCIDENTS: %d" % land.accidents, 16, Color(0.85, 0.85, 0.85)])
	_make_panel("MISSION COMPLETE", String(land.level.get("title", "")), Color(0.5, 1.0, 0.55), lines, [["CONTINUE", land.finish_level]])
	if StoryManager.autoplay:
		land.finish_level()


func show_failed(title: String, sub: String) -> void:
	_make_panel(title, sub, Color(1.0, 0.3, 0.25), [["MISSION FAILED", 20, Color(1.0, 0.5, 0.45)]],
		[["RETRY", land.retry], ["BACK TO THE BOARD", land.quit_to_board]])
