class_name StoryDialogue
extends RefCounted
## WHO SAYS WHAT before the important Story fights (DialogueBox shows it, the game frozen).
##
##   OPENING[level]  plays when the level starts (Colosseum openings, every Enlightened Chase level)
##   BOSS[level]     plays when the boss has arrived, right before "FIGHT!" (mini-bosses + bosses)
##
## Speakers: "H" = the hero you play, "P" = your partner (Colosseum 5; the line is skipped when you
## play SOLO), "enlightened" = The Enlightened One, anything else = an enemy id from StoryLevels.
## DemiLand has no dialogue. THE ENLIGHTENED CHASE lines are placeholders until the real lore.

const OPENING := {
	# ----- Colosseum 1: The Ashen Depths -----
	1: [["H", "...Ash. Nothing but ash, as far as I can see."],
		["H", "Something is breathing under it. Let it come."]],
	# ----- Colosseum 2: The Ascent -----
	7: [["H", "The elevator is rising. Out of hell... finally."],
		["H", "And things are climbing the shaft behind me. Of course they are."]],
	# ----- Colosseum 3: The Burning Crown -----
	16: [["H", "An empty throne. On fire."],
		["H", "Whoever sat here is long gone. Whatever is moving up there... is not."]],
	# ----- Colosseum 4: The Void Below (the Architect) -----
	27: [["H", "I rolled all the way down. Every bone in me counted the rocks."],
		["H", "It's dark here. Darker than it should be. Something black is crawling toward me."]],
	# ----- Colosseum 5: The Final Ascent -----
	35: [["H", "Two of us. One road."],
		["P", "And on top of the mountain, something that shines."],
		["H", "Whatever it is, we climb to it together."],
		["P", "Then let's not keep it waiting."]],
	# ----- THE ENLIGHTENED CHASE -----
	# The Colosseums belong to the Enlightened One's land: he took people and watched them fight for
	# fun; whoever died was cured and became an enemy for the next challenger. The Warrior and the
	# Architect (he trapped them both) were the first to kill every single one, setting them all free
	# to go to heaven or hell. Scared they would come for him, he struck the one you did NOT pick
	# with one of his strongest attacks, and ran. He hides his fear... until the First Prime falls.
	51: [["enlightened", "You two. The first ever to empty my Colosseums."],
		["enlightened", "Every fighter you killed walked free. To heaven, to hell... anywhere but MY arenas."],
		["H", "You trapped us down there. You watched us fight for your entertainment."],
		["enlightened", "And it WAS entertaining. Until you started winning."],
		["H", "You hit {O} with everything you had. And now you run."],
		["enlightened", "Run? A king does not run. A king... relocates. Guards! Keep this one busy."]],
	52: [["enlightened", "Still following? My riders will trample you into the sand."],
		["H", "Your riders. Your guards. People you stole, like us."],
		["enlightened", "They are MINE. Everyone on this planet is mine."]],
	53: [["enlightened", "A whole caravan stands between us. Spears, shields, camels."],
		["H", "Then I go through all of it."],
		["enlightened", "...Fine. FINE. There are always more."]],
	54: [["H", "Statues. Every one of them wears your face."],
		["enlightened", "Admire them. Kneel to them. Just... stop chasing me."],
		["H", "No."]],
	55: [["enlightened", "Do you hear the gongs? My First Prime has never lost. Never."],
		["H", "Neither had your Colosseums."],
		["enlightened", "...Hmph. He will end you. He has to."]],
	57: [["enlightened", "Drink from the oasis. Rest. Turn around. PLEASE turn around."],
		["H", "You sound afraid."],
		["enlightened", "I am NOT afraid! Guards! GUARDS!"]],
	58: [["H", "Are you even here?"],
		["enlightened", "I am everywhere! I am the Light! ...Strike the mirage and see."]],
	59: [["H", "You set your own caravan on fire."],
		["enlightened", "If I cannot have a wall of men, I will have a wall of FIRE!"]],
	60: [["enlightened", "The sky is turning gold. It turns gold for ME. Never for you!"],
		["H", "Your road. Your guards. Your statues. There is nothing left between us."]],
	61: [["enlightened", "My last guards. My gates. My stairway."],
		["enlightened", "If they fall... then I am..."],
		["H", "Alone."],
		["enlightened", "STOP THEM! SOMEBODY STOP THEM!"]],
	# ----- THE TRUE HUNT (lore by the user, 2026-11-25): both heroes hunt the Nightmare Lord -----
	111: [["narrator", "When the Storm woke again, the Nightmare Nourmish Clan struck. Every people of Terra Patria answered - and the Clan ran into the caves."],
		["P", "His Troupe is broken. Now we find HIM."],
		["H", "Strange. In every fight, he never once aimed at either of us. Only at everything around us."],
		["P", "That's exactly why I'm coming along. Something about him doesn't add up."],
		["H", "And the ground won't stop shaking."]],
	115: [["P", "Meteors. Gales. Now the ceiling. This planet is coming apart."],
		["H", "Or something is keeping it busy. The Storm wakes up, and the whole world twitches."]],
	120: [["H", "Look at them. Guards, saints, tribes, things from the Colosseums..."],
		["P", "The Clan isn't fighting us. It's HERDING everything it finds into our way."],
		["H", "Then the Nightmare Lord is close. You don't build a wall that big around nothing."]],
	125: [["narrator", "Long ago, when the first sky of the universe formed, it formed here. Terra Patria breathed before any other world."],
		["narrator", "The universe did not forget. It locked the door."]],
	130: [["P", "Lightning hits the same spot twice here. Three times. As if the sky were aiming."],
		["H", "The Storm guards half the planet at once. We're walking right under its half."]],
	136: [["H", "Their last camp. Empty."],
		["P", "Not empty. Listen. Something in the cave behind it is breathing... and it's made of stone."]],
	# ----- THE LAST STRETCH (lore by the user, 2026-11-28): the road with the Nightmare Lord, then the Architect's soul -----
	139: [["narrator", "The Nightmare Lord walks with the heroes now. Behind them, the Storm has started to follow."],
		["nightmare_lord", "It knows. Three of us who might break out, walking in the open. It will not wait forever."],
		["P", "Then we keep moving. Out here, with nothing over our heads, it'll kill us."],
		["H", "We need a village. Walls, roofs, people. Somewhere it won't strike."],
		["nightmare_lord", "Villages. People. Animals. I like farmers best when they are alive and not afraid of me. It is rare."]],
	140: [["narrator", "A bolt hits the road behind them. Then another, closer."],
		["nightmare_lord", "In the Ritual we say the nightmare heart blooms when the sky is angriest. Today it would bloom twice."],
		["warrior", "Your Ritual. Their gods. Somebody's always praying to something."],
		["warrior", "Me? Voidism. Nothing up there. Nothing waiting. Just the next fight."],
		["architect", "...There used to be something up there for me."]],
	141: [["narrator", "Fields. Fences. A farmer by the road makes a sign against the sky as you pass: a circle, cut in half."],
		["nightmare_lord", "A Rallist. Gods with animal heads, a Heaven, a Hell - and a hatred of the Storm older than his grandfather."],
		["H", "And the others? The ones who don't hate it?"],
		["nightmare_lord", "Stormists. They think the Storm is a god. Their saviour. That it keeps them safe from every threat."],
		["P", "Safe. From the thing that's chasing us."],
		["nightmare_lord", "Pray we meet Rallists first."]],
	142: [["P", "Towers. Glass and copper. That's no village, that's a city."],
		["H", "Walls and roofs. Exactly what we need."],
		["nightmare_lord", "Look at the rods on every tower. They are not catching the lightning. They are offering it a seat."],
		["nightmare_lord", "...Stormists."],
		["H", "We need shelter. We'll talk to them."]],
	143: [["narrator", "The cells of Halcyon. Through the wall, the Warrior is still out cold. The Nightmare Lord is not."],
		["nightmare_lord", "They called you Grade FTE as if it were a prayer, Architect. At dawn they hand all three of us to their god."],
		["architect", "...I can't break these bars. Not like I am now."],
		["nightmare_lord", "Then do not be like you are now."],
		["architect", "When I went Grade 0 I learned one thing. The strongest lock is the one inside you."],
		["architect", "I'm going in."],
		["narrator", "He closes his eyes, and falls into himself."],
		["narrator", "First: the Architectium. The orders. Every one he ever followed."]],
	144: [["narrator", "In the Architectium they believed in Architectiulum: one day a god would come with the supplies and the knowledge. Everything they built, they built waiting for Him."],
		["architect", "I waited too. I built for Him. He never came."],
		["architect", "Nobody ever came. Not with supplies. Not with answers."]],
	145: [["narrator", "Deeper. The Void Below. The place he was most afraid."],
		["architect", "I was alone down here. Bones, and dark, and things crawling."],
		["architect", "I told myself I wasn't scared. I lied."]],
	146: [["narrator", "Deeper still. The challengers the cure turned into monsters. The ones he had to kill to get out."],
		["architect", "I freed them. That's what I told myself. Heaven or Hell, as long as they were out."],
		["architect", "I never asked if they wanted to go."]],
	147: [["narrator", "The bottom of his soul. A core of blue light. And in front of it, someone wearing his face."]],
	# ----- BELLY OF THE MONSTROSITY (lore by the user, 2026-12-06) -----
	171: [["narrator", "The sewers under the Storm's prison. Behind you the alarm fades. Ahead, the tunnel ends."],
		["nightmare_lord", "Something is burning down there. Somebody made a fire."],
		["P", "Guards?"],
		["nightmare_lord", "Guards do not sit by fires in sewers."],
		["figure", "..."]],
	172: [["H", "Past that grate... the walls are soft. And warm."],
		["P", "And they're MOVING."],
		["nightmare_lord", "We are inside something. Keep your feet out of the green."]],
	174: [["narrator", "A fire in the dark of the sewers. Crates all around it. Most of them say DANGER."]],
	175: [["architect", "They strapped me to their chair. They tried to pull me apart."],
		["architect", "My turn."]],
	176: [["warrior", "A small cell. A yard full of inmates. A pit."],
		["warrior", "I remember every guard who watched."]],
	177: [["firelord", "Explosives, they say. I prefer fire."],
		["firelord", "We will see which of the two the guards fear more."]],
	178: [["H", "Havoc in the Storm. That's the name."],
		["H", "Time to earn it."]],
}
## THE LAST STRETCH: the Nightmare Lord LEFT at the end of The True Hunt -> he comes back at the start of 139.
const NL_RETURN := [
	["narrator", "A shape steps out of the rocks at the edge of the road. Red skin. A red tie."],
	["nightmare_lord", "You sent me away. I came back anyway. The Storm is following you, and I have nowhere better to be."],
	["H", "...Fine. Walk with us."],
]

