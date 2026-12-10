class_name ModePower
extends Node2D
## THE ARCHITECT'S MODES, PLAYABLE (2026-12-05, picked by the user: "not in Versus").
## A Mode the Architect has ACQUIRED in Story (AcquireScreen -> achievement "mode_<number>") becomes a
## power of his: key 4 / controller R3 / the "4" touch button. It shows in the HUD like moves 1-3.
## Where: STORY levels and BOSS RUSH, when YOU play the Architect (Player). Never in Versus, online,
## replays or for a CPU Architect. Modes are only playable once the Story has given them - so the list
## below grows with the Story (ArchitectModes.gd has the lore of each number).
##
## MODE 015, MELACHION (Hormone Mode, the sleep hormone - its effects run through the Architect himself):
##   for DURATION seconds he is calm and drowsy: he slowly heals, takes less damage and moves a bit
##   slower; his hits make people drowsy, and every SLEEP_HITS-th hit on the same one puts it to SLEEP
##   (a short stun - shorter on bosses). Then it fades and needs its cooldown.

const POWERS := {
	"015": {"duration": 10.0, "cooldown": 55.0, "heal_per_s": 0.02, "dmg_taken": 0.8, "speed": 0.85,
		"sleep_hits": 3, "sleep": 1.6, "sleep_boss": 0.7},
}

var f: Player
var num := "015"
var p: Dictionary = {}
var active_t := 0.0                       # > 0 while the Mode runs
var _heal_acc := 0.0
var _hits := {}                           # victim instance id -> hits during this activation
var _slept := 0                           # Put to sleep during this activation
var _hurt := false                        # Hit while it ran (Well Rested)
var _t := 0.0
var _z: Array = []                        # Drifting "z"s: [pos, age]


## Modes the Story has given the Architect (and that have a playable power).
static func acquired() -> Array[String]:
	var out: Array[String] = []
	for k: String in POWERS:
		if Achievements.is_unlocked("mode_" + k):
			out.append(k)
	return out


## Called by Player once the fight is set up: adds the Mode when it is allowed here.
static func attach_if_allowed(pl: Player) -> void:
	if pl == null or not is_instance_valid(pl) or pl.get_node_or_null("ModePower") != null:
		return
	if pl.ctl == null or not pl.ctl.is_human() or pl.slot != 1 or StoryManager.autoplay:
		return
	if not Replay.pending.is_empty() or NetLink.role != "":
		return                                                    # (Not in replays or online rooms)
	if pl.get_tree().get_first_node_in_group("story_manager") == null:
		return                                                    # Story / Boss Rush only - never Versus
	var have := acquired()
	if have.is_empty():
		return
	var m := ModePower.new()
	m.name = "ModePower"
	m.f = pl
	m.num = have[have.size() - 1]                                 # The newest Mode
	m.p = POWERS[m.num]
	pl.add_child(m)
	pl.move_ids.append("mode")
	pl.move_names["mode"] = String(ArchitectModes.MODES.get(m.num, {}).get("name", "MODE " + m.num))
	pl.cooldowns["mode"] = 0.0
	pl.cooldown_totals["mode"] = 1.0
	pl.hitbox.hit_landed.connect(m._on_hit)
	pl.damaged.connect(m._on_hurt)


func _ready() -> void:
	z_index = -1
	process_mode = Node.PROCESS_MODE_PAUSABLE


func col() -> Color:
	return ArchitectModes.MODES.get(num, {}).get("col", Color(0.72, 0.82, 1.0))


## Key 4: start the Mode (or say how long until it is ready).
func activate() -> void:
	if f.is_dead or active_t > 0.0:
		return
	if f.cooldowns.get("mode", 0.0) > 0.0:
		f._cooldown_popup("mode")
		return
	active_t = float(p["duration"])
	_heal_acc = 0.0
	_hits.clear()
	_slept = 0
	_hurt = false
	f.damage_taken_mult *= float(p["dmg_taken"])
	f._start_cooldown("mode", float(p["cooldown"]) + float(p["duration"]))
	f.used["powers"] = true
	f.announce_move("MODE %s  -  %s" % [num, f.move_names["mode"]], col())
	SoundManager.play_sfx("holy", -4.0)
	Effects.popup(f, f.global_position + Vector2(0, -175), "DROWSY... CALM", col(), 20)
	PlayRecords.add("modes_used")


