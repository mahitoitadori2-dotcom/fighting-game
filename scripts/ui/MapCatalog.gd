class_name MapCatalog
extends RefCounted
## EVERY MAP in the game, for Versus fights and the Map Catalogue screen:
##   * the 2 Versus arenas (Test Arena, Void Arena)
##   * every Story Mode map from Colosseums 1-5 (StoryLevels.MAPS), played in Versus through
##     one generic scene (StoryMapArena.tscn + VersusMap.gd: backdrop, floor, fog). In Versus
##     they are floating islands (no cave walls), so you can still be knocked off.
## Near-duplicate Story maps (same look, only different music) are left out, and so is everything of
## MADNESS (its own secret part).
## EXTRA: Story places that no level names as its "map" but that you DO see in Story Mode - the regions
## of the Terra Ordinariorum open world, the Nightmare's Cave under the Abandoned Town, and the Sun
## Peak collapsing in the Colosseum 5 finale. Each goes right after the map it belongs to.
##
## Arena entry: {id, name, scene, desc, source, map (story key or ""), bg (optional: a backdrop other
## than the map's own)}

const STORY_SCENE := "res://scenes/StoryMapArena.tscn"
const SKIP := ["magma_stair", "rune_gallery"]          # Same look as "blasphemy" / "golem_hall"

