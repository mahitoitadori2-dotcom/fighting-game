class_name Prankster
extends ControlledFighter
## JESTER and JOKER - playable (lore by the user, 2026-12-06: BELLY OF THE MONSTROSITY). Two humans of the
## sewers under the Storm who love explosives, are agile and love flames. One class, two kits (kind):
## the numbers and the move list are in PranksterData, the look in PranksterArt, the bombs in
## PranksterGadgets. Jester.gd / Joker.gd only set the kind. Unlocked in Versus by the Story (Unlocks.gd).
##
##   JESTER  1 Bomb Plant   2 Firecracker Hop   3 Flame Fan     G1 Bomb Spin    G2 Minefield   G3 The Grand Finale
##   JOKER   1 Grenade Toss 2 Smoke Roll        3 Fire Wheel    G1 Sticky Bomb  G2 Bomb Spin   G3 The Big Laugh

enum State { FREE, PUNCH_STARTUP, PUNCH_ACTIVE, PUNCH_RECOVERY, CAST, FAN_STARTUP, HOP, ROLL, WHEEL_STARTUP, WHEEL, SPIN }

var kind := "jester"
var pd: PranksterData
var state: State = State.FREE
var _state_timer := 0.0
var _hit: HitData
var _wheel_hits := {}
var bomb_hits := 0                        # Foes caught by his explosions this fight (achievements)

# Animation values read by PranksterArt
var punch_ext := 0.0
var pose := "idle"
var pose_k := 0.0


func _ready() -> void:
	pd = data as PranksterData
	if pd == null or pd.kind != kind:
		pd = PranksterData.make(kind)
		data = pd
	if kind == "joker":
		move_ids = ["grenade", "roll", "wheel"]
		move_names = {"grenade": "Grenade Toss", "roll": "Smoke Roll", "wheel": "Fire Wheel"}
	else:
		move_ids = ["plant", "hop", "fan"]
		move_names = {"plant": "Bomb Plant", "hop": "Firecracker Hop", "fan": "Flame Fan"}
	super._ready()


func draw_model_on(c: Variant) -> void:
	anim_legs = true
	PranksterArt.draw(c, kind, {"t": anim_time, "ph": walk_phase, "floor": is_on_floor(), "anim": FighterArt.anim_of(self),
		"punch": punch_ext, "pose": pose, "pose_k": pose_k, "block": block_amt})


func _is_free() -> bool:
	return state == State.FREE


func is_attacking() -> bool:
	return state != State.FREE and state != State.CAST and state != State.HOP


func has_iframes() -> bool:
	return state == State.ROLL or super.has_iframes()            # Smoke Roll goes THROUGH attacks


func _movement_locked() -> bool:
	return state in [State.FAN_STARTUP, State.WHEEL_STARTUP]


func _owns_velocity_x() -> bool:
	return state in [State.ROLL, State.WHEEL, State.HOP]


func _speed_multiplier() -> float:
	return 0.55 if state == State.SPIN else 1.0


func _can_turn() -> bool:
	return state == State.FREE or state == State.CAST or state == State.SPIN


func _handle_actions() -> void:
	if stun_timer > 0.0:
		return
	if ctl.just_pressed("attack") and state == State.FREE:
		_try_punch()
	if ctl.just_pressed("move1"):
		_press_move(move_ids[0])
	if ctl.just_pressed("move2"):
		_press_move(move_ids[1])
	if ctl.just_pressed("move3"):
		_press_move(move_ids[2])
	if ctl.just_pressed("ultimate"):
		_try_ultimate()


func _new_hit(dmg: int, kb: Vector2, move: String, hit_type: String = "melee") -> HitData:
	var h := HitData.new()
	h.source = self
	h.damage = dmg
	h.knockback = Vector2(facing * kb.x, kb.y)
	h.origin = global_position
	h.hit_type = hit_type
	h.move = move
	return h


# ===== M1: quick jabs =====
func _try_punch() -> void:
	if not m1_ready():
		return
	SoundManager.play_sfx("swing", -5.0)
	is_blocking = false
	_hit = _new_hit(data.punch_damage, data.punch_knockback, "jab")
	m1_begin(_hit)
	state = State.PUNCH_STARTUP
	_state_timer = data.punch_startup


