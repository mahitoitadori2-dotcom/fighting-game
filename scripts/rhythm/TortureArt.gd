extends RefCounted
## THE TORTURE SPRITES (drawn in code, the game's flat 2D style with dark outlines): the ARCHITECT in each
## torture, the STORM GUARDS who play against him, and the rooms. Shared with the Rhythm Maker (no class_name,
## no autoloads, no other game classes).
##
## Every figure is drawn with its feet at (0, 0), about 330 units tall; the caller scales / places it.
## pose: "idle", "left", "down", "up", "right" (singing a lane, FNF style), "miss", "hurt".
## stage: "chair" (THE ELECTRIC CHAIR), "cross" (THE CROSS), "rip" (THE RIPPING MACHINE).
##
## IDLE = FNF's neutral loop: on every beat they bop (a quick dip, then back up) and sway left / right on
## alternate beats. The caller sets `beat` every frame (the song's beat, or a 120 BPM clock before it starts).
## The rooms come in two layers: draw_room_static (drawn ONCE into its own layer - bricks, pipes, props) and
## draw_room_anim (every frame: gears, lights, the Storm seeping in, the guards at the back bopping).

const INK := Color(0.05, 0.04, 0.08)
const WHITE := Color(1.0, 1.0, 1.0)
const WHITE_SH := Color(0.80, 0.84, 0.90)
const WHITE_DK := Color(0.62, 0.66, 0.74)
const GREEN := Color(0.22, 0.86, 0.28)
const GREEN_SH := Color(0.08, 0.52, 0.15)
const DARK := Color(0.25, 0.27, 0.31)
const VISOR := Color(0.07, 0.08, 0.11)
const CORE := Color(0.18, 0.68, 1.0)
const CLOUD := Color(0.06, 0.05, 0.09)
const CLOUD_HI := Color(0.20, 0.15, 0.30)
const SUIT := Color(0.09, 0.09, 0.12)
const SUIT_DK := Color(0.04, 0.04, 0.06)
const SHIRT := Color(0.17, 0.11, 0.26)
const TRIM := Color(0.62, 0.32, 1.0)
const STEEL := Color(0.42, 0.44, 0.50)
const STEEL_SH := Color(0.26, 0.27, 0.32)
const WOOD := Color(0.36, 0.22, 0.13)
const LEATHER := Color(0.30, 0.17, 0.10)
const BRASS := Color(0.70, 0.55, 0.22)
const HAZARD := Color(0.95, 0.75, 0.10)
const EYE := Color(0.8, 0.55, 1.0)

static var beat := 0.0                    # The song's beat (the idle bop follows it)
static var flu := 0.0                     # 0..1: the Architectian Flu (his visor glitches, his code shows)


# ============================================================
# DRAWING HELPERS (thick outlined shapes)
# ============================================================
static func limb(c, a: Vector2, b: Vector2, w: float, col: Color) -> void:
	c.draw_line(a, b, INK, w + 6.0, true)
	c.draw_circle(a, (w + 6.0) * 0.5, INK)
	c.draw_circle(b, (w + 6.0) * 0.5, INK)
	c.draw_line(a, b, col, w, true)
	c.draw_circle(a, w * 0.5, col)
	c.draw_circle(b, w * 0.5, col)
	# A light stripe along it (the round of the arm / leg)
	var nrm := (b - a).orthogonal().normalized() * w * 0.22
	c.draw_line(a - nrm + (b - a) * 0.08, b - nrm - (b - a) * 0.08, col.lightened(0.3), w * 0.22)


static func blob(c, p: Vector2, r: float, col: Color) -> void:
	c.draw_circle(p, r + 3.0, INK)
	c.draw_circle(p, r, col)


static func box(c, r: Rect2, col: Color, ink: float = 3.0) -> void:
	c.draw_rect(r.grow(ink), INK)
	c.draw_rect(r, col)


static func poly(c, pts: PackedVector2Array, col: Color) -> void:
	var o := PackedVector2Array(pts)
	o.append(pts[0])
	c.draw_colored_polygon(pts, col)
	c.draw_polyline(o, INK, 3.0, true)


## A round joint (elbow, knee): a dark ball with a steel rim.
static func joint(c, p: Vector2, r: float) -> void:
	c.draw_circle(p, r + 2.0, INK)
	c.draw_circle(p, r, DARK)
	c.draw_arc(p, r * 0.6, 0.0, TAU, 10, STEEL, 2.0)


## A hand: a palm and three fingers pointing along `dir`.
static func hand(c, p: Vector2, dir: Vector2, col: Color, r: float = 12.0) -> void:
	var d := dir.normalized()
	var sd := d.orthogonal()
	for k in 3:
		var base := p + sd * (float(k) - 1.0) * r * 0.55 + d * r * 0.4
		var tip := base + d * r * 0.9 + sd * (float(k) - 1.0) * r * 0.15
		c.draw_line(base, tip, INK, 9.0, true)
		c.draw_line(base, tip, col, 5.0, true)
	blob(c, p, r, col)


## The beat's bop: 1 on the beat, falling to 0 before the next one.
static func bop() -> float:
	return exp(-fposmod(beat, 1.0) * 5.0)


## Which way the idle sway leans this beat (-1 / 1).
static func sway() -> float:
	return 1.0 if int(floor(beat)) % 2 == 0 else -1.0


## How a pose moves the head / torso: [head offset, torso lean (radians), squash, visor colour].
static func pose_of(pose: String, t: float) -> Array:
	match pose:
		"left":
			return [Vector2(-16, 2), -0.14, 1.0, Color(0.6, 0.9, 1.0)]
		"right":
			return [Vector2(16, 2), 0.14, 1.0, Color(0.6, 0.9, 1.0)]
		"up":
			return [Vector2(0, -14), 0.0, 1.06, Color(0.6, 0.9, 1.0)]
		"down":
			return [Vector2(0, 12), 0.0, 0.94, Color(0.6, 0.9, 1.0)]
		"miss":
			return [Vector2(-4, 14), -0.05, 0.96, Color(1.0, 0.2, 0.15)]
		"hurt":
			return [Vector2(randf_range(-6, 6), randf_range(-4, 4)), randf_range(-0.08, 0.08), 0.97, Color(1.0, 0.9, 0.3)]
	# IDLE (FNF's neutral loop): dip on the beat, sway to alternate sides, breathe
	var b := bop()
	var sw := sway()
	return [Vector2(sw * 4.0 * (1.0 - b * 0.5), 8.0 * b + sin(t * 2.4) * 1.5), sw * 0.035 * (0.4 + 0.6 * b), 1.0 - 0.045 * b + sin(t * 2.4) * 0.006, Color(0.35, 0.75, 1.0)]


