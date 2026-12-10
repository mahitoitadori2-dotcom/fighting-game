class_name StealthWorld
extends RefCounted
## THE NEED FOR FREEDOM: one level's building inside the Storm, made from the mission's SEED.
## A grid of rooms (RW x RD metres) joined by doorways (a random spanning tree + a few extra links).
## Rooms nearer the entrance are PUBLIC; deeper ones are STAFF / SECURE / COMMAND (access 0..3:
## you need a disguise of that rank to be there). Everything is flat on the floor (y = 0) and the
## game logic works in 2D (x, z): walls are Rect2s, line of sight is a segment test against them.
##
## Per room: furniture, one CLOSET (hide yourself or one body), stations people walk to, and
## depending on the kind a BLEND spot (a normal thing to do in a disguise) and the special
## OPPORTUNITIES (drink -> lounge bar, crate -> storage hoist, vent -> workshop valve).
## Finale (158): THE LIVER behind keycard doors, 3 LIVER KEYS, 3 sewer grates where the three start.

const RW := 12.0
const RD := 10.0
const WALL_H := 2.1
const WALL_T := 0.3
const DOOR_W := 2.2

const KINDS_BY_ACCESS := [["LOBBY", "HALL", "CANTEEN", "MARKET"], ["OFFICE", "LOCKERS", "STORAGE", "WORKSHOP"],
	["SECURITY", "ARMOURY", "CELLS"], ["COMMAND", "OFFICER SUITE"]]
const KIND_ACCESS := {"DECONTAMINATION": 0, "LOBBY": 0, "HALL": 0, "CANTEEN": 0, "MARKET": 0, "LOUNGE": 0,
	"OFFICE": 1, "LOCKERS": 1, "STORAGE": 1, "WORKSHOP": 1, "SECURITY": 2, "ARMOURY": 2, "CELLS": 2,
	"COMMAND": 3, "OFFICER SUITE": 3, "LIVER CONTROL": 3}
const OPP_ROOM := {"drink": "LOUNGE", "crate": "STORAGE", "vent": "WORKSHOP"}
const ACCESS_COL := [Color(0.35, 0.85, 1.0), Color(0.35, 1.0, 0.7), Color(0.75, 0.4, 1.0), Color(1.0, 0.78, 0.3)]
const FLOOR_COL := [Color(0.20, 0.20, 0.23), Color(0.17, 0.20, 0.22), Color(0.19, 0.15, 0.22), Color(0.22, 0.18, 0.13)]
const WALL_COL := Color(0.09, 0.08, 0.12)

var gw := 3
var gh := 2
var rng := RandomNumberGenerator.new()
var rooms: Array[Dictionary] = []          # {id, cell, rect, kind, access, stations: Array[Vector3], dist}
var doors: Array[Dictionary] = []          # {a, b, pos: Vector3, vertical: bool, locked: bool}
var adj := {}                              # room id -> Array of [other id, door index]
var walls: Array[Rect2] = []               # walls (block movement + sight)
var locked := {}                           # door index -> Rect2 (a closed keycard door)
var solids: Array[Rect2] = []              # furniture (blocks the player only)
var hides: Array[Dictionary] = []          # {pos, room, kind, cap, bodies, player (true = you can hide in it), who}
var blends: Array[Dictionary] = []         # {pos, room, access, label, face: Vector3}
var opps: Array[Dictionary] = []           # {kind, room, pos, use_pos, label, needs, armed, done, drop: Node3D}
var items: Array[Dictionary] = []          # {kind, pos, node, taken}
var start_pos := Vector3(2.0, 0, RD * 0.5)
var exit_pos := Vector3(0.9, 0, RD * 0.5)
var liver_room := -1
var liver_node: Node3D
var key_slots: Array[Vector3] = []
var sewer_spots: Array[int] = []           # finale: hide indices where the three start
var root: Node3D
var exit_light: MeshInstance3D
var _links: Array = []                     # [a, b]


# ============================================================
# GENERATION
# ============================================================
func generate(m: Dictionary, parent: Node3D) -> void:
	rng.seed = int(m.get("seed", 1)) * 7919 + 13
	var g: Vector2i = m.get("grid", Vector2i(3, 2))
	gw = g.x
	gh = g.y
	for cz in gh:
		for cx in gw:
			var id := rooms.size()
			rooms.append({"id": id, "cell": Vector2i(cx, cz), "rect": Rect2(float(cx) * RW, float(cz) * RD, RW, RD),
				"kind": "", "access": 0, "stations": [] as Array[Vector3], "dist": 0})
	# A random spanning tree (every room reachable) + some extra doorways (more than one way round)
	var seen := {0: true}
	var stack: Array[int] = [0]
	while not stack.is_empty():
		var cur: int = stack[stack.size() - 1]
		var free: Array[int] = []
		for nb in _neighbours(cur):
			if not seen.has(nb):
				free.append(nb)
		if free.is_empty():
			stack.pop_back()
			continue
		var nx: int = free[rng.randi() % free.size()]
		_links.append([cur, nx])
		seen[nx] = true
		stack.append(nx)
	for id in rooms.size():
		for nb in _neighbours(id):
			if nb > id and not _linked(id, nb) and rng.randf() < 0.35:
				_links.append([id, nb])
	_distances()
	var finale := bool(m.get("finale", false))
	if finale:
		_pick_liver_room()
	_assign_kinds(m, finale)
	# Doors from the final links
	for id in rooms.size():
		adj[id] = []
	for l: Array in _links:
		_add_door(int(l[0]), int(l[1]))
	_build_walls()
	root = Node3D.new()
	root.name = "World"
	parent.add_child(root)
	_build_rooms(m, finale)


