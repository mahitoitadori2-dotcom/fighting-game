class_name PranksterArt
extends RefCounted
## JESTER and JOKER (lore by the user, 2026-12-06): humans with a regular skin tone, wearing small
## FRAGMENTS of armour. JESTER wears GREEN + GOLD, JOKER SILVER + BLUE. They love explosives: a bandolier
## of little bombs across the chest, a fuse-cord at the belt. Agile, light build.
## Drawn facing RIGHT, origin = feet, about 52 x 124. Flat cartoon, thick black outlines.
## The same drawing is used by the playable fighters (Prankster), their Story versions (PranksterFoe)
## and the portraits. The SHADOW look (the Unnamed Figures, s["shadow"] = true) uses the near-black "shadow"
## palette, with two glowing eyes instead of the face.

const BLACK := Color(0, 0, 0)

const PALETTES := {
	"jester": {"main": Color(0.20, 0.62, 0.28), "shade": Color(0.11, 0.38, 0.17), "hi": Color(0.42, 0.82, 0.45),
		"trim": Color(0.95, 0.76, 0.22), "trim_shade": Color(0.66, 0.48, 0.10), "pants": Color(0.16, 0.28, 0.16),
		"skin": Color(0.93, 0.74, 0.58), "skin_shade": Color(0.76, 0.55, 0.42), "hair": Color(0.55, 0.24, 0.10),
		"eye": Color(0.25, 0.60, 0.25), "armor": Color(0.78, 0.62, 0.28), "armor_hi": Color(1.0, 0.88, 0.50)},
	"joker": {"main": Color(0.72, 0.75, 0.80), "shade": Color(0.46, 0.49, 0.56), "hi": Color(0.92, 0.94, 0.97),
		"trim": Color(0.22, 0.42, 0.88), "trim_shade": Color(0.12, 0.24, 0.58), "pants": Color(0.16, 0.20, 0.34),
		"skin": Color(0.84, 0.64, 0.48), "skin_shade": Color(0.66, 0.46, 0.33), "hair": Color(0.10, 0.10, 0.13),
		"eye": Color(0.30, 0.48, 0.90), "armor": Color(0.62, 0.66, 0.74), "armor_hi": Color(0.90, 0.93, 1.0)},
	# The UNNAMED FIGURES: still in the shadow - black shapes, a little lighter at the edges.
	"shadow": {"main": Color(0.035, 0.03, 0.035), "shade": Color(0.015, 0.012, 0.015), "hi": Color(0.10, 0.08, 0.08),
		"trim": Color(0.06, 0.05, 0.05), "trim_shade": Color(0.03, 0.025, 0.025), "pants": Color(0.03, 0.025, 0.03),
		"skin": Color(0.05, 0.04, 0.04), "skin_shade": Color(0.0, 0.0, 0.0), "hair": Color(0.02, 0.015, 0.02),
		"eye": Color(1.0, 0.8, 0.4), "armor": Color(0.08, 0.07, 0.07), "armor_hi": Color(0.16, 0.12, 0.10)},
}


static func pal(kind: String) -> Dictionary:
	return PALETTES.get(kind, PALETTES["jester"])


