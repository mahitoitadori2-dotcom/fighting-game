---
class: state
validity: current
type: guide
---

# To-do list

Back to [Summary](SUMMARY.md). Large plans are in the [Roadmap](Roadmap.md).

## Testing

- [ ] **Play BELLY OF THE MONSTROSITY yourself (171-178, added 2026-12-06).** Only the CPU played it, headless. Check: the black figures in 171, The Sense's reshaping, the 70 s slide is fair, the `belly_reveal` film and the voice line (Windows TTS for now; drop an ElevenLabs file at `audio/voice/figure_not_so_strong.wav` to replace it), the fireplace menu, Jester / Joker in 178 and in Versus. See [Story Mode](StoryMode.md).
- [ ] **Phones: 171 still ~28 fps on FAST** (emulated iPhone, 2026-12-09, after the mesh-drawing change; 174 now 33, 176 40). What is left there is game code (3 heroes + 2 figures: AI + physics), not drawing. Next idea: a lighter AI tick for the CPU allies. See [Performance](Performance.md).
- [ ] **Web: the 1-second freezes the user saw on a real phone** are not reproduced in emulation (2026-12-08). Need: which screen / moment, which phone + browser.

- [ ] **Play THE MECHANISTS yourself (159-170).** All six songs are charted (done). Still unseen / unheard: the singing voices, the glitch in rip_3, the guards' chatter, the two films (`mech_capture` before 159, `mech_escape` before 170). See [Story Mode](StoryMode.md).

- [ ] **Play THE NEED FOR FREEDOM yourself (149-158, added 2026-12-02).** The 3D stealth engine was only played by a teleporting bot, headless, never seen on screen. Check: camera + controls (keyboard, controller, phone), are guards too sharp / too blind (vision 12-15 m, suspicion speeds in `StealthLand.perceive`), do the rooms and furniture look right, the loadout screen, the SWITCH and the A+W+N shutdown in 158. See [Story Mode](StoryMode.md).

- [ ] **Play THE TRUE HUNT yourself (111-138, added 2026-11-25).** Only the CPU played it, headless, with no screenshots. Check: the disasters look right and are fair; the ledges (can enemies reach you up there?); the 127-golem Monstrosity isn't too long; the Nightmare Lord, goblins, Slave and Sacrifice are the right size in the ending; all 4 ending paths. See [Story Mode](StoryMode.md).
- [ ] **Try the 4-hit M1 chain in Versus** (2026-11-24): once hit 1 lands, all 4 are guaranteed. Is that too strong? (A Warrior chain = 23 damage.)
- [ ] Run /speedtest (the full crash sweep was not run after the True Hunt / M1 changes) and /phonowebo.

- [ ] **Play Colosseum 1 yourself.** The tests used a CPU-controlled Warrior, so a human must tune the difficulty, especially the Blinded Lord.
  - In `BlindedLord.gd`: boss HP, `phase2_speed_mult` and `phase2_cooldown_mult`.
  - In `ChemicalPool.gd`: `TICK` and `TICK_DAMAGE`.
  - In `StoryManager.gd`: `MAX_ATTACKERS`.
- [ ] **Play Colosseum 2 yourself**, especially the Architect Chorus's Elevator Shake and Blasphemy Caeser's phase 2.
  - In `BlasphemyCaeser.gd`: `P1_HP` / `P2_HP`, pattern cooldowns and damage.
  - In `ArchitectChorus.gd`: HP, `JOLT_EVERY` and the slam numbers.
  - In `ChemicalPool.gd`: `LAVA_TICK_DAMAGE`.
  - In `WarriorData.gd`: the Warrior buff numbers and the sword growth (`sword_power_damage`, `sword_power_size`).
- [ ] **Play Colosseums 3 and 4 yourself.** Check the Forge Mother, the Architect's Golem, both Shining choices, and the Void Massacre (VIGOROUS may still be too hard).
  - Boss numbers: HP / patterns in `ForgeMother.gd`, `ArchitectsGolem.gd`, `VoidMassacre.gd`.
  - The Shining choice: `_apply_void_mod` in `StoryManager.gd` (weak 0.7x, strong 1.35x HP and 1.25x damage).