## Short description of each Story map (shown in the catalogue and on the menu).
const DESC := {
	"wastes": "A burning wasteland: blood-red sky, ash clouds, an erupting volcano.",
	"geode": "A cavern of giant amethyst geodes glowing violet.",
	"hive": "The Kharleming nest: scrap heaps, cables, blinking cyan eyes.",
	"lair": "Deep caves with lava falls and rock pillars.",
	"lab": "The Blinded Lord's laboratory: glass chambers and toxic green tubes.",
	"elevator": "A steel elevator platform rising up a shaft out of hell.",
	"enlightened": "Home of the Enlightened Ones: white marble, gold domes, a huge sun.",
	"sewers": "Brick tunnels, pipes of dirty water and green fog.",
	"blasphemy": "Blasphemy Caeser's volcanic temple, a serpent skeleton coiled around it.",
	"throne": "An empty throne room on fire, smoke under the ceiling.",
	"architectium": "The Minor Architectium: stone workshops, cranes and turning gears.",
	"workshop": "The Blast Workshop: furnaces and molten metal.",
	"golem_hall": "The Architect's runic stone hall.",
	"dark_cave": "An overground dark cave lit by a dim light from its mouth.",
	"void": "Nothing but dark and a floor of bones.",
	"altar": "A glowing altar of light alone in the void.",
	"spider_lair": "Webs everywhere and victims hanging in cocoons.",
	"thornwood": "A dead forest of black thorns under a red sky.",
	"ruins": "Broken temples and aqueducts under a huge pale moon.",
	"foothills": "Snowy mountain slopes, the glowing peak far above.",
	"silk_loom": "The Child Wielding Needle's attic of giant spools and silk.",
	"mirror_hall": "The Brothers' perfectly symmetrical black-and-white hall.",
	"beast_den": "The Animal Lord's den of hides and bones.",
	"gallows": "The Executor's gallows under a blood moon, purple fog.",
	"world_tree": "Mother Nature's giant world tree in four seasons at once.",
	"ash_cathedral": "The False God's black cathedral with a burning altar.",
	"satan_cave": "Satan's mountain cave of lava and a throne of horns.",
	"sun_peak": "The Sun Peak, above the clouds in blinding light.",
	# The Enlightened Chase
	"golden_dunes": "The Golden Dunes: a gold desert at noon, caravan tracks and obelisks with his face.",
	"pilgrim_road": "The Pilgrim Road: a paved road between giant golden statues of the Enlightened One.",
	"glass_oasis": "The Glass Oasis: palms of golden glass and mirror-still water.",
	"prime_sanctum": "The Gong Sanctum: the First Prime's ring of giant gongs and incense smoke.",
	"sky_reliquary": "The Sky Reliquary: above golden clouds, the Enlightened One's hoard floating around him.",
	# Boss extensions
	"crypts": "The Caeser's crypts: serpent idols, bone niches and candles under the arena.",
	"caeser_tomb": "The Caeser's Tomb: a broken coffin under a ribcage of serpent bones.",
	"saint_rocks": "The Saint Rocks: a sanctuary of living rock and golden runes high above the Golem's Hall.",
	"saint_sanctum": "The Saint Sanctum: runes and Architect metal, where the Golem was rebuilt.",
	"deep_void": "Deeper into the Void: webs, hanging cocoons and crawling victims.",
	"horrid_nest": "The Horrid Nest: a web cathedral full of white eyes in the dark.",
	"reactor_waste": "The radioactive wasteland around the exploded reactor.",
	"reactor_core": "The Reactor Core: a melted reactor glowing green.",
	"the_forge": "The Forge: catwalks, coal chutes, ovens and rivers of molten metal.",
	"forge_heart": "The Heart of the Forge: a giant crucible of molten metal.",
	# DemiLand (one open world, five regions)
	"demi_plains": "DemiLand - the Dead Plains: flat ash fields, dead forests, broken mountains under a dark sky.",
	"demi_village": "DemiLand - the Tribe Village: huts on a hill, smoke columns and totems of the primitive people.",
	"demi_ravine": "DemiLand - the Tiger Ravine: cliff walls, orange dust and a giant tiger skull on the rocks.",
	"demi_grove": "DemiLand - the Dead Grove: colossal dead trees in the mist, one of them still alive.",
	"demi_door": "DemiLand - the Ancient Door: a colossal ruined monolith with faint violet runes.",
	"crater_floor": "Terra Craterum - the Crater Floor: three volcanoes smoking under a red sky, ash falling.",
	"crater_wreck": "Terra Craterum - the Kharleming Wreck: the broken hull of an ancient ship, cyan lights still blinking.",
	"crater_fields": "Terra Craterum - the Magma Fields: rivers of lava winding to the horizon.",
	"crater_front": "Terra Craterum - the War Front: fires along the rim, war banners of lava and steel.",
	"ord_meadow": "Terra Ordinariorum - the Meadow: green hills, flowers and a blue sky. The Storm on the horizon.",
	"ord_forest": "Terra Ordinariorum - the Forest: a wall of tall pines.",
	"ord_town": "Terra Ordinariorum - the Town: red roofs and a church tower. Nothing ever happens here.",
	"ord_jungle": "Terra Ordinariorum - the Jungle: a thick green canopy.",
	"ord_desert": "Terra Ordinariorum - the Desert: golden dunes under a hot sky.",
	"ord_mountain": "Terra Ordinariorum - the Mountain: snowy peaks.",
	"ord_snow": "Terra Ordinariorum - the Snow Desert: white peaks and falling snow (secret).",
	# Orbis Terrarum + the Abandoned Town
	"orbis": "Orbis Terrarum: green meadows under a blue sky, the dark wall of the Storm far away.",
	"storm_cave": "Inside the Mountain: a dark cave, lit only by the dim light from its mouth.",
	"town": "The Abandoned Town: empty streets, red roofs and a silent church tower.",
	"nightmare_cave": "The Nightmare's Cave: a black cave under the Abandoned Town.",
	"sun_collapse": "The Sun Peak collapsing: the sky above the clouds burning orange as The Consumer explodes.",
	# The Hunt of a Nightmare
	"hunt_rocks": "The Rocky Lands at dusk: strings of red lanterns between crooked poles.",
	"hunt_tents": "The Troupe's Tents: big red tents pitched across the rocky lands.",
	"hunt_hollow": "The Stone Hollow: a rocky hollow under a stone ceiling, lanterns hanging on chains.",
	"hunt_crucible": "The Crucible: a cave inside the tents, a giant crucible glowing red, chains and smoke.",
	# The True Hunt (one-way rock ledges in Story Mode)
	"th_rocks": "The Shaking Rocks: the red-lantern lands of Terra Patria, torn up by earthquakes.",
	"th_village": "The Empty Village: the huts of the tribe, left behind when the disasters came.",
	"th_hollow": "The Deep Hollow: a stone hollow deep underground, lanterns on chains.",
	"th_magma": "The Boiling Fields: rivers of lava winding across the land.",
	"th_reactor": "The Old Reactor: the poisoned wasteland around the exploded reactor.",
	"th_mountain": "The Broken Pass: a snowy mountain pass split open.",
	"th_tents": "The Clan's Last Camp: the last red tents standing.",
	"th_forge": "The Nightmare Forge: a cave of chains and smoke around a giant glowing crucible.",
	# The Last Stretch
	"ls_plains": "The Open Road: green rolling plains and a dirt road, the Storm's wall of cloud behind you.",
	"ls_farms": "The Farmlands: golden fields, a windmill, a farmhouse and a scarecrow, the Storm on the horizon.",
	"ls_gate": "Outside Halcyon: towers of glass and copper with lightning rods, the Storm's spiral over the gate.",
	"ls_soul": "The Architect's Soul: a violet void, blueprint lines and slow floating gears.",
	"ls_soul_dark": "The Deeper Soul: chains, broken cage bars and pale faces in the dark.",
	"ls_soul_core": "The Core: a huge glowing blue core, rings of light and mirror shards.",
	"ls_throne": "Halcyon in Flames: the king's hall burning, pillars and burning Storm banners.",
	# The Mechanists
	"mech_cells": "The Cell Block: two floors of barred cells, red lamps, the Storm's black mass seeping through the cracks.",
	"mech_yard": "The Yard: high prison walls, a watchtower and floodlights under the Storm's dark sky.",
	"mech_pit": "The Pit: a sunken concrete ring, crowds of inmates behind a fence.",
	"belly_sewer_end": "The Sewers' End: a brick tunnel stops at a great round grate. Black water, one small fire, two shapes in the dark.",
	"belly_stomach": "The Stomach: wet red folds, ribs of muscle, pools of glowing acid. The ledges are flesh.",
	"belly_fire": "Jester and Joker's camp: crates of explosives, fuses, little green-gold and silver-blue flags around a fire.",
	"belly_halls": "The Storm's Halls: rows of tall black pillars and pale lamps, the black mass in the walls.",
	"belly_post": "The Guard Post: a checkpoint gate with warning stripes, a lit booth, floodlights.",
}

