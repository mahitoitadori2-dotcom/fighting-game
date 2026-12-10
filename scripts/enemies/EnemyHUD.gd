class_name EnemyHUD
extends Node2D
## Floating HUD ABOVE an enemy (world space: follows him, scales with the camera).
## Shows: name, HP bar + numbers, the pattern name while telegraphing ("SPIN DASH!"
## with a big "!"), "ENRAGED" in phase 2, and status icons:
##   STUN (yellow star)  SLOW (purple goo)  BURN (red flame)  FROZEN (time stop clock)

var enemy: BaseEnemy

const W := 104.0


func _ready() -> void:
	z_index = 60
	z_as_relative = false
	position = Vector2(0, -enemy.data.body_size.y - 34.0)


var _last_key := ""


## Redraws ONLY when something shown changed, or while something animates
## (ENRAGED pulse, telegraph flash, spinning stun star). Idle HUD = no redraw.
func _process(_delta: float) -> void:
	visible = enemy != null and is_instance_valid(enemy) and not enemy.is_dead
	if not visible:
		return
	var tt := enemy.telegraph_text()
	var animated := enemy.enraged or tt != "" or enemy.stun_timer > 0.0
	var key := "%d/%d|%s|%s%s%s%s" % [enemy.hp, enemy.data.max_hp, tt, "s" if enemy.stun_timer > 0.0 else "",
		"g" if enemy.goo_timer > 0.0 else "", "b" if enemy.burn_timer > 0.0 else "", "f" if enemy.is_time_frozen() else ""]
	if animated or key != _last_key:
		_last_key = key
		queue_redraw()


func _paint_all() -> void:
	if enemy == null or not is_instance_valid(enemy):
		return
	var t := enemy.anim_time

	if enemy.compact_hud:
		# COMPACT (crowds of the same small enemy - the Monstrosity's pieces): only a short HP bar
		var kc := clampf(float(enemy.hp) / maxf(float(enemy.data.max_hp), 1.0), 0.0, 1.0)
		var bc := Rect2(-24.0, -6, 48.0, 6)
		_cv.draw_rect(bc.grow(1.5), Color(0, 0, 0))
		_cv.draw_rect(Rect2(bc.position, Vector2(48.0 * kc, 6)), Color(0.9, 0.15, 0.15).lerp(Color(0.2, 0.85, 0.3), kc))
		return
	# --- Name (+ ENRAGED above it) ---
	if not Madness.active():                          # MADNESS: no names, only health
		FighterArt.label(_cv, Vector2(0, -16), enemy.enemy_name.to_upper(), 14, Color.WHITE)
	if enemy.enraged:
		var p := 0.6 + 0.4 * sin(t * 8.0)
		FighterArt.label(_cv, Vector2(0, -34), enemy.rage_word, 13, Color(1.0, 0.25 * p, 0.2))

	# --- HP bar (green -> red) + numbers ---
	var k := clampf(float(enemy.hp) / maxf(float(enemy.data.max_hp), 1.0), 0.0, 1.0)
	var bar := Rect2(-W * 0.5, -8, W, 10)
	_cv.draw_rect(bar.grow(2.0), Color(0, 0, 0))
	_cv.draw_rect(bar, Color(0.18, 0.08, 0.08))
	var col := Color(0.9, 0.15, 0.15).lerp(Color(0.2, 0.85, 0.3), k)
	_cv.draw_rect(Rect2(bar.position, Vector2(W * k, 10)), col)
	_cv.draw_rect(Rect2(bar.position, Vector2(W * k, 3)), col.lightened(0.35))
	FighterArt.label(_cv, Vector2(0, 14), "%d / %d" % [enemy.hp, enemy.data.max_hp], 11, Color(1, 1, 1, 0.9))

	# --- Status icons ---
	var icons: Array[String] = []
	if enemy.stun_timer > 0.0:
		icons.append("stun")
	if enemy.goo_timer > 0.0:
		icons.append("slow")
	if enemy.burn_timer > 0.0:
		icons.append("burn")
	if enemy.is_time_frozen():
		icons.append("frozen")
	for i in icons.size():
		_icon(Vector2(W * 0.5 + 12.0 + float(i) * 18.0, -3), icons[i], t)

	# --- Telegraph: pattern name + big "!" ---
	var tt := enemy.telegraph_text()
	if tt != "":
		var flash := Color(1.0, 0.9, 0.2) if fmod(t * 8.0, 1.0) < 0.5 else Color(1.0, 0.3, 0.2)
		FighterArt.label(_cv, Vector2(0, -54), tt, 18, flash)
		_exclamation(Vector2(0, -78), t)


func _icon(p: Vector2, kind: String, t: float) -> void:
	_cv.draw_circle(p, 8.5, Color(0, 0, 0))
	match kind:
		"stun":
			_cv.draw_circle(p, 6.5, Color(0.25, 0.22, 0.1))
			var pts := PackedVector2Array()
			for i in 10:
				var a := TAU * float(i) / 10.0 - PI * 0.5 + t * 3.0
				pts.append(p + Vector2.from_angle(a) * (6.0 if i % 2 == 0 else 2.6))
			_cv.draw_colored_polygon(pts, Color(1.0, 0.9, 0.2))
		"slow":
			_cv.draw_circle(p, 6.5, Color(0.2, 0.08, 0.3))
			_cv.draw_circle(p + Vector2(0, 1.5), 3.5, Color(0.6, 0.3, 0.9))
			_cv.draw_colored_polygon(PackedVector2Array([p + Vector2(-3, 0.5), p + Vector2(3, 0.5), p + Vector2(0, -5)]), Color(0.6, 0.3, 0.9))
		"burn":
			_cv.draw_circle(p, 6.5, Color(0.3, 0.02, 0.02))
			_cv.draw_polygon(PackedVector2Array([p + Vector2(-4, 4), p + Vector2(4, 4), p + Vector2(0.5, -6)]),
				PackedColorArray([Color(1, 0, 0), Color(1, 0, 0), Color(0.55, 0, 0)]))
		"frozen":
			_cv.draw_circle(p, 6.5, Color(0.75, 0.65, 1.0))
			_cv.draw_line(p, p + Vector2(0, -4.5), Color(0, 0, 0), 1.5)
			_cv.draw_line(p, p + Vector2(3.5, 0), Color(0, 0, 0), 1.5)


func _exclamation(p: Vector2, t: float) -> void:
	var s := 1.0 + 0.15 * sin(t * 25.0)
	var bar := PackedVector2Array([p + Vector2(-4, -14) * s, p + Vector2(4, -14) * s, p + Vector2(2.5, 4) * s, p + Vector2(-2.5, 4) * s])
	_cv.draw_colored_polygon(bar, Color(1.0, 0.85, 0.15))
	FighterArt.outline(_cv, bar, 3.0)
	_cv.draw_circle(p + Vector2(0, 10) * s, 5.0 * s, Color(0, 0, 0))
	_cv.draw_circle(p + Vector2(0, 10) * s, 3.4 * s, Color(1.0, 0.85, 0.15))


# ===== DRAWN AS ONE MESH (GraphicsSettings.bake_art: web, phones, FAST / POTATO) =====
# The shapes below are recorded into a MeshCanvas and drawn in a few calls instead of one call each.
var _cv: Variant                           # Where the drawing goes: this node, or the MeshCanvas recorder
var _baked: Array = []                     # The recorded meshes (kept alive until the next redraw)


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
