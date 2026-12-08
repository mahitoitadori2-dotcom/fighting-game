class_name BellyScenes
extends RefCounted
## BELLY OF THE MONSTROSITY film "belly_reveal" (before level 174), painted by StoryCutscene._paint_2d
## (lore by the user, 2026-12-06):
##   0.0-3.2   back in the sewers - the ground breaks under them; the three heroes cling to the edge
##   3.2-7.4   a figure walks slowly out of the dark to the edge, into the light of the fire - still black
##   7.6       "Not so strong now, huh?"  (audio/voice/figure_not_so_strong.wav)
##   9.0-11.2  the second figure comes; they pull the heroes up
##   11.6      an EXPLOSION behind them - the light shows who they are: green + gold, silver + blue
##   13.0-16   the two of them, grinning

const LEN := 16.0
const LINE_AT := 7.6
const BOOM_AT := 11.6


static func paint(c: CanvasItem, kind: String, sz: Vector2, k: float, t: float) -> void:
	if kind != "belly_reveal":
		return
	var edge_y := sz.y * 0.56
	var edge_x := sz.x * 0.62                       # The break: floor to the left, the drop to the right
	var lit := k >= BOOM_AT
	# The sewer behind (darker before the explosion, warm after)
	_grad(c, sz, Color(0.03, 0.04, 0.03), Color(0.08, 0.10, 0.07))
	for r in 12:
		var y := sz.y * 0.04 * float(r)
		var off := 0.0 if r % 2 == 0 else 36.0
		var x := -off
		while x < sz.x:
			c.draw_rect(Rect2(x + 2, y + 2, 68, sz.y * 0.04 - 4), Color(0.12, 0.13, 0.10))
			x += 72.0
	# The fire on the left (its light makes a warm circle the figure walks into)
	var fire := Vector2(sz.x * 0.22, edge_y)
	var fl := 1.0 + 0.08 * sin(t * 13.0) + 0.05 * sin(t * 7.0)
	c.draw_circle(fire + Vector2(0, -30), 280.0 * fl, Color(1.0, 0.5, 0.15, 0.07))
	c.draw_circle(fire + Vector2(0, -30), 160.0 * fl, Color(1.0, 0.55, 0.2, 0.09))
	for i in 3:
		c.draw_line(fire + Vector2(-30 + 30 * i, 0), fire + Vector2(-10 + 10 * i, -14), Color(0.25, 0.15, 0.08), 7.0)
	_flame(c, fire, 30.0 * fl, t)
	# The floor and the broken edge
	var floor_pts := PackedVector2Array([Vector2(0, edge_y), Vector2(edge_x, edge_y)])
	var crack := clampf((k - 0.4) / 1.6, 0.0, 1.0)
	for i in 6:
		floor_pts.append(Vector2(edge_x - 10.0 + 14.0 * sin(float(i) * 2.3), edge_y + 40.0 * float(i)))
	floor_pts.append(Vector2(edge_x - 40.0, sz.y))
	floor_pts.append(Vector2(0, sz.y))
	c.draw_colored_polygon(floor_pts, Color(0.16, 0.17, 0.13))
	c.draw_line(Vector2(0, edge_y), Vector2(edge_x, edge_y), Color(0.32, 0.34, 0.26), 4.0)
	# Before the break: the floor still reaches across (falling chunks while it breaks)
	if crack < 1.0:
		var fall := crack * crack * sz.y * 0.9
		for i in 5:
			var w := (sz.x - edge_x) / 5.0
			var cx := edge_x + w * float(i)
			var dy := fall * (0.6 + 0.12 * float(i))
			c.draw_rect(Rect2(cx, edge_y + dy, w - 4, 40), Color(0.16, 0.17, 0.13))
	else:
		# The drop: deep dark, glowing acid far below
		c.draw_rect(Rect2(edge_x, edge_y, sz.x - edge_x, sz.y - edge_y), Color(0.01, 0.02, 0.01))
		c.draw_rect(Rect2(edge_x, sz.y * 0.94, sz.x - edge_x, sz.y * 0.06), Color(0.45, 0.70, 0.10, 0.5))
	# THE HEROES: falling, then hanging from the edge, then pulled up
	var heroes := _heroes()
	var hang := clampf((k - 1.4) / 0.5, 0.0, 1.0)
	var pull := clampf((k - 9.6) / 1.4, 0.0, 1.0)
	for i in heroes.size():
		var hx := edge_x + 34.0 + float(i) * 70.0 - 210.0 * pull
		var hy := edge_y + 150.0 * hang * (1.0 - pull) + 6.0 * sin(t * 3.0 + float(i)) * (1.0 - pull)
		if k < 1.4:
			hy = edge_y - 20.0 + maxf(0.0, k - 0.9) * 340.0
			hx = edge_x - 120.0 + float(i) * 90.0
		c.draw_set_transform(Vector2(hx, hy), 0.0, Vector2(0.62, 0.62))
		var art: Script = heroes[i]
		art.call("draw_portrait", c, t + float(i))
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if hang >= 1.0 and pull < 1.0:                    # Hands gripping the edge
			for s in [-1.0, 1.0]:
				var hand := Vector2(hx + 14.0 * s - 210.0 * 0.0, edge_y + 2.0)
				c.draw_line(Vector2(hx + 10.0 * s, hy - 62.0), hand, Color(0.05, 0.05, 0.05), 6.0)
				c.draw_circle(hand, 6.0, Color(0.05, 0.05, 0.05))
	# THE FIGURES: the first walks slowly from the dark into the firelight, the second follows
	var walk1 := clampf((k - 3.2) / 4.2, 0.0, 1.0)
	var f1 := Vector2(lerpf(-60.0, edge_x - 60.0, _ease(walk1)), edge_y)
	var walk2 := clampf((k - 9.0) / 1.2, 0.0, 1.0)
	var f2 := Vector2(lerpf(-60.0, edge_x - 150.0, _ease(walk2)), edge_y)
	var pose1 := "idle"
	if k >= 9.6 and k < 11.2:
		pose1 = "plant"                                   # Reaching down to pull them up
	elif k >= 13.0:
		pose1 = "cheer"
	_figure(c, f1, "jester", not lit, pose1, t, walk1 > 0.0 and walk1 < 1.0)
	if walk2 > 0.0:
		_figure(c, f2, "joker", not lit, "plant" if k >= 9.6 and k < 11.2 else "idle", t, walk2 < 1.0)
	# The line (the voice plays at LINE_AT; StoryCutscene shows it as a caption too)
	if k >= LINE_AT and k < LINE_AT + 2.6:
		var a := clampf((k - LINE_AT) / 0.3, 0.0, 1.0) * clampf((LINE_AT + 2.6 - k) / 0.4, 0.0, 1.0)
		FighterArt.label(c, f1 + Vector2(0, -190), "\"Not so strong now, huh?\"", 26, Color(1, 1, 1, a))
	# The EXPLOSION behind them: a flash, then a fireball far back
	if k >= BOOM_AT - 0.1:
		var e := clampf((k - BOOM_AT) / 1.6, 0.0, 1.0)
		var bc := Vector2(sz.x * 0.12, sz.y * 0.30)
		c.draw_circle(bc, 60.0 + 220.0 * e, Color(1.0, 0.55, 0.15, 0.35 * (1.0 - e)))
		c.draw_circle(bc, 30.0 + 120.0 * e, Color(1.0, 0.85, 0.4, 0.5 * (1.0 - e)))
		var flash := 1.0 - clampf((k - BOOM_AT) / 0.5, 0.0, 1.0)
		if flash > 0.0:
			c.draw_rect(Rect2(Vector2.ZERO, sz), Color(1.0, 0.95, 0.8, flash * 0.9))