## [map key, the map it goes after, backdrop (or "" = its own), name (or "" = its zone)]
const EXTRA := [
	["ord_forest", "ord_meadow", "", ""],
	["ord_town", "ord_forest", "", ""],
	["ord_jungle", "ord_town", "", ""],
	["ord_desert", "ord_jungle", "", ""],
	["ord_snow", "ord_desert", "", ""],
	["nightmare_cave", "town", "", ""],
	["sun_peak", "sun_peak", "sun_collapse", "The Collapsing Peak"],
]

static var _cache: Array = []


## Every playable Versus arena, in order (Versus arenas first, then Colosseum 1 -> 5).
static func entries() -> Array:
	if not _cache.is_empty():
		return _cache
	_cache = [
		{"id": "test", "name": "Test Arena", "scene": "res://Main.tscn", "map": "", "source": "Versus",
			"desc": "Floating stone island under the Hexagon towers"},
		{"id": "void", "name": "Void Arena", "scene": "res://scenes/VoidArena.tscn", "map": "", "source": "Versus",
			"desc": "Black rock, green fog and void tentacles"},
	]
	var seen := {}
	var levels: Array = range(1, StoryLevels.count() + 1)
	for k in StoryLevels.EXT_ORDER:                     # Boss extension arenas (fight + boss arena each)
		var first := int(StoryLevels.EXTENSIONS[k]["first"])
		levels.append_array([first, first + 1, first + 2])
	for n: int in levels:
		var key := String(StoryLevels.get_level(n).get("map", ""))
		var keys: Array = [key, String(StoryLevels.get_level(n).get("boss_map", ""))]
		keys.append_array(StoryLevels.get_level(n).get("world_maps", []))     # Open world: every region is a map
		for k in keys:
			if k == "" or seen.has(k) or SKIP.has(k) or not StoryLevels.MAPS.has(k):
				continue
			seen[k] = true
			var m: Dictionary = StoryLevels.MAPS[k]
			var src := "Story Mode - %s" % StoryLevels.part_name(StoryLevels.colosseum_of(n)).capitalize()
			if StoryLevels.is_ext(n):
				var ek := StoryLevels.ext_of(n)
				src = "Story Mode - %s Extension (%s)" % [String(StoryLevels.EXTENSIONS[ek]["name"]).capitalize(), ek]
			_cache.append({"id": "story_" + k, "name": String(m.get("zone", k)).capitalize(), "scene": STORY_SCENE, "map": k,
				"source": src, "desc": String(DESC.get(k, "")), "level": 0 if StoryLevels.is_ext(n) else n})
	_add_extras()
	return _cache


## The EXTRA places, each slotted in after the map it belongs to (same Story part).
static func _add_extras() -> void:
	for x: Array in EXTRA:
		var key := String(x[0])
		var bg := String(x[2])
		var id := "story_" + (bg if bg != "" else key)
		if not StoryLevels.MAPS.has(key) or _index_of(id) >= 0:
			continue
		var at := _index_of("story_" + String(x[1]))
		if at < 0:
			continue
		var m: Dictionary = StoryLevels.MAPS[key]
		var e := {"id": id, "name": String(x[3]) if String(x[3]) != "" else String(m.get("zone", key)).capitalize(),
			"scene": STORY_SCENE, "map": key, "source": String(_cache[at]["source"]),
			"desc": String(DESC.get(bg if bg != "" else key, "")), "level": int(_cache[at].get("level", 0))}
		if bg != "":
			e["bg"] = bg
		_cache.insert(at + 1, e)


static func _index_of(id: String) -> int:
	for i in _cache.size():
		if _cache[i]["id"] == id:
			return i
	return -1


## The backdrop of an entry: its own "bg" if it has one, else its Story map's.
static func backdrop_of(e: Dictionary) -> String:
	if e.has("bg"):
		return String(e["bg"])
	return String(StoryLevels.MAPS.get(String(e.get("map", "")), {}).get("bg", "surface"))