func running() -> bool:
	return active_t > 0.0


func speed_mult() -> float:
	return float(p["speed"]) if active_t > 0.0 else 1.0


func _end(quiet: bool = false) -> void:
	if active_t <= 0.0:
		return
	active_t = 0.0
	f.damage_taken_mult /= float(p["dmg_taken"])
	if not quiet:
		Effects.popup(f, f.global_position + Vector2(0, -165), f.move_names["mode"] + " FADES", col().darkened(0.2), 18)
	if not quiet and not _hurt:
		Achievements.unlock("mode_rested")                          # It ran its full time, untouched


func _process(delta: float) -> void:
	_t += delta
	if f == null or not is_instance_valid(f):
		return
	if f.is_dead:
		_end(true)
	if active_t > 0.0:
		active_t -= delta
		_heal_acc += float(f.data.max_hp) * float(p["heal_per_s"]) * delta
		if _heal_acc >= 1.0:
			var n := int(_heal_acc)
			_heal_acc -= float(n)
			if f.hp < f.data.max_hp:
				f.hp = mini(f.hp + n, f.data.max_hp)               # (Quietly: no "+1 HP" popup every frame)
				f.health_changed.emit(f.hp, f.data.max_hp)
		if randf() < delta * 2.5:
			_z.append([Vector2(randf_range(-30.0, 30.0), -f.data.body_size.y - 10.0), 0.0])
		if active_t <= 0.0:
			active_t = 0.0001                                       # (So _end() runs its clean-up once)
			_end()
	for z: Array in _z:
		z[1] = float(z[1]) + delta
	_z = _z.filter(func(z: Array) -> bool: return float(z[1]) < 1.6)
	queue_redraw()


func _on_hurt(amount: int, _hit: HitData) -> void:
	if active_t > 0.0 and amount > 0:
		_hurt = true


## A hit of his landed: during the Mode, every few hits on the same one = it falls ASLEEP.
func _on_hit(victim: Fighter, _hit: HitData, result: String) -> void:
	if active_t <= 0.0 or result != "hit" or victim == null or not is_instance_valid(victim) or victim.is_dead:
		return
	var id := victim.get_instance_id()
	_hits[id] = int(_hits.get(id, 0)) + 1
	if int(_hits[id]) % int(p["sleep_hits"]) != 0:
		return
	var boss := victim is BaseEnemy and _is_boss(victim as BaseEnemy)
	victim.stun_timer = maxf(victim.stun_timer, float(p["sleep_boss"] if boss else p["sleep"]))
	victim.velocity.x = 0.0
	Effects.popup(victim, victim.global_position + Vector2(0, -victim.data.body_size.y - 40.0), "ASLEEP", col(), 22)
	SoundManager.play_sfx("heal", -10.0)
	_slept += 1
	if boss:
		Achievements.unlock("mode_lullaby")
	if _slept >= 5:
		Achievements.unlock("mode_sandman")


func _is_boss(e: BaseEnemy) -> bool:
	var sm := get_tree().get_first_node_in_group("story_manager") as StoryManager
	return sm != null and sm.boss == e


func _paint_all() -> void:
	if f == null or not is_instance_valid(f):
		return
	var c := col()
	if active_t > 0.0:
		var h := f.data.body_size.y
		var pulse := 0.5 + 0.5 * sin(_t * 2.2)                     # Slow breathing glow
		_cv.draw_circle(Vector2(0, -h * 0.5), h * 0.62, Color(c.r, c.g, c.b, 0.07 + 0.05 * pulse))
		_cv.draw_arc(Vector2(0, -h * 0.5), h * 0.66, 0.0, TAU, 40, Color(c.r, c.g, c.b, 0.35 + 0.2 * pulse), 2.0, true)
		var left := clampf(active_t / float(p["duration"]), 0.0, 1.0)  # Time left: an arc over his head
		_cv.draw_arc(Vector2(0, -h - 34.0), 13.0, -PI * 0.5, -PI * 0.5 + TAU * left, 24, c, 3.0, true)
	for z: Array in _z:
		var a := float(z[1])
		var zp: Vector2 = (z[0] as Vector2) + Vector2(sin(a * 3.0) * 8.0, -a * 46.0)
		FighterArt.label(_cv, zp, "z", 14 + int(a * 6.0), Color(c.r, c.g, c.b, 1.0 - a / 1.6))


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
