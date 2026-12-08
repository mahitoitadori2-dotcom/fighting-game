class_name Unlocks
extends RefCounted
## STORY UNLOCKS (2026-12-06, asked by the user): characters, maps and enemies open up as the Story goes on.
##   * ENEMIES / BOSSES   in Versus once you have MET them in a Story level (StoryProgress.seen_enemy - older)
##   * MAPS               a Story map is playable in Versus (and shown in the Map Catalogue) once you have
##                        REACHED the first level that uses it (StoryProgress.unlocked_level)
##   * CHARACTERS         the Nightmare Lord: once he JOINS you (older). The Enlightened One: once The
##                        Enlightened Chase is beaten. Jester + Joker: once you leave their fire (level 174).
## The 100% code marks every Story level beaten, so it opens all of this as well.

## The level after which each character can be picked (0 = always).
const CHARACTER_LEVEL := {"enlightened": 62, "jester": 174, "joker": 174}

## Test tools (WebSoak, sweeps): everything open.
static var ignore_locks := false


static func reached(level: int) -> bool:
	if level <= 1 or ignore_locks:
		return true
	StoryProgress.load_progress()
	return StoryProgress.unlocked_level >= level


static func beaten(level: int) -> bool:
	if level <= 0 or ignore_locks:
		return true
	StoryProgress.load_progress()
	return StoryProgress.unlocked_level > level


static func character_open(id: String) -> bool:
	return beaten(int(CHARACTER_LEVEL.get(id, 0)))


## A MapCatalog entry: open once its Story level is reached (Versus arenas: always).
static func map_open(e: Dictionary) -> bool:
	return reached(int(e.get("level", 0)))


## The text on a locked card.
static func map_hint(e: Dictionary) -> String:
	return "LOCKED - reach Story level %d" % int(e.get("level", 0))


static func character_hint(id: String) -> String:
	return "LOCKED - beat Story level %d" % int(CHARACTER_LEVEL.get(id, 0))