## The fighter / enemy drawing. s: t, ph, floor, anim, punch (-1..1), pose ("idle", "throw", "plant",
## "flip", "fan", "roll", "wheel", "spin", "cheer"), pose_k (0..1 progress), block, shadow.
static func draw(c: CanvasItem, kind: String, s: Dictionary) -> void:
	var p: Dictionary = PALETTES["shadow"] if bool(s.get("shadow", false)) else pal(kind)
	var t: float = s.get("t", 0.0)
	var pose: String = s.get("pose", "idle")
	var k: float = s.get("pose_k", 0.0)
	var rot := 0.0
	var lift := 0.0
	match pose:
		"flip":                                                  # Backflip (Firecracker Hop)
			rot = -TAU * clampf(k, 0.0, 1.0)
			lift = 60.0
		"roll":                                                  # Smoke Roll: a ball
			rot = TAU * 2.0 * k
			lift = 40.0
		"wheel":                                                 # Fire Wheel: a cartwheel
			rot = TAU * 1.2 * k
			lift = 62.0
	if rot != 0.0:
		c.draw_set_transform(Vector2(0, -lift), rot, Vector2.ONE)
		_body(c, p, kind, s, t, pose, k, Vector2(0, lift))
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if pose == "wheel":
			for i in 3:                                          # Burning feet trail
				var a := rot - float(i) * 0.5
				var fp := Vector2(0, -lift) + Vector2.from_angle(a + PI * 0.5) * 58.0
				c.draw_circle(fp, 12.0 - float(i) * 3.0, Color(1.0, 0.5 + 0.15 * float(i), 0.1, 0.7 - 0.2 * float(i)))
		elif pose == "roll":
			c.draw_circle(Vector2(-20, -10), 16.0, Color(0.5, 0.5, 0.55, 0.35))
	else:
		_body(c, p, kind, s, t, pose, k, Vector2.ZERO)


