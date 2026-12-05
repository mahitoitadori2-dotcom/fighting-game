class_name SewerWorld
extends StealthWorld
## THE MECHANISTS, levels 168-169: the sewers under the Storm's prison (the Nightmare Lord's rescue).
## The same room grid as the stealth levels (StealthWorld), but built as SEWERS: brick tunnels, a green
## water channel through every chamber, pipes, junk - and the danger: NITROGLYCERIN (yellow puddles and
## barrels) next to FIRE (flares, burning drums). Step in nitro = soaked for a while; soaked + fire = BOOM.
##   mode "gather": the parts lie around (putty, detonators, timers, casings) + the WORKBENCH (start room)
##   mode "plant":  3 support PILLARS under the prison get a charge each, then out through the outflow grate

const PARTS := ["putty", "detonator", "timer", "casing"]
const PART_NAMES := {"putty": "PUTTY BLOCK", "detonator": "DETONATOR", "timer": "TIMER", "casing": "CASING"}
const PART_COLS := {"putty": Color(0.85, 0.82, 0.7), "detonator": Color(0.9, 0.2, 0.15), "timer": Color(0.3, 0.9, 1.0), "casing": Color(0.45, 0.47, 0.5)}

var mode := "gather"
var nitro: Array[Dictionary] = []          # {pos, r}
var fires: Array[Dictionary] = []          # {pos, r}
var bench := Vector3.ZERO
var pillars: Array[Dictionary] = []        # {pos, done, node}


func _assign_kinds(_m: Dictionary, _finale: bool) -> void:
	var names := ["JUNCTION", "CISTERN", "OVERFLOW", "OLD TUNNEL", "PUMP ROOM", "DRAIN"]
	for r in rooms:
		r["access"] = 0
		r["kind"] = String(names[rng.randi() % names.size()])
	rooms[0]["kind"] = "THE HIDEOUT"


func _build_rooms(m: Dictionary, _finale: bool) -> void:
	mode = String(m.get("mode", "gather"))
	var w := float(gw) * RW
	var d := float(gh) * RD
	Three.box(root, Vector3(w + 6.0, 0.4, d + 6.0), Vector3(w * 0.5, -0.45, d * 0.5), Color(0.03, 0.04, 0.03), 0.0, 0.0)
	for r in rooms:
		var rect: Rect2 = r["rect"]
		var c := Vector3(rect.get_center().x, 0, rect.get_center().y)
		Three.box(root, Vector3(rect.size.x - 0.05, 0.1, rect.size.y - 0.05), c + Vector3(0, -0.05, 0), Color(0.16, 0.17, 0.14), 0.0, 0.0)
		# The green water channel through the middle (just water: you can walk through it)
		Three.box(root, Vector3(rect.size.x - 0.4, 0.02, 1.3), c + Vector3(0, 0.005, 0), Color(0.12, 0.30, 0.12), 0.6, 0.0)
		for i in 3:                                                                   # Pipes along the walls
			var py := 1.2 + 0.35 * float(i)
			var pipe := Three.cyl(root, 0.12, rect.size.x - 0.8, Vector3(c.x, py, rect.position.y + 0.35), Color(0.30, 0.26, 0.20), 0.0, 0.02, 8)
			pipe.rotation.z = PI * 0.5
		var lb := Label3D.new()
		lb.text = String(r["kind"])
		lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lb.font_size = 56
		lb.pixel_size = 0.012
		lb.modulate = Color(0.6, 1.0, 0.55, 0.7)
		lb.outline_size = 10
		lb.no_depth_test = true
		lb.position = c + Vector3(0, 3.1, 0)
		root.add_child(lb)
		var lamp := Three.light_point(root, c + Vector3(0, 2.6, 0), Color(0.6, 1.0, 0.6), 1.1, 9.0)
		lamp.shadow_enabled = false
		for i in 2:                                                                   # Junk
			var jp := point_in(int(r["id"]), 1.8)
			_solid(Vector3(0.9, 0.8, 0.9), jp, Color(0.28, 0.22, 0.16))
		var st: Array[Vector3] = []
		for i in 3:
			st.append(point_in(int(r["id"]), 1.6))
		r["stations"] = st
	for wr in walls:
		var cc := wr.get_center()
		var mi := Three.box(root, Vector3(wr.size.x, WALL_H, wr.size.y), Vector3(cc.x, WALL_H * 0.5, cc.y), Color(0.30, 0.20, 0.15), 0.0, 0.025)
		Three.box(mi, Vector3(wr.size.x + 0.02, 0.06, wr.size.y + 0.02), Vector3(0, -WALL_H * 0.5 + 0.12, 0), Color(0.35, 0.85, 0.3), 1.5, 0.0)
	# The start: the hideout (room 0) - the workbench
	var r0: Rect2 = rooms[0]["rect"]
	bench = Vector3(r0.position.x + 2.4, 0, r0.position.y + 2.0)
	var b := _solid(Vector3(2.0, 0.9, 1.0), bench, Color(0.40, 0.28, 0.16))
	Three.box(b, Vector3(1.8, 0.04, 0.8), Vector3(0, 0.47, 0), Color(0.55, 0.45, 0.3), 0.0, 0.0)
	var bl := Three.light_point(root, bench + Vector3(0, 2.0, 0), Color(1.0, 0.85, 0.55), 1.5, 5.0)
	bl.shadow_enabled = false
	start_pos = Vector3(r0.position.x + 5.5, 0, r0.position.y + 5.0)
	exit_pos = Vector3(r0.position.x + 1.0, 0, r0.get_center().y + 2.5)
	Three.box(root, Vector3(1.4, 0.05, 1.4), exit_pos + Vector3(0, 0.02, 0), Color(0.15, 0.25, 0.12), 0.8, 0.02)
	_hazards()
	if mode == "gather":
		for part: String in PARTS:
			for i in 3:
				var rid := 1 + rng.randi() % (rooms.size() - 1)
				_part(part, point_in(rid, 1.8))
	else:
		var far := rooms_with_access(0, 3)
		far.erase(0)
		far.sort_custom(func(a: int, b2: int) -> bool: return int(rooms[a]["dist"]) > int(rooms[b2]["dist"]))
		for i in 3:
			var rid2: int = far[i % far.size()]
			var pr: Rect2 = rooms[rid2]["rect"]
			var pp := Vector3(pr.get_center().x + rng.randf_range(-2.5, 2.5), 0, pr.get_center().y + (2.2 if i % 2 == 0 else -2.2))
			var pn := _solid(Vector3(1.1, WALL_H + 0.6, 1.1), pp, Color(0.32, 0.31, 0.30))
			var x1 := Three.box(pn, Vector3(1.15, 0.12, 0.05), Vector3(0, 0, 0.56), Color(1.0, 0.2, 0.15), 2.5, 0.0)   # A red X: here
			x1.rotation.z = 0.8
			var x2 := Three.box(pn, Vector3(1.15, 0.12, 0.05), Vector3(0, 0, 0.56), Color(1.0, 0.2, 0.15), 2.5, 0.0)
			x2.rotation.z = -0.8
			pillars.append({"pos": pp + Vector3(0, 0, 1.0), "done": false, "node": pn})


