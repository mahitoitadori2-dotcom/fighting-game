class_name LoadoutScreen
extends CanvasLayer
## THE NEED FOR FREEDOM: before every level - the BRIEFING (who to kill, what they do) and the
## LOADOUT: who you play, your costume, your illegal weapon, your prop. START emits `chosen`.
## 158 (Operation: Takedown): all three go in; the briefing lists the operation's goals instead.

signal chosen(pick: Dictionary)

const OPP_HINT := {
	"drink": "OPPORTUNITY: a drink at the LOUNGE bar. Poisoned, it is just a heart that stopped.",
	"crate": "OPPORTUNITY: the cargo hoist in STORAGE. A loose chain, a heavy crate.",
	"vent": "OPPORTUNITY: the storm valve in the WORKSHOP, by the gauge they check.",
}

var land: StealthLand
var _rows := {}                          # row id -> {list, i, label, desc}
var _bg: ColorRect


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	var lvl: Dictionary = land.level
	var m: Dictionary = land.mission
	var last: Dictionary = StealthLand.last_pick
	_bg = ColorRect.new()
	_bg.color = Color(0.04, 0.03, 0.07, 0.94)
	_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_bg)
	var cols := HBoxContainer.new()
	cols.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cols.offset_left = 36
	cols.offset_right = -36
	cols.offset_top = 28
	cols.offset_bottom = -24
	cols.add_theme_constant_override("separation", 36)
	_bg.add_child(cols)
	# ---- Left: the briefing
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 6)
	cols.add_child(left)
	_text(left, "LEVEL %d  -  THE NEED FOR FREEDOM" % land.level_n, 15, Color(0.7, 0.6, 0.9))
	_text(left, String(lvl.get("title", "")), 34, Color(1, 1, 1))
	_text(left, String(lvl.get("intro", "")), 16, Color(0.8, 0.8, 0.85))
	_text(left, " ", 8, Color.WHITE)
	if land.finale:
		_text(left, "OPERATION: TAKEDOWN", 22, Color(1.0, 0.8, 0.3))
		for g in ["Take a KEYCARD from one of the three GRADE CONTROLLERS.", "Find the 3 LIVER KEYS - each of you carries one.",
				"Find THE LIVER behind the keycard door. All three of you in its control room.",
				"IMMEDIATE SHUTDOWN: the three keys turn together.", "Then 30 seconds to be somewhere nobody looks twice."]:
			_text(left, "-  " + String(g), 15, Color(0.92, 0.92, 0.92))
	else:
		_text(left, "TARGETS", 22, Color(1.0, 0.4, 0.35))
		for t: Dictionary in m.get("targets", []):
			_text(left, "%s  -  %s" % [String(t["name"]), String(t["title"])], 19, Color(1, 1, 1))
			_text(left, String(t["desc"]), 14, Color(0.82, 0.82, 0.86))
			if OPP_HINT.has(String(t.get("opp", ""))):
				_text(left, String(OPP_HINT[String(t["opp"])]), 13, Color(0.6, 0.9, 1.0))
			_text(left, " ", 4, Color.WHITE)
		var armed := float(m.get("armed", 0.0))
		_text(left, "THE GUARDS ARE UNARMED." if armed <= 0.0 else ("SOME GUARDS ARE ARMED." if armed < 0.5 else "MOST GUARDS ARE ARMED."), 15,
			Color(0.7, 1.0, 0.7) if armed <= 0.0 else Color(1.0, 0.6, 0.4))
	# ---- Right: the loadout
	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(430, 0)
	right.add_theme_constant_override("separation", 10)
	cols.add_child(right)
	_text(right, "LOADOUT", 26, Color(0.75, 0.6, 1.0))
	var whos: Array = StealthData.CHAR_ORDER.duplicate()
	var hero := String(lvl.get("hero", "architect"))
	if land.finale:
		_text(right, "THE TEAM: THE ARCHITECT, THE WARRIOR, THE NIGHTMARE LORD", 14, Color(0.6, 0.9, 1.0))
	else:
		_row(right, "who", "CHARACTER", whos, whos.find(String(last.get("who", hero))), StealthData.CHARACTERS, "perk")
	var costumes: Array = []
	for c in StealthData.COSTUME_ORDER:
		if StealthData.costume_open(String(c), land.level_n):
			costumes.append(c)
	_row(right, "costume", "COSTUME", costumes, costumes.find(String(last.get("costume", "employee"))), StealthData.COSTUMES, "desc")
	_row(right, "weapon", "ILLEGAL WEAPON", StealthData.WEAPON_ORDER, StealthData.WEAPON_ORDER.find(String(last.get("weapon", "dagger"))), StealthData.WEAPONS, "desc")
	_row(right, "prop", "PROP", StealthData.PROP_ORDER, StealthData.PROP_ORDER.find(String(last.get("prop", "coins"))), StealthData.PROPS, "desc")
	_text(right, " ", 8, Color.WHITE)
	var go := _button(right, "START THE MISSION", _start)
	_button(right, "BACK TO THE BOARD", land.quit_to_board)
	go.call_deferred("grab_focus")
	if StoryManager.autoplay:
		_start.call_deferred()


func _text(parent: Control, s: String, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = s
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	parent.add_child(l)
	return l


func _button(parent: Control, s: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = s
	b.custom_minimum_size = Vector2(0, 46)
	b.add_theme_font_size_override("font_size", 19)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _row(parent: Control, id: String, title: String, list: Array, start: int, table: Dictionary, desc_key: String) -> void:
	_text(parent, title, 14, Color(0.7, 0.7, 0.8))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	parent.add_child(h)
	var prev := Button.new()
	prev.text = "<"
	prev.custom_minimum_size = Vector2(46, 42)
	h.add_child(prev)
	var lab := Label.new()
	lab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.add_theme_font_size_override("font_size", 19)
	h.add_child(lab)
	var nxt := Button.new()
	nxt.text = ">"
	nxt.custom_minimum_size = Vector2(46, 42)
	h.add_child(nxt)
	var desc := _text(parent, "", 13, Color(0.75, 0.85, 0.95))
	_rows[id] = {"list": list, "i": maxi(0, start), "label": lab, "desc": desc, "table": table, "key": desc_key}
	prev.pressed.connect(_step.bind(id, -1))
	nxt.pressed.connect(_step.bind(id, 1))
	_show(id)


func _step(id: String, d: int) -> void:
	var r: Dictionary = _rows[id]
	var list: Array = r["list"]
	r["i"] = (int(r["i"]) + d + list.size()) % list.size()
	SoundManager.play_sfx("ui_move", -6.0)
	_show(id)


func _show(id: String) -> void:
	var r: Dictionary = _rows[id]
	var key := String((r["list"] as Array)[int(r["i"])])
	var e: Dictionary = (r["table"] as Dictionary)[key]
	(r["label"] as Label).text = String(e["name"])
	(r["desc"] as Label).text = String(e.get(String(r["key"]), ""))


func _val(id: String, fallback: String) -> String:
	if not _rows.has(id):
		return fallback
	var r: Dictionary = _rows[id]
	return String((r["list"] as Array)[int(r["i"])])


func _start() -> void:
	var p := {"who": _val("who", String(land.level.get("hero", "architect"))), "costume": _val("costume", "employee"),
		"weapon": _val("weapon", "dagger"), "prop": _val("prop", "coins")}
	if StoryManager.autoplay:
		p["weapon"] = "dagger"
	SoundManager.play_sfx("ui_confirm", -4.0)
	chosen.emit(p)
	queue_free()