## The part of the game a map comes from, for the catalogue's filter row ("VERSUS", "COLOSSEUM 1",
## "BOSS EXTENSIONS", "THE TRUE HUNT"...).
static func group_of(e: Dictionary) -> String:
	var src := String(e.get("source", ""))
	if src.contains("Extension"):
		return "BOSS EXTENSIONS"
	return src.trim_prefix("Story Mode - ").to_upper()


## Every group, in catalogue order.
static func groups() -> Array:
	var out: Array = []
	for e in entries():
		var g := group_of(e)
		if not out.has(g):
			out.append(g)
	return out


static func entry(id: String) -> Dictionary:
	for e in entries():
		if e["id"] == id:
			return e
	return entries()[0]


# ============================================================
# PREVIEWS (thumbnails + the big preview): STILL PICTURES
# Each map is rendered ONCE, one map at a time, in a hidden SubViewport (backdrop + island),
# copied into a plain ImageTexture and the viewport is freed straight away. Nothing animates
# and no backdrop keeps running while browsing. Thumbnails are cached for the whole session,
# so re-opening the catalogue is instant (big previews are not: they are large).
# ============================================================
static var _shots := {}          # "id@WxH" -> Texture2D
static var _queue: Array = []    # [TextureRect, entry, size, keep]
static var _busy := false


## A still picture of the map. It fills in as soon as it is rendered (instantly if cached).
## big = the large preview: jumps the queue and is NOT kept after it closes (a big
## picture is ~3 MB; keeping one per map would pile up on phones).
## MEMORY: thumbnails are freed when the Map Catalogue closes (they re-render next time).
static func clear_shots() -> void:
	_shots.clear()
	_queue.clear()


static func make_preview(e: Dictionary, size: Vector2i, big: bool = false) -> TextureRect:
	var tex_rect := TextureRect.new()
	tex_rect.custom_minimum_size = Vector2(size)
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var key := _shot_key(e, size)
	if _shots.has(key):
		tex_rect.texture = _shots[key]
		return tex_rect
	if big:
		_queue.push_front([tex_rect, e, size, false])
	else:
		_queue.append([tex_rect, e, size, true])
	if not _busy:
		_pump()
	return tex_rect


static func _shot_key(e: Dictionary, size: Vector2i) -> String:
	return "%s@%dx%d" % [e["id"], size.x, size.y]


## Renders the queued pictures one after another (only one map exists at any time).
static func _pump() -> void:
	_busy = true
	var tree := Engine.get_main_loop() as SceneTree
	while not _queue.is_empty():
		var job: Array = _queue.pop_front()
		var tex_rect: TextureRect = job[0]
		if not is_instance_valid(tex_rect):                 # Left the catalogue / closed the preview
			continue
		var key := _shot_key(job[1], job[2])
		var tex: Texture2D = _shots.get(key)
		if tex == null:
			tex = await _render(tree, job[1], job[2])
			if bool(job[3]):
				_shots[key] = tex                         # Thumbnails are kept (small)
		if is_instance_valid(tex_rect):
			tex_rect.texture = tex
	_busy = false


static func _render(tree: SceneTree, e: Dictionary, size: Vector2i) -> Texture2D:
	var vp := SubViewport.new()
	vp.size = size
	vp.disable_3d = true
	vp.transparent_bg = false
	vp.handle_input_locally = false
	vp.gui_disable_input = true
	vp.world_2d = World2D.new()                       # Its own physics world: the preview island never touches the game
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_fill(vp, e, size)
	tree.root.add_child.call_deferred(vp)            # Deferred: the first request comes while the scene is still setting up
	await tree.process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	vp.queue_free()
	return ImageTexture.create_from_image(img)


## The map's backdrop + its island, scaled to `size`.
static func _fill(vp: SubViewport, e: Dictionary, size: Vector2i) -> void:
	var key := String(e.get("map", ""))
	var theme := 2
	if key == "":
		@warning_ignore("incompatible_ternary")
		var bg: CanvasLayer = VoidBackground.new() if e["id"] == "void" else ArenaBackground.new()
		vp.add_child(bg)
		theme = 1 if e["id"] == "void" else 0
	else:
		var m: Dictionary = StoryLevels.MAPS.get(key, {})
		var hb := HellBackground.new()
		hb.theme = backdrop_of(e)
		vp.add_child(hb)
		theme = int(m.get("ground", 2))
	var g := ArenaGround.new()
	g.width = 2400.0
	g.depth = 300.0
	g.ground_theme = theme
	var k := float(size.x) / 2700.0
	g.scale = Vector2(k, k)
	g.position = Vector2(float(size.x) * 0.5, float(size.y) * 0.74)
	vp.add_child(g)
