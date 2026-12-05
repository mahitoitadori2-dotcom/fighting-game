"""CHART SAMPLER (a Rhythm Maker helper, not part of the game): builds a new torture chart out of PHRASES
sampled from the user's own charts (their rhythms, chords and holds), re-laned (mirror / rotate / swap) and
laid into a structure: call (guards) -> answer (the Architect copies it, like F6), runs, bursts, both at once.
Keeps the song's blips and title; replaces bpm, length, notes, effects.

  python chart_sampler.py <data/rhythm dir> <song id> <bpm> <structure: rip_1 | rip_2> <seed> <source ids...>
"""
import json
import math
import os
import random
import sys


def phrases_of(song):
    """Runs of notes of one side with no gap of 1.5+ beats: [{side, notes:[(b0-rel, lane, hold)], span}]."""
    out = []
    for side in ("guard", "player"):
        xs = sorted((float(n["b"]), int(n["l"]), float(n.get("h", 0.0))) for n in song["notes"] if n["s"] == side)
        cur = []
        for x in xs:
            if cur and x[0] - cur[-1][0] >= 1.5:
                out.append(cur)
                cur = []
            cur.append(x)
        if cur:
            out.append(cur)
    res = []
    for ph in out:
        if len(ph) < 4:
            continue
        b0 = ph[0][0]
        notes = [(round(b - b0, 4), l, h) for b, l, h in ph]
        span = max(b + h for b, l, h in notes)
        res.append({"notes": notes, "span": span, "density": len(notes) / max(1.0, span)})
    return res


def relane(notes, rng):
    k = rng.choice(["same", "mirror", "rot1", "rot3", "swap"])
    perm = {"same": [0, 1, 2, 3], "mirror": [3, 2, 1, 0], "rot1": [1, 2, 3, 0], "rot3": [3, 0, 1, 2], "swap": [1, 0, 3, 2]}[k]
    return [(b, perm[l], h) for b, l, h in notes]