static func _figure(c: CanvasItem, pos: Vector2, kind: String, shadow: bool, pose: String, t: float, walking: bool) -> void:
	c.draw_set_transform(pos, 0.0, Vector2(1.0, 1.0))
	PranksterArt.draw(c, kind, {"t": t, "ph": t * 4.0 if walking else 0.0, "floor": true, "pose": pose, "pose_k": 1.0, "shadow": shadow})
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The three heroes' art: the Warrior, the Architect, the Nightmare Lord.
static func _heroes() -> Array:
	return [WarriorArt, ArchitectArt, FireLordArt]


static func _ease(x: float) -> float:
	return x * x * (3.0 - 2.0 * x)


static func _grad(c: CanvasItem, sz: Vector2, top: Color, bottom: Color) -> void:
	c.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(sz.x, 0), Vector2(sz.x, sz.y), Vector2(0, sz.y)]),
		PackedColorArray([top, top, bottom, bottom]))


static func _flame(c: CanvasItem, p: Vector2, s: float, t: float) -> void:
	var w := 4.0 * sin(t * 11.0)
	c.draw_colored_polygon(PackedVector2Array([p + Vector2(-s, 0), p + Vector2(-s * 0.5 + w, -s * 1.5), p + Vector2(w, -s * 2.4), p + Vector2(s * 0.5 + w, -s * 1.4), p + Vector2(s, 0)]), Color(1.0, 0.45, 0.10))
	c.draw_colored_polygon(PackedVector2Array([p + Vector2(-s * 0.5, 0), p + Vector2(w * 0.5, -s * 1.5), p + Vector2(s * 0.5, 0)]), Color(1.0, 0.85, 0.35))