func _handle_state(delta: float) -> void:
	match state:
		State.PUNCH_STARTUP:
			_state_timer -= delta
			if _state_timer <= 0.0:
				state = State.PUNCH_ACTIVE
				_state_timer = data.punch_active
				_hit.origin = global_position
				hitbox.activate(_hit, Vector2(facing * data.punch_offset.x, data.punch_offset.y), data.punch_size)
		State.PUNCH_ACTIVE:
			_state_timer -= delta
			if _state_timer <= 0.0:
				hitbox.deactivate()
				state = State.PUNCH_RECOVERY
				_state_timer = data.punch_recovery
		State.PUNCH_RECOVERY, State.CAST:
			_state_timer -= delta
			if _state_timer <= 0.0:
				state = State.FREE
		State.FAN_STARTUP:
			_state_timer -= delta
			if _state_timer <= 0.0:
				_flame_fan()
				state = State.CAST
				_state_timer = 0.3
		State.HOP:
			_state_timer -= delta
			if _state_timer <= 0.0 or (is_on_floor() and _state_timer < 0.4):
				state = State.FREE
		State.ROLL:
			_state_timer -= delta
			velocity.x = facing * pd.roll_speed
			if _state_timer <= 0.0:
				velocity.x *= 0.3
				state = State.CAST
				_state_timer = 0.12
		State.WHEEL_STARTUP:
			_state_timer -= delta
			if _state_timer <= 0.0:
				state = State.WHEEL
				_state_timer = pd.wheel_time
				_wheel_hits.clear()
				SoundManager.play_sfx("flame", -6.0)
		State.WHEEL:
			_state_timer -= delta
			velocity.x = facing * pd.wheel_speed
			_wheel_tick()
			if _state_timer <= 0.0:
				velocity.x *= 0.3
				state = State.CAST
				_state_timer = 0.18
		State.SPIN:
			_state_timer -= delta
			if _state_timer <= 0.0:
				state = State.FREE


func _interrupt() -> void:
	hitbox.deactivate()
	if state == State.SPIN:
		return                                     # The bombs keep spinning (they are on chains)
	state = State.FREE


func _super_armor() -> bool:
	return state == State.WHEEL


# ===== MOVES =====
func _cast_move(id: String) -> void:
	match id:
		"plant":
			var mine_list := get_tree().get_nodes_in_group("prankster_bombs").filter(func(n: Node) -> bool:
				return (n as PranksterGadgets.Bomb).owner_f == self and not (n as PranksterGadgets.Bomb).mine)
			if mine_list.size() >= pd.plant_max:
				(mine_list[0] as PranksterGadgets.Bomb).go_off()          # The oldest one goes off first
			var bomb := PranksterGadgets.Bomb.new()
			bomb.owner_f = self
			bomb.fuse = pd.plant_fuse
			bomb.arm = pd.plant_arm
			bomb.trigger = pd.plant_trigger
			bomb.radius = pd.plant_radius
			bomb.damage = pd.plant_damage
			bomb.knockback = pd.plant_knockback
			bomb.band = PranksterArt.pal(kind)["trim"]
			get_parent().add_child(bomb)
			bomb.global_position = Vector2(global_position.x + facing * 26.0, global_position.y)
			SoundManager.play_sfx("stone", -8.0)
			_pose("plant", 0.3)
			_start_cooldown("plant", pd.plant_cooldown)
		"hop":
			velocity = Vector2(-facing * absf(pd.hop_speed.x), pd.hop_speed.y)
			for i in pd.hop_crackers:
				var cr := PranksterGadgets.Cracker.new()
				cr.owner_f = self
				cr.delay = 0.25 + 0.12 * float(i)
				cr.damage = pd.hop_cracker_damage
				cr.radius = pd.hop_cracker_radius
				get_parent().add_child(cr)
				cr.global_position = Vector2(global_position.x + facing * (10.0 + 26.0 * float(i)), global_position.y)
			SoundManager.play_sfx("dash", -4.0)
			state = State.HOP
			_state_timer = 0.9
			pose = "flip"
			pose_k = 0.0
			_start_cooldown("hop", pd.hop_cooldown)
		"fan":
			state = State.FAN_STARTUP
			_state_timer = pd.fan_startup
			pose = "fan"
			pose_k = 0.0
			_start_cooldown("fan", pd.fan_cooldown)
		"grenade":
			_throw_grenade(Vector2(facing * pd.grenade_speed.x, pd.grenade_speed.y), pd.grenade_damage)
			_pose("throw", 0.28)
			_start_cooldown("grenade", pd.grenade_cooldown)
		"roll":
			state = State.ROLL
			_state_timer = pd.roll_time
			pose = "roll"
			pose_k = 0.0
			@warning_ignore("shadowed_variable_base_class")
			var tr := PranksterGadgets.FireTrail.new()
			tr.owner_f = self
			tr.width = pd.roll_speed * pd.roll_time
			tr.damage = pd.roll_fire_damage
			get_parent().add_child(tr)
			tr.global_position = Vector2(global_position.x + facing * tr.width * 0.5, global_position.y)
			SoundManager.play_sfx("dash")
			_start_cooldown("roll", pd.roll_cooldown)
		"wheel":
			state = State.WHEEL_STARTUP
			_state_timer = pd.wheel_startup
			pose = "wheel"
			pose_k = 0.0
			_start_cooldown("wheel", pd.wheel_cooldown)