- [ ] Play Story with the new Story-only buffs (Warrior and Architect, 2026-11-10): Story may be easier now, especially Colosseum 4 (Architect) and Colosseum 5 (both heroes buffed). Bosses were buffed to match (1.35x HP, attack more often, faster; same damage): check boss fights don't drag on too long. See [Game content](Content.md).
- [ ] **Play the Boss Extensions yourself** (Story board > BOSS EXTENSIONS): tune the 16 new enemies and 5 new bosses (`scripts/story/ext/`). Check the 3 Void Horrids at once are fair, the Forge Father's phase 2 speed, the Caeser's Grave souls, and that the Warrior AND the Architect can both beat each extension. See [Story Mode](StoryMode.md).
- [ ] **Fight Kokusen yourself** (Character Select > Enemy Test): is 2500 HP too long a fight? Are Meteor Rain and Closed World fair to dodge? Does flight feel good against every fighter (especially the flying APHA Architect)?
- [ ] Play the 3 Fights-mode bosses yourself and tune them (`HP`, pattern cooldowns and damage, `phase2_*` in `scripts/enemies/bosses/`).
- [ ] Check whether Kharlemings can still stand on top of each other on level 5 (their name tags overlap).
- [ ] **Web (2026-12-08): on a real phone, check the new start page, how long the download takes on mobile data, and that the story films load before their cutscene** (they now download per level, not with the game). See [Performance](Performance.md).
- [ ] **Reward ads (web): waiting on the user** - an AdSense account in the user's own name + H5 Games Ads approval, then the publisher ID (steps in [Build and release](BuildAndRelease.md)). Built + tested with a fake ad: Daily > SHOP, 4 ad-only colours (NEON, SUNSET, OCEAN, ROSE). Switched off.
- [ ] Test on a real iPhone 13: loading, touch controls, and audio after the tap.
- [ ] **Web on phones: check the page no longer reloads by itself** (reported 2026-11-09: it reloaded 1-3 minutes after opening). Play 5+ minutes on a phone, through several Story areas. See [Performance](Performance.md).
- [ ] Play the new Story levels (5, 7, 11, 14, 18, 21-23, 25, 33) and tune the new soldier weapons (`ArmedSoldier.gd`: HP per weapon, `FRONT_GUARD` of the great shield, arrow damage).
- [ ] Check the optional Shining level (32) both ways and by skipping it, then play level 34.
- [ ] **Graphics setting on an iPhone 11:** pick FAST, turn on the FPS counter (Sandbox), and check the fight stays at 40+ FPS, also during ultimates and big Story boss fights. Also check that POTATO and REAL look right on PC. See [Performance](Performance.md).
- [ ] **iPhone web after the memory fixes (2026-11-10):** play 5+ minutes with Story + the Map Catalogue. Check: no crash, sound plays after the tap, and the sound stops when you leave Safari or lock the phone. See [Performance](Performance.md).
- [ ] Try the new **Touch UI Size** slider (Settings) on a phone and pick a good default.
- [ ] **Play Colosseum 5** (levels 35-50). Nothing there was beaten yet, by CPU or human:
  - The 8 bosses (HP / patterns in `scripts/story/c5/*.gd`; shared hard-boss rules in `C5Boss.gd` and `BossBrain.gd`).
  - The Sun finale: throwing the bomb and the platform escape (`SunFinale.gd`: `PLATFORMS`, `WALL_SPEED`, `FALL_DAMAGE`). Check every gap can be jumped by both heroes.
  - The CPU partner: does it keep up, help enough, not get in the way (`Companion.gd`). Since 2026-11-10 it is a HARD CPU with a G Gauge and 1 flask: check it isn't too strong now. Only tested by CPU-vs-CPU runs (it used ultimates 5 times in 30 s as the Warrior).
  - The nerfed Devilish Grin and Pained One (coin flip TAILS): still a threat, or too easy now?
  - The Executor's memory fog (reversed controls, 3.5 s): fun or too annoying?
