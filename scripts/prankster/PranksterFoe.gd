class_name PranksterFoe
extends SimpleEnemy
## JESTER and JOKER as STORY enemies (BELLY OF THE MONSTROSITY, lore by the user, 2026-12-06):
##   "figure_jester" / "figure_joker"   THE UNNAMED FIGURES (level 171, the end of the sewers): still black,
##                                      hidden by the shadow. HALF as hard as a regular character.
##   "spar_jester" / "spar_joker"       the SPAR by the fire (level 174): revealed (green + gold / silver + blue),
##                                      a friendly fight - stronger than the Figures, still not full strength.
## They use the playable kit's bombs (PranksterGadgets) through the SimpleEnemy pattern system; the damage
## of every bomb is scaled by gadget_mult().

var kind := "jester"
var shadow := true
var strength := 0.5                       # x damage (the Figures: half)
var _dash := 0.0
var _dash_speed := 0.0
var _wheel_hit := {}


static func make(id: String) -> PranksterFoe:
	var f := PranksterFoe.new()
	f.kind = "joker" if id.ends_with("joker") else "jester"
	f.shadow = id.begins_with("figure")
	f.strength = 0.5 if f.shadow else 0.75
	return f


func gadget_mult() -> float:
	return strength


func _make_data() -> CharacterData:
	phase2_threshold = -1.0
	attack_chance = 0.65
	if kind == "joker":
		keep_min = 150.0
		keep_max = 330.0
	else:
		keep_min = 60.0
		keep_max = 200.0
	var nm := ("Unnamed Figure" if shadow else ("Joker" if kind == "joker" else "Jester"))
	@warning_ignore("shadowed_variable_base_class")
	var hp := 46 if shadow else 70                                   # A regular character: ~92 HP
	var d := SimpleEnemy.make_data(nm, hp, Vector2(52, 124), 300.0)
	d.jump_force = 780.0
	return d


static func make_patterns() -> Array[EnemyPattern]:
	return patterns_for("jester")


func build_patterns() -> Array[EnemyPattern]:
	return patterns_for(kind)


static func patterns_for(k: String) -> Array[EnemyPattern]:
	var list: Array[EnemyPattern] = []
	#                                  id         name             cd    dmg  min    max    anim     tele  active rec   big    weights
	list.append(EnemyPattern.make("jab", "JAB", 1.0, 4, 0.0, 80.0, "jab", 0.14, 0.10, 0.25, false, [2.0, 2.0]))
	if k == "joker":
		list.append(EnemyPattern.make("grenade", "GRENADE", 3.2, 11, 140.0, 560.0, "throw", 0.35, 0.15, 0.35, false, [2.0, 2.0]))
		list.append(EnemyPattern.make("wheel", "FIRE WHEEL", 5.0, 7, 60.0, 300.0, "wheel", 0.30, 0.42, 0.35, true, [1.4, 1.4]))
		list.append(EnemyPattern.make("roll", "SMOKE ROLL", 6.0, 4, 100.0, 360.0, "roll", 0.15, 0.34, 0.25, false, [0.8, 0.8]))
	else:
		list.append(EnemyPattern.make("plant", "BOMB", 4.0, 11, 70.0, 260.0, "plant", 0.25, 0.10, 0.30, false, [2.0, 2.0]))
		list.append(EnemyPattern.make("fan", "FLAME FAN", 5.0, 9, 0.0, 180.0, "fan", 0.40, 0.20, 0.40, true, [1.4, 1.4]))
		list.append(EnemyPattern.make("hop", "FIRECRACKERS", 6.0, 3, 0.0, 130.0, "flip", 0.10, 0.50, 0.20, false, [1.0, 1.0]))
	return list


func flavor_lines() -> Array[String]:
	if shadow:
		return ["...", "*a low laugh in the dark*", "*a fuse hisses*"]
	if kind == "joker":
		return ["Duck!", "Catch!", "Ha!", "Too slow!"]
	return ["Boom!", "Watch your feet!", "Hot, hot!", "Hehe."]


