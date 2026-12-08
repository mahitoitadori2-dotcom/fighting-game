class_name BellyBackdrops
extends RefCounted
## BELLY OF THE MONSTROSITY backdrops (levels 171-178). Painted by HellBackground, which records them into
## one mesh (only draw_rect / draw_colored_polygon / draw_polygon / draw_line / draw_polyline / draw_circle /
## draw_arc), so the extra detail costs nothing per frame.
##   belly_sewer_end  the END of the sewers: a brick tunnel that stops at a great round grate, black water,
##                    one small fire far off - and two shapes in the dark
##   belly_stomach    the stomach: wet red folds, ribs of muscle, pools of acid glowing green, drips
##   belly_fire       the fireplace: the sewer camp of two pranksters - crates of explosives, a fire,
##                    fuses and bomb casings, a hole in the roof with the Storm's dark beyond it
##   belly_halls      the Storm's halls: tall black corridors, pale lamps in rows, the black mass in the walls
##   belly_post       a guard post: a checkpoint gate, a booth with a window, warning stripes, floodlights

const THEMES := ["belly_sewer_end", "belly_stomach", "belly_fire", "belly_halls", "belly_post"]


static func handles(theme: String) -> bool:
	return THEMES.has(theme)


static func paint(p, theme: String, sz: Vector2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 17101
	match theme:
		"belly_sewer_end":
			_grad(p, sz, Color(0.03, 0.04, 0.03), Color(0.10, 0.12, 0.09))
			_bricks(p, sz, rng, Color(0.16, 0.17, 0.13), 0.0, 0.80)
			# The tunnel mouth, getting smaller into the dark
			var c := Vector2(sz.x * 0.5, sz.y * 0.48)
			for i in 6:
				var r := sz.y * (0.46 - 0.06 * float(i))
				p.draw_circle(c, r, Color(0.13, 0.14, 0.11).darkened(0.15 * float(i)))
				p.draw_arc(c, r, PI, TAU, 40, Color(0.22, 0.23, 0.18).darkened(0.12 * float(i)), 6.0)
			p.draw_circle(c, sz.y * 0.14, Color(0.01, 0.01, 0.01))
			# The great round grate at the very end
			for i in 9:
				var x := c.x - sz.y * 0.14 + sz.y * 0.28 * float(i) / 8.0
				var hh := sqrt(maxf(0.0, pow(sz.y * 0.14, 2) - pow(x - c.x, 2)))
				p.draw_line(Vector2(x, c.y - hh), Vector2(x, c.y + hh), Color(0.20, 0.20, 0.18), 3.0)
			p.draw_arc(c, sz.y * 0.14, 0.0, TAU, 40, Color(0.28, 0.28, 0.24), 5.0)
			# A small fire far off on a ledge (where the figures sit)
			var f := Vector2(sz.x * 0.78, sz.y * 0.70)
			p.draw_circle(f, 120.0, Color(1.0, 0.5, 0.15, 0.06))
			p.draw_circle(f, 60.0, Color(1.0, 0.55, 0.2, 0.10))
			_flame(p, f, 26.0)
			# Black water along the bottom, with the fire's reflection
			p.draw_rect(Rect2(0, sz.y * 0.80, sz.x, sz.y * 0.2), Color(0.02, 0.03, 0.03))
			for i in 8:
				p.draw_line(Vector2(f.x - 40 + rng.randf_range(-10, 10), sz.y * (0.82 + 0.02 * float(i))), Vector2(f.x + 40 + rng.randf_range(-10, 10), sz.y * (0.82 + 0.02 * float(i))), Color(1.0, 0.55, 0.2, 0.25 - 0.025 * float(i)), 2.0)
			# Two shapes in the dark, by the fire (only their outline)
			for k in 2:
				var sx := f.x - 70.0 + 140.0 * float(k)
				p.draw_rect(Rect2(sx - 9, f.y - 64, 18, 50), Color(0.0, 0.0, 0.0, 0.85))
				p.draw_circle(Vector2(sx, f.y - 74), 10.0, Color(0.0, 0.0, 0.0, 0.85))
			_pipes(p, sz, rng)
		"belly_stomach":
			_grad(p, sz, Color(0.16, 0.03, 0.05), Color(0.40, 0.09, 0.10))
			# Folds of flesh in layers (back to front)
			for layer in 4:
				var y0 := sz.y * (0.12 + 0.17 * float(layer))
				var col := Color(0.30, 0.06, 0.08).lerp(Color(0.62, 0.20, 0.22), float(layer) / 3.0)
				var pts := PackedVector2Array([Vector2(0, sz.y)])
				for i in 25:
					var x := sz.x * float(i) / 24.0
					pts.append(Vector2(x, y0 + sin(float(i) * 0.9 + float(layer) * 1.7) * sz.y * 0.05 + rng.randf_range(-8, 8)))
				pts.append(Vector2(sz.x, sz.y))
				p.draw_colored_polygon(pts, col)
				var top := pts.slice(1, pts.size() - 1)
				p.draw_polyline(top, col.lightened(0.25), 3.0)
			# Ribs of muscle arching over everything
			for i in 6:
				var x := sz.x * (0.08 + 0.168 * float(i))
				p.draw_arc(Vector2(x, sz.y * 0.95), sz.y * 0.9, -PI * 0.62, -PI * 0.38, 18, Color(0.50, 0.14, 0.16, 0.55), 22.0)
				p.draw_arc(Vector2(x, sz.y * 0.95), sz.y * 0.9, -PI * 0.60, -PI * 0.40, 18, Color(0.75, 0.32, 0.32, 0.35), 5.0)
			# Veins
			for i in 14:
				var a := Vector2(rng.randf() * sz.x, rng.randf_range(0.05, 0.7) * sz.y)
				var pts2 := PackedVector2Array([a])
				for k in 5:
					a += Vector2(rng.randf_range(-40, 40), rng.randf_range(12, 40))
					pts2.append(a)
				p.draw_polyline(pts2, Color(0.25, 0.02, 0.10, 0.7), 3.0)
			# Acid pools glowing green, and drips from the roof
			for i in 5:
				var pc := Vector2(sz.x * (0.1 + 0.2 * float(i)) + rng.randf_range(-40, 40), sz.y * rng.randf_range(0.80, 0.92))
				p.draw_circle(pc, 90.0, Color(0.7, 1.0, 0.2, 0.06))
				_ellipse(p, pc, 70.0, 12.0, Color(0.55, 0.85, 0.12, 0.8))
				_ellipse(p, pc + Vector2(-10, -2), 40.0, 5.0, Color(0.85, 1.0, 0.45, 0.7))
			for i in 16:
				var dx := rng.randf() * sz.x
				var dl := rng.randf_range(20, 90)
				p.draw_line(Vector2(dx, 0), Vector2(dx, dl), Color(0.72, 0.95, 0.25, 0.6), 3.0)
				p.draw_circle(Vector2(dx, dl + 4), 4.0, Color(0.8, 1.0, 0.35, 0.8))
		"belly_fire":
			_grad(p, sz, Color(0.04, 0.03, 0.03), Color(0.14, 0.09, 0.06))
			_bricks(p, sz, rng, Color(0.20, 0.15, 0.11), 0.0, 0.82)
			# A hole in the roof: the Storm's dark beyond it
			var hc := Vector2(sz.x * 0.30, sz.y * 0.04)
			p.draw_circle(hc, sz.y * 0.13, Color(0.02, 0.01, 0.04))
			for i in 10:
				var a := float(i) / 9.0 * PI
				p.draw_line(hc + Vector2.from_angle(a) * sz.y * 0.13, hc + Vector2.from_angle(a) * sz.y * 0.17, Color(0.24, 0.18, 0.13), 6.0)
			# Crates of explosives, stacked
			for st: Array in [[0.08, 3], [0.17, 2], [0.86, 2], [0.93, 3]]:
				for k in int(st[1]):
					var cr := Rect2(sz.x * float(st[0]) - 40, sz.y * 0.82 - 62.0 * float(k + 1), 80, 60)
					p.draw_rect(cr, Color(0.42, 0.28, 0.14))
					p.draw_rect(cr.grow(-6), Color(0.50, 0.34, 0.18))
					p.draw_line(cr.position + Vector2(6, 6), cr.end - Vector2(6, 6), Color(0.36, 0.23, 0.11), 4.0)
					p.draw_rect(Rect2(cr.position + Vector2(20, 22), Vector2(40, 14)), Color(0.85, 0.15, 0.10))
			# Bomb casings, coils of fuse, a string of little flags (green+gold, silver+blue)
			for i in 6:
				var bp := Vector2(sz.x * rng.randf_range(0.25, 0.75), sz.y * 0.80)
				p.draw_circle(bp, 14.0, Color(0.08, 0.08, 0.09))
				p.draw_circle(bp + Vector2(-4, -4), 4.0, Color(0.4, 0.4, 0.45))
				p.draw_line(bp + Vector2(6, -12), bp + Vector2(14, -22), Color(0.75, 0.6, 0.35), 2.0)
			var flags := PackedVector2Array()
			for i in 13:
				var fx := sz.x * (0.05 + 0.9 * float(i) / 12.0)
				flags.append(Vector2(fx, sz.y * 0.16 + sin(float(i) / 12.0 * PI) * sz.y * 0.08))
			p.draw_polyline(flags, Color(0.5, 0.45, 0.4), 2.0)
			var fc := [Color(0.20, 0.55, 0.22), Color(0.95, 0.76, 0.22), Color(0.75, 0.78, 0.82), Color(0.22, 0.42, 0.88)]
			for i in 12:
				var a2 := flags[i]
				p.draw_colored_polygon(PackedVector2Array([a2, a2 + Vector2(22, 2), a2 + Vector2(10, 26)]), fc[i % 4])
			# Firelight from the fire in the arena (warm glow low in the middle)
			p.draw_circle(Vector2(sz.x * 0.5, sz.y * 0.86), sz.y * 0.5, Color(1.0, 0.5, 0.15, 0.05))
			p.draw_circle(Vector2(sz.x * 0.5, sz.y * 0.86), sz.y * 0.3, Color(1.0, 0.55, 0.2, 0.07))
			_pipes(p, sz, rng)
		"belly_halls":
			_grad(p, sz, Color(0.02, 0.02, 0.03), Color(0.09, 0.09, 0.12))
			# Tall black pillars in rows, getting smaller (a long corridor)
			for row in 3:
				var k := float(row)
				var hgt := sz.y * (0.9 - 0.18 * k)
				var w := 70.0 - 18.0 * k
				var col := Color(0.10, 0.10, 0.13).lerp(Color(0.04, 0.04, 0.06), k / 2.0)
				for i in 8 + row * 2:
					var x := sz.x * (float(i) + 0.5 * k) / float(7 + row * 2)
					p.draw_rect(Rect2(x - w * 0.5, sz.y * 0.86 - hgt, w, hgt), col)
					var lamp := Vector2(x, sz.y * 0.86 - hgt * 0.7)
					p.draw_circle(lamp, 26.0 - 6.0 * k, Color(0.75, 0.85, 1.0, 0.10))
					p.draw_circle(lamp, 6.0 - k, Color(0.85, 0.92, 1.0, 0.8))
			_seep(p, sz, rng)
			p.draw_rect(Rect2(0, sz.y * 0.86, sz.x, sz.y * 0.14), Color(0.07, 0.07, 0.09))
			for i in 20:
				p.draw_line(Vector2(sz.x * float(i) / 19.0, sz.y * 0.86), Vector2(sz.x * 0.5 + (sz.x * float(i) / 19.0 - sz.x * 0.5) * 1.6, sz.y), Color(0.14, 0.14, 0.17), 2.0)
		"belly_post":
			_grad(p, sz, Color(0.03, 0.03, 0.05), Color(0.12, 0.11, 0.14))
			_storm_sky(p, sz, rng)
			p.draw_rect(Rect2(0, sz.y * 0.46, sz.x, sz.y * 0.4), Color(0.17, 0.17, 0.19))
			for i in 12:
				p.draw_line(Vector2(sz.x * float(i) / 11.0, sz.y * 0.46), Vector2(sz.x * float(i) / 11.0, sz.y * 0.86), Color(0.12, 0.12, 0.14), 3.0)
			# The checkpoint gate: a barrier arm with warning stripes
			var g := Vector2(sz.x * 0.62, sz.y * 0.72)
			p.draw_rect(Rect2(g.x - 14, g.y - 10, 28, sz.y * 0.14), Color(0.25, 0.25, 0.27))
			for i in 10:
				p.draw_rect(Rect2(g.x + 14 + 34.0 * float(i), g.y - 6, 34, 14), Color(0.9, 0.75, 0.1) if i % 2 == 0 else Color(0.1, 0.1, 0.1))
			# The guard booth with a lit window
			var b := Rect2(sz.x * 0.30, sz.y * 0.50, sz.x * 0.16, sz.y * 0.36)
			p.draw_rect(b, Color(0.22, 0.22, 0.25))
			p.draw_rect(Rect2(b.position + Vector2(14, 20), Vector2(b.size.x - 28, b.size.y * 0.3)), Color(0.85, 0.88, 0.70, 0.75))
			p.draw_rect(Rect2(b.position + Vector2(b.size.x * 0.5 - 12, b.size.y * 0.12), Vector2(24, b.size.y * 0.2)), Color(0.02, 0.02, 0.03))   # A guard's shape in the window
			p.draw_circle(b.position + Vector2(b.size.x * 0.5, b.size.y * 0.1), 14.0, Color(0.02, 0.02, 0.03))
			p.draw_rect(Rect2(b.position - Vector2(10, 16), Vector2(b.size.x + 20, 16)), Color(0.30, 0.30, 0.33))
			# Floodlights
			for f: Array in [[0.12, 0.45], [0.88, 0.60]]:
				var o := Vector2(sz.x * float(f[0]), sz.y * 0.10)
				p.draw_colored_polygon(PackedVector2Array([o, o + Vector2(sz.x * (float(f[1]) - float(f[0])) - 140, sz.y * 0.76), o + Vector2(sz.x * (float(f[1]) - float(f[0])) + 140, sz.y * 0.76)]), Color(0.9, 0.95, 1.0, 0.07))
				p.draw_circle(o, 12.0, Color(0.95, 0.97, 1.0))
			_seep(p, sz, rng)


static func _grad(p, sz: Vector2, top: Color, bottom: Color) -> void:
	p.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(sz.x, 0), Vector2(sz.x, sz.y), Vector2(0, sz.y)]),
		PackedColorArray([top, top, bottom, bottom]))