static func _body(c: CanvasItem, p: Dictionary, kind: String, s: Dictionary, t: float, pose: String, k: float, off: Vector2) -> void:
	var on_floor: bool = s.get("floor", true)
	var ph: float = s.get("ph", 0.0)
	var punch: float = s.get("punch", 0.0)
	var b: float = s.get("block", 0.0)
	var curled := pose == "flip" or pose == "roll" or pose == "wheel"
	var crouch := 12.0 if pose == "plant" else 0.0
	var o := off + Vector2(0, crouch)
	# --- Legs ---
	var g: Array
	if curled:
		g = [Vector2(-6, -26), Vector2(12, -30)] if pose != "wheel" else [Vector2(-14, -6), Vector2(16, -8)]
	else:
		g = FighterArt.gait(s.get("anim", {}), ph, on_floor, -8.0, 9.0, -2.0, 14.0)
	_leg(c, p, o + Vector2(-5, -56), (g[0] as Vector2) + off, true)
	_leg(c, p, o + Vector2(5, -56), (g[1] as Vector2) + off, false)
	# --- Far arm (behind the body) ---
	var far_hand := o + Vector2(-16, -62)
	match pose:
		"throw":
			far_hand = o + Vector2(-26, -96).lerp(Vector2(-12, -70), k)
		"spin", "cheer":
			far_hand = o + Vector2(-34, -100)
		"plant":
			far_hand = o + Vector2(-4, -40)
		"fan":
			far_hand = o + Vector2(-20, -74)
	_arm(c, p, o + Vector2(-8, -96), far_hand, true)
	# --- Torso: a short tunic, gold / blue trim, a bandolier of little bombs ---
	var torso := PackedVector2Array([o + Vector2(-14, -100), o + Vector2(14, -100), o + Vector2(16, -66), o + Vector2(13, -54), o + Vector2(-13, -54), o + Vector2(-16, -66)])
	c.draw_colored_polygon(torso, p["main"])
	c.draw_colored_polygon(PackedVector2Array([o + Vector2(-14, -100), o + Vector2(-5, -100), o + Vector2(-7, -54), o + Vector2(-13, -54), o + Vector2(-16, -66)]), p["shade"])
	c.draw_line(o + Vector2(4, -98), o + Vector2(8, -60), p["hi"], 2.0)
	c.draw_rect(Rect2(o + Vector2(-14, -62), Vector2(28, 6)), p["trim"])                # Belt
	c.draw_rect(Rect2(o + Vector2(-3, -63), Vector2(7, 8)), p["trim_shade"])           # Buckle
	if kind == "jester":
		for i in 4:                                                                      # Gold diamonds on the hem
			var x := -11.0 + float(i) * 7.5
			c.draw_colored_polygon(PackedVector2Array([o + Vector2(x, -54), o + Vector2(x + 3, -58), o + Vector2(x + 6, -54), o + Vector2(x + 3, -50)]), p["trim"])
	else:
		c.draw_line(o + Vector2(-15, -55), o + Vector2(15, -55), p["trim"], 3.0)
	c.draw_line(o + Vector2(-12, -98), o + Vector2(12, -66), BLACK, 5.0)               # Bandolier strap
	c.draw_line(o + Vector2(-12, -98), o + Vector2(12, -66), Color(0.42, 0.28, 0.16), 3.0)
	for i in 3:
		var bp := o + Vector2(-8, -92).lerp(Vector2(8, -71), float(i) / 2.0)
		PranksterGadgets.draw_bomb(c, bp + Vector2(2, 0), 4.0, p["trim"], t + float(i), false)
	FighterArt.outline(c, torso, 3.0)
	# --- Armour fragments: a pauldron on the near shoulder, a plate on the chest edge ---
	var paul := PackedVector2Array([o + Vector2(2, -104), o + Vector2(18, -102), o + Vector2(20, -90), o + Vector2(6, -88)])
	c.draw_colored_polygon(paul, p["armor"])
	c.draw_line(o + Vector2(5, -101), o + Vector2(16, -99), p["armor_hi"], 2.0)
	FighterArt.outline(c, paul, 2.5)
	# --- Head: skin, hair, a grin; Jester: a green hood down on the shoulders; Joker: a blue scarf ---
	var hc := o + Vector2(2, -114)
	if kind == "jester":
		c.draw_colored_polygon(PackedVector2Array([hc + Vector2(-16, 10), hc + Vector2(14, 10), hc + Vector2(10, 16), hc + Vector2(-14, 16)]), p["shade"])
	else:
		c.draw_rect(Rect2(hc + Vector2(-12, 8), Vector2(24, 7)), p["trim"])
		c.draw_colored_polygon(PackedVector2Array([hc + Vector2(-12, 10), hc + Vector2(-22, 22 + 3.0 * sin(t * 6.0)), hc + Vector2(-16, 24 + 3.0 * sin(t * 6.0 + 1.0)), hc + Vector2(-8, 14)]), p["trim"])
	c.draw_circle(hc, 14.0, BLACK)
	c.draw_circle(hc, 12.5, p["skin"])
	c.draw_circle(hc + Vector2(-4, 3), 8.0, Color(p["skin_shade"].r, p["skin_shade"].g, p["skin_shade"].b, 0.35))
	if kind == "jester":                                                                 # Messy reddish hair
		c.draw_colored_polygon(PackedVector2Array([hc + Vector2(-14, -2), hc + Vector2(-10, -14), hc + Vector2(-2, -17), hc + Vector2(4, -13),
			hc + Vector2(10, -16), hc + Vector2(14, -6), hc + Vector2(8, -8), hc + Vector2(2, -10), hc + Vector2(-6, -8)]), p["hair"])
	else:                                                                                # Slicked-back dark hair
		c.draw_colored_polygon(PackedVector2Array([hc + Vector2(-14, 2), hc + Vector2(-12, -10), hc + Vector2(-2, -15), hc + Vector2(10, -13),
			hc + Vector2(13, -6), hc + Vector2(4, -8), hc + Vector2(-6, -6)]), p["hair"])
	if bool(s.get("shadow", false)):
		var gk := 0.7 + 0.3 * sin(t * 3.0)                                              # Only the eyes catch the light
		c.draw_circle(hc + Vector2(5, -2), 4.5, Color(1.0, 0.7, 0.3, 0.22 * gk))
		c.draw_circle(hc + Vector2(5, -2), 2.0, Color(1.0, 0.85, 0.5, gk))
	else:
		draw_eyes(c, kind, hc, t)
		c.draw_arc(hc + Vector2(5, 4), 5.0, 0.2, 2.6, 8, BLACK, 2.0)                      # The grin
		c.draw_line(hc + Vector2(1, 6), hc + Vector2(8, 5), Color(1, 1, 1), 1.5)
	# --- Near arm ---
	var e := clampf(punch, 0.0, 1.0)
	var hand := o + Vector2(14, -62).lerp(Vector2(46, -84), e)
	if punch < 0.0:
		hand = o + Vector2(14, -62) + Vector2(-10, -20) * (-punch * 2.0)
	match pose:
		"throw":
			hand = o + Vector2(-6, -112).lerp(Vector2(40, -96), k)
		"plant":
			hand = o + Vector2(26, -20)
		"fan":
			hand = o + Vector2(36, -82)
		"spin", "cheer":
			hand = o + Vector2(36, -104)
	hand = hand.lerp(o + Vector2(20, -92), b)
	_arm(c, p, o + Vector2(8, -96), hand, false)
	if pose == "fan" and k > 0.0:                                                        # The flame cone
		var cone := PackedVector2Array([hand, hand + Vector2(170, -60) * k, hand + Vector2(190, 10) * k, hand + Vector2(160, 70) * k])
		c.draw_colored_polygon(cone, Color(1.0, 0.45, 0.1, 0.55))
		c.draw_colored_polygon(PackedVector2Array([hand, hand + Vector2(110, -25) * k, hand + Vector2(120, 20) * k]), Color(1.0, 0.85, 0.35, 0.75))
	if b > 0.05:
		c.draw_arc(o + Vector2(10, -70), 48.0, -1.0, 1.0, 20, Color(0, 0, 0, b), 10.0, FighterArt.AA)
		c.draw_arc(o + Vector2(10, -70), 48.0, -1.0, 1.0, 20, Color(p["trim"].r, p["trim"].g, p["trim"].b, 0.85 * b), 5.0, FighterArt.AA)


