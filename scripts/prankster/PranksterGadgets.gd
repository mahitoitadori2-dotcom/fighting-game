class_name PranksterGadgets
extends RefCounted
## JESTER and JOKER's explosives (BELLY OF THE MONSTROSITY, 2026-12-06). Self-contained nodes that find
## their targets by DISTANCE (like TechGadgets) and hit with CombatManager.apply_hit, so blocking, damage
## numbers and K.O.s work as usual. They freeze during a Time Stop like everything else of their owner.
## The owner is any Fighter: the playable Jester / Joker (Prankster) or their Story versions (PranksterFoe:
## the Unnamed Figures and the sparring partners) - `mult` scales the damage (the Figures hit at half).
##
##   Bomb      planted on the floor: goes off when a foe walks near (after arming) or when the fuse ends
##   Grenade   thrown in an arc, explodes where it lands (or on a foe it touches)
##   Cracker   a little firecracker: pops after a short delay
##   FireTrail flames on the floor (Smoke Roll): burns each foe once
##   Spin      lit bombs on chains circling the owner, then all of them go off
##   Sticky    flies straight, STICKS to the first foe, then goes off
##   Firework  shot up into the sky, bursts into a rain of fire over the arena
##   Burn      BURNING: small damage ticks on a fighter

const BLACK := Color(0, 0, 0)
const IRON := Color(0.16, 0.16, 0.19)
const IRON_HI := Color(0.42, 0.42, 0.48)
const SPARK := Color(1.0, 0.78, 0.25)
const FLAME := Color(1.0, 0.45, 0.10)
const FLAME_HI := Color(1.0, 0.85, 0.35)


static func foes(owner: Fighter) -> Array:
	var out: Array = []
	if owner == null or not is_instance_valid(owner) or not owner.is_inside_tree():
		return out
	for n in owner.get_tree().get_nodes_in_group("fighters"):
		var f := n as Fighter
		if f != null and f != owner and not f.is_dead and not CombatManager.are_allies(owner, f):
			out.append(f)
	return out


static func center_of(f: Fighter) -> Vector2:
	return f.global_position + Vector2(0, -f.data.body_size.y * 0.5)


## One hit on one fighter. fire = it also sets them BURNING.
static func hit(owner: Fighter, f: Fighter, dmg: int, kb: Vector2, move: String, kind: String = "explosion",
		fire: bool = false, blockable: bool = true) -> void:
	if dmg <= 0 or f == null or not is_instance_valid(f) or f.is_dead:
		return
	var h := HitData.new()
	h.source = owner
	h.damage = dmg
	h.knockback = kb
	h.origin = owner.global_position if is_instance_valid(owner) else f.global_position
	h.hit_type = kind
	h.move = move
	h.blockable = blockable
	CombatManager.apply_hit(h, f)
	if fire and is_instance_valid(f) and not f.is_dead:
		ignite(owner, f)


## A blast: everyone (not the owner's side) within `r` of `pos`. Returns how many it hit.
static func blast(owner: Fighter, pos: Vector2, r: float, dmg: int, kb: Vector2, move: String, fire: bool = true) -> int:
	var n := 0
	if owner == null or not is_instance_valid(owner):
		return 0
	for f in foes(owner):
		var fc := center_of(f as Fighter)
		if fc.distance_to(pos) > r + (f as Fighter).data.body_size.x * 0.5:
			continue
		var dx := signf(fc.x - pos.x)
		if dx == 0.0:
			dx = 1.0
		hit(owner, f, dmg, Vector2(dx * kb.x, kb.y), move, "explosion", fire)
		n += 1
	Effects.explosion(owner, pos, r * 0.8, true, true)
	SoundManager.play_sfx("explosion", -4.0)
	return n