# ============================================================
# THE ARCHITECT
# ============================================================
## His head: the white helmet (panels, ear discs, an antenna light), the dark visor (its light shows his mood;
## while he sings it shows his voice as a wave; with the Flu it breaks up).
static func arch_head(c, p: Vector2, visor_col: Color, tilt: float, singing: bool = false, t: float = 0.0) -> void:
	for s: float in [-1.0, 1.0]:                                                     # Ear discs
		blob(c, p + Vector2(s * 33.0, 4.0), 11.0, WHITE_SH)
		c.draw_circle(p + Vector2(s * 35.0, 4.0), 5.0, STEEL)
	box(c, Rect2(p.x - 4.0, p.y - 50.0, 8.0, 16.0), STEEL_SH, 2.0)                  # The antenna
	c.draw_circle(p + Vector2(0, -52), 5.0, INK)
	c.draw_circle(p + Vector2(0, -52), 3.5, CORE.lerp(WHITE, bop()))
	blob(c, p, 34.0, WHITE)
	c.draw_circle(p + Vector2(-6, 6), 26.0, WHITE_SH)
	c.draw_circle(p + Vector2(2, -2), 28.0, WHITE)
	c.draw_arc(p, 25.0, -2.7, -0.45, 12, WHITE_DK, 2.0)                             # Panel seams
	c.draw_line(p + Vector2(0, -33), p + Vector2(0, -25), WHITE_DK, 2.0)
	c.draw_circle(p + Vector2(-14, -22), 2.2, WHITE_DK)
	c.draw_circle(p + Vector2(14, -22), 2.2, WHITE_DK)
	var ty := tilt * 30.0
	var v := PackedVector2Array([p + Vector2(-26, -8 + ty), p + Vector2(28, -12 + ty), p + Vector2(26, 8 + ty), p + Vector2(-24, 12 + ty)])
	poly(c, v, VISOR)
	var mid := p + Vector2(1, ty)
	c.draw_line(mid + Vector2(-19, 1), mid + Vector2(21, -2), Color(visor_col.r, visor_col.g, visor_col.b, 0.22), 9.0)   # The glow
	if singing:                                                                       # His voice, as a wave on the visor
		var wave := PackedVector2Array()
		for k in 13:
			var x := -19.0 + float(k) * 3.33
			wave.append(mid + Vector2(x, -x * 0.07 + sin(t * 40.0 + float(k) * 1.3) * 5.0 * sin(PI * float(k) / 12.0)))
		c.draw_polyline(wave, visor_col, 2.5)
	else:
		c.draw_line(mid + Vector2(-19, 1), mid + Vector2(21, -2), visor_col, 4.0, true)
	c.draw_colored_polygon(PackedVector2Array([p + Vector2(-22, -6 + ty), p + Vector2(-8, -8 + ty), p + Vector2(-14, -2 + ty), p + Vector2(-23, 0 + ty)]), Color(1, 1, 1, 0.18))
	if flu > 0.0:                                                                     # THE FLU: his visor loses its picture
		var rng := RandomNumberGenerator.new()
		rng.seed = int(t * 14.0)
		for k in int(2.0 + 6.0 * flu):
			var q := mid + Vector2(rng.randf_range(-22, 20), rng.randf_range(-8, 6))
			c.draw_rect(Rect2(q, Vector2(rng.randf_range(3, 10), 2.5)), Color(1.0, 0.25, 0.3, 0.85) if rng.randf() < 0.4 else visor_col)
	for k in 3:                                                                       # Chin vents
		c.draw_line(p + Vector2(-8 + k * 8, 18), p + Vector2(-8 + k * 8, 25), WHITE_DK, 2.0)


## His torso (white plates, shoulder guards, rivets, the blue core); lean tilts it. damage 0..1 = cracks.
static func arch_torso(c, hip: Vector2, lean: float, sq: float, damage: float = 0.0) -> Vector2:
	var up := Vector2(sin(lean), -cos(lean)) * sq
	var side := Vector2(cos(lean), sin(lean))
	var neck := hip + up * 120.0
	limb(c, neck, neck + up * 22.0, 20.0, DARK)                                     # The neck
	c.draw_line(neck + up * 8.0 - side * 9.0, neck + up * 8.0 + side * 9.0, STEEL, 2.0)
	var pts := PackedVector2Array([hip - side * 34.0, hip + side * 34.0, neck + side * 48.0 - up * 18.0, neck + side * 40.0, neck - side * 40.0, neck - side * 48.0 - up * 18.0])
	poly(c, pts, WHITE)
	c.draw_colored_polygon(PackedVector2Array([hip + side * 12.0, hip + side * 33.0, neck + side * 46.0 - up * 18.0, neck + side * 22.0 - up * 10.0]), WHITE_SH)
	# Chest plates: a V seam, rivets
	c.draw_line(neck - side * 30.0 - up * 4.0, hip + up * 62.0, WHITE_DK, 2.5)
	c.draw_line(neck + side * 30.0 - up * 4.0, hip + up * 62.0, WHITE_DK, 2.5)
	for s: float in [-1.0, 1.0]:
		c.draw_circle(neck + side * s * 36.0 - up * 14.0, 2.5, STEEL)
		c.draw_circle(hip + side * s * 26.0 + up * 26.0, 2.5, STEEL)
	poly(c, PackedVector2Array([hip - side * 36.0, hip + side * 36.0, hip + side * 36.0 + up * 16.0, hip - side * 36.0 + up * 16.0]), DARK)
	box(c, Rect2(hip + up * 8.0 - Vector2(8, 6), Vector2(16, 12)), STEEL, 2.0)     # The belt buckle
	for k in 3:                                                                       # Belly vents
		var y := hip + up * (26.0 + k * 7.0)
		c.draw_line(y - side * 14.0, y + side * 14.0, VISOR, 3.0)
	var core := hip + up * 72.0
	c.draw_circle(core, 22.0 + 4.0 * bop(), Color(CORE.r, CORE.g, CORE.b, 0.18 + 0.15 * bop()))
	blob(c, core, 13.0, CORE)
	c.draw_arc(core, 16.0, 0.0, TAU, 16, STEEL, 3.0)
	c.draw_circle(core + Vector2(-3, -3), 5.0, Color(0.78, 0.95, 1.0))
	for s: float in [-1.0, 1.0]:                                                     # Shoulder guards
		var sp := neck + side * s * 46.0 + up * -8.0
		blob(c, sp, 17.0, WHITE)
		c.draw_arc(sp, 11.0, PI * 1.1, PI * 1.9, 8, WHITE_DK, 2.0)
	if damage > 0.0:                                                                   # Cracks + a bare wire
		var rng := RandomNumberGenerator.new()
		rng.seed = 77
		for k in int(2.0 + 4.0 * damage):
			var q := hip + up * rng.randf_range(20, 110) + side * rng.randf_range(-28, 28)
			var crack := PackedVector2Array([q])
			for m in 3:
				q += Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(6, 12)
				crack.append(q)
			c.draw_polyline(crack, INK, 2.0)
		c.draw_line(core + side * 16.0, core + side * 30.0 + up * 12.0, Color(1.0, 0.3, 0.2), 2.5)
		c.draw_line(core + side * 16.0, core + side * 28.0 + up * 2.0, Color(1.0, 0.85, 0.2), 2.5)
	return neck


## A boot (the Architect's feet).
static func _boot(c, p: Vector2, s: float) -> void:
	poly(c, PackedVector2Array([p + Vector2(-14 * s, -14), p + Vector2(14 * s, -14), p + Vector2(22 * s, 6), p + Vector2(-14 * s, 6)]), DARK)
	c.draw_line(p + Vector2(8 * s, -2), p + Vector2(20 * s, 4), STEEL, 3.0)


