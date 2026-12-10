class_name StormGuard
extends SimpleEnemy
## STORM GUARDS in a fight (BELLY OF THE MONSTROSITY, levels 175-178; lore by the user, StormLore.md):
## made of the same BLACK CLOUDY MASS the Storm is made of, but they wear SUITS; some carry weapons
## (medieval weapons, guns). They speak the Storm language (never translated: StealthData.STORM_LINES).
## StoryLevels ids:
##   "sguard"        26 HP  Shove 4, Cloud Punch 5                         (no weapon)
##   "sguard_rod"    28 HP  Storm-Rod 6 (a short stun), Rod Jab 4           (the rods of the capture)
##   "sguard_blade"  30 HP  Sword Cut 7, Lunge 6
##   "sguard_gun"    22 HP  Handgun 5 (a shot across the arena), Pistol Whip 4  - keeps its distance
##   "sguard_heavy"  44 HP  Greatshield Bash 8, Overhead Slam 9 (heavy, slow)

const SUIT := Color(0.13, 0.14, 0.18)
const SUIT_SHADE := Color(0.07, 0.08, 0.11)
const SUIT_HI := Color(0.26, 0.28, 0.34)
const SHIRT := Color(0.86, 0.87, 0.90)
const TIE := Color(0.32, 0.55, 0.85)
const MASS := Color(0.05, 0.05, 0.07)
const MASS_HI := Color(0.16, 0.16, 0.22)
const EYE := Color(0.70, 0.90, 1.0)
const STEEL := Color(0.74, 0.76, 0.82)

var kind := "fists"
var _dash := 0.0
var _seed := 0


static func make(id: String) -> StormGuard:
	var g := StormGuard.new()
	g.kind = {"sguard": "fists", "sguard_rod": "rod", "sguard_blade": "blade", "sguard_gun": "gun", "sguard_heavy": "heavy"}.get(id, "fists")
	return g


func _make_data() -> CharacterData:
	_seed = randi() % 997
	phase2_threshold = -1.0
	match kind:
		"rod":
			keep_min = 20.0
			keep_max = 100.0
			attack_chance = 0.6
			return SimpleEnemy.make_data("Storm Guard with a Storm-Rod", 28, Vector2(54, 132), 220.0)
		"blade":
			keep_min = 20.0
			keep_max = 110.0
			attack_chance = 0.6
			return SimpleEnemy.make_data("Storm Guard with a Sword", 30, Vector2(54, 132), 230.0)
		"gun":
			keep_min = 260.0
			keep_max = 520.0
			attack_chance = 0.55
			return SimpleEnemy.make_data("Storm Guard with a Handgun", 22, Vector2(54, 132), 200.0)
		"heavy":
			keep_min = 10.0
			keep_max = 90.0
			attack_chance = 0.5
			return SimpleEnemy.make_data("Heavy Storm Guard", 44, Vector2(72, 146), 160.0)
	keep_min = 10.0
	keep_max = 80.0
	attack_chance = 0.6
	return SimpleEnemy.make_data("Storm Guard", 26, Vector2(54, 132), 230.0)


static func make_patterns() -> Array[EnemyPattern]:
	return patterns_for("fists")


func build_patterns() -> Array[EnemyPattern]:
	return patterns_for(kind)