## After the boss is dead (after its death scene / before the finale cutscene).
const AFTER := {
	172: [["P", "It's closing! The whole thing is closing!"],
		["nightmare_lord", "Then we RUN."]],
	# The First Prime falls: he finally SHOWS that he is scared
	56: [["enlightened", "No... no, no, NO. He was my strongest!"],
		["enlightened", "Who is left?! Who stands between me and YOU?"],
		["H", "Nobody."],
		["enlightened", "Stay away from me! STAY AWAY!"]],
	# The Enlightened One beaten: he was meant to die... and is spared
	62: [["enlightened", "...So this is how it ends."],
		["enlightened", "So many champions thrown into my arenas to die... and in the end, it was me who was meant to die."],
		["H", "Maybe. But I'm not you."],
		["H", "You kept people in cages and watched them die. I won't do the same to you."],
		["enlightened", "...You are sparing me?"],
		["H", "Go. Before I change my mind."]],
}

## THE STORM: right after the "enl_end" cutscene (the dark cloud forms), the last talk of the Chase.
const STORM := {
	62: [["enlightened", "Wait. Look. The debris... everything I threw at you is rising."],
		["H", "You're pulling it up there?"],
		["enlightened", "No! I never send anything up there. That is not me..."],
		["enlightened", "It's the Storm. The legend was TRUE."],
		["O", "...I could hear the thunder from the dunes. What is that thing?"],
		["enlightened", "When I was a child they told us the legend. The Storm sees everything. It lives, it breathes... like one giant organism."],
		["enlightened", "It appears when there is a chance that creatures will leave this planet. It guards the sky. Nothing gets out."],
		["enlightened", "I was so afraid it would come and kill everyone I knew. So when I became king, I made it a royal rule for the entire planet: no one leaves."],
		["enlightened", "My guards kept everyone in. But now I have no guards left..."],
		["enlightened", "The Storm thinks nothing stops anyone from leaving anymore. It is waking up. Fully."],
		["H", "...I won't lie. That scares me a little."],
		["H", "But I faced everything in your arenas. I'll face this head on. I want to know more about the Storm."],
		["enlightened", "Then go to Orbis Terrarum. If anyone knows the Storm, it is there."],
		["enlightened", "But no one simply walks in. You will have to travel through every land of this planet to earn a ticket."],
		["H", "Then that's what I'll do."],
		["H", "But first: heal {O}. You did that. Fix it."],
		["enlightened", "...That is the least a fallen king can do."],
		["O", "Don't get used to being forgiven."]],
}