## Nitroglycerin puddles + barrels, and fires (flares, burning drums) - never on the start room's path.
func _hazards() -> void:
	for r in rooms:
		var id := int(r["id"])
		if id == 0:
			continue
		var n := 1 + rng.randi() % 2
		for i in n:
			var np := point_in(id, 2.0)
			nitro.append({"pos": np, "r": 1.15})
			var pud := Three.plane(root, Vector2(2.3, 2.3), np + Vector3(0, 0.03, 0), Color(0.95, 0.85, 0.2), 0.8)
			var pm := pud.material_override as StandardMaterial3D
			pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			pm.albedo_color = Color(0.95, 0.85, 0.2, 0.55)
			var barrel := Three.cyl(root, 0.32, 0.9, np + Vector3(0.9, 0.45, 0.4), Color(0.85, 0.72, 0.1), 0.3, 0.02, 12)
			Three.box(barrel, Vector3(0.66, 0.08, 0.66), Vector3(0, 0.1, 0), Color(0.1, 0.1, 0.1), 0.0, 0.0)
			solids.append(Rect2(np.x + 0.58, np.z + 0.08, 0.64, 0.64))
		if rng.randf() < 0.75:
			var fp := point_in(id, 1.8)
			var near_nitro := false
			for nn in nitro:
				if (nn["pos"] as Vector3).distance_to(fp) < 2.2:
					near_nitro = true
			if near_nitro:
				continue
			fires.append({"pos": fp, "r": 0.95})
			var drum := Three.cyl(root, 0.34, 0.8, fp + Vector3(0, 0.4, 0), Color(0.25, 0.22, 0.2), 0.0, 0.02, 12)
			for k in 3:
				var fl := Three.cone(drum, 0.22, 0.7, Vector3(-0.12 + 0.12 * float(k), 0.65, 0), Color(1.0, 0.5 + 0.15 * float(k), 0.1), 4.0, 0.0, 6)
				fl.name = "Flame"
			var fll := Three.light_point(root, fp + Vector3(0, 1.4, 0), Color(1.0, 0.55, 0.2), 1.6, 5.0)
			fll.shadow_enabled = false
			solids.append(Rect2(fp.x - 0.36, fp.z - 0.36, 0.72, 0.72))


func _part(kind: String, p: Vector3) -> void:
	var n := Node3D.new()
	n.position = p
	root.add_child(n)
	Three.box(n, Vector3(0.5, 0.5, 0.5), Vector3(0, 0.25, 0), Color(0.22, 0.2, 0.18))
	var col: Color = PART_COLS[kind]
	match kind:
		"putty":
			Three.box(n, Vector3(0.36, 0.14, 0.24), Vector3(0, 0.6, 0), col, 0.3, 0.015)
		"detonator":
			Three.cyl(n, 0.05, 0.3, Vector3(0, 0.66, 0), Color(0.6, 0.6, 0.62), 0.0, 0.01, 8)
			Three.ball(n, 0.06, Vector3(0, 0.84, 0), col, 2.0, 0.0)
		"timer":
			Three.box(n, Vector3(0.3, 0.18, 0.1), Vector3(0, 0.62, 0), Color(0.15, 0.15, 0.17), 0.0, 0.015)
			Three.box(n, Vector3(0.22, 0.08, 0.02), Vector3(0, 0.64, 0.06), col, 2.5, 0.0)
		"casing":
			Three.box(n, Vector3(0.4, 0.2, 0.28), Vector3(0, 0.62, 0), col, 0.0, 0.015)
	items.append({"kind": kind, "pos": p, "node": n, "taken": false})
