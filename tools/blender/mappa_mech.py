"""MAPPA-STYLE FILMS for THE MECHANISTS (levels 159-170). Same toolkit as mappa_tnff.py (cel materials, hero
rigs, lines, impact frames). One film per run:

  blender -b --factory-startup --python tools/blender/mappa_mech.py -- <hero_glb_dir> <out_dir> <film> [preview]

Films (lore by the user):
  mech_capture  (20 s, before 159) They run from that part of the Storm so they won't be suspects. The Nightmare
                Lord slips away into the dark - he is not with them. Storm Guards block the walkway: "TYUI"
                (Storm language: "ID" - never translated in the game). Hands up. The Warrior is thrown into a
                small cell (he isn't FTE); the Architect is dragged on, towards the blue sparks.
  mech_escape   (22 s, before 170) The ripping room. The machine is off, the Architect still cuffed into it; the
                guards murmur and walk away. The Warrior walks in covered in blood (about 30 inmates). The Nightmare
                Lord blows a hole in the ceiling, the alarm goes off, the Warrior snaps the cuffs, and all three
                jump through the hole into the sewers.
"""
import math
import os
import random
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mappa_timestop as M                                             # noqa: E402
import mappa_films as F                                                # noqa: E402
import mappa_tnff as T                                                 # noqa: E402

FPS = M.FPS
V = Vector
k01, ease, twos = M.k01, M.ease, M.twos
PI = math.pi
light, keyp, show, key_all, walk_to = T.light, T.keyp, T.show, T.key_all, T.walk_to


def run_to(rig, a, b, t, t0, t1, face, tt):
    """Like walk_to, but RUNNING (faster stride, leaning in)."""
    u = k01(t, t0, t1)
    p = V(a).lerp(V(b), u)
    M.place(rig, p.x, p.y, face)
    M.pose(rig, 1.0, 1.0, 0.22 if 0.0 < u < 1.0 else 0.0, tt * 12.0 if 0.0 < u < 1.0 else None, 0.0)
    if 0.0 < u < 1.0:
        for tag, s in (("n", 1.0), ("f", -1.0)):
            rig["sh_" + tag].rotation_euler.y = 0.8 * s * math.sin(tt * 12.0)
            rig["el_" + tag].rotation_euler.y = -1.2
    return p


def hands_up(rig, k):
    for tag in ("n", "f"):
        rig["sh_" + tag].rotation_euler.y = -2.75 * k
        rig["sh_" + tag].rotation_euler.x = (0.25 if tag == "n" else -0.25) * k
        rig["el_" + tag].rotation_euler.y = -0.35 * k


def chain_link(name, mat):
    """A unit chain along Z (scaled by F._seg): a thin bar + a few links."""
    root = M.cyl(name, 0.022, 1.0, (0, 0, 0), mat, line=0.0, seg=6)
    return root


# ============================================================
# FILM: mech_capture  (20 s)
# ============================================================
CAP_LEN = 20.0


