class_name LevelsMechanists
extends RefCounted
## Story levels 159-170: THE MECHANISTS (lore by the user, 2026-12-03). Back to 2D.
##
## Film "mech_capture" (before 159): they run from that part of the Storm so they won't be suspects - but the guards catch them and ask
## "TYUI" (Storm language: "ID"). Captured; the Nightmare Lord is not with them. The Warrior goes into a
## small cell (he isn't FTE). The Architect is TORTURED.
##   159-164  THE ARCHITECT: surviving the torture = RHYTHM (FNF style, bars instead of arrows; the guards
##            play too). Songs from the Rhythm Maker (data/rhythm/). He is a robot: he never dies.
##            The Electric Chair x2, the Cross x1, the Ripping Machine x3. (RhythmLevel.tscn)
##   165-167  THE WARRIOR: fights with the other inmates (humans, never more than 15 HP). About 30 of them
##            go down over the three levels.
##   168-169  THE NIGHTMARE LORD: the rescue - a distraction in the sewers (3D): find the materials, put the
##            charges together, set the C4. The only way to die: set yourself alight in nitroglycerin.
##            (SewerLand.tscn)
##   170      Film "mech_escape": the ripping room, the guards walk away; the Warrior arrives covered in blood, the
##            Nightmare Lord blows a hole in the ceiling, the alarm, the Warrior uncuffs the Architect and
##            all three jump into the sewers. Then a SLIDE (harder than the others) - into the sewers.

const FIRST := 159
const LAST := 170

const LEVELS := {
	# ----- THE ARCHITECT: THE TORTURE (rhythm) -----
	159: {"title": "THE ELECTRIC CHAIR", "rhythm": "chair_1", "cutscene_in": "mech_capture", "hero": "architect", "map": "mech_cells", "tile": "warrior_a",
		"intro": "They strap him in. A robot can't die. They want to see what he does instead."},
	160: {"title": "THE ELECTRIC CHAIR II", "rhythm": "chair_2", "hero": "architect", "map": "mech_cells", "tile": "warrior_a",
		"intro": "More power."},
	161: {"title": "THE CROSS", "rhythm": "cross_1", "hero": "architect", "map": "mech_cells", "tile": "warrior_a",
		"intro": "Chained up high, arms wide."},
	162: {"title": "THE RIPPING MACHINE", "rhythm": "rip_1", "hero": "architect", "map": "mech_cells", "tile": "warrior_a",
		"intro": "Four chains. Four winches. They try to pull him apart."},
	163: {"title": "THE RIPPING MACHINE II", "rhythm": "rip_2", "hero": "architect", "map": "mech_cells", "tile": "warrior_a",
		"intro": "Guess what. He holds together."},
	164: {"title": "THE RIPPING MACHINE III", "rhythm": "rip_3", "hero": "architect", "map": "mech_cells", "tile": "warrior_a",
		"intro": "They turn the winches as far as they go."},
	# ----- THE WARRIOR: THE INMATES -----
	165: {"title": "FRESH MEAT", "hero": "warrior", "map": "mech_cells", "tile": "inmate_shiv",
		"intro": "A small cell, not for the FTE. The others want to see what you are made of.",
		"waves": [["inmate", "inmate"], ["inmate", "inmate_shiv", "inmate"], ["inmate_chain", "inmate", "inmate_shiv"]], "boss": ""},
	166: {"title": "THE YARD", "hero": "warrior", "map": "mech_yard", "tile": "inmate_chain",
		"intro": "Out in the yard, under the Storm. They come in groups now.",
		"waves": [["inmate", "inmate_shiv", "inmate"], ["inmate_chain", "inmate_chain", "inmate"], ["inmate_brute", "inmate_shiv", "inmate"]], "boss": ""},
	167: {"title": "THE PIT", "hero": "warrior", "map": "mech_pit", "tile": "inmate_brute",
		"intro": "The whole block is watching. Nobody leaves the pit standing - except you.",
		"waves": [["inmate", "inmate_shiv", "inmate_chain"], ["inmate_brute", "inmate", "inmate_shiv"],
			["inmate_chain", "inmate_brute", "inmate", "inmate_shiv"], ["inmate_brute", "inmate_brute", "inmate_chain", "inmate_shiv"]], "boss": ""},
	# ----- THE NIGHTMARE LORD: THE RESCUE (3D, the sewers) -----
	168: {"title": "UNDER THE PRISON", "sewer": "gather", "hero": "firelord", "map": "ls_soul_dark", "tile": "nm_lava_goblin",
		"intro": "Somewhere above you, they are pulling the Architect apart. Make a distraction."},
	169: {"title": "THE CHARGES", "sewer": "plant", "hero": "firelord", "map": "ls_soul_dark", "tile": "nm_lava_goblin",
		"intro": "The charges are ready. Put them where it hurts."},
	# ----- THE ESCAPE -----
	170: {"title": "THE HOLE IN THE CEILING", "slide": true, "cutscene_in": "mech_escape", "hero": "warrior", "map": "dark_cave", "theme": "dark_cave",
		"intro": "Into the sewers. The alarm is screaming. RUN."},
}
