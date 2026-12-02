class_name StealthNpc
extends Node3D
## THE NEED FOR FREEDOM: one person inside the Storm. They are made of the Storm's black cloudy mass,
## but they wear clothes: visitors (coats), employees (suits), STORM GUARDS (black uniforms, maybe a
## weapon), HIGH OFFICERS (white and gold) and GRADE CONTROLLERS (red; they carry keycards).
##
## States: routine (walk a round of stations) / investigate (a noise) / confront (a guard walks up to
## someone who should not be here) / report (a witness runs to a guard) / panic / combat / search /
## drink (a target at the poisoned drink). down = "ko" (subdued) or "dead".
## StealthLand decides what the player is doing (threat kinds) and moves the bodies being dragged.

const GUARD_ROLES := ["guard", "officer", "controller"]

var land: StealthLand
var world: StealthWorld
var role := "employee"
var npc_name := ""
var title := ""
var target := false
var card := false                    # A Grade Controller's keycard (until someone takes it)
var weapon := ""                     # Shown name ("" = unarmed)
var wkind := "none"                  # none / melee / gun
var model: Hero3D
var marker: MeshInstance3D
var state := "routine"
var down := ""                       # "" / "ko" / "dead"
var accident := false
var hidden_body := false
var stripped := false
var found := false
var dragged := false
var route: Array = []                # [{pos, wait, opp}]
var route_i := 0
var path: Array[Vector3] = []
var wait_t := 0.0
var cur_wait := 3.0
var cur_opp := -1
var facing := Vector3(1, 0, 0)
var suspicion := 0.0
var last_known := Vector3.ZERO
var lost_t := 0.0
var atk_cd := 0.0
var say_text := ""
var say_t := 0.0
var look_t := 0.0
var look_dir := Vector3.ZERO
var report_to: StealthNpc
var report_pos := Vector3.ZERO
var invest_pos := Vector3.ZERO
var timer := 0.0
var repath_t := 0.0
var confront_t := 0.0
var _bob := 0.0


func is_guard() -> bool:
	return GUARD_ROLES.has(role)


func awake() -> bool:
	return down == ""


# ============================================================
# LOOK
# ============================================================
func build() -> void:
	var cols: Array = StealthData.ROLE_COLS.get(role, StealthData.ROLE_COLS["employee"])
	var suit: Color = cols[0]
	var trim: Color = cols[1]
	var shoe: Color = cols[2]
	var cloud := Color(0.06, 0.05, 0.09)
	var eye := Color(0.75, 0.55, 1.0) if not target else Color(1.0, 0.35, 0.3)
	model = Hero3D.make_custom(self, {"leg": suit.darkened(0.15), "arm": suit, "chest": suit, "belt": trim, "foot": shoe,
		"hand": cloud, "head": "plain", "head_col": cloud, "eye": eye, "bulk": 1.05 if is_guard() else 1.0,
		"extras": _extras}, Vector3.ZERO, "idle")
	if target:
		marker = Three.prism(self, Vector3(0.35, 0.4, 0.12), Vector3(0, 2.75, 0), Color(1.0, 0.15, 0.15), 3.0, 0.0)
		marker.rotation.z = PI
		var mm := marker.material_override as StandardMaterial3D
		mm.no_depth_test = true
		mm.render_priority = 10


