---
class: state
validity: current
type: reference
---

# Game content

Back to [Summary](SUMMARY.md).

## Name

The game is **Universal Beatdown**. Its old name was Universal Showdown. The domain is still universalshowdown.com (see [To-do list](Todo.md)).

The game icon (`icon.png`, 512 px) shows the 4 fighters (Architect, Warrior, Nightmare Lord, Enlightened One), each on a glow in their own colour. It was rendered from their in-game art on 2026-11-08.

## New detailed looks from the user's concept art (2026-11-15)

The user drew 6 concept arts. The fight models, and every portrait (Character Select, dialogue, board, menus), were made more detailed to match them. The current colour palettes and all animations are kept (the user's rule).
- **Warrior:** a dark visor band with one glowing eye and a little antenna; a STUDDED shoulder; a vest with lapels, a tie and a belt; striped arms and legs with knee patches; CLAWED hands and feet.
- **Architect:** a faceted, riveted chest plate; a HEXAGON core; two round eyes behind the visor; segmented, riveted limbs (zig-zag seams); three mechanical fingers; a bow knot on the belt.
- **Enlightened One:** a tall POINTED hood with spiral lines; diamond lines and a HEART on the breastplate; spiral patterns on the legs; studs on the gauntlets.
- **Nightmare Lord:** a tall dark TOP HAT with a red band and a round emblem; a frayed, shaggy suit; long CLAWED fingers; pointed shoes; a belt.
- **The Trainer:** a slim body and very long limbs that taper to POINTS, dark joint marks, a small round head (still all blue, no eyes).
- **The Storm, its TRUE SHAPE** (`scripts/story/orbis/StormArt.gd`):
  - What it is: a colossal flying ray-like creature covered in EYES and dark organ spots, with a long hooked neck ending in a claw crest, a segmented tube on its back, and debris circling it.
  - Where it's seen: far away over Ordinariorum's horizon, in the sky above the bridge (The Road to Peace and level 80), and coming down when it breaks into Orbis Terrarum. It also has a dialogue portrait ("storm").
- Checked: a side-by-side render, and a CPU fight with every playable fighter with no drawing errors. Not looked at by the user yet.

## Playable fighters

Versus mode has 6 fighters. Each fighter has an attack, special moves, a CPU opponent and lives; all but one have G-Gauge ultimates. The **APHA Architect** has 7 powers and Flight instead (see below).

| Fighter | Style | Moves 1 / 2 / 3 | Ultimates (G) |
|---|---|---|---|
| The Mighty Architect | Zoner, explosives | Rocket Delivery, HNCT Triangle Bomb, Armaggedon Drill | Void Goo (2 bars), Full Arsenal of the Hexagon (3 bars) |
| Warrior | Shadow swordsman | Clinging Grab, Royal Destiny, Eternal Grasp | Mini Eternal Grasp (1), Shadow Swarm (2), The Fall of the Physic (3, time stop) |
| Nightmare Lord | Fire, bats, pressure | BloodFlame Spit, Bat Escape, Launch O' Spikes | Double Trouble (1), Volatile Nightmare (2), The Ritual of the Troupe (3) |
| The Enlightened One | Light beams, healer | Beam Blast, Lord's Heal, Helpers! | Godly O' Light (1), Throne (2), Enlightened Gorilla Form (3) |

The full list of fighters and moves is in `scripts/CharacterRoster.gd`.

### Anti Architect (added 2026-11-11, Versus + Story + Extensions + Map Catalogue)

The Architect's model and animations with reversed (negative) colours: black armour, orange limbs, orange core. An aggressive rusher built to Onslaught a lot: the flash comes after only 2 punches, and Workflies and Anti Laser can be Onslaughted too. Numbers: `data/AntiArchitectData.gd`; code: `scripts/anti/`.

- **1 Workflies:** 2 flies that home in on the enemy (no target: straight ahead, then back). 3 each.
- **2 Anti Laser:** thin orange laser, long range, pierces every enemy in the line. 9.
- **3 Overcharge:** charges briefly, then explodes around him (11). Costs him 2 HP (never lethal).
- **G1 BattleFlies:** 3 faster flies, each hits twice (4 per hit).
- **G2 Energy Pool:** energy juice spills under him, 2 damage every 0.5 s for 5 s.
- **G3 Never Out Of Plans:** a metal clump forms in front of him and explodes (16): energy pools, battle flies, metal shards and energy shards fly out everywhere.
- **Story Mode:** has a Story-only buff like the other heroes (punch 5, laser 13, Overcharge 15, shorter cooldowns). Same 2 flasks (R), refilled after the boss intro.

### APHA Architect (added 2026-11-09, Versus only)

A dark, very powerful version of the Architect: black helmet, black metal chest, faint dark green, a slimmer athletic build, and black **Creation Gloves** on both hands with sigils glowing in different colours. **2500 HP, no G Gauge**, and **every punch is an Onslaught punch** (18 damage). His powers hit very hard on purpose. All numbers are in `data/AlphaArchitectData.gd`; code in `scripts/alpha/`.

- **E = Flight on / off.** Flying: Jump = up, Crouch = down. Punches become **Air Charges** (24). Powers switch to their air variants (shown in the HUD list).
- **1 Thunderclap:** electrified shockwave (30 + stun). Air: compressed wind tornado (45 + stun).
- **2 Godly Touch** (ground only): 25 + 3 random debuffs for 6 s, from Slow, Burn, Poison, Weakened damage, Blind, Stun, Confusion, Defense Down, Life Drain.
- **3 Barrage of Vadis:** 3 clones, 12 fist hits x 7. Air: the clones shoot 9 lasers x 10.
- **4 Portal Manifestation:** a portal throws homing rocks, metal shards, energy orbs and debris (9 each) for 2.6 s.
- **5 Pure Implosion of Decay** (cinematic): flies up, gas gathers into a ball in slow motion, throws it down: implosion 70 + a decay field.
- **6 World Implosion Bomb** (cinematic + cutscene): an energy rod forms and duplicates, he flies up, a cutscene shows him over the Earth throwing the rods through it, then 2 rods crash onto the enemy (130 each).
- **7 World Opening** (cinematic): eyes close, a barrier covers the area, giant hands tear at everything inside (8 x 16, then a final rip of 80).
- During 5-7 everyone else is frozen, he can't be hurt, and the camera zooms with black bars.
- Keys 4-7 and E are new keys; on phones the touch controls add buttons 4-7 (right to left) and FLY.
- Tested by script: every power on the ground and in flight, all 3 cinematics, and a CPU-vs-CPU fight. **Not played by hand yet**, and he is not balanced against anyone (on purpose very strong).

**Story Mode buffs (since 2026-11-10: STORY ONLY, Versus uses the normal numbers).** The Warrior buff from 2026-11-08 used to apply everywhere; now it is only in Story, and the Architect got the same kind of buff. The numbers are in `apply_story_buff()` at the bottom of `data/WarriorData.gd` and `data/ArchitectData.gd`; `StoryManager` applies them to your hero and your Colosseum 5 partner. Checked by script (Story fighters get the buff, Versus keeps the normal numbers); not balanced by hand yet.

| Warrior move | Story (Versus) |
|---|---|
| Sword | 5 dmg (3) |
| Clinging Grab | 7 dmg, Onslaught 10, 3.5 s cd (5 dmg, 7, 5 s) |
| Royal Destiny | 12 s cd (17) |
| Eternal Grasp | 5 per spike, 13 s cd (4, 20 s) |
| Mini Eternal Grasp | 4 per spike (3) |
| Shadow Swarm | 30 (25) |

| Architect move | Story (Versus) |
|---|---|
| Punch | 5 dmg (3) |
| Rocket Delivery / Triple Rocket | 13 dmg, 4.5 s cd (10, 6 s) |
| HNCT Triangle Bomb | 26 dmg, 8.5 s cd (20, 12 s) |
| Armaggedon Drill | 5 + 6 x 5 = 35 dmg, 10 s cd on hit / 14 s on miss (28, 15 / 20 s) |
| Void Goo | 2 dmg per tick (1) |

**Architect look (2026-11-10):** redrawn less bulky and more athletic: broad shoulders, V-shaped chest plate with pecs, visible abs, narrow waist, leaner arms and legs, slightly smaller helmet; the blue core sits on the chest. Only the drawing changed (`ArchitectArt.gd`), not his hitbox.

### The Mimic (added 2026-11-14, Versus only)

A big SKELETON of pure steel: a metal skull with red pupils, spine, ribcage, pelvis, thin steel bones. Bigger body (84 x 160 instead of 64 x 128), 130 HP, 80% knockback, slower. His punch can't be Onslaughted. Code: `scripts/Mimic.gd`, `MimicArt.gd`, `ai/MimicAI.gd`, numbers in `data/MimicData.gd`.

| Move | What it does |
|---|---|
| Punch | 4 dmg |
| 1 Shredding Fist | Lunging stab (5); on hit the forearm-blade GRINDS: 4 x 2 = 13 total, 6 s cd |
| 2 Stab Kick | The shin becomes a spike: 9 dmg, HIGH knockback, 8 s cd |
| 3 Wings of Lies | Steel wings out of the spine, he spins ~1 s: hits all around, ~18 total, 14 s cd |
| G1 Recital of Steel | Shredding Fist 7, Fist 5, Shredding Kick 11 (= 23); faces the enemy before each hit |
| G2 Eating Fear | Grab; the ribcage opens into a maw and chews (4 + 6 x 3 = 22), then spits them out |
| G3 Stolen Skin | Bite (8). On a hit on a PLAYABLE fighter he BECOMES them for 30 s: a copy with their body and moves, your keys (or their CPU). Every hit on the copy is the Mimic's HP; the copy falling off = he falls. Bosses / enemies / the Dummy / another Mimic can't be copied: a 16-dmg bite instead. |

Achievements: Stolen Skin (become someone), Wearing Your Face (K.O. them while wearing their skin), plus the usual Versus ones for every fighter. Checked by script: every move + ultimate hits, the skin starts, forwards damage and ends cleanly; a 20 s CPU-vs-CPU fight ran without errors (the Mimic won it clearly: watch his balance). Not played by a human.

### The Technician (added 2026-11-16, Versus only, Claude's own character)

The user's three rules: can't Onslaught, balanced with the others, canon to the lore.
- **Lore (Terra Craterum):** the Kharleming Technicians were the engineers of the ancient ship (the Technician's Breaker is named after them). One survived the crash: a small Kharleming driving a walking RIG built from the wreck's scrap. It never took a side between the lava and the Kharlemings.
- **Look:** steel rig, a glass dome head with the Kharleming inside, a cyan core, a hazard stripe, a wrench arm, a cable claw and an antenna backpack.
- **Stats:** 100 HP, speed 320, normal body. A zoner: strong at range, weak up close.
- **Code:** `scripts/technician/` (Technician.gd, TechnicianArt.gd, TechGadgets.gd), `scripts/ai/TechnicianAI.gd`; the numbers are in `data/TechnicianData.gd`.

| Input | Move |
|---|---|
| Click | Wrench, 5 dmg (no Onslaught) |
| 1 Scrap Turret | 9 s cd; a turret fires 4-dmg bolts at the nearest foe for 6 s; one at a time; foes attacking next to it smash it |
| 2 Cable Hook | 7 s cd; a cable flies 400 px: 6 dmg and yanks the foe to him |
| 3 Spark Coil | 10 s cd; electric ring (radius 150): 9 dmg + 0.6 s stun |
| G1 Repair Protocol | heals 3 x 6 HP over 3 s |
| G2 Colony Drones | 3 homing drones, 6 dmg each |
| G3 The Technician's Breaker | thrown 260 px ahead, beeps 3 times (1.5 s), then an UNBLOCKABLE 30-dmg blast, radius 250: run out of the red circle |

**Balance (CPU vs CPU, 2026-11-16):**
- The Technician won 4 of 12: it beat the Warrior and the Architect on both sides, and lost to the Nightmare Lord, the Enlightened One, the Mimic and the Anti Architect.
- Baseline from the same test: against those four, the Warrior won 1 of 8 and the Architect 0 of 8. So the Technician sits a bit above the two main heroes and below the strongest four.

### Versus hero buff (2026-11-17)

The user chose "only buff the heroes" (the other fighters stay untouched).
- **Numbers:** the Warrior and the Architect now use their Story Mode buff numbers in Versus too. Story Mode is unchanged.
  - Architect: punch 5, rocket 13 / 4.5 s, HNCT 26 / 8.5 s, drill 35 / 10 s, goo 2.
  - Warrior: sword 5, grab 7 / 3.5 s, Royal Destiny 12 s, Eternal Grasp 5 per spike / 13 s, mini spikes 4, beam 30.
- **CPU:** their CPU now attacks enemy minions within 220 px (BaseAI `hunt_minions`).

**Result vs the Nightmare Lord, Enlightened One, Mimic and Anti Architect (CPU vs CPU, both sides):**
- Warrior: 1/8 → 4/8. Architect: 0/8 → 3/8.
- They now beat the Mimic and (mostly) the Anti Architect.
- They still lose every match to the Enlightened One (7-9 s fights: its Helpers deal ~65 damage per match) and to the Nightmare Lord. The Technician is now probably weaker than the heroes: re-test it.

Achievement: "Colony Breaker, Personal Edition" (throw the Breaker). Not played by a human yet.

### Jester and Joker (added 2026-12-06, Versus + Story level 178)
- **Lore (Belly of the Monstrosity):** two humans living in the sewers under the Storm. Jester wears green + gold, Joker silver + blue; small armour fragments, regular human skin. Named for spreading havoc in the Storm. They like explosives, are agile and love flames.
- **Unlock:** locked in Versus until you leave their fire (Story level 174). You pick one of them there; that one is your fighter in level 178.
- **Code:** `scripts/prankster/` (Prankster.gd + Jester.gd / Joker.gd, PranksterArt.gd, PranksterGadgets.gd, PranksterFoe.gd for the Story versions), `scripts/ai/PranksterAI.gd`, numbers in `data/PranksterData.gd`. Every flame sets the target BURNING.
- **Jester (92 HP), the trapper:** 1 Bomb Plant (up to 3, a foe near one sets it off), 2 Firecracker Hop (flips back, leaves firecrackers), 3 Flame Fan. G1 Bomb Spin, G2 Minefield (5 mines), G3 The Grand Finale (fireworks rain).
- **Joker (95 HP), the thrower:** 1 Grenade Toss, 2 Smoke Roll (can't be hit, leaves fire), 3 Fire Wheel (2 hits, can't be stopped). G1 Sticky Bomb, G2 Bomb Spin (bigger), G3 The Big Laugh (grenades everywhere, then a blast).
- **Achievements:** Spin Cycle (2 foes in one Bomb Spin), Stuck With It, The Big Laugh, The Grand Finale.
- **Not balanced against the others yet** and not played by a human.

## Match extras

- **Epic countdown** at the start of every Versus match: 3, 2, 1, GO!, with screen shake, flash and drum hits.
- **Move names show big on screen** (yours higher, the opponent's lower), shrunk to fit.
- **Dummy fights:** you and the Dummy have infinite lives.

## Fights-mode bosses (Enemy Test)

Each has its own music. Minos and Sisyphus speak voice lines (text-to-speech for now, also shown on screen). They use mythology names, not ULTRAKILL's.

- **King Minos** (180 HP): Serpent Slam, Judgment Kick, Ghost Serpent, Prime Combo, Ground Eruption.
- **Sisyphus** (200 HP): Boulder Throw, Chain Slam, Sisyphus Punch (breaks guard), Ground Shatter. Rage Mode below 50%.
- **Geyron** (190 HP): white dragon with a light-blade tail: Light Sword Slash, Holy Beam, Wing Dash, Judgment Spears, Angel Flurry. Roars only.
- **Kokusen** (2500 HP, added 2026-11-10, Versus / Enemy Test only, not in Story): a towering sorcerer with a dark crimson head, **four glowing eyes**, a cruel grin and a long flowing black robe. He **flies** (switches between ground and air by himself, and follows you up if you go high). Every melee hit is an **Onslaught**. Music: `boss_satan`. Code: `Kokusen.gd` + `KokusenFx.gd`.
  - **Sorcerer Strike** (melee, 5, Onslaught)
  - **1 Cut**: tens of slashes forward (aimed at you in the air), 2 each, at most 4 can hit you
  - **2 Underground Flame**: ground = 5 giant rolling fireballs that set the floor on fire; air = many smaller, faster fireballs at you
  - **3 Greatest One** (ground only, grab): hand slammed into his chest, lunge, grab, 6 slow rips (3 each) - he always fails to tear you apart, you break loose and he staggers; mash to escape early
  - **4 Unknown Force**: ground = pulls you in (short stun); air = repels you far away (6 damage)
  - **5 Meteor Rain** (cinematic): you freeze while he flies up; a cutscene shows him above the Earth summoning a meteor shower that burns up in the atmosphere, only one survives; back in the arena you can move again: debris falls first, then the giant meteor (20, unblockable) on a red warning mark
  - **6 No Fear In Sight**: barrage of flame slashes, 3 each, at most 4 can hit you
  - **7 Closed World** (cinematic): close-up as his four eyes open wide; then a circle of fire surrounds the arena and sends flame slashes, fire pillars (warning on the floor) and debris for ~3.5 s (at most 6 hits), ending in a blast that hits everyone inside (8)
  - He cannot be hurt during his two cinematics. The cinematics never come in the first 14 / 26 s of a fight. Phase 2 below 50% HP: faster, attacks more often, more slashes.
  - **Balance:** in a CPU Warrior test he dealt about 100 damage in 30 s, including both cinematics (forced early for the test). With 2500 HP the fight is very long on purpose; tune `HP`, the volley caps (`CUT_CAP`...) and pattern damage in `Kokusen.gd`. Not played by hand yet.

They were only tested CPU vs boss. The code is in `scripts/enemies/bosses/`.

## Story Mode enemies

Colosseum 1: Parasite, Demon Brute, Hydra-Mutant, Rock Golem, Kharleming, the Blinded Lord (boss). Colosseum 2: Enlightened Guard, Enlightened Follower, God Crawler, Rot Stray, Architect Chorus (mini-boss), Blasphemy Caeser (boss). See [Story Mode](StoryMode.md).

## Versus enemies (Enemy Test)

You can fight any of these 7 enemies with any fighter:

- Rotor (boss: bark waves, fetch balls, enraged below 50% HP)
- King Frog
- Frost Jarl Hrimgar (stands in for Kratos)
- Archangel Raphael
- Elton John
- Abraham Lincoln
- Cyber T-Rex

Enemies have 60-70 HP and 2-3 telegraphed attacks.

## Enemy system

All enemies, in Versus and in Story Mode, use the same system: `BaseEnemy` + `EnemyPattern` + `EnemyHUD`. Thus a new enemy is easy to add.

- Each enemy has a small HP bar above it.
- Attacks are telegraphed before they hit.
- In a group, at most 2 enemies attack at the same time.

## Arenas and the Map Catalogue

Versus has **30 arenas**: the Test Arena, the Void Arena, and **every Story Mode map** from Colosseums 1-5 (near-duplicates left out). Story maps are fought as floating islands with their backdrop, floor and fog (no cave walls, so you can still knock each other off). They all use one scene, `scenes/StoryMapArena.tscn`, dressed by `scripts/VersusMap.gd`; the list is in `scripts/ui/MapCatalog.gd`.

The **Map Catalogue** (Main Menu > MAP CATALOGUE, or CHANGE ARENA) shows every map as a card with a still picture and where it comes from. Click a card to see the map big (also a still picture), with its description and SELECT ARENA / FIGHT HERE / CLOSE.

## Settings and Match Settings (separate screens)

- **Settings** (Main Menu): graphics, **FPS Counter** (moved here from Sandbox on 2026-11-11, saved, works in Versus AND Story), touch controls AUTO / ON / OFF, **Touch UI Size** (60%-160%, saved on the device), controller help, Music / SFX volume, Mute.
- **Match Settings** (the pre-fight screen, after PLAY): Lives, Enemy Lives, and Sandbox (damage, gauge and cooldown multipliers, God Mode).

## Main Menu (2026-11-11)

Buttons in two columns next to each other: PLAY / STORY MODE / SWITCH CHARACTERS (left) and MAP CATALOGUE / ACHIEVEMENTS / SETTINGS (right), with **EXIT** under them (hidden on the Web build, where a game can't close the browser tab).

## Achievements (added 2026-11-11)

**139 achievements**, all in one list in `scripts/achievements/Achievements.gd` (saved to `user://achievements.cfg`). Each has its own code-drawn artwork (`AchievementArt.gd`): a framed card with the real portrait of the boss / character / enemy, or a big icon, plus a corner emblem. Unlocking one slides a pop-up in on the left (`AchievementToast.gd`). **Main Menu > ACHIEVEMENTS** shows a grid (unlocked = coloured, locked = almost black); hover or focus a card to see what you did / have to do. Tabs: All / Versus / Story / Challenges / Secret.

- **Versus** (never in Sandbox): First Blood; win without Powers / Blocking / G Gauge; for EVERY character and enemy: *Trophy* (beat them) and *Bare Hands* (beat them without Powers, Blocking AND G Gauge); *Main* (win as each character); Roster Breaker; Monster Hunter.
- **Story**: a *Trophy* for every boss, mini-boss and extension boss (e.g. "Blinded Lord Trophy"); *Pure Faith* (beat that boss level without Blocks, Healing, G Gauge AND Powers); *Solo* for every Colosseum 5 boss; 6 hard levels; both Shining choices; Colosseum 1-5 Conquered; per Colosseum x 4 challenges (e.g. "Colosseum 1: Powerless" = the No Powers badge on every level); One Hero, One Road (all of C5 solo); Deep Explorer; badge counts; 2 Anti Architect ones.
- **Multi-Multi-Multiversal Level Of Power** (secret): every Colosseum 5 level cleared SOLO with each of the four challenges (separate runs allowed). Reward: **Galaxy skins** for the Architect and the Warrior (deep-space colours + twinkling stars, `GalaxySkin.gd`), worn in Versus and Story, switch on / off in the Achievements menu.
- **Badges** (Story): every cleared level gives one badge per challenge kept (No Powers, No Blocks, No Healing, No G Gauge) + SOLO in Colosseum 5. Shown as small coloured icons on the board tiles and on the LEVEL CLEAR banner. Saved in `story.cfg` (Story RESET clears them; achievements stay).
- What counts is tracked on the fighter (`Fighter.used`): a power = a move 1/2/3 that actually went off (or an Onslaught upgrade), a block = holding block, G Gauge = any ultimate, healing = any HP healed (flasks too).
- **Adding new ones:** one `_add(...)` line + an `unlock("id")` where it's earned. New Versus characters / enemies get theirs automatically; a new Story boss only needs a line in `BOSSES`.

On the touch controls, the move buttons sit in a row ordered **1, 2, 3 from right to left** (1 is nearest the right edge), above ATK. JUMP, BLOCK and G sit on the inner ring.

## Keyboard controls

| Action | Main keys | Alternate keys |
|---|---|---|
| Move | A / D | Left / Right arrow |
| Jump | W | Up arrow |
| Crouch | S | Down arrow |
| Attack | Left mouse button | Space |

The alternate keys are added in `CombatManager.register_alt_keys()`. Block (F), the moves (1, 2, 3) and the ultimate (G) have no alternate keys.

## Story enemies + bosses in Versus (added 2026-11-13)

33 Story opponents can be fought in Versus (Character Select > ENEMY TEST), each **only once you have met it in a Story level** (saved per save file; old saves count every enemy of the levels already cleared; RESET story locks them again). List + numbers: `STORY_ENEMIES` / `STORY_BOSSES` in `scripts/enemies/EnemyManager.gd`.

- **14 stronger enemies:** Hydra, Rock Golem, Atomic Creation, Hollow Masker, Pained One, Devilish Grin, Ambusher, Camel Rider, Saint Warrior, Oven Owner, Tribe Brute, Pelt Cultist, Husk, Humane Serpent. Versus HP = 1.6x their Story HP (at least 70).
- **19 bosses** with their own Story boss music: Blinded Lord, Forge Mother, Architect's Golem, Needle, the Brothers, Animal Lord, Executor, Mother Nature, False God, Satan, First Prime, Enlightened One, Caeser's Grave, Saint Golem, Forge Father, Radioactive Chorus, Tribe Master, Last Tiger, Tree Lord.
- **Scaled for a 1-v-1 against a normal Versus hero:** fought WITH the CPU partner in Story (Colosseum 5) = HP x0.70, damage x0.85; fought with DEEP FAITH = HP x0.85, damage x0.88 more (False God + Satan get both: ~60% HP, 75% damage). Multi-form bosses: every form scaled.
- Left out (need Story-only parts): The Sun (finale), Blasphemy Caeser (transform cutscene), Architect Chorus (elevator), Void Massacre (climbs cave walls), Void Horrids (3-boss group), The Shining (altar).
- Boss attacks now use the arena's real edges (`StoryManager.arena_left/right()`: cave walls in Story, island edges in Versus).
- Each gets Versus trophies (Trophy + Bare Hands); Monster Hunter now needs them too.
- **Checked:** all 33 spawn in a Versus arena with no script errors, stay on the island and get the right scaling (3 s each, by script). Full fights not played. The unlock list checked on a real save.
## v0.3.3 additions (2026-11-18)

All checked by headless CPU tests (no game window); not played by a human yet.

- **Boss Rush** (Main Menu, `scripts/story/BossRush.gd`, `scripts/ui/BossRushMenu.gd`): every Story boss you have beaten (16 on a full save), back to back in Story order. One hero for the run (Warrior or Architect, Story buff), no waves / cutscenes / dialogue, HP carries over (+30% between bosses), 5 flasks for the whole run. A run timer and a local top 10 per hero (`user://bossrush.cfg`). Your Story position is restored afterwards. Achievements: Gauntlet Runner (3 bosses in a run), No Rest for the Brave (full run), Dry Throat (full run without a flask).
- **Boss Rush ghost** (`scripts/replay/GhostRunner.gd`): a new best run is saved (`user://bossrush_ghost_<hero>.ubr`); on the next run a see-through copy of that run fights each boss next to you (it can't hit or be hit). Only used while the list of bosses is the same.
- **Training mode** (every Dummy fight, `scripts/ui/TrainingMode.gd`): a stats panel (last hit + move + type, combo hits / damage with TRUE combo, best combo, damage per 5 s, measured startup from button press to hit). F1 hitboxes, F2 Dummy behaviour (stand / block / random block / jump / fight back with a telegraphed jab), F3 infinite cooldowns + gauge, F4 reset, F5 Dummy auto-heal, F6 hide.
- **Replays** (`scripts/replay/`): every Versus fight is recorded as the fighters' visual state, 30x per second, changes only (~90 KB per minute). WATCH REPLAY / SAVE REPLAY on the winner screen; REPLAYS in the Main Menu lists saved ones (`user://replays/*.ubr`, watch / delete). Player: Space pause, 1-3 speed, Left / Right skip 5 s, R restart, Esc back. Projectiles, sparks and popups are NOT recorded (bodies, poses, HP bars, cooldown text are).
- **Results screen:** the winner pops in; a stats table slides in row by row (time, damage dealt, hits, best combo, blocks + perfect blocks, ultimates).
- **Main Menu** redesigned: big PLAY, then STORY MODE / BOSS RUSH, then SWITCH CHARACTERS / MAP CATALOGUE / REPLAYS, then ACHIEVEMENTS / SETTINGS / EXIT; floating, glowing title; rows fade in; version tag.
- **HUD:** HP bars slide, show the chunk just lost as a white chip that drains, and pulse below 30%.
- **Character Select:** cards fade + grow in one after another, lift on hover / focus, pop when picked. UI sounds on every menu button (Kenney interface CC0).
- **Controller:** every menu tested with simulated D-pad / A / B: each screen opens with a button focused, the D-pad reaches the buttons, B goes back (fixed on Character Select; Map Catalogue's back no longer errors). The Main Menu has an explicit D-pad grid.

### Balance pass 2 (2026-11-18, user: buff the weak fighters, don't nerf the others)
- Warrior: 120 HP in Versus (Story keeps 100). Architect: 130 HP, Rocket 4 s, HNCT 7.5 s in Versus (Story keeps 100 HP, 4.5 s, 8.5 s). Their CPUs go for enemy minions within 340 px.
- Technician: 125 HP, turret bolts 5 dmg every 0.7 s for 7 s, hook 8, coil 11 dmg / 8 s, Breaker 34.
- Results vs the Nightmare Lord, Enlightened One, Mimic, Anti Architect (CPU vs CPU, both sides): **Warrior 6/8** (was 1/8 before any buff), **Architect 2-3/8** (was 0/8), **Technician 4/12** incl. the two heroes (was 0/8). All three still lose EVERY match to the Enlightened One (Helpers: ~14 dmg/s for 10 s, ~65 dmg per match) and nearly every one to the Anti Architect (Workflies + Anti Laser on 2.6 / 5.5 s). More buffs stopped helping: a small Helpers / Anti nerf is the open question for the user.
## Quality of Life update (2026-11-19, v0.3.4)
All platforms (Windows / macOS / Linux / web / phones). Checked by headless tests; not played by a human yet.
- **Remembered picks:** your fighter, opponent and arena are saved (`user://qol.cfg`, `QoL.gd`) on the Main Menu and at the start of every Versus fight, and come back next launch. CPU test runs never overwrite them.
- **SETTINGS > COMFORT:** Screen Shake FULL / REDUCED / OFF (scales `ArenaCamera.add_shake` + the slide levels' shake), Reduce Flashes (no white impact flash), Dialogue Speed NORMAL / FAST / INSTANT, Fullscreen (not on iPhone, where Safari can't).
- **Fullscreen keys:** F11 / Alt+Enter on desktop (saved; the browser keeps its own F11).
- **Dialogue:** HOLD the confirm button / mouse / finger 0.8 s = skip to the next choice or the end (a "SKIPPING ||||" bar fills; a choice is never skipped or auto-picked). "Hold to skip" hint in the box.
- **Cutscenes:** a "Press any button to skip" hint (skipping already worked, nobody knew).
- **Pause menu > MOVES:** your character's move list with keys (Versus: your pick; Story: your hero, with a note that Story buffs it).
- `UiStyle.focus_later` holds a weak reference (no "Lambda capture was freed" errors when a screen closes fast).- "Prankster" is only the internal code name for Jester + Joker's shared fighter; never show the word in the game (the user, 2026-12-06).
