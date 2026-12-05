class_name MechBackdrops
extends RefCounted
## THE MECHANISTS backdrops: the Storm's prison, where the Warrior fights the other inmates.
## (Painted by HellBackground, which records them into one mesh: only draw_rect / draw_colored_polygon /
## draw_polygon / draw_line / draw_polyline / draw_circle / draw_arc.)
##   mech_cells   the cell block: two floors of barred cells, a walkway, red lamps, the Storm's black mass
##                seeping through the cracks
##   mech_yard    the yard: high walls, a watchtower, floodlights cutting through the Storm's dark sky
##   mech_pit     the pit: a sunken ring of concrete, crowds of inmates behind a fence, blood on the floor

const THEMES := ["mech_cells", "mech_yard", "mech_pit"]


static func handles(theme: String) -> bool:
	return THEMES.has(theme)


static func paint(p, theme: String, sz: Vector2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 15911
	match theme:
		"mech_cells":
			_grad(p, sz, Color(0.06, 0.05, 0.07), Color(0.16, 0.13, 0.13))
			_cells(p, sz, rng, sz.y * 0.10, sz.y * 0.36)
			p.draw_rect(Rect2(0, sz.y * 0.40, sz.x, sz.y * 0.025), Color(0.22, 0.22, 0.24))      # The upper walkway
			for i in 24:
				p.draw_line(Vector2(sz.x * float(i) / 23.0, sz.y * 0.40), Vector2(sz.x * float(i) / 23.0, sz.y * 0.36), Color(0.3, 0.3, 0.32), 2.0)
			_cells(p, sz, rng, sz.y * 0.44, sz.y * 0.74)
			_lamps(p, sz, Color(1.0, 0.2, 0.15))
			_seep(p, sz, rng)
		"mech_yard":
			_grad(p, sz, Color(0.04, 0.03, 0.07), Color(0.18, 0.13, 0.20))
			_storm_sky(p, sz, rng)
			p.draw_rect(Rect2(0, sz.y * 0.42, sz.x, sz.y * 0.4), Color(0.22, 0.21, 0.22))        # The wall
			for i in 18:
				var x := sz.x * float(i) / 17.0
				p.draw_line(Vector2(x, sz.y * 0.42), Vector2(x, sz.y * 0.82), Color(0.16, 0.15, 0.16), 2.0)
			for i in 40:                                                                            # Razor wire
				var x2 := sz.x * float(i) / 39.0
				p.draw_arc(Vector2(x2, sz.y * 0.41), sz.x * 0.013, PI, TAU, 8, Color(0.55, 0.55, 0.58), 2.0)
			_tower(p, Vector2(sz.x * 0.18, sz.y * 0.42), sz)
			_tower(p, Vector2(sz.x * 0.84, sz.y * 0.42), sz)
			for f: Array in [[0.18, 0.62], [0.84, 0.30]]:                                           # Floodlights
				var o := Vector2(sz.x * float(f[0]), sz.y * 0.16)
				p.draw_colored_polygon(PackedVector2Array([o, o + Vector2(sz.x * (float(f[1]) - float(f[0])) - 120, sz.y * 0.66), o + Vector2(sz.x * (float(f[1]) - float(f[0])) + 120, sz.y * 0.66)]), Color(1.0, 0.95, 0.75, 0.08))
			_seep(p, sz, rng)
		"mech_pit":
			_grad(p, sz, Color(0.05, 0.03, 0.04), Color(0.20, 0.10, 0.08))
			for row in 3:                                                                           # The crowd behind the fence
				for i in 34:
					var x3 := sz.x * (float(i) + 0.5 * float(row % 2)) / 33.0
					var y3 := sz.y * (0.30 + 0.09 * float(row))
					var skin: Color = [Color(0.78, 0.6, 0.45), Color(0.55, 0.38, 0.27), Color(0.9, 0.75, 0.62)][(i + row) % 3]
					p.draw_rect(Rect2(x3 - 11, y3, 22, 40), Color(0.42, 0.43, 0.40).darkened(0.2 * float(2 - row)))
					p.draw_circle(Vector2(x3, y3 - 8), 10.0, skin.darkened(0.25 * float(2 - row)))
					if (i * 7 + row) % 5 == 0:
						p.draw_line(Vector2(x3 + 8, y3 + 4), Vector2(x3 + 16, y3 - 22), skin, 5.0)     # Fists in the air
			for i in 60:                                                                            # Chain-link fence
				var x4 := sz.x * float(i) / 59.0
				p.draw_line(Vector2(x4, sz.y * 0.22), Vector2(x4 + 30, sz.y * 0.62), Color(0.55, 0.55, 0.6, 0.35), 1.5)
				p.draw_line(Vector2(x4 + 30, sz.y * 0.22), Vector2(x4, sz.y * 0.62), Color(0.55, 0.55, 0.6, 0.35), 1.5)
			p.draw_rect(Rect2(0, sz.y * 0.62, sz.x, sz.y * 0.05), Color(0.30, 0.28, 0.27))           # The pit's rim
			for i in 7:                                                                             # Old blood
				p.draw_circle(Vector2(rng.randf() * sz.x, sz.y * rng.randf_range(0.70, 0.95)), rng.randf_range(20, 60), Color(0.35, 0.03, 0.03, 0.35))
			_lamps(p, sz, Color(1.0, 0.75, 0.3))


static func _grad(p, sz: Vector2, top: Color, bottom: Color) -> void:
	p.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(sz.x, 0), Vector2(sz.x, sz.y), Vector2(0, sz.y)]),
		PackedColorArray([top, top, bottom, bottom]))