def pick(pool, rng, dense=False, max_span=8.0):
    cands = [p for p in pool if p["span"] <= max_span]
    if not cands:                                                     # Nothing that short: the shortest ones
        cands = sorted(pool, key=lambda p: p["span"])[:4]
    cands.sort(key=lambda p: p["density"])
    if dense:
        cands = cands[len(cands) // 2:]
    return rng.choice(cands)


def main():
    a = sys.argv[1:]
    root, sid, bpm, structure, seed, sources = a[0], a[1], float(a[2]), a[3], int(a[4]), a[5:]
    rng = random.Random(seed)
    pool = []
    for s in sources:
        pool += phrases_of(json.load(open(os.path.join(root, s + ".json"), encoding="utf-8")))
    path = os.path.join(root, sid + ".json")
    song = json.load(open(path, encoding="utf-8"))
    notes, fx = [], []
    taken = set()

    def put(side, b, l, h):
        key = (side, l, round(b * 4))
        if key in taken or b < 0:
            return
        taken.add(key)
        notes.append({"b": round(b, 4), "l": int(l), "s": side, "h": round(h, 4)})

    def phrase_at(side, b0, ph, chords=0.0):
        for b, l, h in ph:
            put(side, b0 + b, l, h)
            if chords and rng.random() < chords:                       # Thicker: a second note on top (a chord)
                put(side, b0 + b, (l + 2) % 4, 0.0)

    def call_answer(b0, dense, chords=0.0):
        ph = pick(pool, rng, dense)
        notes_ph = relane(ph["notes"], rng)
        phrase_at("guard", b0, notes_ph, chords)
        shift = math.ceil(ph["span"] + 0.5)
        phrase_at("player", b0 + shift, notes_ph, chords)
        fx.append({"b": b0, "k": "focus_guard", "d": 1.0, "v": 1.0, "c": "#ffffff", "t": ""})
        fx.append({"b": b0 + shift, "k": "focus_player", "d": 1.0, "v": 1.0, "c": "#ffffff", "t": ""})
        return b0 + shift * 2

    def run(side, b0, length, dense):
        b = b0
        while b < b0 + length - 2:
            ph = pick(pool, rng, dense, max_span=length - (b - b0))
            phrase_at(side, b, relane(ph["notes"], rng))
            b += math.ceil(ph["span"] + 0.25)
        return b0 + length

    def together(b0, length, dense):
        b = b0
        while b < b0 + length - 2:
            ph = pick(pool, rng, dense, max_span=4.0)
            nts = relane(ph["notes"], rng)
            phrase_at("guard", b, [n for i, n in enumerate(nts) if i % 2 == 0])
            phrase_at("player", b, [n for i, n in enumerate(nts) if i % 2 == 1])
            b += math.ceil(ph["span"] + 0.25)
        return b0 + length

    def flash(b, c="#ffffff", v=1.0):
        fx.append({"b": b, "k": "flash", "d": 1.0, "v": v, "c": c, "t": ""})

    def shake(b, d=1.0):
        fx.append({"b": b, "k": "shake", "d": d, "v": 1.0, "c": "#ffffff", "t": ""})

    def hurt(b, d=2.0):
        fx.append({"b": b, "k": "hurt", "d": d, "v": 1.0, "c": "#ffffff", "t": ""})
        fx.append({"b": b, "k": "sparks", "d": d, "v": 0.9, "c": "#ffffff", "t": ""})

    b = 0.5
    if structure == "rip_1":
        # Call and answer x3, a shared bar, the Architect's long run, a guard burst (the winches turn), both, an end
        b = call_answer(b, False)
        flash(b)
        b = call_answer(b, False)
        b = call_answer(b, True, chords=0.15)
        shake(b)
        hurt(b)
        b = together(b, 8, True)
        flash(b, "#9fffa0")
        fx.append({"b": b, "k": "focus_player", "d": 1.0, "v": 1.0, "c": "#ffffff", "t": ""})
        b = run("player", b, 16, False)
        fx.append({"b": b, "k": "focus_guard", "d": 1.0, "v": 1.0, "c": "#ffffff", "t": ""})
        hurt(b, 4.0)
        b = run("guard", b, 8, True)
        fx.append({"b": b, "k": "focus_both", "d": 1.0, "v": 1.0, "c": "#ffffff", "t": ""})
        shake(b)
        b = together(b, 12, True)
        put("player", b, 0, 2.0)
        put("player", b, 3, 2.0)
        flash(b, "#ffffff")
        length = math.ceil(b + 4)
    else:
        # rip_2: harder - denser calls with chords, two runs, two bursts, a long both-at-once climax
        b = call_answer(b, True)
        flash(b)
        b = call_answer(b, True, chords=0.2)
        shake(b)
        hurt(b)
        b = together(b, 8, True)
        fx.append({"b": b, "k": "focus_player", "d": 1.0, "v": 1.0, "c": "#ffffff", "t": ""})
        b = run("player", b, 12, True)
        hurt(b, 4.0)
        fx.append({"b": b, "k": "focus_guard", "d": 1.0, "v": 1.0, "c": "#ffffff", "t": ""})
        b = run("guard", b, 8, True)
        flash(b, "#ffd060")
        b = call_answer(b, True, chords=0.25)
        fx.append({"b": b, "k": "text", "d": 2.0, "v": 1.0, "c": "#ffffff", "t": "HE HOLDS"})
        fx.append({"b": b, "k": "focus_player", "d": 1.0, "v": 1.0, "c": "#ffffff", "t": ""})
        b = run("player", b, 12, True)
        fx.append({"b": b, "k": "focus_both", "d": 1.0, "v": 1.0, "c": "#ffffff", "t": ""})
        shake(b, 2.0)
        hurt(b, 6.0)
        b = together(b, 16, True)
        for l in range(4):
            put("player", b, l, 3.0)
        flash(b)
        length = math.ceil(b + 5)
    song["bpm"] = bpm
    song["length"] = float(length)
    song["offset"] = 0.0
    song["notes"] = sorted(notes, key=lambda n: (n["b"], n["s"], n["l"]))
    song["effects"] = sorted(fx, key=lambda e: e["b"])
    open(path, "w", encoding="utf-8", newline="\n").write(json.dumps(song, indent="\t"))
    g = sum(1 for n in notes if n["s"] == "guard")
    print(f"{sid}: {bpm} BPM, {length} beats ({length / 4:.1f} bars), {len(notes)} bars: guards {g}, Architect {len(notes) - g}, effects {len(fx)}")


if __name__ == "__main__":
    main()
