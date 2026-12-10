class_name WebSoak
extends Node
## HIDDEN TEST MODE for the WEB build: open the game with ?soak=1 in the address and it plays
## through the whole game by itself (menus, Versus, Story levels, the open worlds, Boss Rush,
## music changes), lap after lap, logging memory to the browser console ("SOAK ..." lines).
## Used to measure phone memory in headless Chrome. Never active in a normal session.

var laps := 6


static func wanted() -> bool:
	if not OS.has_feature("web"):
		return false
	var q: Variant = JavaScriptBridge.eval("window.location.search", true)
	return q is String and (String(q).contains("soak=1") or String(q).contains("soak=perf") or String(q).contains("soak=mobile") or String(q).contains("soak=hunt") or String(q).contains("soak=madui") or String(q).contains("soak=netguest") or String(q).contains("soak=shots") or String(q).contains("soak=bakeshots") or String(q).contains("soak=looks") or String(q).contains("soak=truehunt") or String(q).contains("soak=phonenew") or String(q).contains("soak=phonebelly") or String(q).contains("soak=phoneall") or String(q).contains("soak=films") or String(q).contains("soak=backup") or String(q).contains("soak=music") or String(q).contains("soak=phonefree") or String(q).contains("soak=art") or String(q).contains("soak=maps"))


func _ready() -> void:
	Unlocks.ignore_locks = true                         # Soak: every map + character open
	process_mode = Node.PROCESS_MODE_ALWAYS
	if String(JavaScriptBridge.eval("window.location.search", true)).contains("nobake"):
		GraphicsSettings.bake_override = 0                  # &nobake: the old way (every shape its own draw call)
	_run.call_deferred()


func _w(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func _log(tag: String) -> void:
	await _w(0.5)
	var js: Variant = JavaScriptBridge.eval("(performance.memory ? performance.memory.usedJSHeapSize : 0)", true)
	print("SOAK %s | wasm_static_mb=%.1f js_heap_mb=%.1f objects=%d nodes=%d resources=%d" % [tag,
		OS.get_static_memory_usage() / 1048576.0, float(js if js != null else 0) / 1048576.0,
		Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)])


func _scene(path: String, secs: float, tag: String) -> void:
	get_tree().change_scene_to_file(path)
	await _w(secs)
	await _log(tag)


# ===== PERF MODE (?soak=perf): per-scene frame stats =====
var _rec := false
var _frames: Array[float] = []
var _proc := 0.0
var _phys := 0.0
var _draws := 0.0
var _prims := 0.0
var _last_us := 0
var _spikes: Array = []                 # [frame ms, proc ms, phys ms, draws] of slow frames