static func _ellipse(p, c: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 20:
		var a := TAU * float(i) / 20.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	p.draw_colored_polygon(pts, col)


## Rows of old bricks between two heights (fractions of the screen).
static func _bricks(p, sz: Vector2, rng: RandomNumberGenerator, col: Color, y0: float, y1: float) -> void:
	var bh := 26.0
	var rows := int((y1 - y0) * sz.y / bh)
	for r in rows:
		var y := y0 * sz.y + float(r) * bh
		var off := 0.0 if r % 2 == 0 else 30.0
		var x := -off
		while x < sz.x:
			var c := col.darkened(rng.randf_range(0.0, 0.25))
			p.draw_rect(Rect2(x + 2, y + 2, 58, bh - 4), c)
			x += 60.0
		if rng.randf() < 0.15:                                       # Damp streaks
			var sx := rng.randf() * sz.x
			p.draw_line(Vector2(sx, y), Vector2(sx, y + bh * 3.0), Color(0.05, 0.08, 0.05, 0.4), 6.0)


static func _pipes(p, sz: Vector2, rng: RandomNumberGenerator) -> void:
	for i in 3:
		var y := sz.y * (0.08 + 0.07 * float(i))
		p.draw_line(Vector2(0, y), Vector2(sz.x, y + rng.randf_range(-10, 10)), Color(0.22, 0.24, 0.20), 12.0 - 2.0 * float(i))
		p.draw_line(Vector2(0, y - 3), Vector2(sz.x, y - 3), Color(0.36, 0.38, 0.32, 0.6), 2.0)
		for k in 6:
			var jx := rng.randf() * sz.x
			p.draw_rect(Rect2(jx - 8, y - 9, 16, 18), Color(0.28, 0.30, 0.26))


static func _flame(p, c: Vector2, s: float) -> void:
	p.draw_colored_polygon(PackedVector2Array([c + Vector2(-s, 0), c + Vector2(-s * 0.4, -s * 1.6), c + Vector2(0, -s * 2.4), c + Vector2(s * 0.5, -s * 1.4), c + Vector2(s, 0)]), Color(1.0, 0.45, 0.10))
	p.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.5, 0), c + Vector2(0, -s * 1.5), c + Vector2(s * 0.5, 0)]), Color(1.0, 0.85, 0.35))


static func _seep(p, sz: Vector2, rng: RandomNumberGenerator) -> void:
	for i in 8:
		var c := Vector2(rng.randf() * sz.x, rng.randf_range(0.05, 0.7) * sz.y)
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
