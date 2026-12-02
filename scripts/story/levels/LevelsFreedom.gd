class_name LevelsFreedom
extends RefCounted
## Story levels 149-158: THE NEED FOR FREEDOM (TNFF) - lore by the user, 2026-12-01.
##
## The three (the Architect, the Warrior, the Nightmare Lord) walk the bridge into THE STORM. The
## Nightmare Lord scans a keycard; inside, a decontamination room; two STORM GUARDS (made of the
## Storm's own black cloudy mass, but in suits) - the Nightmare Lord talks them away in the Storm's
## language, the Architect subdues the one who stays and takes his uniform and his handgun
## (film "tnff_door", seen from the WARRIOR'S eyes).
##
## These levels are 3D STEALTH ("kill these people and don't get caught"): no moves, no melee
## combos. Before every level a LOADOUT screen (character, costume, illegal weapon, prop) and a
## BRIEFING (who to kill). 10-20 people per level, employees of the Storm or visitors; the first few
## levels nobody is armed, later the Storm Guards carry medieval weapons and guns. Hiding bodies,
## taking clothes, distractions, special opportunities (silent "accidents"), SILENT ASSASSIN.
## Engine: scripts/story/tnff/ (StealthLand + StealthWorld + StealthNpc + StealthHud + LoadoutScreen).
##
## 158: OPERATION: TAKEDOWN (film "tnff_hideout": the sewer hideout, the plan on the table). The
## SWITCH: from a safe spot (hidden, or blending in) you take control of another of the three.
## Goals: take a keycard from a GRADE CONTROLLER, collect the 3 LIVER KEYS (one each), find THE
## LIVER. All three in its control room -> film "tnff_keys" -> press A + W + N (controller A + X + B,
## phones: the three buttons) within 2 seconds -> the Liver rots -> 30 seconds to reach a place where
## nobody suspects you -> film "tnff_storm" (the Storm outside loses some of its substance).
##
## Mission fields: seed, grid (rooms), npcs, armed (share of guards with weapons), guns (share of
## the armed ones with a gun), targets [{name, role, title, desc, opp}], finale.

const FIRST := 149
const LAST := 158

