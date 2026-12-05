"""VOICE SHAPE (a Rhythm Maker helper, not part of the game): measures HOW an FNF singer's notes are built,
for the "sing" blips: syllables per note, the vowel (formants F1 / F2) at the start and the end, the pitch
contour (start / middle / end), a consonant burst at the onset, the length. Prints numbers only; no audio is
copied anywhere.

  python voice_shape.py <audio> <chart.json> <opponent|player> [--difficulty hard] [--gap ms]
"""
import json
import os
import sys

import numpy as np
import soundfile as sf

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from voice_analyze import yin_f0  # noqa: E402


def lpc_formants(fr, sr):
    """F1, F2 (Hz) of one frame by LPC (order 10 at 11 kHz)."""
    step = max(1, int(sr // 11025))
    x = fr[::step]
    fs = sr / step
    if len(x) < 64 or np.max(np.abs(x)) < 1e-4:
        return None
    x = np.append(x[0], x[1:] - 0.63 * x[:-1]) * np.hamming(len(x))
    order = 10
    r = np.correlate(x, x, "full")[len(x) - 1: len(x) + order]
    if r[0] <= 0:
        return None
    a = np.zeros(order + 1)
    a[0] = 1.0
    e = r[0]
    for i in range(1, order + 1):                         # Levinson-Durbin
        k = -(r[i] + np.dot(a[1:i], r[i - 1:0:-1])) / e
        a[1:i] = a[1:i] + k * a[i - 1:0:-1]
        a[i] = k
        e *= 1 - k * k
        if e <= 0:
            return None
    roots = [z for z in np.roots(a) if np.imag(z) > 0.01]
    fr_hz = sorted(np.angle(z) * fs / (2 * np.pi) for z in roots if -fs / np.pi * np.log(abs(z)) < 400)
    fr_hz = [f for f in fr_hz if f > 200]
    if len(fr_hz) < 2:
        return None
    return fr_hz[0], fr_hz[1]


def shape(x, sr):
    hop = int(0.010 * sr)
    win = int(0.030 * sr)
    rms, f0s, frames = [], [], []
    for s in range(0, max(1, len(x) - win), hop):
        fr = x[s:s + win]
        rms.append(float(np.sqrt(np.mean(fr ** 2)) + 1e-9))
        f0s.append(yin_f0(fr, sr, 70.0, 900.0))
        frames.append(fr)
    rms = np.array(rms)
    if len(rms) < 5:
        return None
    pk = rms.max()
    on = np.where(rms > pk * 0.15)[0]
    if len(on) < 3:
        return None
    a0, a1 = on[0], on[-1]
    env = np.convolve(rms[a0:a1 + 1], np.ones(3) / 3, "same")
    # Syllables: envelope peaks with a dip of 30 %+ between them
    syl, lo, hi, rising = 1, env[0], env[0], True
    for v in env[1:]:
        if rising:
            if v > hi:
                hi = v
            elif v < hi * 0.7:
                rising, lo = False, v
        else:
            if v < lo:
                lo = v
            elif v > lo / 0.7 and v > pk * 0.3:
                syl += 1
                rising, hi = True, v
    voiced = [(i, f0s[i]) for i in range(a0, a1 + 1) if f0s[i] > 0 and rms[i] > pk * 0.2]
    if len(voiced) < 3:
        return None
    semis = [12 * np.log2(f / 220.0) for _, f in voiced]
    n = len(semis)
    contour = [float(np.median(semis[: max(1, n // 4)])), float(np.median(semis[n // 3: max(n // 3 + 1, 2 * n // 3)])),
               float(np.median(semis[-max(1, n // 4):]))]
    fa = [lpc_formants(frames[i], sr) for i, _ in voiced[: max(2, n // 4)]]
    fb = [lpc_formants(frames[i], sr) for i, _ in voiced[-max(2, n // 4):]]
    fa = [f for f in fa if f]
    fb = [f for f in fb if f]
    if not fa or not fb:
        return None
    on_fr = x[a0 * hop: a0 * hop + int(0.02 * sr)]
    sp = np.abs(np.fft.rfft(on_fr * np.hanning(len(on_fr)))) + 1e-9
    burst = float(np.exp(np.mean(np.log(sp))) / np.mean(sp))
    return {"syl": syl, "len": (a1 - a0 + 1) * hop / sr, "c0": contour[0], "c1": contour[1], "c2": contour[2],
            "f1a": float(np.median([f[0] for f in fa])), "f2a": float(np.median([f[1] for f in fa])),
            "f1b": float(np.median([f[0] for f in fb])), "f2b": float(np.median([f[1] for f in fb])), "burst": burst}


def main():
    a = sys.argv[1:]
    audio, chart, side = a[0], a[1], a[2]
    diff = a[a.index("--difficulty") + 1] if "--difficulty" in a else "hard"
    gap = float(a[a.index("--gap") + 1]) if "--gap" in a else 0.0
    y, sr = sf.read(audio, always_2d=True)
    y = y.mean(axis=1)
    c = json.load(open(chart, encoding="utf-8"))
    notes = c["notes"].get(diff) or next(iter(c["notes"].values()))
    mine = [n for n in notes if (int(n["d"]) % 8 >= 4) == (side == "opponent")]
    other = sorted(float(n["t"]) for n in notes if (int(n["d"]) % 8 >= 4) != (side == "opponent"))
    allt = sorted(float(n["t"]) for n in notes)
    rows = {0: [], 1: [], 2: [], 3: []}
    for nt in mine:
        t = float(nt["t"])
        if float(nt.get("l", 0)) > 0:
            continue                                             # Taps only (holds are one long vowel)
        if gap and other:
            i = np.searchsorted(other, t)
            if min(abs(other[j] - t) for j in (i - 1, i) if 0 <= j < len(other)) < gap:
                continue
        nxt = [u for u in allt if u > t + 1]
        end = min(t + 500, nxt[0] if nxt else t + 500)
        if end - t < 100:
            continue
        r = shape(y[int(t / 1000 * sr): int(end / 1000 * sr)], sr)
        if r:
            rows[int(nt["d"]) % 4].append(r)
    allr = [r for v in rows.values() for r in v]
    if not allr:
        print("no clean notes")
        return
    def med(rs):
        return {k: round(float(np.median([r[k] for r in rs])), 3) for k in rs[0]}
    print("ALL", len(allr), json.dumps(med(allr)))
    print("syllables histogram", np.bincount([min(r["syl"], 5) for r in allr]).tolist())
    for lane in range(4):
        if rows[lane]:
            print("lane", lane, len(rows[lane]), json.dumps(med(rows[lane])))


if __name__ == "__main__":
    main()