## The Storm's black mass puffing out of the collar, the role's hat / badge, the weapon in hand.
func _extras(h: Hero3D) -> void:
	var cloud := Color(0.06, 0.05, 0.09)
	var trim: Color = (StealthData.ROLE_COLS.get(role, StealthData.ROLE_COLS["employee"]) as Array)[1]
	var suit: Color = (StealthData.ROLE_COLS.get(role, StealthData.ROLE_COLS["employee"]) as Array)[0]
	# The Storm's black mass puffing out of the collar and around the head
	for i in 5:
		var a := TAU * float(i) / 5.0
		Three.ball(h.head, 0.11, Vector3(cos(a) * 0.17, 0.12 + 0.05 * sin(a * 2.0), sin(a) * 0.17), cloud, 0.0, 0.0)
	Three.ball(h.body, 0.2, Vector3(0.0, 0.92, 0), cloud, 0.0, 0.0)
	match role:
		"officer":
			Three.cyl(h.head, 0.22, 0.12, Vector3(0, 0.22, 0), trim, 0.3, 0.02)
			Three.box(h.body, Vector3(0.05, 0.12, 0.3), Vector3(0.27, 0.62, 0), trim, 1.0, 0.0)
		"controller":
			Three.ring(h.head, 0.16, 0.2, Vector3(0, 0.26, 0), trim, 1.5, 0.0)
			Three.box(h.body, Vector3(0.04, 0.16, 0.12), Vector3(0.28, 0.3, 0.12), Color(0.9, 0.9, 1.0), 2.0, 0.0)   # The keycard on the belt
		"visitor":
			Three.cyl(h.head, 0.27, 0.05, Vector3(0, 0.2, 0), suit.darkened(0.3), 0.0, 0.02)
			Three.cyl(h.head, 0.17, 0.2, Vector3(0, 0.3, 0), suit.darkened(0.3), 0.0, 0.02)
	if wkind == "gun":
		Three.box(h.hands[0], Vector3(0.28, 0.1, 0.07), Vector3(0.12, -0.45, 0), Color(0.12, 0.12, 0.14), 0.0, 0.02)
	elif wkind == "melee":
		var shaft := Three.cyl(h.hands[0], 0.03, 1.5, Vector3(0.05, -0.4, 0), Color(0.4, 0.3, 0.2), 0.0, 0.015, 6)
		shaft.rotation.z = 0.3
		Three.box(h.hands[0], Vector3(0.22, 0.22, 0.04), Vector3(0.28, 0.28, 0), Color(0.7, 0.72, 0.78), 0.0, 0.015)


func say(text: String, t: float = 2.5) -> void:
	say_text = text
	say_t = t


# ============================================================
# MOVEMENT
# ============================================================
func go(p: Vector3) -> void:
	path = world.route(world.room_at(position), world.room_at(p))
	path.append(p)


func _walk(delta: float, spd: float) -> bool:
	if path.is_empty():
		return true
	var to := path[0] - position
	to.y = 0.0
	var d := to.length()
	if d < 0.25:
		path.pop_front()
		return path.is_empty()
	var step := minf(d, spd * delta)
	position += to / d * step
	_turn_to(to, delta)
	model.pose = "run" if spd > 2.2 else "walk"
	model.speed = 0.8 if spd <= 2.2 else 1.0
	return false


func _turn_to(dir: Vector3, delta: float) -> void:
	dir.y = 0.0
	if dir.length() < 0.001:
		return
	facing = facing.slerp(dir.normalized(), clampf(delta * 8.0, 0.0, 1.0)).normalized()
	if facing.length() < 0.5:
		facing = dir.normalized()
	model.face(facing)


func back_to_routine() -> void:
	state = "routine"
	if route.is_empty():
		return
	var e: Dictionary = route[route_i]
	go(e["pos"])
	cur_wait = float(e["wait"])
	cur_opp = int(e["opp"])
	wait_t = cur_wait


# ============================================================
# EVERY FRAME
# ============================================================
func tick(delta: float) -> void:
	_bob += delta
	if marker != null:
		marker.position.y = 2.75 + 0.08 * sin(_bob * 3.0)
		marker.visible = down == "" or not target
	if down != "":
		return
	say_t -= delta
	atk_cd -= delta
	repath_t -= delta
	match state:
		"routine":
			_routine(delta)
		"investigate":
			_investigate(delta)
		"confront":
			_confront(delta)
		"report":
			_report(delta)
		"panic":
			model.pose = "roll"
			timer -= delta
			if timer <= 0.0:
				back_to_routine()
		"combat":
			_combat(delta)
		"search":
			_search(delta)
		"drink":
			model.pose = "idle"
			timer -= delta
			if timer <= 0.0:
				land.accident_kill(self, "poison")
				return
	if look_t > 0.0:
		look_t -= delta
		_turn_to(look_dir, delta)
	if state != "panic":
		land.perceive(self, delta)


func _routine(delta: float) -> void:
	if route.is_empty():
		model.pose = "idle"
		return
	if not path.is_empty():
		if _walk(delta, 1.45):
			wait_t = cur_wait
			if cur_opp >= 0:
				land.target_at_opp(self, cur_opp)
		return
	model.pose = "idle"
	wait_t -= delta
	if wait_t <= 0.0:
		route_i = (route_i + 1) % route.size()
		var e: Dictionary = route[route_i]
		go(e["pos"])
		cur_wait = float(e["wait"])
		cur_opp = int(e["opp"])


