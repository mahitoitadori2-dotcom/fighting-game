class_name Inmate
extends SimpleEnemy
## INMATES of the Storm's prison (THE MECHANISTS, the Warrior's levels 165-167): ordinary HUMANS in
## grey prison overalls with a number. Weak on purpose - none has more than 15 HP. Four kinds
## (StoryLevels ids "inmate", "inmate_shiv", "inmate_chain", "inmate_brute"):
##
##   fists   8 HP  Punch 3 dmg, Shove 2 dmg (pushes you away)
##   shiv    9 HP  Stab 4 dmg (fast), Lunge 4 dmg (dashes in)
##   chain  10 HP  Chain Whip 4 dmg (long reach)
##   brute  15 HP  Haymaker 6 dmg (slow), Body Slam 5 dmg

const SUIT := Color(0.55, 0.56, 0.52)
const SUIT_SHADE := Color(0.38, 0.39, 0.36)
const SUIT_HI := Color(0.70, 0.71, 0.66)
const SKINS := [Color(0.95, 0.80, 0.66), Color(0.80, 0.60, 0.45), Color(0.58, 0.40, 0.28), Color(0.40, 0.27, 0.18)]
const HAIRS := [Color(0.12, 0.09, 0.07), Color(0.45, 0.30, 0.15), Color(0.75, 0.62, 0.35), Color(0.30, 0.30, 0.32)]
const METAL := Color(0.72, 0.74, 0.78)

var kind := "fists"
var look := 0                         # Skin / hair / number variety
var _dash := 0.0


func _make_data() -> CharacterData:
	look = randi() % 64
	phase2_threshold = -1.0
	match kind:
		"shiv":
			keep_min = 20.0
			keep_max = 90.0
			attack_chance = 0.7
			return SimpleEnemy.make_data("Inmate with a Shiv", 9, Vector2(50, 128), 230.0)
		"chain":
			keep_min = 70.0
			keep_max = 160.0
			attack_chance = 0.6
			return SimpleEnemy.make_data("Inmate with a Chain", 10, Vector2(52, 128), 190.0)
		"brute":
			keep_min = 10.0
			keep_max = 80.0
			attack_chance = 0.55
			return SimpleEnemy.make_data("Inmate Brute", 15, Vector2(70, 142), 150.0)
	keep_min = 10.0
	keep_max = 75.0
	attack_chance = 0.6
	return SimpleEnemy.make_data("Inmate", 8, Vector2(50, 126), 200.0)


static func make_patterns() -> Array[EnemyPattern]:
	return patterns_for("fists")


func build_patterns() -> Array[EnemyPattern]:
	return patterns_for(kind)


static func patterns_for(k: String) -> Array[EnemyPattern]:
	var list: Array[EnemyPattern] = []
	#                                  id         name          cd    dmg  min    max    anim     tele  active rec   big    weights
	match k:
		"shiv":
			list.append(EnemyPattern.make("stab", "STAB", 1.0, 4, 0.0, 80.0, "stab", 0.15, 0.10, 0.30, false, [2.0, 2.0]))
			list.append(EnemyPattern.make("lunge", "LUNGE", 2.4, 4, 90.0, 260.0, "lunge", 0.30, 0.30, 0.40, false, [1.5, 1.5]))
		"chain":
			list.append(EnemyPattern.make("whip", "CHAIN WHIP", 1.6, 4, 0.0, 170.0, "whip", 0.30, 0.15, 0.40, false, [2.0, 2.0]))
		"brute":
			list.append(EnemyPattern.make("haymaker", "HAYMAKER", 2.0, 6, 0.0, 90.0, "haymaker", 0.45, 0.12, 0.50, false, [2.0, 2.0]))
			list.append(EnemyPattern.make("slam", "BODY SLAM", 3.0, 5, 0.0, 120.0, "slam", 0.40, 0.25, 0.55, false, [1.0, 1.0]))
		_:
			list.append(EnemyPattern.make("punch", "PUNCH", 1.2, 3, 0.0, 75.0, "punch", 0.18, 0.10, 0.30, false, [2.0, 2.0]))
			list.append(EnemyPattern.make("shove", "SHOVE", 2.2, 2, 0.0, 70.0, "shove", 0.22, 0.10, 0.35, false, [1.0, 1.0]))
	return list


