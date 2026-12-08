extends Control
## MAP CATALOGUE: every map in the game as a clickable card (still-picture thumbnail, name,
## where it comes from). Click / tap a card (or Enter on it) to SHOW the map: a big still
## picture with its description, and buttons to pick it for Versus:
##   SELECT ARENA   - it becomes the Versus arena, back to the Main Menu
##   FIGHT HERE     - pick it and go straight to the pre-fight screen
##   CLOSE          - back to the catalogue
## Opened from the Main Menu (MAP CATALOGUE, or the arena's CHANGE button).
## FILTER ROW under the title: ALL, or one part of the game (Versus, each Colosseum, the Boss Extensions,
## DemiLand, The True Hunt...). The pick is remembered while the game runs. Q / E (or the shoulder
## buttons) step through the parts.

const CARD := Vector2i(224, 126)

var _grid: GridContainer
var _detail: Control
var _first: Button
var _count: Label
var _chips: Array = []                  # [Button, group]
static var filter := ""                  # "" = ALL, else a MapCatalog.group_of() name


func _ready() -> void:
	SoundManager.play_music("menu")
	_build()
	if _first != null:
		UiStyle.focus_later(_first)


func _build() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 18)
	add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	margin.add_child(col)

	var header := HBoxContainer.new()
	col.add_child(header)
	var back := UiStyle.make_button("< BACK", Vector2(150, 50), 22)
	back.pressed.connect(_go_back)
	header.add_child(back)
	var title := UiStyle.label("MAP CATALOGUE", 40)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	_count = UiStyle.label("", 18, UiStyle.TEXT_DIM, 4)
	_count.custom_minimum_size = Vector2(150, 0)
	header.add_child(_count)
	col.add_child(_filter_row())

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	_grid = GridContainer.new()
	_grid.add_theme_constant_override("h_separation", 14)
	_grid.add_theme_constant_override("v_separation", 14)
	center.add_child(_grid)
	_grid.columns = maxi(1, int((get_viewport_rect().size.x - 40.0) / float(CARD.x + 30)))
	if filter != "" and not MapCatalog.groups().has(filter):
		filter = ""
	_fill_grid()


## The chips: ALL + one per part of the game, in a row that scrolls sideways (phones).
func _filter_row() -> Control:
	var sc := ScrollContainer.new()
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size = Vector2(0, 50)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	sc.add_child(row)
	_chips.clear()
	for g: String in [""] + MapCatalog.groups():
		var n := 0
		for e in MapCatalog.entries():
			if g == "" or MapCatalog.group_of(e) == g:
				n += 1
		var b := UiStyle.make_button("%s  %d" % ["ALL" if g == "" else g, n], Vector2(0, 40), 14)
		b.pressed.connect(_set_filter.bind(g))
		row.add_child(b)
		_chips.append([b, g])
	_paint_chips()
	return sc


func _paint_chips() -> void:
	for c: Array in _chips:
		var on := String(c[1]) == filter
		(c[0] as Button).add_theme_stylebox_override("normal", UiStyle.button_box(UiStyle.PANEL, UiStyle.ACCENT_GREEN if on else UiStyle.INK))
		(c[0] as Button).add_theme_color_override("font_color", UiStyle.ACCENT_GREEN if on else UiStyle.TEXT)


func _set_filter(g: String) -> void:
	if g == filter:
		return
	filter = g
	SoundManager.play_sfx("ui_move", -8.0)
	_paint_chips()
	_fill_grid()
	if _first != null:
		UiStyle.focus_later(_first)


## Q / E: the previous / next part.
func step_filter(d: int) -> void:
	var all: Array = [""] + MapCatalog.groups()
	_set_filter(String(all[posmod(all.find(filter) + d, all.size())]))


## The cards of the picked part (thumbnails already made come straight from the cache).
func _fill_grid() -> void:
	for c in _grid.get_children():
		c.queue_free()
	_first = null
	var n := 0
	for e in MapCatalog.entries():
		if filter != "" and MapCatalog.group_of(e) != filter:
			continue
		var card := _card(e)
		_grid.add_child(card)
		n += 1
		if _first == null:
			_first = card
	_count.text = "%d MAPS" % n


