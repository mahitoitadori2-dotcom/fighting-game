class_name ArchitectModes
extends RefCounted
## THE ARCHITECT'S MODES (lore by the user, 2026-11-30; full notes in vault/ArchitectLore.md).
## The number says where a Mode comes from:
##   001-009  the STRONGEST Modes: made with extremely strong attacks on his body
##   010-019  the HORMONE Modes: they come from different hormones, and their effects affect the
##            Architect himself while they are active
##   020-023  the three ANCIENT Modes: he has had them since he was created, but can only reveal them
##            when he is stronger
##   all others: UNKNOWN Modes - they come from effects not known to the Architect
## A Mode is what EXTERMINATION POINT develops its attack from (ERROR 030 = no Modes -> sanity as fuel).

const MODES := {
	"001": {"name": "AMBER", "title": "AMBER - PROTOTYPE MODE 001", "kind": "STRONGEST MODE",
		"source": "Prototype", "text": "Infinite regeneration of electricity.", "emblem": "bolt", "col": Color(1.0, 0.72, 0.25)},
	"006": {"name": "D.M.O.T.A.G", "title": "DUPLICATION MODE OF THE ARCHITECTIUM'S GHOST", "kind": "STRONGEST MODE",
		"source": "The Architectium's ghost", "text": "Duplication.", "emblem": "ghost", "col": Color(0.7, 0.9, 1.0)},
	"010": {"name": "APHA", "title": "APHA", "kind": "HORMONE MODE", "source": "Adrenaline",
		"text": "Born of adrenaline. While it runs, its effects run through the Architect himself.", "emblem": "spark", "col": Color(1.0, 0.4, 0.3)},
	"015": {"name": "MELACHION", "title": "MELACHION", "kind": "HORMONE MODE", "source": "The Sleep Hormone",
		"text": "Born of the sleep hormone. While it runs, its effects run through the Architect himself.", "emblem": "moon", "col": Color(0.72, 0.82, 1.0)},
	"023": {"name": "CHAMPION", "title": "CHAMPION", "kind": "ANCIENT MODE", "source": "Since his creation",
		"text": "Made for fighting with pure fists.", "emblem": "fist", "col": Color(1.0, 0.85, 0.5)},
	"046": {"name": "EXTENSION MODE 5", "title": "EXTENSION MODE 5", "kind": "UNKNOWN MODE", "source": "Unknown",
		"text": "Turns him into a different machine.", "emblem": "gear", "col": Color(0.6, 1.0, 0.7)},
}


## "HORMONE MODE" etc. for any number.
static func kind_of(num: String) -> String:
	var n := int(num)
	if n >= 1 and n <= 9:
		return "STRONGEST MODE"
	if n >= 10 and n <= 19:
		return "HORMONE MODE"
	if n >= 20 and n <= 23:
		return "ANCIENT MODE"
	return "UNKNOWN MODE"
