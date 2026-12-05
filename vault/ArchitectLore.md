---
class: lore
validity: current
type: reference
updated: 2026-11-30
---

# The Architect: lore (Modes, safeguards)

Back to [Summary](SUMMARY.md). Also see [Future lore](FutureLore.md) (the safeguards and Extermination Point in full).

All of this is the user's lore. It matters for the next 500-700 levels: Kokusen appears around levels 600-800 or later.

## What he is

The Architect is a **machine overloaded with human memories**. Unlike the Warrior, who has an immortal soul, he can't simply come back. Instead he has three **safeguards**:
- **Volt Breaker**
- **Green-Man's Switch**
- **Extermination Point** (code names: Last Experience, Code Part 876, Finishing Mechanism, Last Spark, Input of all Gods)

The details are in [Future lore](FutureLore.md). Extermination Point develops its attack from his **Modes**. **ERROR 030: LACK OF MODES, DEPLETING SANITY** means he has no Modes to draw on, so his sanity becomes the fuel.

**Architectian Flu:** a state where machines slowly forget their own coding. During the last Ripping Machine song (rip_3, The Mechanists) the Architect has it and is extremely close to Extermination Point (user, 2026-12-03).

## MODES

The number says where a Mode comes from:

| Numbers | Group | Where they come from |
|---|---|---|
| **001-009** | The strongest Modes | Made with extremely strong attacks on his body |
| **010-019** | The Hormone Modes | Different hormones; their effects affect the Architect himself while the Mode is active |
| **020-023** | The three Ancient Modes | He has had them since he was created, but can only reveal them when he is stronger |
| everything else | Unknown Modes | Effects not known to the Architect |

Known Modes:

| Mode | Number | Notes |
|---|---|---|
| **APHA** | MODE 010 | Adrenaline (a Hormone Mode) |
| **MELACHION** | MODE 015 | The sleep hormone (a Hormone Mode). **Acquired at the end of The Last Stretch, level 147** |
| **AMBER** | PROTOTYPE MODE 001 | Appears in the **Kokusen fight**. Infinite regeneration of electricity |
| **D.M.O.T.A.G** (Duplication Mode of the Architectium's Ghost) | MODE 006 | |
| **CHAMPION** | MODE 023 | An Ancient Mode, made for fighting with pure fists |
| **EXTENSION MODE 5** | MODE 046 | An Unknown Mode, probably later. Turns him into a different machine |
| **The Knowing Architect** | ? | Mentioned with Extermination Point; number not given yet |

In the game: the list is `scripts/story/last/ArchitectModes.gd`. When he acquires a Mode, the **acquirement screen** (`AcquireScreen.gd`, Hollow Knight style) shows "THE ARCHITECT ACQUIRED THE POWER OF / MELACHION / MODE 015 - HORMONE MODE". It appears after the time-stop film in level 147. Red Console: `cutscene melachion`. Achievement: **Melachion**.

**Playable Modes (2026-12-05, user's choice: not in Versus):** once the Story has given a Mode, the Architect can use it in **Story levels and Boss Rush** (key 4, controller R3, the "4" touch button; HUD line `[4] MELACHION`). Code: `scripts/story/last/ModePower.gd` (`POWERS` - a new Mode only becomes playable when it gets an entry there AND the Story acquires it). MELACHION's effect is my design, not lore: 10 s calm/drowsy - slow heal (2%/s), 20% less damage taken, 15% slower; every 3rd hit on the same enemy puts it to SLEEP (1.6 s, bosses 0.7 s); 55 s cooldown. Achievements: Lullaby, Sandman, Well Rested.

## The Warrior is not the weaker one

The Warrior has an even **stronger mechanic: BONDINGS**. That is "**THAHE** part of the lore". The user has not said what THAHE means yet, so don't guess it.