func _neighbours(id: int) -> Array[int]:
	var c: Vector2i = rooms[id]["cell"]
	var out: Array[int] = []
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var n := c + d
		if n.x >= 0 and n.y >= 0 and n.x < gw and n.y < gh:
			out.append(n.y * gw + n.x)
	return out


func _linked(a: int, b: int) -> bool:
	for l: Array in _links:
		if (int(l[0]) == a and int(l[1]) == b) or (int(l[0]) == b and int(l[1]) == a):
			return true
	return false


## Steps (doorways) from the entrance to every room.
func _distances() -> void:
	for r in rooms:
		r["dist"] = 999
	rooms[0]["dist"] = 0
	var q: Array[int] = [0]
	while not q.is_empty():
		var cur: int = q.pop_front()
		for l: Array in _links:
			var o := -1
			if int(l[0]) == cur:
				o = int(l[1])
			elif int(l[1]) == cur:
				o = int(l[0])
			if o >= 0 and int(rooms[o]["dist"]) > int(rooms[cur]["dist"]) + 1:
				rooms[o]["dist"] = int(rooms[cur]["dist"]) + 1
				q.append(o)


## The Liver: the deepest room whose loss does not cut the building in two. Only one doorway in.
func _pick_liver_room() -> void:
	var best := -1
	for r in rooms:
		var id := int(r["id"])
		if id == 0:
			continue
		if best >= 0 and int(r["dist"]) <= int(rooms[best]["dist"]):
			continue
		if _connected_without(id):
			best = id
	if best < 0:
		best = rooms.size() - 1
	liver_room = best
	var keep: Array = []
	var kept := false
	for l: Array in _links:
		var touches := int(l[0]) == best or int(l[1]) == best
		if not touches:
			keep.append(l)
			continue
		var other := int(l[1]) if int(l[0]) == best else int(l[0])
		if not kept and int(rooms[other]["dist"]) < int(rooms[best]["dist"]):
			keep.append(l)
			kept = true
	if not kept:                                       # (cannot happen, but never seal it completely)
		for l: Array in _links:
			if int(l[0]) == best or int(l[1]) == best:
				keep.append(l)
				break
	_links = keep
	_distances()


func _connected_without(skip: int) -> bool:
	var seen := {0: true}
	var q: Array[int] = [0]
	while not q.is_empty():
		var cur: int = q.pop_front()
		for l: Array in _links:
			var o := -1
			if int(l[0]) == cur:
				o = int(l[1])
			elif int(l[1]) == cur:
				o = int(l[0])
			if o >= 0 and o != skip and not seen.has(o):
				seen[o] = true
				q.append(o)
	return seen.size() == rooms.size() - 1


func _assign_kinds(m: Dictionary, finale: bool) -> void:
	var maxd := 1
	for r in rooms:
		maxd = maxi(maxd, int(r["dist"]))
	for r in rooms:
		var f := float(r["dist"]) / float(maxd)
		r["access"] = 0 if f < 0.34 else (1 if f < 0.6 else (2 if f < 0.85 else 3))
	rooms[0]["kind"] = "DECONTAMINATION"
	rooms[0]["access"] = 0
	if liver_room >= 0:
		rooms[liver_room]["kind"] = "LIVER CONTROL"
		rooms[liver_room]["access"] = 3
	# The rooms the opportunities need (one each), nearest to their own access level
	var need: Array[String] = []
	for t: Dictionary in m.get("targets", []):
		var k := String(OPP_ROOM.get(String(t.get("opp", "")), ""))
		if k != "" and not need.has(k):
			need.append(k)
	if finale:
		for k in ["LOUNGE", "STORAGE", "SECURITY", "COMMAND"]:
			if not need.has(k):
				need.append(k)
	for k in need:
		var want := int(KIND_ACCESS[k])
		var best := -1
		for r in rooms:
			if String(r["kind"]) != "":
				continue
			if best < 0 or absi(int(r["access"]) - want) < absi(int(rooms[best]["access"]) - want):
				best = int(r["id"])
		if best >= 0:
			rooms[best]["kind"] = k
			rooms[best]["access"] = want
	for r in rooms:
		if String(r["kind"]) == "":
			var pool: Array = KINDS_BY_ACCESS[int(r["access"])]
			r["kind"] = String(pool[rng.randi() % pool.size()])


func _add_door(a: int, b: int) -> void:
	var ca: Vector2i = rooms[a]["cell"]
	var cb: Vector2i = rooms[b]["cell"]
	var pos := Vector3.ZERO
	var vertical := ca.y == cb.y                        # Side by side in x: the wall between runs along z
	if vertical:
		var x := float(maxi(ca.x, cb.x)) * RW
		pos = Vector3(x, 0, float(ca.y) * RD + RD * 0.5 + rng.randf_range(-2.4, 2.4))
	else:
		var z := float(maxi(ca.y, cb.y)) * RD
		pos = Vector3(float(ca.x) * RW + RW * 0.5 + rng.randf_range(-3.0, 3.0), 0, z)
	var lk := liver_room >= 0 and (a == liver_room or b == liver_room)
	var idx := doors.size()
	doors.append({"a": a, "b": b, "pos": pos, "vertical": vertical, "locked": lk})
	(adj[a] as Array).append([b, idx])
	(adj[b] as Array).append([a, idx])