## The Architect in a torture. intensity 0..1 (how hard the machine works on him: shakes, strain).
static func draw_architect(c, stage: String, pose: String, t: float, intensity: float = 0.0) -> void:
	var ps := pose_of(pose, t)
	var hoff: Vector2 = ps[0]
	var lean: float = ps[1]
	var sq: float = ps[2]
	var vcol: Color = ps[3]
	var sing := pose in ["left", "down", "up", "right"]
	var jit := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 5.0 * intensity
	match stage:
		"chair":
			_chair_back(c, t)
			var hip := Vector2(0, -120) + jit
			# Legs: thighs coming toward us (short), shins straight down, ankles strapped to the chair legs
			for s: float in [-1.0, 1.0]:
				var knee := hip + Vector2(s * 34.0, 22.0)
				limb(c, hip + Vector2(s * 20.0, 0), knee, 30.0, GREEN)
				limb(c, knee, Vector2(s * 40.0, -14.0), 26.0, GREEN)
				joint(c, knee, 11.0)
				_boot(c, Vector2(s * 42.0, -4.0), s)
				box(c, Rect2(s * 40.0 - 20.0, -44.0, 40.0, 12.0), LEATHER, 2.0)
				c.draw_rect(Rect2(s * 40.0 - 4.0, -43.0, 8.0, 10.0), BRASS)
			var neck := arch_torso(c, hip, lean, sq)
			# Arms down onto the armrests, strapped at the wrists, electrodes on them
			for s: float in [-1.0, 1.0]:
				var sh := neck + Vector2(s * 50.0, 6.0)
				var el := Vector2(s * 82.0, -150.0) + jit
				var wr := Vector2(s * 92.0, -118.0)
				limb(c, sh, el, 24.0, GREEN)
				limb(c, el, wr, 22.0, GREEN)
				joint(c, el, 10.0)
				hand(c, wr + Vector2(s * 4.0, 6.0), Vector2(s * 0.4, 1.0), GREEN_SH, 11.0)
				box(c, Rect2(wr.x - 18.0, wr.y - 6.0, 36.0, 11.0), LEATHER, 2.0)
				c.draw_rect(Rect2(wr.x - 4.0, wr.y - 5.0, 8.0, 9.0), BRASS)
				c.draw_circle(el + Vector2(0, -8), 5.0, STEEL)                            # An electrode + its wire
				c.draw_line(el + Vector2(0, -8), Vector2(s * 120.0, -330.0), INK, 2.5)
			box(c, Rect2(-46.0, hip.y - 92.0 - 8.0, 92.0, 12.0), LEATHER, 2.0)          # The chest strap
			c.draw_rect(Rect2(-6.0, hip.y - 99.0, 12.0, 10.0), BRASS)
			var head := neck + Vector2(0, -38) + hoff + jit
			arch_head(c, head, vcol, lean, sing, t)
			# The metal cap: coils, a sponge band, its cable up into the dark
			poly(c, PackedVector2Array([head + Vector2(-34, -18), head + Vector2(34, -18), head + Vector2(26, -40), head + Vector2(-26, -40)]), STEEL)
			c.draw_rect(Rect2(head + Vector2(-33, -20), Vector2(66, 5)), Color(0.55, 0.45, 0.3))
			for k in 4:
				c.draw_arc(head + Vector2(-18 + k * 12, -30), 5.0, PI, TAU, 6, STEEL_SH, 2.0)
			c.draw_line(head + Vector2(0, -40), Vector2(head.x + 30.0, -420.0), INK, 7.0, true)
			c.draw_line(head + Vector2(0, -40), Vector2(head.x + 30.0, -420.0), Color(0.2, 0.2, 0.22), 4.0, true)
			if intensity > 0.05:
				_bolts(c, head + Vector2(0, -30), 70.0 * intensity, t)
		"cross":
			_cross_back(c)
			var hip2 := Vector2(sin(t * 0.9) * 4.0, -150) + jit                     # Hanging: he sways a little
			for s: float in [-1.0, 1.0]:
				var knee2 := hip2 + Vector2(s * 12.0, 62.0)
				limb(c, hip2 + Vector2(s * 16.0, 0), knee2, 28.0, GREEN)
				limb(c, knee2, Vector2(s * 8.0, -26.0), 24.0, GREEN)
				joint(c, knee2, 10.0)
				_boot(c, Vector2(s * 9.0, -16.0), s)
			c.draw_line(Vector2(-22, -30), Vector2(22, -30), Color(0.55, 0.45, 0.3), 5.0)  # Rope round the ankles
			c.draw_line(Vector2(-22, -36), Vector2(22, -24), Color(0.45, 0.36, 0.24), 3.0)
			var neck2 := arch_torso(c, hip2, lean * 0.6, sq, 0.3)
			for s: float in [-1.0, 1.0]:
				var sh2 := neck2 + Vector2(s * 50.0, 6.0)
				var el2 := Vector2(s * 110.0, -282.0) + jit * 0.5
				var wr2 := Vector2(s * 168.0, -300.0)
				limb(c, sh2, el2, 24.0, GREEN)
				limb(c, el2, wr2, 22.0, GREEN)
				joint(c, el2, 10.0)
				hand(c, wr2 + Vector2(s * 8.0, 0), Vector2(s, -0.3), GREEN_SH, 11.0)
				for k in 3:                                                         # Chains round the wrists
					c.draw_arc(wr2 + Vector2(s * (k * 7.0 - 6.0), 0), 10.0, 0.0, TAU, 12, STEEL, 4.0, true)
				c.draw_line(wr2 + Vector2(s * 4.0, 6.0), wr2 + Vector2(s * 6.0, 40.0 + 6.0 * sin(t * 2.0 + s)), Color(0.05, 0.05, 0.06, 0.8), 3.0)  # Oil runs down
			arch_head(c, neck2 + Vector2(0, -38) + hoff + Vector2(0, 6) + jit, vcol, lean, sing, t)
		"rip":
			_rip_back(c, t, intensity)
			var pull := 1.0 + 0.12 * intensity + 0.03 * sin(t * 5.0) * intensity      # The machine stretches him
			var hip3 := Vector2(0, -170) + jit
			var neck3 := arch_torso(c, hip3, lean * 0.5, sq, 0.5 + 0.5 * flu)
			for s: float in [-1.0, 1.0]:
				var ft := hip3 + Vector2(s * 120.0, 130.0) * pull
				var kn := hip3.lerp(ft, 0.5) + Vector2(s * 6.0, 0)
				limb(c, hip3 + Vector2(s * 18.0, 0), kn, 28.0, GREEN)
				limb(c, kn, ft, 24.0, GREEN)
				joint(c, kn, 10.0)
				blob(c, ft, 14.0, DARK)
				_cuff_chain(c, ft, Vector2(s * 290.0, 10.0), intensity)
				var sh3 := neck3 + Vector2(s * 50.0, 6.0)
				var hd := neck3 + Vector2(s * 150.0, -96.0) * pull
				var el3 := sh3.lerp(hd, 0.5) + Vector2(0, 8)
				limb(c, sh3, el3, 24.0, GREEN)
				limb(c, el3, hd, 22.0, GREEN)
				joint(c, el3, 10.0)
				hand(c, hd, hd - el3, GREEN_SH, 11.0)
				_cuff_chain(c, hd, Vector2(s * 290.0, -470.0), intensity)
			arch_head(c, neck3 + Vector2(0, -38) + hoff + jit, vcol, lean, sing, t)
			if intensity > 0.3:
				for s: float in [-1.0, 1.0]:                                            # Sparks where the joints strain
					_sparks(c, neck3 + Vector2(s * 50.0, 6.0), 18.0 * intensity, t + s)
		_:
			var neck4 := arch_torso(c, Vector2(0, -120), lean, sq)
			arch_head(c, neck4 + Vector2(0, -38) + hoff, vcol, lean, sing, t)