func flavor_lines() -> Array[String]:
	return ["Fresh meat!", "You're not FTE, are you?", "Get him!", "This is MY cell block.", "*spits*"]


func _attack(p: EnemyPattern) -> void:
	match p.id:
		"punch":
			hitbox.activate(make_hit(dmg(p), Vector2(facing * 200.0, -110.0), "inmate_punch"), Vector2(facing * 40.0, -84.0), Vector2(44, 34))
			SoundManager.play_sfx("punch", -6.0)
		"shove":
			hitbox.activate(make_hit(dmg(p), Vector2(facing * 420.0, -160.0), "inmate_shove"), Vector2(facing * 36.0, -80.0), Vector2(46, 60))
			SoundManager.play_sfx("swing", -8.0)
		"stab":
			hitbox.activate(make_hit(dmg(p), Vector2(facing * 160.0, -90.0), "inmate_stab"), Vector2(facing * 46.0, -76.0), Vector2(46, 24))
			SoundManager.play_sfx("sword_slash", -8.0)
		"lunge":
			_dash = 0.28
			hitbox.activate(make_hit(dmg(p), Vector2(facing * 240.0, -120.0), "inmate_lunge"), Vector2(facing * 40.0, -76.0), Vector2(56, 40))
			SoundManager.play_sfx("whoosh", -8.0)
		"whip":
			hitbox.activate(make_hit(dmg(p), Vector2(facing * 260.0, -150.0), "inmate_chain"), Vector2(facing * 100.0, -80.0), Vector2(150, 36))
			SoundManager.play_sfx("chain", -6.0)
		"haymaker":
			hitbox.activate(make_hit(dmg(p), Vector2(facing * 380.0, -220.0), "inmate_haymaker"), Vector2(facing * 52.0, -92.0), Vector2(60, 50))
			SoundManager.play_sfx("hit", -4.0)
		"slam":
			hitbox.activate(make_hit(dmg(p), Vector2(facing * 300.0, -260.0), "inmate_slam"), Vector2(facing * 50.0, -60.0), Vector2(90, 80))
			SoundManager.play_sfx("slam", -6.0)


func _on_attack_update(p: EnemyPattern, delta: float) -> void:
	if p.id == "lunge" and _dash > 0.0:
		_dash -= delta
		velocity.x = facing * 560.0


func _owns_velocity_x() -> bool:
	return estate == EState.ATTACK and current != null and current.id == "lunge" and _dash > 0.0


# ============================================================
# ART (facing right, origin = feet, ~60 x 140)
# ============================================================
func draw_model_on(c: Variant) -> void:
	var s := art_state()
	s["kind"] = kind
	s["look"] = look
	draw_inmate(c, s)


static func draw_portrait(c: Variant, t: float) -> void:
	draw_inmate(c, {"t": t, "pose": "idle", "kind": "shiv", "look": 5})