func _door_on(cell_a: Vector2i, cell_b: Vector2i) -> int:
	for i in doors.size():
		var ca: Vector2i = rooms[int(doors[i]["a"])]["cell"]
		var cb: Vector2i = rooms[int(doors[i]["b"])]["cell"]
		if (ca == cell_a and cb == cell_b) or (ca == cell_b and cb == cell_a):
			return i
	return -1


func _build_walls() -> void:
	for cz in gh + 1:
		for cx in gw + 1:
			# West wall of cell (cx, cz): x = cx * RW, from z = cz * RD (also the far east outer wall)
			if cz < gh:
				var d := _door_on(Vector2i(cx - 1, cz), Vector2i(cx, cz)) if cx > 0 and cx < gw else -1
				_wall_line(true, float(cx) * RW, float(cz) * RD, RD, d)
			# North wall of cell (cx, cz): z = cz * RD (also the far south outer wall)
			if cx < gw:
				var d2 := _door_on(Vector2i(cx, cz - 1), Vector2i(cx, cz)) if cz > 0 and cz < gh else -1
				_wall_line(false, float(cz) * RD, float(cx) * RW, RW, d2)


## One wall line, split around a doorway (a locked one gets its own closed rect).
func _wall_line(vertical: bool, fixed: float, from: float, length: float, door: int) -> void:
	var segs: Array = []
	if door < 0:
		segs.append([from, from + length])
	else:
		var dp: Vector3 = doors[door]["pos"]
		var c := dp.z if vertical else dp.x
		segs.append([from, c - DOOR_W * 0.5])
		segs.append([c + DOOR_W * 0.5, from + length])
		if bool(doors[door]["locked"]):
			locked[door] = _rect(vertical, fixed, c - DOOR_W * 0.5, c + DOOR_W * 0.5)
	for s: Array in segs:
		if float(s[1]) - float(s[0]) > 0.01:
			walls.append(_rect(vertical, fixed, float(s[0]), float(s[1])))


func _rect(vertical: bool, fixed: float, a: float, b: float) -> Rect2:
	if vertical:
		return Rect2(fixed - WALL_T * 0.5, a, WALL_T, b - a)
	return Rect2(a, fixed - WALL_T * 0.5, b - a, WALL_T)


# ============================================================
# QUERIES (logic in x/z)
# ============================================================
func room_at(p: Vector3) -> int:
	var cx := clampi(int(floor(p.x / RW)), 0, gw - 1)
	var cz := clampi(int(floor(p.z / RD)), 0, gh - 1)
	return cz * gw + cx


func access_at(p: Vector3) -> int:
	return int(rooms[room_at(p)]["access"])


## True when a wall (or a closed keycard door) is between a and b.
func blocked(a: Vector3, b: Vector3) -> bool:
	var p := Vector2(a.x, a.z)
	var q := Vector2(b.x, b.z)
	for w in walls:
		if seg_hits(p, q, w):
			return true
	for k: int in locked:
		if seg_hits(p, q, locked[k]):
			return true
	return false


static func seg_hits(p: Vector2, q: Vector2, r: Rect2) -> bool:
	var d := q - p
	var t0 := 0.0
	var t1 := 1.0
	for ax in 2:
		var pa := p.x if ax == 0 else p.y
		var da := d.x if ax == 0 else d.y
		var lo := r.position.x if ax == 0 else r.position.y
		var hi := lo + (r.size.x if ax == 0 else r.size.y)
		if absf(da) < 0.00001:
			if pa < lo or pa > hi:
				return false
		else:
			var ta := (lo - pa) / da
			var tb := (hi - pa) / da
			if ta > tb:
				var tmp := ta
				ta = tb
				tb = tmp
			t0 = maxf(t0, ta)
			t1 = minf(t1, tb)
			if t0 > t1:
				return false
	return true


## Pushes a circle (x/z) out of walls, closed doors and furniture.
func push_out(p: Vector3, radius: float, with_solids: bool = true) -> Vector3:
	var v := Vector2(p.x, p.z)
	var all: Array[Rect2] = walls.duplicate()
	for k: int in locked:
		all.append(locked[k])
	if with_solids:
		all.append_array(solids)
	for it in 2:
		for r in all:
			if not r.grow(radius).has_point(v):
				continue
			var q := Vector2(clampf(v.x, r.position.x, r.end.x), clampf(v.y, r.position.y, r.end.y))
			var d := v - q
			if d.length() > 0.0001:
				if d.length() < radius:
					v = q + d.normalized() * radius
			else:                                          # Centre inside: out along the shortest side
				var dl := v.x - r.position.x
				var dr := r.end.x - v.x
				var du := v.y - r.position.y
				var dd := r.end.y - v.y
				var mn := minf(minf(dl, dr), minf(du, dd))
				if mn == dl:
					v.x = r.position.x - radius
				elif mn == dr:
					v.x = r.end.x + radius
				elif mn == du:
					v.y = r.position.y - radius
				else:
					v.y = r.end.y + radius
	v.x = clampf(v.x, 0.3, float(gw) * RW - 0.3)
	v.y = clampf(v.y, 0.3, float(gh) * RD - 0.3)
	return Vector3(v.x, p.y, v.y)