const BOSS := {
	# ----- Belly of the Monstrosity -----
	172: [["narrator", "A yellow light drifts out of the folds. Wherever it turns, the stomach moves."],
		["the_sense", "*a hum, everywhere at once*"]],
	# ----- Colosseum 1 -----
	6: [["blinded_lord", "Who dares crawl into MY pit...?"],
		["H", "Someone who has been crawling for too long."],
		["blinded_lord", "I cannot see you. I do not NEED to see you!"]],
	# ----- Colosseum 2 -----
	8: [["architect_chorus", "WE... ARE... THE CHORUS."],
		["H", "Get off my elevator."],
		["architect_chorus", "YOU... DO NOT... LEAVE."]],
	15: [["blasphemy_caeser", "I have devoured GODS."],
		["H", "Then you know what it feels like when something bigger bites back."],
		["blasphemy_caeser", "You are barely a morsel."]],
	# ----- Colosseum 3 -----
	24: [["forge_mother", "THE FORGE...  NEVER...  COOLS."],
		["H", "Everything cools. Eventually."]],
	26: [["arch_golem", "...INTRUDER."],
		["H", "The Architect built you. Let's see how well."],
		["arch_golem", "...DISMANTLE."]],
	# ----- Colosseum 4 -----
	34: [["void_massacre", "*the clicking of sixteen legs*"],
		["H", "Sixteen eyes. And every one of them is on me."],
		["void_massacre", "*click. click. click.*"]],
	# ----- Colosseum 5 -----
	36: [["needle", "Will you play with me?"],
		["H", "...A child? Here?"],
		["P", "Careful. Look at what she is holding."],
		["needle", "Hold still..."]],
	39: [["brothers", "One blade."],
		["H", "...Two hands."],
		["brothers", "As one."]],
	42: [["animal_lord", "*a roar in a dozen voices*"],
		["H", "It's stitched together from everything that ever lived down here."],
		["P", "Then we cut the stitches."]],
	45: [["executor", "The court is in session."],
		["H", "What is the charge?"],
		["executor", "You came this far. The sentence... is DEATH."]],
	47: [["mother_nature", "You walked all this way to kill your MOTHER?"],
		["H", "You stand between us and the peak."],
		["mother_nature", "Then come, children. Fire, water, earth and wind... all at once."]],
	48: [["false_god", "You prayed to her."],
		["H", "We never prayed to anyone."],
		["false_god", "Then you will BURN for ME."]],
	49: [["satan", "So. The little heroes came to my door."],
		["P", "Move, or be moved."],
		["satan", "Heh. The lava rises... and so do I."]],
	50: [["the_sun", "Little moth..."],
		["H", "We came all this way for you."],
		["the_sun", "Then fly to the light."]],
	# ----- THE ENLIGHTENED CHASE -----
	56: [["first_prime", "Turn back. The Light does not forgive."],
		["H", "Your king is hiding behind you."],
		["first_prime", "Then I will be the wall he hides behind."]],
	# ----- THE LAST STRETCH -----
	147: [["hollow_architect", "You came all this way down. For what? You ARE me."],
		["architect", "No. You're everything I was afraid of. Obedience. Waiting. Fear. Guilt."],
		["hollow_architect", "Without me, what is left of you?"],
		["architect", "Let's find out."]],
	# ----- THE TRUE HUNT -----
	138: [["narrator", "A golem of black stone climbs out of the anvil. Red fire leaks from its cracks - and dies out, again and again."],
		["P", "They tried to put nightmare flame into a golem. It didn't take."],
		["H", "It looks half dead already."],
		["narrator", "It is not. It will not be. Not for six generations."]],
	# The last level: he goes CRAZY for his life
	62: [["H", "No more running."],
		["enlightened", "Running? HA! HAHAHA! I'm not running... I'm SURVIVING!"],
		["enlightened", "No guards, no Prime, no walls... FINE! I'll do it MYSELF!"],
		["enlightened", "You want me? Then CATCH EVERYTHING I OWN! EVERYTHING!"]],
}