static func _cuff_chain(c, from: Vector2, to: Vector2, tension: float = 0.0) -> void:
	box(c, Rect2(from - Vector2(16, 8), Vector2(32, 16)), STEEL, 2.0)
	c.draw_circle(from, 3.0, STEEL_SH)
	var n := int(from.distance_to(to) / 18.0)
	var sag := (from - to).orthogonal().normalized() * 14.0 * (1.0 - tension)
	for i in n:
		var k := (float(i) + 0.5) / float(n)
		var p := from.lerp(to, k) + sag * sin(PI * k)
		c.draw_arc(p, 7.0, 0.0, TAU, 8, INK, 5.0)
		c.draw_arc(p, 7.0, 0.0, TAU, 8, STEEL if i % 2 == 0 else STEEL_SH, 3.0)


static func _bolts(c, p: Vector2, r: float, t: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(t * 30.0)
	for i in 5:
		var a := rng.randf() * TAU
		var pts := PackedVector2Array([p])
		var q := p
		for k in 5:
			q += Vector2.from_angle(a + rng.randf_range(-0.7, 0.7)) * r * 0.25
			pts.append(q)
		c.draw_polyline(pts, Color(0.55, 0.75, 1.0, 0.45), 7.0)
		c.draw_polyline(pts, Color(0.75, 0.9, 1.0, 0.9), 3.0)
		c.draw_polyline(pts, Color(1, 1, 1, 0.95), 1.2)


static func _sparks(c, p: Vector2, r: float, t: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(t * 24.0) + int(p.x)
	c.draw_circle(p, r * 0.35, Color(1.0, 0.8, 0.3, 0.35))
	for i in 8:
		var d := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.4, 1.0) * r
		c.draw_line(p + d * 0.3, p + d, Color(1.0, 0.85, 0.3), 2.0)


# ---- The machines (drawn behind him)
static func _chair_back(c, t: float) -> void:
	box(c, Rect2(-70, -330, 140, 210), WOOD)                                         # The high back
	c.draw_rect(Rect2(-62, -322, 18, 194), WOOD.lightened(0.08))
	for i in 4:
		c.draw_line(Vector2(-66, -300 + i * 50), Vector2(66, -300 + i * 50), WOOD.darkened(0.3), 3.0)
	for i in 5:                                                                        # Grain
		c.draw_line(Vector2(-40 + i * 20, -326), Vector2(-36 + i * 20, -126), WOOD.darkened(0.15), 1.5)
	for p: Vector2 in [Vector2(-60, -320), Vector2(60, -320), Vector2(-60, -132), Vector2(60, -132)]:
		c.draw_circle(p, 3.5, BRASS)
	box(c, Rect2(-86, -128, 172, 26), WOOD.lightened(0.1))                            # The seat
	for s: float in [-1.0, 1.0]:
		box(c, Rect2(s * 92.0 - 14.0, -132, 28, 12), WOOD.lightened(0.15))              # Armrests
		box(c, Rect2(s * 70.0 - 9.0, -102, 18, 102), WOOD.darkened(0.15))               # Legs
		c.draw_line(Vector2(s * 70.0, -60), Vector2(s * 20.0, -100), WOOD.darkened(0.3), 5.0)  # Braces
	box(c, Rect2(-100, -8, 200, 10), STEEL_SH, 2.0)                                     # Bolted to the floor
	for k in 5:
		c.draw_circle(Vector2(-80 + k * 40, -3), 2.5, STEEL)
	box(c, Rect2(-22, -350, 44, 22), STEEL_SH, 2.0)                                     # The junction box on top
	c.draw_circle(Vector2(0, -339), 8.0, Color(1.0, 0.85, 0.3, 0.5 + 0.5 * sin(t * 6.0)))
	c.draw_circle(Vector2(0, -339), 14.0, Color(1.0, 0.85, 0.3, 0.12 + 0.1 * sin(t * 6.0)))


static func _cross_back(c) -> void:
	box(c, Rect2(-20, -460, 40, 460), STEEL_SH)
	box(c, Rect2(-210, -318, 420, 36), STEEL_SH)
	c.draw_rect(Rect2(-16, -456, 8, 452), STEEL)
	c.draw_rect(Rect2(-206, -314, 412, 7), STEEL)
	for x in [-180, -140, -100, 100, 140, 180]:
		c.draw_circle(Vector2(x, -300), 5.0, STEEL)
		c.draw_circle(Vector2(x, -300), 2.0, INK)
	var rng := RandomNumberGenerator.new()                                               # Rust
	rng.seed = 5
	for i in 10:
		c.draw_circle(Vector2(rng.randf_range(-200, 200), rng.randf_range(-316, -286)) if i < 6 else Vector2(rng.randf_range(-16, 16), rng.randf_range(-450, -40)), rng.randf_range(3, 8), Color(0.45, 0.22, 0.1, 0.6))
	box(c, Rect2(-40, -40, 80, 18), STEEL, 2.0)                                         # A small step under his feet
	box(c, Rect2(-60, -10, 120, 12), STEEL_SH, 2.0)


static func _rip_back(c, t: float, intensity: float = 0.0) -> void:
	box(c, Rect2(-320, -500, 640, 24), STEEL_SH)                                        # The frame
	box(c, Rect2(-320, -10, 640, 24), STEEL_SH)
	for k in 16:                                                                         # Hazard stripes along it
		var x := -316.0 + k * 40.0
		c.draw_colored_polygon(PackedVector2Array([Vector2(x, -496), Vector2(x + 18, -496), Vector2(x + 8, -480), Vector2(x - 10, -480)]), HAZARD)
		c.draw_colored_polygon(PackedVector2Array([Vector2(x, -6), Vector2(x + 18, -6), Vector2(x + 8, 10), Vector2(x - 10, 10)]), HAZARD)
	for s: float in [-1.0, 1.0]:
		box(c, Rect2(s * 308.0 - 12.0, -500, 24, 520), STEEL_SH)
		for y in [-470.0, 10.0]:                                                          # The four winches, turning
			blob(c, Vector2(s * 290.0, y), 24.0, STEEL)
			c.draw_arc(Vector2(s * 290.0, y), 17.0, 0.0, TAU, 14, STEEL_SH, 4.0)
			var a := t * (3.0 + 5.0 * intensity) * s
			for k in 3:
				var d := Vector2.from_angle(a + TAU * float(k) / 3.0) * 17.0
				c.draw_line(Vector2(s * 290.0, y), Vector2(s * 290.0, y) + d, INK, 4.0)
			c.draw_circle(Vector2(s * 290.0, y), 5.0, BRASS)
		var gp := Vector2(s * 308.0, -250.0)                                             # Pressure gauges
		blob(c, gp, 20.0, Color(0.9, 0.88, 0.8))
		c.draw_arc(gp, 15.0, PI * 0.75, PI * 2.25, 12, INK, 2.0)
		c.draw_arc(gp, 15.0, PI * 1.9, PI * 2.25, 6, Color(0.9, 0.15, 0.1), 3.0)
		var na := PI * 0.8 + PI * 1.4 * clampf(0.2 + 0.75 * intensity + 0.04 * sin(t * 13.0 + s), 0.0, 1.0)
		c.draw_line(gp, gp + Vector2.from_angle(na) * 14.0, Color(0.8, 0.1, 0.1), 2.5)
		c.draw_circle(gp, 3.0, INK)


# ============================================================
# THE STORM GUARDS
# ============================================================
## A Storm Guard: the Storm's black cloudy mass in a black suit (lapels, violet trim, epaulettes), glowing eyes.
## The arm that points shows the lane (FNF). variant per torture: chair = holds the lever, cross = spear, rip = wrench.
static func draw_guard(c, stage: String, pose: String, t: float, variant: int = 0) -> void:
	var ps := pose_of(pose, t)
	var hoff: Vector2 = ps[0]
	var lean: float = ps[1] * 0.8
	var sq: float = ps[2]
	var sing := pose in ["left", "down", "up", "right"]
	var b := bop() if pose == "idle" else 0.0
	var hip := Vector2(0, -150 + 6.0 * b)
	for s: float in [-1.0, 1.0]:
		var knee := hip + Vector2(s * (24.0 + 4.0 * b), 72.0)
		if pose == "down":
			knee += Vector2(s * 10.0, -6.0)
		limb(c, hip + Vector2(s * 20.0, 0), knee, 32.0, SUIT)
		limb(c, knee, Vector2(s * 30.0, -14.0), 28.0, SUIT)
		c.draw_line(knee + Vector2(s * 2.0, 6.0), Vector2(s * 30.0, -18.0), SUIT_DK, 2.0)       # The crease
		box(c, Rect2(s * 30.0 - 22.0, -16.0, 44.0, 16.0), Color(0.02, 0.02, 0.03), 2.0)      # Shoes
		c.draw_line(Vector2(s * 30.0 - 14.0, -12.0), Vector2(s * 30.0 + 4.0, -12.0), Color(1, 1, 1, 0.35), 2.0)
	var up := Vector2(sin(lean), -cos(lean)) * sq
	var side := Vector2(cos(lean), sin(lean))
	var neck := hip + up * 130.0
	poly(c, PackedVector2Array([hip - side * 40.0, hip + side * 40.0, neck + side * 56.0 - up * 16.0, neck + side * 44.0, neck - side * 44.0, neck - side * 56.0 - up * 16.0]), SUIT)
	poly(c, PackedVector2Array([neck - side * 20.0, neck + side * 20.0, neck - up * 62.0]), SHIRT)                  # The shirt
	for s: float in [-1.0, 1.0]:                                                                                     # Lapels
		c.draw_colored_polygon(PackedVector2Array([neck + side * s * 20.0, neck + side * s * 40.0, neck + side * s * 24.0 - up * 50.0, neck - up * 66.0]), SUIT_DK)
		c.draw_line(neck + side * s * 40.0, neck + side * s * 24.0 - up * 50.0, TRIM.darkened(0.3), 2.0)
	poly(c, PackedVector2Array([neck - side * 8.0, neck + side * 8.0, neck + up * -70.0 + side * 5.0, neck + up * -80.0, neck + up * -70.0 - side * 5.0]), TRIM)  # Tie
	for k in 2:                                                                                                     # Buttons
		c.draw_circle(neck - up * (86.0 + k * 16.0) + side * 4.0, 3.5, TRIM)
	c.draw_rect(Rect2(neck + side * 22.0 - up * 30.0, Vector2(14, 4)), TRIM)                                       # Pocket square
	c.draw_line(hip - side * 40.0 + up * 8.0, hip + side * 40.0 + up * 8.0, TRIM, 5.0)
	box(c, Rect2(hip + up * 8.0 - Vector2(7, 5), Vector2(14, 10)), STEEL, 2.0)
	# Arms: the far one holds the tool (it taps the beat), the near one points the lane
	var shf := neck + side * -54.0 + up * -6.0
	var shn := neck + side * 54.0 + up * -6.0
	var tool_hand := shf + Vector2(-34.0, 110.0 - 6.0 * b)
	var elf := shf.lerp(tool_hand, 0.5) + Vector2(-10, 0)
	limb(c, shf, elf, 26.0, SUIT)
	limb(c, elf, tool_hand, 24.0, SUIT)
	c.draw_line(shf.lerp(elf, 0.45) + Vector2(-12, 0), shf.lerp(elf, 0.45) + Vector2(12, 0), TRIM, 5.0)      # Armband
	_guard_tool(c, stage, tool_hand, t)
	hand(c, tool_hand, Vector2(0.2, 1.0), CLOUD, 12.0)
	var aim := {"left": Vector2(-150, 10), "right": Vector2(150, -10), "up": Vector2(30, -170), "down": Vector2(60, 120)}.get(pose, Vector2(30 + 6.0 * b, 110 - 8.0 * b)) as Vector2
	var hnd := shn + aim
	var el := shn.lerp(hnd, 0.5) + Vector2(0, 10)
	limb(c, shn, el, 26.0, SUIT)
	limb(c, el, hnd, 24.0, SUIT)
	c.draw_line(el.lerp(hnd, 0.78) + (hnd - el).orthogonal().normalized() * 13.0, el.lerp(hnd, 0.78) - (hnd - el).orthogonal().normalized() * 13.0, TRIM, 4.0)  # Cuff
	hand(c, hnd, aim, CLOUD, 12.0)
	for s: float in [-1.0, 1.0]:                                                                                     # Epaulettes
		var ep := shn if s > 0.0 else shf
		box(c, Rect2(ep - Vector2(16, 7), Vector2(32, 10)), TRIM, 2.0)
		for k in 4:
			c.draw_line(ep + Vector2(-12 + k * 8, 3), ep + Vector2(-12 + k * 8, 11), TRIM.darkened(0.2), 2.0)
	# The head: a knot of black cloud (wisps rise off it), two violet eyes, a glowing mouth when it sings
	var head := neck + Vector2(0, -44) + hoff
	var rng := RandomNumberGenerator.new()
	rng.seed = 7 + variant
	for i in 5:                                                                                                       # Wisps
		var k := fmod(t * 0.5 + float(i) * 0.2, 1.0)
		c.draw_circle(head + Vector2(sin(float(i) * 2.1 + t) * 22.0, -30.0 - k * 60.0), 9.0 * (1.0 - k), Color(CLOUD.r, CLOUD.g, CLOUD.b, 0.8 * (1.0 - k)))
	for i in 9:
		var a := TAU * float(i) / 9.0 + sin(t * 1.5 + float(i)) * 0.15
		blob(c, head + Vector2(cos(a), sin(a) * 0.9) * rng.randf_range(20, 30), rng.randf_range(16, 22), CLOUD)
	c.draw_circle(head, 30.0, CLOUD)
	for i in 4:
		c.draw_circle(head + Vector2(rng.randf_range(-20, 20), rng.randf_range(-24, 0)), rng.randf_range(5, 9), CLOUD_HI)
	var eye := EYE if pose != "miss" else Color(1.0, 0.3, 0.3)
	for s: float in [-1.0, 1.0]:
		var ep2 := head + Vector2(s * 12.0, 2.0)
		c.draw_circle(ep2, 12.0, Color(eye.r, eye.g, eye.b, 0.2))
		c.draw_circle(ep2, 6.0, eye)
		c.draw_circle(ep2 + Vector2(-1.5, -1.5), 2.0, Color(1, 1, 1, 0.9))
		c.draw_line(ep2 + Vector2(-s * 8.0, -10.0), ep2 + Vector2(s * 7.0, -7.0 - (3.0 if sing else 0.0)), CLOUD_HI, 3.0)   # Brows
	if sing:
		c.draw_circle(head + Vector2(0, 16), 7.0, Color(eye.r, eye.g, eye.b, 0.35))
		c.draw_rect(Rect2(head + Vector2(-8, 12), Vector2(16, 7)), eye.darkened(0.2))
	else:
		c.draw_line(head + Vector2(-7, 16), head + Vector2(7, 16), CLOUD_HI, 2.5)


static func _guard_tool(c, stage: String, hnd: Vector2, t: float) -> void:
	match stage:
		"chair":                                                                         # The big lever of the chair
			box(c, Rect2(hnd.x - 30.0, -60.0, 60.0, 60.0), STEEL_SH)
			c.draw_rect(Rect2(hnd.x - 24.0, -54.0, 48.0, 8.0), HAZARD)
			c.draw_circle(Vector2(hnd.x - 18.0, -20.0), 4.0, Color(0.2, 1.0, 0.3, 0.6 + 0.4 * sin(t * 5.0)))
			c.draw_circle(Vector2(hnd.x - 6.0, -20.0), 4.0, Color(1.0, 0.25, 0.2))
			limb(c, Vector2(hnd.x, -40.0), hnd, 10.0, STEEL)
			blob(c, hnd + Vector2(0, -6), 14.0, Color(0.9, 0.15, 0.1))
			c.draw_circle(hnd + Vector2(-4, -10), 4.0, Color(1, 0.6, 0.55))
		"cross":                                                                         # A spear
			c.draw_line(hnd + Vector2(0, 150), hnd + Vector2(0, -210), INK, 10.0)
			c.draw_line(hnd + Vector2(0, 150), hnd + Vector2(0, -210), WOOD, 6.0)
			for k in 3:
				c.draw_line(hnd + Vector2(-5, -150 + k * 6), hnd + Vector2(5, -146 + k * 6), LEATHER, 3.0)
			poly(c, PackedVector2Array([hnd + Vector2(0, -260), hnd + Vector2(12, -210), hnd + Vector2(-12, -210)]), STEEL)
			c.draw_line(hnd + Vector2(0, -255), hnd + Vector2(0, -214), Color(1, 1, 1, 0.5), 2.0)
		"rip":                                                                           # A wrench for the winches
			limb(c, hnd, hnd + Vector2(-20, 70), 10.0, STEEL)
			c.draw_arc(hnd + Vector2(-24, 82), 14.0, 0.5, 5.6, 12, INK, 9.0, true)
			c.draw_arc(hnd + Vector2(-24, 82), 14.0, 0.5, 5.6, 12, STEEL, 5.0, true)


# ============================================================
# THE ROOMS
# ============================================================
static func _wall_col(stage: String) -> Color:
	match stage:
		"cross":
			return Color(0.06, 0.05, 0.11)
		"rip":
			return Color(0.09, 0.07, 0.07)
	return Color(0.07, 0.06, 0.10)


## The whole room (both layers) - for callers without their own static layer.
static func draw_room(c, stage: String, sz: Vector2, t: float, dark: float) -> void:
	draw_room_static(c, stage, sz)
	draw_room_anim(c, stage, sz, t)
	if dark > 0.0:
		c.draw_rect(Rect2(Vector2.ZERO, sz), Color(0, 0, 0, clampf(dark, 0.0, 0.92)))


## What never moves (drawn ONCE into its own layer): walls of brick, the floor, pipes, cables, props, shadows.
static func draw_room_static(c, stage: String, sz: Vector2) -> void:
	var wall := _wall_col(stage)
	var floor_c := Color(0.12, 0.10, 0.10) if stage == "rip" else Color(0.11, 0.10, 0.13)
	var fy := sz.y * 0.80
	c.draw_rect(Rect2(Vector2(-sz.x * 0.3, -sz.y * 0.3), sz * 1.6), wall)             # (wider than the screen: the camera moves)
	# Bricks
	var bh := 34.0
	var bw := 78.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var row := 0
	var y := -sz.y * 0.3
	while y < fy:
		c.draw_line(Vector2(-sz.x * 0.3, y), Vector2(sz.x * 1.3, y), wall.darkened(0.45), 2.0)
		var x := -sz.x * 0.3 + (bw * 0.5 if row % 2 == 1 else 0.0)
		while x < sz.x * 1.3:
			c.draw_line(Vector2(x, y), Vector2(x, minf(y + bh, fy)), wall.darkened(0.45), 2.0)
			if rng.randf() < 0.16:
				c.draw_rect(Rect2(x + 2, y + 2, bw - 4, minf(bh, fy - y) - 4), Color(1, 1, 1, 0.025) if rng.randf() < 0.5 else Color(0, 0, 0, 0.18))
			x += bw
		y += bh
		row += 1
	# Ceiling beams
	c.draw_rect(Rect2(-sz.x * 0.3, -sz.y * 0.3, sz.x * 1.6, sz.y * 0.34), Color(0.03, 0.02, 0.05))
	for i in 7:
		var bx := -sz.x * 0.2 + float(i) * sz.x * 0.23
		c.draw_rect(Rect2(bx, -sz.y * 0.3, 26, sz.y * 0.36), Color(0.08, 0.07, 0.09))
		c.draw_rect(Rect2(bx, -sz.y * 0.3, 6, sz.y * 0.36), Color(0.12, 0.11, 0.13))
	# Pipes along the wall, with flanges and valves
	for p in 2:
		var py := sz.y * (0.30 + 0.07 * p)
		c.draw_line(Vector2(-sz.x * 0.3, py), Vector2(sz.x * 1.3, py), INK, 20.0)
		c.draw_line(Vector2(-sz.x * 0.3, py), Vector2(sz.x * 1.3, py), Color(0.20, 0.19, 0.21), 14.0)
		c.draw_line(Vector2(-sz.x * 0.3, py - 3), Vector2(sz.x * 1.3, py - 3), Color(0.30, 0.29, 0.32), 3.0)
		var fx := -sz.x * 0.25 + float(p) * 60.0
		while fx < sz.x * 1.3:
			c.draw_rect(Rect2(fx - 4, py - 12, 8, 24), Color(0.15, 0.14, 0.16))
			fx += 190.0
	c.draw_circle(Vector2(sz.x * 0.88, sz.y * 0.30), 12.0, Color(0.55, 0.12, 0.1))
	c.draw_line(Vector2(sz.x * 0.88 - 12, sz.y * 0.30), Vector2(sz.x * 0.88 + 12, sz.y * 0.30), INK, 3.0)
	# The floor: slabs in perspective, grime, the wall's foot
	c.draw_rect(Rect2(-sz.x * 0.3, fy, sz.x * 1.6, sz.y * 0.5), floor_c)
	c.draw_rect(Rect2(-sz.x * 0.3, fy - 8, sz.x * 1.6, 10), Color(0.05, 0.04, 0.06))
	for i in 22:
		var xx := -sz.x * 0.3 + sz.x * 1.6 * (float(i) / 21.0)
		c.draw_line(Vector2(sz.x * 0.5 + (xx - sz.x * 0.5) * 0.35, fy), Vector2(xx, sz.y * 1.2), Color(0, 0, 0, 0.35), 2.0)
	for k in 5:
		var yy := fy + (sz.y * 0.4) * pow(float(k + 1) / 6.0, 1.6)
		c.draw_line(Vector2(-sz.x * 0.3, yy), Vector2(sz.x * 1.3, yy), Color(0, 0, 0, 0.3), 2.0)
	for i in 9:
		c.draw_circle(Vector2(rng.randf_range(-0.1, 1.1) * sz.x, rng.randf_range(fy + 20, sz.y * 1.05)), rng.randf_range(20, 60), Color(0, 0, 0, 0.12))
	match stage:
		"chair":
			# A control console on the wall: dials, switches, a cable bundle to the chair
			var cr := Rect2(sz.x * 0.02, sz.y * 0.42, sz.x * 0.13, sz.y * 0.3)
			c.draw_rect(cr.grow(4), INK)
			c.draw_rect(cr, Color(0.18, 0.19, 0.22))
			c.draw_rect(Rect2(cr.position + Vector2(8, 8), Vector2(cr.size.x - 16, cr.size.y * 0.3)), Color(0.05, 0.08, 0.06))
			for k in 3:
				var dp := cr.position + Vector2(cr.size.x * (0.22 + 0.28 * k), cr.size.y * 0.55)
				c.draw_circle(dp, 12.0, INK)
				c.draw_circle(dp, 10.0, Color(0.85, 0.83, 0.75))
			for k in 6:
				c.draw_rect(Rect2(cr.position + Vector2(10 + k * (cr.size.x - 20) / 6.0, cr.size.y * 0.78), Vector2(8, 14)), Color(0.12, 0.12, 0.14))
			for k in 3:
				c.draw_line(cr.end - Vector2(cr.size.x * 0.2, 0), Vector2(sz.x * 0.62, fy + 30 + k * 8), Color(0.04, 0.04, 0.05), 6.0)
			for k in 3:                                                                    # Cables along the wall
				c.draw_line(Vector2(-sz.x * 0.3, sz.y * (0.2 + 0.05 * k)), Vector2(sz.x * 1.3, sz.y * (0.25 + 0.05 * k)), Color(0.15, 0.15, 0.18), 5.0)
			c.draw_line(Vector2(sz.x * 0.7, -sz.y * 0.3), Vector2(sz.x * 0.7, sz.y * 0.12), INK, 3.0)     # The lamp's cord
			var lamp := Vector2(sz.x * 0.7, sz.y * 0.13)
			c.draw_colored_polygon(PackedVector2Array([lamp + Vector2(-34, 14), lamp + Vector2(34, 14), lamp + Vector2(14, -6), lamp + Vector2(-14, -6)]), STEEL_SH)
		"cross":
			for i in 3:                                                                    # Tall windows onto the Storm (frames)
				var wr := Rect2(sz.x * (0.12 + 0.3 * i), sz.y * 0.08, sz.x * 0.12, sz.y * 0.45)
				c.draw_rect(wr, Color(0.12, 0.08, 0.2))
				c.draw_circle(wr.position + Vector2(wr.size.x * 0.5, wr.size.y * 0.3), wr.size.x * 0.25, Color(0.2, 0.15, 0.3))
				c.draw_rect(wr, INK, false, 6.0)
				c.draw_line(wr.position + Vector2(wr.size.x * 0.5, 0), wr.position + Vector2(wr.size.x * 0.5, wr.size.y), INK, 4.0)
				c.draw_line(wr.position + Vector2(0, wr.size.y * 0.5), wr.position + Vector2(wr.size.x, wr.size.y * 0.5), INK, 4.0)
				c.draw_rect(Rect2(wr.position.x - 10, wr.end.y, wr.size.x + 20, 12), Color(0.14, 0.12, 0.16))
			for i in 2:                                                                    # Torn cloth hangings
				var hx := sz.x * (0.27 + 0.3 * i)
				var cloth := PackedVector2Array([Vector2(hx - 40, sz.y * 0.06), Vector2(hx + 40, sz.y * 0.06), Vector2(hx + 34, sz.y * 0.5), Vector2(hx + 16, sz.y * 0.44), Vector2(hx, sz.y * 0.52), Vector2(hx - 18, sz.y * 0.45), Vector2(hx - 36, sz.y * 0.5)])
				c.draw_colored_polygon(cloth, Color(0.22, 0.08, 0.3))
				c.draw_line(Vector2(hx - 50, sz.y * 0.06), Vector2(hx + 50, sz.y * 0.06), BRASS, 5.0)
		"rip":
			for i in 2:                                                                    # Pressure tanks
				var tx := sz.x * (0.04 + 0.86 * i)
				c.draw_rect(Rect2(tx - 4, sz.y * 0.36 - 4, sz.x * 0.09 + 8, sz.y * 0.44 + 8), INK)
				c.draw_rect(Rect2(tx, sz.y * 0.36, sz.x * 0.09, sz.y * 0.44), Color(0.30, 0.22, 0.18))
				c.draw_rect(Rect2(tx + 6, sz.y * 0.36, 8, sz.y * 0.44), Color(0.42, 0.32, 0.26))
				for k in 3:
					c.draw_rect(Rect2(tx, sz.y * (0.42 + 0.13 * k), sz.x * 0.09, 6), Color(0.18, 0.14, 0.12))
			for i in 4:                                                                    # Chains hanging from the ceiling
				var cx := sz.x * (0.2 + 0.2 * i)
				var n := 6 + (i % 2) * 3
				for k in n:
					c.draw_arc(Vector2(cx, -sz.y * 0.05 + k * 16.0), 6.0, 0.0, TAU, 8, Color(0.2, 0.19, 0.2), 3.0)
				c.draw_line(Vector2(cx, -sz.y * 0.05 + n * 16.0), Vector2(cx + 8, -sz.y * 0.05 + n * 16.0 + 18), Color(0.3, 0.29, 0.3), 4.0)
			c.draw_circle(Vector2(sz.x * 0.52, fy + sz.y * 0.1), sz.x * 0.08, Color(0.02, 0.02, 0.02, 0.55))   # An oil pool
	# Shadows at the edges (a vignette)
	for k in 4:
		var w := sz.x * (0.05 + 0.04 * k)
		c.draw_rect(Rect2(-sz.x * 0.3, -sz.y * 0.3, sz.x * 0.3 + w, sz.y * 1.6), Color(0, 0, 0, 0.09))
		c.draw_rect(Rect2(sz.x - w, -sz.y * 0.3, sz.x * 0.3 + w, sz.y * 1.6), Color(0, 0, 0, 0.09))


## What moves (every frame): lights, gears, the Storm seeping through the walls, the guards at the back.
static func draw_room_anim(c, stage: String, sz: Vector2, t: float) -> void:
	var fy := sz.y * 0.80
	var wall := _wall_col(stage)
	# The Storm's black mass seeps through the walls
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	for i in 12:
		var p := Vector2(rng.randf() * sz.x, rng.randf() * fy * 0.9)
		var r := rng.randf_range(40, 110)
		c.draw_circle(p + Vector2(sin(t * 0.4 + float(i)) * 8.0, 0), r, Color(0.02, 0.01, 0.04, 0.5))
	match stage:
		"chair":
			var lamp := Vector2(sz.x * 0.7, sz.y * 0.13)
			var fl := 0.06 if fmod(t, 3.7) > 0.08 else 0.015
			c.draw_colored_polygon(PackedVector2Array([lamp + Vector2(-34, 14), lamp + Vector2(34, 14), lamp + Vector2(220, fy - lamp.y), lamp + Vector2(-220, fy - lamp.y)]), Color(1.0, 0.95, 0.7, fl))
			c.draw_circle(lamp + Vector2(0, 12), 9.0, Color(1.0, 0.95, 0.7, 0.4 + fl * 8.0))
			var cr := Rect2(sz.x * 0.02, sz.y * 0.42, sz.x * 0.13, sz.y * 0.3)              # The console: a voltage trace, blinking lights
			@warning_ignore("shadowed_variable_base_class")
			var tr := PackedVector2Array()
			var sw := cr.size.x - 16.0
			for k in 16:
				tr.append(cr.position + Vector2(8 + sw * float(k) / 15.0, cr.size.y * 0.17 + sin(t * 9.0 + float(k) * 0.9) * cr.size.y * 0.1 * (0.4 + bop())))
			c.draw_polyline(tr, Color(0.3, 1.0, 0.4), 2.0)
			for k in 3:
				var dp := cr.position + Vector2(cr.size.x * (0.22 + 0.28 * k), cr.size.y * 0.55)
				c.draw_line(dp, dp + Vector2.from_angle(-PI * 0.8 + sin(t * 3.0 + k) * 0.6 + bop() * 0.4) * 9.0, Color(0.8, 0.1, 0.1), 2.0)
			for k in 6:
				var on := int(t * 4.0 + k * 3) % 5 < 2
				c.draw_circle(cr.position + Vector2(14 + k * (cr.size.x - 20) / 6.0, cr.size.y * 0.74), 3.0, Color(1.0, 0.3, 0.2) if on else Color(0.3, 0.08, 0.06))
		"cross":
			for i in 3:
				var wr := Rect2(sz.x * (0.12 + 0.3 * i), sz.y * 0.08, sz.x * 0.12, sz.y * 0.45)
				if fmod(t + float(i) * 1.7, 5.0) < 0.12:
					c.draw_rect(wr.grow(-3), Color(0.7, 0.7, 1.0, 0.6))
			for i in 4:                                                                    # Candles
				var cp := Vector2(sz.x * (0.08 + 0.28 * i), fy - 4)
				c.draw_rect(Rect2(cp - Vector2(5, 26), Vector2(10, 26)), Color(0.85, 0.8, 0.7))
				var fl2 := 1.0 + 0.2 * sin(t * 13.0 + i * 2.0)
				c.draw_circle(cp - Vector2(0, 34), 14.0 * fl2, Color(1.0, 0.6, 0.2, 0.12))
				c.draw_colored_polygon(PackedVector2Array([cp - Vector2(4, 28), cp - Vector2(-4, 28), cp - Vector2(sin(t * 7.0 + i) * 2.0, 28 + 12.0 * fl2)]), Color(1.0, 0.75, 0.3))
		"rip":
			for i in 5:                                                                    # Gears turning on the wall
				var gp := Vector2(sz.x * (0.08 + 0.2 * i), sz.y * 0.18 + 30.0 * float(i % 2))
				var pts := PackedVector2Array()
				for k in 20:
					var a := TAU * float(k) / 20.0 + t * (0.5 if i % 2 == 0 else -0.5)
					pts.append(gp + Vector2.from_angle(a) * (46.0 if k % 2 == 0 else 38.0))
				c.draw_colored_polygon(pts, Color(0.18, 0.16, 0.16))
				c.draw_arc(gp, 26.0, 0.0, TAU, 14, Color(0.24, 0.21, 0.2), 4.0)
				c.draw_circle(gp, 12.0, wall)
			for i in 2:                                                                    # Steam from the tanks
				var sx := sz.x * (0.085 + 0.86 * i)
				for k in 4:
					var kk := fmod(t * 0.6 + float(k) * 0.25 + float(i) * 0.5, 1.0)
					c.draw_circle(Vector2(sx + sin(t + k) * 10.0, sz.y * 0.36 - kk * sz.y * 0.2), 10.0 + 22.0 * kk, Color(0.7, 0.7, 0.72, 0.12 * (1.0 - kk)))
	# The guards at the back, bopping to the beat (FNF's background crowd)
	var b := bop()
	var sw2 := sway()
	for i in 4:
		var gx: float = sz.x * float(([0.19, 0.40, 0.53, 0.84] as Array)[i])
		var gy := fy - 6.0 + 5.0 * b
		var s := 0.42 if i == 1 or i == 2 else 0.5
		var col := Color(0.035, 0.03, 0.05)
		var lean := sw2 * 6.0 * (0.4 + 0.6 * b) * (1.0 if i % 2 == 0 else -1.0)
		c.draw_rect(Rect2(gx - 26.0 * s, gy - 150.0 * s, 52.0 * s, 150.0 * s), col)
		c.draw_colored_polygon(PackedVector2Array([Vector2(gx - 40.0 * s, gy - 145.0 * s), Vector2(gx + 40.0 * s, gy - 145.0 * s), Vector2(gx + 30.0 * s + lean, gy - 250.0 * s), Vector2(gx - 30.0 * s + lean, gy - 250.0 * s)]), col)
		var hp := Vector2(gx + lean * 1.4, gy - 285.0 * s + 6.0 * b)
		c.draw_circle(hp, 38.0 * s, col)
		c.draw_circle(hp + Vector2(-18.0 * s, 8.0 * s), 24.0 * s, col)
		c.draw_circle(hp + Vector2(18.0 * s, 6.0 * s), 26.0 * s, col)
		for e: float in [-1.0, 1.0]:
			c.draw_circle(hp + Vector2(e * 12.0 * s, 2.0), 3.5, Color(EYE.r, EYE.g, EYE.b, 0.75))
