---
class: tool
validity: current
type: reference
updated: 2026-12-03
---

# The Rhythm Maker

Back to [Summary](SUMMARY.md). The plan it's for: [Story Mode](StoryMode.md) (the part after The Need For Freedom).

**A separate program, not part of the game.** It lives in `tools/rhythm_maker/` (its own Godot project). The game can never open it: `tools/` is never exported, Godot skips folders with their own `project.godot`, and the compile check skips it too. It only edits the game's **songs**: `data/rhythm/<id>.json`. Save in the maker = the game's song changes.

**Start it:** double-click `tools/rhythm_maker/RhythmMaker.bat`.

**It uses the game's own code** in `scripts/rhythm/` (loaded from there, so the maker and the game always match):
- `RhythmChart.gd`: the song format.
- `RhythmSynth.gd`: the blips, made from numbers, no sound files.
- `TortureArt.gd`: the sprites.
- `RhythmStage.gd`: the FNF-style player (the maker's TEST PLAY and the game's levels).

## What you can change
- **Bars (the rhythm):** the grid has 4 GUARD lanes (they play perfectly), 4 ARCHITECT lanes (the player), and an EFFECTS column. Click to place, drag down for a hold, right click to delete. There is a snap from 1/1 to 1/16 beat. RECORD mode: play, then tap D F J K.
- **Blip sounds:** per side and per lane. Voice (**sing** / cyber / piano / robot / growl / voice / square / saw / sine / tri / noise), pitch, length, glide, vibrato, noise, crush, dark, volume.
  - **sing** (2026-12-04, the default): a singing voice like the FNF singers - a buzzing throat through 3 vowel filters, made of 1-4 syllables. Extra settings: syllables, throat size, scoop up, growl, robot buzz, glitch (the Flu), and text boxes for vowels (`a e i o u ae uh eh ee`, e.g. `eh-i`), consonants (`b d g p t k s h m n`, e.g. `b-d`) and melody (semitones per syllable, e.g. `0 3`).
  - **Voice presets** (shaped on measurements of the FNF singers with `tools/rhythm_maker/voice_shape.py`: syllables per note, vowels, pitch contour, consonant noise): Architect White-like (chair, cross: 2 syllables, high, a light consonant), Architect Hellclown-like (rip 1-2: deep, growling, by ear - no clean Hellclown vocal exists), Architect Black-like + the Flu (rip 3: distorted, stutters), Guards Tankman-like (one gruff syllable). All six songs use them; the old blips are backed up in `%TEMP%/rhythm_blips_backup_20261204_0950/`.
- **On-screen effects:** flash, shake, zoom, zap, sparks, dark, focus guard / Architect / both, text, scroll speed, hurt.
- **Song settings:** title, torture (chair / cross / rip), BPM, length, offset, scroll speed, the music file (added later).

## Songs
- chair_1, chair_2 (THE ELECTRIC CHAIR)
- cross_1 (THE CROSS)
- rip_1, rip_2, rip_3 (THE RIPPING MACHINE)
- demo: an example; delete it when you want.

All six are charted (the user: chair_1, chair_2, cross_1, rip_3; rip_1 and rip_2 sampled from them) and have music.

## Playing (the game)
- Bars rise to the receivers at the top; hit them when they reach them: POOF.
- Keys D F J K or the arrows; controller D-pad or X A Y B; phones tap the 4 columns.
- Timing: PERFECT 45 ms, GOOD 90 ms, BAD 135 ms.
- The FNF health bar: hits push it toward the Architect, misses toward the guards. Empty = lose, retry the song.

Tested headless only: the maker self-test (save / load, every blip voice, watch mode clears), the game playing the demo in all 3 rooms. **Nobody has seen the sprites on screen yet.**

## The `glitch` effect (2026-12-04)
- EFFECTS column: `glitch` - the Flu: the screen tears into shifted bands, splits its colours, drops out and flashes green code. v = how hard, d = how long (it stutters on and off).
- It also comes by itself in any song whose Architect lane 0 voice has `glitch` above 0 (rip_3): some of his notes and every miss.
- One full-screen shader pass, only while it glitches.


## New Maker tools (2026-12-04)
- **Selection:** Alt + drag box, Ctrl+A/C/X/V/D, Delete, Alt+Up/Down move, M mirror, S shuffle lanes (chords kept), Tab swap sides, Q snap to grid. Undo AND redo (Ctrl+Y).
- **AUTO CHART** (TOOLS tab): a first draft of bars from the music's own hits (WAV only), plus GUESS THE BPM.
- **TAP TEMPO** (T), **SPEED** 100/75/50%, **LOOP** 4/8/16 beats, **GO TO BEAT**, **BOOKMARKS** (B, jump with [ and ]; kept outside the song file).
- **CHART CHECK:** errors / warnings / notes (bars past the end, bars inside long notes, doubles, 3+ chords, too-fast jacks, short holds, off-grid bars, long silences...). Click one to jump there.
- **THE WHOLE SONG** graph (click to jump), **SNAP COLOURS**, **TEST EASY**, **COPY SUMMARY**, the waveform strip.
- Self-test covers paste/undo/redo/mirror/delete, auto chart (BPM 117 vs 120), chart check, tap tempo, density, bookmarks, shuffle.

## Player options in the game (Extras > TORTURE SONGS)
- SCROLL speed, timing OFFSET (+ the CALIBRATE tap test; also in the pause menu), ERROR BAR, NOTES: shapes / ARROWS, SIZE, HIT SOUND.
- Free play: practice SPEED, START point, PRACTICE LOOP, MIRROR, HIDDEN, NO FAIL, SUDDEN DEATH, MEDLEY, WATCH (your best run replayed as a ghost), DUET (2 players: A S W D / pad 1 = guards, arrows / pad 2 = the Architect), RANDOM SONG.
- On screen: hit-error bar, live rank letter, BEST PACE, song progress line, FULL COMBO banner. Results: PERFECT/GOOD/BAD counts, per-lane accuracy, gap to your best, last 12 runs.