func _attack(p: EnemyPattern) -> void:
	match p.id:
		"jab":
			hitbox.activate(make_hit(dmg(p), Vector2(facing * 220.0, -120.0), "jab"), Vector2(facing * 40.0, -80.0), Vector2(56, 34))
			SoundManager.play_sfx("punch", -8.0)
		"plant":
			var b := PranksterGadgets.Bomb.new()
			b.owner_f = self
			b.fuse = 3.0
			b.arm = 0.4
			b.damage = p.damage
			b.band = Color(0.1, 0.08, 0.06) if shadow else PranksterArt.pal(kind)["trim"]
			get_parent().add_child(b)
			b.global_position = Vector2(clamp_to_ground(global_position.x + facing * 60.0), global_position.y)
			SoundManager.play_sfx("stone", -9.0)
		"fan":
			for f in PranksterGadgets.foes(self):
				var ff := f as Fighter
				var d := PranksterGadgets.center_of(ff) - (global_position + Vector2(0, -80))
				if d.x * float(facing) > -10.0 and absf(d.x) < 190.0 and absf(d.y) < 90.0 + absf(d.x) * 0.35:
					PranksterGadgets.hit(self, ff, dmg(p), Vector2(facing * 300.0, -200.0), "flame_fan", "fire", true)
			Effects.explosion(self, global_position + Vector2(facing * 110.0, -80), 60.0, true, true)
			SoundManager.play_sfx("flame")
		"hop":
			velocity = Vector2(-facing * 420.0, -720.0)
			_dash = 0.5
			_dash_speed = -facing * 420.0
			for i in 3:
				var cr := PranksterGadgets.Cracker.new()
				cr.owner_f = self
				cr.delay = 0.25 + 0.12 * float(i)
				cr.damage = p.damage
				get_parent().add_child(cr)
				cr.global_position = Vector2(global_position.x + facing * (10.0 + 26.0 * float(i)), global_position.y)
			SoundManager.play_sfx("dash", -6.0)
		"grenade":
			var gr := PranksterGadgets.Grenade.new()
			gr.owner_f = self
			var dx := clampf(target_x() - global_position.x, -560.0, 560.0)
			gr.vel = Vector2(dx * 1.05, -620.0)
			gr.damage = p.damage
			gr.band = Color(0.1, 0.08, 0.06) if shadow else PranksterArt.pal(kind)["trim"]
			gr.floor_y = global_position.y
			get_parent().add_child(gr)
			gr.global_position = global_position + Vector2(facing * 20.0, -100.0)
			SoundManager.play_sfx("whoosh", -7.0)
		"wheel":
			_dash = p.active_time
			_dash_speed = facing * 520.0
			_wheel_hit.clear()
			SoundManager.play_sfx("flame", -6.0)
		"roll":
			_dash = p.active_time
			_dash_speed = facing * 760.0
			@warning_ignore("shadowed_variable_base_class")
			var tr := PranksterGadgets.FireTrail.new()
			tr.owner_f = self
			tr.width = 240.0
			tr.damage = p.damage
			get_parent().add_child(tr)
			tr.global_position = Vector2(global_position.x + facing * 120.0, global_position.y)
			SoundManager.play_sfx("dash", -6.0)


func _on_attack_update(p: EnemyPattern, delta: float) -> void:
	if _dash > 0.0:
		_dash -= delta
		velocity.x = _dash_speed
	if p.id == "wheel":
		for f in PranksterGadgets.foes(self):
			var ff := f as Fighter
			if _wheel_hit.has(ff.get_instance_id()):
				continue
			var d := PranksterGadgets.center_of(ff) - (global_position + Vector2(facing * 30.0, -60))
			if absf(d.x) < 70.0 and absf(d.y) < 80.0:
				_wheel_hit[ff.get_instance_id()] = true
				PranksterGadgets.hit(self, ff, dmg(p), Vector2(facing * 380.0, -260.0), "fire_wheel", "fire", true)


func _owns_velocity_x() -> bool:
	return _dash > 0.0 and estate == EState.ATTACK


# ============================================================
# ART
# ============================================================
func draw_model_on(c: Variant) -> void:
	@warning_ignore("unused_variable")
	var s := art_state()
	var pk := clampf(pose_t / 0.4, 0.0, 1.0)
	var pp := "idle"
	match pose:
		"throw", "throw_tele":
			pp = "throw"
		"plant", "plant_tele":
			pp = "plant"
		"fan":
			pp = "fan"
		"fan_tele":
			pp = "fan"
			pk = 0.0
		"flip":
			pp = "flip"
			pk = clampf(pose_t / 0.6, 0.0, 1.0)
		"wheel":
			pp = "wheel"
			pk = clampf(pose_t / 0.42, 0.0, 1.0)
		"roll":
			pp = "roll"
			pk = clampf(pose_t / 0.34, 0.0, 1.0)
	var punch := 1.0 if pose == "jab" else (-0.5 if pose == "jab_tele" else 0.0)
	PranksterArt.draw(c, kind, {"t": anim_time, "ph": walk_phase, "floor": is_on_floor(), "punch": punch,
		"pose": pp, "pose_k": pk, "shadow": shadow})


static func draw_portrait(c: Variant, t: float) -> void:
	PranksterArt.draw(c, "jester", {"t": t, "pose": "idle", "shadow": true})
