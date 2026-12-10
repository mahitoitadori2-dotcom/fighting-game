class_name TheSense
extends SimpleEnemy
## THE SENSE (BELLY OF THE MONSTROSITY, boss of level 172 THE STOMACH - lore by the user, 2026-12-06).
## Not a difficult boss: a YELLOW AURA flying around the stomach. It FORCES the stomach into different
## SHAPES (new flesh ledges, it hovers somewhere else) so it is harder to hit, and now and then it sends
## ACID down from the roof.
##
##   Acid Rain       5 dmg, 4.2 s - acid drops fall where you stand (and around you)
##   The Stomach Shifts  - 9 s (6 s when hurt): the ledges move, it flies to a new spot
##   Glare           4 dmg, 2.6 s - a short pulse when you get close

const SHAPES := [
	# ledges: [x from the centre, height above the floor, width]    spots: where it hovers [x, height]
	{"ledges": [[-430.0, 130.0, 220.0], [0.0, 175.0, 230.0], [430.0, 130.0, 220.0]],
		"spots": [[-430.0, 290.0], [0.0, 330.0], [430.0, 290.0]]},
	{"ledges": [[-520.0, 115.0, 190.0], [-200.0, 170.0, 190.0], [160.0, 120.0, 190.0], [480.0, 175.0, 190.0]],
		"spots": [[-200.0, 330.0], [480.0, 335.0], [-520.0, 270.0]]},
	{"ledges": [[-300.0, 140.0, 280.0], [300.0, 140.0, 280.0]],
		"spots": [[-300.0, 300.0], [300.0, 300.0], [0.0, 170.0]]},
	{"ledges": [[-560.0, 160.0, 170.0], [-60.0, 120.0, 300.0], [520.0, 160.0, 170.0]],
		"spots": [[-560.0, 320.0], [520.0, 320.0], [-60.0, 280.0]]},
]
const FLESH := Color(0.50, 0.17, 0.20)
const GLOW := Color(1.0, 0.86, 0.25)
const CORE := Color(1.0, 0.98, 0.78)

var _floor := INF
var _center := 0.0
var _life := 0.0
var _shape := -1
var _spot := Vector2.ZERO
var _spot_timer := 0.0
var shifts := 0


func _make_data() -> CharacterData:
	keep_min = 0.0
	keep_max = 2000.0
	attack_chance = 0.7
	phase2_threshold = 0.5
	phase2_cooldown_mult = 0.7
	rage_word = "IT STIRS"
	var d := SimpleEnemy.make_data("The Sense", 150, Vector2(80, 90), 260.0)
	return d


static func make_patterns() -> Array[EnemyPattern]:
	var list: Array[EnemyPattern] = []
	#                          id        name                  cd    dmg  min   max     anim     tele  active rec   big    weights
	list.append(EnemyPattern.make("acid", "ACID RAIN", 4.2, 5, 0.0, 3000.0, "pulse", 0.55, 0.10, 0.50, false, [2.0, 2.4]))
	list.append(EnemyPattern.make("shift", "THE STOMACH SHIFTS", 9.0, 0, 0.0, 3000.0, "shift", 0.70, 0.10, 0.40, true, [1.5, 2.0]))
	list.append(EnemyPattern.make("glare", "GLARE", 2.6, 4, 0.0, 150.0, "pulse", 0.35, 0.10, 0.40, false, [1.6, 1.6]))
	return list


func flavor_lines() -> Array[String]:
	return ["*a hum, everywhere at once*", "*the walls breathe*", "..."]


func jump(_force_mult: float = 1.0) -> void:
	pass                                       # It flies


func _ready() -> void:
	super._ready()
	var sm := get_parent()
	if sm != null and sm.get("_ground_y") != null:
		_floor = float(sm.get("_ground_y"))
		_center = float(sm.get("_center_x"))


func _movement(delta: float) -> void:
	super._movement(delta)
	_life += delta
	if _floor == INF:
		if is_on_floor():
			_floor = global_position.y
			_center = global_position.x
		return
	if _life < 2.2 or is_dead:
		return                                 # The boss intro still holds it
	if _shape < 0:
		_reshape(false)
	_spot_timer -= delta
	if _spot_timer <= 0.0:
		_pick_spot()
	var goal := Vector2(_center + _spot.x + sin(anim_time * 1.3) * 40.0, _floor - _spot.y + sin(anim_time * 2.1) * 14.0)
	var v := (goal - global_position) * 2.4
	velocity = v.limit_length(340.0 * phase_speed_mult) if stun_timer <= 0.0 else velocity * 0.9
	if brain != null and brain.target != null and is_instance_valid(brain.target):
		facing = 1 if brain.target.global_position.x > global_position.x else -1


func _owns_velocity_x() -> bool:
	return true