const NAMES := {
	"enlightened": "THE ENLIGHTENED ONE", "blinded_lord": "THE BLINDED LORD", "architect_chorus": "ARCHITECT CHORUS",
	"blasphemy_caeser": "BLASPHEMY CAESER", "forge_mother": "THE FORGE MOTHER", "arch_golem": "THE ARCHITECT'S GOLEM",
	"void_massacre": "THE VOID MASSACRE", "needle": "CHILD WIELDING NEEDLE", "brothers": "THE BROTHERS",
	"animal_lord": "ANIMAL LORD", "executor": "EXECUTOR", "mother_nature": "MOTHER NATURE", "false_god": "THE FALSE GOD",
	"satan": "SATAN", "the_sun": "THE SUN", "first_prime": "THE FIRST PRIME", "narrator": "", "stranger": "THE STRANGER",
	"volcano_slave": "VOLCANO SLAVE", "kharleming_sacrifice": "KHARLEMING SACRIFICE",
	"baker": "THE BAKER", "washerwoman": "THE WASHERWOMAN", "guard": "THE TOWN GUARD", "elder": "THE ELDER",
	"farmer": "THE FARMER", "child": "A CHILD", "trainer": "THE TRAINER", "storm": "THE STORM",
	"judge": "THE OLDEST JUDGE", "shopkeeper": "THE SHOPKEEPER", "young_guard": "THE YOUNGEST GUARD",
	"tw_woman": "A TOWNSWOMAN", "tw_farmer": "A FARMER", "tw_child": "A CHILD", "tw_baker": "THE SUN-BAKER",
	"nightmare_lord": "THE NIGHTMARE LORD", "king": "THE KING OF HALCYON", "hollow_architect": "THE HOLLOW ARCHITECT",
	"jester": "JESTER", "joker": "JOKER", "figure": "???", "the_sense": "THE SENSE",
}
## Townsfolk: their look (OrdArt.villager) and voice.
const TOWN_LOOK := {"baker": 0, "washerwoman": 1, "guard": 3, "elder": 4, "farmer": 2, "child": 5,
	"tw_baker": 0, "tw_woman": 1, "tw_farmer": 2, "tw_child": 5}
const TOWN_VOICE := {"baker": "town_m", "washerwoman": "town_f", "guard": "town_m", "elder": "town_old", "farmer": "town_m", "child": "town_child",
	"judge": "town_old", "shopkeeper": "town_m", "young_guard": "town_child", "tw_baker": "town_m", "tw_woman": "town_f",
	"tw_farmer": "town_m", "tw_child": "town_child", "nightmare_lord": "satan", "king": "town_old", "hollow_architect": "architect"}

## Portrait scale (portraits are drawn feet-at-origin; this makes them ~230 px tall).
const SCALE := {"judge": 1.8, "shopkeeper": 1.8, "young_guard": 1.8, "tw_baker": 1.8, "tw_woman": 1.8, "tw_farmer": 1.8, "tw_child": 1.5, "nightmare_lord": 1.9, "king": 1.75, "hollow_architect": 1.9, "storm": 1.0, "trainer": 1.75, "baker": 1.8, "washerwoman": 1.8, "guard": 1.8, "elder": 1.8, "farmer": 1.8, "child": 1.5, "volcano_slave": 1.9, "kharleming_sacrifice": 3.4, "stranger": 1.85, "warrior": 1.9, "architect": 1.9, "enlightened": 1.9, "architect_chorus": 0.42, "blasphemy_caeser": 0.78,
	"forge_mother": 0.74, "arch_golem": 0.7, "void_massacre": 0.56, "needle": 1.6, "brothers": 1.5, "first_prime": 1.15,
	"jester": 1.85, "joker": 1.85, "figure": 1.85, "firelord": 1.9}


## The lines for a level ("opening" / "boss"), speakers resolved to real ids. [] = no dialogue.
## kind: "opening" / "boss" / "after" / "storm". "O" = the OTHER hero (always there: the Chase's
## injured one); "{O}" / "{H}" in a line = that hero's name.
static func lines_for(n: int, kind: String, hero: String, partner: String) -> Array:
	var src: Dictionary = {"opening": OPENING, "boss": BOSS, "after": AFTER, "storm": STORM}.get(kind, {})
	if not src.has(n) or StoryLevels.is_open_world(n):
		return []
	var other := "architect" if hero == "warrior" else "warrior"
	var out: Array = []
	var src_lines: Array = src[n]
	if kind == "opening" and n == LevelsLastStretch.FIRST and not StoryProgress.nl_recruited():
		src_lines = NL_RETURN + src_lines                     # He left you after The True Hunt - and comes back
	for l in src_lines:
		var who := String(l[0])
		if who == "H":
			who = hero
		elif who == "O":
			who = other
		elif who == "P":
			if partner == "":
				continue                                   # SOLO: the partner isn't here to talk
			who = partner
		var text := String(l[1]).replace("{O}", StoryLevels.hero_name(other).capitalize()).replace("{H}", StoryLevels.hero_name(hero).capitalize())
		out.append([who, text])
	return out


## DEMILAND'S STRANGER (lore by the user, 2026-11-14): the only one in DemiLand who is still SANE.
## DemiLand is the barriered region of the planet: no one can enter or leave. Abandoned and cursed;
## no advancements were ever made inside, so the walls were never broken. He has been stuck here for
## 10 years. The Ancient Door was open, but its artifacts were given to the Lords of DemiLand, who
## were born with genetic mutations that made them strong.
## One set of talks per stage of the journey (0..3 Lords beaten); each talk is one visit, the last
## one repeats. "H" = your hero.
const STRANGER := [
	# Stage 0: the first meeting / asking about the Ancient Door
	[[["stranger", "...You can see me? You can HEAR me? Then you are not one of them."],
		["stranger", "Forgive me. It has been a long time since anyone answered me with words instead of teeth."],
		["H", "Where am I?"],
		["stranger", "DemiLand. The barriered region of this planet. No one can enter it. No one can leave it."],
		["stranger", "It was abandoned long ago, and cursed. And in here, nobody ever made anything new. No tools, no machines. Nothing."],
		["stranger", "So the walls were never broken. Not once."],
		["H", "How long have you been here?"],
		["stranger", "Ten years. I have walked every wall of this land, and I never found a way out."],
		["stranger", "I am the only one left who still... thinks. The others forgot how."]],
	[["H", "What about the Ancient Door?"],
		["stranger", "The Door. It was open, once."],
		["stranger", "But the artifacts that open it were given away. To the Lords of DemiLand."],
		["stranger", "Three Lords. Three artifacts. Bring them back to the Door... and perhaps it remembers how to open."]]],
	# Stage 1: one Lord is dead / asking about the Lords
	[[["stranger", "You... you killed one of them. In ten years I never saw a Lord fall."],
		["H", "Who are the Lords?"],
		["stranger", "They were born here, like everyone else in DemiLand. But they were born... wrong."],
		["stranger", "Mutations. Something in their blood from the day they were born. It made them stronger than anything else in this land."],
		["stranger", "So the people gave them the artifacts. Who else could keep them safe?"]],
	[["stranger", "Two Lords left. Two artifacts. Rest at the CamTons when you can. The flames remember you."]]],
	# Stage 2: two Lords are dead
	[[["stranger", "Two. TWO. Ten years I waited, and you do it in a day."],
		["stranger", "The last Lord will not give up its artifact easily. None of them were ever... kind."],
		["H", "If the Door opens, what then?"],
		["stranger", "Then for the first time in ten years, I will have something to hope for."]],
	[["stranger", "Go. I will wait here. I am very good at waiting."]]],
	# Stage 3: all three artifacts are free
	[[["stranger", "All three. You actually have all three."],
		["stranger", "Put them in the Door. I do not know what is behind it. Nobody does."],
		["stranger", "But whatever it is... it is not this place."],
		["H", "Come with me."],
		["stranger", "...When it opens. Not before. I have stood at that Door too many times to trust it."]],
	[["stranger", "Go on. Open it. I will be right behind you."]]],
]