## BURNING: a few small ticks (one Burn node per fighter, refreshed by new flames).
static func ignite(owner: Fighter, f: Fighter) -> void:
	var d := owner.data as PranksterData if is_instance_valid(owner) else null
	var ticks := d.burn_ticks if d != null else 3
	var b := f.get_node_or_null("PranksterBurn") as Burn
	if b != null:
		b.ticks = maxi(b.ticks, ticks)
		return
	b = Burn.new()
	b.name = "PranksterBurn"
	b.source = owner
	b.ticks = ticks
	b.damage = d.burn_damage if d != null else 1
	f.add_child(b)


## Damage scale of an owner (PranksterFoe: the Unnamed Figures at half strength).
static func mult(owner: Fighter) -> float:
	if owner != null and is_instance_valid(owner) and owner.has_method("gadget_mult"):
		return float(owner.call("gadget_mult"))
	return 1.0


static func scaled(owner: Fighter, dmg: int) -> int:
	return maxi(1, roundi(float(dmg) * mult(owner)))


static func frozen(owner: Fighter) -> bool:
	return owner != null and is_instance_valid(owner) and owner.is_time_frozen()


## The bomb drawing: a round iron bomb, a gold / steel band, a fuse with a spark.
static func draw_bomb(c: Variant, p: Vector2, r: float, band: Color, t: float, lit := true) -> void:
	c.draw_circle(p, r + 2.0, BLACK)
	c.draw_circle(p, r, IRON)
	c.draw_circle(p + Vector2(-r * 0.35, -r * 0.35), r * 0.35, IRON_HI)
	c.draw_line(p + Vector2(-r, 1), p + Vector2(r, 1), band, maxf(r * 0.3, 2.0))
	var cap := p + Vector2(r * 0.45, -r * 0.85)
	c.draw_rect(Rect2(cap - Vector2(3, 3), Vector2(6, 5)), BLACK)
	var tip := cap + Vector2(4, -7)
	c.draw_line(cap, tip, Color(0.55, 0.40, 0.25), 2.0)
	if lit:
		var k := 0.6 + 0.4 * sin(t * 40.0)
		c.draw_circle(tip, 3.5 * k + 1.0, Color(SPARK.r, SPARK.g, SPARK.b, 0.6))
		c.draw_circle(tip, 1.8, Color(1, 1, 0.85))


# ============================================================
class Burn extends Node:
	var source: Fighter
	var ticks := 4
	var damage := 1
	var _t := 0.0

	func _process(delta: float) -> void:
		var v := get_parent() as Fighter
		if v == null or v.is_dead or ticks <= 0:
			queue_free()
			return
		v.burn_timer = maxf(v.burn_timer, 0.6)                       # (The BURNING status icon)
		if PranksterGadgets.frozen(v):
			return
		_t += delta
		if _t < 0.5:
			return
		_t = 0.0
		ticks -= 1
		v.take_damage(damage, Vector2.ZERO, "prankster_burn")