## The doorways to walk through from room a to room b (BFS). Locked doors only with `through_locked`.
func route(a: int, b: int, through_locked: bool = false) -> Array[Vector3]:
	var out: Array[Vector3] = []
	if a == b:
		return out
	var prev := {a: [-1, -1]}
	var q: Array[int] = [a]
	while not q.is_empty():
		var cur: int = q.pop_front()
		if cur == b:
			break
		for e: Array in adj[cur]:
			var o := int(e[0])
			if prev.has(o):
				continue
			if not through_locked and locked.has(int(e[1])):
				continue
			prev[o] = [cur, int(e[1])]
			q.append(o)
	if not prev.has(b):
		return out
	var at := b
	while at != a:
		var pr: Array = prev[at]
		out.push_front(doors[int(pr[1])]["pos"])
		at = int(pr[0])
	return out


## A random free point in a room (for stations / searches).
func point_in(room: int, margin: float = 1.6) -> Vector3:
	var r: Rect2 = rooms[room]["rect"]
	for i in 12:
		var p := Vector3(rng.randf_range(r.position.x + margin, r.end.x - margin), 0, rng.randf_range(r.position.y + margin, r.end.y - margin))
		var ok := true
		for s in solids:
			if s.grow(0.6).has_point(Vector2(p.x, p.z)):
				ok = false
				break
		if ok:
			return p
	return Vector3(r.get_center().x, 0, r.get_center().y)


func rooms_with_access(lo: int, hi: int) -> Array[int]:
	var out: Array[int] = []
	for r in rooms:
		var a := int(r["access"])
		if a >= lo and a <= hi and int(r["id"]) != liver_room:
			out.append(int(r["id"]))
	return out


func rooms_of_kind(k: String) -> Array[int]:
	var out: Array[int] = []
	for r in rooms:
		if String(r["kind"]) == k:
			out.append(int(r["id"]))
	return out


func opp_of(kind: String) -> int:
	for i in opps.size():
		if String(opps[i]["kind"]) == kind:
			return i
	return -1


func unlock_door(i: int) -> void:
	locked.erase(i)
	doors[i]["locked"] = false
	var n: Node3D = doors[i].get("node")
	if n != null and is_instance_valid(n):
		n.queue_free()


# ============================================================
# BUILDING (the look)
# ============================================================
func _build_rooms(m: Dictionary, finale: bool) -> void:
	var w := float(gw) * RW
	var d := float(gh) * RD
	# The Storm under the floor: a black-violet void far below, the floor floats on it
	Three.box(root, Vector3(w + 6.0, 0.4, d + 6.0), Vector3(w * 0.5, -0.45, d * 0.5), Color(0.05, 0.04, 0.07), 0.0, 0.0)
	for r in rooms:
		var rect: Rect2 = r["rect"]
		var acc := int(r["access"])
		var fl := Three.box(root, Vector3(rect.size.x - 0.05, 0.1, rect.size.y - 0.05), Vector3(rect.get_center().x, -0.05, rect.get_center().y), FLOOR_COL[acc], 0.0, 0.0)
		fl.name = "Floor%d" % int(r["id"])
		# Floor tile lines
		for i in range(1, int(rect.size.x / 2.0)):
			Three.box(root, Vector3(0.03, 0.02, rect.size.y - 0.4), Vector3(rect.position.x + float(i) * 2.0, 0.005, rect.get_center().y), FLOOR_COL[acc].darkened(0.35), 0.0, 0.0)
		# The room's name, floating high (so you can read the building)
		var lb := Label3D.new()
		lb.text = String(r["kind"])
		lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lb.font_size = 64
		lb.pixel_size = 0.012
		lb.modulate = Color(ACCESS_COL[acc].r, ACCESS_COL[acc].g, ACCESS_COL[acc].b, 0.75)
		lb.outline_size = 10
		lb.position = Vector3(rect.get_center().x, 3.2, rect.get_center().y)
		lb.no_depth_test = true
		root.add_child(lb)
		var lamp := Three.light_point(root, Vector3(rect.get_center().x, 2.8, rect.get_center().y), ACCESS_COL[acc].lerp(Color.WHITE, 0.6), 1.3, 9.0)
		lamp.shadow_enabled = false
	for wr in walls:
		_wall_mesh(wr, Color(0, 0, 0, 0))
	for i: int in locked:
		var dn := _wall_mesh(locked[i], Color(1.0, 0.25, 0.2))
		doors[i]["node"] = dn
	for door in doors:
		if not bool(door["locked"]):
			var dp: Vector3 = door["pos"]
			var acc2 := maxi(int(rooms[int(door["a"])]["access"]), int(rooms[int(door["b"])]["access"]))
			Three.box(root, Vector3(0.5 if bool(door["vertical"]) else DOOR_W + 0.4, 0.08, DOOR_W + 0.4 if bool(door["vertical"]) else 0.5),
				Vector3(dp.x, 0.02, dp.z), ACCESS_COL[acc2], 1.5, 0.0)
	# Furniture, closets, spots per room
	for r in rooms:
		_furnish(r, m, finale)
	# The way out: the decontamination door in the entrance's west wall
	var ex := Three.box(root, Vector3(0.25, 2.0, 1.8), Vector3(0.12, 1.0, RD * 0.5), Color(0.25, 0.27, 0.3), 0.0, 0.03)
	ex.name = "ExitDoor"
	exit_light = Three.box(root, Vector3(0.3, 0.15, 1.9), Vector3(0.14, 2.1, RD * 0.5), Color(1.0, 0.3, 0.2), 3.0, 0.0)
	solids.append(Rect2(0.0, RD * 0.5 - 0.9, 0.3, 1.8))
	_place_items(m, finale)