static func patterns_for(k: String) -> Array[EnemyPattern]:
	var list: Array[EnemyPattern] = []
	#                                  id          name             cd    dmg  min    max    anim      tele  active rec   big    weights
	match k:
		"rod":
			list.append(EnemyPattern.make("rod", "STORM-ROD", 2.4, 6, 0.0, 100.0, "rod", 0.35, 0.14, 0.45, true, [2.0, 2.0]))
			list.append(EnemyPattern.make("jab", "ROD JAB", 1.3, 4, 0.0, 110.0, "jab", 0.18, 0.10, 0.30, false, [1.5, 1.5]))
		"blade":
			list.append(EnemyPattern.make("cut", "SWORD CUT", 1.6, 7, 0.0, 110.0, "cut", 0.28, 0.12, 0.40, false, [2.0, 2.0]))
			list.append(EnemyPattern.make("lunge", "LUNGE", 3.0, 6, 100.0, 280.0, "lunge", 0.32, 0.30, 0.40, false, [1.4, 1.4]))
		"gun":
			list.append(EnemyPattern.make("shoot", "HANDGUN", 2.2, 5, 120.0, 800.0, "shoot", 0.45, 0.10, 0.40, false, [2.2, 2.2]))
			list.append(EnemyPattern.make("whip", "PISTOL WHIP", 1.8, 4, 0.0, 90.0, "jab", 0.20, 0.10, 0.35, false, [1.2, 1.2]))
		"heavy":
			list.append(EnemyPattern.make("bash", "SHIELD BASH", 2.4, 8, 0.0, 120.0, "bash", 0.40, 0.18, 0.55, true, [2.0, 2.0]))
			list.append(EnemyPattern.make("slam", "OVERHEAD SLAM", 3.6, 9, 0.0, 130.0, "slam", 0.60, 0.16, 0.65, true, [1.2, 1.2]))
		_:
			list.append(EnemyPattern.make("punch", "CLOUD PUNCH", 1.3, 5, 0.0, 80.0, "jab", 0.20, 0.10, 0.30, false, [2.0, 2.0]))
			list.append(EnemyPattern.make("shove", "SHOVE", 2.2, 4, 0.0, 75.0, "shove", 0.22, 0.10, 0.35, false, [1.0, 1.0]))
	return list


## Storm language only - never translated (StormLore.md: don't invent new words).
func flavor_lines() -> Array[String]:
	return [String(StealthData.STORM_LINES[0]), String(StealthData.STORM_LINES[1]), "TYUI", "...", "*static crackles*"]


func _attack(p: EnemyPattern) -> void:
	match p.id:
		"punch", "jab", "whip":
			hitbox.activate(make_hit(dmg(p), Vector2(facing * 220.0, -120.0), "sguard_" + p.id), Vector2(facing * 44.0, -84.0), Vector2(58, 34))
			SoundManager.play_sfx("punch", -7.0)
		"shove":
			hitbox.activate(make_hit(dmg(p), Vector2(facing * 440.0, -170.0), "sguard_shove"), Vector2(facing * 38.0, -80.0), Vector2(50, 60))
			SoundManager.play_sfx("swing", -8.0)
		"rod":
			var h := make_hit(dmg(p), Vector2(facing * 260.0, -160.0), "storm_rod", "shock")
			hitbox.activate(h, Vector2(facing * 54.0, -86.0), Vector2(70, 40))
			SoundManager.play_sfx("spark", -6.0)
		"cut":
			hitbox.activate(make_hit(dmg(p), Vector2(facing * 280.0, -150.0), "sguard_cut"), Vector2(facing * 58.0, -82.0), Vector2(80, 54))
			SoundManager.play_sfx("sword_slash", -6.0)
		"lunge":
			_dash = 0.28
			hitbox.activate(make_hit(dmg(p), Vector2(facing * 260.0, -130.0), "sguard_lunge"), Vector2(facing * 50.0, -78.0), Vector2(70, 40))
			SoundManager.play_sfx("whoosh", -7.0)
		"shoot":
			var b := spawn_projectile()
			b.kind = EnemyProjectile.Kind.LINEAR
			b.look = "bullet"
			b.dir = float(facing)
			b.speed = 980.0
			b.lifetime = 0.9
			b.size = Vector2(26, 18)
			b.damage = dmg(p)
			b.knockback = Vector2(160, -90)
			b.pierce = false
			b.move = "sguard_handgun"
			launch(b, global_position + Vector2(facing * 46.0, -88.0))
			Effects.hit_sparks(self, global_position + Vector2(facing * 50.0, -88.0), 4, 0.6)
			SoundManager.play_sfx("console_gunshot", -8.0)
		"bash":
			hitbox.activate(make_hit(dmg(p), Vector2(facing * 520.0, -200.0), "sguard_bash"), Vector2(facing * 50.0, -80.0), Vector2(70, 90))
			SoundManager.play_sfx("slam", -6.0)
		"slam":
			hitbox.activate(make_hit(dmg(p), Vector2(facing * 300.0, -320.0), "sguard_slam"), Vector2(facing * 62.0, -50.0), Vector2(110, 90))
			Effects.shake(self, 7.0)
			SoundManager.play_sfx("slam")