def film_capture(glb_dir, out_dir, preview):
    F.setup_scene((0.03, 0.02, 0.05), 0.004)
    F.sky_dome((0.03, 0.02, 0.06), (0.14, 0.06, 0.20), (0.03, 0.02, 0.06), (0.14, 0.06, 0.20))
    rng = random.Random(159)
    frames = int(CAP_LEN * FPS)
    grate = M.mat_cel("grate", (0.26, 0.27, 0.31), rim=0.5, freeze=False)
    metal = M.mat_cel("metal", (0.34, 0.35, 0.40), rim=0.5, freeze=False)
    dark = M.mat_cel("dark", (0.05, 0.05, 0.06), freeze=False)
    rust = M.mat_cel("rust", (0.36, 0.20, 0.12), rim=0.3, freeze=False)
    cloud = M.mat_cel("storm_wall", (0.07, 0.06, 0.11), rim=0.6, freeze=False, shadow_tint=(0.15, 0.08, 0.3))
    beacon = M.mat_emit("beacon", (1.0, 0.12, 0.08), 7.0)
    spark_m = M.mat_emit("spark", (0.5, 0.8, 1.0), 9.0)
    # ---- The walkway through the Storm (x -34..6), a dark alcove on its left side at x -8
    M.box("walk", (40.0, 3.2, 0.2), (-14.0, 0, -0.1), grate, line=0.01)
    for i in range(40):
        M.box("slat", (0.05, 3.1, 0.02), (-33.5 + i, 0, 0.005), dark, line=0)
    for y in (-1.6, 1.6):
        M.box("rail", (40.0, 0.06, 0.06), (-14.0, y, 1.05), metal, line=0.006)
        for i in range(21):
            if y > 0 and -9.6 < -34.0 + i * 2.0 < -6.4:
                continue                                              # (the gap into the alcove)
            M.box("post", (0.06, 0.06, 1.05), (-34.0 + i * 2.0, y, 0.52), metal, line=0.006)
    M.box("alcove_floor", (3.0, 2.6, 0.2), (-8.0, 2.9, -0.1), rust, line=0.01)
    for x in (-9.5, -6.5):
        M.box("alcove_wall", (0.2, 2.6, 3.2), (x, 2.9, 1.5), rust, line=0.01)
    M.box("alcove_back", (3.2, 0.2, 3.2), (-8.0, 4.2, 1.5), rust, line=0.01)
    M.box("alcove_roof", (3.2, 2.8, 0.2), (-8.0, 2.9, 3.1), rust, line=0.01)
    beacons = []
    for i in range(7):
        x = -32.0 + i * 5.5
        M.cyl("pole", 0.05, 3.2, (x, -1.75, 1.6), metal, seg=8)
        beacons.append(M.sphere("beacon", 0.12, (x, -1.75, 3.25), beacon, line=0))
    for i in range(120):                                              # The Storm all around (clouds both sides, below)
        x = rng.uniform(-38, 10)
        y = rng.choice((-1, 1)) * rng.uniform(5.0, 18.0)
        z = rng.uniform(-8, 14)
        F.ell("cloud", rng.uniform(1.4, 3.2), (1, 0.8, 0.9), (x, y, z), cloud, seg=12, rings=8)
    bolts = [F.bolt("bolt%d" % i, V((-20 + i * 9, 14, 18)), V((-20 + i * 9, 12, 2)), M.mat_emit("bolt", (0.8, 0.85, 1.0), 8.0), rng) for i in range(3)]
    # ---- The cell block (x 20..32): a row of small cells; the Warrior's is the middle one
    blk = M.mat_cel("block", (0.30, 0.30, 0.33), rim=0.3, freeze=False)
    M.box("cb_floor", (14.0, 10.0, 0.2), (26.0, 0, -0.1), blk, line=0.01)
    M.box("cb_back", (14.0, 0.3, 3.6), (26.0, 3.6, 1.7), blk, line=0.01)
    M.box("cb_roof", (14.0, 10.0, 0.2), (26.0, 0, 3.5), blk, line=0)
    for x in (21.0, 23.5, 26.0, 28.5, 31.0):
        M.box("cb_div", (0.2, 2.4, 3.4), (x, 2.4, 1.7), blk, line=0.01)
    bars_fixed = []
    for cx in (22.25, 27.25, 29.75):
        for b in range(7):
            bars_fixed.append(M.cyl("bar", 0.035, 3.3, (cx - 1.05 + b * 0.35, 1.2, 1.65), metal, seg=8))
    door = M.empty("cell_door", (24.75 + 2.4, 1.2, 0))                 # The Warrior's door slides along x
    for b in range(7):
        M.cyl("door_bar", 0.035, 3.3, (-1.05 + b * 0.35, 0, 1.65), metal, seg=8, parent=door)
    M.box("door_frame", (2.4, 0.08, 0.08), (0, 0, 3.25), metal, line=0.006, parent=door)
    M.box("cot", (0.8, 1.6, 0.35), (24.1, 2.7, 0.18), rust, line=0.01)
    far_door = M.box("far_door", (0.2, 1.6, 2.6), (32.9, -2.0, 1.3), metal, line=0.01)
    far_glow = M.box("far_glow", (0.05, 1.4, 2.4), (32.78, -2.0, 1.25), M.mat_emit("blue", (0.4, 0.7, 1.0), 4.0), line=0)
    sparks = [M.sphere("spark", 0.04, (32.7, -2.0, 1.2), spark_m, line=0) for _ in range(14)]
    sp_rng = [(rng.uniform(-1, 1), rng.uniform(0.5, 2), rng.uniform(0, 1)) for _ in sparks]
    # ---- Lights
    sky = light("storm_sun", "SUN", (0, 0, 10), (0.65, 0.55, 1.0), 1.4)
    sky.rotation_euler = (0.9, 0.3, -1.2)
    flash = light("lightning", "POINT", (-10, 14, 16), (0.8, 0.85, 1.0), 0.0)
    flash.data.shadow_soft_size = 3.0
    spot = light("searchlight", "SPOT", (2.5, 0, 4.2), (1.0, 0.95, 0.85), 0.0, shadow=True)
    spot.data.spot_size = 0.9
    T.aim(spot, (-3.5, 0, 0.5))
    reds = [light("beacon%d" % i, "POINT", (-32.0 + i * 5.5, -1.5, 3.0), (1.0, 0.15, 0.1), 0.0) for i in range(7)]
    cb_lamp = light("cb_lamp", "AREA", (26.0, 0.0, 3.3), (0.85, 0.9, 1.0), 160.0)
    cb_lamp.data.size = 6.0
    blue = light("chair_glow", "POINT", (32.4, -2.0, 1.5), (0.4, 0.7, 1.0), 0.0)
    # ---- People
    arch = M.load_rig(os.path.join(glb_dir, "architect.glb"), F.HERO_ARCH, "A_")
    war = M.load_rig(os.path.join(glb_dir, "warrior.glb"), F.HERO_WAR, "W_")
    nl = T.nl_rig(glb_dir)
    dk = M.mat_cel("gun_dark", (0.03, 0.03, 0.04), freeze=False)
    guards = [T.storm_guard(glb_dir, "G%d_" % i, i < 3, dk) for i in range(5)]
    for f in range(1, frames + 1):
        t = (f - 1) / FPS
        tt = twos(t)
        on = [a <= t < a + 0.12 for a in (1.0, 3.4, 9.2)]
        flash.data.energy = 9000.0 * (1.0 if any(on) else 0.0)
        flash.data.keyframe_insert("energy", frame=f)
        for i, b in enumerate(bolts):
            show(b, on[i], f)
        for i, (bc, rl) in enumerate(zip(beacons, reds)):              # The beacons blink in a running wave
            lit = 1.0 if math.sin(t * 6.0 - i * 0.9) > 0.3 else 0.15
            rl.data.energy = 60.0 * lit
            rl.data.keyframe_insert("energy", frame=f)
            s = 0.6 + 0.6 * lit
            bc.scale = (s, s, s)
            keyp(bc, f, "scale")
        spot.data.energy = 2600.0 * ease(k01(t, 5.9, 6.05)) if t < 14.0 else 0.0
        spot.data.keyframe_insert("energy", frame=f)
        # ---- THE ARCHITECT: run, skid, hands up; then two guards drag him past the cells
        if t < 14.0:
            if t < 6.1:
                run_to(arch, (-30.0, -0.5), (-4.2, -0.5), t, 0.0, 6.1, 0.0, tt)
            else:
                M.place(arch, -4.2, -0.5, 0.0)
                M.pose(arch, 1.0, 1.0, -0.15 * (1.0 - ease(k01(t, 6.1, 6.6))), None, 0.0)
                hands_up(arch, ease(k01(t, 10.2, 10.8)))
        else:
            p = walk_to(arch, (20.8, -2.0), (32.0, -2.0), t, 14.6, 19.6, 0.0, tt)
            arch["head"].rotation_euler.y = 0.35                         # Head down
            for tag in ("n", "f"):
                arch["sh_" + tag].rotation_euler.y = 0.5                # Arms pinned behind
                arch["el_" + tag].rotation_euler.y = -0.9
        key_all(arch, f)
        # ---- THE WARRIOR: run, stop, hands up; thrown into the small cell
        if t < 14.0:
            if t < 6.2:
                run_to(war, (-30.6, 0.5), (-4.6, 0.5), t, 0.0, 6.2, 0.0, tt)
            else:
                M.place(war, -4.6, 0.5, 0.0)
                M.pose(war, 1.0, 1.0, -0.15 * (1.0 - ease(k01(t, 6.2, 6.7))), None, 0.0)
                hands_up(war, ease(k01(t, 10.6, 11.2)))
        else:
            shove = ease(k01(t, 15.2, 15.7))
            stumble = ease(k01(t, 15.7, 16.3))
            up = ease(k01(t, 17.0, 17.6))
            M.place(war, 24.75, -1.2 + 2.8 * shove + 0.3 * stumble - 0.4 * up, PI / 2 if up < 0.5 else -PI / 2)
            st = 1.0 - 0.75 * stumble + 0.75 * up
            M.pose(war, st, st, 0.35 * shove * (1.0 - up), tt * 9.0 if 0.0 < shove < 1.0 or 0.0 < up < 1.0 else None, 0.0)
            if t > 17.6:                                                 # ...gets up and grips the bars, watching them take him
                for tag in ("n", "f"):
                    war["sh_" + tag].rotation_euler.y = -1.45
                    war["el_" + tag].rotation_euler.y = -0.5
                war["head"].rotation_euler.z = -0.5
        key_all(war, f)
        # ---- THE NIGHTMARE LORD: runs with them, then slips into the dark alcove and is gone
        if t < 5.2:
            run_to(nl, (-31.4, 0.0), (-8.6, 0.6), t, 0.0, 5.2, 0.0, tt)
        else:
            run_to(nl, (-8.6, 0.6), (-8.2, 3.6), t, 5.2, 5.9, PI / 2, tt)
        nl["root"].scale = (1, 1, 1) if t < 6.0 else (0, 0, 0)
        key_all(nl, f)
        # ---- THE STORM GUARDS: three block the walkway (guns up), two come round behind
        for i, g in enumerate(guards):
            if t < 14.0:
                if i < 3:
                    gy = (-0.9, 0.0, 0.9)[i]
                    walk_to(g, (2.6 + i * 0.3, gy), (0.6 + 0.4 * abs(gy), gy), t, 5.6, 6.6, PI, tt)
                    g["sh_n"].rotation_euler.y = -1.5 * ease(k01(t, 6.0, 6.4))   # Guns on them
                    g["el_n"].rotation_euler.y = 0.0
                    if i == 1 and 7.8 <= t < 10.0:
                        g["head"].rotation_euler.y = -0.06 + 0.1 * abs(math.sin(tt * 6.0))   # "TYUI"
                else:
                    gy = (-0.6, 0.6)[i - 3]
                    walk_to(g, (-14.0, gy), (-6.0, gy), t, 9.6, 12.4, 0.0, tt)
                vis = t >= 5.5 if i < 3 else t >= 9.5
                g["root"].scale = (1, 1, 1) if vis else (0, 0, 0)
            else:
                if i < 2:                                               # Two drag the Architect along
                    walk_to(g, (20.8, -2.0 + (i * 2 - 1) * 0.65), (32.0, -2.0 + (i * 2 - 1) * 0.65), t, 14.6, 19.6, 0.0, tt)
                elif i == 2:                                            # One shoves the Warrior, then shuts the door
                    M.place(g, 24.75, -2.2 + 1.2 * ease(k01(t, 15.0, 15.6)), PI / 2)
                    M.pose(g, 1.0, 1.0, 0.0, None, ease(k01(t, 15.0, 15.4)) * (1.0 - ease(k01(t, 15.8, 16.2))))
                    if t > 17.2:
                        g["head"].rotation_euler.y = -0.06 + 0.1 * abs(math.sin(tt * 5.0))
                else:
                    M.place(g, 22.0 + (i - 3) * 1.0, -3.4, PI / 2)
                    M.pose(g, 1.0, 1.0, 0.0, None, 0.0)
                g["root"].scale = (1, 1, 1)
            key_all(g, f)
        # The cell door slams at 16.2; the far door glows blue and spits sparks (the chair is waiting)
        door.location = (24.75 + 2.4 * (1.0 - ease(k01(t, 15.9, 16.2))), 1.2, 0)
        keyp(door, f, "location")
        zap = 1.0 if t > 18.0 and int(t * 9.0) % 3 != 0 else 0.25
        blue.data.energy = (90.0 * zap) if t > 14.0 else 0.0
        blue.data.keyframe_insert("energy", frame=f)
        for sp, (dy, up, ph) in zip(sparks, sp_rng):
            k = (t * 1.6 + ph) % 1.0
            sp.location = (32.7 - 0.6 * k, -2.0 + dy * k, 1.2 + up * k - 2.5 * k * k)
            s = 1.0 if t > 18.0 else 0.0
            sp.scale = (s, s, s)
            keyp(sp, f, "location", "scale")
    F.finish_interp()

    # ---- Cameras
    F.shot("C1", 0.0, 3.0, lambda u, t: (V((-34.0 + 9.0 * ease(u), -6.0, 1.4)), V((-27.0 + 9.0 * ease(u), 0, 1.2)), 28), frames)
    F.shot("C2", 3.0, 5.6, lambda u, t: (V((-2.4, -1.0, 1.1)).lerp(V((-2.8, -0.9, 1.2)), ease(u)), V((-12.0, 0.6, 1.3)), 28), frames,
           focus=lambda u, t, p: max(0.5, (p - V((-30.0 + 26.0 * (t / 6.1), 0.0, 1.3))).length), fstop=2.8)
    F.shot("C3", 5.6, 7.6, lambda u, t: (V((-8.4, -1.3, 0.55)).lerp(V((-8.0, -1.2, 0.6)), ease(u)), V((0.8, 0.0, 1.5)), 24), frames, shake=0.01)
    F.shot("C4", 7.6, 10.2, lambda u, t: (V((-2.6, 0.25, 1.62)).lerp(V((-1.8, 0.15, 1.7)), ease(u)), V((1.0, 0.0, 2.0)), 34), frames,
           focus=lambda u, t, p: (p - V((1.0, 0.0, 2.0))).length, fstop=1.8)
    F.shot("C5", 10.2, 14.0, lambda u, t: (V((-1.0, -3.6, 1.2)).lerp(V((-1.6, -4.2, 1.6)), ease(u)), V((-4.6, 0.0, 1.4)), 26), frames)
    F.shot("C6", 14.0, 17.4, lambda u, t: (V((24.75, 3.3, 1.6)).lerp(V((24.9, 3.25, 1.4)), ease(u)), V((24.75, -1.0, 1.0)), 20), frames, shake=0.004)
    F.shot("C7", 17.4, CAP_LEN, lambda u, t: (V((30.2, -3.4, 0.9)).lerp(V((30.6, -3.6, 0.85)), ease(u)), V((25.6, 0.6, 1.5)), 24), frames)
    F.compositor(frames, CAP_LEN, [(6.0, 6.083), (6.1, 6.183, "inv"), (10.2, 10.283, "inv"), (15.4, 15.483), (16.2, 16.283, "inv"),
                                   (16.35, 16.433)],
                 grade=((0.97, 0.98, 1.04), (1.04, 0.99, 0.96)))
    F.render(out_dir, "mech_capture", CAP_LEN, preview, (1.5, 4.0, 5.5, 6.5, 8.5, 11.0, 13.0, 14.5, 15.6, 16.5, 18.0, 19.5))