func _wall_mesh(r: Rect2, glow_col: Color) -> MeshInstance3D:
	var c := r.get_center()
	var mi := Three.box(root, Vector3(r.size.x, WALL_H, r.size.y), Vector3(c.x, WALL_H * 0.5, c.y), WALL_COL if glow_col.a <= 0.0 else glow_col.darkened(0.6), 0.0, 0.025)
	# A thin glowing strip along the top (the Storm's light running through the walls)
	Three.box(mi, Vector3(r.size.x + 0.02, 0.06, r.size.y + 0.02), Vector3(0, WALL_H * 0.5 - 0.1, 0),
		Color(0.55, 0.35, 1.0) if glow_col.a <= 0.0 else glow_col, 2.5, 0.0)
	return mi


func _solid(size: Vector3, pos: Vector3, col: Color, glow: float = 0.0) -> MeshInstance3D:
	solids.append(Rect2(pos.x - size.x * 0.5, pos.z - size.z * 0.5, size.x, size.z))
	return Three.box(root, size, Vector3(pos.x, size.y * 0.5, pos.z), col, glow)


## A spot along a wall of the room, away from the doorways: [position against the wall, inward dir].
func _wall_spot(room: int, prefer: int = -1) -> Array:
	var rect: Rect2 = rooms[room]["rect"]
	var cands: Array = []
	for side in 4:
		for k in 3:
			var f := 0.2 + 0.3 * float(k) + rng.randf_range(-0.06, 0.06)
			var p := Vector3.ZERO
			var inward := Vector3.ZERO
			match side:
				0:
					p = Vector3(rect.position.x + rect.size.x * f, 0, rect.position.y + 0.55)
					inward = Vector3(0, 0, 1)
				1:
					p = Vector3(rect.position.x + rect.size.x * f, 0, rect.end.y - 0.55)
					inward = Vector3(0, 0, -1)
				2:
					p = Vector3(rect.position.x + 0.55, 0, rect.position.y + rect.size.y * f)
					inward = Vector3(1, 0, 0)
				_:
					p = Vector3(rect.end.x - 0.55, 0, rect.position.y + rect.size.y * f)
					inward = Vector3(-1, 0, 0)
			var ok := true
			for door in doors:
				if (door["pos"] as Vector3).distance_to(p) < 2.6:
					ok = false
			if room == 0 and p.distance_to(exit_pos) < 3.0:
				ok = false
			for s in solids:
				if s.grow(0.7).has_point(Vector2(p.x, p.z)):
					ok = false
			if ok:
				cands.append([p, inward, side])
	if cands.is_empty():
		var c := rect.get_center()
		return [Vector3(c.x + 2.0, 0, c.y + 2.0), Vector3(0, 0, -1)]
	if prefer >= 0:
		for cd: Array in cands:
			if int(cd[2]) == prefer:
				return cd
	return cands[rng.randi() % cands.size()]


func _closet(room: int, kind: String = "closet") -> int:
	var sp := _wall_spot(room)
	var p: Vector3 = sp[0]
	var inward: Vector3 = sp[1]
	var col := Color(0.30, 0.32, 0.36) if kind == "closet" else Color(0.35, 0.26, 0.16)
	if kind == "grate":
		Three.box(root, Vector3(1.2, 0.05, 1.2), p + inward * 0.4 + Vector3(0, 0.02, 0), Color(0.15, 0.25, 0.12), 0.6, 0.02)
		for i in 4:
			Three.box(root, Vector3(1.1, 0.06, 0.05), p + inward * 0.4 + Vector3(0, 0.05, -0.45 + 0.3 * float(i)), Color(0.05, 0.06, 0.05), 0.0, 0.0)
	else:
		var sz := Vector3(1.1, 2.0, 0.7) if kind == "closet" else Vector3(1.0, 1.0, 1.0)
		if absf(inward.x) > 0.5:
			sz = Vector3(sz.z, sz.y, sz.x)
		var mi := _solid(sz, p, col)
		if kind == "closet":
			Three.box(mi, Vector3(0.06, 0.3, 0.06), inward * (maxf(sz.x, sz.z) * 0.5 * 0.0 + 0.36) + Vector3(0, 0.1, 0), Color(0.8, 0.8, 0.85), 0.5, 0.0)
	hides.append({"pos": p + inward * 0.95, "room": room, "kind": kind, "cap": 2 if kind == "crate" else 1, "bodies": 0,
		"player": kind != "crate", "who": ""})
	return hides.size() - 1


func _blend(room: int, label: String, access: int, pos: Vector3, face: Vector3) -> void:
	blends.append({"pos": pos, "room": room, "access": access, "label": label, "face": face})


