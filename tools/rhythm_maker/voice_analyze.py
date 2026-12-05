"""VOICE -> BLIP numbers for the Rhythm Maker (a helper, not part of the game).

Listens to a singing track (an .ogg / .wav) at the moments a chart says one singer hits each lane, and
MEASURES the voice: pitch per lane, length, slide (glide), wobble (vibrato), breathiness (noise), grit
(crush), how buzzy it is (-> which synth voice). It only prints NUMBERS (RhythmSynth parameters); no
audio is copied anywhere.

  python voice_analyze.py <audio> <chart.json> <side: opponent|player> [--mixed] [--difficulty hard]

FNF "V-Slice" charts: notes {t (ms), d (0-3 player, 4-7 opponent), l (hold ms)}.
--mixed [--gap ms]: the audio also has the other singer and/or the music; notes too close to the other side's
notes are skipped and the pitch is taken as the median over many notes.
"""
import json
import math
import sys

import numpy as np
import soundfile as sf


def yin_f0(x, sr, fmin=70.0, fmax=900.0):
    """A small YIN pitch estimate for one frame (Hz, or 0 when unvoiced)."""
    tau_min = int(sr / fmax)
    tau_max = int(sr / fmin)
    if len(x) < tau_max * 2:
        return 0.0
    x = x - x.mean()
    n = len(x) - tau_max
    d = np.array([np.sum((x[:n] - x[t:t + n]) ** 2) for t in range(tau_max)])
    cmnd = np.ones_like(d)
    run = np.cumsum(d[1:])
    cmnd[1:] = d[1:] * np.arange(1, tau_max) / np.maximum(run, 1e-12)
    for t in range(tau_min, tau_max - 1):
        if cmnd[t] < 0.15 and cmnd[t] <= cmnd[t + 1]:
            # parabolic refine
            a, b, c = cmnd[t - 1], cmnd[t], cmnd[t + 1]
            den = a - 2 * b + c
            off = 0.5 * (a - c) / den if den != 0 else 0.0
            return sr / (t + off)
    return 0.0


def analyse_segment(x, sr):
    hop = int(0.012 * sr)
    win = int(0.04 * sr)
    f0s = []
    rms = []
    for s in range(0, max(1, len(x) - win), hop):
        fr = x[s:s + win]
        rms.append(float(np.sqrt(np.mean(fr ** 2)) + 1e-9))
        f0s.append(yin_f0(fr, sr))
    rms = np.array(rms)
    f0s = np.array(f0s)
    if len(rms) < 3:
        return None
    peak = rms.max()
    above = np.where(rms > peak * 0.18)[0]
    dur = (above[-1] + 1) * hop / sr if len(above) else 0.1
    voiced = f0s[(f0s > 0) & (rms > peak * 0.25)]
    if len(voiced) < 2:
        return None
    semis = 12 * np.log2(voiced / 220.0)
    k = max(1, len(semis) // 3)
    glide = float(np.median(semis[-k:]) - np.median(semis[:k]))
    trend = np.linspace(semis[0], semis[-1], len(semis))
    vib = float(np.std(semis - trend))
    spec = np.abs(np.fft.rfft(x[: int(0.15 * sr)] * np.hanning(min(len(x), int(0.15 * sr)))))
    freqs = np.fft.rfftfreq(min(len(x), int(0.15 * sr)), 1 / sr)
    flat = float(np.exp(np.mean(np.log(spec + 1e-9))) / (np.mean(spec) + 1e-9))
    high = float(spec[freqs > 3500].sum() / (spec.sum() + 1e-9))
    f0 = float(np.median(voiced))
    harm = []
    for h in range(1, 9):
        i = np.argmin(np.abs(freqs - f0 * h))
        harm.append(spec[max(0, i - 2): i + 3].max())
    harm = np.array(harm) / (harm[0] + 1e-9)
    odd = float(harm[2] + harm[4] + harm[6])
    even = float(harm[1] + harm[3] + harm[5])
    return {"note": float(np.median(semis)), "len": dur, "glide": glide, "vib": vib, "flat": flat, "high": high,
            "odd": odd, "even": even, "rich": float(harm[1:].sum())}


def main():
    a = sys.argv[1:]
    audio, chart, side = a[0], a[1], a[2]
    mixed = "--mixed" in a
    diff = a[a.index("--difficulty") + 1] if "--difficulty" in a else "hard"
    gap = float(a[a.index("--gap") + 1]) if "--gap" in a else 400.0
    y, sr = sf.read(audio, always_2d=True)
    y = y.mean(axis=1)
    c = json.load(open(chart, encoding="utf-8"))
    notes = c["notes"].get(diff) or next(iter(c["notes"].values()))
    mine = [n for n in notes if (int(n["d"]) % 8 >= 4) == (side == "opponent")]
    other = sorted(float(n["t"]) for n in notes if (int(n["d"]) % 8 >= 4) != (side == "opponent"))
    allt = sorted(float(n["t"]) for n in notes)
    per = {0: [], 1: [], 2: [], 3: []}
    for n in mine:
        t = float(n["t"])
        if mixed and other:
            i = np.searchsorted(other, t)
            near = min(abs(other[j] - t) for j in (i - 1, i) if 0 <= j < len(other))
            if near < gap:
                continue
        nxt = [u for u in allt if u > t + 1]
        end = min(t + 600, nxt[0] if nxt else t + 600)
        if end - t < 90:
            continue
        s0, s1 = int(t / 1000 * sr), int(end / 1000 * sr)
        r = analyse_segment(y[s0:s1], sr)
        if r:
            per[int(n["d"]) % 4].append(r)
    out = []
    for lane in range(4):
        rs = per[lane]
        if not rs:
            out.append(None)
            continue
        med = {k: float(np.median([r[k] for r in rs])) for k in rs[0]}
        med["count"] = len(rs)
        out.append(med)
    print(json.dumps(out, indent=1))


if __name__ == "__main__":
    main()