func _pose(p: String, seconds: float) -> void:
	pose = p
	pose_k = 0.0
	state = State.CAST
	_state_timer = seconds


func _throw_grenade(v: Vector2, dmg: int) -> PranksterGadgets.Grenade:
	var gr := PranksterGadgets.Grenade.new()
	gr.owner_f = self
	gr.vel = v
	gr.damage = dmg
	gr.radius = pd.grenade_radius
	gr.knockback = pd.grenade_knockback
	gr.band = PranksterArt.pal(kind)["trim"]
	gr.floor_y = global_position.y if is_on_floor() else _floor_below()
	get_parent().add_child(gr)
	gr.global_position = global_position + Vector2(facing * 20.0, -100.0)
	SoundManager.play_sfx("whoosh", -6.0)
	return gr


func _floor_below() -> float:
	var y: Variant = Effects.ground_below(self, global_position, 1200.0)
	return (y as Vector2).y if y != null else global_position.y + 300.0


func _flame_fan() -> void:
	@warning_ignore("unused_variable")
	var n := 0
	for f in PranksterGadgets.foes(self):
		var ff := f as Fighter
		var d := PranksterGadgets.center_of(ff) - (global_position + Vector2(0, -80))
		if d.x * float(facing) < -10.0 or absf(d.x) > pd.fan_range or absf(d.y) > 90.0 + absf(d.x) * 0.35:
			continue
		PranksterGadgets.hit(self, ff, pd.fan_damage, Vector2(facing * 300.0, -200.0), "flame_fan", "fire", true)
		n += 1
	Effects.explosion(self, global_position + Vector2(facing * 110.0, -80), 60.0, true, true)
	SoundManager.play_sfx("flame")


func _wheel_tick() -> void:
	var k := 1.0 - _state_timer / pd.wheel_time
	var hit_no := 0 if k < 0.5 else 1
	for f in PranksterGadgets.foes(self):
		var ff := f as Fighter
		var key := "%d_%d" % [ff.get_instance_id(), hit_no]
		if _wheel_hits.has(key):
			continue
		var d := PranksterGadgets.center_of(ff) - (global_position + Vector2(facing * 30.0, -60))
		if absf(d.x) < 70.0 and absf(d.y) < 80.0:
			_wheel_hits[key] = true
			PranksterGadgets.hit(self, ff, pd.wheel_damage, Vector2(facing * (180.0 if hit_no == 0 else 420.0), -260.0), "fire_wheel", "fire", hit_no == 1)