static func draw_inmate(c: Variant, s: Dictionary) -> void:
	var k := String(s.get("kind", "fists"))
	var lk := int(s.get("look", 0))
	var t: float = s.get("t", 0.0)
	var pose_v: String = s.get("pose", "idle")
	var dead: bool = s.get("dead", false)
	var big := 1.18 if k == "brute" else 1.0
	var skin: Color = SKINS[lk % SKINS.size()]
	@warning_ignore("integer_division")
	var hair: Color = HAIRS[(lk / 4) % HAIRS.size()]
	if big != 1.0:
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2(big, big))
	var breathe := sin(t * 2.4) * 1.5
	EnemyArt.legs(c, s, -58.0, 9.0, 13.0, SUIT, SUIT_SHADE, SUIT_HI, Color(0.15, 0.13, 0.12))
	# Torso: grey overalls, the prison number on the chest
	var top := -118.0 + breathe
	var torso := FighterArt.rrect_points(Rect2(-18, top, 38, 64), 9.0)
	c.draw_colored_polygon(torso, SUIT)
	c.draw_rect(Rect2(-16, top + 4, 6, 58), SUIT_SHADE)
	FighterArt.outline(c, torso, 3.5)
	c.draw_rect(Rect2(2, top + 14, 15, 10), Color(0.95, 0.95, 0.9))
	c.draw_string(ThemeDB.fallback_font, Vector2(3, top + 23), str(100 + lk * 7 % 900), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.1, 0.1, 0.1))
	# Arms by pose
	var sh := Vector2(8, top + 10)
	var hand := Vector2(16, top + 44)
	var back_hand := Vector2(-6, top + 44)
	match pose_v:
		"punch_tele", "haymaker_tele", "stab_tele":
			hand = Vector2(-8, top + 14)
		"punch", "stab", "lunge":
			hand = Vector2(44, top + 16)
		"haymaker":
			hand = Vector2(48, top + 6)
		"shove", "shove_tele":
			hand = Vector2(36, top + 22)
			back_hand = Vector2(30, top + 30)
		"whip_tele":
			hand = Vector2(-14, top - 6)
		"whip":
			hand = Vector2(40, top + 12)
		"slam_tele":
			hand = Vector2(10, top - 20)
			back_hand = Vector2(-4, top - 20)
		"slam":
			hand = Vector2(30, top + 40)
			back_hand = Vector2(20, top + 44)
	EnemyArt.arm(c, Vector2(-8, top + 10), back_hand, 10.0, SUIT_SHADE, SUIT_SHADE.darkened(0.2), SUIT, skin.darkened(0.2), 6.0)
	# Weapons
	match k:
		"shiv":
			c.draw_line(hand, hand + Vector2(16, -4), METAL, 4.0)
			c.draw_line(hand + Vector2(-4, 1), hand + Vector2(2, 0), Color(0.4, 0.25, 0.15), 6.0)
		"chain":
			var tip := hand + (Vector2(120, 4) if pose_v == "whip" else Vector2(10, 40 + 4.0 * sin(t * 3.0)))
			for i in 9:
				var p := hand.lerp(tip, float(i) / 8.0) + Vector2(0, sin(float(i) * 0.9 + t * 4.0) * 3.0)
				c.draw_arc(p, 4.0, 0.0, TAU, 8, METAL, 2.5)
	EnemyArt.arm(c, sh, hand, 10.0, SUIT, SUIT_SHADE, SUIT_HI, skin, 6.5 if k != "brute" else 8.0)
	# Head: skin, short hair or shaved, a scar now and then
	var head := Vector2(4, top - 16)
	var hd := EnemyArt.ellipse_points(head, 15.0, 17.0, 20)
	c.draw_colored_polygon(hd, skin)
	FighterArt.outline(c, hd, 3.0)
	if lk % 3 != 0:
		var hr := PackedVector2Array([head + Vector2(-15, -2), head + Vector2(-12, -14), head + Vector2(0, -18), head + Vector2(13, -13), head + Vector2(15, -5), head + Vector2(4, -10)])
		c.draw_colored_polygon(hr, hair)
	if dead:
		EnemyArt.ko_eye(c, head + Vector2(8, -2), 2.5, t)
	else:
		c.draw_circle(head + Vector2(8, -2), 2.3, Color(0.08, 0.06, 0.05))
		c.draw_line(head + Vector2(2, -8), head + Vector2(12, -6), hair.darkened(0.3), 2.0)        # Angry brow
	c.draw_line(head + Vector2(5, 8), head + Vector2(12, 7), Color(0.3, 0.12, 0.1), 2.0)
	if lk % 5 == 0:
		c.draw_line(head + Vector2(-4, -6), head + Vector2(2, 6), Color(0.6, 0.25, 0.2), 1.5)     # A scar
	if big != 1.0:
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