## One map card: a button with the thumbnail, the name and where the map comes from.
func _card(e: Dictionary) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(CARD.x + 16, CARD.y + 66)
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var picked := String(e["id"]) == ArenaManager.selected_arena
	b.add_theme_stylebox_override("normal", UiStyle.button_box(UiStyle.PANEL, UiStyle.ACCENT_GREEN if picked else UiStyle.INK))
	b.add_theme_stylebox_override("hover", UiStyle.button_box(UiStyle.PANEL.lightened(0.12), UiStyle.ACCENT_BLUE))
	b.add_theme_stylebox_override("focus", UiStyle.focus_ring(UiStyle.ACCENT_BLUE))
	b.add_theme_stylebox_override("pressed", UiStyle.button_box(UiStyle.PANEL.lightened(0.2), UiStyle.ACCENT_GREEN, true))
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 8
	v.offset_top = 8
	v.offset_right = -8
	v.offset_bottom = -6
	v.add_theme_constant_override("separation", 2)
	b.add_child(v)
	var open := Unlocks.map_open(e)
	if open:
		v.add_child(MapCatalog.make_preview(e, CARD))
	else:                                           # Not reached in Story Mode yet: a dark locked card
		var dark := ColorRect.new()
		dark.color = Color(0.05, 0.05, 0.07)
		dark.custom_minimum_size = Vector2(CARD)
		dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var lk := UiStyle.label("?", 54, UiStyle.TEXT_DIM, 4)
		lk.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		lk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lk.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lk.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dark.add_child(lk)
		v.add_child(dark)
	var nm := UiStyle.label((String(e["name"]).to_upper() if open else "???") + ("   (SELECTED)" if picked else ""), 15, UiStyle.ACCENT_GREEN if picked else UiStyle.TEXT, 3)
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nm.clip_text = true
	v.add_child(nm)
	var src := UiStyle.label(String(e["source"]) if open else Unlocks.map_hint(e), 12, UiStyle.TEXT_DIM, 2)
	src.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(src)
	if open:
		b.pressed.connect(_show_map.bind(e))
	else:
		b.pressed.connect(func() -> void: SoundManager.play_sfx("ui_back", -6.0))
	return b


# ============================================================
# BIG PREVIEW ("show the map")
# ============================================================
func _show_map(e: Dictionary) -> void:
	SoundManager.play_sfx("spawn", -6.0)
	if PlayRecords.add_to_set("maps_seen", String(e["id"])) >= 40:
		Achievements.unlock("map_tourist")
	if _detail != null:
		_detail.queue_free()
	_detail = Control.new()
	_detail.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_detail)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.82)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_detail.add_child(dim)
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 8)
	_detail.add_child(col)
	col.add_child(UiStyle.label(String(e["name"]).to_upper(), 36, UiStyle.TEXT, 8))
	col.add_child(UiStyle.label(String(e["source"]), 16, UiStyle.ACCENT_BLUE, 4))
	var vs := get_viewport_rect().size
	var w := int(minf(vs.x - 80.0, (vs.y - 250.0) * 16.0 / 9.0))
	var center := CenterContainer.new()
	col.add_child(center)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiStyle.box(UiStyle.INK, UiStyle.ACCENT_GREEN, 4, 4))
	center.add_child(frame)
	frame.add_child(MapCatalog.make_preview(e, Vector2i(w, int(float(w) * 9.0 / 16.0)), true))
	var desc := UiStyle.label(String(e["desc"]), 17, UiStyle.TEXT_DIM, 4)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(desc)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	col.add_child(row)
	var sel := UiStyle.make_button("SELECT ARENA", Vector2(240, 54), 20)
	sel.pressed.connect(func() -> void:
		ArenaManager.selected_arena = String(e["id"])
		_go_back())
	row.add_child(sel)
	var fight := UiStyle.make_button("FIGHT HERE", Vector2(220, 54), 20)
	fight.pressed.connect(func() -> void:
		ArenaManager.selected_arena = String(e["id"])
		get_tree().change_scene_to_file(CharacterRoster.PRE_FIGHT))
	row.add_child(fight)
	var close := UiStyle.make_button("CLOSE", Vector2(160, 54), 20)
	close.pressed.connect(_close_detail)
	row.add_child(close)
	UiStyle.focus_later(fight)


func _close_detail() -> void:
	if _detail != null:
		_detail.queue_free()
		_detail = null
	if _first != null:
		UiStyle.focus_later(_first)


func _unhandled_input(event: InputEvent) -> void:
	if _detail == null and event.is_pressed() and not event.is_echo():
		var k := event as InputEventKey
		var j := event as InputEventJoypadButton
		if (k != null and k.keycode == KEY_Q) or (j != null and j.button_index == JOY_BUTTON_LEFT_SHOULDER):
			step_filter(-1)
			get_viewport().set_input_as_handled()
			return
		if (k != null and k.keycode == KEY_E) or (j != null and j.button_index == JOY_BUTTON_RIGHT_SHOULDER):
			step_filter(1)
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()          # Before leaving: after a scene change there is no viewport
		if _detail != null:
			_close_detail()
		else:
			_go_back()


func _go_back() -> void:
	get_tree().change_scene_to_file(CharacterRoster.MAIN_MENU)


func _exit_tree() -> void:
	MapCatalog.clear_shots()                       # Free the pictures (memory)