## The spot of the current shape that is FARTHEST from you (it wants to be hard to hit).
func _pick_spot() -> void:
	var spots: Array = SHAPES[_shape]["spots"]
	var tx := target_x()
	var best := Vector2(spots[0][0], spots[0][1])
	var best_d := -1.0
	for s: Array in spots:
		var d := absf(_center + float(s[0]) - tx) + randf() * 260.0
		if d > best_d:
			best_d = d
			best = Vector2(float(s[0]), float(s[1]))
	_spot = best
	_spot_timer = randf_range(3.0, 4.5) / phase_speed_mult


## The stomach changes shape: the old flesh ledges sink away, new ones grow.
func _reshape(fx: bool) -> void:
	var nxt := randi() % SHAPES.size()
	if nxt == _shape:
		nxt = (nxt + 1) % SHAPES.size()
	_shape = nxt
	for old in get_tree().get_nodes_in_group("sense_ledge"):
		old.queue_free()
	var host := get_parent()
	for l: Array in SHAPES[_shape]["ledges"]:
		var p := StoryPlatform.build(host, Vector2(_center + float(l[0]), _floor - float(l[1])), float(l[2]), FLESH)
		p.add_to_group("sense_ledge")
		if fx:
			Effects.hit_sparks(p, p.global_position, 5, 0.8)
	_spot_timer = 0.0
	if fx:
		shifts += 1
		Effects.shake(self, 10.0)
		SoundManager.play_sfx("rumble", -3.0)
		SoundManager.play_sfx("void_goo", -6.0)


func _attack(p: EnemyPattern) -> void:
	match p.id:
		"acid":
			var tx := target_x()
			var n := 3 if not enraged else 5
			for i in n:
				var d := spawn_projectile()
				d.kind = EnemyProjectile.Kind.DROP
				d.look = "acid_drop"
				d.damage = dmg(p)
				d.knockback = Vector2(140, -160)
				d.delay = 0.75 + 0.12 * float(i)
				d.radius = 52.0
				d.move = "acid_rain"
				@warning_ignore("integer_division")
				var off := 0.0 if i == 0 else float((i + 1) / 2) * 170.0 * (1.0 if i % 2 == 1 else -1.0)
				launch(d, Vector2(clamp_to_ground(tx + off, 50.0), _floor if _floor != INF else global_position.y))
			SoundManager.play_sfx("chem_spill", -6.0)
		"shift":
			_reshape(true)
		"glare":
			hit_in_radius(global_position + Vector2(0, -45), 130.0, dmg(p), Vector2(200, -220), "sense_glare")
			Effects.gold_burst(self, global_position + Vector2(0, -45), 130.0)
			SoundManager.play_sfx("holy", -8.0)


func die(death_type: String = "") -> void:
	for old in get_tree().get_nodes_in_group("sense_ledge"):
		old.remove_from_group("sense_ledge")          # The ledges stay where they are
	if not is_dead and not StoryManager.autoplay and StoryManager.active:
		Achievements.unlock("belly_sense")
		if shifts >= 5:
			Achievements.unlock("belly_sense_shapes")
	super.die(death_type)


# ============================================================
# ART (origin = the bottom of the aura, ~90 x 100)
# ============================================================
func draw_model_on(c: Variant) -> void:
	draw_aura(c, art_state())


static func draw_portrait(c: Variant, t: float) -> void:
	draw_aura(c, {"t": t, "pose": "idle"})


static func draw_aura(c: Variant, s: Dictionary) -> void:
	var t: float = s.get("t", 0.0)
	@warning_ignore("shadowed_variable_base_class")
	var pose: String = s.get("pose", "idle")
	var dead: bool = s.get("dead", false)
	var enr: bool = s.get("enraged", false)
	var ctr := Vector2(0, -50)
	var pulse := 1.0 + 0.07 * sin(t * 5.0)
	if pose.ends_with("_tele"):
		pulse += 0.18
	elif pose == "shift":
		pulse += 0.3
	var fade := 0.35 if dead else 1.0
	# Outer haze: soft rings of yellow light
	for i in 5:
		var r := (64.0 - float(i) * 9.0) * pulse
		c.draw_circle(ctr, r, Color(GLOW.r, GLOW.g * (0.85 + 0.03 * i), GLOW.b, (0.08 + 0.07 * float(i)) * fade))
	# Wisps that orbit it
	for i in 6:
		var a := t * (1.4 if i % 2 == 0 else -1.1) + float(i) * TAU / 6.0
		var r2 := 46.0 * pulse + 6.0 * sin(t * 3.0 + float(i))
		var p := ctr + Vector2(cos(a) * r2, sin(a) * r2 * 0.8)
		c.draw_circle(p, 6.0, Color(1.0, 0.92, 0.45, 0.55 * fade))
		c.draw_line(p, p - Vector2(cos(a + 0.6), sin(a + 0.6)) * 14.0, Color(1.0, 0.85, 0.3, 0.35 * fade), 3.0)
	# The bright core (it has no face; when it is angry the core turns orange)
	var core_col := CORE.lerp(Color(1.0, 0.6, 0.2), 0.45 if enr else 0.0)
	c.draw_circle(ctr, 20.0 * pulse, Color(core_col, 0.9 * fade))
	c.draw_circle(ctr, 10.0 * pulse, Color(1, 1, 1, fade))