## The eyes (also drawn on their own, glowing, over the black SHADOW look).
static func draw_eyes(c: CanvasItem, kind: String, hc: Vector2, _t: float) -> void:
	var p := pal(kind)
	c.draw_circle(hc + Vector2(5, -2), 2.6, Color(1, 1, 1))
	c.draw_circle(hc + Vector2(6, -2), 1.5, p["eye"])
	c.draw_line(hc + Vector2(2, -6), hc + Vector2(8, -7), BLACK, 2.0)                     # A cheeky brow


static func _leg(c: CanvasItem, p: Dictionary, hip: Vector2, foot: Vector2, far: bool) -> void:
	var col: Color = p["shade"].darkened(0.2) if far else p["pants"]
	var knee := FighterArt.knee(hip, foot, FighterArt.leg_seg(52.0, 6.0))
	FighterArt.limb(c, hip, knee, 9.0, col, p["shade"], p["hi"])
	FighterArt.limb(c, knee, foot + Vector2(0, -6), 8.0, col, p["shade"], p["hi"])
	# Knee guard (armour fragment) + a light boot
	FighterArt.ball(c, knee, 5.0, p["armor"], BLACK, p["armor_hi"])
	FighterArt.rrect(c, Rect2(foot.x - 7.0, foot.y - 8.0, 18, 9), Color(0.25, 0.17, 0.12), BLACK, Color(0.45, 0.32, 0.22), 3.0, 2.5)


static func _arm(c: CanvasItem, p: Dictionary, shoulder: Vector2, hand: Vector2, far: bool) -> void:
	var col: Color = p["shade"] if far else p["main"]
	var elbow := (shoulder + hand) * 0.5 + Vector2(-4 if far else 4, 8)
	FighterArt.limb(c, shoulder, elbow, 7.0, col, p["shade"], p["hi"])
	FighterArt.limb(c, elbow, hand, 6.0, p["armor"] if not far else p["shade"], p["shade"], p["armor_hi"])   # Bracer
	c.draw_circle(hand, 5.5, BLACK)
	c.draw_circle(hand, 4.2, p["skin"])


## Portrait (Character Select, dialogue).
static func draw_portrait(c: CanvasItem, kind: String, t: float) -> void:
	draw(c, kind, {"t": t, "pose": "cheer" if kind == "jester" else "idle", "pose_k": 0.0})
	if kind == "joker":
		PranksterGadgets.draw_bomb(c, Vector2(44, -64), 8.0, pal(kind)["trim"], t)