## Heard something: walk over and look around (guards say "Mind if I look around?").
func investigate(p: Vector3) -> void:
	if state in ["combat", "report", "panic", "drink"]:
		return
	state = "investigate"
	invest_pos = p
	timer = 3.5
	go(p)
	if is_guard() and randf() < 0.6:
		say(StealthData.STORM_LINES[1])


func _investigate(delta: float) -> void:
	if not path.is_empty():
		_walk(delta, 1.9)
		return
	model.pose = "idle"
	timer -= delta
	if look_t <= 0.0:
		look_t = 1.0
		look_dir = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1))
	if timer <= 0.0:
		back_to_routine()


## A guard walks up to someone who is somewhere they should not be.
func confront(p: Vector3) -> void:
	if state in ["combat", "confront"]:
		return
	state = "confront"
	confront_t = 0.0
	last_known = p
	say(StealthData.STORM_LINES[0])
	go(p)


func _confront(delta: float) -> void:
	var ag := land.active
	var d := position.distance_to(ag.position)
	confront_t += delta
	if repath_t <= 0.0:
		repath_t = 0.6
		go(ag.position)
	if d > 1.8:
		_walk(delta, 1.9)
	else:
		model.pose = "idle"
		_turn_to(ag.position - position, delta)
	# Still breaking the rules after a few seconds close by -> a fight. Gone / fixed -> back to work.
	var still := land.threat_kind(self) in ["trespass", "enforcer"] and land.can_see(self, ag.position, true)
	if not still and confront_t > 1.5:
		suspicion = 0.4
		back_to_routine()
	elif still and confront_t > 5.0 and d < 4.0:
		land.start_combat(self, "confront")


## A witness runs to the nearest guard.
func report(p: Vector3) -> void:
	if is_guard() or state == "report":
		return
	report_pos = p
	report_to = land.nearest_guard(position)
	if report_to == null:
		state = "panic"
		timer = 25.0
		return
	state = "report"
	say("!!")
	go(report_to.position)


func _report(delta: float) -> void:
	if report_to == null or not report_to.awake():
		report_to = land.nearest_guard(position)
		if report_to == null:
			state = "panic"
			timer = 25.0
			return
	if repath_t <= 0.0:
		repath_t = 1.0
		go(report_to.position)
	_walk(delta, 3.2)
	if position.distance_to(report_to.position) < 2.0:
		report_to.alarm(report_pos)
		state = "panic"
		timer = 12.0


## Told about trouble: go and search there.
func alarm(p: Vector3) -> void:
	if state == "combat":
		return
	state = "search"
	last_known = p
	timer = 16.0
	go(p)
	say(StealthData.STORM_LINES[1])


func _search(delta: float) -> void:
	timer -= delta
	if path.is_empty():
		var r := world.room_at(last_known)
		var nb: Array = world.adj[r]
		var pick := r
		if not nb.is_empty() and randf() < 0.4:
			pick = int((nb[randi() % nb.size()] as Array)[0])
		if pick == world.liver_room and world.locked.size() > 0:
			pick = r
		go(world.point_in(pick, 1.5))
	_walk(delta, 2.0)
	if timer <= 0.0:
		back_to_routine()


func _combat(delta: float) -> void:
	var ag := land.active
	var sees := not ag.hidden() and land.can_see(self, ag.position, true)
	if sees:
		last_known = ag.position
		lost_t = 0.0
	else:
		lost_t += delta
	if lost_t > 7.0:
		state = "search"
		timer = 15.0
		path.clear()
		return
	var d := position.distance_to(ag.position)
	if wkind == "gun" and sees and d < 15.0:
		model.pose = "idle"
		path.clear()
		_turn_to(ag.position - position, delta)
		if atk_cd <= 0.0:
			atk_cd = 1.1
			land.shoot_player(self)
		return
	if d > 1.5 or not sees:
		if repath_t <= 0.0:
			repath_t = 0.5
			go(last_known)
		_walk(delta, 3.3)
	else:
		model.pose = "menace"
		_turn_to(ag.position - position, delta)
		if atk_cd <= 0.0:
			atk_cd = 1.2
			land.melee_player(self)


# ============================================================
# DOWN
# ============================================================
func knock_down(kind: String) -> void:
	down = kind
	state = "down"
	path.clear()
	model.pose = "lie"
	say_t = 0.0
	if kind == "dead":
		var pool := Three.plane(self, Vector2(1.3, 0.9), Vector3(-0.2, 0.02, 0), Color(0.08, 0.02, 0.12), 0.3)
		pool.rotation.y = -atan2(-facing.z, facing.x)