## TERRA CRATERUM'S NPCs (lore by the user, 2026-11-15). The VOLCANO SLAVE mines a mountain for the
## lava creatures and tells the main lore; the KHARLEMING SACRIFICE is chained on top of the
## wreck's energy reactor and mostly screams. Freeing one (a strong move on its chains) kills the
## other (the link between them - the chain feeding the reactor - is Claude's invention).
## One talk per visit, the last one repeats. "H" = your hero.
const SLAVE := [
	[["volcano_slave", "...You're not a Kharleming. And you're not made of lava. Then what are you?"],
		["H", "Someone who fell in. Where am I?"],
		["volcano_slave", "Terra Craterum. Once it was a normal land, they say. Green, even."],
		["volcano_slave", "Then an ancient ship of the Kharlemings fell out of the sky. It hit right here."],
		["volcano_slave", "Something leaked out of that ship. Chemicals. The ground drank them... and the ground began to boil."],
		["volcano_slave", "That's where the volcanoes came from. And the lava... the lava woke up."],
		["volcano_slave", "Ever since, it's war. The lava against the Kharlemings. Every day. It never stops."]],
	[["H", "How do I get out of here?"],
		["volcano_slave", "East. Behind the Lava Melter stands a wall of basalt. Nothing gets through it."],
		["volcano_slave", "Nothing except the Kharlemings' own TECHNICIAN'S BREAKER. They use it to blow up a whole colony of themselves when the lava wins."],
		["volcano_slave", "Their Lord keeps one, down in the wreck. Take it. Pile enough of their dead at the wall... and boom."]],
	[["H", "Why are you in chains?"],
		["volcano_slave", "The lava makes me dig. My chain runs deep into the mountain... all the way to the old ship's reactor."],
		["volcano_slave", "My digging feeds its fire. And there's a Kharleming chained on top of it. A sacrifice."],
		["volcano_slave", "Break MY chain, and the reactor has nothing left to eat. It overloads... and that poor thing on top burns."],
		["volcano_slave", "Free the thing on top instead, and the reactor goes cold. The mountain cracks... and buries me."],
		["volcano_slave", "One of us. Never both. A strong blow on the chains would do it. ...I won't ask you which."]],
	[["volcano_slave", "*the pickaxe rises and falls, rises and falls*"]],
]
const SACRIFICE := [
	[["kharleming_sacrifice", "SKREEEEEEE!"],
		["kharleming_sacrifice", "*it rattles its chains, terrified*"],
		["H", "Easy... I'm not here to hurt you."],
		["kharleming_sacrifice", "KREEK! KREEK! KREEEEEK!"]],
	[["kharleming_sacrifice", "*click... click...*"],
		["kharleming_sacrifice", "SKREEEEEEEEEE!"]],
]


## TERRA ORDINARIORUM'S TOWNSFOLK (lore by the user, 2026-11-15): ordinary people of the regular
## land. Ask them ANYTHING about the Storm and they think you are CRAZY - and politely refuse to
## answer. Per person: [first talk, you ask about the Storm, what they say after that].
const TOWN := {
	"baker": [
		[["baker", "Morning, traveller! Fresh bread, still warm. You look like you fell out of the sky."],
			["H", "...Something like that."]],
		[["H", "Have you heard of the Storm?"],
			["baker", "The... storm? It's sunny. It's been sunny all week."],
			["H", "No - THE Storm. The one around the world."],
			["baker", "Ha! Ha ha. ...Oh, you're serious. Here, have a roll. On the house. Rest a little, alright?"]],
		[["baker", "Feeling better? Still thinking about storms? Eat something, dear."]],
	],
	"washerwoman": [
		[["washerwoman", "Mind the puddle! I've washed half the town's shirts today."]],
		[["H", "Do you know anything about the Storm?"],
			["washerwoman", "*she looks at the sky, then at you, then at the sky again*"],
			["washerwoman", "I don't gossip about weather, love. And I don't gossip with strangers who talk to the sky."]],
		[["washerwoman", "*she hums loudly and pretends not to see you*"]],
	],
	"guard": [
		[["guard", "Halt. ...Ah, you're just a traveller. Keep your weapon down in town."]],
		[["H", "Guard - what do you know about the Storm? Is there a way inside it?"],
			["guard", "A way inside a storm. Right."],
			["guard", "Look, friend. I'm going to politely pretend you didn't say that. Move along before the elder hears you."]],
		[["guard", "Still here? No storms today. Move along."]],
	],
	"elder": [
		[["elder", "Welcome to our little town. Nothing ever happens here. That is how we like it."]],
		[["H", "Elder, I need to know about the Storm."],
			["elder", "*the old one's smile freezes for a moment*"],
			["elder", "Child... there are no storms here. There never were. Go and rest. Things will make sense in the morning."]],
		[["elder", "Rest, child. Please. Don't speak of it again."]],
	],
	"farmer": [
		[["farmer", "Wolves? Nah. Only the rabbits steal my carrots. Nothing out here can hurt a fly."]],
		[["H", "Have you ever seen the Storm?"],
			["farmer", "Only storm I know is when my wife sees the mud on my boots."],
			["farmer", "You alright up there? *taps his head* You're not from around here, are you."]],
		[["farmer", "*he keeps a friendly distance now*"]],
	],
	"child": [
		[["child", "Are you a knight?! You've got a weapon! Can I see it? Can I?!"]],
		[["H", "Kid... have you heard about the Storm?"],
			["child", "MAMA! The knight is talking about the scary storm again!"],
			["child", "...Mama says the storm is a story for babies. And that I shouldn't talk to you."]],
		[["child", "*hides behind a barrel and giggles*"]],
	],
}