# ============================================================
# FILM: mech_escape  (22 s)
# ============================================================
ESC_LEN = 22.0
HOLE = V((-1.2, 0.0))                                                  # Where the ceiling gives way (x, y)
CEIL = 4.6


def film_escape(glb_dir, out_dir, preview):
    F.setup_scene((0.02, 0.01, 0.01), 0.012)
    rng = random.Random(170)
    frames = int(ESC_LEN * FPS)
    concrete = M.mat_cel("concrete", (0.30, 0.29, 0.28), rim=0.3, freeze=False)
    metal = M.mat_cel("metal", (0.30, 0.31, 0.35), rim=0.5, freeze=False)
    hazard = M.mat_cel("hazard", (0.85, 0.65, 0.08), rim=0.2, freeze=False)
    dark = M.mat_cel("dark", (0.04, 0.04, 0.05), freeze=False)
    chain_m = M.mat_cel("chain", (0.45, 0.45, 0.48), rim=0.6, freeze=False)
    oil = M.mat_emit("oil", (0.05, 0.04, 0.03), 0.3)
    fire_m = M.mat_emit("fire", (1.0, 0.55, 0.15), 9.0)
    blood = M.mat_cel("blood", (0.75, 0.02, 0.03), rim=0.2, freeze=False, shadow_tint=(0.4, 0.0, 0.05))
    sewer_m = M.mat_emit("sewer_dark", (0.10, 0.22, 0.12), 1.2)
    # ---- The ripping room (x -6..6, y -5..5)
    M.box("floor", (12.4, 10.4, 0.2), (0, 0, -0.1), concrete, line=0.01)
    M.box("back", (12.4, 0.3, CEIL), (0, 5.1, CEIL / 2), concrete, line=0.01)
    M.box("left", (0.3, 10.4, CEIL), (-6.1, 0, CEIL / 2), concrete, line=0.01)
    M.box("right_a", (0.3, 3.6, CEIL), (6.1, 3.3, CEIL / 2), concrete, line=0.01)
    M.box("right_b", (0.3, 3.6, CEIL), (6.1, -3.3, CEIL / 2), concrete, line=0.01)
    M.box("right_top", (0.3, 3.0, 1.6), (6.1, 0, CEIL - 0.8), concrete, line=0.01)
    door = M.box("door", (0.12, 3.0, 3.0), (6.05, 0, 1.5), metal, line=0.01)
    # The ceiling: tiles, the ones over HOLE blow out
    tiles = []
    for ix in range(-6, 6):
        for iy in range(-5, 5):
            c = V((ix + 0.5, iy + 0.5))
            d = (c - HOLE).length
            tl = M.box("ceil", (1.0, 1.0, 0.25), (c.x, c.y, CEIL + 0.12), concrete, line=0.006)
            if d < 1.3:
                tiles.append((tl, c, V((rng.uniform(-1, 1), rng.uniform(-1, 1), 0)) * 2.5, rng.uniform(1.5, 4.0)))
    M.box("sewer_above", (6.0, 6.0, 0.2), (HOLE.x, HOLE.y, CEIL + 2.4), sewer_m, line=0)  # (dark sewer above the hole)
    for y in (-1.2, 1.2):
        M.box("sewer_wall", (6.0, 0.3, 2.2), (HOLE.x, y + HOLE.y + (0.9 if y > 0 else -0.9), CEIL + 1.3), sewer_m, line=0)
    for i in range(10):                                                # Hazard stripes along the walls
        M.box("stripe", (0.6, 0.04, 0.25), (-5.4 + i * 1.2, 4.93, 0.3), hazard if i % 2 == 0 else dark, line=0)
    M.box("oil", (2.6, 1.8, 0.01), (0.6, -0.8, 0.006), oil, line=0)
    # The machine: a platform, a frame, four winches in the corners
    M.box("platform", (1.6, 1.6, 0.3), (0.0, 2.4, 0.15), metal, line=0.01)
    for y in (1.2, 3.6):
        M.box("frame_post", (0.18, 0.18, 3.6), (0.0, y, 1.8), metal, line=0.008)
    M.box("frame_top", (0.18, 2.6, 0.18), (0.0, 2.4, 3.6), metal, line=0.008)
    winch_pts = [V((0.0, 0.2, 3.4)), V((0.0, 4.6, 3.4)), V((0.0, 0.6, 0.3)), V((0.0, 4.2, 0.3))]
    for p in winch_pts:
        M.cyl("winch", 0.28, 0.4, (p.x - 0.1, p.y, p.z), hazard, seg=12)
    # The Architect, cuffed spread-eagle (facing -x, towards the room)
    arch = M.load_rig(os.path.join(glb_dir, "architect.glb"), F.HERO_ARCH, "A_")
    war = M.load_rig(os.path.join(glb_dir, "warrior.glb"), F.HERO_WAR, "W_")
    for part, (x, y, z, r) in {"hips": (0.0, 0.06, 0.08, 0.12), "sh_n": (0.0, 0.0, -0.2, 0.09), "el_f": (0.05, 0.0, -0.18, 0.08),
                               "head": (0.08, 0.05, 0.05, 0.07), "knee_n": (0.06, 0.0, -0.1, 0.08)}.items():
        F.ell("blood_" + part, r, (1.0, 1.4, 0.6), (x, y, z), blood, parent=war[part], seg=10, rings=6)
    for part in ("el_n", "el_f"):                                      # Bloody fists + forearms
        F.ell("blood_fist", 0.085, (1, 1, 1), (0.0, 0.0, -0.4), blood, parent=war[part], seg=10, rings=6)
        F.ell("blood_arm", 0.07, (1.0, 1.0, 2.2), (0.03, 0.0, -0.2), blood, parent=war[part], seg=10, rings=6)
    for i in range(9):                                                 # Splatter all over the chest + legs
        part = ("hips", "hips", "hips", "hip_n", "hip_f", "knee_f", "sh_f", "head", "hips")[i]
        F.ell("blood_sp", rng.uniform(0.05, 0.1), (1.0, 1.3, 0.7), (rng.uniform(0.08, 0.16), rng.uniform(-0.15, 0.15), rng.uniform(-0.3, 0.6) if part == "hips" else -0.2),
              blood, parent=war[part], seg=8, rings=6)
    nl = T.nl_rig(glb_dir)
    dk = M.mat_cel("gun_dark", (0.03, 0.03, 0.04), freeze=False)
    guards = [T.storm_guard(glb_dir, "G%d_" % i, i == 0, dk) for i in range(2)]
    cuffs = [M.cyl("chain", 0.03, 1.0, (0, 0, 0), chain_m, line=0.0, seg=6) for _ in range(4)]
    fallen = [M.cyl("fallen", 0.03, 1.0, (0, 0, 0), chain_m, line=0.0, seg=6) for _ in range(4)]
    debris = []
    for i in range(26):
        d = M.box("debris", (rng.uniform(0.15, 0.45),) * 3, (0, 0, 0), concrete, line=0.006)
        debris.append((d, V((rng.uniform(-1.6, 1.6), rng.uniform(-1.6, 1.6), rng.uniform(-1.0, 2.0))), rng.uniform(0, 0.3), rng.uniform(-6, 6)))
    fireball = F.ell("fireball", 1.0, (1, 1, 0.6), (HOLE.x, HOLE.y, CEIL), fire_m, seg=16, rings=10)
    # ---- Lights
    work = light("work", "POINT", (2.5, -2.0, 3.8), (1.0, 0.55, 0.4), 220.0, shadow=True)
    work.data.shadow_soft_size = 0.4
    door_l = light("door_light", "POINT", (7.5, 0.0, 1.8), (0.9, 0.95, 1.0), 0.0)
    boom = light("boom", "POINT", (HOLE.x, HOLE.y, CEIL - 0.6), (1.0, 0.6, 0.25), 0.0)
    boom.data.shadow_soft_size = 1.0
    alarms = []
    for i, (x, y) in enumerate(((-5.6, 4.6), (5.6, 4.6), (-5.6, -4.6))):
        sp = light("alarm%d" % i, "SPOT", (x, y, CEIL - 0.3), (1.0, 0.05, 0.02), 0.0)
        sp.data.spot_size = 0.7
        alarms.append(sp)
        M.cyl("alarm_lamp", 0.12, 0.2, (x, y, CEIL - 0.2), M.mat_emit("alarm_red", (1.0, 0.1, 0.05), 6.0), seg=10)
    hole_l = light("hole_light", "AREA", (HOLE.x, HOLE.y, CEIL + 2.0), (0.4, 0.8, 0.5), 0.0)
    hole_l.data.size = 2.0
    hole_l.rotation_euler = (PI, 0, 0)
    blown = 9.6
    cuffed = True
    for f in range(1, frames + 1):
        t = (f - 1) / FPS
        tt = twos(t)
        # ---- The Architect in the machine; freed at 13.6, then runs to the hole and jumps (17.0)
        if t < 13.9:
            M.place(arch, -0.2, 2.4, PI)
            M.pose(arch, 1.0, 0.7 + 0.3 * ease(k01(t, 9.6, 10.2)), 0.0, None, 0.0)
            arch["root"].location.z = 0.32
            for tag, s in (("n", -1.0), ("f", 1.0)):                   # Arms + legs pulled wide by the chains
                arch["sh_" + tag].rotation_euler = (s * -2.0, 0.0, 0.0)
                arch["el_" + tag].rotation_euler.y = 0.0
                arch["hip_" + tag].rotation_euler.x = s * -0.45
            if 12.4 <= t < 13.9:                                         # (the Warrior's hands on the cuffs: he lifts his head)
                arch["head"].rotation_euler.y = -0.1
            cuffed = t < 13.6
        elif t < 15.6:
            land = ease(k01(t, 13.9, 14.3))
            M.place(arch, -0.4 - 0.3 * land, 2.4 + 0.3 * land, PI)
            M.pose(arch, 1.0 - 0.6 * land + 0.6 * ease(k01(t, 14.6, 15.2)), 1.0, 0.1, None, 0.0)
            arch["root"].location.z = 0.32 * (1.0 - land)
        else:
            p = run_to(arch, (-0.7, 2.7), (HOLE.x + 0.3, HOLE.y + 0.4), t, 15.6, 16.8, PI + 0.6, tt)
            jump = ease(k01(t, 17.0, 17.6))
            arch["root"].location.z = 0.0 + 5.0 * jump
            if jump > 0.0:
                hands_up(arch, 1.0)
        arch["root"].scale = (1, 1, 1) if t < 17.6 else (0, 0, 0)
        key_all(arch, f)
        # The chains: taut while cuffed; snapped, they lie on the floor
        bpy.context.view_layer.update()
        ends = []
        for tag in ("n", "f"):
            ends.append(arch["el_" + tag].matrix_world @ V((0, 0, -0.42)))
        for tag in ("n", "f"):
            ends.append(arch["knee_" + tag].matrix_world @ V((0, 0, -0.45)))
        order = [ends[0], ends[1], ends[2], ends[3]]
        wp = [winch_pts[0], winch_pts[1], winch_pts[2], winch_pts[3]]
        wp = sorted(wp, key=lambda q: (-q.z, q.y))
        tops = sorted(order[:2], key=lambda q: q.y)
        bots = sorted(order[2:], key=lambda q: q.y)
        pairs = [(wp[0], tops[0]), (wp[1], tops[1]), (wp[2], bots[0]), (wp[3], bots[1])]
        for i, (c, fl, (w, e)) in enumerate(zip(cuffs, fallen, pairs)):
            snap_t = 13.0 if i % 2 == 0 else 13.6
            if t < snap_t:
                F._seg(c, w, e)
                fl.scale = (0, 0, 0)
            else:
                c.scale = (0, 0, 0)
                F._seg(fl, w, V((w.x - 0.8, w.y + (0.3 if w.y < 2.4 else -0.3), 0.04)))
            keyp(c, f, "location", "rotation_euler", "scale")
            keyp(fl, f, "location", "rotation_euler", "scale")
        # ---- The guards murmur at the machine, then walk out (door at x 6)
        for i, g in enumerate(guards):
            gy = (-1.0, 0.4)[i]
            if t < 3.0:
                M.place(g, 2.2 + 0.3 * i, gy, PI / 2 + (0.9 if i == 0 else -0.9))
                M.pose(g, 1.0, 1.0, 0.0, None, 0.0)
                g["head"].rotation_euler.y = -0.06 + 0.1 * abs(math.sin(tt * (5.0 + i)))          # Murmuring
                g["head"].rotation_euler.z = 0.4 * math.sin(t * 1.3 + i)
            else:
                walk_to(g, (2.2 + 0.3 * i, gy), (8.0, gy * 0.3), t, 3.0 + 0.4 * i, 5.6 + 0.4 * i, 0.0, tt)
            g["root"].scale = (1, 1, 1) if t < 6.2 else (0, 0, 0)
            key_all(g, f)
        op = ease(k01(t, 3.0, 3.5)) * (1.0 - ease(k01(t, 5.9, 6.3))) + ease(k01(t, 7.0, 7.4))
        door.location = (6.05, 0, 1.5 + 2.9 * min(op, 1.0))
        keyp(door, f, "location")
        door_l.data.energy = 300.0 * min(op, 1.0)
        door_l.data.keyframe_insert("energy", frame=f)
        # ---- THE WARRIOR: walks in covered in blood; looks up at the blast; snaps the cuffs; jumps first
        if t < 7.2:
            M.place(war, 8.5, 0.0, PI)
            war["root"].scale = (0, 0, 0)
        else:
            war["root"].scale = (1, 1, 1)
            if t < 9.6:
                walk_to(war, (7.6, 0.0), (3.6, 0.4), t, 7.4, 9.5, PI, tt)
                war["head"].rotation_euler.y = 0.15                      # Head low, walking slow
            elif t < 11.0:
                M.place(war, 3.6, 0.4, PI)
                M.pose(war, 1.0 - 0.3 * ease(k01(t, 9.6, 9.8)) + 0.3 * ease(k01(t, 10.0, 10.6)), 1.0, -0.1, None, 0.0)
                war["head"].rotation_euler.y = -0.5                      # Looking up at the hole
            elif t < 12.4:
                walk_to(war, (3.6, 0.4), (-1.1, 1.7), t, 11.0, 12.3, PI * 0.9, tt)
            elif t < 15.4:
                M.place(war, -1.1, 1.7, 0.6)
                M.pose(war, 1.0, 1.0, 0.0, None, 0.0)
                pull = ease(k01(t, 12.5, 12.9))
                yank = 1.0 if 12.95 <= t < 13.1 or 13.55 <= t < 13.7 else 0.0
                war["sh_n"].rotation_euler.y = -2.2 * pull - 0.3 * yank
                war["sh_f"].rotation_euler.y = -1.4 * pull - 0.3 * yank
                war["el_n"].rotation_euler.y = -0.4
                war["hips"].rotation_euler.y = -0.12 * yank
            else:
                run_to(war, (-1.1, 1.7), (HOLE.x - 0.3, HOLE.y - 0.4), t, 15.4, 16.2, PI + 0.4, tt)
                jump = ease(k01(t, 16.4, 17.0))
                war["root"].location.z = 5.0 * jump
                if jump > 0.0:
                    hands_up(war, 1.0)
            if t >= 17.0:
                war["root"].scale = (0, 0, 0)
        key_all(war, f)
        # ---- THE BLAST: the tiles over HOLE fly; debris rains; a fireball; then the hole glows green
        b = t - blown
        for tl, c, push, spin in tiles:
            if b < 0:
                tl.location = (c.x, c.y, CEIL + 0.12)
                tl.rotation_euler = (0, 0, 0)
            else:
                tl.location = (c.x + push.x * b, c.y + push.y * b, max(0.12, CEIL + 0.12 + 3.0 * b - 9.8 * b * b))
                tl.rotation_euler = (spin * min(b, 0.9), spin * 0.6 * min(b, 0.9), 0)
            keyp(tl, f, "location", "rotation_euler")
        for d, vel, delay, spin in debris:
            bb = b - delay
            if bb < 0:
                d.scale = (0, 0, 0)
                d.location = (HOLE.x, HOLE.y, CEIL)
            else:
                d.scale = (1, 1, 1)
                d.location = (HOLE.x + vel.x * bb, HOLE.y + vel.y * bb, max(0.1, CEIL + vel.z * bb - 4.9 * bb * bb))
                d.rotation_euler = (spin * min(bb, 1.0), spin * 0.5 * min(bb, 1.0), 0)
            keyp(d, f, "location", "rotation_euler", "scale")
        fb = ease(k01(b, 0.0, 0.25)) * (1.0 - ease(k01(b, 0.25, 0.9))) if b >= 0 else 0.0
        fireball.scale = (1.6 * fb + 0.001, 1.6 * fb + 0.001, 1.0 * fb + 0.001)
        keyp(fireball, f, "scale")
        boom.data.energy = 30000.0 * fb + (800.0 * (1.0 - k01(b, 0.9, 3.0)) if b > 0.9 else 0.0)
        boom.data.keyframe_insert("energy", frame=f)
        hole_l.data.energy = 400.0 * k01(b, 1.5, 2.5) if b > 0 else 0.0
        hole_l.data.keyframe_insert("energy", frame=f)
        work.data.energy = 220.0 if b < 0 else 120.0 + 40.0 * math.sin(t * 23.0)
        work.data.keyframe_insert("energy", frame=f)
        # ---- THE ALARM: red beams spinning from 10.0
        for i, sp in enumerate(alarms):
            sp.data.energy = 6000.0 if t >= 10.0 else 0.0
            sp.data.keyframe_insert("energy", frame=f)
            a = t * 5.0 + i * 2.1
            sp.rotation_euler = (1.0, 0.0, a)
            keyp(sp, f, "rotation_euler")
        # ---- THE NIGHTMARE LORD at the edge of the hole, looking down, reaching for them
        if t < 10.4:
            nl["root"].scale = (0, 0, 0)
        else:
            nl["root"].scale = (1, 1, 1)
            M.place(nl, HOLE.x + 1.75, HOLE.y, PI)
            M.pose(nl, 0.0, 0.2, 0.55, None, 0.0)
            nl["root"].location.z = CEIL + 0.25
            reach = ease(k01(t, 15.8, 16.4)) * (1.0 - ease(k01(t, 17.6, 18.2)))
            nl["sh_n"].rotation_euler.y = -0.6 - 1.4 * reach
            nl["sh_f"].rotation_euler.y = -0.3 - 1.2 * reach
            if t >= 18.4:
                nl["root"].scale = (0, 0, 0)                            # ...and he's gone too
        key_all(nl, f)
    F.finish_interp()

    # ---- Cameras
    F.shot("E1", 0.0, 3.0, lambda u, t: (V((-4.6, -3.6, 1.3)).lerp(V((-3.8, -3.0, 1.5)), ease(u)), V((0.0, 2.4, 2.0)), 26), frames,
           focus=lambda u, t, p: (p - V((0.0, 2.4, 2.0))).length, fstop=2.4)
    F.shot("E2", 3.0, 7.0, lambda u, t: (V((-1.4, 1.2, 2.2)), V((6.0, 0.0, 1.5)).lerp(V((6.0, 0.0, 1.9)), ease(u)), 30), frames)
    F.shot("E3", 7.0, 9.6, lambda u, t: (V((2.0, -0.4, 0.35)).lerp(V((2.4, -0.3, 0.4)), ease(u)), V((6.2, 0.1, 1.7)), 22), frames,
           focus=lambda u, t, p: max(0.5, (p - V((7.6 - 4.0 * k01(t, 7.4, 9.5), 0.2, 1.4))).length), fstop=2.0)
    F.shot("E4", 9.6, 11.0, lambda u, t: (V((4.6, -1.4, 1.4)), V((HOLE.x, HOLE.y, CEIL)), 20), frames, shake=0.06)
    F.shot("E5", 11.0, 12.5, lambda u, t: (V((HOLE.x - 1.6, HOLE.y - 1.4, 1.0)), V((HOLE.x + 1.6, HOLE.y, CEIL + 0.6)), 24), frames, shake=0.01)
    F.shot("E6", 12.5, 15.4, lambda u, t: (V((-2.9, 4.0, 1.8)).lerp(V((-2.6, 3.8, 1.9)), ease(u)), V((-0.5, 2.0, 1.8)), 26), frames, shake=0.008,
           focus=lambda u, t, p: (p - V((-0.6, 2.2, 1.9))).length, fstop=2.4)
    F.shot("E7", 15.4, 18.6, lambda u, t: (V((3.8, -3.4, 1.2)).lerp(V((3.2, -3.0, 1.0)), ease(u)), V((HOLE.x, HOLE.y, 2.0 + 1.6 * ease(u))), 22), frames)
    F.shot("E8", 18.6, ESC_LEN, lambda u, t: (V((HOLE.x + 0.3, HOLE.y - 0.3, 0.9)).lerp(V((HOLE.x + 0.1, HOLE.y - 0.1, 0.5)), ease(u)),
                                              V((HOLE.x, HOLE.y, CEIL + 3.0)), 18), frames)
    F.compositor(frames, ESC_LEN, [(7.0, 7.083), (9.6, 9.683, "inv"), (9.72, 9.803), (9.85, 9.933, "inv"), (13.0, 13.083, "inv"),
                                   (13.6, 13.683), (16.4, 16.483, "inv")],
                 grade=((1.0, 0.97, 0.96), (1.08, 0.98, 0.92)))
    F.render(out_dir, "mech_escape", ESC_LEN, preview, (1.5, 4.0, 6.0, 8.0, 9.7, 10.5, 11.6, 13.0, 14.5, 16.0, 16.8, 19.0, 21.0))


def main():
    argv = sys.argv[sys.argv.index("--") + 1:]
    glb_dir, out_dir, film = os.path.abspath(argv[0]), os.path.abspath(argv[1]), argv[2]
    preview = len(argv) > 3 and argv[3] == "preview"
    os.makedirs(out_dir, exist_ok=True)
    {"mech_capture": film_capture, "mech_escape": film_escape}[film](glb_dir, out_dir, preview)


if __name__ == "__main__":
    main()