# ============================================================
## Planted bomb (Jester 1, Minefield, the Figures).
class Bomb extends Node2D:
	var owner_f: Fighter
	var fuse := 7.0
	var arm := 0.5
	var trigger := 70.0
	var radius := 110.0
	var damage := 11
	var knockback := Vector2(380, -420)
	var move := "bomb_plant"
	var band := Color(0.95, 0.75, 0.2)
	var mine := false                     # Minefield: flatter, blinks red
	var _t := 0.0

	func _ready() -> void:
		z_index = 2
		add_to_group("prankster_bombs")

	func _process(delta: float) -> void:
		if owner_f == null or not is_instance_valid(owner_f):
			queue_free()
			return
		if PranksterGadgets.frozen(owner_f):
			return
		_t += delta
		fuse -= delta
		if fuse <= 0.0:
			go_off()
			return
		if _t >= arm:
			for f in PranksterGadgets.foes(owner_f):
				var fp: Vector2 = (f as Fighter).global_position
				if absf(fp.x - global_position.x) < trigger and absf(fp.y - global_position.y) < 120.0:
					go_off()
					return
		queue_redraw()

	func go_off() -> void:
		if is_queued_for_deletion():
			return
		var n := PranksterGadgets.blast(owner_f, global_position + Vector2(0, -24), radius, PranksterGadgets.scaled(owner_f, damage), knockback, move)
		if n > 0 and owner_f is Prankster:
			(owner_f as Prankster).bomb_hits += n
		Effects.shake(self, 7.0)
		queue_free()

	func _paint_all() -> void:
		var blink := fuse < 1.5 and fmod(_t, 0.25) < 0.12
		if mine:
			_cv.draw_rect(Rect2(-14, -8, 28, 8), PranksterGadgets.BLACK)
			_cv.draw_rect(Rect2(-12, -7, 24, 6), PranksterGadgets.IRON)
			_cv.draw_circle(Vector2(0, -9), 3.0, Color(1, 0.15, 0.1) if (fmod(_t, 0.6) < 0.3 or blink) else Color(0.35, 0.05, 0.05))
			return
		PranksterGadgets.draw_bomb(_cv, Vector2(0, -13), 12.0, Color(1, 0.3, 0.2) if blink else band, _t)
		if _t < arm:
			_cv.draw_arc(Vector2(0, -13), 18.0, -PI * 0.5, -PI * 0.5 + TAU * (_t / arm), 16, Color(1, 1, 1, 0.5), 2.0)


# ============================================================
## Lobbed grenade (Joker 1, The Big Laugh, the Figures).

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
class Grenade extends Node2D:
	var owner_f: Fighter
	var vel := Vector2(560, -620)
	var gravity := 1900.0
	var radius := 105.0
	var damage := 11
	var knockback := Vector2(360, -380)
	var move := "grenade"
	var band := Color(0.70, 0.80, 1.0)
	var floor_y := INF
	var life := 2.5
	var _t := 0.0

	func _ready() -> void:
		z_index = 6

	func _process(delta: float) -> void:
		if owner_f == null or not is_instance_valid(owner_f):
			queue_free()
			return
		if PranksterGadgets.frozen(owner_f):
			return
		_t += delta
		life -= delta
		vel.y += gravity * delta
		global_position += vel * delta
		if life <= 0.0 or (vel.y > 0.0 and global_position.y >= floor_y - 8.0):
			_boom()
			return
		for f in PranksterGadgets.foes(owner_f):
			if PranksterGadgets.center_of(f as Fighter).distance_to(global_position) < 36.0:
				_boom()
				return
		queue_redraw()

	func _boom() -> void:
		var n := PranksterGadgets.blast(owner_f, global_position + Vector2(0, -10), radius, PranksterGadgets.scaled(owner_f, damage), knockback, move)
		if n > 0 and owner_f is Prankster:
			(owner_f as Prankster).bomb_hits += n
		queue_free()

	func _paint_all() -> void:
		_cv.draw_set_transform(Vector2.ZERO, _t * 9.0, Vector2.ONE)
		PranksterGadgets.draw_bomb(_cv, Vector2.ZERO, 9.0, band, _t)
		_cv.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ============================================================
## A little firecracker (Firecracker Hop).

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
class Cracker extends Node2D:
	var owner_f: Fighter
	var delay := 0.4
	var damage := 3
	var radius := 60.0
	var _t := 0.0

	func _ready() -> void:
		z_index = 3

	func _process(delta: float) -> void:
		if owner_f == null or not is_instance_valid(owner_f):
			queue_free()
			return
		if PranksterGadgets.frozen(owner_f):
			return
		_t += delta
		if _t >= delay:
			for f in PranksterGadgets.foes(owner_f):
				if PranksterGadgets.center_of(f as Fighter).distance_to(global_position + Vector2(0, -20)) <= radius + 26.0:
					var dx := signf((f as Fighter).global_position.x - global_position.x)
					PranksterGadgets.hit(owner_f, f, PranksterGadgets.scaled(owner_f, damage), Vector2(dx * 160.0, -180.0), "firecracker", "explosion", false)
			Effects.hit_sparks(self, global_position + Vector2(0, -12), 7, 1.1)
			SoundManager.play_sfx("punch", -10.0)
			queue_free()
			return
		queue_redraw()

	func _paint_all() -> void:
		_cv.draw_rect(Rect2(-3, -16, 6, 14), Color(0.85, 0.15, 0.12))
		_cv.draw_rect(Rect2(-3, -16, 6, 14), PranksterGadgets.BLACK, false, 1.5)
		var k := 0.5 + 0.5 * sin(_t * 50.0)
		_cv.draw_circle(Vector2(0, -19), 2.0 + 2.0 * k, PranksterGadgets.SPARK)