## ORBIS TERRARUM (lore by the user, 2026-11-15): PURE LORE, only dialogue. "A" = the Architect,
## "W" = the Warrior (both heroes meet here). The Trainer wants the ARCHITECT as his Student.
## The lessons are kept simple for now (the user will give more lore later).
const ORBIS_ARRIVAL := [
	["narrator", "Orbis Terrarum. Warm wind, green grass. Far below, the Storm roars - but up here, not one drop of rain."],
	["narrator", "A closed hut. No one else in sight. And at a table with one free seat... a man, blue from head to toe. He has no eyes."],
	["A", "Who are you?"],
	["trainer", "Visitors! Oh, it's been so long. Sit, sit! I am the Trainer - one of the Learners. At the Trainer level."],
	["W", "The Learners?"],
	["trainer", "Students learn. Trainers teach. And a Master is one who has taught someone everything they know."],
	["trainer", "I have not had a Student in a long while."],
	["A", "We came straight through the Storm. Why doesn't it touch this place?"],
	["trainer", "Orbis Terrarum is highly protected from the Storm. The hut - there are ancient spells put on it."],
	["W", "And who lives in the hut?"],
	["trainer", "My Master. Knowinger. He is out at the moment."],
	["W", "Knowinger?"],
	["trainer", "One of the strongest of all the Learners. You would know it if you met him."],
	["trainer", "Not many of us Learners stayed at Orbis Terrarum. They only visit it from time to time."],
	["trainer", "*he has no eyes, yet he turns his face to the Architect - and keeps it there for a long, long time*"],
	["trainer", "You. Architect. Will you become my Student?", ["I Agree", "I Don't Want That"]],
]
const ORBIS_AGREE := [
	["trainer", "You will? YOU WILL! Ha ha! Wonderful!"],
	["trainer", "Then I promise you this: I will teach you everything I can. And I will help you."],
	["W", "...Looks like we're staying a while."],
	["trainer", "Come back to the table whenever you are ready. Every lesson is a different subject. Learn them all."],
]
const ORBIS_REFUSE := [
	["trainer", "...Oh."],
	["trainer", "*his blue face turns a darker blue*"],
	["trainer", "Then I have nothing to say to you. The bridge is right behind you."],
]
## After the LAST lesson (whichever it is): everything is learned - the Storm stirs (it attacks in
## the next level, not built yet).
const ORBIS_ALL_LEARNED := [
	["trainer", "That is everything I can tell you. You have learned it all, Student."],
	["W", "...Do you hear that?"],
	["narrator", "Far below, the Storm stirs. For the first time since you came, the sky over Orbis Terrarum grows dark."],
]
## LEVEL 80, THE STORM ATTACKS (lore by the user): back at the table, the Trainer is about to say
## WHO CREATED THE STORM - and is cut off.
const STORM_TABLE := [
	["trainer", "Sit, both of you. There is one more thing. The one thing I have not told you."],
	["A", "About the Storm?"],
	["trainer", "About where it came from. The Storm did not simply appear. Someone made it."],
	["W", "Someone MADE that thing?"],
	["trainer", "Yes. The one who created the Storm was-"],
]
const STORM_RUN := [
	["trainer", "The spells - they're BREAKING! It has never come this far!"],
	["W", "Where do we go?!"],
	["trainer", "DOWN! The bridge - RUN, before it falls!"],
]
## At the bottom of the bridge: the town of Terra Ordinariorum. The Storm got there first.
const STORM_TOWN := [
	["narrator", "The town at the foot of the bridge. Quiet. Too quiet."],
	["narrator", "The baker. The washerwoman. The guard. The child. All of them lie in the street."],
	["W", "...No."],
	["A", "They never believed the Storm was real."],
	["trainer", "It does not matter now what they believed. Keep moving. It is still coming."],
	["narrator", "The ground shakes - and opens beneath your feet."],
]
## THE ROAD TO PEACE, level 74: the OTHER hero (the one who chased the Enlightened One) appears on
## the bridge - the Enlightened One sent them there. "H" = you, "P" = the other hero.
const ROAD_REUNION := [
	["P", "WAIT! Wait for me!"],
	["H", "...You? How did you get up here?"],
	["P", "The Enlightened One. He sent me to the bridge. He said you would need help."],
	["H", "Then keep up. And don't get hit."],
]
## The lessons (levels 76-79, any order). [title, lines]
const ORBIS_LESSONS := {
	76: ["THE STORM", [
		["trainer", "Lesson one. Tell me - what IS the Storm?"],
		["W", "A storm. Wind. Lightning. A lot of it."],
		["trainer", "Ha! No. The Storm is ALIVE. We call it a GIANT ANTI-NANO ORGANISM."],
		["A", "An organism? Something alive... that big?"],
		["trainer", "As big as the sky. And like every living thing, it has organs inside it. We call them the Organs of the Storm."],
		["trainer", "That is enough for one lesson. Think about it."]]],
	77: ["THE ORGANS OF THE STORM", [
		["trainer", "Lesson two. The Organs of the Storm."],
		["trainer", "The Storm is not one thing. It is many parts, working together - like a body."],
		["trainer", "There is an ALL-SEEING EYE. Wherever the Storm looks, it sees everything."],
		["trainer", "There is the HEART. Its main core."],
		["A", "Then the Heart is the most important one."],
		["trainer", "No. The main core - but not the most important. And nobody has ever seen it."],
		["trainer", "Then there are the VESSEL HALLS. The LUNG. The STOMACH. And the ACID PIT."],
		["W", "A storm with a stomach..."],
		["trainer", "A storm with everything a body needs. Remember their names."]]],
	78: ["THE STORM'S RANGE", [
		["trainer", "Lesson three. How far can the Storm reach?"],
		["A", "It reached all the way down into the town."],
		["trainer", "Its range is HALF OF THE PLANET."],
		["W", "Half... of the whole planet?"],
		["trainer", "And it can send all of its matter down onto the ground. Rocks. Lightning. Hands. Fingers."],
		["trainer", "But hear this: it cannot take matter that does not belong to it."],
		["A", "So it can throw everything at us... but it can't take us."],
		["trainer", "You learn quickly, Student."]]],
	79: ["THE STORM'S WEAK POINTS", [
		["trainer", "Lesson four. Its weak points."],
		["W", "Finally. How do we hurt it?"],
		["trainer", "Its weak points are its ORGANS. Every Organ that dies, the Storm feels."],
		["trainer", "And if ALL of its Organs die... the Storm itself will open its BRAIN."],
		["A", "Its brain. And then?"],
		["trainer", "Then you choose. You can KILL it..."],
		["trainer", "...or you can CONTROL it."],
		["W", "Control the Storm..."],
		["trainer", "Slowly, Student. First you learn. Then you fight."]]],
}


