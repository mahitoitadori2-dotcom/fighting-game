class_name StomachDweller
extends SimpleEnemy
## The minor enemies of THE STOMACH (BELLY OF THE MONSTROSITY, level 172): small things that live in the
## acid. StoryLevels ids:
##   "acid_grub"   14 HP  a fat pale grub: Acid Spit 4 (an arcing glob), Squirm 3 - keeps a little distance
##   "bile_leech"  11 HP  a jumping leech: Leap Bite 5 (it pounces), Latch 3

const GRUB := Color(0.86, 0.80, 0.62)
const GRUB_SHADE := Color(0.62, 0.55, 0.40)
const LEECH := Color(0.42, 0.10, 0.16)
const LEECH_HI := Color(0.70, 0.25, 0.30)
const ACID := Color(0.75, 0.92, 0.15)

var kind := "grub"
var _leap := 0.0


static func make(id: String) -> StomachDweller:
	var d := StomachDweller.new()
	d.kind = "leech" if id == "bile_leech" else "grub"
	return d


func _make_data() -> CharacterData:
	phase2_threshold = -1.0
	if kind == "leech":
		keep_min = 60.0
		keep_max = 220.0
		attack_chance = 0.6
		return SimpleEnemy.make_data("Bile Leech", 11, Vector2(54, 34), 210.0)
	keep_min = 140.0
	keep_max = 320.0
	attack_chance = 0.55
	return SimpleEnemy.make_data("Acid Grub", 14, Vector2(70, 42), 120.0)


static func make_patterns() -> Array[EnemyPattern]:
	return patterns_for("grub")


func build_patterns() -> Array[EnemyPattern]:
	return patterns_for(kind)


static func patterns_for(k: String) -> Array[EnemyPattern]:
	var list: Array[EnemyPattern] = []
	if k == "leech":
		list.append(EnemyPattern.make("leap", "LEAP BITE", 2.4, 5, 60.0, 240.0, "leap", 0.30, 0.40, 0.45, false, [2.0, 2.0]))
		list.append(EnemyPattern.make("latch", "LATCH", 1.4, 3, 0.0, 60.0, "bite", 0.18, 0.10, 0.30, false, [1.5, 1.5]))
	else:
		list.append(EnemyPattern.make("spit", "ACID SPIT", 2.6, 4, 100.0, 520.0, "spit", 0.40, 0.12, 0.45, false, [2.0, 2.0]))
		list.append(EnemyPattern.make("squirm", "SQUIRM", 1.6, 3, 0.0, 80.0, "bite", 0.20, 0.12, 0.35, false, [1.4, 1.4]))
	return list


func flavor_lines() -> Array[String]:
	return ["*gurgle*", "*squelch*", "*hiss*"]


func _attack(p: EnemyPattern) -> void:
	match p.id:
		"spit":
			var b := spawn_projectile()
			b.kind = EnemyProjectile.Kind.ARC
			b.look = "acid"
			var dx := clampf(target_x() - global_position.x, -520.0, 520.0)
			b.arc_velocity = Vector2(dx * 1.1, -520.0)
			b.size = Vector2(22, 22)
			b.damage = dmg(p)
			b.knockback = Vector2(150, -120)
			b.lifetime = 2.0
			b.pierce = false
			b.move = "acid_spit"
			launch(b, global_position + Vector2(facing * 30.0, -34.0))
			SoundManager.play_sfx("splash", -10.0)
		"squirm", "latch":
			hitbox.activate(make_hit(dmg(p), Vector2(facing * 160.0, -110.0), "stomach_" + p.id), Vector2(facing * 34.0, -20.0), Vector2(48, 30))
			SoundManager.play_sfx("bite", -8.0)
		"leap":
			_leap = 0.4
			velocity = Vector2(facing * 480.0, -520.0)
			hitbox.activate(make_hit(dmg(p), Vector2(facing * 220.0, -140.0), "leap_bite"), Vector2(facing * 26.0, -20.0), Vector2(50, 36))
			SoundManager.play_sfx("bite", -6.0)


func _on_attack_update(p: EnemyPattern, delta: float) -> void:
	if p.id == "leap" and _leap > 0.0:
		_leap -= delta
		velocity.x = facing * 480.0


func _owns_velocity_x() -> bool:
	return estate == EState.ATTACK and current != null and current.id == "leap" and _leap > 0.0


func draw_model_on(c: Variant) -> void:
	var s := art_state()
	s["kind"] = kind
	draw_dweller(c, s)


static func draw_portrait(c: Variant, t: float) -> void:
	draw_dweller(c, {"t": t, "pose": "idle", "kind": "grub"})


static func draw_dweller(c: Variant, s: Dictionary) -> void:
	var t: float = s.get("t", 0.0)
	@warning_ignore("shadowed_variable_base_class")
	var pose: String = s.get("pose", "idle")
	var dead: bool = s.get("dead", false)
	if String(s.get("kind", "grub")) == "leech":
		var stretch := 1.25 if pose == "leap" else (0.8 if pose == "leap_tele" else 1.0 + 0.06 * sin(t * 8.0))
		var body := EnemyArt.ellipse_points(Vector2(0, -16), 26.0 * stretch, 14.0 / stretch, 18)
		c.draw_colored_polygon(body, LEECH)
		c.draw_colored_polygon(EnemyArt.ellipse_points(Vector2(-4, -20), 18.0 * stretch, 6.0, 12), LEECH_HI)
		for i in 4:
			var x := -16.0 + float(i) * 9.0
			c.draw_line(Vector2(x, -28), Vector2(x, -6), Color(0.25, 0.04, 0.08), 1.5)
		FighterArt.outline(c, body, 3.0)
		var mouth := Vector2(24.0 * stretch, -16)
		c.draw_circle(mouth, 7.0, EnemyArt.BLACK)
		for i in 6:
			c.draw_line(mouth, mouth + Vector2.from_angle(float(i) * 1.05) * 6.0, Color(0.95, 0.9, 0.8), 1.5)
		return
	# The grub: fat pale rolls, an acid-green mouth that drips
	var sq := 1.0 + 0.05 * sin(t * 4.0)
	for i in 4:
		var x := -24.0 + float(i) * 15.0
		var r := 14.0 + float(i) * 1.5
		c.draw_circle(Vector2(x, -r * sq), r + 2.0, EnemyArt.BLACK)
		c.draw_circle(Vector2(x, -r * sq), r, GRUB if i % 2 == 0 else GRUB_SHADE.lerp(GRUB, 0.5))
		c.draw_arc(Vector2(x, -r * sq), r - 3.0, -2.4, -1.2, 8, Color(1, 1, 0.95, 0.6), 2.0)
	var head := Vector2(24, -20 * sq)
	c.draw_circle(head, 15.0, EnemyArt.BLACK)
	c.draw_circle(head, 13.0, GRUB)
	var open := 6.0 if pose == "spit" or pose == "spit_tele" else 3.0
	c.draw_colored_polygon(EnemyArt.ellipse_points(head + Vector2(6, 3), 5.0, open, 10), Color(0.2, 0.25, 0.02))
	c.draw_circle(head + Vector2(6, 3 + open), 2.5, ACID)
	if dead:
		EnemyArt.ko_eye(c, head + Vector2(2, -6), 2.0, t)
	else:
		c.draw_circle(head + Vector2(2, -6), 2.2, EnemyArt.BLACK)