# ============================================================
## Flames left on the floor (Smoke Roll): each foe is burned once.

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
class FireTrail extends Node2D:
	var owner_f: Fighter
	var width := 140.0
	var life := 1.6
	var damage := 4
	var _hit := {}
	var _t := 0.0

	func _ready() -> void:
		z_index = 1

	func _process(delta: float) -> void:
		if owner_f == null or not is_instance_valid(owner_f):
			queue_free()
			return
		if PranksterGadgets.frozen(owner_f):
			return
		_t += delta
		life -= delta
		if life <= 0.0:
			queue_free()
			return
		for f in PranksterGadgets.foes(owner_f):
			var ff := f as Fighter
			if _hit.has(ff.get_instance_id()):
				continue
			if absf(ff.global_position.x - global_position.x) < width * 0.5 and absf(ff.global_position.y - global_position.y) < 60.0:
				_hit[ff.get_instance_id()] = true
				PranksterGadgets.hit(owner_f, ff, PranksterGadgets.scaled(owner_f, damage), Vector2(0, -160), "smoke_roll_fire", "fire", true)
		queue_redraw()

	func _paint_all() -> void:
		var fade := clampf(life / 0.5, 0.0, 1.0)
		var n := int(width / 18.0)
		for i in n:
			var x := -width * 0.5 + (float(i) + 0.5) * width / float(n)
			var h := 18.0 + 12.0 * sin(_t * 11.0 + float(i) * 1.7)
			var pts := PackedVector2Array([Vector2(x - 9, 0), Vector2(x + 9, 0), Vector2(x + 2, -h)])
			_cv.draw_colored_polygon(pts, Color(PranksterGadgets.FLAME.r, PranksterGadgets.FLAME.g, PranksterGadgets.FLAME.b, 0.85 * fade))
			_cv.draw_colored_polygon(PackedVector2Array([Vector2(x - 4, 0), Vector2(x + 4, 0), Vector2(x + 1, -h * 0.55)]), Color(PranksterGadgets.FLAME_HI.r, PranksterGadgets.FLAME_HI.g, PranksterGadgets.FLAME_HI.b, fade))