@warning_ignore("unused_parameter")
func _furnish(r: Dictionary, m: Dictionary, finale: bool) -> void:
	var id := int(r["id"])
	var rect: Rect2 = r["rect"]
	var c := Vector3(rect.get_center().x, 0, rect.get_center().y)
	var kind := String(r["kind"])
	match kind:
		"DECONTAMINATION":
			for i in 2:                                                             # Shower arches
				var ax := c + Vector3(-1.5 + 3.0 * float(i), 0, -2.6)
				Three.box(root, Vector3(0.2, 2.4, 0.2), ax + Vector3(-0.9, 1.2, 0), Color(0.6, 0.65, 0.7))
				Three.box(root, Vector3(0.2, 2.4, 0.2), ax + Vector3(0.9, 1.2, 0), Color(0.6, 0.65, 0.7))
				Three.box(root, Vector3(2.0, 0.2, 0.3), ax + Vector3(0, 2.4, 0), Color(0.6, 0.65, 0.7))
				Three.box(root, Vector3(1.6, 0.05, 0.2), ax + Vector3(0, 2.28, 0), Color(0.4, 1.0, 0.5), 3.0, 0.0)
		"LOUNGE":
			var sp := _wall_spot(id)
			var p: Vector3 = sp[0]
			var inward: Vector3 = sp[1]
			var along := Vector3(inward.z, 0, -inward.x)
			var bar := _solid(Vector3(3.2, 1.1, 0.7) if absf(inward.z) > 0.5 else Vector3(0.7, 1.1, 3.2), p + inward * 0.6, Color(0.35, 0.16, 0.12))
			for i in 4:
				Three.cyl(bar, 0.06, 0.3, Vector3(0, 0.7, 0) + along * (-1.2 + 0.8 * float(i)), Color(0.4, 0.9, 0.6).lerp(Color(0.9, 0.4, 0.8), float(i) / 3.0), 1.0, 0.0, 8)
			var drink := p + inward * 1.6
			opps.append({"kind": "drink", "room": id, "pos": drink, "use_pos": drink + along * 1.4, "label": "POISON THE DRINK",
				"needs": "vial", "armed": false, "done": false})
			Three.cyl(root, 0.08, 0.2, p + inward * 0.6 + along * 0.4 + Vector3(0, 1.2, 0), Color(0.95, 0.75, 0.2), 1.5, 0.0, 8)
			_blend(id, "ORDER A DRINK", 0, drink - along * 1.4, -inward)
			for i in 3:
				var tp := point_in(id, 2.2)
				_solid(Vector3(0.9, 0.75, 0.9), tp, Color(0.25, 0.2, 0.25))
		"STORAGE", "ARMOURY":
			for i in 3:
				var cp := point_in(id, 1.8)
				_solid(Vector3(1.2, 1.0, 1.2), cp, Color(0.38, 0.28, 0.17))
			_closet(id, "crate")
			if kind == "STORAGE":
				var lp := c + Vector3(rng.randf_range(-1.5, 1.5), 0, rng.randf_range(-1.0, 1.0))
				# The hoist: a beam overhead with a heavy crate on a chain - the CRATE opportunity
				Three.box(root, Vector3(0.2, 0.2, RD - 0.6), Vector3(lp.x, 2.7, rect.get_center().y), Color(0.35, 0.36, 0.4))
				var crate := Three.box(root, Vector3(1.3, 1.1, 1.3), Vector3(lp.x, 2.0, lp.z), Color(0.45, 0.32, 0.18))
				Three.box(root, Vector3(0.05, 0.6, 0.05), Vector3(lp.x, 2.8, lp.z), Color(0.2, 0.2, 0.2), 0.0, 0.0)
				Three.box(root, Vector3(1.5, 0.03, 1.5), Vector3(lp.x, 0.01, lp.z), Color(1.0, 0.8, 0.1), 0.8, 0.0)
				var sp2 := _wall_spot(id)
				var lever: Vector3 = sp2[0]
				Three.box(root, Vector3(0.3, 1.2, 0.3), lever + Vector3(0, 0.6, 0), Color(0.3, 0.3, 0.32))
				Three.box(root, Vector3(0.08, 0.5, 0.08), lever + Vector3(0, 1.4, 0), Color(1.0, 0.3, 0.2), 1.5, 0.0)
				opps.append({"kind": "crate", "room": id, "pos": lp, "use_pos": lever + (sp2[1] as Vector3) * 0.8, "label": "LOOSEN THE HOIST",
					"needs": "", "armed": false, "done": false, "drop": crate})
			else:
				for i in 2:
					var rp := _wall_spot(id)
					Three.box(root, Vector3(1.6, 1.8, 0.3) if absf((rp[1] as Vector3).z) > 0.5 else Vector3(0.3, 1.8, 1.6), (rp[0] as Vector3) + Vector3(0, 0.9, 0), Color(0.25, 0.22, 0.2))
		"WORKSHOP":
			for i in 2:
				var mp := point_in(id, 2.0)
				var mm := _solid(Vector3(1.6, 1.4, 1.0), mp, Color(0.3, 0.32, 0.3))
				Three.cyl(mm, 0.25, 0.1, Vector3(0, 0.75, 0), Color(1.0, 0.5, 0.1), 2.0, 0.0)
			var sp3 := _wall_spot(id)
			var vp: Vector3 = sp3[0]
			var vin: Vector3 = sp3[1]
			Three.box(root, Vector3(0.4, 2.0, 0.4), vp + Vector3(0, 1.0, 0), Color(0.3, 0.4, 0.35))
			var wheel := Three.ring(root, 0.12, 0.22, vp + vin * 0.3 + Vector3(0, 1.2, 0), Color(0.9, 0.2, 0.2), 0.8, 0.02)
			wheel.rotation.x = PI * 0.5 if absf(vin.z) > 0.5 else 0.0
			wheel.rotation.z = PI * 0.5 if absf(vin.x) > 0.5 else 0.0
			# The gauge where the target checks the pressure (the VENT opportunity)
			var gp := vp + vin * 1.3 + Vector3(vin.z, 0, -vin.x) * 1.6
			Three.box(root, Vector3(0.35, 1.3, 0.35), gp - vin * 0.6 + Vector3(0, 0.65, 0), Color(0.25, 0.3, 0.28))
			Three.cyl(root, 0.16, 0.05, gp - vin * 0.42 + Vector3(0, 1.2, 0), Color(0.4, 1.0, 0.5), 2.0, 0.0)
			opps.append({"kind": "vent", "room": id, "pos": gp, "use_pos": vp + vin * 0.9, "label": "OPEN THE STORM VALVE",
				"needs": "", "armed": false, "done": false})
		"OFFICE":
			for i in 2:
				var dp := point_in(id, 2.0)
				var desk := _solid(Vector3(1.6, 0.8, 0.8), dp, Color(0.3, 0.24, 0.2))
				Three.box(desk, Vector3(0.6, 0.4, 0.05), Vector3(0, 0.6, -0.2), Color(0.3, 0.9, 1.0), 1.5, 0.0)
				if i == 0:
					_blend(id, "WORK AT THE TERMINAL", 1, dp + Vector3(0, 0, 0.9), Vector3(0, 0, -1))
		"LOCKERS":
			for i in 2:
				_closet(id)
			Three.box(root, Vector3(2.0, 0.45, 0.5), c + Vector3(0, 0.22, 0), Color(0.4, 0.3, 0.2))
		"SECURITY":
			var sp4 := _wall_spot(id)
			var con: Vector3 = sp4[0]
			var cin: Vector3 = sp4[1]
			_solid(Vector3(2.2, 0.9, 0.7) if absf(cin.z) > 0.5 else Vector3(0.7, 0.9, 2.2), con + cin * 0.3, Color(0.2, 0.2, 0.24))
			for i in 3:
				Three.box(root, Vector3(0.6, 0.45, 0.05) if absf(cin.z) > 0.5 else Vector3(0.05, 0.45, 0.6),
					con + Vector3(cin.z, 0, -cin.x) * (-0.7 + 0.7 * float(i)) + Vector3(0, 1.5, 0), Color(0.5, 0.3, 1.0), 2.0, 0.0)
			_blend(id, "WATCH THE MONITORS", 2, con + cin * 1.2, -cin)
		"CELLS":
			for i in 5:
				Three.cyl(root, 0.04, 2.0, Vector3(rect.position.x + 1.0 + float(i) * 0.35, 1.0, rect.position.y + 2.6), Color(0.5, 0.5, 0.55), 0.0, 0.01, 6)
			Three.box(root, Vector3(1.9, 0.1, 0.1), Vector3(rect.position.x + 1.7, 2.0, rect.position.y + 2.6), Color(0.5, 0.5, 0.55))
		"COMMAND", "OFFICER SUITE":
			var tb := _solid(Vector3(3.0, 0.8, 1.6), c, Color(0.32, 0.22, 0.12))
			Three.box(tb, Vector3(2.6, 0.02, 1.2), Vector3(0, 0.41, 0), Color(0.3, 0.6, 0.9), 1.2, 0.0)
			_blend(id, "STUDY THE MAP", 3, c + Vector3(0, 0, 1.4), Vector3(0, 0, -1))
		"LIVER CONTROL":
			_build_liver(id)
		"CANTEEN", "HALL", "LOBBY", "MARKET":
			for i in (3 if kind != "MARKET" else 4):
				var tp2 := point_in(id, 2.0)
				if kind == "MARKET":                                                   # Stalls of stolen things
					var st := _solid(Vector3(1.6, 0.9, 0.9), tp2, Color(0.35, 0.25, 0.18))
					Three.box(st, Vector3(1.7, 0.08, 1.0), Vector3(0, 1.0, 0), Color(0.6, 0.1, 0.4))
					Three.ball(st, 0.15, Vector3(-0.4, 0.55, 0), Color(0.95, 0.8, 0.3), 1.0, 0.0)
					Three.box(st, Vector3(0.3, 0.2, 0.3), Vector3(0.3, 0.55, 0), Color(0.5, 0.6, 0.7))
				else:
					_solid(Vector3(1.4, 0.75, 0.8), tp2, Color(0.28, 0.24, 0.22))
	# Every room: one closet to hide in (not the liver room: it has its own lockers)
	if kind != "LIVER CONTROL":
		_closet(id)
	# Stations: where people go and stand
	var st_list: Array[Vector3] = []
	for i in 4:
		st_list.append(point_in(id, 1.7))
	r["stations"] = st_list