# ===== ULTIMATES (G) =====
func _try_ultimate() -> void:
	if gauge == null or state != State.FREE:
		return
	var tier := gauge.segments()
	if tier <= 0:
		if is_human():
			Effects.popup(self, global_position + Vector2(0, -170), "G GAUGE EMPTY", Color(0.8, 0.8, 0.8), 18)
		return
	is_blocking = false
	gauge.consume_segments(tier)
	var col: Color = PranksterArt.pal(kind)["trim"]
	if kind == "joker":
		match tier:
			1:
				announce_move("STICKY BOMB!", col)
				var s := PranksterGadgets.Sticky.new()
				s.owner_f = self
				s.dir = float(facing)
				s.speed = pd.sticky_speed
				s.fuse = pd.sticky_fuse
				s.damage = pd.sticky_damage
				get_parent().add_child(s)
				s.global_position = global_position + Vector2(facing * 30.0, -84)
				_pose("throw", 0.3)
			2:
				announce_move("BOMB SPIN!", col)
				_bomb_spin(1.25)
			_:
				announce_move("THE BIG LAUGH!", col)
				for i in pd.laugh_grenades:
					var a := lerpf(-PI * 0.92, -PI * 0.08, float(i) / float(maxi(pd.laugh_grenades - 1, 1)))
					_throw_grenade(Vector2.from_angle(a) * 720.0, pd.grenade_damage - 3)
				get_tree().create_timer(1.1, false).timeout.connect(func() -> void:
					if is_instance_valid(self) and not is_dead:
						var n := PranksterGadgets.blast(self, global_position + Vector2(0, -60), pd.laugh_blast_radius, pd.laugh_blast_damage, Vector2(700, -560), "big_laugh")
						Effects.shake(self, 18.0)
						if n > 0 and is_human():
							Achievements.unlock("jj_big_laugh"))
				_pose("cheer", 0.5)
				SoundManager.play_sfx("ultimate")
	else:
		match tier:
			1:
				announce_move("BOMB SPIN!", col)
				_bomb_spin(1.0)
			2:
				announce_move("MINEFIELD!", col)
				for i in pd.mines:
					var m := PranksterGadgets.Bomb.new()
					m.owner_f = self
					m.mine = true
					m.fuse = 9.0
					m.arm = 0.6
					m.trigger = 50.0
					m.radius = 95.0
					m.damage = pd.mine_damage
					get_parent().add_child(m)
					m.global_position = Vector2(global_position.x + facing * (90.0 + 95.0 * float(i)), global_position.y)
				SoundManager.play_sfx("chain")
				_pose("throw", 0.35)
			_:
				announce_move("THE GRAND FINALE!", col)
				var fw := PranksterGadgets.Firework.new()
				fw.owner_f = self
				fw.sparks = pd.finale_sparks
				fw.spark_damage = pd.finale_spark_damage
				get_parent().add_child(fw)
				fw.global_position = global_position + Vector2(0, -110)
				_pose("cheer", 0.6)
				SoundManager.play_sfx("ultimate")
				if is_human():
					Achievements.unlock("jj_finale")


func _bomb_spin(size: float) -> void:
	var sp := PranksterGadgets.Spin.new()
	sp.owner_f = self
	sp.time = pd.spin_time * size
	sp.radius = pd.spin_radius * size
	sp.tick = pd.spin_tick
	sp.tick_damage = pd.spin_tick_damage
	sp.blast_damage = roundi(float(pd.spin_blast_damage) * size)
	sp.blast_radius = pd.spin_blast_radius * size
	sp.band = PranksterArt.pal(kind)["trim"]
	get_parent().add_child(sp)
	sp.global_position = global_position + Vector2(0, -64)
	state = State.SPIN
	_state_timer = sp.time
	pose = "spin"
	SoundManager.play_sfx("chain")


func _on_death_extra() -> void:
	punch_ext = 0.0
	pose = "idle"


func _on_respawn_extra() -> void:
	state = State.FREE
	pose = "idle"


func _update_visuals(delta: float) -> void:
	anim_time += delta
	if is_on_floor():
		walk_phase += absf(velocity.x) * delta * 0.045
	block_amt = move_toward(block_amt, 1.0 if is_blocking else 0.0, delta * 9.0)
	var p := 0.0
	match state:
		State.PUNCH_STARTUP:
			p = -0.5 * (1.0 - _state_timer / maxf(data.punch_startup, 0.001))
		State.PUNCH_ACTIVE:
			p = 1.0
		State.PUNCH_RECOVERY:
			p = clampf(_state_timer / maxf(data.punch_recovery, 0.001), 0.0, 1.0)
	punch_ext = p
	match state:
		State.HOP:
			pose_k = minf(pose_k + delta / 0.6, 1.0)
		State.ROLL:
			pose_k = 1.0 - _state_timer / pd.roll_time
		State.WHEEL:
			pose_k = 1.0 - _state_timer / pd.wheel_time
		State.WHEEL_STARTUP:
			pose_k = 0.0
		State.FAN_STARTUP, State.CAST:
			pose_k = minf(pose_k + delta * 5.0, 1.0)
		State.SPIN:
			pose = "spin"
		State.FREE:
			pose = "idle"
	visuals.scale = Vector2(facing, 1.0)
	redraw_visuals()