# ============================================================
## BOMB SPIN: lit bombs on chains circling the owner, then they all go off.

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
class Spin extends Node2D:
	var owner_f: Fighter
	var time := 1.6
	var radius := 115.0
	var tick := 0.25
	var tick_damage := 3
	var blast_damage := 10
	var blast_radius := 150.0
	var bombs := 4
	var band := Color(0.95, 0.75, 0.2)
	var _t := 0.0
	var _tick_t := 0.0

	func _ready() -> void:
		z_index = 5

	func _process(delta: float) -> void:
		if owner_f == null or not is_instance_valid(owner_f) or owner_f.is_dead:
			queue_free()
			return
		global_position = owner_f.global_position + Vector2(0, -64)
		if PranksterGadgets.frozen(owner_f):
			return
		_t += delta
		_tick_t -= delta
		if _tick_t <= 0.0:
			_tick_t = tick
			for f in PranksterGadgets.foes(owner_f):
				var fc := PranksterGadgets.center_of(f as Fighter)
				if fc.distance_to(global_position) <= radius + 30.0:
					var dx := signf(fc.x - global_position.x)
					PranksterGadgets.hit(owner_f, f, PranksterGadgets.scaled(owner_f, tick_damage), Vector2(dx * 140.0, -120.0), "bomb_spin", "melee", false)
			SoundManager.play_sfx("chain", -12.0)
		if _t >= time:
			for i in bombs:
				var a := _angle(i)
				Effects.explosion(owner_f, global_position + Vector2.from_angle(a) * radius, 50.0, true, true)
			var n := PranksterGadgets.blast(owner_f, global_position, blast_radius, PranksterGadgets.scaled(owner_f, blast_damage), Vector2(520, -460), "bomb_spin")
			if owner_f is Prankster:
				(owner_f as Prankster).bomb_hits += n
				if n >= 2 and (owner_f as Prankster).is_human():
					Achievements.unlock("jj_spin_two")
			Effects.shake(self, 12.0)
			queue_free()
			return
		queue_redraw()

	func _angle(i: int) -> float:
		return _t * 11.0 + TAU * float(i) / float(bombs)

	func _paint_all() -> void:
		_cv.draw_arc(Vector2.ZERO, radius, 0.0, TAU, 40, Color(1.0, 0.6, 0.2, 0.18), 10.0)
		for i in bombs:
			var p := Vector2.from_angle(_angle(i)) * radius
			_cv.draw_line(Vector2.ZERO, p, PranksterGadgets.BLACK, 3.0)
			_cv.draw_line(Vector2.ZERO, p, Color(0.55, 0.55, 0.6), 1.5)
			PranksterGadgets.draw_bomb(_cv, p, 10.0, band, _t)


# ============================================================
## Sticky bomb (Joker G1): flies straight, sticks to the first foe, then goes off.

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
class Sticky extends Node2D:
	var owner_f: Fighter
	var dir := 1.0
	var speed := 780.0
	var fuse := 1.6
	var damage := 18
	var life := 1.2
	var _stuck: Fighter = null
	var _off := Vector2.ZERO
	var _t := 0.0

	func _ready() -> void:
		z_index = 7

	func _process(delta: float) -> void:
		if owner_f == null or not is_instance_valid(owner_f):
			queue_free()
			return
		if PranksterGadgets.frozen(owner_f):
			return
		_t += delta
		if _stuck != null:
			if not is_instance_valid(_stuck) or _stuck.is_dead:
				queue_free()
				return
			global_position = _stuck.global_position + _off
			fuse -= delta
			if fmod(fuse, 0.4) < delta:
				SoundManager.play_sfx("count_tick", -6.0)
			if fuse <= 0.0:
				var v := _stuck
				PranksterGadgets.hit(owner_f, v, PranksterGadgets.scaled(owner_f, damage), Vector2(signf(v.global_position.x - owner_f.global_position.x) * 480.0, -520.0), "sticky_bomb", "explosion", true, false)
				Effects.explosion(self, global_position, 90.0, true, true)
				SoundManager.play_sfx("explosion")
				Effects.shake(self, 10.0)
				if owner_f is Prankster and (owner_f as Prankster).is_human():
					Achievements.unlock("jj_sticky")
				queue_free()
				return
		else:
			life -= delta
			global_position.x += dir * speed * delta
			if life <= 0.0:
				Effects.hit_sparks(self, global_position, 4, 0.6)
				queue_free()
				return
			for f in PranksterGadgets.foes(owner_f):
				var ff := f as Fighter
				if PranksterGadgets.center_of(ff).distance_to(global_position) < 40.0:
					_stuck = ff
					_off = global_position - ff.global_position
					Effects.popup(ff, ff.global_position + Vector2(0, -170), "STUCK!", Color(0.7, 0.85, 1.0), 22)
					SoundManager.play_sfx("bite", -8.0)
					break
		queue_redraw()

	func _paint_all() -> void:
		PranksterGadgets.draw_bomb(_cv, Vector2.ZERO, 10.0, Color(0.4, 0.7, 1.0), _t)
		if _stuck != null:
			_cv.draw_circle(Vector2.ZERO, 14.0 + 3.0 * sin(_t * 20.0), Color(0.4, 0.7, 1.0, 0.25))