## THE ABANDONED TOWN (level 81, lore by the user 2026-11-21). A town that walled itself in to keep
## every danger out. 500 years without danger - but 500 years ago the NIGHTMARE came (first as a
## plain traveller; everyone sensed something was wrong) and killed half of them, then burned other
## lands. Their religion is THE SUN: they pray to be blessed with Knowledge and Strength (they do not
## know she is dead). Very friendly - and they never leave their borders.
## The FIRST talk with each of the three is their part of the lore ("lore" talks); all three heard ->
## GO TO LEFT. Per person: [first talk, second talk, what they say after that].
const ABANDONED := {
	"judge": [
		[["judge", "A visitor. Goodness... a VISITOR. Sit, sit. I am the Oldest Judge. It is the only name I have left."],
			["H", "What is this place?"],
			["judge", "A town that chose to be forgotten. Our founders built the wall to keep every danger of the world outside."],
			["judge", "And it worked. Five hundred years without a single danger. Not one."],
			["H", "Then why does everyone keep looking over their shoulder?"],
			["judge", "...Because five hundred years ago, one danger DID come. Before the wall was finished."],
			["judge", "He came as a traveller. Plain clothes, a polite smile, a tall hat. He asked for bread and a bed."],
			["judge", "Nobody could say what was wrong with him. But everybody FELT it. The dogs would not stop crying."],
			["judge", "We called him the Nightmare. In one night he killed half of us. Half. My great-great-grandfather wrote down every name."],
			["judge", "Then he simply... walked away. And we finished the wall."]],
		[["judge", "The records are in the courthouse. Nobody reads them any more. Nobody wants to."],
			["judge", "Speak with the Shopkeeper and the Youngest Guard, if you have not. They know the parts I would rather forget."]],
		[["judge", "Rest your legs, visitor. Old towns are slow towns."]],
	],
	"shopkeeper": [
		[["shopkeeper", "A customer! A REAL one! Welcome, welcome - everything is half price for anyone from outside. Which is no one. So: you!"],
			["H", "Do you get many travellers?"],
			["shopkeeper", "Not in five hundred years, friend. Nobody comes in, nobody goes out. We don't leave the borders. Ever."],
			["shopkeeper", "My grandmother's grandmother traded with the caravans, back before the wall. The last caravans told stories..."],
			["shopkeeper", "...about the man who walked out of here after the bad night. The Nightmare. Wherever he went, things BURNED."],
			["shopkeeper", "Whole towns. Whole forests. Lands I don't even know the names of - burned black. Then the caravans stopped coming."],
			["shopkeeper", "But hey! That's old news. Bread? Rope? A lovely candle? ...No? Well, the smile is free."]],
		[["shopkeeper", "We're friendly folk, honest. We just like the wall where it is. Between us and everything else."]],
		[["shopkeeper", "Back again! I knew you'd miss me."]],
	],
	"young_guard": [
		[["young_guard", "H-halt! Who goes... oh. OH! You're real! Nobody new has EVER come into town!"],
			["young_guard", "I'm the Youngest Guard. I guard the left gate. Nothing ever comes. But I guard it REALLY well."],
			["H", "What do the people here believe in?"],
			["young_guard", "The Sun, of course! She watches over us. Every morning the whole town prays to her."],
			["young_guard", "If we are good, one day she will bless us. Knowledge and Strength - so we never have to be afraid again."],
			["young_guard", "You've travelled... have you seen her? Up close? Is she as beautiful as they say?"],
			["H", "*you remember the peak, and her light going out... you say nothing*"],
			["young_guard", "...You're quiet. That's alright. She's shy too, I think. She hasn't answered our prayers in a while."],
			["young_guard", "Oh - and don't go past my gate to the LEFT. There's an old cave out there. Nobody goes near it. Nobody."]],
		[["young_guard", "The elders say the cave is where the bad night ended. I've never seen it. I don't want to."]],
		[["young_guard", "Still on guard! The Sun sees everything, so I stand up straight."]],
	],
	"tw_woman": [
		[["tw_woman", "Oh! A new face! I've seen the same two hundred faces my whole life."]],
		[["tw_woman", "Is it true the world outside has mountains? BIG ones?"]],
	],
	"tw_farmer": [
		[["tw_farmer", "Inside the wall the soil is good and the rain is gentle. Why would anyone ever leave?"]],
		[["tw_farmer", "My plough is older than my grandfather. Works fine."]],
	],
	"tw_child": [
		[["tw_child", "Are you from the SUN? You fell out of the sky! Mama, it fell out of the SKY!"]],
		[["tw_child", "When I grow up I'm going to be a guard. Like the Youngest Guard. But taller."]],
	],
	"tw_baker": [
		[["tw_baker", "Sun-bread! We bake it round, just like her. Take one, for the road you won't be taking."]],
		[["tw_baker", "Every loaf is a little prayer. Don't tell the Judge, he thinks I'm silly."]],
	],
}

