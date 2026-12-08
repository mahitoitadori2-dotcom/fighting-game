// NEW COMPOSITIONS (Elden Ring / Silksong inspired, all original melodies) for make_music.js.
// A track listed here REPLACES the old notes of that track completely.
//
// Sheet-music format:
//   bpm, meter   beats per minute and beats per bar (6/8 pieces count EIGHTH notes as beats)
//   chords       one chord per bar: "Dm", "Bb", "F#", "C#m", "Gdim", "Esus4", "D7"
//   parts        what every instrument plays:
//     pad   inst, from, to         held chord, one per bar
//     bass  inst, from, to, pat    chord ROOT on [beat, length] pairs
//     arp   inst, from, to, pat    chord TONES: [beat, tone index (0 root,1,2, 3 = root+octave...), length]
//     ost   inst, from, to, rel, step   repeating figure in semitones from the chord root
//     mel   inst, bar, notes       melody: "D5:1.5 E5:0.5 r:1" (note:beats, r = rest)
//     hit   inst, key, from, to, beats, every   one drum / bell note on these beats
//   from / to are bars (to not included); oct shifts octaves; vel = loudness (1-127).
'use strict';

const PIECES = {
  // ---------------- MAIN MENU: a fallen kingdom's waltz (Elden Ring) ----------------
  // D minor 3/4. A: harp + solo cello. A': solo violin over strings. B: choir, horns, timpani.
  menu: { bpm: 72, meter: 3,
    chords: 'Dm F Bb F Gm A Dm A  Dm F Bb F Gm A Dm A  Dm F C Dm Bb Gm A A',
    parts: [
      { t: 'arp', inst: 'harp', from: 0, to: 24, pat: [[0, 0, 1], [1, 1, 1], [2, 2, 1]], oct: 1, vel: 62 },
      { t: 'bass', inst: 'contrabass', from: 0, to: 24, pat: [[0, 3]], vel: 60 },
      { t: 'mel', inst: 'cello', bar: 0, oct: -1, vel: 92, notes: 'D4:1.5 E4:0.5 F4:1 A4:2 G4:1 F4:1.5 E4:0.5 D4:1 F4:3 G4:1.5 F4:0.5 E4:1 D4:1 E4:1 C#4:1 D4:3 r:3' },
      { t: 'pad', inst: 'slowstrings', from: 8, to: 24, vel: 58 },
      { t: 'mel', inst: 'violin', bar: 8, oct: 1, vel: 96, notes: 'D4:1.5 E4:0.5 F4:1 A4:2 G4:1 F4:1.5 E4:0.5 D4:1 F4:3 G4:1.5 F4:0.5 E4:1 D4:1 E4:1 C#4:1 D4:3 E4:1 F4:1 G4:1' },
      { t: 'pad', inst: 'choir', from: 16, to: 24, oct: 1, vel: 72 },
      { t: 'mel', inst: 'horn', bar: 16, vel: 104, notes: 'F5:1.5 G5:0.5 A5:1 C6:2 A5:1 G5:1.5 F5:0.5 E5:1 D5:3 D5:1 E5:1 F5:1 G5:1.5 F5:0.5 E5:1 E5:3 C#5:3' },
      { t: 'mel', inst: 'violin', bar: 16, vel: 84, notes: 'F5:1.5 G5:0.5 A5:1 C6:2 A5:1 G5:1.5 F5:0.5 E5:1 D5:3 D5:1 E5:1 F5:1 G5:1.5 F5:0.5 E5:1 E5:3 C#5:3' },
      { t: 'hit', inst: 'timpani', key: 38, from: 16, to: 24, beats: [0], vel: 90 },
      { t: 'hit', inst: 'drums', key: 57, from: 16, to: 17, beats: [0], vel: 90, dur: 4 },
    ] },

  // ---------------- VERSUS FIGHT: driving strings + horns ----------------
  fight: { bpm: 144, meter: 4,
    chords: 'Em Em C C D D B B  Em Em C C Am B Em Em',
    parts: [
      { t: 'ost', inst: 'strings', from: 0, to: 16, rel: [0, 0, 12, 0, 7, 0, 12, 7], step: 0.5, oct: 0, vel: 82 },
      { t: 'bass', inst: 'contrabass', from: 0, to: 16, pat: [[0, 1], [1.5, 0.5], [2, 1], [3, 1]], vel: 92 },
      { t: 'bass', inst: 'cello', from: 0, to: 16, pat: [[0, 1], [1.5, 0.5], [2, 1], [3, 1]], oct: 1, vel: 80 },
      { t: 'mel', inst: 'horn', bar: 0, vel: 108, notes: 'E5:1.5 B4:0.5 E5:1 F#5:1 G5:3 F#5:1 E5:1 D5:1 C5:1 D5:1 E5:4 F#5:1.5 D5:0.5 F#5:1 A5:1 G5:2 F#5:2 D#5:1 E5:1 F#5:1 B4:1 D#5:4' },
      { t: 'mel', inst: 'violin', bar: 8, oct: 0, vel: 104, notes: 'B5:1.5 A5:0.5 G5:1 F#5:1 E5:3 B4:1 C5:1 E5:1 G5:1 C6:1 B5:4 A5:1 G5:1 F#5:1 E5:1 D#5:2 B4:2 E5:4 E5:4' },
      { t: 'mel', inst: 'trombone', bar: 8, oct: -1, vel: 96, notes: 'B5:1.5 A5:0.5 G5:1 F#5:1 E5:3 B4:1 C5:1 E5:1 G5:1 C6:1 B5:4 A5:1 G5:1 F#5:1 E5:1 D#5:2 B4:2 E5:4 E5:4' },
      { t: 'pad', inst: 'choir', from: 8, to: 16, oct: 1, vel: 70 },
      { t: 'hit', inst: 'timpani', key: 40, from: 0, to: 16, beats: [0, 2.5], vel: 104 },
      { t: 'hit', inst: 'drums', key: 35, from: 0, to: 16, beats: [0, 2], vel: 100 },
      { t: 'hit', inst: 'drums', key: 38, from: 0, to: 16, beats: [1, 3, 3.5], vel: 70 },
      { t: 'hit', inst: 'drums', key: 57, from: 0, to: 16, beats: [0], every: 4, vel: 96, dur: 3 },
    ] },

  // ---------------- BLASPHEMY CAESER: a magma serpent-emperor (Elden Ring) ----------------
  // C phrygian/minor. Spiccato strings, a chanting choir, then horns + trombones; heavy timpani.
  boss_caeser: { bpm: 132, meter: 4,
    chords: 'Cm Cm Ab Ab Fm Fm G G  Cm Cm Ab Ab Fm Fm G G',
    parts: [
      { t: 'ost', inst: 'strings', from: 0, to: 16, rel: [0, 0, 1, 0, 0, 0, -5, -4], step: 0.5, oct: 0, vel: 90 },
      { t: 'bass', inst: 'contrabass', from: 0, to: 16, pat: [[0, 1.5], [1.5, 0.5], [2, 2]], vel: 100 },
      { t: 'bass', inst: 'tuba', from: 0, to: 16, pat: [[0, 2]], vel: 80 },
      { t: 'mel', inst: 'choir', bar: 0, vel: 100, notes: 'C5:2 Db5:2 C5:4 Eb5:2 Db5:2 C5:4 Ab4:2 Bb4:2 C5:3 Db5:1 B4:4 G4:4' },
      { t: 'mel', inst: 'trombone', bar: 0, oct: -1, vel: 90, notes: 'C5:2 Db5:2 C5:4 Eb5:2 Db5:2 C5:4 Ab4:2 Bb4:2 C5:3 Db5:1 B4:4 G4:4' },
      { t: 'pad', inst: 'choir', from: 8, to: 16, oct: 1, vel: 76 },
      { t: 'mel', inst: 'horn', bar: 8, vel: 112, notes: 'G4:1 Ab4:1 G4:1 F4:1 Eb4:3 C4:1 Eb4:1 F4:1 G4:1 Ab4:1 G4:4 Ab4:1 G4:1 F4:1 Eb4:1 F4:2 G4:2 Ab4:2 G4:1 F4:1 G4:4' },
      { t: 'mel', inst: 'trumpet', bar: 8, oct: 1, vel: 92, notes: 'G4:1 Ab4:1 G4:1 F4:1 Eb4:3 C4:1 Eb4:1 F4:1 G4:1 Ab4:1 G4:4 Ab4:1 G4:1 F4:1 Eb4:1 F4:2 G4:2 Ab4:2 G4:1 F4:1 G4:4' },
      { t: 'hit', inst: 'timpani', key: 36, from: 0, to: 16, beats: [0, 1.5, 2], vel: 112 },
      { t: 'hit', inst: 'taiko', key: 45, from: 0, to: 16, beats: [3, 3.5], vel: 96 },
      { t: 'hit', inst: 'drums', key: 57, from: 0, to: 16, beats: [0], every: 4, vel: 104, dur: 3 },
      { t: 'hit', inst: 'drums', key: 38, from: 7, to: 8, beats: [2, 2.5, 3, 3.25, 3.5, 3.75], vel: 80 },
      { t: 'hit', inst: 'drums', key: 38, from: 15, to: 16, beats: [2, 2.5, 3, 3.25, 3.5, 3.75], vel: 80 },
    ] },

  // ---------------- CHILD WIELDING NEEDLE: a quick, deadly dance (Silksong) ----------------
  // B minor with a Phrygian C, 6/8 (eighth = beat). Harpsichord, violin, flute, pizzicato, castanets.
  boss_needle: { bpm: 270, meter: 6,
    chords: 'Bm F# C Bm Em A G F#  Bm Bm C Bm G A C F#',
    parts: [
      { t: 'arp', inst: 'harpsichord', from: 0, to: 16, pat: [[0, 0, 1], [1, 2, 1], [2, 1, 1], [3, 3, 1], [4, 2, 1], [5, 1, 1]], oct: 1, vel: 80 },
      { t: 'bass', inst: 'pizz', from: 0, to: 16, pat: [[0, 1], [3, 1], [5, 1]], vel: 100 },
      { t: 'bass', inst: 'cello', from: 0, to: 16, pat: [[0, 3]], vel: 70 },
      { t: 'mel', inst: 'violin', bar: 0, vel: 108, notes: 'B4:1 C#5:1 D5:1 F#5:2 E5:1 D5:1 C#5:1 B4:1 C#5:3 C5:1 B4:1 C5:1 E5:2 G5:1 F#5:6 B5:1 A5:1 G5:1 F#5:1 E5:1 D5:1 C#5:1 D5:1 E5:1 A4:3 G4:1 A4:1 B4:1 C5:1 B4:1 G4:1 F#4:6' },
      { t: 'mel', inst: 'violin', bar: 8, vel: 110, notes: 'F#5:1 G5:1 F#5:1 E5:1 D5:1 C#5:1 D5:3 B4:3 C5:1 D5:1 E5:1 G5:2 E5:1 F#5:6 B5:2 A5:1 G5:2 F#5:1 E5:2 D5:1 C#5:3 C5:1 B4:1 A#4:1 B4:1 C5:1 C#5:1 A#4:6' },
      { t: 'mel', inst: 'flute', bar: 8, oct: 1, vel: 80, notes: 'F#5:1 G5:1 F#5:1 E5:1 D5:1 C#5:1 D5:3 B4:3 C5:1 D5:1 E5:1 G5:2 E5:1 F#5:6 B5:2 A5:1 G5:2 F#5:1 E5:2 D5:1 C#5:3 C5:1 B4:1 A#4:1 B4:1 C5:1 C#5:1 A#4:6' },
      { t: 'pad', inst: 'tremolo', from: 8, to: 16, vel: 60 },
      { t: 'hit', inst: 'taiko', key: 45, from: 0, to: 16, beats: [0, 3], vel: 100 },
      { t: 'hit', inst: 'drums', key: 39, from: 0, to: 16, beats: [1, 2, 4, 5], vel: 70 },      // Castanets
      { t: 'hit', inst: 'drums', key: 54, from: 8, to: 16, beats: [0, 2, 3, 5], vel: 60 },      // Tambourine
      { t: 'hit', inst: 'drums', key: 57, from: 0, to: 16, beats: [0], every: 8, vel: 90, dur: 3 },
    ] },

  // ---------------- THE SUN: a radiant god (Elden Ring) ----------------
  // E major with borrowed C and D chords, 3/4. Organ, choir, harp, then trumpets + violins.
  boss_sun: { bpm: 84, meter: 3,
    chords: 'E E C#m C#m A A B B  C C D D E E B B',
    parts: [
      { t: 'pad', inst: 'organ', from: 0, to: 16, vel: 70 },
      { t: 'pad', inst: 'choir', from: 0, to: 16, oct: 1, vel: 74 },
      { t: 'arp', inst: 'harp', from: 0, to: 16, pat: [[0, 0, 1], [0.5, 1, 1], [1, 2, 1], [1.5, 3, 1], [2, 4, 1], [2.5, 5, 1]], oct: 1, vel: 66 },
      { t: 'bass', inst: 'contrabass', from: 0, to: 16, pat: [[0, 3]], vel: 84 },
      { t: 'mel', inst: 'horn', bar: 0, vel: 104, notes: 'B4:2 E5:1 G#5:3 F#5:1 E5:1 D#5:1 E5:1.5 C#5:1.5 C#5:2 E5:1 A5:3 B5:1.5 A5:0.5 G#5:1 F#5:3' },
      { t: 'mel', inst: 'trumpet', bar: 8, vel: 108, notes: 'C5:1 E5:1 G5:1 C6:3 D5:1 F#5:1 A5:1 D6:3 E5:1 G#5:1 B5:1 E6:2 D#6:1 B5:3 F#5:3' },
      { t: 'mel', inst: 'violin', bar: 8, vel: 96, notes: 'C5:1 E5:1 G5:1 C6:3 D5:1 F#5:1 A5:1 D6:3 E5:1 G#5:1 B5:1 E6:2 D#6:1 B5:3 F#5:3' },
      { t: 'hit', inst: 'timpani', key: 40, from: 0, to: 16, beats: [0], vel: 100 },
      { t: 'hit', inst: 'timpani', key: 40, from: 8, to: 16, beats: [2, 2.5], vel: 84 },
      { t: 'hit', inst: 'bells', key: 76, from: 0, to: 16, beats: [0], every: 2, vel: 80, dur: 3 },
      { t: 'hit', inst: 'drums', key: 57, from: 0, to: 16, beats: [0], every: 4, vel: 96, dur: 4 },
    ] },

  // ---------------- THE SUN, CONSUMED (phase 2): the theme collapses into C# minor ----------------
  boss_consumer: { bpm: 104, meter: 3,
    chords: 'C#m C#m G# C#m A F#m G# G#  C#m C#m G# C#m A F#m G# G#',
    parts: [
      { t: 'ost', inst: 'strings', from: 0, to: 16, rel: [0, 12, 7, 12, 3, 12], step: 0.5, vel: 88 },
      { t: 'pad', inst: 'organ', from: 0, to: 16, vel: 72 },
      { t: 'bass', inst: 'contrabass', from: 0, to: 16, pat: [[0, 1.5], [1.5, 1.5]], vel: 96 },
      { t: 'bass', inst: 'tuba', from: 0, to: 16, pat: [[0, 3]], vel: 86 },
      { t: 'mel', inst: 'choir', bar: 0, vel: 104, notes: 'G#4:2 C#5:1 E5:3 D#5:1 C#5:1 B#4:1 C#5:3 C#5:2 E5:1 A5:3 G#5:1.5 F#5:0.5 E5:1 D#5:3' },
      { t: 'mel', inst: 'trombone', bar: 0, oct: -1, vel: 96, notes: 'G#4:2 C#5:1 E5:3 D#5:1 C#5:1 B#4:1 C#5:3 C#5:2 E5:1 A5:3 G#5:1.5 F#5:0.5 E5:1 D#5:3' },
      { t: 'mel', inst: 'trumpet', bar: 8, oct: 1, vel: 104, notes: 'G#4:2 C#5:1 E5:3 D#5:1 C#5:1 B#4:1 C#5:3 C#5:2 E5:1 A5:3 G#5:1.5 F#5:0.5 E5:1 D#5:3' },
      { t: 'mel', inst: 'violin', bar: 8, oct: 1, vel: 98, notes: 'G#4:2 C#5:1 E5:3 D#5:1 C#5:1 B#4:1 C#5:3 C#5:2 E5:1 A5:3 G#5:1.5 F#5:0.5 E5:1 D#5:3' },
      { t: 'pad', inst: 'choir', from: 8, to: 16, oct: 1, vel: 80 },
      { t: 'hit', inst: 'timpani', key: 37, from: 0, to: 16, beats: [0, 1, 2], vel: 110 },
      { t: 'hit', inst: 'drums', key: 35, from: 0, to: 16, beats: [0], vel: 110 },
      { t: 'hit', inst: 'drums', key: 59, from: 0, to: 16, beats: [0], every: 2, vel: 100, dur: 3 },
      { t: 'hit', inst: 'bells', key: 73, from: 0, to: 16, beats: [1.5], every: 2, vel: 80, dur: 2 },
    ] },

  // ---------------- SATAN: an infernal cathedral ----------------
  // C minor 4/4, slow and crushing. Church organ, tolling bells, low brass, then a high choir.
  boss_satan: { bpm: 76, meter: 4,
    chords: 'Cm Db Cm Ab Ab Fm G G  Cm Cm Fm Ab Db Fm G G',
    parts: [
      { t: 'pad', inst: 'organ', from: 0, to: 16, vel: 78 },
      { t: 'bass', inst: 'contrabass', from: 0, to: 16, pat: [[0, 2], [2, 1], [3, 1]], vel: 96 },
      { t: 'ost', inst: 'cello', from: 0, to: 16, rel: [0, 0, 0, 1, 0, 0, -1, 0], step: 0.5, oct: 0, vel: 84 },
      { t: 'mel', inst: 'trombone', bar: 0, vel: 108, notes: 'C4:3 Eb4:1 Db4:4 C4:2 G3:2 Ab3:4 Ab3:2 C4:2 F4:3 Eb4:1 D4:4 B3:4' },
      { t: 'mel', inst: 'tuba', bar: 0, oct: -1, vel: 96, notes: 'C4:3 Eb4:1 Db4:4 C4:2 G3:2 Ab3:4 Ab3:2 C4:2 F4:3 Eb4:1 D4:4 B3:4' },
      { t: 'mel', inst: 'choir', bar: 8, vel: 108, notes: 'G5:3 Ab5:1 G5:4 F5:2 Eb5:2 C5:4 Db5:2 C5:2 Ab4:2 F4:2 G4:4 G4:4' },
      { t: 'mel', inst: 'horn', bar: 8, oct: -1, vel: 96, notes: 'G5:3 Ab5:1 G5:4 F5:2 Eb5:2 C5:4 Db5:2 C5:2 Ab4:2 F4:2 G4:4 G4:4' },
      { t: 'pad', inst: 'choir', from: 8, to: 16, vel: 70 },
      { t: 'hit', inst: 'bells', key: 60, from: 0, to: 16, beats: [0], vel: 100, dur: 4 },
      { t: 'hit', inst: 'timpani', key: 36, from: 0, to: 16, beats: [0, 2, 3.5], vel: 112 },
      { t: 'hit', inst: 'drums', key: 35, from: 0, to: 16, beats: [0, 2], vel: 110 },
      { t: 'hit', inst: 'drums', key: 59, from: 0, to: 16, beats: [0], every: 4, vel: 104, dur: 4 },
    ] },

  // ---------------- MOTHER NATURE: a tragic waltz (Elden Ring) ----------------
  // G minor 3/4. Harp waltz + solo violin, then flute, violins and choir.
  boss_nature: { bpm: 96, meter: 3,
    chords: 'Gm Gm Eb Eb Cm Cm D D  Gm Gm Eb Eb Cm D Gm Gm',
    parts: [
      { t: 'bass', inst: 'harp', from: 0, to: 16, pat: [[0, 1]], oct: 1, vel: 84 },
      { t: 'arp', inst: 'harp', from: 0, to: 16, pat: [[1, 3, 1], [1, 4, 1], [2, 3, 1], [2, 4, 1]], oct: 0, vel: 64 },
      { t: 'bass', inst: 'cello', from: 0, to: 16, pat: [[0, 3]], vel: 74 },
      { t: 'pad', inst: 'slowstrings', from: 0, to: 16, vel: 56 },
      { t: 'mel', inst: 'violin', bar: 0, vel: 104, notes: 'D5:2 Bb4:1 G5:2 F5:1 Eb5:1.5 D5:0.5 C5:1 Bb4:3 C5:1 Eb5:1 G5:1 G5:2 F5:1 F#5:1.5 E5:0.5 F#5:1 D5:3' },
      { t: 'mel', inst: 'flute', bar: 8, vel: 96, notes: 'D5:2 Bb4:1 D6:2 C6:1 Bb5:1.5 A5:0.5 G5:1 G5:3 Eb5:1 G5:1 C6:1 A5:1.5 F#5:0.5 A5:1 G5:3 G5:3' },
      { t: 'mel', inst: 'violin', bar: 8, oct: -1, vel: 96, notes: 'D5:2 Bb4:1 D6:2 C6:1 Bb5:1.5 A5:0.5 G5:1 G5:3 Eb5:1 G5:1 C6:1 A5:1.5 F#5:0.5 A5:1 G5:3 G5:3' },
      { t: 'pad', inst: 'choir', from: 8, to: 16, oct: 1, vel: 68 },
      { t: 'hit', inst: 'timpani', key: 43, from: 8, to: 16, beats: [0], vel: 84 },
      { t: 'hit', inst: 'bells', key: 79, from: 0, to: 16, beats: [0], every: 4, vel: 66, dur: 3 },
    ] },

  // ---------------- CAVES: a mossy, curious wander (Silksong) ----------------
  // A dorian 6/8 (eighth = beat). Harp + pizzicato, flute melody, then violin.
  story_cave: { bpm: 200, meter: 6,
    chords: 'Am Am D D Am Am G G  F F G G Am Am E E',
    parts: [
      { t: 'arp', inst: 'harp', from: 0, to: 16, pat: [[0, 0, 2], [2, 1, 1], [3, 2, 2], [5, 1, 1]], oct: 1, vel: 66 },
      { t: 'bass', inst: 'pizz', from: 0, to: 16, pat: [[0, 2], [3, 2]], vel: 86 },
      { t: 'pad', inst: 'slowstrings', from: 0, to: 16, vel: 44 },
      { t: 'mel', inst: 'flute', bar: 0, vel: 92, notes: 'E5:3 D5:1 C5:1 B4:1 A4:6 F#5:3 E5:1 D5:1 E5:1 F#5:6 E5:2 C5:1 A4:2 B4:1 C5:3 B4:3 D5:2 B4:1 G4:2 A4:1 B4:6' },
      { t: 'mel', inst: 'violin', bar: 8, vel: 92, notes: 'C5:2 A4:1 F5:2 E5:1 C5:6 D5:2 B4:1 G5:2 F5:1 D5:6 E5:2 C5:1 A5:2 G5:1 E5:3 C5:3 B4:2 G#4:1 E4:2 G#4:1 B4:6' },
      { t: 'mel', inst: 'celesta', bar: 8, oct: 1, vel: 60, notes: 'C5:2 A4:1 F5:2 E5:1 C5:6 D5:2 B4:1 G5:2 F5:1 D5:6 E5:2 C5:1 A5:2 G5:1 E5:3 C5:3 B4:2 G#4:1 E4:2 G#4:1 B4:6' },
      { t: 'hit', inst: 'drums', key: 82, from: 0, to: 16, beats: [0, 2, 3, 5], vel: 40 },      // Soft shaker
      { t: 'hit', inst: 'drums', key: 77, from: 0, to: 16, beats: [3], every: 2, vel: 56 },     // Woodblock
    ] },

  // ---------------- THE VOID: lost, empty, beautiful ----------------
  // D minor 4/4, slow. Low string drones, a lonely piano, celesta echoes, voices far away.
  story_void: { bpm: 60, meter: 4,
    chords: 'Dm Dm A A Dm Bb Dm Dm Bb Gm A A',
    parts: [
      { t: 'pad', inst: 'slowstrings', from: 0, to: 12, oct: -1, vel: 54 },
      { t: 'pad', inst: 'oohs', from: 0, to: 12, oct: 1, vel: 46 },
      { t: 'bass', inst: 'contrabass', from: 0, to: 12, pat: [[0, 4]], vel: 60 },
      { t: 'mel', inst: 'piano', bar: 0, vel: 74, notes: 'A4:4 r:2 F4:2 E4:4 r:4 D4:2 A4:2 Bb4:4 A4:4 r:4 F4:2 E4:2 D4:4 C#4:4 r:4' },
      { t: 'mel', inst: 'celesta', bar: 0, oct: 1, vel: 40, shift: 0.75, notes: 'A4:4 r:2 F4:2 E4:4 r:4 D4:2 A4:2 Bb4:4 A4:4 r:4 F4:2 E4:2 D4:4 C#4:4 r:4' },
      { t: 'mel', inst: 'cello', bar: 4, oct: -1, vel: 70, notes: 'D5:4 F5:4 A4:8 D5:4 E5:4 C#5:8' },
      { t: 'hit', inst: 'bells', key: 62, from: 0, to: 12, beats: [0], every: 4, vel: 50, dur: 4 },
    ] },

  // ---------------- THE ENLIGHTENED CHASE: a desert pursuit ----------------
  // D phrygian dominant 6/8 (eighth = beat), galloping. Strings gallop, taiko, violins then horns + choir.
  story_chase: { bpm: 330, meter: 6,
    chords: 'D D Eb D Gm D Cm D  D D Eb D Gm D Cm D',
    parts: [
      { t: 'ost', inst: 'strings', from: 0, to: 16, rel: [0, 0, 0, 0, 0, 7], step: 1, oct: 0, vel: 84 },
      { t: 'bass', inst: 'contrabass', from: 0, to: 16, pat: [[0, 2], [3, 2]], vel: 96 },
      { t: 'bass', inst: 'cello', from: 0, to: 16, pat: [[0, 1], [2, 1], [3, 1], [5, 1]], oct: 1, vel: 82 },
      { t: 'mel', inst: 'violin', bar: 0, vel: 108, notes: 'D5:1 Eb5:1 F#5:1 G5:3 A5:2 G5:1 F#5:3 Eb5:1 F#5:1 G5:1 Bb5:3 A5:6 A5:2 Bb5:1 A5:2 G5:1 F#5:3 Eb5:3 G5:1 F#5:1 Eb5:1 D5:3 D5:6' },
      { t: 'mel', inst: 'horn', bar: 8, vel: 112, notes: 'D5:1 Eb5:1 F#5:1 G5:3 A5:2 G5:1 F#5:3 Eb5:1 F#5:1 G5:1 Bb5:3 A5:6 A5:2 Bb5:1 A5:2 G5:1 F#5:3 Eb5:3 G5:1 F#5:1 Eb5:1 D5:3 D5:6' },
      { t: 'mel', inst: 'violin', bar: 8, oct: 1, vel: 96, notes: 'D5:1 Eb5:1 F#5:1 G5:3 A5:2 G5:1 F#5:3 Eb5:1 F#5:1 G5:1 Bb5:3 A5:6 A5:2 Bb5:1 A5:2 G5:1 F#5:3 Eb5:3 G5:1 F#5:1 Eb5:1 D5:3 D5:6' },
      { t: 'pad', inst: 'choir', from: 8, to: 16, oct: 1, vel: 74 },
      { t: 'hit', inst: 'taiko', key: 45, from: 0, to: 16, beats: [0, 2, 3, 5], vel: 108 },
      { t: 'hit', inst: 'drums', key: 54, from: 0, to: 16, beats: [1, 4], vel: 70 },
      { t: 'hit', inst: 'drums', key: 57, from: 0, to: 16, beats: [0], every: 4, vel: 96, dur: 3 },
    ] },
  // ======================= DEMILAND (open world) =======================
  // ---------------- DEMILAND (day): an open field under a dead sky (Elden Ring) ----------------
  // E minor 3/4. A: harp + solo cello. A': solo violin. B: horn + choir swell over the whole land.
  story_demiland: { bpm: 66, meter: 3, rev: 0.4,
    chords: 'Em Em C C G G D D  Em Em C C Am Am B B  C C G G Am B Em Em',
    parts: [
      { t: 'arp', inst: 'harp', from: 0, to: 24, pat: [[0, 0, 1.5], [1, 1, 1], [2, 2, 1]], oct: 1, vel: 58 },
      { t: 'pad', inst: 'slowstrings', from: 0, to: 24, vel: 50 },
      { t: 'bass', inst: 'contrabass', from: 0, to: 24, pat: [[0, 3]], vel: 56 },
      { t: 'mel', inst: 'cello', bar: 0, oct: -1, vel: 90, notes: 'E4:2 B4:1 A4:1.5 G4:0.5 F#4:1 G4:3 E4:3 D4:2 G4:1 F#4:1.5 E4:0.5 D4:1 A4:3 F#4:3' },
      { t: 'mel', inst: 'violin', bar: 8, vel: 94, notes: 'E5:2 B5:1 A5:1.5 G5:0.5 F#5:1 G5:2 E5:1 C5:3 A4:1 C5:1 E5:1 A5:3 B5:1.5 A5:0.5 G5:1 F#5:3' },
      { t: 'mel', inst: 'horn', bar: 16, vel: 100, notes: 'E5:2 G5:1 C6:3 B5:2 G5:1 D5:3 C5:1 E5:1 A5:1 B5:2 D#5:1 E5:3 E5:3' },
      { t: 'pad', inst: 'choir', from: 16, to: 24, oct: 1, vel: 64 },
      { t: 'hit', inst: 'timpani', key: 40, from: 16, to: 24, beats: [0], every: 2, vel: 80 },
      { t: 'hit', inst: 'bells', key: 64, from: 0, to: 24, beats: [0], every: 8, vel: 46, dur: 4 },
    ] },

  // ---------------- DEMILAND (night): darker than dark ----------------
  // D minor 4/4, very slow. Low drones, a lonely piano, far bells, voices in the dark.
  story_demiland_night: { bpm: 54, meter: 4, rev: 0.45,
    chords: 'Dm Dm Bb Bb Gm Gm A A Dm Bb A Dm',
    parts: [
      { t: 'pad', inst: 'slowstrings', from: 0, to: 12, oct: -1, vel: 50 },
      { t: 'pad', inst: 'oohs', from: 0, to: 12, vel: 40 },
      { t: 'bass', inst: 'contrabass', from: 0, to: 12, pat: [[0, 4]], vel: 58 },
      { t: 'mel', inst: 'piano', bar: 0, vel: 70, notes: 'D5:3 r:1 C5:2 A4:2 Bb4:4 r:4 G4:2 Bb4:2 D5:4 C#5:4 r:4 F5:2 E5:2 D5:4 C#5:2 E5:2 D5:4' },
      { t: 'mel', inst: 'celesta', bar: 0, oct: 1, vel: 34, shift: 1.0, notes: 'D5:3 r:1 C5:2 A4:2 Bb4:4 r:4 G4:2 Bb4:2 D5:4 C#5:4 r:4 F5:2 E5:2 D5:4 C#5:2 E5:2 D5:4' },
      { t: 'hit', inst: 'bells', key: 50, from: 0, to: 12, beats: [0], every: 3, vel: 52, dur: 5 },
      { t: 'hit', inst: 'timpani', key: 38, from: 0, to: 12, beats: [0], every: 4, vel: 50 },
    ] },

  // ---------------- THE TRIBE MASTER: a primitive war ritual ----------------
  // A minor 4/4. Taiko + timpani war drums, stabbing low strings, a chanting choir, then horns.
  boss_tribe: { bpm: 126, meter: 4,
    chords: 'Am Am Bb Am Am G F E  Am Am Bb Am F G Bb E',
    parts: [
      { t: 'ost', inst: 'strings', from: 0, to: 16, rel: [0, 0, 12, 0, 1, 0, 12, 0], step: 0.5, oct: -1, vel: 88 },
      { t: 'bass', inst: 'contrabass', from: 0, to: 16, pat: [[0, 1], [0.75, 0.5], [2, 1], [3, 0.5]], vel: 100 },
      { t: 'bass', inst: 'tuba', from: 0, to: 16, pat: [[0, 2]], vel: 76 },
      { t: 'mel', inst: 'choir', bar: 0, vel: 104, notes: 'A4:2 A4:1 C5:1 B4:2 A4:2 Bb4:2 A4:1 G4:1 A4:4 E5:2 D5:1 C5:1 B4:2 G4:2 A4:2 F4:2 E4:4' },
      { t: 'mel', inst: 'trombone', bar: 0, oct: -1, vel: 88, notes: 'A4:2 A4:1 C5:1 B4:2 A4:2 Bb4:2 A4:1 G4:1 A4:4 E5:2 D5:1 C5:1 B4:2 G4:2 A4:2 F4:2 E4:4' },
      { t: 'mel', inst: 'horn', bar: 8, vel: 112, notes: 'E5:1 F5:1 E5:1 D5:1 C5:2 A4:2 D5:1 F5:1 D5:1 Bb4:1 A4:4 A4:1 C5:1 F5:1 A5:1 G5:2 D5:2 F5:2 D5:1 Bb4:1 B4:4' },
      { t: 'mel', inst: 'trumpet', bar: 8, oct: 1, vel: 86, notes: 'E5:1 F5:1 E5:1 D5:1 C5:2 A4:2 D5:1 F5:1 D5:1 Bb4:1 A4:4 A4:1 C5:1 F5:1 A5:1 G5:2 D5:2 F5:2 D5:1 Bb4:1 B4:4' },
      { t: 'pad', inst: 'choir', from: 8, to: 16, vel: 70 },
      { t: 'hit', inst: 'taiko', key: 45, from: 0, to: 16, beats: [0, 0.75, 1.5, 2, 3, 3.5], vel: 112 },
      { t: 'hit', inst: 'timpani', key: 33, from: 0, to: 16, beats: [0, 2], vel: 110 },
      { t: 'hit', inst: 'drums', key: 82, from: 0, to: 16, beats: [0.5, 1, 2.5, 3], vel: 64 },
      { t: 'hit', inst: 'drums', key: 57, from: 0, to: 16, beats: [0], every: 4, vel: 100, dur: 3 },
    ] },

  // ---------------- THE LAST TIGER: a feral, starving hunt ----------------
  // C# minor 6/8 (eighth = beat), fast. Galloping strings, racing violin, then horns + trombones.
  boss_tiger: { bpm: 300, meter: 6,
    chords: 'C#m C#m A A F#m F#m G# G#  C#m C#m A A D D G# G#',
    parts: [
      { t: 'ost', inst: 'strings', from: 0, to: 16, rel: [0, 0, 7, 0, 0, 7], step: 1, oct: -1, vel: 86 },
      { t: 'pad', inst: 'tremolo', from: 0, to: 16, vel: 56 },
      { t: 'bass', inst: 'contrabass', from: 0, to: 16, pat: [[0, 2], [3, 2]], vel: 100 },
      { t: 'bass', inst: 'pizz', from: 0, to: 16, pat: [[0, 1], [2, 1], [3, 1], [5, 1]], oct: 1, vel: 84 },
      { t: 'mel', inst: 'violin', bar: 0, vel: 110, notes: 'C#5:1 D#5:1 E5:1 G#5:3 F#5:1 E5:1 D#5:1 E5:3 E5:1 F#5:1 G#5:1 A5:3 A5:6 F#5:1 G#5:1 A5:1 C#6:3 B5:1 A5:1 G#5:1 F#5:3 D#5:1 E5:1 F#5:1 G#5:3 B#4:3 G#4:3' },
      { t: 'mel', inst: 'horn', bar: 8, vel: 114, notes: 'C#5:3 E5:3 G#5:3 F#5:1 E5:1 D#5:1 E5:3 C#5:3 A4:6 C#5:3 E5:3 A5:3 F#5:3 G#5:3 F#5:1 E5:1 D#5:1 B#4:6' },
      { t: 'mel', inst: 'trombone', bar: 8, oct: -1, vel: 98, notes: 'C#5:3 E5:3 G#5:3 F#5:1 E5:1 D#5:1 E5:3 C#5:3 A4:6 C#5:3 E5:3 A5:3 F#5:3 G#5:3 F#5:1 E5:1 D#5:1 B#4:6' },
      { t: 'hit', inst: 'taiko', key: 45, from: 0, to: 16, beats: [0, 3], vel: 114 },
      { t: 'hit', inst: 'timpani', key: 37, from: 0, to: 16, beats: [0], vel: 104 },
      { t: 'hit', inst: 'drums', key: 38, from: 0, to: 16, beats: [5], vel: 72 },
      { t: 'hit', inst: 'drums', key: 57, from: 0, to: 16, beats: [0], every: 4, vel: 98, dur: 3 },
    ] },

  // ---------------- THE LIVING TREE LORD: the funeral of nature ----------------
  // G minor 3/4, slow and heavy. Organ, low strings, an oboe lament, then horns + a full choir.
  boss_treelord: { bpm: 80, meter: 3, rev: 0.4,
    chords: 'Gm Gm Eb Eb Cm Cm D D  Gm Gm Eb Eb Cm D Gm Gm',
    parts: [
      { t: 'pad', inst: 'organ', from: 0, to: 16, vel: 70 },
      { t: 'pad', inst: 'strings', from: 0, to: 16, oct: -1, vel: 62 },
      { t: 'bass', inst: 'contrabass', from: 0, to: 16, pat: [[0, 1.5], [1.5, 1.5]], vel: 92 },
      { t: 'bass', inst: 'bassoon', from: 0, to: 8, pat: [[0, 3]], oct: 1, vel: 70 },
      { t: 'mel', inst: 'oboe', bar: 0, vel: 98, notes: 'G4:2 A4:1 Bb4:2 D5:1 C5:1.5 Bb4:0.5 A4:1 G4:3 Eb5:2 D5:1 C5:2 Bb4:1 A4:1.5 G4:0.5 F#4:1 D4:3' },
      { t: 'mel', inst: 'cello', bar: 0, oct: -1, vel: 76, notes: 'G4:2 A4:1 Bb4:2 D5:1 C5:1.5 Bb4:0.5 A4:1 G4:3 Eb5:2 D5:1 C5:2 Bb4:1 A4:1.5 G4:0.5 F#4:1 D4:3' },
      { t: 'mel', inst: 'horn', bar: 8, vel: 110, notes: 'D5:2 G5:1 F5:2 D5:1 Eb5:2 G5:1 Bb5:3 C6:2 G5:1 F#5:1.5 E5:0.5 F#5:1 G5:3 G5:3' },
      { t: 'mel', inst: 'choir', bar: 8, vel: 96, notes: 'D5:2 G5:1 F5:2 D5:1 Eb5:2 G5:1 Bb5:3 C6:2 G5:1 F#5:1.5 E5:0.5 F#5:1 G5:3 G5:3' },
      { t: 'pad', inst: 'choir', from: 8, to: 16, vel: 66 },
      { t: 'hit', inst: 'timpani', key: 31, from: 0, to: 16, beats: [0], vel: 108 },
      { t: 'hit', inst: 'timpani', key: 38, from: 8, to: 16, beats: [2, 2.5], vel: 88 },
      { t: 'hit', inst: 'bells', key: 55, from: 0, to: 16, beats: [0], every: 4, vel: 70, dur: 4 },
      { t: 'hit', inst: 'drums', key: 59, from: 0, to: 16, beats: [0], every: 8, vel: 96, dur: 4 },
    ] },
};