## THE LIVER: a huge organ in a glass tank, half covered by the Storm's black substance.
## Three key slots on a console: IMMEDIATE SHUTDOWN.
func _build_liver(id: int) -> void:
	var rect: Rect2 = rooms[id]["rect"]
	var c := Vector3(rect.get_center().x, 0, rect.get_center().y)
	_solid(Vector3(4.4, 0.4, 3.4), c + Vector3(0, 0, -1.2), Color(0.2, 0.22, 0.25))
	var tank := Three.box(root, Vector3(4.2, 2.4, 3.2), c + Vector3(0, 1.6, -1.2), Color(0.5, 0.8, 0.9, 1.0), 0.2, 0.02)
	var tm := tank.material_override as StandardMaterial3D
	tm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tm.albedo_color = Color(0.55, 0.85, 0.95, 0.18)
	liver_node = Node3D.new()
	liver_node.position = c + Vector3(0, 1.45, -1.2)
	root.add_child(liver_node)
	var flesh := Color(0.50, 0.13, 0.11)
	var a := Three.ball(liver_node, 0.95, Vector3(-0.55, 0.05, 0), flesh, 0.2)
	a.scale = Vector3(1.25, 0.75, 0.9)
	var b := Three.ball(liver_node, 0.7, Vector3(0.75, -0.05, 0.1), flesh.darkened(0.1), 0.2)
	b.scale = Vector3(1.1, 0.7, 0.85)
	for i in 7:                                                            # The Storm's black substance on it
		var p := Vector3(rng.randf_range(-1.2, 1.2), rng.randf_range(-0.2, 0.45), rng.randf_range(-0.5, 0.6))
		Three.ball(liver_node, rng.randf_range(0.2, 0.42), p, Color(0.05, 0.04, 0.07), 0.0, 0.0)
	for i in 3:                                                            # Tubes up into the ceiling
		Three.cyl(root, 0.08, 1.2, c + Vector3(-1.0 + float(i), 2.6, -1.2), Color(0.3, 0.1, 0.12))
	# The console with the three key slots
	var con := _solid(Vector3(2.6, 1.0, 0.7), c + Vector3(0, 0, 2.4), Color(0.18, 0.18, 0.22))
	var lb := Label3D.new()
	lb.text = "IMMEDIATE SHUTDOWN"
	lb.font_size = 40
	lb.pixel_size = 0.008
	lb.modulate = Color(1.0, 0.3, 0.25)
	lb.position = Vector3(0, 0.75, -0.36)
	lb.rotation.y = PI
	con.add_child(lb)
	for i in 3:
		var sp := c + Vector3(-0.8 + 0.8 * float(i), 1.02, 2.4)
		Three.box(root, Vector3(0.18, 0.06, 0.1), sp, Color(1.0, 0.85, 0.3), 1.5, 0.0)
		key_slots.append(sp)
	for i in 2:                                                            # Two lockers (hiding inside the room)
		var lp := Vector3(rect.position.x + 0.55, 0, rect.position.y + 2.0 + float(i) * 6.0)
		_solid(Vector3(0.7, 2.0, 1.1), lp, Color(0.3, 0.32, 0.36))
		hides.append({"pos": lp + Vector3(0.95, 0, 0), "room": id, "kind": "closet", "cap": 1, "bodies": 0, "player": true, "who": ""})
		var lp2 := Vector3(rect.end.x - 0.55, 0, rect.position.y + 2.0 + float(i) * 6.0)
		_solid(Vector3(0.7, 2.0, 1.1), lp2, Color(0.3, 0.32, 0.36))
		hides.append({"pos": lp2 - Vector3(0.95, 0, 0), "room": id, "kind": "closet", "cap": 1, "bodies": 0, "player": true, "who": ""})
	_blend(id, "MONITOR THE LIVER", 3, c + Vector3(1.8, 0, 1.4), Vector3(0, 0, -1))