- [ ] **3D on phones / web:** play a few Story levels on an iPhone and in the web build: 3D cutscenes, 3D menus and the 3D boss-map backgrounds cost more. Check FPS and memory (no reload / crash). Fast renders 3D at half resolution, Potato turns 3D off. See [3D](ThreeD.md).
- [ ] **Look at the 3D boss models yourself** and say which ones need to look more like their 2D art (`scripts/three_d/Boss3D.gd`).
- [ ] **Play DemiLand (level 63) yourself:** are the 3 bosses fair (the CPU couldn't beat them), is it 5-15 minutes, are the roll / stamina costs fun, is the night dark enough? Numbers: bosses in `scripts/story/demi/`, camps / CamTons / arenas in `DemiWorld.gd`, roll + stamina in `scripts/souls/SoulsRules.gd`. The run is saved at CamTons since 2026-11-13: check that resuming works.
- [ ] **Play The Enlightened Chase (51-62) yourself.** Check: the bombards are dodgeable, Counselor healing isn't annoying, Camel Charge is fair, the First Prime (300 HP) and the Enlightened One (180 + 210 HP, falling objects, phase 2 lasers / light balls) after the nerf. Numbers in `scripts/story/c6/`.
- [ ] **Play the Achievement update yourself:** unlock a few in Versus and Story and check the pop-up, the grid, the badges on the board and the Colosseum 5 SOLO button. Only the CPU and scripted tests have run it so far. Is the Multiversal achievement (all of C5 solo, x4 challenges) too hard? Tuning is in `Achievements.gd`.
- [ ] **Blasphemy Caeser after the nerf** (210 + 260 HP, sword +45%): too easy now?
- [ ] Play Story with **Deep Faith Payoff** (Warrior / Architect: +20% HP, 3 flasks, -15% cooldowns, stacks on the older Story buff): is Story now too easy? Tune `DEEP_FAITH_*` in `StoryManager.gd`.
- [ ] **Play The Caves (levels 64-66) yourself:** are the speeds (560 / 620 / 690 px/s), the jump height and the low rocks fair? Is the "chasm then low rock" combo in cave 3 doable with S-dive? Numbers in `scripts/story/slide/CaveSlide.gd` (`TIERS`, `JUMP_V`, `CEIL_GAP`). Only a bot played them.
- [ ] **Play Terra Craterum (level 67) yourself:**
  - Are the Lava Melter (360 HP) and the Kharleming Lord (400 HP) fair?
  - Is dragging 3 corpses fun or a chore? (`CORPSES_NEEDED` in `CraterLand.gd`)
  - Is the NPC choice clear enough? (Talk first, then use a power next to one of them.)
  - Numbers are in `scripts/story/crater/`.
  - Only scripts have played it so far.
- [ ] **Play The Magma Run (68-70) yourself:**
  - Is the flood too slow or too fast? (`HUNT_SPEED` 0.93, `HUNT_START` in `CaveSlide.gd`)
  - Is J for walls comfortable while also jumping and ducking?
  - Is the level 70 wave fight fair?
  - Only a bot played it so far.
- [ ] **Play Terra Ordinariorum (71) yourself:**
  - Is the Mountain climb doable (ledges are 90 px high; crawl tunnels need DOWN held)?
  - Is the Storm Finger fair (320 HP)?
  - Do the Frozen Expedition skins look right in a fight? The hood is drawn at a fixed spot, so it may slip during big moves.
  - Only scripts have played it.
- [ ] **Play The Road to Peace (72-74) yourself:**
  - Are the particles spaced fairly?
  - Is J (hit) timing comfortable?
  - Numbers are in `ROAD_TIERS` and `_build_road` in `CaveSlide.gd`.
- [ ] **Play level 80 (THE STORM ATTACKS) yourself:**
  - Is the breaking bridge fair (the gaps + particles)?
  - Is the Storm Hand (720 HP) too easy with the Trainer and the partner?
  - Only a bot played it.
- [ ] **Play The Abandoned Town (81) yourself:** all 3 Nightmare Lord choices, the lore talks, the music. Only scripts played it.
- [ ] **Play MADNESS yourself** (20 levels): is The XX0XN fair (the flying phase, the dive window)? Are the deep-fried sounds too harsh or too quiet? Numbers in `scripts/madness/`.
- [ ] **Milestone levels:** check that the 10th / 25th / 50th-level buffs and super bosses feel right (`StoryDifficulty.gd`).
- [ ] **Listen** to the console sounds (`audio/sfx/console_pierce.wav`, `console_gunshot.wav`, made by `tools/make_console_sfx.js`) and the XX0XN voice lines (`audio/voice/xx0xn_*`).
- [ ] **On a real phone:** the CODE box and the console use the browser's own input box - check it feels OK on an iPhone and Android.
- [ ] **Next Story part:** waits for the user's lore (who created the Storm? what happens after the Storm Hand?).
- [ ] **Read the new Story dialogue in play:** the C1-5 openings and boss talks, and the Enlightened Chase lines from the lore (incl. the Storm talk after the last fight). Lines in `scripts/story/dialogue/StoryDialogue.gd`.
- [ ] **Listen to the audio yourself:** the 41 music tracks, the 24 new Kenney sound effects and the dialogue voice blips. Say which tracks or volumes need a change. See [Audio](Audio.md).
- [ ] Record the Needle's voice lines (`audio/voice/needle_shaw`, `needle_adino`, `needle_guarana`, `needle_getgood`).

## Website

- [ ] Decide on the domain: keep universalshowdown.com or register universalbeatdown.com.

## Game

- [ ] More playable fighters in Story Mode (Warrior and Architect; the Anti Architect stays Versus-only).
- [ ] Real sprite or texture art, to replace the art that the code draws.
- [ ] Record real voice lines for Minos and Sisyphus (`audio/voice/`).
- [ ] Nicer art for Geyron's wings (they read a bit like a fan of spikes).
- [ ] Story Mode extras: difficulty settings, a level timer or score, unlockables.

## Performance

- [ ] Pool the other projectiles: Triangle Bomb, Void Goo, Oil Puddle, Throne, Nightmare Heart, Helper Minion.
- [ ] **Watch The Last Stretch cutscenes** (Red Console: `cutscene capture / timestop / free / bridge`) and tune timing / camera. All 10 levels (139-148) cleared on headless autoplay 2026-11-28; nothing seen on screen yet. Play 139-148 yourself (Hollow Architect balance, Nightmare Lord ally).
- [ ] **Look at the new EXTRAS yourself** (Main Menu > EXTRAS): THEATRE (WATCH ALL, chapters), MUSIC ROOM (visualizer looks, PLAY ALL / SHUFFLE / FAVOURITES), TORTURE SONGS (settings, CALIBRATE, MEDLEY, WATCH, DUET), SOUNDS, RECORDS. Built and probed headless (+ web perf on an emulated iPhone); nobody has seen them on screen or played a DUET with two people.
- [ ] **Try the web-only SAVES on a real phone** (Settings > SAVES: DOWNLOAD A COPY / LOAD A COPY). Tested in headless Chrome only: loading a copy restarts the page and the files survive; the real file picker and download were not seen. The page now also asks the browser to keep the saves (persistent storage) and keeps the screen awake while playing.
- [ ] **Map Catalogue now has 88 maps + a filter row** (ALL / each part; Q / E or the shoulder buttons). New: 5 Terra Ordinariorum regions, the Nightmare's Cave, the Collapsing Peak; every map has a description. Madness and the 2 look-alike maps (magma_stair, rune_gallery) stay out.
- [ ] **Web download is now 107 MB** (index.pck; ~68 MB of it the 12 animated films in art/cutscenes/). Phones on mobile data wait a long time on the loading bar. Consider lower-bitrate films for the web, or loading them only when a film plays. (Seen in /phonowebo 2026-12-05.)
- [ ] **Try MELACHION yourself** (Story: replay an Architect level after 147, or Boss Rush as the Architect; key 4 / R3 / "4" button). Its effect (heal, less damage, slower, sleep on every 3rd hit) is my design - change it if the lore says otherwise. Probed headless only.
- [ ] **Boss Rush LADDERS** (RUN button cycles FULL RUN / COLOSSEUMS 1-4 / COLOSSEUM 5 / THE LATE STORY): own TOP 10 + ghost each, 4 achievements. Ladder start probed headless; no full ladder run played yet.
- [ ] **21 new Versus weapon pickups** (bows shoot, whips pull, torches burn, staffs launch, twinned swords hit twice + more names in old families), 6 achievements. Each new weapon probed headless against the Dummy; not seen on screen.
- [ ] **Surface detail on every character** (PixelArt.gd shader, 2026-12-05): light from above, darker lower body, inner fold/contour lines, a second shade band, and 2-pixel grain strokes. Phones (FAST) get only the cheap grain + height light; REGULAR+ also gets the contours (4 extra screen reads per pixel, no fps measured yet). Seen only in headless web screenshots (`?soak=art`, `&nodetail` turns it off). Look at it in a real fight and say if it's too strong or too weak.
- [ ] **Map surface detail** (MapDetail.gd, 2026-12-05): every backdrop gets paint mottling + brush strokes, glowing lava / windows / crystals slowly breathe; floors, walls and ledges get world-fixed stone grain and patches of hairline cracks (REGULAR+ only), deeper rock darker. Phones (FAST) get grain only, POTATO none. Checked on 9 maps in headless web screenshots (`?soak=maps`, `&nomapdetail` = off); no fps measured, not seen in play. A screen vignette was tried and dropped.