const LEVELS := {
	149: {"title": "THE DECONTAMINATION FLOOR", "stealth": true, "cutscene_in": "tnff_door", "hero": "architect", "map": "ls_soul_dark", "tile": "king",
		"intro": "Inside the Storm. Nobody here may know who you are.",
		"mission": {"seed": 149, "grid": Vector2i(3, 2), "npcs": 10, "armed": 0.0, "guns": 0.0,
			"targets": [{"name": "VAEL ORRUN", "role": "officer", "title": "Floor Overseer",
				"desc": "Runs the decontamination floor. Takes a drink in the lounge between inspections.", "opp": "drink"}]}},
	150: {"title": "THE INTAKE HALL", "stealth": true, "hero": "architect", "map": "ls_soul_dark", "tile": "king",
		"intro": "Everything the Storm swallows is written down here first.",
		"mission": {"seed": 150, "grid": Vector2i(3, 2), "npcs": 12, "armed": 0.0, "guns": 0.0,
			"targets": [{"name": "MORDU KESS", "role": "employee", "title": "Chief Intake Clerk",
				"desc": "Signs every new arrival in. Checks the cargo in the storage room himself.", "opp": "crate"}]}},
	151: {"title": "THE CLOUD FOUNDRY", "stealth": true, "hero": "warrior", "map": "ls_soul_dark", "tile": "king",
		"intro": "Where the black mass is pressed into new guards.",
		"mission": {"seed": 151, "grid": Vector2i(3, 3), "npcs": 13, "armed": 0.0, "guns": 0.0,
			"targets": [{"name": "SERRA VOHL", "role": "employee", "title": "Foundry Forewoman",
				"desc": "Inspects the pressure valves in the workshop.", "opp": "vent"},
				{"name": "ULTH DARREN", "role": "visitor", "title": "Foundry Buyer",
				"desc": "Came to buy guards. Never far from the lounge bar.", "opp": "drink"}]}},
	152: {"title": "THE LOWER BARRACKS", "stealth": true, "hero": "warrior", "map": "ls_soul_dark", "tile": "king",
		"intro": "The first armed guards. Don't let them see you work.",
		"mission": {"seed": 152, "grid": Vector2i(3, 3), "npcs": 14, "armed": 0.3, "guns": 0.0,
			"targets": [{"name": "CAPTAIN HROTH", "role": "guard", "title": "Barracks Captain",
				"desc": "Walks the whole barracks on patrol. Stops at the armoury crates.", "opp": "crate"}]}},
	153: {"title": "THE MARKET OF THE STOLEN", "stealth": true, "hero": "nl", "map": "ls_soul_dark", "tile": "king",
		"intro": "Everything the Storm Guards took from the world is sold here.",
		"mission": {"seed": 153, "grid": Vector2i(4, 3), "npcs": 16, "armed": 0.35, "guns": 0.3,
			"targets": [{"name": "OSSIK THE FENCE", "role": "visitor", "title": "Dealer in Stolen Things",
				"desc": "Sells what the guards steal. Drinks to every sale.", "opp": "drink"}]}},
	154: {"title": "THE ARCHIVE OF NAMES", "stealth": true, "hero": "architect", "map": "ls_soul_dark", "tile": "king",
		"intro": "Every name the Storm has ever eaten, on a shelf.",
		"mission": {"seed": 154, "grid": Vector2i(4, 3), "npcs": 16, "armed": 0.4, "guns": 0.35,
			"targets": [{"name": "ARCHIVIST TELLE", "role": "employee", "title": "Keeper of Names",
				"desc": "Keeps the records of everyone taken. Has a drink after every shelf.", "opp": "drink"},
				{"name": "WARDEN PHOSS", "role": "guard", "title": "Archive Warden",
				"desc": "Guards the archive vault. Checks the vent controls in the security room.", "opp": "vent"}]}},
	155: {"title": "THE PRESSURE GALLERY", "stealth": true, "hero": "warrior", "map": "ls_soul_dark", "tile": "king",
		"intro": "The Storm's lungs. Every valve is a weapon.",
		"mission": {"seed": 155, "grid": Vector2i(4, 3), "npcs": 17, "armed": 0.45, "guns": 0.4,
			"targets": [{"name": "ENGINEER QUAVE", "role": "employee", "title": "Pressure Engineer",
				"desc": "Keeps the gallery breathing. Tests the vents himself.", "opp": "vent"},
				{"name": "LIEUTENANT SORRA", "role": "officer", "title": "Gallery Lieutenant",
				"desc": "Oversees the cargo lifts in the storage room.", "opp": "crate"}]}},
	156: {"title": "THE OFFICERS' QUARTER", "stealth": true, "hero": "nl", "map": "ls_soul_dark", "tile": "king",
		"intro": "Where the high ranks of the Storm sleep and drink.",
		"mission": {"seed": 156, "grid": Vector2i(4, 3), "npcs": 18, "armed": 0.5, "guns": 0.45,
			"targets": [{"name": "COMMANDER YUL", "role": "officer", "title": "Quarter Commander",
				"desc": "Never misses a drink in the lounge.", "opp": "drink"},
				{"name": "MAJOR BRESK", "role": "officer", "title": "Head of Patrols",
				"desc": "Inspects the cargo lifts every round.", "opp": "crate"}]}},
	157: {"title": "THE GRADE COMMAND", "stealth": true, "hero": "architect", "map": "ls_soul_dark", "tile": "king",
		"intro": "The ones who decide what Grade you are.",
		"mission": {"seed": 157, "grid": Vector2i(4, 4), "npcs": 20, "armed": 0.55, "guns": 0.5,
			"targets": [{"name": "GRADER IMMEN", "role": "officer", "title": "First Grader",
				"desc": "Graded the Warrior and the Architect FTE. Drinks in the lounge.", "opp": "drink"},
				{"name": "GRADER OSTEL", "role": "officer", "title": "Second Grader",
				"desc": "Checks the vent controls in command.", "opp": "vent"},
				{"name": "CAPTAIN VREEN", "role": "guard", "title": "Command Guard Captain",
				"desc": "Patrols every corridor. Stops at the cargo lift.", "opp": "crate"}]}},
	158: {"title": "OPERATION: TAKEDOWN", "stealth": true, "cutscene_in": "tnff_hideout", "hero": "architect", "map": "ls_soul_dark", "tile": "king",
		"intro": "The Liver of the Storm. All three of you.",
		"mission": {"seed": 158, "grid": Vector2i(5, 4), "npcs": 20, "armed": 0.6, "guns": 0.5, "finale": true,
			"targets": []}},
}