@warning_ignore("unused_parameter")
func _place_items(m: Dictionary, finale: bool) -> void:
	# A lethal vial lying around in a staff room (so the drink can be poisoned without bringing one)
	var staff := rooms_with_access(1, 2)
	if staff.is_empty():
		staff = rooms_with_access(0, 3)
	if opp_of("drink") >= 0:
		_item("vial", point_in(staff[rng.randi() % staff.size()], 2.0))
	for i in 2:
		var any := rooms_with_access(0, 1)
		_item("coins", point_in(any[rng.randi() % any.size()], 2.0))
	if finale:
		# The 3 LIVER KEYS, in three different secure / command rooms (or wherever there is room)
		var deep := rooms_with_access(2, 3)
		var mid := rooms_with_access(1, 3)
		var used: Array[int] = []
		for i in 3:
			var pool := deep if deep.size() > used.size() else mid
			var pick := -1
			for tries in 20:
				var cand := pool[rng.randi() % pool.size()]
				if not used.has(cand):
					pick = cand
					break
			if pick < 0:
				pick = pool[rng.randi() % pool.size()]
			used.append(pick)
			_item("liver_key", point_in(pick, 2.0))
		# The three start in three sewer grates in three public rooms
		var pub := rooms_with_access(0, 1)
		pub.erase(0)
		if pub.size() < 2:
			pub = rooms_with_access(0, 3)
		var starts: Array[int] = [0]
		for i in 2:
			starts.append(pub[(i * 2 + rng.randi() % 2) % pub.size()])
		for rid in starts:
			sewer_spots.append(_closet(rid, "grate"))


func _item(kind: String, p: Vector3) -> void:
	var n := Node3D.new()
	n.position = p
	root.add_child(n)
	Three.box(n, Vector3(0.5, 0.6, 0.5), Vector3(0, 0.3, 0), Color(0.22, 0.2, 0.24))
	match kind:
		"vial":
			Three.cyl(n, 0.07, 0.25, Vector3(0, 0.75, 0), Color(0.4, 1.0, 0.3), 2.0, 0.02, 8)
		"coins":
			for i in 3:
				Three.cyl(n, 0.08, 0.03, Vector3(-0.1 + 0.1 * float(i), 0.62 + 0.03 * float(i), 0), Color(1.0, 0.85, 0.3), 1.5, 0.01, 10)
		"liver_key":
			Three.box(n, Vector3(0.08, 0.35, 0.08), Vector3(0, 0.8, 0), Color(1.0, 0.85, 0.3), 2.5, 0.02)
			Three.ring(n, 0.06, 0.11, Vector3(0, 1.0, 0), Color(1.0, 0.85, 0.3), 2.5, 0.02)
			var l := Three.light_point(n, Vector3(0, 1.2, 0), Color(1.0, 0.85, 0.4), 1.0, 3.0)
			l.shadow_enabled = false
	items.append({"kind": kind, "pos": p, "node": n, "taken": false})