## A row of barred cells between y0 and y1 (dark inside, a bunk now and then, a face behind the bars).
static func _cells(p, sz: Vector2, rng: RandomNumberGenerator, y0: float, y1: float) -> void:
	var w := sz.x / 7.0
	for i in 7:
		var x := float(i) * w
		p.draw_rect(Rect2(x + 6, y0, w - 12, y1 - y0), Color(0.03, 0.03, 0.04))
		if rng.randf() < 0.6:
			p.draw_rect(Rect2(x + 14, y1 - (y1 - y0) * 0.35, w * 0.5, (y1 - y0) * 0.08), Color(0.25, 0.22, 0.2))
		if rng.randf() < 0.5:
			var fx := x + w * rng.randf_range(0.3, 0.7)
			p.draw_circle(Vector2(fx, y0 + (y1 - y0) * 0.45), (y1 - y0) * 0.08, Color(0.45, 0.35, 0.3, 0.6))
		for b in 9:
			var bx := x + 6 + (w - 12) * float(b) / 8.0
			p.draw_line(Vector2(bx, y0), Vector2(bx, y1), Color(0.45, 0.46, 0.5), 4.0)
		p.draw_rect(Rect2(x, y0 - 8, w, 8), Color(0.32, 0.33, 0.36))
		p.draw_rect(Rect2(x, y0, 6, y1 - y0), Color(0.18, 0.17, 0.19))


static func _lamps(p, sz: Vector2, col: Color) -> void:
	for i in 5:
		var lp := Vector2(sz.x * (0.1 + 0.2 * float(i)), sz.y * 0.06)
		p.draw_circle(lp, 9.0, col)
		p.draw_circle(lp, 30.0, Color(col.r, col.g, col.b, 0.12))
		p.draw_colored_polygon(PackedVector2Array([lp, lp + Vector2(-70, sz.y * 0.4), lp + Vector2(70, sz.y * 0.4)]), Color(col.r, col.g, col.b, 0.035))


## The Storm's black mass seeping through cracks in the walls.
static func _seep(p, sz: Vector2, rng: RandomNumberGenerator) -> void:
	for i in 9:
		var c := Vector2(rng.randf() * sz.x, rng.randf_range(0.05, 0.8) * sz.y)
		var pts := PackedVector2Array([c])
		var q := c
		for k in 6:
			q += Vector2(rng.randf_range(-30, 30), rng.randf_range(10, 40))
			pts.append(q)
		p.draw_polyline(pts, Color(0.02, 0.01, 0.04, 0.8), 6.0)
		p.draw_circle(c, rng.randf_range(16, 34), Color(0.03, 0.02, 0.05, 0.7))


static func _storm_sky(p, sz: Vector2, rng: RandomNumberGenerator) -> void:
	for i in 22:
		p.draw_circle(Vector2(rng.randf() * sz.x, rng.randf_range(0.0, 0.3) * sz.y), rng.randf_range(50, 120), Color(0.05, 0.03, 0.08, 0.6))
	var lx := sz.x * 0.55
	p.draw_polyline(PackedVector2Array([Vector2(lx, 0), Vector2(lx - 20, sz.y * 0.1), Vector2(lx + 12, sz.y * 0.18), Vector2(lx - 8, sz.y * 0.3)]), Color(0.8, 0.8, 1.0, 0.6), 3.0)


static func _tower(p, base: Vector2, sz: Vector2) -> void:
	var h := sz.y * 0.32
	p.draw_rect(Rect2(base.x - 22, base.y - h, 44, h), Color(0.18, 0.17, 0.19))
	p.draw_rect(Rect2(base.x - 46, base.y - h - 40, 92, 40), Color(0.24, 0.23, 0.25))
	p.draw_rect(Rect2(base.x - 40, base.y - h - 32, 80, 16), Color(0.9, 0.85, 0.5, 0.6))
	p.draw_colored_polygon(PackedVector2Array([base + Vector2(-56, -h - 40), base + Vector2(56, -h - 40), base + Vector2(0, -h - 76)]), Color(0.14, 0.13, 0.15))