## THE NIGHTMARE'S CAVE: the Nightmare Lord asleep in his chains, and the CHOICE.
const NIGHTMARE_FOUND := [
	["narrator", "Chains as thick as an arm hold him against the rock. He breathes slowly. Smoke curls out of his nose with every breath."],
	["narrator", "The floor is black with old blood and burned charcoal. Whatever happened here, it happened a very long time ago."],
	["H", "...The Nightmare. Still here. Asleep.", ["Cut him and wake him", "Unchain him, let him sleep", "Leave him be"]],
]
const NIGHTMARE_WOKE := [
	["nightmare_lord", "...Mm. Light. Someone has... found me."],
	["nightmare_lord", "Five hundred years in the dark. And a stranger with a blade is the one who wakes me."],
	["nightmare_lord", "Thank you. Truly. I will not forget your face."],
	["nightmare_lord", "...I am so very hungry."],
]
const NIGHTMARE_CARRIED := [
	["narrator", "The chains fall. He slumps to the floor - and does not wake."],
	["H", "...Heavier than he looks."],
]
const NIGHTMARE_LEFT := [
	["H", "...Sleep. Some doors are better left shut."],
]


static func npc_talk(lines: Array, visit: int) -> Array:
	return lines[clampi(visit, 0, lines.size() - 1)]


## The stranger's talk for this stage of the journey and this visit.
static func stranger_talk(stage: int, visit: int) -> Array:
	var talks: Array = STRANGER[clampi(stage, 0, STRANGER.size() - 1)]
	return talks[clampi(visit, 0, talks.size() - 1)]


## The stranger: a tall hood, a ragged cloak, two pale eyes and a swinging lantern (feet at 0, 0).
static func draw_stranger(c: CanvasItem, t: float) -> void:
	var sway := sin(t * 1.3) * 2.0
	var cloak := PackedVector2Array([Vector2(-26, 0), Vector2(-20, -52), Vector2(-16 + sway * 0.3, -96), Vector2(0 + sway * 0.5, -118),
		Vector2(16 + sway * 0.3, -96), Vector2(22, -50), Vector2(28, 0), Vector2(14, -6), Vector2(4, 0), Vector2(-8, -5)])
	c.draw_colored_polygon(cloak, Color(0.13, 0.11, 0.12))
	c.draw_polyline(cloak + PackedVector2Array([cloak[0]]), Color(0, 0, 0), 3.0)
	c.draw_colored_polygon(EnemyArt.ellipse_points(Vector2(sway * 0.5, -100), 11, 10, 16), Color(0.02, 0.02, 0.03))   # The dark inside of the hood
	var blink := fmod(t, 4.0) < 0.12
	if not blink:
		for ex in [-4.0, 4.0]:
			c.draw_circle(Vector2(sway * 0.5 + ex, -101), 2.2, Color(0.85, 0.9, 1.0))
	# Staff and lantern
	c.draw_line(Vector2(20, 0), Vector2(22, -86), Color(0.30, 0.20, 0.12), 4.0)
	var lp := Vector2(22, -86) + Vector2(sin(t * 2.0) * 4.0, 14.0)
	c.draw_line(Vector2(22, -86), lp, Color(0.2, 0.2, 0.2), 1.5)
	c.draw_circle(lp + Vector2(0, 6), 14.0, Color(1.0, 0.6, 0.25, 0.18))
	c.draw_rect(Rect2(lp + Vector2(-5, 0), Vector2(10, 12)), Color(1.0, 0.72, 0.35))
	c.draw_rect(Rect2(lp + Vector2(-5, 0), Vector2(10, 12)), Color(0.1, 0.08, 0.06), false, 1.5)


static func name_of(id: String) -> String:
	if id == "firelord":
		return "THE NIGHTMARE LORD"
	if id == "warrior" or id == "architect":
		return StoryLevels.hero_name(id)
	return String(NAMES.get(id, id.to_upper().replace("_", " ")))


## Which voice blip a speaker uses (Blips.PROFILES).
static func blip_of(id: String) -> String:
	if id == "firelord":
		return "satan"
	if TOWN_VOICE.has(id):
		return String(TOWN_VOICE[id])
	return id if Blips.PROFILES.has(id) else "narrator"


static func portrait_scale(id: String) -> float:
	if SCALE.has(id):
		return float(SCALE[id])
	return float(StoryBoard.FIGURE_SCALE.get(id, 0.3)) * 6.0      # The board's tile size, made big


static func draw_portrait(c: CanvasItem, id: String, t: float) -> void:
	match id:
		"warrior", "architect":
			StoryLevels.hero_art(id).call("draw_portrait", c, t)
		"enlightened":
			EnlightenedOneArt.draw_portrait(c, t)
		"stranger":
			draw_stranger(c, t)
		"volcano_slave":
			CraterWorld.draw_slave(c, Vector2.ZERO, t, false)
		"kharleming_sacrifice":
			Kharleming.draw_bot(c, {"t": t * 3.0, "pose": "idle", "moving": true})
		"trainer":
			OrbisArt.trainer(c, t, "calm")
		"storm":
			StormArt.draw_portrait(c, t)
		"baker", "washerwoman", "guard", "elder", "farmer", "child", "tw_baker", "tw_woman", "tw_farmer", "tw_child":
			OrdArt.villager(c, int(TOWN_LOOK[id]), t)
		"judge", "shopkeeper", "young_guard":
			TownArt.npc(c, id, t)
		"nightmare_lord", "firelord":
			FireLordArt.draw_portrait(c, t)
		"jester", "joker":
			PranksterArt.draw_portrait(c, id, t)
		"figure":
			PranksterArt.draw(c, "jester", {"t": t, "pose": "idle", "shadow": true})
		"the_sense":
			TheSense.draw_aura(c, {"t": t, "pose": "idle"})
		"king":
			HalcyonKing.draw_portrait(c, t)
		_:
			StoryLevels.draw_portrait(c, id, t)