# ============================================================
## THE GRAND FINALE (Jester G3): a firework rockets up, then a rain of fire falls over the arena.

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
class Firework extends Node2D:
	var owner_f: Fighter
	var sparks := 16
	var spark_damage := 4
	var _t := 0.0
	var _phase := 0                       # 0 = going up, 1 = burst + rain
	var _drops: Array = []                # [pos, vel, alive]
	var _start := Vector2.ZERO

	func _ready() -> void:
		z_index = 8
		_start = global_position
		SoundManager.play_sfx("whoosh")

	func _process(delta: float) -> void:
		if owner_f == null or not is_instance_valid(owner_f):
			queue_free()
			return
		if PranksterGadgets.frozen(owner_f):
			return
		_t += delta
		if _phase == 0:
			global_position.y -= 1100.0 * delta
			if _t >= 0.6:
				_phase = 1
				_burst()
		else:
			var alive := 0
			for d: Array in _drops:
				if not bool(d[2]):
					continue
				alive += 1
				d[1] = (d[1] as Vector2) + Vector2(0, 900.0 * delta)
				d[0] = (d[0] as Vector2) + (d[1] as Vector2) * delta
				var wp: Vector2 = d[0]
				if wp.y > _start.y + 40.0:
					d[2] = false
					continue
				for f in PranksterGadgets.foes(owner_f):
					if PranksterGadgets.center_of(f as Fighter).distance_to(wp) < 44.0:
						PranksterGadgets.hit(owner_f, f, PranksterGadgets.scaled(owner_f, spark_damage), Vector2(0, -200), "grand_finale", "fire", true)
						Effects.hit_sparks(self, wp, 4, 0.8)
						d[2] = false
						break
			if alive == 0 or _t > 4.0:
				queue_free()
				return
		queue_redraw()

	func _burst() -> void:
		var spread := 900.0
		for i in sparks:
			var x := _start.x - spread * 0.5 + spread * (float(i) + randf()) / float(sparks)
			_drops.append([Vector2(x, global_position.y + randf_range(-40, 40)), Vector2(randf_range(-40, 40), randf_range(-120, 60)), true])
		Effects.explosion(self, global_position, 120.0, true, true)
		Effects.gold_burst(self, global_position, 200.0)
		SoundManager.play_sfx("explosion")
		Effects.shake(self, 9.0)

	func _paint_all() -> void:
		if _phase == 0:
			_cv.draw_rect(Rect2(-5, -18, 10, 22), Color(0.9, 0.75, 0.2))
			_cv.draw_rect(Rect2(-5, -18, 10, 22), PranksterGadgets.BLACK, false, 2.0)
			_cv.draw_colored_polygon(PackedVector2Array([Vector2(-6, -18), Vector2(6, -18), Vector2(0, -28)]), Color(0.2, 0.75, 0.3))
			for k in 4:
				_cv.draw_circle(Vector2(randf_range(-4, 4), 8.0 + float(k) * 9.0), 5.0 - float(k), PranksterGadgets.FLAME_HI if k < 2 else PranksterGadgets.FLAME)
			return
		for d: Array in _drops:
			if not bool(d[2]):
				continue
			var lp: Vector2 = (d[0] as Vector2) - global_position
			var v: Vector2 = d[1]
			_cv.draw_line(lp, lp - v * 0.05, Color(1.0, 0.6, 0.2, 0.6), 4.0)
			_cv.draw_circle(lp, 5.0, PranksterGadgets.FLAME_HI)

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