func _process(_d: float) -> void:
	if not _rec:
		return
	var now := Time.get_ticks_usec()
	if _last_us > 0:
		var ms := float(now - _last_us) / 1000.0
		_frames.append(ms)
		if ms > 50.0:
			_spikes.append([ms, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	_last_us = now
	_proc += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	_phys += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	_draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	_prims += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)


func _perf(path: String, secs: float, tag: String) -> void:
	# LOAD: time until the new screen's first frame + the worst frame while it settles (1.5 s)
	var t0 := Time.get_ticks_usec()
	get_tree().change_scene_to_file(path)
	await get_tree().scene_changed
	await get_tree().process_frame
	var load_ms := float(Time.get_ticks_usec() - t0) / 1000.0
	var worst := 0.0
	var tp := Time.get_ticks_usec()
	var t_end := tp + 1500000
	while Time.get_ticks_usec() < t_end:
		await get_tree().process_frame
		var now_us := Time.get_ticks_usec()
		worst = maxf(worst, float(now_us - tp) / 1000.0)
		tp = now_us
	print("PERF LOAD %-21s first frame %6.0f ms, worst settle frame %5.0f ms" % [tag, load_ms, worst])
	_frames.clear()
	_proc = 0.0
	_phys = 0.0
	_draws = 0.0
	_prims = 0.0
	_last_us = 0
	_spikes.clear()
	_rec = true
	await _w(secs)
	_rec = false
	_perf_report(tag)


func _perf_report(tag: String) -> void:
	var n := maxi(_frames.size(), 1)
	var sorted := _frames.duplicate()
	sorted.sort()
	var total := 0.0
	var over33 := 0
	var over50 := 0
	for f in _frames:
		total += f
		over33 += 1 if f > 33.4 else 0
		over50 += 1 if f > 50.0 else 0
	print("PERF %-26s fps=%5.1f p95=%5.1fms max=%6.1fms >33ms=%3d >50ms=%3d proc=%5.2fms phys=%5.2fms draws=%6.0f prims=%7.0f nodes=%5d" % [tag,
		1000.0 * float(n) / maxf(total, 1.0), sorted[int(n * 0.95)] if not sorted.is_empty() else 0.0, sorted[-1] if not sorted.is_empty() else 0.0,
		over33, over50, _proc / n, _phys / n, _draws / n, _prims / n, Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
	_spikes.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for sp in _spikes.slice(0, 3):
		print("PERF    spike %.0f ms: game code %.1f ms, physics %.1f ms, draws %d -> %s" % [sp[0], sp[1], sp[2], sp[3], "RENDER / browser" if sp[1] + sp[2] < sp[0] * 0.5 else "GAME CODE"])


## ?soak=perfth: THE TRUE HUNT only - disaster levels with ledges, and the Monstrosity at a full crowd.
## ?soak=perfsplit (/nolags 2026-11-26): WHERE do a Story level's draw calls come from? Hides one kind of
## thing at a time and prints the average draw calls / primitives without it.
## ?soak=perfmenu (2026-12-09): what costs the time on the MENUS (they sat at ~30 fps on phones).
## Per screen: which canvas items redraw how often, then each top-level piece hidden in turn.
func _run_perf_menu() -> void:
	await _w(3.0)
	for path: String in ["res://scenes/MainMenu.tscn", "res://scenes/CharacterSelect.tscn", "res://scenes/StoryMenu.tscn", "res://scenes/MapCatalogue.tscn"]:
		get_tree().change_scene_to_file(path)
		await _w(3.0)
		var sc := get_tree().current_scene
		var tag := path.get_file().get_basename()
		var cnt := {}
		var conns: Array = []
		for ci in get_tree().root.find_children("*", "CanvasItem", true, false):
			var key := String(sc.get_path_to(ci)).right(50) + " " + (String(ci.get_script().get_global_name()) if ci.get_script() != null else ci.get_class())
			var cb := func() -> void: cnt[key] = int(cnt.get(key, 0)) + 1
			ci.draw.connect(cb)
			conns.append([ci, cb])
		var f0 := Engine.get_process_frames()
		await _w(2.0)
		var frames := Engine.get_process_frames() - f0
		for c2: Array in conns:
			if is_instance_valid(c2[0]):
				(c2[0] as CanvasItem).draw.disconnect(c2[1])
		var keys := cnt.keys()
		keys.sort_custom(func(a: String, b: String) -> bool: return int(cnt[a]) > int(cnt[b]))
		print("PERF menu %s  %d frames; canvas items redrawn: %d" % [tag, frames, keys.size()])
		for k3: String in keys.slice(0, 12):
			print("PERF menu %s  redraw %3d x  %s" % [tag, cnt[k3], k3])
		var np := 0
		for nd in get_tree().root.find_children("*", "", true, false):
			if nd.is_processing():
				np += 1
		var base := await _time_avg(2.0)
		print("PERF menu %s  all  frame=%5.1fms proc=%5.2fms draws=%5.0f  (%d nodes processing)" % [tag, base.x, base.y, base.z, np])
		var parts: Array = []
		for ch in sc.get_children():
			if ch is CanvasLayer:
				parts.append(ch)
				for g in ch.get_children():
					if g is CanvasItem:
						parts.append(g)
			elif ch is CanvasItem:
				parts.append(ch)
		for n: Node in parts:
			if not is_instance_valid(n) or not bool(n.get("visible")):
				continue
			var pm := n.process_mode
			n.set("visible", false)
			n.process_mode = Node.PROCESS_MODE_DISABLED
			var a := await _time_avg(1.5)
			if is_instance_valid(n):
				n.set("visible", true)
				n.process_mode = pm
			await _w(0.3)
			print("PERF menu %s  -%-34s saves %5.1f ms frame, %5.1f ms code, %4.0f draws" % [tag, String(n.name).left(34), base.x - a.x, base.y - a.y, base.z - a.z])
	print("PERF done")


func _run_perf_split() -> void:
	await _w(3.0)
	StoryProgress.load_progress()
	StoryProgress.unlocked_level = 138
	StoryManager.autoplay = true
	for lv in [82, 116]:
		StoryProgress.current_level = lv
		StoryManager.boss_retry = 0
		get_tree().change_scene_to_file(StoryManager.ARENA_SCENE)
		await _w(1.0)
		await _wait_for(func() -> bool: return CombatManager.fight_active and not get_tree().paused, 30.0)
		await _w(4.6)                               # The first disaster strikes ~4 s in: catch its warning
		var sc := get_tree().current_scene
		var m := get_tree().get_first_node_in_group("story_manager") as StoryManager
		var sets := {
			"partner": func(n: Node) -> bool: return n is Fighter and not (n is BaseEnemy) and m != null and n != m.player,
			"player": func(n: Node) -> bool: return m != null and n == m.player,
			"enemies": func(n: Node) -> bool: return n is BaseEnemy,
			"ledges": func(n: Node) -> bool: return n is StoryPlatform,
			"disaster fx": func(n: Node) -> bool: return n is NatureDisaster,
			"strikes": func(n: Node) -> bool: return n is NatureDisaster.Strike,
			"ground": func(n: Node) -> bool: return n is ArenaGround,
			"backdrop": func(n: Node) -> bool: return n is HellBackground,
			"walls": func(n: Node) -> bool: return n is CaveWall,
			"hud layers": func(n: Node) -> bool: return n is CanvasLayer,
		}
		get_tree().paused = true                    # One frozen moment: every toggle sees the same scene
		var base := await _draw_avg(1.5)
		print("PERF split lv %d  all         draws=%6.0f prims=%7.0f" % [lv, base.x, base.y])
		for k: String in sets:
			var hidden: Array = []
			for n in sc.find_children("*", "", true, false):
				if (sets[k] as Callable).call(n) and n is CanvasItem and (n as CanvasItem).visible:
					(n as CanvasItem).visible = false
					hidden.append(n)
				elif (sets[k] as Callable).call(n) and n is CanvasLayer and (n as CanvasLayer).visible:
					(n as CanvasLayer).visible = false
					hidden.append(n)
			var a := await _draw_avg(1.5)
			for n in hidden:
				if is_instance_valid(n):
					n.set("visible", true)
			await get_tree().process_frame
			print("PERF split lv %d  -%-11s draws=%6.0f prims=%7.0f  (saves %4.0f draws, %d nodes hidden)" % [lv, k, a.x, a.y, base.x - a.x, hidden.size()])
		# The HUD layers: each drawn piece hidden alone
		for layer in sc.find_children("*", "CanvasLayer", true, false):
			for ch in (layer as Node).find_children("*", "CanvasItem", true, false):
				var hi := ch as CanvasItem
				if not hi.visible:
					continue
				hi.visible = false
				var a3 := await _draw_avg(0.3)
				hi.visible = true
				if base.x - a3.x >= 6.0:
					var sn: String = String(hi.get_script().get_global_name()) if hi.get_script() != null else ""
					print("PERF split lv %d  hud part %-46s saves %4.0f draws" % [lv, String(sc.get_path_to(hi)).right(46) + " " + hi.get_class() + " " + sn, base.x - a3.x])
		# Inside the HERO: what do its parts cost? (each child of the player, hidden alone)
		if m != null and m.player != null:
			for ch in m.player.find_children("*", "CanvasItem", true, false):
				var ci := ch as CanvasItem
				if not ci.visible:
					continue
				ci.visible = false
				var a2 := await _draw_avg(0.4)
				ci.visible = true
				if base.x - a2.x >= 4.0:
					print("PERF split lv %d  hero part %-40s saves %4.0f draws, %6.0f prims" % [lv, String(m.player.get_path_to(ci)) + " (" + ci.get_class() + ")", base.x - a2.x, base.y - a2.y])
		get_tree().paused = false
	StoryManager.autoplay = false
	print("SOAK DONE")


func _draw_avg(secs: float) -> Vector2:
	await get_tree().process_frame
	var d := 0.0
	var p := 0.0
	var n := 0
	var end := Time.get_ticks_msec() + int(secs * 1000.0)
	while Time.get_ticks_msec() < end:
		await get_tree().process_frame
		d += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		p += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		n += 1
	return Vector2(d, p) / float(maxi(n, 1))


## ?soak=perfbellysplit (2026-12-06): WHAT costs the time in the Belly levels 171 / 174? Hides AND stops one
## kind of thing at a time (the game keeps running) and prints frame time, game-code time, draw calls.
func _run_perf_belly_split() -> void:
	await _w(3.0)
	GraphicsSettings.set_level(GraphicsSettings.FAST, get_tree())
	StoryProgress.load_progress()
	StoryProgress.unlocked_level = 178
	StoryManager.autoplay = true
	for lv in [171, 174, 175]:
		StoryProgress.current_level = lv
		StoryManager.boss_retry = 0
		get_tree().change_scene_to_file(StoryManager.ARENA_SCENE)
		await _w(1.0)
		if lv == 174:
			await _wait_for(func() -> bool: return not get_tree().get_nodes_in_group("story_manager").is_empty() 				and get_tree().current_scene.find_children("*", "Node2D", true, false).any(func(n: Node) -> bool: return n is NightmareOffer.Actor), 60.0)
		else:
			await _wait_for(func() -> bool: return CombatManager.fight_active and not get_tree().paused, 30.0)
		await _w(1.0)
		var sc := get_tree().current_scene
		var m := get_tree().get_first_node_in_group("story_manager") as StoryManager
		var sets := {
			"player": func(n: Node) -> bool: return m != null and n == m.player,
			"player art": func(n: Node) -> bool: return m != null and m.player != null and n == m.player.visuals,
			"partner": func(n: Node) -> bool: return m != null and n == m.partner,
			"partner art": func(n: Node) -> bool: return m != null and m.partner != null and n == m.partner.visuals,
			"nl ally": func(n: Node) -> bool: return m != null and n == m.nl_ally,
			"nl ally art": func(n: Node) -> bool: return m != null and m.nl_ally != null and n == m.nl_ally.visuals,
			"actors": func(n: Node) -> bool: return n is NightmareOffer.Actor,
			"campfire": func(n: Node) -> bool: return n is BellyFire.Campfire,
			"ground": func(n: Node) -> bool: return n is ArenaGround,
			"backdrop": func(n: Node) -> bool: return n is HellBackground,
			"walls": func(n: Node) -> bool: return n is CaveWall,
			"hud layers": func(n: Node) -> bool: return n is CanvasLayer,
			"enemies": func(n: Node) -> bool: return n is BaseEnemy,
		}
		# Exact cost of drawing each fighter's art once (GDScript time, timed inside a _draw)
		var bench := Node2D.new()
		bench.position = Vector2(-99999, -99999)
		sc.add_child(bench)
		var who: Array = []
		for f in sc.find_children("*", "", true, false):
			if (f is Fighter and f.has_method("draw_model_on")) or f is NightmareOffer.Actor:
				who.append(f)
		var res := {}
		bench.draw.connect(func() -> void:
			for f in who:
				if not is_instance_valid(f):
					continue
				var t0 := Time.get_ticks_usec()
				for i in 10:
					if f is NightmareOffer.Actor:
						StoryDialogue.draw_portrait(bench, f.id, 0.0)
					else:
						f.draw_model_on(bench)
				res[f.name + " (" + (String(f.get("id")) if f is NightmareOffer.Actor else String(f.get_script().get_global_name())) + ")"] = float(Time.get_ticks_usec() - t0) / 10000.0)
		bench.queue_redraw()
		await get_tree().process_frame
		await get_tree().process_frame
		for k2: String in res:
			print("PERF bsplit lv %d  art %-40s %.2f ms per draw" % [lv, k2, res[k2]])
		bench.queue_free()
		# Which canvas items redraw how often (2 s), and how many nodes run _process / _physics_process
		var cnt := {}
		var conns: Array = []
		for ci in get_tree().root.find_children("*", "CanvasItem", true, false):
			var key := String(sc.get_path_to(ci)).right(44) + " " + (String(ci.get_script().get_global_name()) if ci.get_script() != null else ci.get_class())
			var cb := func() -> void: cnt[key] = int(cnt.get(key, 0)) + 1
			ci.draw.connect(cb)
			conns.append([ci, cb])
		var f0 := Engine.get_process_frames()
		await _w(2.0)
		var frames := Engine.get_process_frames() - f0
		for c2: Array in conns:
			if is_instance_valid(c2[0]):
				(c2[0] as CanvasItem).draw.disconnect(c2[1])
		var keys := cnt.keys()
		keys.sort_custom(func(a: String, b: String) -> bool: return int(cnt[a]) > int(cnt[b]))
		print("PERF bsplit lv %d  %d frames; canvas items redrawn: %d" % [lv, frames, keys.size()])
		for k3: String in keys.slice(0, 30):
			print("PERF bsplit lv %d  redraw %3d x  %s" % [lv, cnt[k3], k3])
		var np := 0
		var nphys := 0
		for nd in get_tree().root.find_children("*", "", true, false):
			np += 1 if nd.is_processing() else 0
			nphys += 1 if nd.is_physics_processing() else 0
		print("PERF bsplit lv %d  nodes processing: %d, physics: %d" % [lv, np, nphys])
		var base := await _time_avg(2.5)
		print("PERF bsplit lv %d  all          frame=%5.1fms proc=%5.2fms draws=%5.0f" % [lv, base.x, base.y, base.z])
		for k: String in sets:
			var hidden: Array = []
			for n in sc.find_children("*", "", true, false):
				if not (sets[k] as Callable).call(n):
					continue
				if (n is CanvasItem or n is CanvasLayer) and bool(n.get("visible")):
					n.set("visible", false)
					hidden.append([n, n.process_mode])
					if not k.ends_with(" art"):
						n.process_mode = Node.PROCESS_MODE_DISABLED
			if hidden.is_empty():
				continue
			var a := await _time_avg(2.5)
			for h: Array in hidden:
				if is_instance_valid(h[0]):
					h[0].set("visible", true)
					h[0].process_mode = h[1]
			await _w(0.5)
			print("PERF bsplit lv %d  -%-11s frame=%5.1fms proc=%5.2fms draws=%5.0f  (saves %4.1f ms frame, %4.1f ms code, %4.0f draws; %d nodes)" % [lv, k,
				a.x, a.y, a.z, base.x - a.x, base.y - a.y, base.z - a.z, hidden.size()])
	StoryManager.autoplay = false
	print("PERF done")


func _time_avg(secs: float) -> Vector3:
	await get_tree().process_frame
	var f := 0.0
	var p := 0.0
	var d := 0.0
	var n := 0
	var last := Time.get_ticks_usec()
	var end := Time.get_ticks_msec() + int(secs * 1000.0)
	while Time.get_ticks_msec() < end:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		f += float(now - last) / 1000.0
		last = now
		p += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		d += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		n += 1
	return Vector3(f, p, d) / float(maxi(n, 1))


## ?soak=perfrhythm: THE MECHANISTS' torture songs (the detailed sprites, the bopping crowd, the voices).
func _run_perf_rhythm() -> void:
	await _w(3.0)
	StoryManager.autoplay = true
	var Stage: GDScript = load("res://scripts/rhythm/RhythmStage.gd")
	for lv: int in [159, 161, 164]:
		RhythmLevel.test_level = lv
		var t0 := Time.get_ticks_msec()
		get_tree().change_scene_to_file("res://scenes/RhythmLevel.tscn")
		await _w(0.5)
		while not (get_tree().current_scene != null and bool(get_tree().current_scene.get("_started"))):
			await _w(0.1)
		print("PERF torture song %d: voices built in %.1f s (title card 1.6 s)" % [lv, (Time.get_ticks_msec() - t0) / 1000.0 - 0.5])
		await _w(1.0)
		if String(JavaScriptBridge.eval("window.location.search", true)).contains("shots"):
			for k in 3:                                       # Screenshots for the driver (phone_ui.js)
				print("MOBILE shot rhythm_%d_%d" % [lv, k])
				await _w(2.3)
		_frames.clear()
		_proc = 0.0
		_phys = 0.0
		_draws = 0.0
		_prims = 0.0
		_last_us = 0
		_spikes.clear()
		_rec = true
		var dsum := 0
		var dn := 0
		var gn := 0                                           # Frames with the Flu glitch on screen
		var st: Variant = get_tree().current_scene.get("stage")
		var tend := Time.get_ticks_msec() + 12000
		while Time.get_ticks_msec() < tend:
			await get_tree().process_frame
			dsum += int(Stage.get("draw_us"))
			dn += 1
			if st != null and is_instance_valid(st) and float(st.get("glitch_now")) > 0.02:
				gn += 1
		_rec = false
		_perf_report("torture song %d" % lv)
		print("PERF    stage drawing (game code) avg %.2f ms per frame" % (dsum / 1000.0 / maxf(1.0, dn)))
		print("PERF    Flu glitch on screen in %d of %d frames" % [gn, dn])
	RhythmLevel.test_level = 0
	StoryManager.autoplay = false


## ?soak=perfextras: EXTRAS - every tab, the Music Room's visualizer (all 3 looks, a track playing), the
## THEATRE's player, the CALIBRATE screen, and a torture song with the player options on (arrows, 120%
## notes, error bar, hit sound).
func _run_perf_extras() -> void:
	await _w(3.0)
	get_tree().change_scene_to_file("res://scenes/ExtrasMenu.tscn")
	await _w(1.0)
	var m: Node = get_tree().current_scene
	for t in 5:
		m.call("_show", t)
		await _perf_here(4.0, "extras tab %s" % String(m.get_script().get_script_constant_map()["TABS"][t]))
	m.call("_show", 1)
	MusicLog.heard("menu")
	m.call("_play_now", "menu")
	await _w(1.0)
	for s in 3:
		MusicVisualizer.style = s
		await _perf_here(5.0, "music room visualizer %s" % String(MusicVisualizer.STYLES[s]))
	var vis: MusicVisualizer = null
	for c in (m.get("_list") as Node).get_children():
		if c is MusicVisualizer:
			vis = c
	if vis != null:
		print("PERF    visualizer listens to the real music: %s" % str(not bool(vis.get("_fake"))))
	m.call("_watch", "mech_capture", 0)
	await _w(1.0)
	await _perf_here(8.0, "theatre: mech_capture")
	var film: Variant = m.get("_film")
	if film != null and is_instance_valid(film):
		(film as TheatrePlayer).close()
	await _w(0.5)
	m.call("_calibrate")
	await _w(0.5)
	await _perf_here(4.0, "calibrate")
	var cal: Variant = m.get("_film")
	if cal != null and is_instance_valid(cal):
		(cal as RhythmCalibrate).close()
	StoryManager.autoplay = false
	RhythmSettings.load_settings()
	var keep := [RhythmSettings.skin_i, RhythmSettings.size_i, RhythmSettings.clap, RhythmSettings.error_bar]
	RhythmSettings.skin_i = 1
	RhythmSettings.size_i = 2
	RhythmSettings.clap = true
	RhythmSettings.error_bar = true
	RhythmSettings.apply()
	StoryManager.autoplay = true
	RhythmLevel.free_play = {"id": "rip_3", "mode": "normal", "rate": 1.0, "from": 0.0}
	get_tree().change_scene_to_file("res://scenes/RhythmLevel.tscn")
	await _w(0.5)
	while not (get_tree().current_scene != null and bool(get_tree().current_scene.get("_started"))):
		await _w(0.1)
	RhythmSettings.apply()                                         # (autoplay reset them: put the options back)
	await _perf_here(10.0, "torture song with ARROWS at 120%")
	RhythmLevel.free_play = {}
	RhythmSettings.skin_i = int(keep[0])
	RhythmSettings.size_i = int(keep[1])
	RhythmSettings.clap = bool(keep[2])
	RhythmSettings.error_bar = bool(keep[3])
	StoryManager.autoplay = false


## ?soak=perfweb: the WEB-ONLY parts, for real in the browser:
##   * SAVES: a copy made from this browser's saves goes through the browser's file-picker callback
##     (window.ubSavePicked, as if a file was picked), is LOADED, the page restarts by itself, and the
##     next start checks the files really survived in the browser's storage (a marker file).
##   * the page: persistent storage asked, the screen wake lock held.
##   * the Red Console on ` (F12 is the browser's) in a Versus fight.
##   * the MAP CATALOGUE (every part's filter, the big preview of an extra map) and Versus on 3 extra maps.
## Prints "PERF WEB ..." lines; ends with "SOAK DONE".
func _run_perf_web() -> void:
	await _w(3.0)
	const MARK := "user://ub_web_restore_test.txt"
	if FileAccess.file_exists(MARK):
		var txt := FileAccess.get_file_as_string(MARK)
		print("PERF WEB saves after the restart: marker=%s  files=%d  %s" % [txt, WebSaves.collect().size(), "PASS" if txt == "restored" else "FAIL"])
		DirAccess.remove_absolute(MARK)
		JavaScriptBridge.eval("navigator.storage && navigator.storage.persisted && navigator.storage.persisted().then(function (v) { window._ubPersist = String(v); });", true)
		await _w(1.0)
		print("PERF WEB storage persistent: %s   wake lock held: %s" % [str(JavaScriptBridge.eval("window._ubPersist || 'unknown'", true)), str(JavaScriptBridge.eval("window.ubAwake ? window.ubAwake() : 'no api'", true))])
		await _web_console()
		await _web_catalogue()
		print("SOAK DONE")
		return
	# 1) Settings: the SAVES section is there on the web
	MatchSettings.screen_mode = "general"
	get_tree().change_scene_to_file(CharacterRoster.MATCH_SETTINGS)
	await _w(1.5)
	var ms: Node = get_tree().current_scene
	print("PERF WEB settings SAVES section: %s" % str(ms.get("_saves_status") != null))
	# 2) A copy of this browser's saves (+ the marker) through the JS file-picker callback
	var files := WebSaves.collect()
	files[MARK.trim_prefix("user://")] = "restored".to_utf8_buffer()
	var text := WebSaves.pack(files).get_string_from_utf8()
	var got := {}
	WebSaves.pick(func(copy: Dictionary) -> void: got.merge(copy))
	await _w(0.5)
	JavaScriptBridge.eval("window.ubSavePicked(%s)" % JSON.stringify(text), true)
	await _w(0.5)
	print("PERF WEB file picker callback: %d files back (sent %d)" % [(got.get("files", {}) as Dictionary).size(), files.size()])
	ms.call("_saves_picked", got)
	print("PERF WEB confirm shown: %s" % str((ms.get("_saves_confirm") as Control).visible))
	ms.call("_saves_restore")
	print("PERF WEB restoring - the page restarts now")
	MatchSettings.screen_mode = "match"


func _web_console() -> void:
	ArenaManager.selected_arena = "test"
	get_tree().change_scene_to_file("res://Main.tscn")
	await _w(3.0)
	for i in 2:
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_QUOTELEFT
		ev.keycode = KEY_QUOTELEFT
		ev.pressed = true
		Input.parse_input_event(ev)
		await _w(0.3)
		var up := ev.duplicate() as InputEventKey
		up.pressed = false
		Input.parse_input_event(up)
		await _w(0.5)
		print("PERF WEB red console after ` press %d: %s" % [i + 1, "OPEN" if get_tree().root.get_node_or_null("RedConsole") != null else "closed"])
	get_tree().paused = false


func _web_catalogue() -> void:
	get_tree().change_scene_to_file(CharacterRoster.MAP_CATALOGUE)
	await _w(1.5)
	var cat: Node = get_tree().current_scene
	await _perf_here(4.0, "map catalogue ALL")
	for g in MapCatalog.groups():
		cat.call("_set_filter", g)
		await _w(0.6)
		print("PERF WEB catalogue %s: %s" % [g, (cat.get("_count") as Label).text])
	cat.call("_set_filter", "")
	cat.call("_show_map", MapCatalog.entry("story_sun_collapse"))
	await _perf_here(3.0, "map catalogue big preview (collapsing peak)")
	for id in ["story_sun_collapse", "story_ord_snow", "story_nightmare_cave"]:
		ArenaManager.selected_arena = id
		get_tree().change_scene_to_file(MapCatalog.STORY_SCENE)
		await _w(1.5)
		var bg := get_tree().current_scene.get_node_or_null("Background") as HellBackground
		print("PERF WEB versus %s: backdrop %s" % [id, bg.theme if bg != null else "?"])
		await _perf_here(4.0, "versus on %s" % id)
	ArenaManager.selected_arena = "test"


## Measures the CURRENT scene for `secs` (like _perf, without changing scene).
func _perf_here(secs: float, label: String) -> void:
	_frames.clear()
	_proc = 0.0
	_phys = 0.0
	_draws = 0.0
	_prims = 0.0
	_last_us = 0
	_spikes.clear()
	_rec = true
	await _w(secs)
	_rec = false
	_perf_report(label)


## ?soak=perfbelly: BELLY OF THE MONSTROSITY on FAST graphics (the phone setting; the target is 30 fps+):
## the figures, the stomach waves, The Sense reshaping the stomach, the 70-second slide, the fire, the guards.
func _run_perf_belly() -> void:
	await _w(3.0)
	GraphicsSettings.set_level(GraphicsSettings.FAST, get_tree())
	StoryProgress.load_progress()
	StoryProgress.unlocked_level = 178
	StoryManager.autoplay = true
	var q0 := String(JavaScriptBridge.eval("window.location.search", true))
	if q0.contains("bakeab"):                           # &bakeab: fighters drawn straight vs recorded into one mesh
		for lap in 2:
			for bk in [0, 1]:
				GraphicsSettings.bake_override = bk
				for lv in [171, 174, 176]:
					StoryProgress.current_level = lv
					StoryManager.boss_retry = 0
					Fighter.art_us = 0
					var f0 := Engine.get_process_frames()
					await _perf(StoryManager.ARENA_SCENE, 12.0, "BAKE %d %s" % [lv, "mesh " if bk == 1 else "plain"])
					print("PERF   fighter art %.2f ms/frame" % (float(Fighter.art_us) / 1000.0 / maxf(1.0, float(Engine.get_process_frames() - f0))))
		GraphicsSettings.bake_override = -1
		print("PERF done")
		return
	if q0.contains("pixab"):                            # &pixab: the pixel-art pass on / off, same machine load
		for lap in 2:
			for pix in [true, false]:
				PixelArt.enabled = pix
				for lv in [171, 174]:
					StoryProgress.current_level = lv
					StoryManager.boss_retry = 0
					await _perf(StoryManager.ARENA_SCENE, 12.0, "PIX %d %s" % [lv, "on " if pix else "off"])
		PixelArt.enabled = true
		print("PERF done")
		return
	for lv in [171, 172, 175, 176, 178]:
		StoryProgress.current_level = lv
		StoryManager.boss_retry = 0
		await _perf(StoryManager.ARENA_SCENE, 14.0, "belly %d" % lv)
	StoryProgress.current_level = 172
	StoryManager.boss_retry = 172
	await _perf(StoryManager.ARENA_SCENE, 22.0, "belly 172 THE SENSE")
	StoryManager.boss_retry = 0
	StoryProgress.current_level = 173
	await _perf("res://scenes/CaveSlide.tscn", 14.0, "belly 173 slide")
	StoryProgress.current_level = 174
	await _perf(StoryManager.ARENA_SCENE, 20.0, "belly 174 fire")
	if String(JavaScriptBridge.eval("window.location.search", true)).contains("ab"):
		for lap in 2:                                   # A/B under the same machine load: old redraw vs once per frame
			for once in [false, true]:
				Fighter.redraw_once = once
				for lv in [171, 175]:
					StoryProgress.current_level = lv
					StoryManager.boss_retry = 0
					await _perf(StoryManager.ARENA_SCENE, 12.0, "AB %d %s" % [lv, "once " if once else "old  "])
		Fighter.redraw_once = true
	print("PERF done")


func _run_perf_th() -> void:
	await _w(3.0)
	StoryProgress.load_progress()
	StoryProgress.unlocked_level = 138
	StoryManager.autoplay = true
	StoryProgress.current_level = 82
	StoryManager.boss_retry = 0
	await _perf(StoryManager.ARENA_SCENE, 12.0, "hunt 82 (old, compare)")
	for lv in [113, 116, 119, 122]:
		StoryProgress.current_level = lv
		StoryManager.boss_retry = 0
		await _perf(StoryManager.ARENA_SCENE, 12.0, "true hunt %d" % lv)
	# The Monstrosity at its worst: break it down until MAX_ALIVE golems are out, then measure
	StoryProgress.current_level = 138
	StoryManager.boss_retry = 138
	get_tree().change_scene_to_file(StoryManager.ARENA_SCENE)
	await _w(1.0)
	await _wait_for(func() -> bool: return CombatManager.fight_active and not get_tree().paused, 40.0)
	for i in 80:
		var alive := 0
		var biggest: NightmareMonstrosity = null
		for f in get_tree().get_nodes_in_group("fighters"):
			var g := f as NightmareMonstrosity
			if g != null and not g.is_dead:
				alive += 1
				if biggest == null or g.gen < biggest.gen:
					biggest = g
		if alive >= NightmareMonstrosity.MAX_ALIVE or biggest == null:
			break
		biggest.take_damage(99999)
		await _w(0.25)
	await _w(1.0)
	_frames.clear()
	_proc = 0.0
	_phys = 0.0
	_draws = 0.0
	_prims = 0.0
	_last_us = 0
	_spikes.clear()
	_rec = true
	await _w(12.0)
	_rec = false
	var golems := get_tree().get_nodes_in_group("fighters").filter(func(f: Node) -> bool: return f is NightmareMonstrosity)
	var dead := golems.filter(func(f: Node) -> bool: return (f as NightmareMonstrosity).is_dead).size()
	_perf_report("crowd (%d alive, %d dead kept)" % [golems.size() - dead, dead])
	print("PERF graphics level=%d (0 POTATO, 1 FAST, 2 REGULAR, 3 REAL)" % GraphicsSettings.level)
	var kinds := {}
	for nd in get_tree().current_scene.find_children("*", "", true, false):
		var k := String(nd.get_script().get_global_name()) if nd.get_script() != null and String(nd.get_script().get_global_name()) != "" else nd.get_class()
		kinds[k] = int(kinds.get(k, 0)) + 1
	var top := kinds.keys()
	top.sort_custom(func(a: String, b: String) -> bool: return int(kinds[a]) > int(kinds[b]))
	print("PERF nodes by kind: %s" % ", ".join(top.slice(0, 14).map(func(k: String) -> String: return "%s=%d" % [k, kinds[k]])))
	StoryManager.autoplay = false
	print("SOAK DONE")


func _run_perf() -> void:
	await _w(3.0)
	await _perf("res://scenes/MainMenu.tscn", 4.0, "main menu")
	await _perf("res://scenes/CharacterSelect.tscn", 4.0, "character select")
	await _perf("res://scenes/AchievementsMenu.tscn", 4.0, "achievements")
	await _perf("res://scenes/MapCatalogue.tscn", 4.0, "map catalogue")
	await _perf("res://scenes/StoryMenu.tscn", 4.0, "story board")
	ArenaManager.p1_cpu = true
	ArenaManager.selected_arena = "test"
	for pair in [["warrior", "architect"], ["firelord", "enlightened"], ["mimic", "anti"], ["technician", "warrior"]]:
		CharacterRoster.selected_id = pair[0]
		CharacterRoster.opponent_id = pair[1]
		await _perf("res://Main.tscn", 10.0, "vs %s-%s" % [pair[0].left(5), pair[1].left(5)])
	ArenaManager.p1_cpu = false
	StoryManager.autoplay = true
	for lv in [6, 15, 26, 34, 45, 48, 50, 56, 62]:
		StoryProgress.current_level = lv
		StoryManager.boss_retry = lv                 # Straight to the boss
		await _perf(StoryManager.ARENA_SCENE, 12.0, "boss level %d" % lv)
	for lv in [82, 86, 95, 100, 110]:                    # The Hunt of a Nightmare
		StoryProgress.current_level = lv
		StoryManager.boss_retry = lv if lv != 82 else 0
		await _perf(StoryManager.ARENA_SCENE, 12.0, "hunt %d" % lv)
	StoryManager.autoplay = false
	StoryProgress.current_level = 63
	await _perf("res://scenes/DemiLand.tscn", 10.0, "DemiLand")
	StoryProgress.current_level = 67
	await _perf("res://scenes/CraterLand.tscn", 10.0, "Terra Craterum")
	StoryProgress.current_level = 71
	await _perf("res://scenes/OrdLand.tscn", 10.0, "Terra Ordinariorum")
	StoryProgress.current_level = 68
	await _perf("res://scenes/CaveSlide.tscn", 8.0, "Magma Run slide")
	StoryProgress.current_level = 75
	await _perf("res://scenes/OrbisTalk.tscn", 6.0, "Orbis Terrarum")
	print("SOAK DONE")


# ===== MOBILE UI MODE (?soak=mobile): a phone test driven from OUTSIDE by real touches =====
# The test tool taps / swipes the screen. This only sets the scenes up and REPORTS: where to tap
# ("MOBILE target <name> <x> <y>" in device pixels) and what the game sees ("MOBILE ..." lines).
func _target(tag: String, base_pos: Vector2) -> void:
	var p := get_viewport().get_final_transform() * base_pos
	print("MOBILE target %s %d %d" % [tag, int(p.x), int(p.y)])


func _ctl_target(tag: String, c: Control) -> void:
	_target(tag, c.get_global_rect().get_center())


func _find_button(root: Node, text: String) -> Button:
	for b in root.find_children("*", "Button", true, false):
		if (b as Button).text == text and (b as Button).is_visible_in_tree():
			return b as Button
	return null


func _wait_for(cond: Callable, secs: float) -> bool:
	var t := 0.0
	while t < secs:
		if cond.call():
			return true
		await _w(0.2)
		t += 0.2
	return false


func _run_mobile() -> void:
	await _run_mobile_inner()


## ?soak=shots: a few backdrops on screen (screenshots by the driver) - for checking how maps look.
## ?soak=bakeshots[&nobake] (2026-12-09): the same screens drawn as meshes / the old way, for a side-by-side look.
func _run_bake_shots() -> void:
	await _w(3.0)
	var sfx := "plain" if GraphicsSettings.bake_override == 0 else "mesh"
	GraphicsSettings.set_level(GraphicsSettings.FAST, get_tree())
	for sc: String in ["res://scenes/MainMenu.tscn", "res://scenes/CharacterSelect.tscn", "res://scenes/StoryMenu.tscn"]:
		get_tree().change_scene_to_file(sc)
		await _w(3.0)
		print("MOBILE shot bk_%s_%s" % [sc.get_file().get_basename().to_lower(), sfx])
		await _w(0.6)
	StoryProgress.load_progress()
	StoryProgress.unlocked_level = 178
	StoryManager.autoplay = true
	for lv in [48, 171, 174]:
		StoryProgress.current_level = lv
		StoryManager.boss_retry = 0
		get_tree().change_scene_to_file(StoryManager.ARENA_SCENE)
		await _w(9.0 if lv == 174 else 6.0)
		print("MOBILE shot bk_lv%d_%s" % [lv, sfx])
		await _w(0.6)
	StoryManager.autoplay = false
	print("MOBILE done")


func _run_shots() -> void:
	await _w(2.0)
	StoryManager.autoplay = true
	for lv in [6, 26, 48, 62]:
		StoryProgress.current_level = lv
		StoryManager.boss_retry = lv
		get_tree().change_scene_to_file(StoryManager.ARENA_SCENE)
		await _w(7.0)
		print("MOBILE shot bg_%d" % lv)
		await _w(0.5)
	StoryManager.autoplay = false
	StoryProgress.current_level = 63
	get_tree().change_scene_to_file("res://scenes/DemiLand.tscn")
	await _w(8.0)
	print("MOBILE shot bg_demi")
	await _w(0.5)
	print("MOBILE done")


## ?soak=netguest&code=XXXXX&server=ws://...: the WEB build joins an online room as the guest (cross-play test).
func _run_netguest(q: String) -> void:
	await _w(2.0)
	var code := ""
	var server := NetLink.DEFAULT_URL
	for part in q.trim_prefix("?").split("&"):
		if part.begins_with("code="):
			code = part.trim_prefix("code=")
		elif part.begins_with("server="):
			server = part.trim_prefix("server=").uri_decode()
	CharacterRoster.selected_id = "architect"
	var link := NetLink.get_link()
	link.connect_and(server, func() -> void: link.join_room(code))
	await _wait_for(func() -> bool: return NetLink.peer_here, 15.0)
	print("MOBILE web guest joined=%s mode=%s" % [NetLink.peer_here, NetLink.mode])
	await _wait_for(func() -> bool: return get_tree().get_first_node_in_group("net_guest") != null, 20.0)
	print("MOBILE web guest sees the host's fight=%s" % (get_tree().get_first_node_in_group("net_guest") != null))
	await _w(3.0)
	Input.action_press("move_left")
	await _w(1.2)
	Input.action_release("move_left")
	for i in 8:
		Input.action_press("punch")
		await _w(0.25)
		Input.action_release("punch")
		await _w(0.25)
	print("MOBILE shot netguest")
	await _w(1.0)
	var am := get_tree().get_first_node_in_group("arena_manager") as ArenaManager
	print("MOBILE web guest: P2 puppet at %s  P1 hp %s" % [str(am.p2.global_position.round()) if am and am.p2 else "?", str(am.p1.hp) if am and am.p1 else "?"])
	print("MOBILE done")


## ?soak=madui: the XANXXE puzzles, the ghost and Madness' presence on screen (screenshots by the driver).
func _run_madui() -> void:
	await _w(2.5)
	var xp := XanxxePanel.open(get_tree())
	await _w(1.0)
	for i in 3:
		xp._select(i)
		await _w(2.0 if i == 0 else 1.0)
		print("MOBILE shot puzzle_%d" % i)
		await _w(0.3)
		for c in xp.get_children():
			if c is XanxxePuzzle:
				c.queue_free()
		await _w(0.4)
	xp.queue_free()
	Madness.unlock()
	await _w(2.0)
	var mp := get_tree().root.get_node_or_null("MadnessPresence") as MadnessPresence
	if mp != null:
		mp._next_msg = 0.0
		mp._next_ctl = 0.0
		await _w(1.5)
		print("MOBILE shot presence")
	GhostRefusal.open(get_tree())
	await _w(3.6)
	print("MOBILE shot ghost")
	await _w(4.0)
	Madness.unlocked = false
	Madness.save_data()
	print("MOBILE done")


## ?soak=hunt: THE HUNT OF A NIGHTMARE picture check - each map + each boss on screen (screenshots by the driver).
## ?soak=truehunt: THE TRUE HUNT picture check - disasters + ledges on a few maps, the Monstrosity
## splitting, and the Nightmare Lord's offer (the Volcano Slave path and the goblin path).
func _run_truehunt() -> void:
	await _w(2.0)
	StoryProgress.load_progress()
	StoryProgress.unlocked_level = 138
	StoryManager.autoplay = true
	for n in [111, 113, 116, 119, 122]:
		StoryProgress.current_level = n
		StoryManager.boss_retry = 0
		get_tree().change_scene_to_file(StoryManager.ARENA_SCENE)
		await _w(1.0)
		await _wait_for(func() -> bool: return CombatManager.fight_active and not get_tree().paused, 40.0)
		await _w(6.0)
		print("MOBILE shot th_%d" % n)
		await _w(2.6)
		print("MOBILE shot th_%db" % n)
		await _w(1.0)
	for path in ["slave", "goblins"]:
		NightmareOffer.test_path = path
		StoryProgress.current_level = 138
		StoryManager.boss_retry = 138
		get_tree().change_scene_to_file(StoryManager.ARENA_SCENE)
		await _w(1.0)
		await _wait_for(func() -> bool: return CombatManager.fight_active and not get_tree().paused, 40.0)
		await _w(2.0)
		if path == "slave":
			print("MOBILE shot th_boss")
		var split_shot := false
		for i in 900:                                     # Kill golems one by one until the offer starts
			await _w(0.25)
			var m := get_tree().get_first_node_in_group("story_manager") as StoryManager
			if m != null and m.boss != null and NightmareMonstrosity.remaining() == 0 and i > 20:
				break
			if m == null or not CombatManager.fight_active:
				continue
			var alive := 0
			for f in get_tree().get_nodes_in_group("fighters"):
				var g := f as NightmareMonstrosity
				if g != null and not g.is_dead:
					alive += 1
					if alive == 1:
						g.take_damage(99999)
			if path == "slave" and not split_shot and alive >= 6:
				split_shot = true
				await _w(0.6)
				print("MOBILE shot th_split")
			if alive == 0 and NightmareMonstrosity.remaining() == 0:
				break
		await _w(12.0)                                    # The death cutscene, then he walks in
		print("MOBILE shot th_offer_%s" % path)
		var t := 0.0
		while t < 120.0:                                  # Wait for the outcome scene (after the lore)
			await _w(0.5)
			t += 0.5
			var m2 := get_tree().get_first_node_in_group("story_manager") as StoryManager
			if m2 == null:
				break
			var lt := ""
			for b in get_tree().current_scene.get_children():
				if not (b is DialogueBox):
					continue
				var ln: Array = (b as DialogueBox).lines
				var i: int = (b as DialogueBox).get("_i")
				if i >= 0 and i < ln.size():
					lt = String(ln[i][1])
			if lt.begins_with("Slow footsteps") or lt.begins_with("Goblins?!"):
				await _w(2.0)
				print("MOBILE shot th_outcome_%s" % path)
				break
		await _w(6.0)
		print("MOBILE shot th_end_%s" % path)
		await _w(4.0)
	NightmareOffer.test_path = ""
	StoryManager.autoplay = false
	print("MOBILE done")


## ?soak=phonenew (2026-11-26): the 1476e33 features BY TOUCH - the 4-hit M1 chain with the ATK button,
## the Nightmare Lord's LOCKED card in Character Select, and dropping through a True Hunt ledge (stick DOWN).
func _run_phone_new() -> void:
	await _w(2.0)
	# ---- 1. M1 chain: Warrior vs the Dummy, 4 ATK taps ----
	ArenaManager.p1_cpu = false
	ArenaManager.selected_arena = "test"
	CharacterRoster.selected_id = "warrior"
	CharacterRoster.opponent_id = ""
	get_tree().change_scene_to_file("res://Main.tscn")
	await _w(4.0)
	var am := get_tree().get_first_node_in_group("arena_manager") as ArenaManager
	var tc := get_tree().current_scene.find_child("TouchControls", true, false)
	if am == null or tc == null or am.p1 == null or am.p2 == null:
		print("MOBILE m1: no fight / no touch controls")
	else:
		var steps: Array = []
		am.p1.hitbox.hit_landed.connect(func(_v: Fighter, h: HitData, r: String) -> void: steps.append("%d%s" % [h.m1, r.left(1)]))
		var atk := Vector2.ZERO
		for btn in tc.get("_buttons"):
			if String(btn["action"]) == "punch":
				atk = btn["center"]
		for i in 4:
			am.p2.global_position = am.p1.global_position + Vector2(float(am.p1.facing) * 75.0, 0.0)
			am.p2.velocity = Vector2.ZERO
			_target("ATTACKBTN", atk)
			await _w(0.62)
		await _w(0.4)
		print("MOBILE m1 chain by touch: steps=%s  finisher landed=%s" % [" ".join(steps), steps.has("4h")])
		print("MOBILE shot m1_finisher")
	# ---- 2. The Nightmare Lord is LOCKED in Character Select (not recruited in this browser) ----
	get_tree().change_scene_to_file(CharacterRoster.CHARACTER_SELECT)
	await _w(3.0)
	var nl_card: Control = null
	for n in get_tree().current_scene.find_children("*", "", true, false):
		if n is CharacterCard and String((n.get("_entry") as Dictionary).get("id", "")) == "firelord":
			nl_card = n
	var before := CharacterRoster.selected_id
	if nl_card != null:
		print("MOBILE nightmare lord card: selectable=%s" % nl_card.get("_selectable"))
		_ctl_target("NLCARD", nl_card)
		await _w(1.5)
	print("MOBILE nightmare lord locked: card found=%s  picked after a tap=%s (was %s, now %s)" % [nl_card != null, CharacterRoster.selected_id == "firelord", before, CharacterRoster.selected_id])
	print("MOBILE shot nl_locked")
	# ---- 3. True Hunt ledge: stand on it, pull the stick DOWN, drop through ----
	StoryProgress.load_progress()
	StoryProgress.unlocked_level = maxi(StoryProgress.unlocked_level, 113)
	StoryProgress.current_level = 113
	StoryManager.boss_retry = 0
	StoryManager.autoplay = false
	get_tree().change_scene_to_file(StoryManager.ARENA_SCENE)
	await _w(1.0)
	await _wait_for(func() -> bool: return CombatManager.fight_active and not get_tree().paused, 40.0)
	var m := get_tree().get_first_node_in_group("story_manager") as StoryManager
	var ledges := get_tree().get_nodes_in_group("story_platform")
	if m == null or ledges.is_empty():
		print("MOBILE ledge: no level / no ledges")
	else:
		for e in get_tree().get_nodes_in_group("fighters"):
			if e is BaseEnemy:
				(e as BaseEnemy).damage_mult = 0.0           # (Nothing knocks us off while we test)
		var lg := ledges[0] as Node2D
		m.player.global_position = lg.global_position + Vector2(0, -4)
		m.player.velocity = Vector2.ZERO
		await _w(1.0)
		var on_ledge: bool = m.player.is_on_floor() and m.player.global_position.y < m._ground_y - 50.0
		print("MOBILE ledge: standing on it=%s (y=%d, floor y=%d)" % [on_ledge, m.player.global_position.y, m._ground_y])
		print("MOBILE shot ledge_on")
		var tcs := get_tree().current_scene.find_child("TouchControls", true, false)
		var home: Vector2 = (tcs.get("_stick") as Dictionary)["home"] if tcs != null else Vector2(105, 280)
		_target("STICKDOWN", home)
		await _w(2.0)
		print("MOBILE ledge: after stick DOWN on the floor=%s (y=%d)" % [m.player.global_position.y > m._ground_y - 10.0, m.player.global_position.y])
		print("MOBILE shot ledge_dropped")
	print("MOBILE done")


## ?soak=music (2026-12-08): the story / boss music comes in its own pack after the start (WebMusic).
func _run_music() -> void:
	var t0 := Time.get_ticks_msec()
	print("MOBILE MUSIC at start: story track in the game=%s  pending=%s" % [ResourceLoader.exists(WebMusic.PROBE), WebMusic.pending()])
	SoundManager.play_music("story_magma")                     # Asked for before the pack is in
	print("MOBILE MUSIC asked for story_magma: playing=%s (should be false for now)" % SoundManager._current_music().playing)
	await _wait_for(func() -> bool: return WebMusic.is_in(), 90.0)
	print("MOBILE MUSIC pack in=%s after %.1f s  track exists=%s" % [WebMusic.is_in(), (Time.get_ticks_msec() - t0) / 1000.0, ResourceLoader.exists(WebMusic.PROBE)])
	await _w(1.0)
	print("MOBILE MUSIC story_magma now playing=%s  %s" % [SoundManager._current_music().playing, "PASS" if SoundManager._current_music().playing and SoundManager._music_name == "story_magma" else "FAIL"])
	SoundManager.play_music("boss_jj_spar")
	await _w(0.5)
	print("MOBILE MUSIC boss_jj_spar playing=%s  %s" % [SoundManager._current_music().playing, "PASS" if SoundManager._current_music().playing else "FAIL"])
	SoundManager.play_music("menu")
	await _w(0.5)
	print("MOBILE MUSIC menu (main download) playing=%s" % SoundManager._current_music().playing)
	print("MOBILE done")


## ?soak=backup (2026-12-08): the automatic save backup in localStorage (WebSaves): save, back up,
## lose the main saves, and see the backup put them back.
func _run_backup() -> void:
	await _w(2.0)
	# The reward-ad hook: off by default; with a fake ad network the result comes back
	print("MOBILE ADS available with no ad network: %s (should be false)" % WebAds.available())
	JavaScriptBridge.eval("window.ubAds = { ready: true, show: function (done) { setTimeout(function () { done(true); }, 300); } };", true)
	var res := {"got": null}
	WebAds.show_reward(func(w: bool) -> void: res["got"] = w)
	await _w(1.0)
	print("MOBILE ADS fake ad: available=%s watched=%s  %s" % [WebAds.available(), str(res["got"]), "PASS" if res["got"] == true else "FAIL"])
	# The Shop: ad colours hidden with no ad network, a WATCH AD button with one (fake ad), NEON unlocked + on
	JavaScriptBridge.eval("window.ubAds = { ready: false, show: function (done) { done(false); } };", true)
	get_tree().change_scene_to_file("res://scenes/DailyMenu.tscn")
	await _w(1.5)
	print("MOBILE ADS shop with no ad network: ad button shown=%s (should be false)" % (_find_button_prefix(get_tree().current_scene, "WATCH AD") != null))
	JavaScriptBridge.eval("window.ubAds = { ready: true, show: function (done) { setTimeout(function () { done(true); }, 300); } };", true)
	get_tree().change_scene_to_file("res://scenes/DailyMenu.tscn")
	await _w(1.5)
	var wb := _find_button_prefix(get_tree().current_scene, "WATCH AD")
	print("MOBILE ADS shop with an ad network: ad button=%s" % (wb.text if wb != null else "none"))
	if wb != null:
		var sc := wb.get_parent()
		while sc != null and not (sc is ScrollContainer):
			sc = sc.get_parent()
		if sc != null:
			(sc as ScrollContainer).ensure_control_visible(wb)
			await _w(0.4)
		_ctl_target("WATCHAD", wb)                                # A real tap on the phone
		await _w(2.5)
	Daily.load_data()
	print("MOBILE ADS after the ad: owned neon=%s  equipped=%s  %s" % [Daily.owned.has("neon"), Daily.equipped, "PASS" if Daily.owned.has("neon") and Daily.equipped == "neon" else "FAIL"])
	print("MOBILE shot ad_shop")
	await _w(2.0)
	get_tree().change_scene_to_file(CharacterRoster.MAIN_MENU)
	await _w(1.0)
	StoryProgress.load_progress()
	StoryProgress.unlocked_level = 42
	StoryProgress.save_progress()
	WebSaves.backup_now()
	var n: Variant = JavaScriptBridge.eval("(localStorage.getItem('%s') || '').length" % WebSaves.BACKUP_KEY, true)
	print("MOBILE BACKUP saved: %s characters in localStorage, %d small save files" % [str(n), WebSaves.backup_files().size()])
	var before := str(JavaScriptBridge.eval("localStorage.getItem('%s') || ''" % WebSaves.BACKUP_KEY, true))
	await _w(1.2)                                                 # (A rewrite would carry a new time stamp)
	WebSaves.backup_now()
	var after := str(JavaScriptBridge.eval("localStorage.getItem('%s') || ''" % WebSaves.BACKUP_KEY, true))
	print("MOBILE BACKUP nothing changed -> not written again: %s" % ("PASS" if before == after else "FAIL"))
	print("MOBILE BACKUP restore while the saves are here: %s (should be false)" % WebSaves.restore_backup_if_lost())
	for k: String in WebSaves.KEY_SAVES:
		DirAccess.remove_absolute("user://" + k)
	print("MOBILE BACKUP main saves deleted: story.cfg there=%s" % FileAccess.file_exists("user://story.cfg"))
	var ok := WebSaves.restore_backup_if_lost()
	var cfg := ConfigFile.new()
	var lv := -1
	if cfg.load("user://story.cfg") == OK:
		lv = int(cfg.get_value("story", "unlocked_level", -1))
	print("MOBILE BACKUP restored=%s  story.cfg there=%s  unlocked level=%d  %s" % [ok, FileAccess.file_exists("user://story.cfg"), lv, "PASS" if ok and lv == 42 else "FAIL"])
	print("MOBILE done")


func _find_button_prefix(root: Node, prefix: String) -> Button:
	for b in root.find_children("*", "Button", true, false):
		if (b as Button).text.begins_with(prefix) and (b as Button).is_visible_in_tree():
			return b as Button
	return null


## ?soak=films (2026-12-08): the web films come from the server (not the game download): prefetch, a
## cutscene that has to wait for its film, the Theatre, and the memory freed afterwards.
func _run_films() -> void:
	await _w(2.0)
	print("MOBILE FILMS web_films=%s  in the pack=%s" % [StoryCutscene.web_films(), ResourceLoader.exists("res://art/cutscenes/tnff_storm.ogv")])
	# 1. Prefetch
	var t0 := Time.get_ticks_msec()
	StoryCutscene.prefetch(get_tree().root, ["tnff_storm"])
	for i in 60:
		if StoryCutscene.film_path("tnff_storm") != "":
			break
		var rq = StoryCutscene._fetching_now.get("tnff_storm")
		if i % 5 == 0:
			print("MOBILE FILMS  %d s: request=%s status=%s bytes=%s/%s" % [i, rq != null, rq.get_http_client_status() if is_instance_valid(rq) else -1, rq.get_downloaded_bytes() if is_instance_valid(rq) else -1, rq.get_body_size() if is_instance_valid(rq) else -1])
		await _w(1.0)
	print("MOBILE FILMS last error: '%s'  files in the film folder: %s" % [StoryCutscene.last_fetch_error, DirAccess.get_files_at(StoryCutscene.WEB_FILM_DIR)])
	print("MOBILE FILMS prefetch tnff_storm: ready=%s after %.1f s  path=%s" % [StoryCutscene.film_path("tnff_storm") != "", (Time.get_ticks_msec() - t0) / 1000.0, StoryCutscene.film_path("tnff_storm")])
	# 2. A cutscene whose film is NOT here yet (waits, then plays)
	get_tree().change_scene_to_file(CharacterRoster.MAIN_MENU)
	await _w(2.0)
	var cs := StoryCutscene.new()
	cs.kind = "mech_escape"
	cs.level = 170
	cs.hero_art = ArchitectArt
	cs.standalone = true
	cs.restore_pause = false
	t0 = Time.get_ticks_msec()
	get_tree().root.add_child(cs)
	var cs_ref: WeakRef = weakref(cs)                                     # (A freed capture would spam errors)
	await _wait_for(func() -> bool: return cs_ref.get_ref() == null or cs_ref.get_ref().get("_video") != null, 60.0)
	if not is_instance_valid(cs):
		print("MOBILE FILMS cutscene closed before its film arrived")
		print("MOBILE done")
		return
	print("MOBILE FILMS cutscene mech_escape: waited %.1f s for the download" % ((Time.get_ticks_msec() - t0) / 1000.0))
	await _w(3.0)
	var vp := cs.get("_video") as VideoStreamPlayer if is_instance_valid(cs) else null
	print("MOBILE FILMS cutscene playing=%s position=%.1f s" % [vp != null and vp.is_playing(), vp.stream_position if vp != null else -1.0])
	print("MOBILE shot films_cut")
	await _w(3.0)                                                 # (The phone driver takes the picture a moment later)
	var f := String(cs.get("_web_file"))
	cs.call("_finish")
	await _w(1.5)
	print("MOBILE FILMS after the cutscene: file %s deleted=%s" % [f, not FileAccess.file_exists(f)])
	# 3. The Theatre
	var tp := TheatrePlayer.new()
	tp.kind = "tnff_keys"
	get_tree().root.add_child(tp)
	await _wait_for(func() -> bool: return tp.get("_video") != null, 60.0)
	await _w(2.0)
	var v2 := tp.get("_video") as VideoStreamPlayer
	print("MOBILE FILMS theatre tnff_keys: playing=%s position=%.1f s" % [v2 != null and v2.is_playing(), v2.stream_position if v2 != null else -1.0])
	print("MOBILE shot films_theatre")
	await _w(3.0)
	tp.queue_free()
	await _w(1.0)
	print("MOBILE done")


## ?soak=phoneall (2026-12-08): EVERY special kind of Story level, played by REAL touches on a phone - the
## open worlds, the town, Orbis, the Storm level, stealth, both sewer levels, slides, a torture song. For each:
## are the touch controls there, does the joystick move the hero (or a tap jump / talk), any errors.
func _run_phone_all() -> void:
	await _w(2.0)
	StoryProgress.load_progress()
	StoryProgress.unlocked_level = maxi(StoryProgress.unlocked_level, 178)
	StoryProgress.save_progress()
	StoryManager.autoplay = false
	var picks := {}
	for n in range(1, 179):
		var k := ""
		if StoryLevels.is_storm(n):
			k = "storm"
		elif StoryLevels.is_orbis(n):
			k = "orbis"
		elif StoryLevels.is_town(n):
			k = "town"
		elif StoryLevels.is_stealth(n):
			k = "stealth"
		elif StoryLevels.rhythm_of(n) != "":
			k = "rhythm"
		elif StoryLevels.sewer_of(n) != "":
			k = "sewer_" + StoryLevels.sewer_of(n)
		elif StoryLevels.is_slide(n):
			k = "slide"
		elif StoryLevels.is_open_world(n):
			k = "ord" if StoryLevels.is_ord(n) else ("crater" if StoryLevels.is_crater(n) else "demi")
		if k != "" and not picks.has(k):
			picks[k] = n
	picks["slide_173"] = 173
	print("MOBILE phoneall: levels to test %s" % str(picks))
	var only := str(JavaScriptBridge.eval("(new URLSearchParams(window.location.search)).get('only') || ''", true))
	for k: String in picks:
		if only != "" and k != only:                            # (&only=slide_173: just that one)
			continue
		var n: int = picks[k]
		await _phone_check(k, n)
	print("MOBILE done")


@warning_ignore("unused_parameter")
func _phone_scene(k: String, n: int) -> String:
	if k == "storm":
		OrbisTalk.storm_phase = 0
		return StoryBoard.ORBIS_SCENE
	if k == "orbis":
		return StoryBoard.ORBIS_SCENE
	if k == "town":
		return StoryBoard.TOWN_SCENE
	if k == "stealth":
		return StoryBoard.STEALTH_SCENE
	if k == "rhythm":
		return StoryBoard.RHYTHM_SCENE
	if k.begins_with("sewer"):
		return StoryBoard.SEWER_SCENE
	if k.begins_with("slide"):
		return StoryBoard.SLIDE_SCENE
	if k == "ord":
		return StoryBoard.ORD_SCENE
	if k == "crater":
		return StoryBoard.CRATER_SCENE
	return StoryBoard.DEMI_SCENE


## Where the hero is (2D x / 3D position), or null.
func _phone_hero_pos(sc: Node) -> Variant:
	if sc is StealthLand:
		var a: Node3D = (sc as StealthLand).active
		@warning_ignore("incompatible_ternary")
		return a.global_position if a != null and is_instance_valid(a) else null
	if sc is SewerLand:
		var a2: Node3D = (sc as SewerLand).ag
		@warning_ignore("incompatible_ternary")
		return a2.global_position if a2 != null and is_instance_valid(a2) else null
	var m := get_tree().get_first_node_in_group("story_manager") as StoryManager
	if m != null and m.player != null and is_instance_valid(m.player):
		return m.player.global_position
	return null


func _phone_check(k: String, n: int) -> void:
	print("MOBILE ---- %s (level %d) ----" % [k, n])
	StoryProgress.current_level = n
	StoryManager.boss_retry = 0
	get_tree().change_scene_to_file(_phone_scene(k, n))
	await _w(3.0)
	var vp := get_viewport().get_visible_rect().size
	# Get past intros: films, dialogue, the stealth loadout
	var t := 0.0
	@warning_ignore("shadowed_variable_base_class")
	var ready := false
	while t < 40.0 and not ready:
		var sc := get_tree().current_scene
		if sc == null:
			await _w(0.5)
			t += 0.5
			continue
		if sc is StealthLand and (sc as StealthLand).phase == "loadout":
			var go := _find_button(sc, "START THE MISSION")
			if go != null:
				_ctl_target("START", go)
				await _w(2.0)
				t += 2.0
				continue
		var talking := false
		for nd in get_tree().root.find_children("*", "", true, false):
			if nd is DialogueBox or nd is StoryCutscene or nd is AcquireScreen:
				talking = true
				break
		if k in ["orbis", "storm", "rhythm"] or k.begins_with("slide"):
			ready = t >= 4.0 and not talking
		elif sc is StealthLand:
			ready = (sc as StealthLand).phase == "play" and not talking
		elif sc is SewerLand:
			ready = (sc as SewerLand).phase == "play" and not talking
		else:
			ready = CombatManager.fight_active and not get_tree().paused and not talking
		if not ready:
			if talking:
				_target("SCREEN", Vector2(vp.x * 0.5, 130.0))
			await _w(1.5)
			t += 1.5
	var sc2 := get_tree().current_scene
	@warning_ignore("incompatible_ternary")
	print("MOBILE %s: ready to play after %.0f s = %s  (scene %s)" % [k, t, ready, sc2.name if sc2 != null else "none"])
	print("MOBILE shot all_%s_start" % k)
	await _w(1.0)
	# The controls on screen
	var ctl := "?"
	var stick_home := Vector2(140.0, vp.y - 140.0)
	if sc2 is StealthLand:
		ctl = "stealth hud touch=%s" % sc2.get("hud").call("_touch_on")
	elif sc2 is SewerLand:
		ctl = "sewer touch=%s panel=%s" % [MatchSettings.touch_enabled(), sc2.get("_panel") != null]
	elif sc2 is CaveSlide:
		ctl = "slide: tap halves (right jump, left duck, top smash)"
	elif sc2 is OrbisTalk:
		ctl = "orbis: tap to talk"
	elif k == "rhythm":
		ctl = "rhythm: tap lanes"
	else:
		var tc := get_tree().current_scene.find_child("TouchControls", true, false)
		if tc == null:
			ctl = "NO TouchControls"
		else:
			var ui: CanvasItem = tc.get("_ui")
			var names: PackedStringArray = []
			for b in tc.get("_buttons"):
				names.append(String(b["label"]))
			ctl = "TouchControls visible=%s buttons=%s" % [ui.visible if ui != null else false, " ".join(names)]
			stick_home = (tc.get("_stick") as Dictionary)["home"]
	print("MOBILE %s controls: %s" % [k, ctl])
	# Move / act by touch
	if sc2 is CaveSlide:
		var h0 := float(sc2.get("h"))
		var maxh := h0
		var taps := 0
		while taps < 3 and maxh <= 20.0:                          # (A tap during a crash does nothing: try again)
			taps += 1
			_target("SLIDEJUMP", Vector2(vp.x * 0.8, vp.y * 0.6))
			var tt := 0.0
			while tt < 2.0:
				await _w(0.05)
				tt += 0.05
				maxh = maxf(maxh, float(sc2.get("h")))
		print("MOBILE %s: tap right half -> jump height %.0f after %d tap(s)  %s" % [k, maxh, taps, "PASS" if maxh > 20.0 else "FAIL"])
	elif sc2 is OrbisTalk or k == "rhythm":
		for i in 4:
			_target("SCREEN", Vector2(vp.x * 0.5, 130.0))
			await _w(1.4)
		@warning_ignore("incompatible_ternary")
		print("MOBILE %s: tapped 4 times, scene still %s" % [k, get_tree().current_scene.name if get_tree().current_scene != null else "none"])
	else:
		var p0: Variant = _phone_hero_pos(sc2)
		_target("STICKRIGHT", stick_home)
		await _w(3.0)
		var p1: Variant = _phone_hero_pos(get_tree().current_scene)
		var moved := 0.0
		if p0 != null and p1 != null:
			moved = (p1 as Vector3).distance_to(p0) if p0 is Vector3 else absf((p1 as Vector2).x - (p0 as Vector2).x)
		var need := 0.5 if p0 is Vector3 else 30.0
		print("MOBILE %s: joystick moved the hero %.1f %s  %s" % [k, moved, "m" if p0 is Vector3 else "px", "PASS" if moved > need else "FAIL"])
	print("MOBILE shot all_%s_play" % k)
	await _w(1.5)


## ?soak=phonebelly (2026-12-08): BELLY OF THE MONSTROSITY by touch - every button of JESTER and JOKER
## (ATK, 1, 2, 3, G) really fires its move, their Character Select card after level 174, the fireplace
## menu in 174 (4 options, tapped), a spar fought with the touch buttons, LEAVE + the pick, the 70 s slide.
func _run_phone_belly() -> void:
	await _w(2.0)
	StoryProgress.load_progress()
	StoryProgress.unlocked_level = maxi(StoryProgress.unlocked_level, 178)
	StoryProgress.save_progress()
	# ---- 1. Jester + Joker in Versus: tap every button ----
	for kind in ["jester", "joker"]:
		ArenaManager.p1_cpu = false
		ArenaManager.selected_arena = "test"
		CharacterRoster.selected_id = kind
		CharacterRoster.opponent_id = ""
		get_tree().change_scene_to_file("res://Main.tscn")
		await _w(4.0)
		var am := get_tree().get_first_node_in_group("arena_manager") as ArenaManager
		var tc := get_tree().current_scene.find_child("TouchControls", true, false)
		if am == null or tc == null or am.p1 == null or am.p2 == null:
			print("MOBILE %s: no fight / no touch controls" % kind)
			continue
		var p1 := am.p1 as ControlledFighter
		var btns := {}
		var labels: PackedStringArray = []
		for b in tc.get("_buttons"):
			btns[String(b["action"])] = b["center"]
			labels.append(String(b["label"]) if b.has("label") else String(b["id"]))
		print("MOBILE %s buttons on screen: %s   moves: %s" % [kind, " ".join(labels), " ".join(p1.move_ids)])
		print("MOBILE shot jj_%s_buttons" % kind)
		# ATK
		am.p2.global_position = p1.global_position + Vector2(float(p1.facing) * 70.0, 0.0)
		var hp0: int = am.p2.hp
		_target("ATTACKBTN", btns.get("punch", Vector2.ZERO))
		await _w(1.2)
		print("MOBILE %s ATK tap: dummy hp %d -> %d  %s" % [kind, hp0, am.p2.hp, "PASS" if am.p2.hp < hp0 else "FAIL"])
		# 1, 2, 3
		var acts := ["move_rocket", "move_hnct", "move_drill"]
		for i in 3:
			await _wait_for(func() -> bool: return int(p1.get("state")) == 0, 4.0)
			await _w(0.6)
			p1.global_position.x = am.p2.global_position.x - float(p1.facing) * 160.0
			am.p2.global_position = p1.global_position + Vector2(float(p1.facing) * 160.0, 0.0)
			var id: String = p1.move_ids[i]
			p1.cooldowns[id] = 0.0
			var fired := [false]
			_target("MOVE%dBTN" % (i + 1), btns.get(acts[i], Vector2.ZERO))
			var t := 0.0
			while t < 2.0 and not fired[0]:
				await _w(0.1)
				t += 0.1
				if float(p1.cooldowns.get(id, 0.0)) > 0.0:
					fired[0] = true
			print("MOBILE %s button %d (%s): %s" % [kind, i + 1, id, "PASS fired" if fired[0] else "FAIL nothing happened"])
			print("MOBILE shot jj_%s_move%d" % [kind, i + 1])
		# G (gauge full)
		await _wait_for(func() -> bool: return int(p1.get("state")) == 0, 5.0)
		await _w(0.8)
		if p1.gauge != null:
			p1.gauge.add_raw(p1.gauge.max_value())
			var seg0: int = p1.gauge.segments()
			_target("GBTN", btns.get("ultimate", Vector2.ZERO))
			var ok := false
			var t2 := 0.0
			while t2 < 2.0 and not ok:
				await _w(0.1)
				t2 += 0.1
				ok = p1.gauge.segments() < seg0
			print("MOBILE %s G button (bomb spin, %d segments): %s" % [kind, seg0, "PASS fired" if ok else "FAIL nothing happened"])
			await _w(1.0)
			print("MOBILE shot jj_%s_g" % kind)
		else:
			print("MOBILE %s G button: no gauge in this mode" % kind)
	# ---- 2. Character Select: the Jester card is open after 174 (locks ON for this step) ----
	Unlocks.ignore_locks = false
	get_tree().change_scene_to_file(CharacterRoster.CHARACTER_SELECT)
	await _w(3.0)
	var jcard: Control = null
	for n in get_tree().current_scene.find_children("*", "", true, false):
		if n is CharacterCard and String((n.get("_entry") as Dictionary).get("id", "")) == "jester":
			jcard = n
	if jcard != null:
		var sc2 := jcard.get_parent()
		while sc2 != null and not (sc2 is ScrollContainer):
			sc2 = sc2.get_parent()
		if sc2 != null:
			(sc2 as ScrollContainer).ensure_control_visible(jcard)       # (A player scrolls down to it)
			await _w(0.6)
		print("MOBILE shot jj_card")
		_ctl_target("JESTERCARD", jcard)
		await _w(1.5)
	print("MOBILE jester card: found=%s selectable=%s picked by a tap=%s" % [jcard != null, jcard.get("_selectable") if jcard != null else false, CharacterRoster.selected_id == "jester"])
	Unlocks.ignore_locks = true
	# ---- 3. Level 174: the film, the fireplace menu, a spar by touch, LEAVE + pick Joker ----
	StoryManager.autoplay = false
	StoryManager.boss_retry = 0
	StoryProgress.current_level = 174
	StoryProgress.jj_hero = ""
	get_tree().change_scene_to_file(StoryManager.ARENA_SCENE)
	await _w(2.0)
	var box: DialogueBox = await _belly_to_choice(60.0)
	if box == null:
		print("MOBILE fire: never reached the menu")
		print("MOBILE done")
		return
	var opts: Array = box._options()
	print("MOBILE fire menu: %d options: %s" % [opts.size(), " / ".join(opts)])
	var rects: Array = box._option_rects(opts.size())
	var vp := get_viewport().get_visible_rect().size
	var inside := true
	for r: Rect2 in rects:
		inside = inside and r.position.x >= 0.0 and r.end.x <= vp.x
	print("MOBILE fire menu fits the screen (%d px wide): %s" % [int(vp.x), inside])
	print("MOBILE shot fire_menu")
	_target("OPTSPAR", (rects[0] as Rect2).get_center())
	var m := get_tree().get_first_node_in_group("story_manager") as StoryManager
	var sparring := await _wait_for(func() -> bool: return m != null and m.wave_text.begins_with("SPAR"), 25.0)
	if not sparring:
		# Still talking (SPAR_START line): tap through it
		for k in 6:
			_target("SCREEN", Vector2(vp.x * 0.5, 120.0))
			await _w(1.0)
			if m.wave_text.begins_with("SPAR"):
				break
	var tcs := get_tree().current_scene.find_child("TouchControls", true, false)
	var foe: Fighter = null
	for f in get_tree().get_nodes_in_group("fighters"):
		if f is BaseEnemy and not (f as Fighter).is_dead:
			foe = f
	print("MOBILE spar: started=%s  touch buttons visible=%s  foe=%s" % [m.wave_text.begins_with("SPAR"), tcs != null and bool(tcs.get("visible")), foe != null])
	await _w(1.0)
	print("MOBILE shot fire_spar")
	if foe != null and tcs != null:
		var atk := Vector2.ZERO
		for b in tcs.get("_buttons"):
			if String(b["action"]) == "punch":
				atk = b["center"]
		var landed := false
		for k in 4:
			(foe as BaseEnemy).set("damage_mult", 0.0)
			foe.global_position = m.player.global_position + Vector2(float(m.player.facing) * 70.0, 0.0)
			var h0: int = foe.hp
			_target("ATTACKBTN", atk)
			await _w(0.9)
			landed = landed or foe.hp < h0
		print("MOBILE spar: ATK by touch hurts Jester=%s" % landed)
		foe.take_damage(9999)                               # Win it quickly
	box = await _belly_to_choice(30.0)
	if box == null:
		print("MOBILE fire: no menu after the spar")
		print("MOBILE done")
		return
	rects = box._option_rects(box._options().size())
	_target("OPTLEAVE", (rects[3] as Rect2).get_center())
	box = await _belly_to_choice(30.0)
	if box != null:
		print("MOBILE leave pick: %s" % " / ".join(box._options()))
		print("MOBILE shot fire_pick")
		rects = box._option_rects(box._options().size())
		_target("OPTJOKER", (rects[1] as Rect2).get_center())
	await _wait_for(func() -> bool: return StoryProgress.jj_hero != "", 20.0)
	print("MOBILE leave: picked by touch = %s  %s" % [StoryProgress.jj_hero, "PASS" if StoryProgress.jj_hero == "joker" else "FAIL"])
	# ---- 4. Level 173: the 70 s slide (right half = jump) ----
	StoryProgress.current_level = 173
	get_tree().change_scene_to_file("res://scenes/CaveSlide.tscn")
	await _w(4.0)
	var sl := get_tree().current_scene
	var c0: float = float(sl.get("clock")) if sl != null else -1.0
	_target("SLIDEJUMP", Vector2(vp.x * 0.8, vp.y * 0.6))
	await _w(0.3)
	print("MOBILE shot slide_jump")
	await _w(2.0)
	print("MOBILE slide 173: clock %.1f -> %.1f (ticking=%s)" % [c0, float(sl.get("clock")), float(sl.get("clock")) < c0])
	print("MOBILE done")


## Taps through the dialogue (and skips a film) until a choice menu is showing. Returns the box or null.
var _used_boxes: Array = []


func _belly_to_choice(secs: float) -> DialogueBox:
	var vp := get_viewport().get_visible_rect().size
	var t := 0.0
	while t < secs:
		var box: DialogueBox = null
		for n in get_tree().root.find_children("*", "CanvasLayer", true, false):
			if n is DialogueBox and is_instance_valid(n) and not bool(n.get("_closed")) and not _used_boxes.has(n.get_instance_id()):
				box = n
		if box != null and not box._options().is_empty() and box._typed():
			await _w(0.4)
			_used_boxes.append(box.get_instance_id())
			return box
		var film := get_tree().root.find_children("*", "", true, false).any(func(n: Node) -> bool: return n is StoryCutscene)
		if box != null or film:
			_target("SCREEN", Vector2(vp.x * 0.5, 120.0))
		await _w(1.0)
		t += 1.0
	return null


## ?soak=phonefree (2026-12-05): the 0e1d7bf / 47d4e5a / a86ff60 features BY TOUCH - a NEED FOR FREEDOM stealth
## level (loadout START, joystick, camera drag, SNEAK, pause II + RESUME), 158's SWITCH, an animated film
## (.ogv) really playing in the browser, the Melachion acquirement screen closed by a tap, and a LAST STRETCH
## level with the Nightmare Lord on your side.
func _run_phone_free() -> void:
	await _w(2.0)
	StoryProgress.load_progress()
	StoryProgress.unlocked_level = maxi(StoryProgress.unlocked_level, 158)
	StoryManager.autoplay = false
	# ---- 1. Stealth level 149 ----
	StoryProgress.current_level = 149
	get_tree().change_scene_to_file("res://scenes/StealthLand.tscn")
	await _w(4.0)
	var land := get_tree().current_scene as StealthLand
	if land == null:
		print("MOBILE stealth: no StealthLand")
	else:
		print("MOBILE shot tnff_loadout")
		var go := _find_button(land, "START THE MISSION")
		print("MOBILE stealth loadout: START button=%s" % (go != null))
		if go != null:
			_ctl_target("START", go)
		await _wait_for(func() -> bool: return land.phase == "play", 10.0)
		print("MOBILE stealth after START tap: phase=%s  agents=%d  people=%d" % [land.phase, land.agents.size(), land.npcs.size()])
		await _w(3.5)
		print("MOBILE shot tnff_play")
		if land.phase == "play":
			for n in land.npcs:
				n.set_process(false)                              # (Nobody spots us while we test the controls)
			var sz := land.hud.get("_painter").size as Vector2
			var p0 := land.active.position
			_target("STICKRIGHT", Vector2(140, sz.y - 140))
			await _w(1.5)
			var let_go := await _wait_for(func() -> bool: return int((land.hud.get("_stick") as Dictionary)["finger"]) == -99, 20.0)
			print("MOBILE stealth joystick let go: %s" % let_go)
			print("MOBILE stealth joystick: moved %.2f m (from %s to %s)  stick finger after=%s cam finger=%s" % [land.active.position.distance_to(p0), p0, land.active.position, (land.hud.get("_stick") as Dictionary)["finger"], land.hud.get("_cam_finger")])
			var yaw0 := land.cam_yaw
			_target("CAMDRAG", Vector2(sz.x * 0.75, sz.y * 0.35))
			await _w(2.5)
			print("MOBILE stealth camera drag: yaw %.2f -> %.2f  turned=%s  stick finger=%s cam finger=%s  moved since=%.2f m" % [yaw0, land.cam_yaw, absf(land.cam_yaw - yaw0) > 0.3, (land.hud.get("_stick") as Dictionary)["finger"], land.hud.get("_cam_finger"), land.active.position.distance_to(p0)])
			print("MOBILE shot tnff_camera")
			await _wait_for(func() -> bool: return int(land.hud.get("_cam_finger")) == -99, 20.0)
			var btns := {}
			for b: Array in land.hud.call("_touch_buttons", sz):
				btns[String(b[0])] = b[2]
			var sn0 := land.active.sneaking
			_target("SNEAKBTN", btns["sneak"])
			await _w(1.5)
			print("MOBILE stealth SNEAK tap: sneaking %s -> %s" % [sn0, land.active.sneaking])
			print("MOBILE shot tnff_sneak")
			_target("PAUSEBTN", btns["pause"])
			await _w(1.5)
			var panel_on: bool = land.hud.get("_panel") != null
			print("MOBILE stealth pause II tap: panel=%s  paused=%s" % [panel_on, get_tree().paused])
			print("MOBILE shot tnff_pause")
			var res := _find_button(land.hud, "RESUME")
			if res != null:
				_ctl_target("RESUME", res)
				await _w(1.5)
			print("MOBILE stealth RESUME tap: panel=%s  paused=%s" % [land.hud.get("_panel") != null, get_tree().paused])
	# ---- 2. 158 Operation: Takedown - the SWITCH button ----
	StoryProgress.current_level = 158
	get_tree().change_scene_to_file("res://scenes/StealthLand.tscn")
	await _w(4.0)
	land = get_tree().current_scene as StealthLand
	if land != null:
		var go2 := _find_button(land, "START THE MISSION")
		if go2 != null:
			_ctl_target("START", go2)
		await _wait_for(func() -> bool: return land.phase == "play", 10.0)
		await _w(3.5)
		var sz2 := land.hud.get("_painter").size as Vector2
		var sw := Vector2.ZERO
		for b: Array in land.hud.call("_touch_buttons", sz2):
			if String(b[0]) == "switch":
				sw = b[2]
		print("MOBILE 158: phase=%s  agents=%d  SWITCH button=%s" % [land.phase, land.agents.size(), sw != Vector2.ZERO])
		var i0 := land.active_i
		if sw != Vector2.ZERO:
			_target("SWITCHBTN", sw)
			await _w(2.0)
		print("MOBILE 158 SWITCH tap: active %d -> %d  switched=%s" % [i0, land.active_i, land.active_i != i0])
		print("MOBILE shot tnff_158")
	# ---- 3. An animated film in the browser (tnff_storm, 14 s) ----
	get_tree().change_scene_to_file(CharacterRoster.MAIN_MENU)
	await _w(2.5)
	var cs := StoryCutscene.new()
	cs.kind = "tnff_storm"
	cs.level = 158
	cs.hero_art = ArchitectArt
	cs.standalone = true
	cs.restore_pause = false
	get_tree().paused = true
	get_tree().root.add_child(cs)
	await _w(1.0)
	var vp := cs.get("_video") as VideoStreamPlayer
	var t0 := vp.stream_position if vp != null else -1.0
	var fps0 := Engine.get_frames_drawn()
	await _w(3.0)
	var tex := vp.get_video_texture() if vp != null else null
	print("MOBILE film tnff_storm: video player=%s  playing=%s  position %.1f -> %.1f s  frame=%s  fps=%.0f" % [vp != null, vp != null and vp.is_playing(), t0, vp.stream_position if vp != null else -1.0, str(tex.get_size()) if tex != null else "none", (Engine.get_frames_drawn() - fps0) / 3.0])
	print("MOBILE shot film_storm")
	for k in 3:
		await _w(2.5)
		print("MOBILE film at %.1f s" % (vp.stream_position if is_instance_valid(vp) else -1.0))
		print("MOBILE shot film_storm_%d" % k)
	var cs_ref: WeakRef = weakref(cs)
	cs = null
	await _wait_for(func() -> bool: return cs_ref.get_ref() == null, 20.0)
	print("MOBILE film ended by itself: gone=%s  game unpaused=%s" % [cs_ref.get_ref() == null, not get_tree().paused])
	# ---- 4. The Melachion acquirement screen, closed by a tap ----
	var acq := AcquireScreen.new()
	acq.mode_num = "015"
	acq.standalone = true
	acq.restore_pause = false
	get_tree().paused = true
	get_tree().root.add_child(acq)
	await _w(3.0)
	print("MOBILE shot melachion")
	_target("ANYWHERE", Vector2(640, 360))
	await _w(2.5)
	print("MOBILE melachion after a tap: gone=%s  game unpaused=%s" % [not is_instance_valid(acq), not get_tree().paused])
	get_tree().paused = false
	# ---- 5. A Last Stretch level (139) with the partner + the Nightmare Lord ----
	StoryProgress.current_level = 139
	StoryManager.boss_retry = 0
	get_tree().change_scene_to_file(StoryManager.ARENA_SCENE)
	await _w(1.0)
	var ok := false
	for i in 30:                                                   # (Story talk first: tap through it like a player)
		await _w(1.5)
		if CombatManager.fight_active and not get_tree().paused:
			ok = true
			break
		if i == 3:
			print("MOBILE shot ls_139_start")
		if i >= 3:
			_target("ANYWHERE", Vector2(640, 360))
	print("MOBILE last stretch 139: waited %s  paused=%s fight_active=%s" % [ok, get_tree().paused, CombatManager.fight_active])
	var m := get_tree().get_first_node_in_group("story_manager") as StoryManager
	var friends: Array = []
	for f in get_tree().get_nodes_in_group("fighters"):
		if f is Fighter and not (f is BaseEnemy):
			friends.append(String(f.name))
	print("MOBILE last stretch 139: fight=%s  manager=%s  friendly fighters=%s" % [ok, m != null, friends])
	await _w(2.0)
	print("MOBILE shot ls_139")
	print("MOBILE done")


## ?soak=maps (2026-12-05): still frames of maps for comparing the MAP SURFACE DETAIL (MapDetail.gd; add
## &nomapdetail for the plain look): the Versus Test Arena, then Story maps built bare (backdrop + floor +
## left wall, no fighters). Prints "MOBILE shot map_<id>".
func _run_maps() -> void:
	await _w(2.0)
	ArenaManager.p1_cpu = true
	ArenaManager.selected_arena = "test"
	CharacterRoster.selected_id = "warrior"
	CharacterRoster.opponent_id = "architect"
	get_tree().change_scene_to_file("res://Main.tscn")
	await _w(4.0)
	get_tree().paused = true
	await _w(0.5)
	print("MOBILE shot map_versus")
	await _w(1.5)
	get_tree().paused = false
	get_tree().unload_current_scene()
	await _w(0.5)
	var keys := ["wastes", "geode", "enlightened", "sewers", "throne", "spider_lair", "thornwood", "ruins"]
	if String(JavaScriptBridge.eval("window.location.search", true)).contains("belly"):
		keys = ["belly_sewer_end", "belly_stomach", "belly_fire", "belly_halls"]     # (&belly: the Belly maps)
	for key in keys:
		var m: Dictionary = StoryLevels.MAPS.get(key, {})
		var root := Node2D.new()
		get_tree().root.add_child(root)
		var hb := HellBackground.new()
		hb.theme = String(m.get("bg", "surface"))
		root.add_child(hb)
		var g := ArenaGround.new()
		g.width = 2400.0
		g.solid = bool(m.get("solid", false))
		g.ground_theme = int(m.get("ground", 2))
		root.add_child(g)
		var hw := float(m.get("half_width", 800.0))
		var wl := CaveWall.new()
		wl.side = -1
		wl.style = String(m.get("walls", "lava"))
		wl.position = Vector2(-hw, 0)
		root.add_child(wl)
		var cam := Camera2D.new()
		cam.position = Vector2(-hw + 520.0, -220.0)
		root.add_child(cam)
		cam.make_current()
		await _w(1.5)
		print("MOBILE shot map_" + key)
		await _w(1.5)
		root.queue_free()
		await _w(0.3)
	print("MOBILE done")


## ?soak=art (2026-12-05): the SAME still frame for comparing character art (add &nodetail for the
## pixel shader without its SURFACE DETAIL): the Warrior and the Architect, then rows of enemies, frozen
## and zoomed in. Prints "MOBILE shot art_<n>" for the screenshot driver.
func _run_art() -> void:
	await _w(2.0)
	ArenaManager.p1_cpu = false
	ArenaManager.selected_arena = "test"
	CharacterRoster.selected_id = "warrior"
	CharacterRoster.opponent_id = "architect"
	get_tree().change_scene_to_file("res://Main.tscn")
	await _w(4.0)
	var am := get_tree().get_first_node_in_group("arena_manager") as ArenaManager
	var rows := [["stray", "tribe_hunter", "guard_shield", "husk"], ["masker", "saint_warrior", "forge_worker", "lava_goblin"],
		["pelt_cultist", "counselor", "tiger_cub", "warrior_a_spear"]]
	for r in rows.size():
		var made: Array = []
		var base := am.p1.global_position
		for i in (rows[r] as Array).size():
			var e := StoryLevels.make_enemy(String(rows[r][i]))
			if e == null:
				continue
			get_tree().current_scene.add_child(e)
			e.global_position = base + Vector2(170.0 + 115.0 * i, 0)
			e.process_mode = Node.PROCESS_MODE_DISABLED            # Frozen at once: the same frame every run
			made.append(e)
		am.p2.global_position = base + Vector2(-110, 0)
		await _w(1.2)
		for e in made:
			(e as Node).process_mode = Node.PROCESS_MODE_DISABLED
		var cam := get_viewport().get_camera_2d()
		get_tree().paused = true
		await _w(0.3)
		if cam != null:
			cam.global_position = base + Vector2(200, -70)
			cam.zoom = Vector2(2.4, 2.4)
		await _w(0.8)
		print("MOBILE shot art_%d" % r)
		await _w(1.5)
		get_tree().paused = false
		for e in made:
			(e as Node).queue_free()
		await _w(0.5)
	print("MOBILE done")


## ?soak=looks: the three OUTLINE families on screen (buttons / a notification / a dialogue choice).
func _run_looks() -> void:
	await _w(2.0)
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
	await _w(2.5)
	AchievementToast.show_achievement(Achievements.get_def(Achievements.ULTIMATE))
	Daily._toast("+20 MARKS")
	await _w(1.2)
	print("MOBILE shot notice")
	await _w(4.0)
	DialogueBox.play(get_tree().current_scene, [["warrior", "Which way now?", ["LEFT PATH", "RIGHT PATH"]]])
	await _w(3.5)
	print("MOBILE shot dialogue")
	await _w(1.5)
	get_tree().paused = false
	# Models + attack wind-up (2026-11-24)
	ArenaManager.p1_cpu = true
	ArenaManager.selected_arena = "test"
	CharacterRoster.selected_id = "warrior"
	CharacterRoster.opponent_id = "technician"
	get_tree().change_scene_to_file("res://Main.tscn")
	await _w(2.0)
	print("MOBILE shot models")
	await _w(1.0)
	var shots := 0
	for i in 1200:
		await get_tree().physics_frame
		for f in get_tree().get_nodes_in_group("fighters"):
			if f is Fighter and (f as Fighter).startup_progress() > 0.8 and shots < 2:
				Engine.time_scale = 0.0
				print("MOBILE shot windup_%d" % shots)
				await _w(1.2)
				Engine.time_scale = 1.0
				shots += 1
				await _w(1.0)
				break
		if shots >= 2:
			break
	print("MOBILE done")


func _run_hunt() -> void:
	await _w(2.0)
	StoryProgress.load_progress()
	StoryManager.autoplay = true
	for n in [82, 93, 86, 90, 95, 96, 100, 101, 110]:
		StoryProgress.unlocked_level = maxi(StoryProgress.unlocked_level, n)
		StoryProgress.current_level = n
		var has_boss := String(StoryLevels.get_level(n).get("boss", "")) != ""
		StoryManager.boss_retry = n if has_boss and not (StoryLevels.get_level(n).get("waves", []) as Array).is_empty() else 0
		get_tree().change_scene_to_file(StoryManager.ARENA_SCENE)
		await _w(9.0 if has_boss else 6.0)
		print("MOBILE shot hunt_%d" % n)
		await _w(4.0 if n == 95 else 1.0)
		if n == 95:
			print("MOBILE shot hunt_95b")
		await _w(1.0)
	StoryManager.autoplay = false
	print("MOBILE done")


## Solves a XANXXE puzzle the way a player does: real taps on its pieces.
func _solve_by_taps(pz: XanxxePuzzle) -> void:
	match pz.kind:
		"sequence":
			while is_instance_valid(pz) and pz._show_i >= 0:
				await _w(0.3)
			for g in pz._seq.duplicate():
				_ctl_target("PIECE", pz._btns[g])
				await _w(1.0)
		"infect":
			var start: Array[bool] = pz._cells.duplicate()
			for mask in 512:
				var cells: Array[bool] = start.duplicate()
				for i in 9:
					if mask & (1 << i):
						var r := floori(i / 3.0)
						var c := i % 3
						for d: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
							if r + d.y >= 0 and r + d.y < 3 and c + d.x >= 0 and c + d.x < 3:
								cells[(r + d.y) * 3 + c + d.x] = not cells[(r + d.y) * 3 + c + d.x]
				if not (false in cells):
					for i in 9:
						if mask & (1 << i):
							_ctl_target("PIECE", pz._btns[i])
							await _w(1.0)
					return
		"align":
			for i in 3:
				var n := (4 - pz._dial[i]) % 4
				for k in n:
					_ctl_target("PIECE", pz._btns[i])
					await _w(1.0)


## The XANXXE code typed in the CODE box -> the red panel: tap its 3 items -> corruption -> Madness.
func _mobile_xanxxe() -> void:
	await _w(2.0)
	var code := _find_button(get_tree().current_scene, "CODE")
	if code == null:
		print("MOBILE xanxxe: no CODE button")
		return
	_ctl_target("CODE", code)
	if not await _wait_for(func() -> bool: return get_tree().current_scene.find_children("*", "CodePanel", true, false).size() > 0, 15.0):
		return
	var cp := get_tree().current_scene.find_children("*", "CodePanel", true, false)[0] as CodePanel
	_ctl_target("CODEFIELD", cp._edit)
	if not await _wait_for(func() -> bool: return get_tree().root.get_node_or_null("XanxxePanel") != null, 20.0):
		print("MOBILE xanxxe panel: NOT OPENED")
		return
	await _w(0.8)
	print("MOBILE shot xanxxe")
	var xp := get_tree().root.get_node_or_null("XanxxePanel") as XanxxePanel
	for b in xp._buttons:                                       # Each line opens a PUZZLE: solve it with taps
		_ctl_target("XITEM", b)
		await _w(1.4)
		var pz: XanxxePuzzle = null
		for c in xp.get_children():
			if c is XanxxePuzzle:
				pz = c
		if pz == null:
			print("MOBILE xanxxe: no puzzle opened")
			continue
		var kind := pz.kind
		print("MOBILE puzzle %s open" % kind)
		await _solve_by_taps(pz)
		await _w(1.5)
		print("MOBILE puzzle %s solved=%s" % [kind, not is_instance_valid(pz)])
	await _w(4.0)
	print("MOBILE shot xanxxe_corrupt")
	await _wait_for(func() -> bool: return Madness.unlocked, 15.0)
	print("MOBILE xanxxe -> madness unlocked=%s" % Madness.unlocked)


## The Story board's STORY | MADNESS switch -> the Madness board -> tap level 1 -> it plays.
func _mobile_madness() -> void:
	get_tree().change_scene_to_file(StoryManager.STORY_MENU)
	await _w(3.0)
	var sw := _find_button(get_tree().current_scene, "MADNESS")
	print("MOBILE madness switch on the Story board=%s" % (sw != null))
	if sw == null:
		return
	_ctl_target("MADSWITCH", sw)
	if not await _wait_for(func() -> bool: return get_tree().current_scene != null and get_tree().current_scene.scene_file_path == Madness.BOARD_SCENE, 15.0):
		print("MOBILE madness board: NOT OPENED")
		return
	await _w(1.5)
	print("MOBILE shot madness_board")
	var tiles: Array = get_tree().current_scene.get("_tiles")
	_ctl_target("MADLEVEL1", tiles[0])
	var ok: bool = await _wait_for(func() -> bool:
		var sm := get_tree().get_first_node_in_group("story_manager") as StoryManager
		return sm != null and sm.level_number == Madness.FIRST, 20.0)
	await _w(5.0)
	var tinted := false
	for f in get_tree().get_nodes_in_group("fighters"):
		if f is BaseEnemy and (f as BaseEnemy).pixel_group != null and (f as BaseEnemy).pixel_group.modulate == Madness.TINT:
			tinted = true
	print("MOBILE madness level 1 playing=%s  enemies black+red=%s  dark sound=%s  glitch filter=%s" % [ok, tinted,
		SoundManager.madness, get_tree().get_nodes_in_group("madness_filter").size() > 0])
	print("MOBILE shot madness_level")
	await _w(1.0)


## More console commands, each typed through the phone's input box.
func _mobile_console_cmds(rc: RedConsole) -> void:
	var me: Fighter = null
	for f in get_tree().get_nodes_in_group("fighters"):
		if (f as Fighter).slot == 1:
			me = f
	print("MOBILE console under Madness refused 'hi'=%s" % (is_instance_valid(rc) and rc._log.get_parsed_text().contains("XANXXE>")))
	for cmd in ["normalize", "#s001", "#s002", "#s003", "normalize"]:
		if not is_instance_valid(rc):
			return
		var seen := rc._log.get_parsed_text().count("> " + cmd)          # (Wait for THIS one: normalize runs twice)
		_ctl_target("CONSOLEFIELD", rc._edit)
		await _wait_for(func() -> bool: return is_instance_valid(rc) and rc._log.get_parsed_text().count("> " + cmd) > seen, 20.0)
		await _w(0.15)
		print("MOBILE %s sounds playing: %s" % [cmd, ", ".join(_playing_sounds())])
		await _w(0.35)
		match cmd:
			"#s001":
				print("MOBILE #s001 black ghost=%s" % (me is ControlledFighter and (me as ControlledFighter).console_onslaught))
			"#s002":
				print("MOBILE #s002 clones=%d" % get_tree().get_nodes_in_group("console_clone").size())
			"#s003":
				print("MOBILE #s003 blind=%s" % (get_tree().root.get_node_or_null("ConsoleBlind") != null))
				print("MOBILE shot blind")
			"normalize":
				print("MOBILE after typing 5 commands: pause menu popped up by itself=%s" % PauseMenu.is_open)
				print("MOBILE normalize: clones=%d blind=%s madness=%s" % [get_tree().get_nodes_in_group("console_clone").size(),
					get_tree().root.get_node_or_null("ConsoleBlind") != null, Madness.unlocked])
	if is_instance_valid(rc):
		_ctl_target("CONSOLEFIELD", rc._edit)                     # 'rotor': the picture
		if await _wait_for(func() -> bool: return get_tree().root.get_node_or_null("RotorPicture") != null, 20.0):
			await _w(1.0)
			print("MOBILE rotor picture up=true")
			print("MOBILE shot rotor")
			await _w(3.0)


## Names of the sound files playing right now (SoundManager's players), e.g. "console_gunshot".
func _playing_sounds() -> PackedStringArray:
	var out: PackedStringArray = []
	for n in SoundManager.find_children("*", "AudioStreamPlayer", true, false):
		var ap := n as AudioStreamPlayer
		if ap.playing and ap.stream != null and ap.stream.resource_path != "":
			out.append(ap.stream.resource_path.get_file().get_basename())
	return out


## 2026-11-23 features, by taps: DAILY (+ buying a palette), PLAY ONLINE, Boss Rush DAILY RUN.
func _mobile_new_menus() -> void:
	get_tree().change_scene_to_file(CharacterRoster.MAIN_MENU)
	await _w(3.0)
	Daily.load_data()
	Daily.marks = 200
	Daily.save_data()
	var db := _find_button(get_tree().current_scene, "DAILY")
	print("MOBILE daily button=%s" % (db != null))
	if db != null:
		_ctl_target("DAILY", db)
		if await _wait_for(func() -> bool: return get_tree().current_scene.scene_file_path.ends_with("DailyMenu.tscn"), 10.0):
			await _w(1.5)
			print("MOBILE shot daily")
			var buy: Button = null
			for b in get_tree().current_scene.find_children("*", "Button", true, false):
				if (b as Button).text.begins_with("CRIMSON"):
					buy = b
			if buy != null:
				_ctl_target("BUY", buy)
				await _wait_for(func() -> bool: return Daily.owned.has("crimson"), 8.0)
			print("MOBILE daily shop: bought crimson=%s marks left=%d" % [Daily.owned.has("crimson"), Daily.marks])
			_ctl_target("BACK", _find_button(get_tree().current_scene, "BACK"))
			await _wait_for(func() -> bool: return get_tree().current_scene.scene_file_path == CharacterRoster.MAIN_MENU, 8.0)
	await _w(1.5)
	var ob := _find_button(get_tree().current_scene, "PLAY ONLINE")
	print("MOBILE play online button=%s" % (ob != null))
	if ob != null:
		_ctl_target("ONLINE", ob)
		var ok: bool = await _wait_for(func() -> bool: return get_tree().current_scene.scene_file_path.ends_with("OnlineMenu.tscn"), 10.0)
		await _w(1.5)
		print("MOBILE online menu open=%s  quickplay button=%s" % [ok, _find_button(get_tree().current_scene, "QUICKPLAY VERSUS") != null])
		print("MOBILE shot online")
		_ctl_target("BACK", _find_button(get_tree().current_scene, "BACK"))
		await _wait_for(func() -> bool: return get_tree().current_scene.scene_file_path == CharacterRoster.MAIN_MENU, 8.0)
	await _w(1.5)
	var rb := _find_button(get_tree().current_scene, "BOSS RUSH")
	if rb != null:
		_ctl_target("RUSH", rb)
		await _wait_for(func() -> bool: return get_tree().current_scene.scene_file_path == BossRush.MENU_SCENE, 10.0)
		await _w(1.5)
		print("MOBILE boss rush DAILY RUN button=%s" % (_find_button(get_tree().current_scene, "DAILY RUN") != null))
		print("MOBILE shot rush")


## A weapon pickup used with the touch ATTACK button, then PHOTO MODE from the pause menu.
func _mobile_weapons_photo() -> void:
	ArenaManager.p1_cpu = false
	ArenaManager.selected_arena = "test"
	CharacterRoster.selected_id = "warrior"
	CharacterRoster.opponent_id = "architect"
	get_tree().change_scene_to_file("res://Main.tscn")
	await _w(4.0)
	var am := get_tree().get_first_node_in_group("arena_manager") as ArenaManager
	var tc := get_tree().current_scene.find_child("TouchControls", true, false)
	if am == null or tc == null:
		print("MOBILE weapons: no fight / no touch controls")
		return
	var pk := WeaponDrops.Pickup.new()
	pk.weapon = "HALBERD"
	am.add_child(pk)
	pk.floor_y = am.p1.global_position.y
	pk.global_position = Vector2(am.p1.global_position.x, pk.floor_y - 30.0)
	await _w(1.2)
	var held := am.p1.get_node_or_null("HeldWeapon")
	print("MOBILE weapon picked up=%s" % (held != null))
	print("MOBILE shot weapon")
	var atk := Vector2.ZERO
	for btn in tc.get("_buttons"):
		if String(btn["action"]) == "punch":
			atk = btn["center"]
	for i in 5:
		_target("ATTACKBTN", atk)
		await _w(1.3)
	print("MOBILE after 5 ATK taps: weapon thrown (hand empty)=%s" % (am.p1.get_node_or_null("HeldWeapon") == null))
	for btn in tc.get("_buttons"):
		if String(btn["id"]) == "menu":
			_target("PAUSE", btn["center"])
	if not await _wait_for(func() -> bool: return PauseMenu.is_open, 10.0):
		print("MOBILE photo: pause menu did not open")
		return
	await _w(0.6)
	var ph := _find_button(get_tree().root, "PHOTO")
	print("MOBILE pause PHOTO button=%s" % (ph != null))
	if ph == null:
		return
	_ctl_target("PHOTO", ph)
	if not await _wait_for(func() -> bool: return get_tree().root.get_node_or_null("PhotoMode") != null, 10.0):
		print("MOBILE photo mode: NOT OPENED")
		return
	await _w(0.8)
	var pm := get_tree().root.get_node_or_null("PhotoMode") as PhotoMode
	var cam := get_viewport().get_camera_2d()
	var z0 := cam.zoom.x
	_ctl_target("ZOOMIN", _find_button(pm, "+"))
	await _w(1.2)
	_ctl_target("HUD", _find_button(pm, "HUD"))
	await _w(1.2)
	print("MOBILE photo mode: zoom %.2f -> %.2f  hud hidden=%s" % [z0, cam.zoom.x, pm._hud_hidden])
	print("MOBILE shot photo")
	_ctl_target("SAVE", _find_button(pm, "SAVE"))
	await _w(2.0)
	print("MOBILE photo saved=%s" % Achievements.is_unlocked("photo_first"))
	_ctl_target("EXIT", _find_button(pm, "EXIT"))
	await _w(1.5)
	print("MOBILE photo mode closed=%s game running=%s" % [get_tree().root.get_node_or_null("PhotoMode") == null, not get_tree().paused])


## Rotor Mode on a phone: P1 is Rotor, the touch ATTACK button = Bite.
func _mobile_rotor_mode() -> void:
	SecretCodes.toggle("rotor_mode", get_tree())
	ArenaManager.p1_cpu = false
	CharacterRoster.opponent_id = ""
	get_tree().change_scene_to_file("res://Main.tscn")
	await _w(4.0)
	var am := get_tree().get_first_node_in_group("arena_manager") as ArenaManager
	var tc := get_tree().current_scene.find_child("TouchControls", true, false)
	print("MOBILE rotor mode: P1 is Rotor=%s" % (am != null and am.p1 is Rotor))
	if tc != null and am != null and am.p1 is Rotor:
		for btn in tc.get("_buttons"):
			if String(btn["action"]) == "punch":
				_target("ATTACKBTN", btn["center"])
		var bit: bool = await _wait_for(func() -> bool: return (am.p1 as BaseEnemy).current != null and (am.p1 as BaseEnemy).current == (am.p1 as BaseEnemy).patterns[0], 10.0)
		print("MOBILE rotor mode: touch ATTACK -> Bite=%s" % bit)
	SecretCodes.toggle("rotor_mode", get_tree())


## The Abandoned Town (level 81) loads on a phone, through the loading screen.
func _mobile_town() -> void:
	StoryProgress.current_level = 81
	LoadingScreen.goto(get_tree(), "res://scenes/TownLand.tscn", "LEVEL 81", "THE ABANDONED TOWN")
	var ok: bool = await _wait_for(func() -> bool: return get_tree().current_scene != null and get_tree().current_scene.scene_file_path.ends_with("TownLand.tscn"), 30.0)
	await _w(6.0)
	var people := 0
	if ok:
		for n in [get_tree().current_scene] + get_tree().current_scene.find_children("*", "", true, false):
			var pp: Variant = n.get("_people")
			if pp is Dictionary:
				people = (pp as Dictionary).size()
				break
	print("MOBILE abandoned town loaded=%s  people=%d  pause menu popped up by itself=%s" % [ok, people, PauseMenu.is_open])
	if not ok:
		return
	print("MOBILE shot town")
	await _w(1.0)


func _run_mobile_inner() -> void:
	await _w(2.5)
	# 0) MAIN MENU: the CODE button -> the code window -> type B0gT3ster (the browser's input)
	var code := _find_button(get_tree().current_scene, "CODE")
	print("MOBILE menu ready  code_button=%s" % (code != null))
	if code != null:
		_ctl_target("CODE", code)
		var opened: bool = await _wait_for(func() -> bool: return get_tree().current_scene.find_children("*", "CodePanel", true, false).size() > 0, 15.0)
		if opened:
			var cp := get_tree().current_scene.find_children("*", "CodePanel", true, false)[0] as CodePanel
			_ctl_target("CODEFIELD", cp._edit)
			await _wait_for(func() -> bool: return SecretCodes.bug_tester, 20.0)
			print("MOBILE code typed -> bug tester %s" % ("ON" if SecretCodes.bug_tester else "OFF"))
			await _w(1.0)
			if is_instance_valid(cp) and cp._close.visible:
				_ctl_target("CLOSE", cp._close)                        # The player taps CLOSE (a tap, not a key)
				var shut: bool = await _wait_for(func() -> bool: return get_tree().current_scene.find_children("*", "CodePanel", true, false).is_empty(), 10.0)
				print("MOBILE code window CLOSE tapped -> closed=%s" % shut)
			if SecretCodes.bug_tester:
				SecretCodes.toggle("bug_tester", get_tree())
	await _mobile_xanxxe()
	await _mobile_madness()
	# 1) VERSUS vs the Dummy with touch controls: tap II -> pause menu -> CONSOLE -> type 'hi'
	ArenaManager.p1_cpu = false
	ArenaManager.selected_arena = "test"
	CharacterRoster.selected_id = "warrior"
	CharacterRoster.opponent_id = ""
	get_tree().change_scene_to_file("res://Main.tscn")
	await _w(4.0)
	var tc := get_tree().current_scene.find_child("TouchControls", true, false)
	print("MOBILE fight ready  touch_controls=%s" % (tc != null))
	if tc != null:
		for btn in tc.get("_buttons"):
			if String(btn["id"]) == "menu":
				print("MOBILE pause button radius=%.0f" % float(btn["r"]))
				_target("PAUSE", btn["center"])
		if await _wait_for(func() -> bool: return PauseMenu.is_open, 15.0):
			print("MOBILE pause menu open")
			await _w(0.6)
			var con := _find_button(get_tree().root, "CONSOLE")
			print("MOBILE console button=%s" % (con != null))
			if con != null:
				_ctl_target("CONSOLEBTN", con)
				if await _wait_for(func() -> bool: return get_tree().root.get_node_or_null("RedConsole") != null, 15.0):
					print("MOBILE console open")
					await _w(0.4)
					var rc := get_tree().root.get_node_or_null("RedConsole") as RedConsole
					_ctl_target("CONSOLEFIELD", rc._edit)
					await _wait_for(func() -> bool: return is_instance_valid(rc) and rc._log.get_parsed_text().contains("> hi"), 20.0)
					await _mobile_console_cmds(rc)
					if is_instance_valid(rc):
						print("MOBILE console log: " + rc._log.get_parsed_text().strip_edges().replace("\n", " | "))
						rc.close()
	await _mobile_rotor_mode()
	await _mobile_town()
	await _mobile_new_menus()
	await _mobile_weapons_photo()
	# 2) THE RESULTS SCREEN: CPU vs CPU, the opponent knocked out -> swipe up -> does it scroll?
	ArenaManager.p1_cpu = true
	CharacterRoster.opponent_id = "architect"
	get_tree().change_scene_to_file("res://Main.tscn")
	await _w(3.0)
	for i in 30:
		for f in get_tree().get_nodes_in_group("fighters"):
			if f is Fighter and (f as Fighter).slot == 2 and not (f as Fighter).is_dead:
				(f as Fighter).take_damage(9999)
		await _w(0.5)
		if get_tree().current_scene.find_child("ResultsScroll", true, false) != null:
			break
	ArenaManager.p1_cpu = false
	var sc := get_tree().current_scene.find_child("ResultsScroll", true, false) as ScrollContainer
	if sc == null:
		print("MOBILE results: NONE")
		return
	await _w(1.5)
	var bar := sc.get_v_scroll_bar()
	print("MOBILE results ready  max_scroll=%d" % int(bar.max_value - bar.page))
	_target("SWIPE", sc.get_global_rect().get_center())
	await _w(8.0)
	print("MOBILE results scroll after swipe=%d" % sc.scroll_vertical)
	var mm := _find_button(get_tree().current_scene, "MAIN MENU")
	if mm != null:
		var r := mm.get_global_rect()
		print("MOBILE main menu button visible=%s" % (r.end.y - float(sc.scroll_vertical) <= get_viewport().get_visible_rect().size.y + 1.0 or r.end.y <= get_viewport().get_visible_rect().size.y))
	print("MOBILE done")

func _run() -> void:
	var q: Variant = JavaScriptBridge.eval("window.location.search", true)
	if q is String and String(q).contains("nomapdetail"):
		MapDetail.on = false
		MapDetail.refresh()
	if q is String and String(q).contains("nodetail"):
		PixelArt.detail_on = false                             # (Compare the art with / without SURFACE DETAIL)
	if q is String and String(q).contains("soak=maps"):
		await _run_maps()
		return
	if q is String and String(q).contains("soak=art"):
		await _run_art()
		return
	if q is String and String(q).contains("soak=looks"):
		await _run_looks()
		return
	if q is String and String(q).contains("soak=truehunt"):
		await _run_truehunt()
		return
	if q is String and String(q).contains("soak=phonefree"):
		await _run_phone_free()
		return
	if q is String and String(q).contains("soak=films"):
		await _run_films()
		return
	if q is String and String(q).contains("soak=music"):
		await _run_music()
		return
	if q is String and String(q).contains("soak=backup"):
		await _run_backup()
		return
	if q is String and String(q).contains("soak=phoneall"):
		await _run_phone_all()
		return
	if q is String and String(q).contains("soak=phonebelly"):
		await _run_phone_belly()
		return
	if q is String and String(q).contains("soak=phonenew"):
		await _run_phone_new()
		return
	if q is String and String(q).contains("soak=mobile"):
		await _run_mobile()
		return
	if q is String and String(q).contains("soak=shots"):
		await _run_shots()
		return
	if q is String and String(q).contains("soak=netguest"):
		await _run_netguest(String(q))
		return
	if q is String and String(q).contains("soak=madui"):
		await _run_madui()
		return
	if q is String and String(q).contains("soak=hunt"):
		await _run_hunt()
		return
	if q is String and String(q).contains("soak=perfbellysplit"):
		await _run_perf_belly_split()
		return
	if q is String and String(q).contains("soak=bakeshots"):
		await _run_bake_shots()
		return
	if q is String and String(q).contains("soak=perfmenu"):
		await _run_perf_menu()
		return
	if q is String and String(q).contains("soak=perfsplit"):
		await _run_perf_split()
		return
	if q is String and String(q).contains("soak=perfrhythm"):
		await _run_perf_rhythm()
		return
	if q is String and String(q).contains("soak=perfweb"):
		await _run_perf_web()
		return
	if q is String and String(q).contains("soak=perfextras"):
		await _run_perf_extras()
		return
	if q is String and String(q).contains("soak=perfbelly"):
		await _run_perf_belly()
		return
	if q is String and String(q).contains("soak=perfth"):
		await _run_perf_th()
		return
	if q is String and String(q).contains("soak=perf"):
		await _run_perf()
		return
	await _w(3.0)
	await _log("start")
	var fighters := ["warrior", "architect", "firelord", "enlightened", "mimic", "anti", "technician"]
	var levels := [6, 26, 45, 62, 50, 36]
	for lap in laps:
		print("SOAK ---- lap %d ----" % (lap + 1))
		await _scene("res://scenes/MainMenu.tscn", 3.0, "L%d main menu" % (lap + 1))
		await _scene("res://scenes/CharacterSelect.tscn", 3.0, "L%d character select" % (lap + 1))
		await _scene("res://scenes/AchievementsMenu.tscn", 5.0, "L%d achievements" % (lap + 1))
		await _scene("res://scenes/MapCatalogue.tscn", 8.0, "L%d map catalogue" % (lap + 1))
		ArenaManager.p1_cpu = true
		ArenaManager.selected_arena = "test"
		CharacterRoster.selected_id = fighters[(lap * 2) % fighters.size()]
		CharacterRoster.opponent_id = fighters[(lap * 2 + 1) % fighters.size()]
		await _scene("res://Main.tscn", 25.0, "L%d versus" % (lap + 1))
		ArenaManager.p1_cpu = false
		await _scene("res://scenes/StoryMenu.tscn", 4.0, "L%d story board" % (lap + 1))
		StoryManager.autoplay = true
		StoryProgress.current_level = levels[lap % levels.size()]
		await _scene(StoryManager.ARENA_SCENE, 25.0, "L%d story level %d" % [lap + 1, levels[lap % levels.size()]])
		StoryManager.autoplay = false
		StoryProgress.current_level = [63, 67, 71][lap % 3]
		var world: String = ["res://scenes/DemiLand.tscn", "res://scenes/CraterLand.tscn", "res://scenes/OrdLand.tscn"][lap % 3]
		await _scene(world, 15.0, "L%d open world" % (lap + 1))
		await _scene("res://scenes/BossRushMenu.tscn", 2.0, "L%d boss rush menu" % (lap + 1))
	print("SOAK DONE")
