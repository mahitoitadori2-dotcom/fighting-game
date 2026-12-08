class_name LevelsBelly
extends RefCounted
## Story levels 171-178: BELLY OF THE MONSTROSITY (lore by the user, 2026-12-06).
##
##   171      THE SEWERS' END: the end of the sewers. Two UNNAMED FIGURES (still black, hidden by the
##            shadow) - each half as hard as a regular character. All three heroes are there.
##   172      THE STOMACH: a big level, minor enemies (acid grubs, bile leeches), boss THE SENSE - a yellow
##            aura that forces the stomach into different shapes and sends acid.
##   173      SEVENTY SECONDS: a slide - 70.0 seconds to get out (CaveSlide tier 13).
##   174      BY THE FIRE: film "belly_reveal" (the ground breaks, the heroes cling to the edge, "Not so strong
##            now, huh?", they are pulled up, an explosion shows who they are: JESTER and JOKER). The chat at
##            the fireplace (BellyFire.gd): spar with Jester or Joker / ask about the Storm / leave.
##   175-178  KILLING THE GUARDS: once as the Architect, the Warrior, the Nightmare Lord, then Jester or
##            Joker (whoever you picked when you left the fire: StoryProgress.jj_hero).

const FIRST := 171
const LAST := 178

const LEVELS := {
	171: {"title": "THE SEWERS' END", "map": "belly_sewer_end", "hero": "choice", "partner": true, "pal": true, "nl_ally": true,
		"tile": "figure_jester",
		"intro": "The sewers end in the dark. Something in the dark is waiting.",
		"waves": [["figure_jester", "figure_joker"]], "boss": ""},
	172: {"title": "THE STOMACH", "map": "belly_stomach", "hero": "choice", "partner": true, "pal": true, "nl_ally": true,
		"tile": "the_sense",
		"intro": "Past the sewers the walls get soft. And warm. And they move.",
		"waves": [["acid_grub", "bile_leech", "acid_grub"], ["bile_leech", "acid_grub", "bile_leech", "acid_grub"]],
		"boss": "the_sense", "boss_pos": "center",
		"boss_map_title": "THE STOMACH", "boss_map_sub": "Something yellow is watching.",
		"boss_music": "boss_the_sense", "boss_color": Color(1.0, 0.86, 0.25),
		"boss_sub": "A yellow aura", "boss_line": "*a hum, everywhere at once*",
		"boss_death_title": "THE SENSE FADES", "boss_death_sub": "The stomach starts to close."},
	173: {"title": "SEVENTY SECONDS", "slide": true, "hero": "choice", "map": "belly_stomach", "tile": "acid_grub",
		"intro": "70.0 seconds. Out. NOW."},
	174: {"title": "BY THE FIRE", "cutscene_in": "belly_reveal", "fireside": true, "hero": "choice", "map": "belly_fire",
		"tile": "spar_jester",
		"intro": "Two strangers, a fire, and a lot of explosives."},
	175: {"title": "THE FIRST PATROL", "map": "belly_halls", "hero": "architect", "tile": "sguard",
		"intro": "The guards don't come down here. So we go up to them.",
		"waves": [["sguard", "sguard_rod"], ["sguard", "sguard_gun", "sguard_rod"], ["sguard_blade", "sguard", "sguard_gun"]], "boss": ""},
	176: {"title": "THE CHECKPOINT", "map": "belly_post", "hero": "warrior", "tile": "sguard_blade",
		"intro": "A checkpoint. Lights, papers, guns. They ask for TYUI.",
		"waves": [["sguard_rod", "sguard_blade", "sguard"], ["sguard_gun", "sguard_gun", "sguard_blade"],
			["sguard_heavy", "sguard", "sguard_rod"]], "boss": ""},
	177: {"title": "THE BARRACKS", "map": "belly_halls", "hero": "firelord", "tile": "sguard_gun",
		"intro": "They sleep in rows. Not for long.",
		"waves": [["sguard", "sguard", "sguard_gun", "sguard_rod"], ["sguard_heavy", "sguard_blade", "sguard_gun"],
			["sguard_heavy", "sguard_rod", "sguard_blade", "sguard"]], "boss": ""},
	178: {"title": "HAVOC IN THE STORM", "map": "belly_post", "hero": "jj", "tile": "sguard_heavy",
		"intro": "Explosives. A lot of them. The Storm is about to hear about it.",
		"waves": [["sguard", "sguard_gun", "sguard_rod", "sguard_blade"], ["sguard_heavy", "sguard_gun", "sguard_gun"],
			["sguard_heavy", "sguard_heavy", "sguard_rod", "sguard_blade"]], "boss": ""},
}