// ------------------------------------------------------------------------------------------
const NN ={ C: 0, D: 2, E: 4, F: 5, G: 7, A: 9, B: 11 };
function midi(s) {                                       // "C#4" -> 61 (B#4 = C5, Cb4 = B3)
  const m = /^([A-G])([#b]?)(-?\d)$/.exec(s);
  if (!m) throw new Error('bad note: ' + s);
  return 12 * (+m[3] + 1) + NN[m[1]] + (m[2] === '#' ? 1 : (m[2] === 'b' ? -1 : 0));
}
function chord(name) {                                   // "Dm" -> {root, tones (from octave 3), bass}
  const m = /^([A-G][#b]?)(m|dim|aug|sus4|sus2)?(7)?$/.exec(name);
  if (!m) throw new Error('bad chord: ' + name);
  const root = midi(m[1] + '3');
  let iv = { m: [0, 3, 7], dim: [0, 3, 6], aug: [0, 4, 8], sus4: [0, 5, 7], sus2: [0, 2, 7] }[m[2]] || [0, 4, 7];
  if (m[3]) iv = iv.concat([10]);
  return { root, tones: iv.map((x) => root + x) };
}
const tone = (c, i) => c.tones[i % c.tones.length] + 12 * Math.floor(i / c.tones.length);

// Turns a piece into notes: [{inst, key, vel, at (beats), dur (beats)}] + its length in beats.
// A string pad becomes a real STRING SECTION voiced by range (double basses, celli, violas,
// violins: the solo recordings layered with the string ensemble).
const STRING_PADS = { strings: 'strings', slowstrings: 'slowstrings', tremolo: 'tremolo' };

function build(p) {
  const chords = p.chords.trim().split(/\s+/).map(chord);
  const bars = chords.length, M = p.meter, E = [];
  const add = (inst, key, vel, at, dur, g = 1) => E.push({ inst, key, vel, at, dur, g });
  for (const q of p.parts) {
    const oct = 12 * (q.oct || 0), vel = q.vel || 90;
    const from = q.from || 0, to = q.to === undefined ? bars : q.to;
    if (q.t === 'mel') {
      let t = q.bar * M + (q.shift || 0);
      for (const tok of q.notes.trim().split(/\s+/)) {
        const [n, d] = tok.split(':'); const dd = d === undefined ? 1 : +d;
        if (n !== 'r') {
          add(q.inst, midi(n) + oct, vel, t, dd);
          for (const [di, dsh, dg] of (q.dbl || [])) add(di, midi(n) + oct + 12 * dsh, vel - 10, t, dd, dg);   // Doublings
        }
        t += dd;
      }
      continue;
    }
    for (let bar = from; bar < to; bar++) {
      const c = chords[bar], b0 = bar * M;
      if (q.every && (bar - from) % q.every) continue;
      if (q.t === 'pad' && STRING_PADS[q.inst]) {
        const ens = STRING_PADS[q.inst], tn = [...c.tones].sort((a, b) => a - b);
        add('contrabass', tn[0] - 12 + oct, vel - 6, b0, M, 0.55);
        add('cello', tn[0] + oct, vel, b0, M, 0.45);
        add(ens, tn[0] + oct, vel, b0, M, 0.3);
        add('viola', tn[1] + 12 + oct, vel - 4, b0, M, 0.4);
        add('violin', tn[tn.length - 1] + 12 + oct, vel, b0, M, 0.4);
        add(ens, tn[0] + 24 + oct, vel, b0, M, 0.32);
        add(ens, tn[1] + 24 + oct, vel - 6, b0, M, 0.25);
        continue;
      }
      if (q.t === 'pad') for (const k of c.tones) add(q.inst, k + 12 + oct, vel, b0, M);
      if (q.t === 'bass') for (const [bt, d] of q.pat) add(q.inst, c.root - 12 + oct, vel + (bt === 0 ? 8 : 0), b0 + bt, d);
      if (q.t === 'arp') for (const [bt, i, d] of q.pat) add(q.inst, tone(c, i) + oct, vel, b0 + bt, d);
      if (q.t === 'ost') for (let s = 0; s * q.step < M; s++) add(q.inst, c.root + q.rel[s % q.rel.length] + oct, vel + (s === 0 ? 14 : 0), b0 + s * q.step, q.step);
      if (q.t === 'hit') for (const bt of q.beats) add(q.inst, q.key, vel, b0 + bt, q.dur || 1);
    }
  }
  return { notes: E, beats: bars * M };
}

// ==========================================================================================
// FULL-ORCHESTRA REVAMP (2026-11-13): every piece gets more of the orchestra. Melodies stay the
// same; `dbl` adds instruments that double a melody part (by its instrument): [instrument,
// octave shift, gain]. "voice" = a SOLO VOCALIST (low = male, high = female). `parts` = new lines.
// Instruments without a real recording: crumhorn (= bagpipe chanter, also a capped buzzing reed),
// euphonium (= trombone + horn blend), E-flat / bass clarinet (= the clarinet high / low).
// ==========================================================================================
const MORE = {
  menu: { dbl: { cello: [['clarinet', 1, 0.3]], violin: [['flute', 0, 0.3], ['voice', 0, 0.3]], horn: [['euphonium', -1, 0.4], ['trumpet', 0, 0.22]] },
    parts: [{ t: 'arp', inst: 'piano', from: 8, to: 16, pat: [[0, 0, 1], [1, 2, 1], [2, 4, 1]], oct: 1, vel: 46 },
      { t: 'hit', inst: 'drums', key: 38, from: 15, to: 16, beats: [2, 2.25, 2.5, 2.75], vel: 64 }] },
  fight: { dbl: { violin: [['piccolo', 1, 0.2], ['xylophone', 1, 0.22]], horn: [['clarinet', 0, 0.3], ['euphonium', -1, 0.35]], trombone: [['tuba', -1, 0.3]] },
    parts: [{ t: 'hit', inst: 'drums', key: 38, from: 0, to: 16, beats: [0.5, 1.5, 2.5, 3.5], vel: 44 }] },
  boss_caeser: { dbl: { choir: [['voice', -1, 0.45]], trombone: [['euphonium', 0, 0.4]], horn: [['trumpet', 0, 0.28], ['englishhorn', 0, 0.22]] },
    parts: [{ t: 'pad', inst: 'organ', from: 8, to: 16, oct: -1, vel: 58 },
      { t: 'ost', inst: 'bassoon', from: 0, to: 16, rel: [0, 0, 1, 0, 0, 0, -5, -4], step: 0.5, oct: -1, vel: 66 }] },
  boss_needle: { dbl: { violin: [['xylophone', 1, 0.28]], flute: [['piccolo', 0, 0.22]] },
    parts: [{ t: 'arp', inst: 'clarinet', from: 8, to: 16, pat: [[0, 0, 3], [3, 2, 3]], oct: 1, vel: 58 }] },
  boss_sun: { dbl: { horn: [['voice', 1, 0.4], ['flute', 1, 0.22]], trumpet: [['piccolo', 1, 0.18], ['euphonium', -1, 0.35]], violin: [['oboe', 0, 0.28]] },
    parts: [{ t: 'hit', inst: 'glock', key: 88, from: 0, to: 16, beats: [0, 1.5], vel: 52, dur: 1 }] },
  boss_consumer: { dbl: { choir: [['voice', -1, 0.45]], trombone: [['euphonium', 0, 0.45]], trumpet: [['clarinet', 0, 0.25]], violin: [['xylophone', 0, 0.22]] },
    parts: [{ t: 'hit', inst: 'drums', key: 38, from: 0, to: 16, beats: [2, 2.25, 2.5, 2.75], every: 4, vel: 70 }] },
  boss_satan: { dbl: { trombone: [['euphonium', 0, 0.5]], choir: [['voice', -1, 0.5]], horn: [['bassoon', 0, 0.35]] } },
  boss_nature: { dbl: { violin: [['clarinet', 0, 0.3]], flute: [['voice', 0, 0.45]] },
    parts: [{ t: 'arp', inst: 'guitar', from: 8, to: 16, pat: [[0, 0, 1], [1, 1, 1], [2, 2, 1]], vel: 50 }] },
  story_cave: { dbl: { flute: [['clarinet', -1, 0.3]], violin: [['oboe', 0, 0.25]] },
    parts: [{ t: 'arp', inst: 'marimba', from: 8, to: 16, pat: [[0, 0, 1], [3, 2, 1]], oct: 1, vel: 48 }] },
  story_void: { dbl: { cello: [['clarinet', 0, 0.3], ['voice', 1, 0.28]] } },
  story_chase: { dbl: { violin: [['piccolo', 1, 0.2], ['crumhorn', 0, 0.28]], horn: [['euphonium', -1, 0.4], ['trumpet', 0, 0.3]] },
    parts: [{ t: 'hit', inst: 'drums', key: 38, from: 0, to: 16, beats: [1, 4], vel: 58 }] },
  story_demiland: { dbl: { cello: [['clarinet', 1, 0.25], ['crumhorn', 1, 0.18]], violin: [['flute', 0, 0.25]], horn: [['euphonium', -1, 0.35], ['voice', -1, 0.35]] },
    parts: [{ t: 'arp', inst: 'guitar', from: 8, to: 16, pat: [[0, 0, 1], [1, 1, 1], [2, 2, 1]], vel: 46 }] },
  story_demiland_night: { dbl: { piano: [['voice', 0, 0.25]] } },
  boss_tribe: { dbl: { choir: [['voice', -1, 0.5]], trombone: [['euphonium', 0, 0.4]], horn: [['crumhorn', 0, 0.3], ['trumpet', 0, 0.22]], trumpet: [['piccolo', 0, 0.18]] },
    parts: [{ t: 'ost', inst: 'marimba', from: 0, to: 16, rel: [0, 7, 12, 7], step: 1, oct: 1, vel: 58 },
      { t: 'hit', inst: 'castanets', key: 60, from: 8, to: 16, beats: [0.5, 1.5, 2.5, 3.5], vel: 70 }] },
  boss_tiger: { dbl: { violin: [['piccolo', 1, 0.2], ['xylophone', 1, 0.22]], horn: [['euphonium', -1, 0.4]], trombone: [['tuba', -1, 0.3]] },
    parts: [{ t: 'hit', inst: 'drums', key: 38, from: 0, to: 16, beats: [2, 5], vel: 58 }] },
  boss_treelord: { dbl: { oboe: [['englishhorn', -1, 0.35]], cello: [['clarinet', 0, 0.3]], horn: [['euphonium', -1, 0.4], ['trumpet', 0, 0.22]], choir: [['voice', 0, 0.45]] },
    parts: [{ t: 'arp', inst: 'harp', from: 0, to: 16, pat: [[0, 0, 1], [1, 2, 1], [2, 4, 1]], oct: 1, vel: 52 }] },
};
for (const [k, m] of Object.entries(MORE)) {
  const p = PIECES[k];
  if (!p) continue;
  for (const q of p.parts) if (q.t === 'mel' && m.dbl && m.dbl[q.inst] && !q.dbl) q.dbl = m.dbl[q.inst];
  if (m.parts) p.parts.push(...m.parts);
}

// ---------------- THE MINOR ARCHITECTIUM: a merchant's jig ----------------
// The workshop town's market: D major 6/8 (eighth = beat). The tune the town's fiddlers and
// merchants play - folk fiddle, mandolin, nylon guitar (oom-pah), crumhorns, tambourine, castanets.
PIECES.story_architectium = { bpm: 300, meter: 6, rev: 0.28,
  chords: 'D D G D D G A D  G D D A G A D D',
  parts: [
    { t: 'bass', inst: 'guitar', from: 0, to: 16, pat: [[0, 1], [3, 1]], oct: 1, vel: 70 },
    { t: 'arp', inst: 'guitar', from: 0, to: 16, pat: [[1, 1, 1], [2, 2, 1], [4, 1, 1], [5, 2, 1]], oct: 1, vel: 56 },
    { t: 'bass', inst: 'pizz', from: 0, to: 16, pat: [[0, 2], [3, 2]], vel: 80 },
    { t: 'mel', inst: 'fiddle', bar: 0, vel: 104, dbl: [['mandolin', 0, 0.4]],
      notes: 'A4:1 D5:1 F#5:1 A5:2 F#5:1 G5:1 F#5:1 E5:1 D5:2 B4:1 A4:1 B4:1 D5:1 G5:2 B4:1 A4:2 F#4:1 D4:3 A4:1 D5:1 F#5:1 A5:2 F#5:1 G5:1 B5:1 A5:1 G5:1 F#5:1 E5:1 F#5:1 A5:1 F#5:1 E5:1 C#5:1 E5:1 D5:3 D5:3' },
    { t: 'mel', inst: 'crumhorn', bar: 8, vel: 96, dbl: [['mandolin', 0, 0.4], ['fiddle', -1, 0.45]],
      notes: 'B4:1 D5:1 G5:1 B5:2 G5:1 A5:1 G5:1 F#5:1 E5:2 D5:1 F#5:1 A5:1 D6:1 A5:2 F#5:1 E5:3 A4:3 B4:1 D5:1 G5:1 B5:2 D6:1 C#6:1 A5:1 E5:1 C#5:2 E5:1 D5:1 F#5:1 A5:1 F#5:1 E5:1 C#5:1 D5:6' },
    { t: 'hit', inst: 'drums', key: 54, from: 0, to: 16, beats: [0, 3], vel: 72 },            // Tambourine
    { t: 'hit', inst: 'castanets', key: 60, from: 8, to: 16, beats: [2, 5], vel: 66 },
    { t: 'hit', inst: 'drums', key: 35, from: 0, to: 16, beats: [0], vel: 70 },
  ] };

// ==========================================================================================
// TERRA CRATERUM (2026-11-15)
// ==========================================================================================

// ---------------- THE KHARLEMING WRECK: a dead ship still ticking ----------------
// F# minor 4/4, slow. A broken music-box celesta loop over a cold string section, a far ship bell,
// and the CLICK-CLICK of Kharlemings (xylophone + castanets). Cello, then oboe sing over it.
PIECES.story_wreck = { bpm: 84, meter: 4, rev: 0.4,
  chords: 'F#m F#m D D Bm Bm C# C#  F#m D G C# Bm D C# C#',
  parts: [
    { t: 'pad', inst: 'slowstrings', from: 0, to: 16, vel: 50 },
    { t: 'bass', inst: 'contrabass', from: 0, to: 16, pat: [[0, 4]], vel: 58 },
    { t: 'ost', inst: 'celesta', from: 0, to: 16, rel: [0, 7, 12, 7, 15, 12, 7, 12], step: 0.5, oct: 1, vel: 48 },
    { t: 'hit', inst: 'xylophone', key: 84, from: 0, to: 16, beats: [0.75, 1.25, 3.75], vel: 44 },        // Kharleming clicks
    { t: 'hit', inst: 'castanets', key: 60, from: 4, to: 16, beats: [2.5, 2.75], vel: 50 },
    { t: 'mel', inst: 'cello', bar: 0, vel: 88, dbl: [['bassoon', 0, 0.3]],
      notes: 'F#3:3 G#3:0.5 A3:0.5 C#4:4 D4:2 C#4:1 A3:1 F#3:4 B3:3 C#4:0.5 D4:0.5 F#4:4 F4:2 C#4:2 G#3:4' },
    { t: 'pad', inst: 'tremolo', from: 8, to: 16, vel: 42 },
    { t: 'mel', inst: 'oboe', bar: 8, vel: 90, dbl: [['clarinet', -1, 0.3]],
      notes: 'C#5:3 D5:0.5 E5:0.5 F#5:4 D5:2 C#5:1 B4:1 B4:4 D5:3 E5:0.5 F#5:0.5 G5:4 F5:2 E5:1 D5:1 C#5:4' },
    { t: 'hit', inst: 'bells', key: 66, from: 0, to: 16, beats: [0], every: 4, vel: 58, dur: 4 },       // A far ship bell
    { t: 'hit', inst: 'drums', key: 35, from: 8, to: 16, beats: [0], every: 2, vel: 52 },
  ] };

// ---------------- THE CRATER / MAGMA FIELDS: the land that boils ----------------
// D minor with a Phrygian E-flat, 4/4, very slow and heavy. Low dark harp, brooding strings,
// timpani like the ground cracking; a French horn, then a low choir + trombones and a church organ.
PIECES.story_magma = { bpm: 66, meter: 4, rev: 0.38,
  chords: 'Dm Dm Eb Dm Bb Gm A A  Dm Eb Dm Bb Gm Eb A A',
  parts: [
    { t: 'pad', inst: 'slowstrings', from: 0, to: 16, vel: 56 },
    { t: 'pad', inst: 'organ', from: 8, to: 16, oct: -1, vel: 40 },
    { t: 'bass', inst: 'contrabass', from: 0, to: 16, pat: [[0, 2], [2, 2]], vel: 64 },
    { t: 'bass', inst: 'tuba', from: 8, to: 16, pat: [[0, 4]], vel: 54 },
    { t: 'arp', inst: 'harp', from: 0, to: 16, pat: [[0, 0, 1], [1, 2, 1], [2, 4, 1], [3, 2, 1]], vel: 52 },
    { t: 'hit', inst: 'timpani', key: 38, from: 0, to: 16, beats: [0], vel: 84 },
    { t: 'hit', inst: 'timpani', key: 38, from: 7, to: 8, beats: [3, 3.25, 3.5, 3.75], vel: 70 },
    { t: 'hit', inst: 'timpani', key: 38, from: 15, to: 16, beats: [3, 3.25, 3.5, 3.75], vel: 70 },
    { t: 'mel', inst: 'horn', bar: 0, vel: 100, dbl: [['euphonium', -1, 0.35]],
      notes: 'D4:2 Eb4:1 D4:1 A3:4 D4:2 F4:1 G4:1 A4:4 Bb4:2 A4:1 G4:1 F4:2 D4:2 E4:4 C#4:4' },
    { t: 'mel', inst: 'choir', bar: 8, vel: 98, dbl: [['voice', -1, 0.4]],
      notes: 'A4:2 Bb4:1 A4:1 G4:4 F4:2 G4:1 A4:1 D5:4 C5:2 Bb4:1 A4:1 G4:2 Bb4:2 A4:4 A4:4' },
    { t: 'mel', inst: 'trombone', bar: 8, oct: -1, vel: 88,
      notes: 'A4:2 Bb4:1 A4:1 G4:4 F4:2 G4:1 A4:1 D5:4 C5:2 Bb4:1 A4:1 G4:2 Bb4:2 A4:4 A4:4' },
    { t: 'hit', inst: 'drums', key: 57, from: 0, to: 16, beats: [0], every: 8, vel: 70, dur: 4 },
  ] };

// ---------------- THE LAVA MELTER: a pillar that erupts ----------------
// C# minor with a Phrygian D, 4/4. Pounding spiccato strings, organ, a crushing low-brass theme
// (trombones + tubas), then the choir and horns roar over it. Timpani + taiko like falling rock.
PIECES.boss_melter = { bpm: 120, meter: 4,
  chords: 'C#m C#m D D C#m C#m G# G#  A A D D C#m G# C#m C#m',
  parts: [
    { t: 'ost', inst: 'strings', from: 0, to: 16, rel: [0, 0, 12, 0, 1, 0, 12, 0], step: 0.5, vel: 88 },
    { t: 'bass', inst: 'contrabass', from: 0, to: 16, pat: [[0, 1.5], [1.5, 0.5], [2, 2]], vel: 100 },
    { t: 'bass', inst: 'tuba', from: 0, to: 16, pat: [[0, 2], [2, 2]], vel: 84 },
    { t: 'pad', inst: 'organ', from: 0, to: 16, oct: -1, vel: 54 },
    { t: 'mel', inst: 'trombone', bar: 0, vel: 110, dbl: [['tuba', -1, 0.35], ['euphonium', 0, 0.4]],
      notes: 'C#4:3 D4:1 C#4:2 G#3:2 A3:3 G#3:1 F#3:2 E3:2 C#3:3 D3:1 E3:2 G#3:2 G#3:4 B#3:4' },
    { t: 'pad', inst: 'choir', from: 8, to: 16, oct: 1, vel: 74 },
    { t: 'mel', inst: 'choir', bar: 8, vel: 108, dbl: [['voice', -1, 0.45]],
      notes: 'E5:2 F#5:2 A5:4 A5:2 G#5:1 F#5:1 F#5:4 E5:4 D#5:4 C#5:8' },
    { t: 'mel', inst: 'horn', bar: 8, oct: -1, vel: 104, dbl: [['trumpet', 1, 0.25]],
      notes: 'E5:2 F#5:2 A5:4 A5:2 G#5:1 F#5:1 F#5:4 E5:4 D#5:4 C#5:8' },
    { t: 'hit', inst: 'timpani', key: 37, from: 0, to: 16, beats: [0, 1.5, 2], vel: 112 },
    { t: 'hit', inst: 'taiko', key: 45, from: 0, to: 16, beats: [3, 3.5], vel: 96 },
    { t: 'hit', inst: 'drums', key: 57, from: 0, to: 16, beats: [0], every: 4, vel: 104, dur: 3 },
    { t: 'hit', inst: 'drums', key: 38, from: 7, to: 8, beats: [2, 2.5, 3, 3.25, 3.5, 3.75], vel: 80 },
    { t: 'hit', inst: 'drums', key: 38, from: 15, to: 16, beats: [2, 2.5, 3, 3.25, 3.5, 3.75], vel: 80 },
    { t: 'hit', inst: 'bells', key: 49, from: 0, to: 16, beats: [0], every: 2, vel: 76, dur: 3 },
  ] };

// ---------------- THE KHARLEMING LORD: a swarm with a crown ----------------
// E minor with a Phrygian F, a limping 7/8 (eighth = beat, grouped 2+2+3). Clicking xylophone and
// castanets (the swarm), spiccato strings, taiko; horns + trombones, then a frantic violin + piccolo.
PIECES.boss_kharleming_lord = { bpm: 330, meter: 7,
  chords: 'Em Em F Em Em Em F B  Am Am F Em C F B B  Em F Em F Am F B B',
  parts: [
    { t: 'ost', inst: 'strings', from: 0, to: 24, rel: [0, 12, 0, 7, 0, 1, 0], step: 1, vel: 86 },
    { t: 'bass', inst: 'contrabass', from: 0, to: 24, pat: [[0, 2], [2, 2], [4, 3]], vel: 98 },
    { t: 'bass', inst: 'cello', from: 0, to: 24, pat: [[0, 2], [2, 2], [4, 3]], oct: 1, vel: 76 },
    { t: 'pad', inst: 'tremolo', from: 0, to: 8, vel: 50 },
    { t: 'hit', inst: 'xylophone', key: 88, from: 0, to: 24, beats: [1, 3, 5, 6], vel: 60 },           // The swarm clicking
    { t: 'hit', inst: 'castanets', key: 60, from: 8, to: 16, beats: [1, 3, 5, 6], vel: 64 },
    { t: 'mel', inst: 'horn', bar: 0, vel: 108, dbl: [['euphonium', -1, 0.4]],
      notes: 'E4:2 G4:2 F4:3 E4:2 B3:2 E4:3 F4:2 A4:2 C5:3 B4:2 A4:2 G4:3 E4:2 G4:2 B4:3 C5:2 B4:2 G4:3 A4:2 G4:2 F4:3 D#4:4 B3:3' },
    { t: 'mel', inst: 'trombone', bar: 0, oct: -1, vel: 96,
      notes: 'E4:2 G4:2 F4:3 E4:2 B3:2 E4:3 F4:2 A4:2 C5:3 B4:2 A4:2 G4:3 E4:2 G4:2 B4:3 C5:2 B4:2 G4:3 A4:2 G4:2 F4:3 D#4:4 B3:3' },
    { t: 'mel', inst: 'violin', bar: 8, vel: 106, dbl: [['piccolo', 0, 0.2], ['xylophone', 0, 0.2]],
      notes: 'A5:1 B5:1 C6:2 B5:1 A5:2 E5:2 A5:2 C6:3 F5:1 G5:1 A5:2 C6:3 B5:2 G5:2 E5:3 C5:1 D5:1 E5:2 G5:3 A5:2 F5:2 C5:3 B4:2 D#5:2 F#5:3 B5:4 F#5:3' },
    { t: 'pad', inst: 'choir', from: 8, to: 24, vel: 70 },
    { t: 'pad', inst: 'organ', from: 16, to: 24, oct: -1, vel: 56 },
    // Bars 16-23: the BROOD - the swarm theme low and heavy, the choir chanting it
    { t: 'mel', inst: 'trombone', bar: 16, oct: -1, vel: 108, dbl: [['tuba', -1, 0.35], ['choir', 1, 0.5]],
      notes: 'E4:2 G4:2 F4:3 E4:2 F4:2 A4:3 E4:2 B4:2 G4:3 F4:2 E4:2 F4:3 A4:2 C5:2 E5:3 D5:2 C5:2 A4:3 B4:2 D#5:2 F#5:3 B4:7' },
    { t: 'hit', inst: 'taiko', key: 45, from: 0, to: 24, beats: [0, 2, 4], vel: 100 },
    { t: 'hit', inst: 'drums', key: 38, from: 0, to: 24, beats: [6], vel: 74 },
    { t: 'hit', inst: 'drums', key: 57, from: 0, to: 24, beats: [0], every: 4, vel: 96, dur: 3 },
  ] };

// ==========================================================================================
// TERRA ORDINARIORUM (2026-11-15): the regular land - unique music per biome, the Town, the
// Mountain top, the Snow Desert and the Storm Finger.
// ==========================================================================================

// ---------------- THE MEADOW: a pastoral waltz (G major 3/4) ----------------
PIECES.story_meadow = { bpm: 92, meter: 3, rev: 0.3,
  chords: 'G G C G Em C D D  G Bm C G Em Am D G',
  parts: [
    { t: 'arp', inst: 'harp', from: 0, to: 16, pat: [[0, 0, 1], [1, 1, 1], [2, 2, 1]], oct: 1, vel: 58 },
    { t: 'bass', inst: 'pizz', from: 0, to: 16, pat: [[0, 1]], vel: 74 },
    { t: 'pad', inst: 'slowstrings', from: 8, to: 16, vel: 44 },
    { t: 'mel', inst: 'flute', bar: 0, vel: 92, dbl: [['clarinet', -1, 0.25]],
      notes: 'D5:2 B4:1 G5:2 F#5:1 E5:1 D5:1 C5:1 B4:3 C5:2 E5:1 G5:2 E5:1 D5:3 A4:3' },
    { t: 'mel', inst: 'oboe', bar: 8, vel: 90, dbl: [['flute', 1, 0.25]],
      notes: 'B4:2 D5:1 F#5:3 E5:2 C5:1 D5:3 E5:2 G5:1 E5:2 C5:1 F#5:2 A5:1 G5:3' },
    { t: 'hit', inst: 'glock', key: 91, from: 0, to: 16, beats: [0], every: 2, vel: 50, dur: 1 },
    { t: 'hit', inst: 'drums', key: 81, from: 8, to: 16, beats: [1, 2], vel: 40 },
  ] };

// ---------------- THE FOREST: a mysterious 6/8 walk under tall trees (E minor) ----------------
PIECES.story_forest = { bpm: 200, meter: 6, rev: 0.38,
  chords: 'Em Em C D Em Em Am B  Em G C D Am Em B Em',
  parts: [
    { t: 'arp', inst: 'harp', from: 0, to: 16, pat: [[0, 0, 1], [1, 1, 1], [2, 2, 1], [3, 3, 1], [4, 2, 1], [5, 1, 1]], vel: 50 },
    { t: 'bass', inst: 'contrabass', from: 0, to: 16, pat: [[0, 6]], vel: 56 },
    { t: 'pad', inst: 'slowstrings', from: 0, to: 16, vel: 42 },
    { t: 'mel', inst: 'clarinet', bar: 0, vel: 92, dbl: [['bassoon', -1, 0.25]],
      notes: 'E4:3 G4:2 A4:1 B4:6 C5:3 B4:2 A4:1 A4:3 F#4:3 G4:2 A4:1 B4:3 E5:6 C5:3 B4:2 A4:1 B4:6' },
    { t: 'mel', inst: 'flute', bar: 8, vel: 86, dbl: [['oboe', 0, 0.3]],
      notes: 'B4:3 E5:3 D5:3 B4:3 C5:3 E5:3 D5:3 F#5:3 E5:3 C5:3 B4:3 G4:3 F#4:3 A4:3 G4:3 E4:3' },
    { t: 'hit', inst: 'drums', key: 76, from: 4, to: 16, beats: [0, 3], vel: 40 },               // Woodblock
  ] };

// ---------------- THE TOWN: a friendly market polka (C major 4/4) ----------------
PIECES.story_town = { bpm: 116, meter: 4, rev: 0.26,
  chords: 'C C F C G G C C  F F C A Dm G C C',
  parts: [
    { t: 'bass', inst: 'guitar', from: 0, to: 16, pat: [[0, 1], [2, 1]], oct: 1, vel: 70 },
    { t: 'arp', inst: 'guitar', from: 0, to: 16, pat: [[1, 1, 1], [3, 2, 1]], oct: 1, vel: 56 },
    { t: 'bass', inst: 'pizz', from: 0, to: 16, pat: [[0, 1], [2, 1]], vel: 74 },
    { t: 'mel', inst: 'fiddle', bar: 0, vel: 100, dbl: [['mandolin', 0, 0.4]],
      notes: 'E5:1 G5:1 E5:1 C5:1 D5:1 E5:1 C5:2 F5:1 A5:1 F5:1 C5:1 E5:2 C5:2 D5:1 F5:1 B4:1 D5:1 G5:2 F5:1 D5:1 E5:1 D5:1 C5:1 G4:1 C5:4' },
    { t: 'mel', inst: 'crumhorn', bar: 8, vel: 94, dbl: [['mandolin', 0, 0.35], ['fiddle', -1, 0.4]],
      notes: 'A4:1 C5:1 F5:2 A5:2 F5:2 G5:1 E5:1 C5:2 C#5:2 E5:2 D5:1 F5:1 A5:2 B4:1 D5:1 G5:2 E5:1 G5:1 C6:2 C5:4' },
    { t: 'hit', inst: 'drums', key: 54, from: 0, to: 16, beats: [1, 3], vel: 66 },             // Tambourine
    { t: 'hit', inst: 'drums', key: 35, from: 0, to: 16, beats: [0, 2], vel: 62 },
  ] };

// ---------------- THE JUNGLE: marimba, flute and drums (A minor 4/4) ----------------
PIECES.story_jungle = { bpm: 104, meter: 4, rev: 0.32,
  chords: 'Am Am F G Am Am Dm E  Am C G F Dm Am E Am',
  parts: [
    { t: 'ost', inst: 'marimba', from: 0, to: 16, rel: [0, 7, 12, 7, 3, 7, 12, 15], step: 0.5, oct: 1, vel: 60 },
    { t: 'bass', inst: 'pizz', from: 0, to: 16, pat: [[0, 1.5], [1.5, 0.5], [2.5, 1]], vel: 80 },
    { t: 'pad', inst: 'oohs', from: 8, to: 16, vel: 48 },
    { t: 'mel', inst: 'flute', bar: 0, vel: 94, dbl: [['piccolo', 0, 0.2]],
      notes: 'A5:1.5 G5:0.5 E5:2 C5:1 D5:1 E5:2 F5:1.5 E5:0.5 C5:2 D5:2 B4:2 A4:1 C5:1 E5:2 A5:3 G5:1 F5:1 E5:1 D5:2 E5:2 G#4:2' },
    { t: 'mel', inst: 'oboe', bar: 8, vel: 90, dbl: [['clarinet', -1, 0.3]],
      notes: 'E5:2 C5:2 E5:1 G5:1 C6:2 B5:2 G5:2 A5:2 F5:2 F5:1 A5:1 D5:2 E5:2 C5:2 B4:2 G#4:2 A4:4' },
    { t: 'hit', inst: 'taiko', key: 45, from: 0, to: 16, beats: [0, 2.5], vel: 82 },
    { t: 'hit', inst: 'drums', key: 63, from: 0, to: 16, beats: [1, 1.5, 3, 3.5], vel: 60 },   // Conga
    { t: 'hit', inst: 'drums', key: 70, from: 4, to: 16, beats: [0.5, 2, 3.5], vel: 46 },       // Shaker
  ] };

// ---------------- THE DESERT: a snake-charmer's tune (D Phrygian dominant 4/4) ----------------
PIECES.story_desert = { bpm: 88, meter: 4, rev: 0.36,
  chords: 'D D Eb D D Gm Eb D  Gm Gm D D Eb Eb D D',
  parts: [
    { t: 'bass', inst: 'contrabass', from: 0, to: 16, pat: [[0, 4]], vel: 62 },
    { t: 'pad', inst: 'cello', from: 0, to: 16, oct: -1, vel: 46 },
    { t: 'arp', inst: 'harp', from: 0, to: 16, pat: [[0, 0, 0.5], [0.5, 2, 0.5], [1, 1, 1], [2.5, 0, 0.5], [3, 2, 1]], vel: 54 },
    { t: 'mel', inst: 'englishhorn', bar: 0, vel: 96, dbl: [['oboe', 1, 0.25]],
      notes: 'D4:1 Eb4:1 F#4:2 G4:1 F#4:1 Eb4:2 Eb4:2 G4:1 Bb4:1 A4:4 D5:2 C5:1 Bb4:1 Bb4:2 A4:1 G4:1 G4:1 F#4:1 Eb4:2 D4:4' },
    { t: 'mel', inst: 'oboe', bar: 8, vel: 94, dbl: [['clarinet', -1, 0.3]],
      notes: 'G4:1 A4:1 Bb4:2 D5:2 Bb4:2 A4:1 Bb4:1 A4:1 G4:1 F#4:4 Eb4:2 G4:2 Bb4:2 G4:2 F#4:1 G4:1 A4:2 D4:4' },
    { t: 'hit', inst: 'drums', key: 54, from: 0, to: 16, beats: [1, 3], vel: 58 },
    { t: 'hit', inst: 'castanets', key: 60, from: 8, to: 16, beats: [0.5, 2.5, 3.5], vel: 60 },
    { t: 'hit', inst: 'taiko', key: 45, from: 0, to: 16, beats: [0], vel: 70 },
  ] };

// ---------------- THE MOUNTAIN TOP: a majestic brass chorale (B-flat major 3/4) ----------------
PIECES.story_mountain = { bpm: 76, meter: 3, rev: 0.42,
  chords: 'Bb Bb Eb Bb Gm Eb F F  Bb Dm Eb Bb Gm Cm F Bb',
  parts: [
    { t: 'pad', inst: 'slowstrings', from: 0, to: 16, vel: 56 },
    { t: 'bass', inst: 'contrabass', from: 0, to: 16, pat: [[0, 3]], vel: 70 },
    { t: 'arp', inst: 'harp', from: 0, to: 8, pat: [[0, 0, 1], [1, 2, 1], [2, 4, 1]], vel: 48 },
    { t: 'mel', inst: 'horn', bar: 0, vel: 100, dbl: [['euphonium', -1, 0.35]],
      notes: 'F4:2 Bb4:1 D5:3 Eb5:2 G5:1 F5:3 D5:2 Bb4:1 G4:2 Eb4:1 C5:2 F4:1 F4:3' },
    { t: 'pad', inst: 'choir', from: 8, to: 16, oct: 1, vel: 66 },
    { t: 'mel', inst: 'trumpet', bar: 8, vel: 98, dbl: [['voice', -1, 0.4], ['horn', -1, 0.4]],
      notes: 'D5:2 F5:1 F5:2 D5:1 Eb5:2 G5:1 F5:3 G5:2 D5:1 C5:2 Eb5:1 C5:2 A4:1 Bb4:3' },
    { t: 'hit', inst: 'timpani', key: 34, from: 0, to: 16, beats: [0], every: 2, vel: 84 },
    { t: 'hit', inst: 'drums', key: 57, from: 8, to: 16, beats: [0], every: 4, vel: 80, dur: 4 },
  ] };

// ---------------- THE SNOW DESERT: cold and lonely (B minor 3/4) ----------------
PIECES.story_snow = { bpm: 60, meter: 3, rev: 0.5,
  chords: 'Bm Bm G G Em Em F# F#  Bm D G Em C G F# F#',
  parts: [
    { t: 'arp', inst: 'celesta', from: 0, to: 16, pat: [[0, 0, 1], [1, 2, 1], [2, 4, 1]], oct: 1, vel: 52 },
    { t: 'pad', inst: 'tremolo', from: 0, to: 16, oct: 1, vel: 34 },
    { t: 'bass', inst: 'contrabass', from: 0, to: 16, pat: [[0, 3]], vel: 48 },
    { t: 'mel', inst: 'violin', bar: 0, vel: 86, dbl: [['flute', 0, 0.25]],
      notes: 'F#5:3 D5:2 B4:1 B4:3 G4:3 G4:2 B4:1 E5:3 C#5:2 A#4:1 F#4:3' },
    { t: 'mel', inst: 'violin', bar: 8, vel: 90, dbl: [['glock', 0, 0.25], ['voice', -1, 0.3]],
      notes: 'B5:2 A5:1 F#5:3 G5:2 B5:1 E5:3 E5:2 C6:1 B5:2 G5:1 A#5:2 C#6:1 F#5:3' },
    { t: 'hit', inst: 'bells', key: 71, from: 0, to: 16, beats: [0], every: 4, vel: 50, dur: 3 },
  ] };

// ---------------- THE STORM FINGER: the Storm reaches down (D minor 4/4) ----------------
// Driving tremolo strings, thunder (timpani rolls, bass drum, crashes), a low brass theme, then
// horns + choir. Fast and heavy - but simple: one finger, one theme.
PIECES.boss_storm_finger = { bpm: 140, meter: 4,
  chords: 'Dm Dm Bb Bb Gm Gm A A  Dm F Bb C Gm A Dm A',
  parts: [
    { t: 'ost', inst: 'strings', from: 0, to: 16, rel: [0, 12, 7, 12, 3, 12, 7, 12], step: 0.5, vel: 86 },
    { t: 'bass', inst: 'contrabass', from: 0, to: 16, pat: [[0, 1.5], [1.5, 0.5], [2, 2]], vel: 98 },
    { t: 'pad', inst: 'organ', from: 8, to: 16, oct: -1, vel: 50 },
    { t: 'mel', inst: 'trombone', bar: 0, vel: 110, dbl: [['tuba', -1, 0.35], ['euphonium', 0, 0.4]],
      notes: 'D4:3 A3:1 D4:2 F4:2 F4:3 D4:1 Bb3:4 G3:2 Bb3:2 D4:3 C4:1 A3:2 C#4:2 E4:4' },
    { t: 'pad', inst: 'choir', from: 8, to: 16, oct: 1, vel: 72 },
    { t: 'mel', inst: 'horn', bar: 8, vel: 106, dbl: [['trumpet', 0, 0.3], ['voice', -1, 0.4]],
      notes: 'A4:2 D5:2 C5:2 A4:2 Bb4:2 D5:2 E5:2 C5:2 D5:2 Bb4:2 C#5:2 E5:2 F5:3 E5:1 C#5:4' },
    { t: 'hit', inst: 'timpani', key: 38, from: 0, to: 16, beats: [0, 1.5, 2.5], vel: 110 },
    { t: 'hit', inst: 'drums', key: 35, from: 0, to: 16, beats: [0, 2], vel: 100 },
    { t: 'hit', inst: 'drums', key: 57, from: 0, to: 16, beats: [0], every: 4, vel: 100, dur: 3 },
    { t: 'hit', inst: 'drums', key: 59, from: 0, to: 16, beats: [2], every: 2, vel: 84, dur: 3 },        // Thunder
    { t: 'hit', inst: 'drums', key: 38, from: 7, to: 8, beats: [2, 2.5, 3, 3.25, 3.5, 3.75], vel: 80 },
    { t: 'hit', inst: 'drums', key: 38, from: 15, to: 16, beats: [2, 2.5, 3, 3.25, 3.5, 3.75], vel: 80 },
  ] };

// ---------------- THE ROAD TO PEACE: running up the bridge (2026-11-15) ----------------
// D major 4/4, fast and hopeful through the storm: driving string ostinato, snare, a soaring
// horn theme, then violins + choir as the island comes close.
PIECES.story_road = { bpm: 152, meter: 4,
  chords: 'D D Bm Bm G G A A  D F#m G A Bm G A D',
  parts: [
    { t: 'ost', inst: 'strings', from: 0, to: 16, rel: [0, 7, 12, 7, 0, 7, 12, 14], step: 0.5, vel: 82 },
    { t: 'bass', inst: 'contrabass', from: 0, to: 16, pat: [[0, 1], [1.5, 0.5], [2, 1], [3, 1]], vel: 90 },
    { t: 'mel', inst: 'horn', bar: 0, vel: 106, dbl: [['euphonium', -1, 0.35], ['trumpet', 0, 0.22]],
      notes: 'A4:1.5 D5:0.5 F#5:2 E5:1 D5:1 B4:2 B4:1.5 D5:0.5 F#5:1 B5:1 A5:4 G5:1.5 F#5:0.5 E5:1 D5:1 B4:2 D5:2 E5:3 F#5:1 E5:2 C#5:2' },
    { t: 'mel', inst: 'violin', bar: 8, vel: 104, dbl: [['flute', 1, 0.22], ['voice', -1, 0.35]],
      notes: 'F#5:2 A5:2 C#6:2 A5:2 B5:1 A5:1 G5:2 A5:2 E5:2 F#5:2 D5:2 B4:2 G5:2 F#5:2 E5:2 C#5:2 D5:4' },
    { t: 'pad', inst: 'choir', from: 8, to: 16, oct: 1, vel: 66 },
    { t: 'hit', inst: 'timpani', key: 38, from: 0, to: 16, beats: [0, 2], vel: 96 },
    { t: 'hit', inst: 'drums', key: 38, from: 0, to: 16, beats: [1, 3, 3.5], vel: 66 },
    { t: 'hit', inst: 'drums', key: 57, from: 0, to: 16, beats: [0], every: 4, vel: 92, dur: 3 },
    { t: 'hit', inst: 'drums', key: 38, from: 15, to: 16, beats: [2, 2.25, 2.5, 2.75, 3, 3.25, 3.5, 3.75], vel: 74 },
  ] };

// ---------------- ORBIS TERRARUM: an island above the Storm (2026-11-15) ----------------
// F major 3/4, calm and warm: a gentle harp, soft strings, a flute melody, a far choir.
// Peace at last - with a little mystery (a borrowed D-flat chord).
PIECES.story_orbis = { bpm: 70, meter: 3, rev: 0.45,
  chords: 'F F Dm Bb F C Db C  F Am Bb Gm F Dm C F',
  parts: [
    { t: 'arp', inst: 'harp', from: 0, to: 16, pat: [[0, 0, 1], [1, 2, 1], [2, 4, 1]], oct: 1, vel: 54 },
    { t: 'pad', inst: 'slowstrings', from: 0, to: 16, vel: 46 },
    { t: 'bass', inst: 'contrabass', from: 0, to: 16, pat: [[0, 3]], vel: 52 },
    { t: 'mel', inst: 'flute', bar: 0, vel: 86, dbl: [['clarinet', -1, 0.25]],
      notes: 'C5:2 F5:1 A5:3 A5:2 F5:1 D5:3 C5:2 F5:1 E5:2 G5:1 F5:2 Ab5:1 G5:3' },
    { t: 'pad', inst: 'oohs', from: 8, to: 16, oct: 1, vel: 50 },
    { t: 'mel', inst: 'violin', bar: 8, vel: 84, dbl: [['celesta', 1, 0.2], ['voice', -1, 0.3]],
      notes: 'A5:2 C6:1 C6:2 A5:1 Bb5:2 D6:1 G5:3 A5:2 F5:1 F5:2 D5:1 E5:2 G5:1 F5:3' },
    { t: 'hit', inst: 'bells', key: 77, from: 0, to: 16, beats: [0], every: 4, vel: 46, dur: 3 },
  ] };

// ---------------- THE STORM HAND: the Storm reaches into the mountain (2026-11-15) ----------------
// E minor 4/4, heavy and huge: organ, choir, low brass theme, pounding timpani + taiko, thunder.
PIECES.boss_storm_hand = { bpm: 128, meter: 4,
  chords: 'Em Em C C Am Am B B  Em G C D Am C B B',
  parts: [
    { t: 'ost', inst: 'strings', from: 0, to: 16, rel: [0, 0, 12, 0, 7, 0, 12, 10], step: 0.5, vel: 88 },
    { t: 'bass', inst: 'contrabass', from: 0, to: 16, pat: [[0, 1.5], [1.5, 0.5], [2, 2]], vel: 100 },
    { t: 'pad', inst: 'organ', from: 0, to: 16, oct: -1, vel: 56 },
    { t: 'mel', inst: 'trombone', bar: 0, vel: 112, dbl: [['tuba', -1, 0.35], ['euphonium', 0, 0.4]],
      notes: 'E4:3 B3:1 E4:2 G4:2 G4:3 E4:1 C4:4 A3:2 C4:2 E4:3 D4:1 D#4:4 F#4:4' },
    { t: 'pad', inst: 'choir', from: 8, to: 16, oct: 1, vel: 76 },
    { t: 'mel', inst: 'horn', bar: 8, vel: 108, dbl: [['trumpet', 0, 0.3], ['voice', -1, 0.45]],
      notes: 'B4:2 E5:2 D5:2 B4:2 C5:2 E5:2 F#5:2 D5:2 E5:2 C5:2 E5:2 G5:2 F#5:4 D#5:4' },
    { t: 'hit', inst: 'timpani', key: 40, from: 0, to: 16, beats: [0, 1.5, 2], vel: 112 },
    { t: 'hit', inst: 'taiko', key: 45, from: 0, to: 16, beats: [3, 3.5], vel: 98 },
    { t: 'hit', inst: 'drums', key: 57, from: 0, to: 16, beats: [0], every: 4, vel: 104, dur: 3 },
    { t: 'hit', inst: 'drums', key: 59, from: 0, to: 16, beats: [2], every: 2, vel: 86, dur: 3 },
    { t: 'hit', inst: 'drums', key: 38, from: 7, to: 8, beats: [2, 2.5, 3, 3.25, 3.5, 3.75], vel: 82 },
    { t: 'hit', inst: 'drums', key: 38, from: 15, to: 16, beats: [2, 2.5, 3, 3.25, 3.5, 3.75], vel: 82 },
    { t: 'hit', inst: 'bells', key: 52, from: 0, to: 16, beats: [0], every: 2, vel: 76, dur: 3 },
  ] };

// ---------------- THE ABANDONED TOWN: 500 years behind a wooden wall (2026-11-21) ----------------
// G major 3/4, a small-town folk waltz: nylon guitar, a flute tune, then a violin - warm, a little lonely.
// A bell on every 4th bar: the morning prayer to the Sun.
PIECES.story_abandoned_town = { bpm: 84, meter: 3, rev: 0.35,
  chords: 'G Em C D G Em Am D  G Bm C G Am Em D D',
  parts: [
    { t: 'arp', inst: 'guitar', from: 0, to: 16, pat: [[0, 0, 1], [1, 1, 1], [2, 2, 1]], vel: 60 },
    { t: 'bass', inst: 'contrabass', from: 0, to: 16, pat: [[0, 3]], vel: 54 },
    { t: 'pad', inst: 'slowstrings', from: 4, to: 16, vel: 42 },
    { t: 'mel', inst: 'flute', bar: 0, vel: 88, dbl: [['clarinet', -1, 0.25]],
      notes: 'D5:2 B4:1 G4:2 A4:1 B4:2 G4:1 E4:3 C5:2 E5:1 D5:2 C5:1 B4:2 A4:1 F#4:3' },
    { t: 'mel', inst: 'violin', bar: 8, vel: 84, dbl: [['celesta', 1, 0.15]],
      notes: 'B4:2 D5:1 G5:2 F#5:1 E5:2 D5:1 B4:3 C5:2 B4:1 A4:2 G4:1 A4:2 B4:1 A4:3' },
    { t: 'pad', inst: 'oohs', from: 12, to: 16, oct: 1, vel: 40 },
    { t: 'hit', inst: 'bells', key: 79, from: 0, to: 16, beats: [0], every: 4, vel: 42, dur: 3 },
  ] };

// ---------------- THE NIGHTMARE'S CAVE: he is only sleeping (2026-11-21) ----------------
// D minor 4/4, slow dread: low strings, a cello line, a far choir, a tolling bell, and a timpani
// HEARTBEAT (something very big, breathing in the dark). Also the burning town ("woke").
PIECES.story_nightmare_cave = { bpm: 60, meter: 4, rev: 0.55,
  chords: 'Dm Dm Bb Bb Gm Gm A A  Dm F Bb Gm Eb Eb A A',
  parts: [
    { t: 'pad', inst: 'slowstrings', from: 0, to: 16, oct: -1, vel: 52 },
    { t: 'bass', inst: 'contrabass', from: 0, to: 16, pat: [[0, 4]], vel: 60 },
    { t: 'hit', inst: 'timpani', key: 38, from: 0, to: 16, beats: [0, 0.5], vel: 72 },
    { t: 'arp', inst: 'harp', from: 4, to: 16, pat: [[0, 0, 1], [1, 2, 1], [2, 1, 1], [3, 2, 1]], vel: 40 },
    { t: 'mel', inst: 'cello', bar: 0, oct: -1, vel: 90,
      notes: 'D4:3 E4:1 F4:4 D4:2 C4:2 Bb3:4 G3:3 A3:1 Bb3:2 D4:2 C#4:4 r:4' },
    { t: 'pad', inst: 'oohs', from: 8, to: 16, oct: 1, vel: 46 },
    { t: 'mel', inst: 'violin', bar: 8, vel: 78, dbl: [['voice', -1, 0.3]],
      notes: 'A5:4 F5:2 D5:2 D6:4 Bb5:4 G5:3 A5:1 Bb5:4 G5:2 Eb5:2 C#5:4' },
    { t: 'hit', inst: 'bells', key: 50, from: 0, to: 16, beats: [0], every: 4, vel: 50, dur: 4 },
  ] };

// ---------------- MADNESS: hell, chains, something giggling (2026-11-21, made DARKER on request) ----------------
// C minor 4/4, SLOW and heavy: a grinding low drone (organ + contrabass + tuba), cellos crawling
// chromatically, a low choir in half-step clusters, a heartbeat taiko, a funeral bell, and a
// music box playing a wrong lullaby far away. (In the game it is also slowed, muffled and dirtied.)
PIECES.madness_level = { bpm: 66, meter: 4, rev: 0.6,
  chords: 'Cm Cm Db Db Cm Cm Bdim Bdim  Cm Ab Db Bdim Cm Gb Db Cm',
  parts: [
    { t: 'pad', inst: 'organ', from: 0, to: 16, oct: -2, vel: 66 },
    { t: 'bass', inst: 'contrabass', from: 0, to: 16, pat: [[0, 4]], oct: -1, vel: 100 },
    { t: 'bass', inst: 'tuba', from: 0, to: 16, pat: [[0, 2], [2, 2]], oct: -1, vel: 76 },
    { t: 'mel', inst: 'cello', bar: 0, oct: -1, vel: 96,
      notes: 'C3:4 Db3:4 C3:3 B2:1 Db3:4 C3:2 B2:2 Bb2:4 B2:4 C3:4 Ab2:4 Db3:4 B2:2 C3:2 C3:4 Gb2:4 Db3:4 C3:8' },
    { t: 'pad', inst: 'choir', from: 4, to: 16, oct: -1, vel: 64 },
    { t: 'mel', inst: 'oohs', bar: 8, oct: -1, vel: 70, notes: 'G4:4 Ab4:4 G4:4 F#4:4 G4:4 Db4:4 G4:4 C4:4' },
    { t: 'mel', inst: 'celesta', bar: 8, oct: 0, vel: 44,
      notes: 'G5:1 Eb5:1 C5:1 r:1 Gb5:1 Eb5:1 C5:2 Ab5:1 G5:1 Db5:2 r:4 G5:1 Eb5:1 B4:2 Db5:1 C5:3 r:8' },
    { t: 'hit', inst: 'taiko', key: 41, from: 0, to: 16, beats: [0, 0.5], vel: 96 },
    { t: 'hit', inst: 'timpani', key: 36, from: 0, to: 16, beats: [2], vel: 84 },
    { t: 'hit', inst: 'bells', key: 43, from: 0, to: 16, beats: [0], every: 2, vel: 72, dur: 6 },
    { t: 'hit', inst: 'drums', key: 57, from: 0, to: 16, beats: [0], every: 8, vel: 70, dur: 6 },
  ] };

// ---------------- THE XX0XN: the dance party (2026-11-21, made DARKER on request) ----------------
// C minor 4/4, heavy and low: sawing spiccato in the bass register, brass stabs a tritone apart like
// the chainsaw, pounding drums - and the "dance party": a crooked waltz on a detuned harpsichord.
PIECES.boss_xx0xn = { bpm: 132, meter: 4, rev: 0.35,
  chords: 'Cm Cm Gb Gb Cm Cm Db Db  Cm Ab Gb Bdim Cm Db Gb C',
  parts: [
    { t: 'ost', inst: 'strings', from: 0, to: 16, rel: [0, 0, 6, 0, 1, 0, 6, 1], step: 0.5, oct: -1, vel: 96 },
    { t: 'bass', inst: 'contrabass', from: 0, to: 16, pat: [[0, 0.5], [0.5, 0.5], [1.5, 0.5], [2, 0.5], [3, 0.5], [3.5, 0.5]], oct: -1, vel: 108 },
    { t: 'pad', inst: 'organ', from: 0, to: 16, oct: -2, vel: 60 },
    { t: 'mel', inst: 'trombone', bar: 0, oct: -1, vel: 118, dbl: [['tuba', -1, 0.5]],
      notes: 'C4:0.5 r:0.5 Gb3:0.5 C4:0.5 r:2 C4:0.5 r:0.5 Gb3:0.5 Db4:0.5 C4:2 Gb4:1 F4:1 Db4:1 C4:1 Gb3:4 C4:1 Db4:1 Gb4:1 C5:1 B4:2 Gb4:2 Db4:1 C4:1 Gb3:1 Db4:1 C4:4' },
    { t: 'mel', inst: 'harpsichord', bar: 8, oct: -1, vel: 96,
      notes: 'C5:1 Eb5:1 Gb5:1 C5:1 Db5:2 C5:1 B4:1 C5:1 Gb5:1 Eb5:1 Db5:1 C5:3 B4:1 Gb4:1 C5:1 Db5:1 Gb5:1 G5:2 Gb5:2 Db5:1 C5:1 B4:1 Gb4:1 C5:4' },
    { t: 'pad', inst: 'choir', from: 8, to: 16, oct: -1, vel: 84 },
    { t: 'hit', inst: 'drums', key: 35, from: 0, to: 16, beats: [0, 0.5, 1.5, 2, 2.5, 3.5], vel: 112 },
    { t: 'hit', inst: 'drums', key: 38, from: 0, to: 16, beats: [1, 3], vel: 98 },
    { t: 'hit', inst: 'taiko', key: 41, from: 0, to: 16, beats: [0, 2], vel: 104 },
    { t: 'hit', inst: 'timpani', key: 36, from: 0, to: 16, beats: [0, 2.5], vel: 100 },
    { t: 'hit', inst: 'bells', key: 43, from: 0, to: 16, beats: [0], every: 4, vel: 70, dur: 5 },
  ] };

// ================= THE HUNT OF A NIGHTMARE (levels 82-110, 2026-11-22): "custom music, lots of violins" =================
// THE ROCKY LANDS / THE TENTS: a minor circus waltz - violin over tremolo strings, harp, pizzicato; the Troupe's accordion joins.
PIECES.story_hunt = { bpm: 96, meter: 3, rev: 0.4,
  chords: 'Dm Dm Gm Gm A A Dm Dm  Bb Bb Gm Gm Dm A Dm Dm',
  parts: [
    { t: 'pad', inst: 'tremolo', from: 0, to: 16, oct: -1, vel: 48 },
    { t: 'bass', inst: 'pizz', from: 0, to: 16, pat: [[0, 1], [2, 1]], vel: 70 },
    { t: 'arp', inst: 'harp', from: 0, to: 16, pat: [[0, 0, 1], [1, 1, 1], [2, 2, 1]], vel: 40 },
    { t: 'mel', inst: 'violin', bar: 0, vel: 96,
      notes: 'D5:1 F5:1 A5:1 A5:2 G5:1 G5:1 Bb5:1 D6:1 D6:2 C6:1 C#6:1 E6:1 A5:1 G5:1 F5:1 E5:1 D5:2 A4:1 D5:3' },
    { t: 'pad', inst: 'accordion', from: 8, to: 16, vel: 40 },
    { t: 'mel', inst: 'violin', bar: 8, vel: 100, dbl: [['fiddle', -1, 0.3]],
      notes: 'F5:1 Bb5:1 D6:1 D6:1 C6:1 Bb5:1 Bb5:1 G5:1 D5:1 G5:2 A5:1 F5:1 E5:1 D5:1 E5:1 C#5:1 A4:1 D5:2 F5:1 D5:3' },
    { t: 'hit', inst: 'timpani', key: 38, from: 0, to: 16, beats: [0], every: 2, vel: 58 },
  ] };

// THE TROUPE'S JESTER: a fast circus galop gone wrong - violin + xylophone, spiccato strings, snare + cymbals.
PIECES.boss_jester = { bpm: 160, meter: 4,
  chords: 'Dm A Dm A Gm Dm A Dm  Bb F Gm Dm Gm A Dm A',
  parts: [
    { t: 'ost', inst: 'strings', from: 0, to: 16, rel: [0, 7, 12, 7], step: 0.5, vel: 84 },
    { t: 'bass', inst: 'contrabass', from: 0, to: 16, pat: [[0, 1], [2, 1]], vel: 96 },
    { t: 'mel', inst: 'violin', bar: 0, vel: 108, dbl: [['piccolo', 1, 0.25]],
      notes: 'A5:0.5 G#5:0.5 A5:0.5 D6:0.5 A5:1 F5:1 E5:0.5 F5:0.5 G5:0.5 A5:0.5 E5:2 A5:0.5 G#5:0.5 A5:0.5 D6:0.5 A5:1 F5:1 C#6:1 B5:0.5 A5:0.5 G5:1 E5:1 G5:0.5 A5:0.5 Bb5:1 D6:1 Bb5:1 A5:1 F5:1 D5:2 E5:0.5 F5:0.5 G5:0.5 E5:0.5 C#5:1 A4:1 D5:2 r:2' },
    { t: 'mel', inst: 'xylophone', bar: 8, vel: 100, dbl: [['violin', 0, 0.6]],
      notes: 'D6:0.5 F6:0.5 D6:0.5 Bb5:0.5 F5:2 C6:0.5 A5:0.5 F5:0.5 A5:0.5 C6:2 Bb5:0.5 G5:0.5 D5:0.5 G5:0.5 Bb5:2 A5:1 F5:1 D5:2 G5:1 Bb5:1 D6:1 G5:1 A5:1 C#6:1 E6:2 D6:1 A5:1 F5:1 D5:1 E5:1 C#5:1 A4:2' },
    { t: 'hit', inst: 'timpani', key: 40, from: 0, to: 16, beats: [0, 2], vel: 100 },
    { t: 'hit', inst: 'drums', key: 38, from: 0, to: 16, beats: [1, 3], vel: 80 },
    { t: 'hit', inst: 'drums', key: 49, from: 0, to: 16, beats: [0], every: 4, vel: 90, dur: 3 },
  ] };

// MUSICIAN OF NIGHTMARES: a menacing tango - the ACCORDION leads, then the violins take it from him.
PIECES.boss_musician = { bpm: 112, meter: 4,
  chords: 'Am Am Dm Dm E E Am Am  F F Dm Dm E E Am E',
  parts: [
    { t: 'pad', inst: 'tremolo', from: 0, to: 16, oct: -1, vel: 54 },
    { t: 'bass', inst: 'pizz', from: 0, to: 16, pat: [[0, 1.5], [1.5, 0.5], [2, 1], [3, 1]], vel: 92 },
    { t: 'mel', inst: 'accordion', bar: 0, vel: 104,
      notes: 'A4:1.5 B4:0.5 C5:1 E5:1 E5:2 D5:1 C5:1 D5:1.5 E5:0.5 F5:1 A5:1 A5:2 G5:1 F5:1 G#5:1 B5:1 E5:1 D5:1 C5:1 B4:1 G#4:2 A4:1 C5:1 E5:1 A5:1 A5:4' },
    { t: 'mel', inst: 'violin', bar: 8, vel: 108, dbl: [['accordion', -1, 0.45], ['violin', 1, 0.25]],
      notes: 'C6:1.5 B5:0.5 A5:1 F5:1 A5:2 C6:2 F5:1.5 E5:0.5 D5:1 F5:1 A5:4 G#5:1 A5:1 B5:1 D6:1 E6:2 B5:2 A5:1 E5:1 C5:1 E5:1 G#5:4' },
    { t: 'hit', inst: 'timpani', key: 40, from: 0, to: 16, beats: [0, 1.5], vel: 96 },
    { t: 'hit', inst: 'castanets', key: 85, from: 8, to: 16, beats: [0, 0.5, 1.5, 2, 3], vel: 70 },
  ] };

// HEAD HEAVY NIGHTMARE GUARDS: a heavy march - low brass and taiko, then the violins scream above it.
PIECES.boss_head_guards = { bpm: 100, meter: 4,
  chords: 'Cm Cm Ab Ab Fm Fm G G  Cm Eb Ab G Fm Ab G G',
  parts: [
    { t: 'ost', inst: 'strings', from: 0, to: 16, rel: [0, 0, 0, 12, 0, 0, 7, 0], step: 0.5, oct: -1, vel: 90 },
    { t: 'bass', inst: 'contrabass', from: 0, to: 16, pat: [[0, 2], [2, 2]], vel: 100 },
    { t: 'mel', inst: 'trombone', bar: 0, vel: 112, dbl: [['tuba', -1, 0.4], ['horn', 0, 0.35]],
      notes: 'C4:2 G3:1 C4:1 Eb4:3 D4:1 C4:2 Ab3:2 C4:4 F4:2 Eb4:1 D4:1 C4:2 Ab3:2 B3:2 D4:2 G3:4' },
    { t: 'pad', inst: 'choir', from: 8, to: 16, vel: 60 },
    { t: 'mel', inst: 'violin', bar: 8, vel: 112, dbl: [['violin', -1, 0.5], ['fiddle', 0, 0.25]],
      notes: 'G5:1 C6:1 Eb6:1 D6:1 Bb5:2 G5:2 C6:1 Eb6:1 Ab6:1 G6:1 G6:2 D6:2 F6:1 Eb6:1 D6:1 C6:1 Eb6:2 Ab5:2 B5:1 D6:1 G6:1 F6:1 D6:4' },
    { t: 'hit', inst: 'taiko', key: 45, from: 0, to: 16, beats: [0, 2], vel: 110 },
    { t: 'hit', inst: 'timpani', key: 36, from: 0, to: 16, beats: [0, 1.5, 2], vel: 104 },
    { t: 'hit', inst: 'drums', key: 38, from: 0, to: 16, beats: [1, 3], vel: 76 },
  ] };

// THE NIGHTMARE LORD: an elegant, fast villain's waltz - a virtuoso violin, harpsichord, strings, a choir later.
PIECES.boss_nightmare_lord = { bpm: 150, meter: 3,
  chords: 'Em Em Am Am B B Em Em  C C Am Am D B Em B',
  parts: [
    { t: 'pad', inst: 'strings', from: 0, to: 16, oct: -1, vel: 62 },
    { t: 'bass', inst: 'cello', from: 0, to: 16, pat: [[0, 1]], vel: 92 },
    { t: 'arp', inst: 'harpsichord', from: 0, to: 16, pat: [[0, 0, 1], [1, 1, 1], [2, 2, 1]], vel: 54 },
    { t: 'mel', inst: 'violin', bar: 0, vel: 110,
      notes: 'B5:1 E6:1 G6:1 F#6:2 E6:1 C6:1 E6:1 A6:1 G6:2 F#6:1 D#6:1 F#6:1 B6:1 A6:1 G6:1 F#6:1 E6:2 B5:1 E6:3' },
    { t: 'pad', inst: 'choir', from: 8, to: 16, oct: 0, vel: 58 },
    { t: 'mel', inst: 'violin', bar: 8, vel: 112, dbl: [['violin', -1, 0.45], ['fiddle', 0, 0.2]],
      notes: 'G6:1 E6:1 C6:1 E6:2 G6:1 A6:1 E6:1 C6:1 A5:2 C6:1 A5:1 D6:1 F#6:1 D#6:2 B5:1 E6:1 G6:1 B6:1 B6:3' },
    { t: 'hit', inst: 'timpani', key: 40, from: 0, to: 16, beats: [0], vel: 92 },
    { t: 'hit', inst: 'bells', key: 64, from: 0, to: 16, beats: [0], every: 4, vel: 56, dur: 3 },
  ] };

// THE NIGHTMARE'S LORD: the suit is off - brutal brass, hammering strings, drums, shrieking violins.
PIECES.boss_nightmares_lord = { bpm: 138, meter: 4,
  chords: 'Em Em C C D D B B  Em Em C C Am B Em B',
  parts: [
    { t: 'ost', inst: 'strings', from: 0, to: 16, rel: [0, 0, 12, 0, 0, 0, 12, 7], step: 0.5, vel: 92 },
    { t: 'bass', inst: 'contrabass', from: 0, to: 16, pat: [[0, 1.5], [1.5, 0.5], [2, 2]], vel: 104 },
    { t: 'pad', inst: 'organ', from: 0, to: 16, oct: -1, vel: 50 },
    { t: 'mel', inst: 'horn', bar: 0, vel: 112, dbl: [['trombone', -1, 0.5], ['tuba', -2, 0.3]],
      notes: 'E4:2 E4:1 G4:1 B4:3 A4:1 G4:2 E4:1 C4:1 E4:4 F#4:2 D4:1 F#4:1 A4:3 G4:1 F#4:2 D#4:2 B3:4' },
    { t: 'mel', inst: 'violin', bar: 8, vel: 116, dbl: [['violin', -1, 0.5], ['fiddle', 0, 0.3]],
      notes: 'B5:0.5 E6:0.5 G6:1 F#6:1 E6:1 B6:4 C6:0.5 E6:0.5 G6:1 E6:1 C6:1 G5:4 A5:1 C6:1 E6:1 A6:1 F#6:2 D#6:2 E6:1 B5:1 G5:1 E5:1 D#5:4' },
    { t: 'hit', inst: 'taiko', key: 45, from: 0, to: 16, beats: [0, 1.5, 2], vel: 112 },
    { t: 'hit', inst: 'drums', key: 38, from: 0, to: 16, beats: [1, 3], vel: 90 },
    { t: 'hit', inst: 'drums', key: 57, from: 0, to: 16, beats: [0], every: 4, vel: 100, dur: 3 },
  ] };

// THE TROUPE'S HEART: the finale - a HEARTBEAT on the timpani (ba-dum), organ, choir, and every violin at once.
PIECES.boss_troupe_heart = { bpm: 120, meter: 4, rev: 0.45,
  chords: 'Cm Cm Ab Ab Bb Bb G G  Cm Ab Fm Bb Eb Ab G G',
  parts: [
    { t: 'pad', inst: 'tremolo', from: 0, to: 16, oct: -1, vel: 58 },
    { t: 'pad', inst: 'organ', from: 0, to: 16, oct: -1, vel: 54 },
    { t: 'bass', inst: 'contrabass', from: 0, to: 16, pat: [[0, 2], [2, 2]], vel: 96 },
    { t: 'hit', inst: 'timpani', key: 36, from: 0, to: 16, beats: [0, 0.5, 2, 2.5], vel: 116 },
    { t: 'mel', inst: 'violin', bar: 0, vel: 108, dbl: [['voice', -1, 0.35], ['violin', -1, 0.4]],
      notes: 'G5:2 C6:2 Eb6:3 D6:1 C6:2 Ab5:2 Eb5:4 F5:2 Bb5:2 D6:3 C6:1 B5:2 D6:2 G5:4' },
    { t: 'pad', inst: 'choir', from: 8, to: 16, oct: 1, vel: 68 },
    { t: 'mel', inst: 'violin', bar: 8, vel: 116, dbl: [['trumpet', -1, 0.3], ['violin', -1, 0.5], ['fiddle', 0, 0.25]],
      notes: 'C6:1 Eb6:1 G6:1 Eb6:1 Ab6:2 G6:2 F6:1 Ab6:1 C7:1 Ab6:1 Bb6:4 G6:1 Eb6:1 Bb5:1 G6:1 Ab6:2 C6:2 B5:1 D6:1 G6:1 F6:1 D6:4' },
    { t: 'hit', inst: 'drums', key: 57, from: 8, to: 16, beats: [0], every: 2, vel: 96, dur: 3 },
    { t: 'hit', inst: 'bells', key: 60, from: 0, to: 16, beats: [0], every: 4, vel: 60, dur: 4 },
  ] };

// THE TRUE HUNT (levels 111-138): a hunting march across a shaking world - horn calls over driving
// spiccato strings, taiko + snare; the strings and trumpets take the tune when the choir comes in.
PIECES.story_true_hunt = { bpm: 132, meter: 4, rev: 0.35,
  chords: 'Em D C Am D Em B7 Em  Em D G Em Am C B Em',
  parts: [
    { t: 'ost', inst: 'strings', from: 0, to: 16, rel: [0, 0, 7, 0, 12, 0, 7, 0], step: 0.5, vel: 78 },
    { t: 'bass', inst: 'contrabass', from: 0, to: 16, pat: [[0, 1], [1.5, 0.5], [2, 1], [3, 1]], vel: 90 },
    { t: 'hit', inst: 'taiko', key: 45, from: 0, to: 16, beats: [0, 2.5], vel: 96 },
    { t: 'hit', inst: 'drums', key: 38, from: 0, to: 16, beats: [1, 3], vel: 62 },
    { t: 'mel', inst: 'horn', bar: 0, vel: 104, dbl: [['trombone', -1, 0.35]],
      notes: 'E5:1.5 B4:0.5 E5:1 G5:1 F#5:2 E5:1 D5:1 C5:1.5 D5:0.5 E5:1 G5:1 A5:4 D5:1.5 A4:0.5 D5:1 F#5:1 E5:2 D5:2 B4:1 D#5:1 F#5:1 A5:1 B5:4' },
    { t: 'pad', inst: 'choir', from: 8, to: 16, vel: 60 },
    { t: 'mel', inst: 'violin', bar: 8, vel: 108, dbl: [['trumpet', 0, 0.35], ['violin', -1, 0.4]],
      notes: 'B5:1 A5:1 G5:1 E5:1 F#5:2 D5:2 G5:1 F#5:1 E5:1 D5:1 B4:4 A4:1 C5:1 E5:1 A5:1 G5:2 E5:2 F#5:1 D#5:1 B4:1 D#5:1 E5:4' },
    { t: 'hit', inst: 'drums', key: 57, from: 8, to: 16, beats: [0], every: 4, vel: 84, dur: 3 },
  ] };

// THE NIGHTMARE MONSTROSITY (level 138): a stone golem stomping - low brass + tuba on a limping beat,
// organ, heavy timpani; the strings and voices scream the tune in the second half.
PIECES.boss_monstrosity = { bpm: 104, meter: 4, rev: 0.45,
  chords: 'C#m C#m A A F#m F#m G# G#  C#m G# A G# F#m C#m G# G#',
  parts: [
    { t: 'pad', inst: 'organ', from: 0, to: 16, oct: -1, vel: 54 },
    { t: 'pad', inst: 'tremolo', from: 0, to: 16, oct: -1, vel: 50 },
    { t: 'bass', inst: 'tuba', from: 0, to: 16, pat: [[0, 1.5], [1.5, 0.5], [2, 2]], vel: 98 },
    { t: 'hit', inst: 'timpani', key: 36, from: 0, to: 16, beats: [0, 1.5, 2], vel: 118 },
    { t: 'mel', inst: 'trombone', bar: 0, vel: 110, dbl: [['tuba', -1, 0.4], ['horn', 0, 0.3]],
      notes: 'C#4:2 E4:1 D#4:1 C#4:2 G#3:2 A3:1 B3:1 C#4:1 E4:1 A4:4 F#4:2 A4:1 G#4:1 F#4:2 C#4:2 G#4:2 F#4:1 E4:1 D#4:2 C4:2' },
    { t: 'pad', inst: 'choir', from: 8, to: 16, oct: 1, vel: 66 },
    { t: 'mel', inst: 'violin', bar: 8, vel: 114, dbl: [['oohs', -1, 0.4], ['trumpet', -1, 0.3]],
      notes: 'C#6:1 E6:1 G#6:2 F#6:1 E6:1 D#6:2 C#6:1 E6:1 A6:2 G#6:4 F#6:1 A6:1 C#7:2 B6:1 A6:1 G#6:2 F#6:2 E6:2 D#6:4' },
    { t: 'hit', inst: 'drums', key: 57, from: 0, to: 16, beats: [0], every: 4, vel: 92, dur: 3 },
  ] };

// THE LAST STRETCH (levels 139-142): three travellers on an open road, the Storm behind them - a walking
// harp and cello tune in D, the violin answers over slow strings; drums only when the sky starts to rumble.
PIECES.story_last_stretch = { bpm: 100, meter: 4, rev: 0.35,
  chords: 'D A Bm G D A G A  Bm G D A Bm G Em F#',
  parts: [
    { t: 'arp', inst: 'harp', from: 0, to: 16, pat: [[0, 0, 1], [1, 1, 1], [2, 2, 1], [3, 1, 1]], oct: 1, vel: 60 },
    { t: 'bass', inst: 'contrabass', from: 0, to: 16, pat: [[0, 2], [2, 2]], vel: 70 },
    { t: 'mel', inst: 'cello', bar: 0, vel: 92,
      notes: 'D4:1.5 E4:0.5 F#4:1 A4:1 B4:2 A4:2 F#4:1 E4:1 D4:1 E4:1 F#4:4 G4:1.5 F#4:0.5 E4:1 D4:1 B3:2 D4:2 E4:1 F#4:1 G4:1 E4:1 A4:4' },
    { t: 'pad', inst: 'slowstrings', from: 8, to: 16, vel: 56 },
    { t: 'mel', inst: 'violin', bar: 8, vel: 98, dbl: [['horn', -1, 0.3]],
      notes: 'B4:1.5 C#5:0.5 D5:1 F#5:1 E5:2 D5:2 C#5:1 D5:1 E5:1 F#5:1 A5:4 G5:1.5 F#5:0.5 E5:1 D5:1 E5:2 G5:2 F#5:1 E5:1 D5:1 C#5:1 C#5:4' },
    { t: 'hit', inst: 'taiko', key: 45, from: 8, to: 16, beats: [0, 2.5], vel: 80 },
    { t: 'pad', inst: 'choir', from: 12, to: 16, vel: 52 },
  ] };

// THE ARCHITECT'S SOUL (levels 143-147): inside himself - tremolo strings in the dark, a slow harp,
// a wordless voice; the violin takes the tune when he goes deeper. Soft timpani like a heartbeat.
PIECES.story_soul = { bpm: 70, meter: 4, rev: 0.6,
  chords: 'Am F Dm E  Am F G E  Am C Dm E  F Dm E E',
  parts: [
    { t: 'pad', inst: 'tremolo', from: 0, to: 16, oct: -1, vel: 46 },
    { t: 'arp', inst: 'harp', from: 0, to: 16, pat: [[0, 0, 1], [1, 2, 1], [2, 1, 1], [3, 2, 1]], oct: 1, vel: 50 },
    { t: 'bass', inst: 'contrabass', from: 0, to: 16, pat: [[0, 4]], vel: 55 },
    { t: 'mel', inst: 'oohs', bar: 0, vel: 84,
      notes: 'A4:3 B4:1 C5:2 A4:2 D5:3 C5:1 B4:4 A4:3 B4:1 C5:2 E5:2 D5:2 B4:2 G#4:4' },
    { t: 'mel', inst: 'violin', bar: 8, vel: 90,
      notes: 'E5:3 D5:1 C5:2 E5:2 F5:3 E5:1 D5:4 C5:3 B4:1 A4:2 C5:2 B4:2 G#4:2 E4:4' },
    { t: 'hit', inst: 'timpani', key: 40, from: 0, to: 16, beats: [0, 0.6], vel: 62 },
  ] };

// THE HOLLOW ARCHITECT (level 147): his own face, every weakness at once - driving spiccato strings,
// taiko + snare, a trumpet tune doubled by trombones; the choir and violins scream it back in the second half.
PIECES.boss_hollow_architect = { bpm: 148, meter: 4, rev: 0.4,
  chords: 'Dm Dm Bb C Dm Dm Gm A  Dm F Bb C Gm Bb A A',
  parts: [
    { t: 'ost', inst: 'strings', from: 0, to: 16, rel: [0, 0, 12, 0, 7, 0, 12, 7], step: 0.5, vel: 80 },
    { t: 'bass', inst: 'contrabass', from: 0, to: 16, pat: [[0, 0.5], [0.5, 0.5], [1.5, 0.5], [2, 1], [3, 1]], vel: 92 },
    { t: 'hit', inst: 'taiko', key: 45, from: 0, to: 16, beats: [0, 1.5, 2.5], vel: 100 },
    { t: 'hit', inst: 'drums', key: 38, from: 0, to: 16, beats: [1, 3], vel: 70 },
    { t: 'mel', inst: 'trumpet', bar: 0, vel: 106, dbl: [['trombone', -1, 0.35]],
      notes: 'D5:1 A4:1 D5:1 F5:1 E5:2 D5:2 F5:1 E5:1 D5:1 C5:1 D5:4 D5:1 F5:1 A5:1 G5:1 F5:2 D5:2 G5:1 F5:1 E5:1 D5:1 C#5:4' },
    { t: 'pad', inst: 'choir', from: 8, to: 16, vel: 64 },
    { t: 'mel', inst: 'violin', bar: 8, vel: 110, dbl: [['violin', -1, 0.4]],
      notes: 'A5:1 G5:1 F5:1 E5:1 F5:2 A5:2 A#5:1 A5:1 G5:1 F5:1 G5:4 A#5:1 A5:1 G5:1 F5:1 D5:2 F5:2 E5:1 F5:1 G5:1 E5:1 A5:4' },
    { t: 'hit', inst: 'drums', key: 57, from: 0, to: 16, beats: [0], every: 4, vel: 86, dur: 3 },
  ] };

// THE NEED FOR FREEDOM (levels 149-158): sneaking through the Storm - pizzicato bass on its toes,
// a low tremolo, a muted clarinet that keeps its head down; a celesta glints like a keycard.
PIECES.story_freedom = { bpm: 92, meter: 4, rev: 0.45,
  chords: 'Em Em C B  Em Em Am B  Em G C B  Am C B B',
  parts: [
    { t: 'pad', inst: 'tremolo', from: 0, to: 16, oct: -1, vel: 40 },
    { t: 'bass', inst: 'pizz', from: 0, to: 16, pat: [[0, 0.5], [1, 0.5], [1.5, 0.5], [3, 0.5]], vel: 72 },
    { t: 'mel', inst: 'clarinet', bar: 0, vel: 78,
      notes: 'E4:1 r:0.5 G4:0.5 F#4:1 E4:1 B3:2 r:2 E4:1 r:0.5 G4:0.5 A4:1 B4:1 F#4:4 G4:1 r:0.5 A4:0.5 B4:1 E5:1 D#5:2 B4:2 C5:1 B4:1 A4:1 G4:1 F#4:4' },
    { t: 'arp', inst: 'celesta', from: 8, to: 16, pat: [[0.5, 3, 0.5], [2.5, 2, 0.5]], oct: 1, vel: 46 },
    { t: 'hit', inst: 'timpani', key: 40, from: 0, to: 16, beats: [0], every: 2, vel: 54 },
  ] };

// THE NEED FOR FREEDOM, COMPROMISED: they are hunting you - the same tune, fast, on spiccato strings and brass.
PIECES.story_freedom_alert = { bpm: 150, meter: 4, rev: 0.35,
  chords: 'Em Em C B  Em Em Am B  Em G C B  Am C B B',
  parts: [
    { t: 'ost', inst: 'strings', from: 0, to: 16, rel: [0, 0, 12, 0, 7, 0, 12, 7], step: 0.5, vel: 82 },
    { t: 'bass', inst: 'contrabass', from: 0, to: 16, pat: [[0, 0.5], [0.5, 0.5], [2, 0.5], [2.5, 0.5]], vel: 90 },
    { t: 'hit', inst: 'taiko', key: 45, from: 0, to: 16, beats: [0, 1.5, 2, 3.5], vel: 96 },
    { t: 'hit', inst: 'drums', key: 38, from: 0, to: 16, beats: [1, 3], vel: 70 },
    { t: 'mel', inst: 'trumpet', bar: 0, vel: 104, dbl: [['trombone', -1, 0.35]],
      notes: 'E5:1 r:0.5 G5:0.5 F#5:1 E5:1 B4:2 r:2 E5:1 r:0.5 G5:0.5 A5:1 B5:1 F#5:4 G5:1 r:0.5 A5:0.5 B5:1 E6:1 D#6:2 B5:2 C6:1 B5:1 A5:1 G5:1 F#5:4' },
  ] };

// THE MECHANISTS - the Warrior's prison fights (165-167): a grim prison-yard stomp - low brass, taiko,
// clanking metal on the off-beats, a cello riff that never lets up.
PIECES.story_mechanists = { bpm: 128, meter: 4, rev: 0.3,
  chords: 'Dm Dm Bb A  Dm Dm Gm A  Dm F Bb A  Gm Bb A A',
  parts: [
    { t: 'ost', inst: 'cello', from: 0, to: 16, rel: [0, 0, 3, 0, 5, 3, 0, -2], step: 0.5, oct: -1, vel: 84 },
    { t: 'bass', inst: 'contrabass', from: 0, to: 16, pat: [[0, 0.5], [1.5, 0.5], [2, 1], [3.5, 0.5]], vel: 88 },
    { t: 'hit', inst: 'taiko', key: 45, from: 0, to: 16, beats: [0, 2, 2.75], vel: 96 },
    { t: 'hit', inst: 'drums', key: 54, from: 0, to: 16, beats: [0.5, 1.5, 2.5, 3.5], vel: 60 },
    { t: 'mel', inst: 'trombone', bar: 0, vel: 96,
      notes: 'D4:1.5 D4:0.5 F4:1 E4:1 D4:2 r:2 D4:1.5 D4:0.5 A4:1 G4:1 F4:2 E4:2 F4:1.5 G4:0.5 A4:1 Bb4:1 A4:2 F4:2 G4:1 F4:1 E4:1 C#4:1 D4:4' },
    { t: 'pad', inst: 'strings', from: 8, to: 16, vel: 58 },
  ] };

// ==========================================================================================
// THE MECHANISTS - the TORTURE SONGS (instrumentals behind the Rhythm Maker charts, FNF style: no lead
// vocal line - the blips are the voices). Each is ONE-SHOT, exactly the chart's BPM and length, beat 0 at 0 s.
// Sections follow where the guards / the Architect have their bars.
// ==========================================================================================

// THE ELECTRIC CHAIR I (chair_1: 140 BPM, 17 bars). E minor, industrial: a buzzing synth bass, clap + kick,
// zapping saw stabs; it grows for the guards' heavy run (bars 10-11) and the shared climax (12-14).
PIECES.rhythm_chair_1 = { bpm: 140, meter: 4, rev: 0.25, oneshot: true,
  chords: 'Em Em C B  Em Em Am B  C C Em D  C B Em  Am B',
  parts: [
    { t: 'ost', inst: 'synthbass', from: 0, to: 15, rel: [0, 0, 12, 0, 0, 12, 0, 7], step: 0.5, oct: -1, vel: 92 },
    { t: 'hit', inst: 'kit', key: 36, from: 0, to: 15, beats: [0, 2], vel: 100 },
    { t: 'hit', inst: 'kit', key: 36, from: 10, to: 15, beats: [1, 3], vel: 92 },
    { t: 'hit', inst: 'kit', key: 39, from: 0, to: 15, beats: [1, 3], vel: 86 },
    { t: 'hit', inst: 'kit', key: 42, from: 2, to: 15, beats: [0.5, 1.5, 2.5, 3.5], vel: 62 },
    { t: 'hit', inst: 'kit', key: 42, from: 10, to: 15, beats: [0, 1, 2, 3, 0.75, 2.75], vel: 50 },
    { t: 'hit', inst: 'kit', key: 49, from: 0, to: 1, beats: [0], vel: 96, dur: 2 },
    { t: 'hit', inst: 'kit', key: 49, from: 10, to: 11, beats: [0], vel: 100, dur: 2 },
    { t: 'hit', inst: 'kit', key: 49, from: 12, to: 13, beats: [0], vel: 104, dur: 2 },
    { t: 'arp', inst: 'sawlead', from: 4, to: 15, pat: [[0.5, 0, 0.25], [1.5, 1, 0.25], [2.5, 2, 0.25], [3.75, 1, 0.25]], vel: 70 },
    { t: 'pad', inst: 'synthpad', from: 0, to: 17, oct: -1, vel: 52 },
    { t: 'pad', inst: 'distguitar', from: 10, to: 15, oct: -2, vel: 70 },
    { t: 'hit', inst: 'kit', key: 38, from: 9, to: 10, beats: [2, 2.5, 3, 3.25, 3.5, 3.75], vel: 84 },   // fill into the guards' run
    { t: 'hit', inst: 'kit', key: 38, from: 11, to: 12, beats: [3, 3.25, 3.5, 3.75], vel: 90 },
    { t: 'hit', inst: 'kit', key: 36, from: 15, to: 16, beats: [0], vel: 110 },
    { t: 'hit', inst: 'kit', key: 49, from: 15, to: 16, beats: [0], vel: 110, dur: 4 },
    { t: 'pad', inst: 'sweeppad', from: 15, to: 17, oct: -1, vel: 60 },
  ] };

// THE ELECTRIC CHAIR II (chair_2: 120 BPM, 28 bars). A minor, MORE POWER: a heavier groove, distorted
// guitar chugs, the Architect's long run (bars 11-19) at full force, a breakdown (bar 20), the guards'
// last assault (21-23), both of them (24), a short tail.
PIECES.rhythm_chair_2 = { bpm: 120, meter: 4, rev: 0.25, oneshot: true,
  chords: 'Am Am F G  Am Am F E  Dm Dm E Am  F G E Am  F G E Am  Dm E Am Am  F E Am Am',
  parts: [
    { t: 'ost', inst: 'synthbass', from: 0, to: 20, rel: [0, 0, 0, 12, 0, 0, 7, 10], step: 0.5, oct: -1, vel: 94 },
    { t: 'ost', inst: 'synthbass', from: 21, to: 25, rel: [0, 0, 12, 0, 0, 12, 0, 7], step: 0.5, oct: -1, vel: 98 },
    { t: 'hit', inst: 'kit', key: 36, from: 0, to: 20, beats: [0, 1.5, 2], vel: 100 },
    { t: 'hit', inst: 'kit', key: 38, from: 0, to: 20, beats: [1, 3], vel: 88 },
    { t: 'hit', inst: 'kit', key: 42, from: 0, to: 20, beats: [0.5, 1.5, 2.5, 3.5], vel: 60 },
    { t: 'hit', inst: 'kit', key: 46, from: 11, to: 20, beats: [0.5, 2.5], vel: 58 },
    { t: 'hit', inst: 'kit', key: 36, from: 21, to: 25, beats: [0, 1, 2, 3], vel: 104 },
    { t: 'hit', inst: 'kit', key: 39, from: 21, to: 25, beats: [1, 3], vel: 92 },
    { t: 'hit', inst: 'kit', key: 42, from: 21, to: 25, beats: [0.5, 1.5, 2.5, 3.5, 0.25, 2.25], vel: 56 },
    { t: 'hit', inst: 'kit', key: 49, from: 0, to: 1, beats: [0], vel: 96, dur: 2 },
    { t: 'hit', inst: 'kit', key: 49, from: 8, to: 9, beats: [0], vel: 96, dur: 2 },
    { t: 'hit', inst: 'kit', key: 49, from: 11, to: 12, beats: [0], vel: 104, dur: 2 },
    { t: 'hit', inst: 'kit', key: 49, from: 21, to: 22, beats: [0], vel: 108, dur: 2 },
    { t: 'hit', inst: 'kit', key: 38, from: 10, to: 11, beats: [2, 2.5, 3, 3.25, 3.5, 3.75], vel: 86 },
    { t: 'hit', inst: 'kit', key: 38, from: 20, to: 21, beats: [3, 3.25, 3.5, 3.75], vel: 92 },
    { t: 'ost', inst: 'distguitar', from: 11, to: 20, rel: [0, 0, 0, 0, 0, 0, 7, 5], step: 0.5, oct: -2, vel: 74 },
    { t: 'ost', inst: 'distguitar', from: 21, to: 25, rel: [0, 0, 12, 0, 0, 0, 7, 0], step: 0.5, oct: -2, vel: 78 },
    { t: 'arp', inst: 'sawlead', from: 4, to: 11, pat: [[0.5, 0, 0.25], [1.5, 2, 0.25], [2.5, 1, 0.25], [3.5, 2, 0.25]], vel: 66 },
    { t: 'pad', inst: 'synthpad', from: 0, to: 28, oct: -1, vel: 50 },
    { t: 'pad', inst: 'sweeppad', from: 20, to: 21, vel: 64 },                                          // the breakdown
    { t: 'hit', inst: 'kit', key: 36, from: 25, to: 26, beats: [0], vel: 110 },
    { t: 'hit', inst: 'kit', key: 49, from: 25, to: 26, beats: [0], vel: 110, dur: 4 },
  ] };

// THE CROSS (cross_1: 125.5 BPM, 19 bars). D minor, gothic: a church organ, a choir, tubular bells,
// timpani under the kit. Bar 3 (the guards' 28-bar flurry) explodes; the Architect's run (8-11) drives;
// a hush (16) before the last call and answer.
PIECES.rhythm_cross_1 = { bpm: 125.5, meter: 4, rev: 0.4, oneshot: true,
  chords: 'Dm Dm Bb A  Dm Gm A A  Dm F C A  Bb C Dm Dm  Gm A Dm',
  parts: [
    { t: 'pad', inst: 'churchorgan', from: 0, to: 19, oct: -1, vel: 56 },
    { t: 'pad', inst: 'choir', from: 3, to: 16, vel: 50 },
    { t: 'pad', inst: 'choir', from: 17, to: 19, vel: 56 },
    { t: 'bass', inst: 'synthbass', from: 0, to: 16, pat: [[0, 0.5], [0.75, 0.25], [1.5, 0.5], [2, 0.5], [3, 0.5], [3.5, 0.5]], vel: 90 },
    { t: 'bass', inst: 'synthbass', from: 17, to: 19, pat: [[0, 0.5], [1.5, 0.5], [2, 0.5], [3.5, 0.5]], vel: 92 },
    { t: 'hit', inst: 'kit', key: 36, from: 0, to: 16, beats: [0, 2, 2.5], vel: 98 },
    { t: 'hit', inst: 'kit', key: 38, from: 0, to: 16, beats: [1, 3], vel: 86 },
    { t: 'hit', inst: 'kit', key: 42, from: 1, to: 16, beats: [0.5, 1.5, 2.5, 3.5], vel: 58 },
    { t: 'hit', inst: 'kit', key: 36, from: 3, to: 4, beats: [0, 0.5, 1, 1.5, 2, 2.5, 3, 3.5], vel: 104 },   // the guards' flurry
    { t: 'hit', inst: 'kit', key: 38, from: 3, to: 4, beats: [0.25, 1.25, 2.25, 3.25, 3.5, 3.75], vel: 90 },
    { t: 'hit', inst: 'timpani', key: 38, from: 0, to: 19, beats: [0], vel: 84 },
    { t: 'hit', inst: 'timpani', key: 38, from: 3, to: 4, beats: [0, 1, 2, 3], vel: 92 },
    { t: 'arp', inst: 'tubular', from: 4, to: 8, pat: [[0, 2, 2], [2, 1, 2]], oct: 1, vel: 56 },
    { t: 'arp', inst: 'tubular', from: 12, to: 16, pat: [[0, 0, 2], [2, 2, 2]], oct: 1, vel: 56 },
    { t: 'ost', inst: 'strings', from: 8, to: 12, rel: [0, 7, 12, 7, 0, 7, 12, 15], step: 0.5, vel: 70 },      // the Architect's run
    { t: 'hit', inst: 'kit', key: 49, from: 0, to: 1, beats: [0], vel: 94, dur: 2 },
    { t: 'hit', inst: 'kit', key: 49, from: 3, to: 4, beats: [0], vel: 104, dur: 2 },
    { t: 'hit', inst: 'kit', key: 49, from: 8, to: 9, beats: [0], vel: 100, dur: 2 },
    { t: 'hit', inst: 'kit', key: 49, from: 17, to: 18, beats: [0], vel: 104, dur: 2 },
    { t: 'hit', inst: 'kit', key: 36, from: 17, to: 19, beats: [0, 1, 2, 3], vel: 100 },
    { t: 'hit', inst: 'kit', key: 39, from: 17, to: 19, beats: [1, 3], vel: 90 },
    { t: 'hit', inst: 'tubular', key: 62, from: 18, to: 19, beats: [3], vel: 80, dur: 4 },
  ] };

// THE RIPPING MACHINE I (rip_1: 132 BPM, 24 bars). C minor, mechanical: winch clanks (anvil-like
// xylophone + tubular hits), a grinding synth bass, strings that pull tighter. Calls and answers (0-11), the
// machine bites (11-13), the Architect's run (14-17), the guards' burst (18-19), both together (20-22), the end.
PIECES.rhythm_rip_1 = { bpm: 132, meter: 4, rev: 0.3, oneshot: true,
  chords: 'Cm Cm Ab G  Cm Cm Ab G  Fm Fm G G  Cm Ab Cm Ab  Fm G Ab G  Cm Ab G Cm',
  parts: [
    { t: 'ost', inst: 'synthbass', from: 0, to: 23, rel: [0, 0, 12, 0, 0, 7, 0, 10], step: 0.5, oct: -1, vel: 92 },
    { t: 'hit', inst: 'kit', key: 36, from: 0, to: 23, beats: [0, 2, 2.75], vel: 98 },
    { t: 'hit', inst: 'kit', key: 38, from: 0, to: 23, beats: [1, 3], vel: 86 },
    { t: 'hit', inst: 'kit', key: 42, from: 0, to: 23, beats: [0.5, 1.5, 2.5, 3.5], vel: 58 },
    { t: 'hit', inst: 'xylophone', key: 84, from: 0, to: 23, beats: [1.75, 3.75], vel: 60 },               // the winch clank
    { t: 'hit', inst: 'tubular', key: 48, from: 0, to: 23, beats: [0], every: 2, vel: 62, dur: 2 },
    { t: 'pad', inst: 'tremolo', from: 0, to: 24, oct: -1, vel: 48 },
    { t: 'hit', inst: 'kit', key: 49, from: 0, to: 1, beats: [0], vel: 94, dur: 2 },
    { t: 'hit', inst: 'kit', key: 49, from: 11, to: 12, beats: [2], vel: 104, dur: 2 },                     // the machine bites
    { t: 'pad', inst: 'distguitar', from: 11, to: 14, oct: -2, vel: 72 },
    { t: 'ost', inst: 'strings', from: 14, to: 18, rel: [0, 3, 7, 12, 7, 3, 0, 3], step: 0.5, vel: 70 },   // the Architect's run
    { t: 'hit', inst: 'kit', key: 36, from: 18, to: 20, beats: [0, 0.5, 1, 1.5, 2, 2.5, 3, 3.5], vel: 104 },  // the guards' burst
    { t: 'ost', inst: 'distguitar', from: 18, to: 23, rel: [0, 0, 0, 12, 0, 0, 7, 0], step: 0.5, oct: -2, vel: 78 },
    { t: 'hit', inst: 'kit', key: 49, from: 18, to: 19, beats: [0], vel: 106, dur: 2 },
    { t: 'hit', inst: 'kit', key: 49, from: 20, to: 21, beats: [0], vel: 108, dur: 2 },
    { t: 'pad', inst: 'choir', from: 20, to: 23, vel: 56 },
    { t: 'hit', inst: 'kit', key: 38, from: 17, to: 18, beats: [2, 2.5, 3, 3.25, 3.5, 3.75], vel: 88 },
    { t: 'hit', inst: 'kit', key: 36, from: 23, to: 24, beats: [0], vel: 112 },
    { t: 'hit', inst: 'kit', key: 49, from: 23, to: 24, beats: [0], vel: 112, dur: 4 },
    { t: 'hit', inst: 'tubular', key: 48, from: 23, to: 24, beats: [0], vel: 90, dur: 4 },
  ] };

// THE RIPPING MACHINE II (rip_2: 146 BPM, 25 bars). F minor, harder and faster: double-time hats, metal
// guitar under every burst, the clank on every beat, a choir for the long both-at-once climax (19-22).
PIECES.rhythm_rip_2 = { bpm: 146, meter: 4, rev: 0.28, oneshot: true,
  chords: 'Fm Fm Db C  Fm Db Bbm C  Fm Db Bbm Bbm  C C Fm Db  Eb C Fm Db  Bbm C Fm C  Fm',
  parts: [
    { t: 'ost', inst: 'synthbass', from: 0, to: 24, rel: [0, 0, 12, 0, 0, 12, 7, 10], step: 0.5, oct: -1, vel: 96 },
    { t: 'hit', inst: 'kit', key: 36, from: 0, to: 24, beats: [0, 1, 2, 3], vel: 100 },
    { t: 'hit', inst: 'kit', key: 39, from: 0, to: 24, beats: [1, 3], vel: 90 },
    { t: 'hit', inst: 'kit', key: 42, from: 0, to: 24, beats: [0.25, 0.5, 0.75, 1.25, 1.5, 1.75, 2.25, 2.5, 2.75, 3.25, 3.5, 3.75], vel: 50 },
    { t: 'hit', inst: 'xylophone', key: 89, from: 0, to: 24, beats: [0.5, 1.5, 2.5, 3.5], vel: 56 },
    { t: 'hit', inst: 'tubular', key: 53, from: 0, to: 24, beats: [0], vel: 60, dur: 2 },
    { t: 'pad', inst: 'tremolo', from: 0, to: 25, oct: -1, vel: 50 },
    { t: 'ost', inst: 'distguitar', from: 6, to: 8, rel: [0, 0, 0, 12, 0, 0, 7, 0], step: 0.5, oct: -2, vel: 76 },
    { t: 'ost', inst: 'strings', from: 8, to: 11, rel: [0, 3, 7, 12, 15, 12, 7, 3], step: 0.5, vel: 72 },
    { t: 'ost', inst: 'distguitar', from: 11, to: 13, rel: [0, 0, 0, 12, 0, 0, 7, 0], step: 0.5, oct: -2, vel: 80 },
    { t: 'ost', inst: 'strings', from: 16, to: 19, rel: [0, 3, 7, 12, 15, 12, 7, 3], step: 0.5, vel: 74 },
    { t: 'ost', inst: 'distguitar', from: 19, to: 24, rel: [0, 0, 12, 0, 0, 0, 7, 10], step: 0.5, oct: -2, vel: 82 },
    { t: 'pad', inst: 'choir', from: 19, to: 24, vel: 60 },
    { t: 'hit', inst: 'kit', key: 49, from: 0, to: 1, beats: [0], vel: 96, dur: 2 },
    { t: 'hit', inst: 'kit', key: 49, from: 6, to: 7, beats: [0], vel: 104, dur: 2 },
    { t: 'hit', inst: 'kit', key: 49, from: 11, to: 12, beats: [0], vel: 104, dur: 2 },
    { t: 'hit', inst: 'kit', key: 49, from: 19, to: 20, beats: [0], vel: 110, dur: 2 },
    { t: 'hit', inst: 'kit', key: 38, from: 18, to: 19, beats: [2, 2.25, 2.5, 2.75, 3, 3.25, 3.5, 3.75], vel: 90 },
    { t: 'hit', inst: 'kit', key: 36, from: 24, to: 25, beats: [0], vel: 112 },
    { t: 'hit', inst: 'kit', key: 49, from: 24, to: 25, beats: [0], vel: 112, dur: 4 },
    { t: 'hit', inst: 'tubular', key: 53, from: 24, to: 25, beats: [0], vel: 92, dur: 4 },
  ] };

// THE RIPPING MACHINE III - "BREATH OF DEATH" (the user's chart, 150 BPM): the Architect near the Extermination
// point, with the Architectian Flu. Church organ + choir doom; the beat drops out where he forgets; the breath
// (bars 28-29) is almost silence, then the last climb.
PIECES.rhythm_rip_3 = { bpm: 150, meter: 4, rev: 0.34, oneshot: true,
  chords: 'Bbm Bbm Gb F  Bbm Gb  Ebm F  Bbm Gb Ebm F  Bbm Gb Db F  Gb F  Bbm Ebm Gb F  Ebm Ebm  Bbm Gb Db F  Bbm Bbm  Gb F  Bbm Gb Ebm F  Bbm Bbm',
  parts: [
    // Bars 0-5: the Architect alone - organ, grinding bass, the winch clank
    { t: 'pad', inst: 'churchorgan', from: 0, to: 6, oct: -1, vel: 54 },
    { t: 'ost', inst: 'synthbass', from: 0, to: 6, rel: [0, 0, 12, 0, 0, 0, 7, 0], step: 0.5, oct: -1, vel: 88 },
    { t: 'hit', inst: 'kit', key: 36, from: 2, to: 6, beats: [0, 2, 2.5], vel: 96 },
    { t: 'hit', inst: 'kit', key: 39, from: 2, to: 6, beats: [1, 3], vel: 80 },
    { t: 'hit', inst: 'xylophone', key: 86, from: 0, to: 6, beats: [0.5, 1.5, 2.5, 3.5], vel: 50 },
    { t: 'hit', inst: 'tubular', key: 46, from: 0, to: 6, beats: [0], vel: 62, dur: 2 },
    // Bars 6-7: the guards, the lights go down - only a heartbeat and the choir
    { t: 'pad', inst: 'choir', from: 6, to: 8, oct: -1, vel: 58 },
    { t: 'hit', inst: 'kit', key: 36, from: 6, to: 8, beats: [0, 0.75], vel: 92 },
    { t: 'ost', inst: 'synthbass', from: 6, to: 8, rel: [0, 0, 0, 0], step: 1, oct: -2, vel: 80 },
    // Bars 8-15: the long run - full drive, strings, then the guitar; a roll into the chord barrage (bar 15)
    { t: 'ost', inst: 'synthbass', from: 8, to: 16, rel: [0, 0, 12, 0, 0, 12, 7, 10], step: 0.5, oct: -1, vel: 96 },
    { t: 'hit', inst: 'kit', key: 36, from: 8, to: 16, beats: [0, 1, 2, 3], vel: 100 },
    { t: 'hit', inst: 'kit', key: 39, from: 8, to: 16, beats: [1, 3], vel: 88 },
    { t: 'hit', inst: 'kit', key: 42, from: 8, to: 16, beats: [0.5, 1.5, 2.5, 3.5, 0.25, 1.25, 2.25, 3.25, 0.75, 1.75, 2.75, 3.75], vel: 48 },
    { t: 'hit', inst: 'xylophone', key: 89, from: 8, to: 16, beats: [0.5, 1.5, 2.5, 3.5], vel: 54 },
    { t: 'pad', inst: 'tremolo', from: 8, to: 16, oct: -1, vel: 50 },
    { t: 'ost', inst: 'strings', from: 8, to: 12, rel: [0, 3, 7, 12, 15, 12, 7, 3], step: 0.5, vel: 70 },
    { t: 'ost', inst: 'distguitar', from: 12, to: 16, rel: [0, 0, 12, 0, 0, 0, 7, 10], step: 0.5, oct: -2, vel: 78 },
    { t: 'hit', inst: 'kit', key: 38, from: 15, to: 16, beats: [2, 2.25, 2.5, 2.75, 3, 3.25, 3.5, 3.75], vel: 92 },
    // Bars 16-17: the guards - the guitar riff alone with the kick
    { t: 'ost', inst: 'distguitar', from: 16, to: 18, rel: [0, 0, 0, 12, 0, 0, 7, 0], step: 0.5, oct: -2, vel: 82 },
    { t: 'hit', inst: 'kit', key: 36, from: 16, to: 18, beats: [0, 1, 2, 3], vel: 100 },
    // Bars 18-21: both - drive + strings
    { t: 'ost', inst: 'synthbass', from: 18, to: 22, rel: [0, 0, 12, 0, 0, 12, 7, 10], step: 0.5, oct: -1, vel: 94 },
    { t: 'hit', inst: 'kit', key: 36, from: 18, to: 22, beats: [0, 1, 2, 3], vel: 98 },
    { t: 'hit', inst: 'kit', key: 39, from: 18, to: 22, beats: [1, 3], vel: 86 },
    { t: 'hit', inst: 'kit', key: 42, from: 18, to: 22, beats: [0.5, 1.5, 2.5, 3.5], vel: 50 },
    { t: 'ost', inst: 'strings', from: 18, to: 22, rel: [0, 3, 7, 12, 15, 12, 7, 3], step: 0.5, vel: 72 },
    // Bars 22-23: the long held notes - organ + choir, the beat falls away (he forgets)
    { t: 'pad', inst: 'churchorgan', from: 22, to: 24, vel: 64 },
    { t: 'pad', inst: 'choir', from: 22, to: 24, vel: 56 },
    { t: 'hit', inst: 'kit', key: 36, from: 22, to: 24, beats: [0, 2], vel: 84 },
    // Bars 24-27: back in - drive, guitar answers the guards (26-27)
    { t: 'ost', inst: 'synthbass', from: 24, to: 28, rel: [0, 0, 12, 0, 0, 12, 7, 10], step: 0.5, oct: -1, vel: 96 },
    { t: 'hit', inst: 'kit', key: 36, from: 24, to: 28, beats: [0, 1, 2, 3], vel: 100 },
    { t: 'hit', inst: 'kit', key: 39, from: 24, to: 28, beats: [1, 3], vel: 88 },
    { t: 'hit', inst: 'kit', key: 42, from: 24, to: 28, beats: [0.25, 0.5, 0.75, 1.25, 1.5, 1.75, 2.25, 2.5, 2.75, 3.25, 3.5, 3.75], vel: 46 },
    { t: 'pad', inst: 'tremolo', from: 24, to: 28, oct: -1, vel: 50 },
    { t: 'ost', inst: 'distguitar', from: 26, to: 28, rel: [0, 0, 0, 12, 0, 0, 7, 0], step: 0.5, oct: -2, vel: 80 },
    // Bars 28-29: THE BREATH - almost nothing: a sweeping pad, a slow heartbeat, one bell
    { t: 'pad', inst: 'sweeppad', from: 28, to: 30, oct: -1, vel: 52 },
    { t: 'hit', inst: 'kit', key: 36, from: 28, to: 30, beats: [0, 0.75], vel: 70 },
    { t: 'hit', inst: 'tubular', key: 46, from: 28, to: 29, beats: [0], vel: 70, dur: 6 },
    // Bars 30-31: the climb - snare build
    { t: 'ost', inst: 'synthbass', from: 30, to: 32, rel: [0, 0, 0, 0, 0, 0, 0, 0], step: 0.5, oct: -1, vel: 90 },
    { t: 'hit', inst: 'kit', key: 36, from: 30, to: 32, beats: [0, 1, 2, 3], vel: 96 },
    { t: 'hit', inst: 'kit', key: 38, from: 30, to: 31, beats: [0, 1, 2, 3], vel: 76 },
    { t: 'hit', inst: 'kit', key: 38, from: 31, to: 32, beats: [0, 0.5, 1, 1.5, 2, 2.25, 2.5, 2.75, 3, 3.25, 3.5, 3.75], vel: 94 },
    // Bars 32-35: THE END - everything: organ, choir, guitar, strings
    { t: 'ost', inst: 'synthbass', from: 32, to: 36, rel: [0, 0, 12, 0, 0, 12, 7, 10], step: 0.5, oct: -1, vel: 98 },
    { t: 'hit', inst: 'kit', key: 36, from: 32, to: 36, beats: [0, 1, 2, 3], vel: 104 },
    { t: 'hit', inst: 'kit', key: 39, from: 32, to: 36, beats: [1, 3], vel: 92 },
    { t: 'hit', inst: 'kit', key: 42, from: 32, to: 36, beats: [0.25, 0.5, 0.75, 1.25, 1.5, 1.75, 2.25, 2.5, 2.75, 3.25, 3.5, 3.75], vel: 50 },
    { t: 'pad', inst: 'churchorgan', from: 32, to: 36, vel: 60 },
    { t: 'pad', inst: 'choir', from: 32, to: 36, vel: 62 },
    { t: 'ost', inst: 'distguitar', from: 32, to: 36, rel: [0, 0, 12, 0, 0, 0, 7, 10], step: 0.5, oct: -2, vel: 84 },
    { t: 'ost', inst: 'strings', from: 34, to: 36, rel: [0, 3, 7, 12, 15, 12, 7, 3], step: 0.5, vel: 74 },
    { t: 'hit', inst: 'xylophone', key: 89, from: 32, to: 36, beats: [0.5, 1.5, 2.5, 3.5], vel: 56 },
    // Bars 36-37: the last notes and the flash (beat 147.25) - a held organ, then the final hit
    { t: 'pad', inst: 'churchorgan', from: 36, to: 37, oct: -1, vel: 58 },
    { t: 'hit', inst: 'kit', key: 36, from: 36, to: 37, beats: [3.25], vel: 116 },
    { t: 'hit', inst: 'kit', key: 49, from: 36, to: 37, beats: [3.25], vel: 116, dur: 4 },
    { t: 'hit', inst: 'tubular', key: 46, from: 36, to: 37, beats: [3.25], vel: 96, dur: 4 },
    // Crashes at the section starts
    { t: 'hit', inst: 'kit', key: 49, from: 0, to: 1, beats: [0], vel: 92, dur: 2 },
    { t: 'hit', inst: 'kit', key: 49, from: 8, to: 9, beats: [0], vel: 104, dur: 2 },
    { t: 'hit', inst: 'kit', key: 49, from: 16, to: 17, beats: [0], vel: 100, dur: 2 },
    { t: 'hit', inst: 'kit', key: 49, from: 24, to: 25, beats: [0], vel: 100, dur: 2 },
    { t: 'hit', inst: 'kit', key: 49, from: 32, to: 33, beats: [0], vel: 112, dur: 2 },
  ] };

// ==========================================================================================
// BELLY OF THE MONSTROSITY (171-178, 2026-12-06)
// ==========================================================================================

// THE SEWERS' END (171): two shapes in the dark. Slow and sneaky: pizzicato, low tremolo, a sly clarinet.
PIECES.story_belly_figures = { bpm: 96, meter: 4, rev: 0.4,
  chords: 'Cm Cm Ab G  Cm Cm Fm G  Ab Ab Cm G  Fm Ab G G',
  parts: [
    { t: 'pad', inst: 'tremolo', from: 0, to: 16, oct: -1, vel: 48 },
    { t: 'bass', inst: 'pizz', from: 0, to: 16, pat: [[0, 0.5], [1.5, 0.5], [2, 0.5]], vel: 80 },
    { t: 'ost', inst: 'pizz', from: 4, to: 16, rel: [0, 7, 12, 7, 0, 7, 3, 7], step: 0.5, vel: 62 },
    { t: 'hit', inst: 'timpani', key: 41, from: 0, to: 16, beats: [0], vel: 70 },
    { t: 'mel', inst: 'clarinet', bar: 4, vel: 88,
      notes: 'C5:0.5 r:0.5 Eb5:0.5 r:0.5 G5:1 F5:0.5 Eb5:0.5 D5:2 r:2 C5:0.5 r:0.5 Eb5:0.5 r:0.5 Ab5:1 G5:0.5 F5:0.5 G5:3 r:1 ' +
        'Ab5:1 G5:0.5 F5:0.5 Eb5:1 D5:1 C5:2 B4:2 C5:0.5 D5:0.5 Eb5:0.5 F5:0.5 G5:1 r:1 B4:3 r:1 ' +
        'F5:1 Eb5:0.5 D5:0.5 C5:1 Ab4:1 Eb5:2 C5:2 D5:1 G4:1 B4:1 D5:1 C5:3 r:1' },
  ] };

// THE STOMACH (172, the waves): wet and pulsing - a heartbeat on the taiko, bubbling marimba, a sour oboe.
PIECES.story_belly_stomach = { bpm: 112, meter: 4, rev: 0.45,
  chords: 'Em Em F Em  Em Em F B  Am Am F Em  Am F B B',
  parts: [
    { t: 'pad', inst: 'synthpad', from: 0, to: 16, oct: -1, vel: 46 },
    { t: 'bass', inst: 'contrabass', from: 0, to: 16, pat: [[0, 1], [2.5, 0.5]], vel: 84 },
    { t: 'hit', inst: 'taiko', key: 45, from: 0, to: 16, beats: [0, 0.5], vel: 90 },
    { t: 'ost', inst: 'marimba', from: 0, to: 16, rel: [0, 12, 7, 12, 1, 12, 7, 3], step: 0.5, vel: 58 },
    { t: 'mel', inst: 'oboe', bar: 4, vel: 90,
      notes: 'E5:1.5 F5:0.5 E5:1 B4:1 C5:2 B4:2 E5:1.5 F5:0.5 G5:1 F5:1 E5:4 ' +
        'A5:1.5 G5:0.5 F5:1 E5:1 F5:2 C5:2 E5:1 F5:1 G5:1 A5:1 B5:2 F#5:2 ' +
        'A5:1.5 G5:0.5 F5:1 E5:1 F5:2 E5:2 D#5:1 E5:1 F5:1 F#5:1 B4:4' },
  ] };

// THE SENSE (172, boss): not a hard fight - a shimmering yellow light. Celesta + choir, driving strings, a horn.
PIECES.boss_the_sense = { bpm: 120, meter: 4, rev: 0.4,
  chords: 'Am F C G  Am F E E  F G Am C  Dm E Am Am',
  parts: [
    { t: 'ost', inst: 'strings', from: 0, to: 16, rel: [0, 12, 7, 12, 0, 12, 7, 12], step: 0.5, vel: 72 },
    { t: 'bass', inst: 'contrabass', from: 0, to: 16, pat: [[0, 1], [2, 1]], vel: 86 },
    { t: 'hit', inst: 'taiko', key: 45, from: 0, to: 16, beats: [0, 2.5], vel: 90 },
    { t: 'hit', inst: 'drums', key: 38, from: 4, to: 16, beats: [1, 3], vel: 62 },
    { t: 'pad', inst: 'choir', from: 0, to: 16, vel: 54 },
    { t: 'arp', inst: 'celesta', from: 0, to: 16, pat: [[0, 0, 0.5], [0.5, 1, 0.5], [1, 2, 0.5], [1.5, 1, 0.5], [2, 0, 0.5], [2.5, 1, 0.5], [3, 2, 0.5], [3.5, 1, 0.5]], vel: 54 },
    { t: 'mel', inst: 'horn', bar: 4, vel: 96,
      notes: 'A4:1 C5:1 E5:1.5 D5:0.5 C5:2 A4:2 G4:1 C5:1 E5:1 G5:1 G#5:2 E5:2 ' +
        'F5:1.5 E5:0.5 D5:1 C5:1 D5:1.5 C5:0.5 B4:2 C5:1 E5:1 A5:1 G5:1 E5:4 ' +
        'F5:1 E5:1 D5:1 F5:1 E5:1 D5:1 C5:1 B4:1 A4:1 C5:1 E5:1 A5:1 A5:4' },
  ] };

// SEVENTY SECONDS (173, the escape slide): frantic - fast strings, taiko, a ticking wood block, trumpet.
PIECES.story_belly_escape = { bpm: 160, meter: 4, rev: 0.3,
  chords: 'Dm Dm Bb C  Dm Dm Gm A  Bb C Dm A  Gm Bb A A',
  parts: [
    { t: 'ost', inst: 'strings', from: 0, to: 16, rel: [0, 0, 12, 0, 7, 0, 12, 7], step: 0.5, vel: 82 },
    { t: 'bass', inst: 'contrabass', from: 0, to: 16, pat: [[0, 0.5], [0.5, 0.5], [2, 0.5], [2.5, 0.5]], vel: 90 },
    { t: 'hit', inst: 'taiko', key: 45, from: 0, to: 16, beats: [0, 1.5, 2, 3.5], vel: 96 },
    { t: 'hit', inst: 'kit', key: 76, from: 0, to: 16, beats: [0, 1, 2, 3], vel: 70 },
    { t: 'hit', inst: 'kit', key: 38, from: 8, to: 16, beats: [1, 3], vel: 76 },
    { t: 'mel', inst: 'trumpet', bar: 0, vel: 104, dbl: [['trombone', -1, 0.35]],
      notes: 'D5:0.5 D5:0.5 F5:0.5 D5:0.5 A5:1 G5:1 F5:1 E5:1 D5:2 D5:0.5 D5:0.5 F5:0.5 D5:0.5 Bb5:1 A5:1 G5:1 E5:1 C5:2 ' +
        'D5:0.5 F5:0.5 A5:0.5 D6:0.5 C6:1 A5:1 Bb5:1 A5:1 G5:1 F5:1 G5:1 Bb5:1 A5:1 G5:1 E5:2 C#5:2 ' +
        'Bb4:1 D5:1 F5:1 Bb5:1 C6:1 Bb5:1 A5:1 G5:1 F5:1 A5:1 D6:2 C#6:2 A5:2 ' +
        'G5:1 Bb5:1 D6:1 Bb5:1 Bb5:1 D6:1 F6:1 D6:1 E6:2 C#6:2 A5:4' },
  ] };

// BY THE FIRE (174): warm and cheeky - a nylon guitar, pizzicato, accordion, a folk fiddle, claves.
PIECES.story_belly_fire = { bpm: 92, meter: 4, rev: 0.35,
  chords: 'G G C D  G Em C D  C D G Em  Am D G G',
  parts: [
    { t: 'ost', inst: 'guitar', from: 0, to: 16, rel: [0, 7, 12, 7, 0, 7, 12, 7], step: 0.5, vel: 70 },
    { t: 'bass', inst: 'pizz', from: 0, to: 16, pat: [[0, 1], [2, 1]], vel: 74 },
    { t: 'pad', inst: 'accordion', from: 4, to: 16, vel: 40 },
    { t: 'hit', inst: 'kit', key: 75, from: 8, to: 16, beats: [1, 3], vel: 54 },
    { t: 'mel', inst: 'fiddle', bar: 0, vel: 86,
      notes: 'D5:1 G5:1 B5:1 A5:0.5 G5:0.5 A5:2 D5:2 E5:1 G5:1 C6:1 B5:0.5 A5:0.5 B5:2 A5:2 ' +
        'D5:1 G5:1 B5:1 D6:1 B5:2 G5:2 E5:1 G5:1 A5:1 C6:1 A5:3 r:1 ' +
        'C6:1 B5:1 A5:1 G5:1 A5:1 B5:1 C6:1 D6:1 B5:1.5 A5:0.5 G5:1 D5:1 E5:3 r:1 ' +
        'C5:1 E5:1 A5:1 G5:1 F#5:1 A5:1 D6:1 C6:1 B5:2 A5:1 F#5:1 G5:4' },
  ] };

// THE GUARDS (175-178): taking the fight to the Storm - distorted guitar chugs, a kit, brass on top.
PIECES.story_belly_guards = { bpm: 140, meter: 4, rev: 0.3,
  chords: 'Em Em C D  Em Em Am B  C D Em C  Am C B B',
  parts: [
    { t: 'ost', inst: 'distguitar', from: 0, to: 16, rel: [0, 0, 12, 0, 0, 0, 7, 10], step: 0.5, oct: -2, vel: 74 },
    { t: 'bass', inst: 'contrabass', from: 0, to: 16, pat: [[0, 0.5], [1.5, 0.5], [2, 1]], vel: 88 },
    { t: 'hit', inst: 'kit', key: 36, from: 0, to: 16, beats: [0, 1.5, 2], vel: 100 },
    { t: 'hit', inst: 'kit', key: 38, from: 0, to: 16, beats: [1, 3], vel: 88 },
    { t: 'hit', inst: 'kit', key: 42, from: 0, to: 16, beats: [0.5, 1.5, 2.5, 3.5], vel: 58 },
    { t: 'hit', inst: 'kit', key: 49, from: 0, to: 1, beats: [0], vel: 96, dur: 2 },
    { t: 'hit', inst: 'kit', key: 49, from: 8, to: 9, beats: [0], vel: 100, dur: 2 },
    { t: 'mel', inst: 'horn', bar: 0, vel: 98, dbl: [['trumpet', 0, 0.3]],
      notes: 'E5:1 G5:1 B5:1.5 A5:0.5 G5:1 F#5:1 E5:2 E5:1 G5:1 C6:1.5 B5:0.5 A5:2 F#5:2 ' +
        'E5:0.5 F#5:0.5 G5:1 A5:1 B5:1 E6:2 B5:2 C6:1 B5:1 A5:1 G5:1 F#5:2 D#5:2 ' +
        'E5:1 G5:1 C6:2 D6:1 C6:1 B5:1 A5:1 G5:1 B5:1 E6:2 C6:2 G5:2 ' +
        'A5:1 C6:1 E6:1 C6:1 C6:1 B5:1 A5:1 G5:1 F#5:2 B5:2 E5:4' },
  ] };

// THE SPAR (174): a friendly fight with a prankster - a bouncy circus romp: tuba, xylophone, brass stabs.
PIECES.boss_jj_spar = { bpm: 150, meter: 4, rev: 0.3,
  chords: 'Am E Am E  Am Dm E E  F C Dm Am  F E Am Am',
  parts: [
    { t: 'bass', inst: 'tuba', from: 0, to: 16, pat: [[0, 1], [2, 1]], vel: 88 },
    { t: 'ost', inst: 'pizz', from: 0, to: 16, rel: [12, 7, 12, 7, 12, 7, 12, 7], step: 0.5, vel: 64 },
    { t: 'pad', inst: 'brass', from: 8, to: 16, vel: 48 },
    { t: 'hit', inst: 'kit', key: 36, from: 0, to: 16, beats: [0, 2], vel: 96 },
    { t: 'hit', inst: 'kit', key: 38, from: 0, to: 16, beats: [1, 3], vel: 84 },
    { t: 'hit', inst: 'kit', key: 42, from: 4, to: 16, beats: [0.5, 1.5, 2.5, 3.5], vel: 56 },
    { t: 'mel', inst: 'xylophone', bar: 0, vel: 96, dbl: [['clarinet', -1, 0.3]],
      notes: 'A5:0.5 C6:0.5 E6:0.5 C6:0.5 A5:1 r:1 G#5:0.5 B5:0.5 E6:0.5 B5:0.5 G#5:1 r:1 ' +
        'A5:0.5 C6:0.5 E6:0.5 A6:0.5 G6:0.5 F6:0.5 E6:0.5 D6:0.5 E6:2 B5:2 ' +
        'A5:0.5 C6:0.5 E6:0.5 C6:0.5 A5:1 r:1 D6:0.5 F6:0.5 A6:0.5 F6:0.5 D6:1 r:1 ' +
        'E6:0.5 D6:0.5 C6:0.5 B5:0.5 G#5:1 B5:1 E6:4 ' +
        'F6:1 E6:1 C6:1 A5:1 G5:1 C6:1 E6:1 G6:1 F6:1 D6:1 A5:1 D6:1 C6:2 A5:2 ' +
        'F5:0.5 A5:0.5 C6:0.5 F6:0.5 E6:1 C6:1 B5:1 G#5:1 E5:1 B5:1 A5:0.5 B5:0.5 C6:0.5 E6:0.5 A6:2 A6:4' },
  ] };

module.exports = { PIECES, build };
