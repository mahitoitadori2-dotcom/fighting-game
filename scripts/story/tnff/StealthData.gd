class_name StealthData
extends RefCounted
## THE NEED FOR FREEDOM: the catalogues of the stealth levels - characters, costumes, illegal weapons,
## props, the roles of the people inside the Storm and their access, and the STORM LANGUAGE lines.

## Who you can play (LOADOUT). Perks are small: the Architect sees targets through walls on the map,
## the Warrior subdues faster and takes more hits, the Nightmare Lord is noticed more slowly.
const CHARACTERS := {
	"architect": {"name": "THE ARCHITECT", "perk": "Targets always show on the map."},
	"warrior": {"name": "THE WARRIOR", "perk": "Takes more hits. Faster takedowns."},
	"nl": {"name": "THE NIGHTMARE LORD", "perk": "The Storm knows his face: noticed more slowly."},
}
const CHAR_ORDER := ["architect", "warrior", "nl"]

## Roles inside the Storm. access: which rooms they may be in (0 public .. 3 command).
const ROLES := {
	"visitor": {"name": "VISITOR", "access": 0},
	"employee": {"name": "STORM EMPLOYEE", "access": 1},
	"guard": {"name": "STORM GUARD", "access": 2},
	"officer": {"name": "HIGH OFFICER", "access": 3},
	"controller": {"name": "GRADE CONTROLLER", "access": 3},
}

## Costumes you can START in (LOADOUT). Disguises taken from bodies use the role's own colours.
const COSTUMES := {
	"own": {"name": "YOUR OWN CLOTHES", "role": "", "desc": "Everyone will know you are not from here."},
	"visitor": {"name": "VISITOR'S COAT", "role": "visitor", "desc": "Public rooms only."},
	"employee": {"name": "EMPLOYEE SUIT", "role": "employee", "desc": "Public and staff rooms."},
	"guard": {"name": "STORM GUARD UNIFORM", "role": "guard", "desc": "Taken at the door. Guards look closely at other guards."},
}
const COSTUME_ORDER := ["visitor", "employee", "guard", "own"]

## Clothes colours per role: [suit, trim, shoes].
const ROLE_COLS := {
	"visitor": [Color(0.42, 0.30, 0.22), Color(0.75, 0.62, 0.40), Color(0.15, 0.10, 0.08)],
	"employee": [Color(0.20, 0.22, 0.28), Color(0.55, 0.85, 0.95), Color(0.06, 0.06, 0.08)],
	"guard": [Color(0.10, 0.10, 0.12), Color(0.45, 0.20, 0.75), Color(0.03, 0.03, 0.04)],
	"officer": [Color(0.86, 0.84, 0.80), Color(0.85, 0.65, 0.20), Color(0.10, 0.08, 0.06)],
	"controller": [Color(0.30, 0.05, 0.10), Color(0.95, 0.80, 0.30), Color(0.08, 0.02, 0.03)],
}

## ILLEGAL WEAPONS (from the user's weapon list). kind: melee (silent kill up close),
## bow (quiet, from a distance), gun (loud, from a distance). The handgun is the one the Architect
## took from the Storm Guard at the door.
const WEAPONS := {
	"dagger": {"name": "DAGGER", "kind": "melee", "desc": "Silent. Up close."},
	"kris": {"name": "KRIS", "kind": "melee", "desc": "Silent. Up close."},
	"wakizashi": {"name": "WAKIZASHI", "kind": "melee", "desc": "Silent. Up close."},
	"sickle": {"name": "SICKLE", "kind": "melee", "desc": "Silent. Up close."},
	"crossbow": {"name": "CROSSBOW", "kind": "bow", "ammo": 5, "desc": "Quiet. 5 bolts. From a distance."},
	"handgun": {"name": "STOLEN HANDGUN", "kind": "gun", "ammo": 8, "desc": "8 shots. Everyone hears it."},
	"none": {"name": "NO WEAPON", "kind": "none", "desc": "Hands only: you can still subdue."},
}
const WEAPON_ORDER := ["dagger", "kris", "wakizashi", "sickle", "crossbow", "handgun", "none"]

## PROPS (LOADOUT).
const PROPS := {
	"coins": {"name": "COINS", "uses": 3, "desc": "Throw one: people go to look at the noise."},
	"vial": {"name": "LETHAL VIAL", "uses": 1, "desc": "Poisons a drink. The drinker just falls over."},
	"radio": {"name": "LURE RADIO", "uses": 1, "desc": "Drop it: it calls people over again and again."},
	"none": {"name": "NOTHING", "uses": 0, "desc": "Travel light."},
}
const PROP_ORDER := ["coins", "vial", "radio", "none"]

## The weapons Storm Guards carry (melee from the user's list; guns).
const GUARD_MELEE := ["Halberd", "Spear", "Mace", "Morning Star", "Longsword", "Battle Axe", "Glaive", "Warpick", "Flail", "Great Mace"]
const GUARD_GUNS := ["Handgun", "Storm Rifle"]

## STORM LANGUAGE (user's lore; never translated in the game):
##   "SHOK ISTU ENUL?"          = "Are you alone?"
##   "DIS, UHT SIN ILLERI"      = "Yes, now let me be"
##   "HUNH OP U ESRU GUIBE?"    = "Mind if I look around?"
const STORM_LINES := ["SHOK ISTU ENUL?", "HUNH OP U ESRU GUIBE?"]

## First names / roles for the people (their faces are cloud, their names are not).
const NAMES := ["ORREN", "VASK", "TULLE", "MERIK", "DOHN", "SAVA", "KELLIN", "BRAMM", "OSKE", "IVET", "NURREN", "HALL",
	"PETRA", "GHOLM", "YSSE", "TARRA", "WENDT", "FOSS", "ILKA", "RONNE", "ZEPH", "MAUL", "CORRA", "DELM"]


static func access_of(role: String) -> int:
	if role == "":
		return -1
	return int(ROLES.get(role, {"access": 0})["access"])


static func role_name(role: String) -> String:
	if role == "":
		return "YOUR OWN CLOTHES"
	return String(ROLES.get(role, {"name": role.to_upper()})["name"])


## Is a costume open on this level? (the guard uniform: once the Architect took it, level 152+)
static func costume_open(id: String, level: int) -> bool:
	return level >= int(COSTUMES[id].get("unlock", 0))
