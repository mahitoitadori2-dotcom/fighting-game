class_name StealthAgent
extends Node3D
## THE NEED FOR FREEDOM: one of the three you play (the Architect, the Warrior, the Nightmare Lord).
## No moves, no combos here: walking, sneaking, running, subduing, the illegal weapon, the prop.
## Their model wears the current DISGUISE (the clothes of a role) but keeps their own head.

var who := "architect"
var model: Hero3D
var disguise := ""                   # A role from StealthData.ROLES ("" = their own clothes)
var start_costume := ""
var hp := 100.0
var max_hp := 100.0
var weapon := "none"
var ammo := 0
var inv := {"coins": 0, "vial": 0, "radio": 0}
var has_key := false                 # A LIVER KEY (158: one each)
var hide_i := -1                     # Inside this hiding spot (StealthWorld.hides)
var blend_i := -1                    # Doing this normal thing (StealthWorld.blends)
var dragging: StealthNpc
var sneaking := false
var running := false
var moving := false
var crime_t := 0.0                   # Doing something illegal right now (seen = compromised)
var busy_t := 0.0                    # In the middle of a takedown
var hurt_t := 0.0
var facing := Vector3(1, 0, 0)


func hidden() -> bool:
	return hide_i >= 0


func safe() -> bool:
	return hide_i >= 0 or blend_i >= 0


func setup(p_who: String, costume_role: String) -> void:
	who = p_who
	disguise = costume_role
	start_costume = costume_role
	if who == "warrior":
		max_hp = 140.0
	hp = max_hp
	rebuild()


## (Re)build the model in the current disguise.
func rebuild() -> void:
	if model != null:
		model.queue_free()
	var cfg := {}
	if who == "nl":
		var suit := Color(0.14, 0.12, 0.17)
		var skin := Color(0.86, 0.07, 0.08)
		cfg = {"leg": suit, "arm": suit, "chest": suit, "belt": Color(0.9, 0.0, 0.04), "foot": Color(0.05, 0.05, 0.06),
			"hand": skin, "head": "plain", "head_col": skin, "eye": Color(1.0, 0.85, 0.2),
			"extras": func(h: Hero3D) -> void:
				for z: float in [-0.12, 0.12]:
					var horn := Three.cone(h.head, 0.06, 0.22, Vector3(-0.02, 0.24, z), Color(0.35, 0.02, 0.03), 0.0, 0.02)
					horn.rotation.z = 0.35}
	else:
		cfg = Hero3D._palette(who).duplicate()
		cfg["who"] = who
	if disguise != "":
		var cols: Array = StealthData.ROLE_COLS.get(disguise, StealthData.ROLE_COLS["employee"])
		cfg["leg"] = (cols[0] as Color).darkened(0.15)
		cfg["arm"] = cols[0]
		cfg["chest"] = cols[0]
		cfg["belt"] = cols[1]
		cfg["foot"] = cols[2]
	model = Hero3D.make_custom(self, cfg, Vector3.ZERO, "idle")
	model.face(facing)
	model.visible = hide_i < 0


func face_dir(dir: Vector3) -> void:
	dir.y = 0.0
	if dir.length() > 0.001:
		facing = dir.normalized()
		model.face(facing)