func _on_hit_landed(victim: Fighter, _hit: HitData, result: String) -> void:
	if kind == "rod" and result == "hit" and is_instance_valid(victim) and not victim.is_dead:
		victim.stun_timer = maxf(victim.stun_timer, 0.35)          # The storm-rod's jolt


func _on_attack_update(p: EnemyPattern, delta: float) -> void:
	if p.id == "lunge" and _dash > 0.0:
		_dash -= delta
		velocity.x = facing * 600.0


func _owns_velocity_x() -> bool:
	return estate == EState.ATTACK and current != null and current.id == "lunge" and _dash > 0.0


# ============================================================
# ART (facing right, origin = feet, ~56 x 140): a suit, and where a person would be - the Storm's mass
# ============================================================
func draw_model_on(c: Variant) -> void:
	var s := art_state()
	s["kind"] = kind
	s["seed"] = _seed
	draw_guard(c, s)


static func draw_portrait(c: Variant, t: float) -> void:
	draw_guard(c, {"t": t, "pose": "idle", "kind": "rod", "seed": 3})


static func draw_guard(c: Variant, s: Dictionary) -> void:
	var t: float = s.get("t", 0.0)
	var k: String = s.get("kind", "fists")
	@warning_ignore("shadowed_variable_base_class")
	var pose: String = s.get("pose", "idle")
	var walk: float = s.get("walk", 0.0)
	var moving: bool = s.get("moving", false)
	var sw := sin(walk * 1.0) * (10.0 if moving else 0.0)
	var dead: bool = s.get("dead", false)
	# Legs: suit trousers, black shoes
	for side in [-1.0, 1.0]:
		var hip := Vector2(side * 6.0, -58)
		var foot := Vector2(side * 8.0 + sw * side, -2)
		var col := SUIT_SHADE if side < 0.0 else SUIT
		FighterArt.limb(c, hip, foot, 10.0, col, SUIT_SHADE, SUIT_HI)
		FighterArt.rrect(c, Rect2(foot.x - 7.0, foot.y - 7.0, 20, 9), Color(0.02, 0.02, 0.03), EnemyArt.BLACK, Color(0.2, 0.2, 0.25), 3.0, 2.5)
	# Jacket with lapels, a white shirt and a tie
	var jacket := PackedVector2Array([Vector2(-17, -104), Vector2(17, -104), Vector2(19, -60), Vector2(-19, -60)])
	c.draw_colored_polygon(jacket, SUIT)
	c.draw_colored_polygon(PackedVector2Array([Vector2(-17, -104), Vector2(-6, -104), Vector2(-8, -60), Vector2(-19, -60)]), SUIT_SHADE)
	c.draw_colored_polygon(PackedVector2Array([Vector2(-6, -104), Vector2(6, -104), Vector2(0, -78)]), SHIRT)
	c.draw_colored_polygon(PackedVector2Array([Vector2(-2, -101), Vector2(2, -101), Vector2(3, -82), Vector2(0, -78), Vector2(-3, -82)]), TIE)
	c.draw_line(Vector2(-6, -104), Vector2(-1, -80), SUIT_HI, 2.0)
	c.draw_line(Vector2(6, -104), Vector2(1, -80), SUIT_HI, 2.0)
	for by in [-90.0, -76.0]:
		c.draw_circle(Vector2(4, by), 1.6, Color(0.5, 0.5, 0.55))
	FighterArt.outline(c, jacket, 3.0)
	# Arms (sleeves) ending in puffs of black mass instead of hands
	var reach := 0.0
	if pose in ["jab", "rod", "cut", "lunge", "shoot", "bash", "shove"]:
		reach = 1.0
	elif pose.ends_with("_tele"):
		reach = -0.4
	var hand := Vector2(16, -64).lerp(Vector2(44, -88), clampf(reach, 0.0, 1.0))
	if reach < 0.0:
		hand = Vector2(8, -104)
	if pose == "slam" or pose == "slam_tele":
		hand = Vector2(18, -132) if pose == "slam_tele" else Vector2(52, -40)
	FighterArt.limb(c, Vector2(-12, -98), Vector2(-16, -66), 8.0, SUIT_SHADE, SUIT_SHADE, SUIT_HI)
	_puff(c, Vector2(-16, -64), 7.0, t, 1.0)
	# Weapon in the near hand
	match k:
		"rod":
			var tip := hand + Vector2(38, -16)
			c.draw_line(hand, tip, EnemyArt.BLACK, 7.0)
			c.draw_line(hand, tip, Color(0.30, 0.32, 0.40), 4.0)
			var spark := 0.5 + 0.5 * sin(t * 30.0)
			c.draw_circle(tip, 6.0 + 2.0 * spark, Color(EYE.r, EYE.g, EYE.b, 0.4))
			c.draw_circle(tip, 3.0, EYE)
			if pose == "rod":
				for i in 4:
					var a := float(i) * 1.6 + t * 20.0
					c.draw_line(tip, tip + Vector2.from_angle(a) * 22.0, Color(EYE.r, EYE.g, EYE.b, 0.8), 2.0)
		"blade":
			var ang := -0.9 if reach <= 0.0 else 0.1
			var dirv := Vector2.from_angle(ang)
			c.draw_line(hand, hand + dirv * 60.0, EnemyArt.BLACK, 7.0)
			c.draw_line(hand, hand + dirv * 58.0, STEEL, 4.0)
			c.draw_line(hand - dirv.orthogonal() * 8.0, hand + dirv.orthogonal() * 8.0, Color(0.55, 0.45, 0.25), 4.0)
		"gun":
			c.draw_rect(Rect2(hand + Vector2(0, -6), Vector2(20, 7)), EnemyArt.BLACK)
			c.draw_rect(Rect2(hand + Vector2(1, -5), Vector2(18, 5)), Color(0.25, 0.26, 0.30))
			c.draw_rect(Rect2(hand + Vector2(1, -2), Vector2(5, 9)), Color(0.20, 0.15, 0.10))
		"heavy":
			var sh := Rect2(hand + Vector2(-6, -40), Vector2(22, 64))
			FighterArt.rrect(c, sh, Color(0.20, 0.22, 0.28), EnemyArt.BLACK, Color(0.40, 0.42, 0.50), 4.0, 3.0)
			c.draw_circle(sh.get_center(), 6.0, EYE.darkened(0.4))
	FighterArt.limb(c, Vector2(12, -98), hand, 8.0, SUIT, SUIT_SHADE, SUIT_HI)
	_puff(c, hand, 7.0, t, 2.0)
	# The head: the Storm's mass, a cloud that never holds still, two pale storm-blue eyes
	var hc := Vector2(2, -122)
	var seed_f := float(s.get("seed", 0))
	for i in 7:
		var a := TAU * float(i) / 7.0 + seed_f
		var r := 9.0 + 3.0 * sin(t * 2.4 + float(i) * 1.7)
		c.draw_circle(hc + Vector2.from_angle(a) * (9.0 + sin(t * 1.6 + float(i)) * 2.0), r, MASS)
	c.draw_circle(hc, 14.0, MASS)
	for i in 3:
		var wisp := hc + Vector2(-10.0 - float(i) * 6.0, -8.0 + sin(t * 3.0 + float(i)) * 5.0)
		c.draw_circle(wisp, 4.0 - float(i), Color(MASS_HI.r, MASS_HI.g, MASS_HI.b, 0.6))
	c.draw_arc(hc, 15.0, -2.2, -0.6, 10, MASS_HI, 2.0)
	if dead:
		EnemyArt.ko_eye(c, hc + Vector2(6, -2), 2.5, t)
	else:
		var glow := 0.75 + 0.25 * sin(t * 5.0 + seed_f)
		for ex in [3.0, 10.0]:
			c.draw_circle(hc + Vector2(ex, -2), 4.0, Color(EYE.r, EYE.g, EYE.b, 0.25 * glow))
			c.draw_circle(hc + Vector2(ex, -2), 1.9, Color(EYE.r, EYE.g, EYE.b, glow))


static func _puff(c: Variant, p: Vector2, r: float, t: float, seed_v: float) -> void:
	for i in 3:
		c.draw_circle(p + Vector2.from_angle(t * 3.0 + float(i) * 2.1 + seed_v) * r * 0.45, r * 0.7, MASS)
	c.draw_circle(p, r * 0.8, MASS)
