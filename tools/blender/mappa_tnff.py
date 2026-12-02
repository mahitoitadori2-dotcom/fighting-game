"""MAPPA-STYLE FILMS for THE NEED FOR FREEDOM (levels 149-158). Same toolkit as mappa_films.py /
mappa_timestop.py (cel materials, hero rigs, lines, impact frames). One film per run:

  blender -b --factory-startup --python tools/blender/mappa_tnff.py -- <hero_glb_dir> <out_dir> <film> [preview]

Films:
  tnff_door     (28.5 s, before 149) The three on the bridge, the Nightmare Lord scans a keycard, the door into
                the Storm opens. Then the WARRIOR'S EYES: the decontamination room, footsteps behind the second
                door, the Architect and the Warrior hide in the corners, two STORM GUARDS walk in (black cloudy
                mass in suits, one with a handgun), the Storm language, one leaves, the other stays - the Architect
                subdues him, takes his uniform and his gun, and we walk on.
  tnff_hideout  (14 s, before 158) A sewer hideout. A flying camera; they talk, we don't hear them. The plan on
                the table: OPERATION: TAKEDOWN.
  tnff_keys     (11 s, in 158) The Liver behind glass. Three keys into IMMEDIATE SHUTDOWN.
  tnff_storm    (14 s, end of 158) The Storm from outside loses its substance: under its skin, every material
                in the world squished together.
"""
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mappa_timestop as M                                             # noqa: E402
import mappa_films as F                                                # noqa: E402

FPS = M.FPS
V = Vector
k01, ease, twos = M.k01, M.ease, M.twos
PI = math.pi


# ============================================================
# HELPERS
# ============================================================
def light(name, kind, loc, col, energy, shadow=False, size=None):
    ld = bpy.data.lights.new(name, kind)
    ld.color = col
    ld.energy = energy
    if size is not None and hasattr(ld, "shadow_soft_size"):
        ld.shadow_soft_size = size
    ob = bpy.data.objects.new(name, ld)
    M.SC.collection.objects.link(ob)
    ob.location = loc
    if shadow:
        ob["shadow"] = True
    return ob


def aim(ob, at):
    ob.rotation_euler = (V(at) - ob.location).to_track_quat("-Z", "Y").to_euler()


def text(name, body, loc, size, mat, rot=(0, 0, 0)):
    cu = bpy.data.curves.new(name, "FONT")
    cu.body = body
    cu.size = size
    cu.align_x = "CENTER"
    cu.align_y = "CENTER"
    cu.extrude = 0.002
    ob = bpy.data.objects.new(name, cu)
    M.SC.collection.objects.link(ob)
    ob.data.materials.append(mat)
    ob.location = loc
    ob.rotation_euler = rot
    return ob


def tube(name, r, length, loc, mat, seg=32):
    """An open tube along x (tunnels: the camera can be inside it)."""
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=False, segments=seg, radius1=r, radius2=r, depth=length)
    ob = M.obj_from_bm(name, bm, mat, line=0.0)
    ob.location = loc
    ob.rotation_euler = (0, PI / 2, 0)
    return ob


def cone(name, r, h, loc, mat, parent=None, seg=8):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r, radius2=0.0, depth=h)
    ob = M.obj_from_bm(name, bm, mat, line=0.005, parent=parent)
    ob.location = loc
    return ob


def keyp(ob, f, *props):
    for p in props:
        ob.keyframe_insert(p, frame=f)


def show(ob, on, f):
    s = 1.0 if on else 0.0
    ob.scale = (s, s, s)
    ob.keyframe_insert("scale", frame=f)


C = {"freeze": False}
SUIT = (0.05, 0.05, 0.07)
CLOUD = (0.045, 0.04, 0.07)
STORM_GUARD = {"leg": (SUIT, C), "arm": (SUIT, C), "chest": ((0.07, 0.07, 0.09), C),
               "belt": ((0.45, 0.2, 0.75), {"freeze": False, "glow": 1.0}), "foot": ((0.02, 0.02, 0.03), C),
               "hand": (CLOUD, C), "head_col": (CLOUD, {"freeze": False, "rim": 0.8}),
               "dark": ((0.75, 0.5, 1.0), {"freeze": False, "glow": 3.0})}
ARCH_SUIT = dict(F.HERO_ARCH)
for _k in ("leg", "arm", "chest"):
    ARCH_SUIT[_k] = (SUIT, C)
ARCH_SUIT["belt"] = ((0.45, 0.2, 0.75), {"freeze": False, "glow": 1.0})


def gun(parent, m_dark):
    g = M.empty("gun", (0.12, 0, -0.47), parent)
    M.box("gun_body", (0.30, 0.055, 0.09), (0.06, 0, 0.02), m_dark, line=0.004, parent=g)
    M.box("gun_grip", (0.07, 0.05, 0.13), (-0.04, 0, -0.06), m_dark, line=0.004, parent=g)
    return g


def storm_guard(glb_dir, prefix, with_gun, m_dark):
    cloud = M.mat_cel(prefix + "cloud", CLOUD, freeze=False, rim=0.8, shadow_tint=(0.2, 0.1, 0.35))
    rig = M.load_rig(os.path.join(glb_dir, "warrior.glb"), STORM_GUARD, prefix)
    rng = random.Random(len(prefix) * 31 + ord(prefix[0]))
    for i in range(8):                                                 # The Storm's black mass, puffing out of the suit
        a = i * math.tau / 8
        F.ell("puff", rng.uniform(0.06, 0.10), (1, 1, 0.8), (0.02 + 0.2 * math.cos(a), 0.2 * math.sin(a), 0.1 + 0.08 * math.sin(a * 2)), cloud,
              parent=rig["head"], seg=10, rings=6)
    for i in range(5):
        a = i * math.tau / 5
        F.ell("collar", 0.09, (1, 1, 0.7), (0.12 * math.cos(a), 0.18 * math.sin(a), 0.92), cloud, parent=rig["hips"], seg=10, rings=6)
    if with_gun:
        gun(rig["el_n"], m_dark)
    return rig


def nl_rig(glb_dir, prefix="N_"):
    horn_m = M.mat_cel(prefix + "horn", (0.35, 0.02, 0.03), freeze=False)

    def horns(rig):
        for y in (-0.12, 0.12):
            h = cone("horn", 0.06, 0.22, (-0.02, y, 0.26), horn_m, parent=rig["head"])
            h.rotation_euler = (y * 2.2, -0.35, 0)
    return M.load_rig(os.path.join(glb_dir, "warrior.glb"), F.HERO_NL, prefix, extra=horns)


def walk_to(rig, a, b, t, t0, t1, face, tt, stand=1.0):
    """Walk from a to b between t0 and t1 (x, y). Returns the current position."""
    u = k01(t, t0, t1)
    p = V(a).lerp(V(b), u)
    M.place(rig, p.x, p.y, face)
    M.pose(rig, stand, 1.0, 0.0, tt * 7.0 if 0.0 < u < 1.0 else None, 0.0)
    return p


# ============================================================
# FILM: tnff_door  (28.5 s)
# ============================================================
DOOR_LEN = 28.5


def film_door(glb_dir, out_dir, preview):
    F.setup_scene((0.03, 0.02, 0.05), 0.0)
    F.sky_dome((0.03, 0.02, 0.06), (0.12, 0.06, 0.18), (0.03, 0.02, 0.06), (0.12, 0.06, 0.18))
    rng = random.Random(149)
    frames = int(DOOR_LEN * FPS)
    tile = M.mat_cel("tile", (0.66, 0.72, 0.70), rim=0.2, freeze=False)
    wall = M.mat_cel("wall", (0.56, 0.62, 0.60), rim=0.2, freeze=False)
    metal = M.mat_cel("metal", (0.30, 0.32, 0.36), rim=0.5, freeze=False)
    dark = M.mat_cel("dark", (0.06, 0.06, 0.07), freeze=False)
    cloud = M.mat_cel("storm_wall", (0.07, 0.06, 0.11), rim=0.6, freeze=False, shadow_tint=(0.15, 0.08, 0.3))
    plank = M.mat_emit("plank", (0.6, 0.75, 1.0), 1.4)
    green = M.mat_emit("decon_green", (0.3, 1.0, 0.45), 5.0)
    mist_m = M.mat_emit("mist", (0.85, 1.0, 0.9), 0.8, alpha=0.18)
    red = M.mat_emit("panel_red", (1.0, 0.15, 0.1), 6.0)
    grn = M.mat_emit("panel_green", (0.2, 1.0, 0.3), 6.0)
    # ---- Outside: the bridge and the wall of the Storm
    for i in range(40):
        pl = M.box("plank", (0.9, 2.4, 0.12), (-4.8 - i * 1.0, 0, -0.06), plank, line=0.008)
        pl.rotation_euler.z = rng.uniform(-0.02, 0.02)
    for i in range(90):
        y = rng.uniform(-16, 16)
        z = rng.uniform(-3, 18)
        if abs(y) < 2.0 and z < 3.4:
            continue
        if -2.5 < y < 6.5 and z < 5.5:                                # (room for the keycard close-up)
            continue
        F.ell("cloud", rng.uniform(1.6, 3.4), (0.8, 1, 0.9), (-4.6 - rng.uniform(0, 2.5), y, z), cloud, seg=12, rings=8)
    M.box("frame_top", (0.5, 3.0, 0.4), (-4.35, 0, 2.75), metal, line=0.012)
    for y in (-1.3, 1.3):
        M.box("frame_side", (0.5, 0.4, 2.9), (-4.35, y, 1.4), metal, line=0.012)
    panel = M.box("panel", (0.08, 0.3, 0.42), (-4.62, 1.75, 1.35), metal, line=0.006)
    scr_r = M.box("screen_r", (0.02, 0.2, 0.16), (-4.67, 1.75, 1.42), red, line=0)
    scr_g = M.box("screen_g", (0.02, 0.2, 0.16), (-4.67, 1.75, 1.42), grn, line=0)
    doors = [M.box("door_out", (0.14, 1.1, 2.55), (-4.12, s * 0.55, 1.28), metal, line=0.01) for s in (-1, 1)]
    bolts = [F.bolt("bolt%d" % i, V((-12 - i * 6, rng.uniform(-10, 10), 20)), V((-12 - i * 6, rng.uniform(-10, 10), 4)), M.mat_emit("bolt", (0.8, 0.85, 1.0), 8.0), rng) for i in range(3)]
    # ---- The decontamination room (x -4..4, y -3.2..3.2, z 0..3.2)
    M.box("floor", (8.4, 6.6, 0.1), (0, 0, -0.05), tile, line=0)
    for i in range(-3, 4):
        M.box("tile_line", (0.02, 6.4, 0.012), (i * 1.2, 0, 0.002), dark, line=0)
    M.box("ceiling", (8.4, 6.6, 0.1), (0, 0, 3.25), wall, line=0)
    for y in (-3.25, 3.25):
        M.box("wall_ns", (8.4, 0.1, 3.3), (0, y, 1.6), wall, line=0.01)
    for x in (-4.15, 4.15):
        for y in (-2.15, 2.15):
            M.box("wall_ew", (0.1, 2.1, 3.3), (x, y, 1.6), wall, line=0.01)
        M.box("wall_ew_top", (0.1, 2.2, 0.7), (x, 0, 2.95), wall, line=0.01)
    doors_in = [M.box("door_in", (0.14, 1.1, 2.55), (4.12, s * 0.55, 1.28), metal, line=0.01) for s in (-1, 1)]
    gap = M.box("under_door", (0.3, 1.9, 0.04), (4.3, 0, 0.02), M.mat_emit("under", (1.0, 0.85, 0.6), 4.0), line=0)
    for x in (-2.4, 0.0, 2.4):                                            # Green decon strips + nozzles
        M.box("strip", (0.12, 6.0, 0.04), (x, 0, 3.18), green, line=0)
    nozzles = [V((x, y, 3.1)) for x in (-2.4, 0.0, 2.4) for y in (-2.0, 0.0, 2.0)]
    mist = []
    for i in range(54):
        n = nozzles[i % len(nozzles)]
        mist.append((F.ell("mist", 0.11, (1, 1, 1.4), n, mist_m, seg=10, rings=6), n, rng.uniform(0, 1)))
    lamp = light("room", "AREA", (0, 0, 3.05), (0.95, 1.0, 0.98), 260.0)
    lamp.data.size = 5.0
    g_lights = [light("green%d" % i, "POINT", (x, 0, 2.6), (0.3, 1.0, 0.45), 0.0) for i, x in enumerate((-2.4, 0.0, 2.4))]
    out_l = light("storm_light", "SUN", (0, 0, 10), (0.65, 0.55, 1.0), 1.6)
    out_l.rotation_euler = (0.9, 0.3, -1.2)
    flash = light("lightning", "POINT", (-14, 0, 14), (0.8, 0.85, 1.0), 0.0)
    flash.data.shadow_soft_size = 3.0
    door_glow = light("door_glow", "POINT", (-3.0, 0, 1.6), (0.85, 1.0, 0.92), 0.0)
    # ---- People
    arch = M.load_rig(os.path.join(glb_dir, "architect.glb"), F.HERO_ARCH, "A_")
    arch_s = M.load_rig(os.path.join(glb_dir, "architect.glb"), ARCH_SUIT, "AS_")
    gun(arch_s["el_n"], dark)
    war = M.load_rig(os.path.join(glb_dir, "warrior.glb"), F.HERO_WAR, "W_")
    nl = nl_rig(glb_dir)
    g1 = storm_guard(glb_dir, "G1_", False, dark)
    g2 = storm_guard(glb_dir, "G2_", True, dark)
    for f in range(1, frames + 1):
        t = (f - 1) / FPS
        tt = twos(t)
        # Lightning in the Storm
        fl = 1.0 if any(a <= t < a + 0.12 for a in (1.4, 3.1, 5.9, 8.6)) else 0.0
        flash.data.energy = 9000.0 * fl
        flash.data.keyframe_insert("energy", frame=f)
        for i, b in enumerate(bolts):
            on = any(a <= t < a + 0.12 for a in ((1.4, 5.9), (3.1,), (8.6,))[i])
            show(b, on, f)
        # The keycard: red -> GREEN, the outer door slides open, the room's light pours out
        gsc = 1.0 if t >= 6.2 else 0.0
        show(scr_g, gsc > 0, f)
        show(scr_r, gsc == 0, f)
        op = ease(k01(t, 7.0, 8.0)) * (1.0 - ease(k01(t, 10.8, 11.4)))
        for s, d in zip((-1, 1), doors):
            d.location = (-4.12, s * (0.55 + 1.1 * op), 1.28)
            keyp(d, f, "location")
        door_glow.data.energy = 250.0 * op
        door_glow.data.keyframe_insert("energy", frame=f)
        # DECONTAMINATION: green light, mist from the nozzles
        dec = k01(t, 11.0, 11.6) * (1.0 - k01(t, 15.6, 16.2))
        for i, gl in enumerate(g_lights):
            gl.data.energy = dec * (70.0 + 35.0 * math.sin(t * 6.0 + i * 2.0))
            gl.data.keyframe_insert("energy", frame=f)
        for ob, n, ph in mist:
            k = (t * 0.55 + ph) % 1.0
            ob.location = n + V((0, 0, -2.8 * k))
            s = dec * (0.4 + 1.2 * k)
            ob.scale = (s, s, s * 1.4)
            keyp(ob, f, "location", "scale")
        # Footsteps behind the second door: the light under it flickers (shadows of feet)
        fk = 1.0
        if 12.6 <= t < 16.2:
            fk = 0.15 if int(t * 5.0) % 2 == 0 else 1.0
        gap.scale = (1, 1, fk)
        keyp(gap, f, "scale")
        op2 = ease(k01(t, 16.2, 16.8))
        for s, d in zip((-1, 1), doors_in):
            d.location = (4.12, s * (0.55 + 1.1 * op2), 1.28)
            keyp(d, f, "location")
        # ---- THE ARCHITECT
        if t < 26.0:
            if t < 8.0:
                walk_to(arch, (-13.0, -0.9), (-6.6, -0.9), t, 0.0, 4.5, 0.0, tt)
            elif t < 13.6:
                walk_to(arch, (-6.6, -0.9), (1.2, -0.9), t, 8.0, 11.5, 0.0, tt)
                if 12.8 < t < 13.6:                                    # Points: "the corners"
                    M.pose(arch, 1.0, 1.0, 0.0, None, ease(k01(t, 12.8, 13.1)))
            elif t < 23.6:
                walk_to(arch, (1.2, -0.9), (3.35, 2.55), t, 13.6, 14.8, PI * 0.5 if t < 14.8 else PI, tt)
            elif t < 24.2:
                walk_to(arch, (3.35, 2.55), (2.78, -0.35), t, 23.6, 24.2, PI, tt)
            else:                                                       # The hold: arms around the guard's neck
                drop = ease(k01(t, 24.4, 25.2))
                M.place(arch, 2.78 + 0.1 * drop, -0.35, PI)
                M.pose(arch, 1.0 - 0.5 * drop, 1.0, 0.25 * (1.0 - drop), None, 0.0)
                for tag in ("n", "f"):
                    arch["sh_" + tag].rotation_euler.y = -1.5
                    arch["el_" + tag].rotation_euler.y = -1.3
            arch["root"].scale = (1, 1, 1)
        else:
            arch["root"].scale = (0, 0, 0)
        key_all(arch, f)
        if t >= 26.0:
            walk_to(arch_s, (2.6, -0.1), (6.2, -0.1), t, 26.6, 28.5, 0.0, tt)
            arch_s["sh_n"].rotation_euler.y = -0.5                      # The stolen handgun, held low
            arch_s["root"].scale = (1, 1, 1)
        else:
            M.place(arch_s, 2.6, -0.1, 0.0)
            arch_s["root"].scale = (0, 0, 0)
        key_all(arch_s, f)
        # ---- THE WARRIOR (only seen before we are inside his eyes)
        walk_to(war, (-13.6, 0.0), (-7.2, 0.0), t, 0.0, 4.5, 0.0, tt)
        war["root"].scale = (1, 1, 1) if t < 9.5 else (0, 0, 0)
        key_all(war, f)
        # ---- THE NIGHTMARE LORD
        if t < 4.6:
            walk_to(nl, (-13.0, 0.9), (-6.6, 0.9), t, 0.0, 4.5, 0.0, tt)
        elif t < 7.0:
            walk_to(nl, (-6.6, 0.9), (-5.0, 1.25), t, 4.6, 5.4, 0.0, tt)
            if t >= 5.4:
                M.pose(nl, 1.0, 1.0, 0.0, None, ease(k01(t, 5.4, 5.9)) * (1.0 - ease(k01(t, 6.5, 6.9))))
        elif t < 8.2:
            walk_to(nl, (-5.0, 1.25), (-6.4, 0.9), t, 7.0, 7.6, PI if t < 7.6 else 0.0, tt)
        elif t < 26.4:
            walk_to(nl, (-6.4, 0.9), (0.6, 0.15), t, 8.2, 12.0, 0.0, tt)
            if 19.2 <= t < 21.0:                                        # "DIS, UHT SIN ILLERI" - a small, bored hand
                M.pose(nl, 1.0, 1.0, 0.0, None, 0.35 * math.sin(k01(t, 19.2, 21.0) * PI))
        else:
            walk_to(nl, (0.6, 0.15), (6.0, 0.2), t, 26.4, 28.5, 0.0, tt)
        key_all(nl, f)
        # ---- THE STORM GUARDS
        if t < 21.0:
            p1 = walk_to(g1, (6.6, 0.45), (2.1, 0.45), t, 16.6, 17.6, PI, tt)
            if 17.2 <= t < 19.0:
                g1["head"].rotation_euler.y = -0.06 + 0.12 * abs(math.sin(tt * 5.0))    # "SHOK ISTU ENUL?"
        else:
            p1 = walk_to(g1, (2.1, 0.45), (7.0, 0.45), t, 21.0, 22.6, 0.0, tt)
        g1["root"].scale = (1, 1, 1) if 16.2 <= t < 22.8 else (0, 0, 0)
        key_all(g1, f)
        if t < 24.2:
            walk_to(g2, (6.9, -0.35), (2.3, -0.35), t, 16.7, 17.8, PI, tt)
            if 21.6 <= t < 23.6:
                g2["head"].rotation_euler.z = 0.6 * math.sin((t - 21.6) * 2.4)          # "HUNH OP U ESRU GUIBE?" - looking round
        else:
            kneel = ease(k01(t, 24.4, 25.0))
            fall = ease(k01(t, 25.0, 25.45))
            M.place(g2, 2.3 - 0.4 * fall, -0.35, PI)
            M.pose(g2, 1.0 - 0.8 * kneel, 1.0 - 0.6 * kneel, 0.0, None, 0.0)
            g2["root"].rotation_euler.y = -1.45 * fall
            for tag in ("n", "f"):
                g2["sh_" + tag].rotation_euler.y = -0.9 * kneel * (1.0 - fall)          # Clawing at the arm round his neck
        g2["root"].scale = (1, 1, 1) if t >= 16.2 else (0, 0, 0)
        key_all(g2, f)
    F.finish_interp()

    # ---- Cameras. 0-9.5 the outside; then THE WARRIOR'S EYES.
    F.shot("D1", 0.0, 4.5, lambda u, t: (V((-22.0, -3.2, 2.2)).lerp(V((-17.5, -2.2, 2.0)), ease(u)), V((-4.5, 0, 2.6)), 26), frames)
    F.shot("D2", 4.5, 7.4, lambda u, t: (V((-6.1, 3.3, 1.65)).lerp(V((-5.8, 3.0, 1.55)), ease(u)), V((-4.75, 1.55, 1.38)), 38), frames,
           focus=lambda u, t, p: (p - V((-4.75, 1.6, 1.38))).length, fstop=1.8)
    F.shot("D3", 7.4, 9.5, lambda u, t: (V((2.2, 0.3, 0.9)).lerp(V((1.4, 0.2, 1.0)), ease(u)), V((-7.0, 0.0, 1.7)), 30), frames)

    def pov(u, t):
        tt = twos(t)
        if t < 13.6:
            w = k01(t, 9.5, 11.8)
            p = V((-7.2, 0.0)).lerp(V((-1.2, -0.3)), ease(w))
            bob = 0.035 * abs(math.sin(tt * 7.0)) if 0 < w < 1 else 0.0
            look = V((4.0, -0.2 + 0.8 * math.sin(t * 0.6), 1.6))
            if t >= 12.6:
                look = look.lerp(V((4.1, 0.0, 0.9)), ease(k01(t, 12.6, 13.2)))
            return V((p.x, p.y, 1.75 + bob)), look, 24 + 12 * ease(k01(t, 12.6, 13.4))
        if t < 26.4:
            w = k01(t, 13.6, 15.0)
            p = V((-1.2, -0.3)).lerp(V((3.4, -2.6)), ease(w))
            bob = 0.035 * abs(math.sin(tt * 8.0)) if 0 < w < 1 else 0.0
            look = V((3.3, 2.4, 1.4)).lerp(V((0.5, 0.6, 1.45)), ease(k01(t, 14.6, 15.6)))
            look = look.lerp(V((2.5, -0.3, 1.25)), ease(k01(t, 23.6, 24.2)))
            breath = 0.01 * math.sin(t * 2.2)
            return V((p.x, p.y, 1.72 + bob + breath)), look, 24
        w = k01(t, 26.6, 28.5)
        p = V((3.4, -2.6)).lerp(V((2.9, -0.6)), ease(k01(w, 0.0, 0.5))).lerp(V((3.3, -0.8)), ease(k01(w, 0.5, 1.0)))
        look = V((2.6, -0.1, 1.45)).lerp(V((7.5, -0.1, 1.5)), ease(k01(t, 26.8, 27.6)))
        bob = 0.035 * abs(math.sin(tt * 7.0)) if w > 0 else 0.0
        return V((p.x, p.y, 1.75 + bob)), look, 24 + 8 * (1.0 - ease(k01(t, 26.0, 26.8)))

    F.shot("POV", 9.5, DOOR_LEN, pov, frames, shake=0.0)
    F.compositor(frames, DOOR_LEN, [(6.2, 6.283), (8.0, 8.083, "inv"), (16.2, 16.283), (24.2, 24.283, "inv"), (24.45, 24.533),
                                    (25.4, 25.483), (26.0, 26.083, "inv")],
                 grade=((0.96, 1.0, 1.02), (1.04, 1.02, 0.96)))
    F.render(out_dir, "tnff_door", DOOR_LEN, preview, (2.0, 5.5, 6.3, 8.6, 10.5, 12.0, 13.0, 14.5, 17.0, 18.5, 20.0, 22.0, 24.3, 25.2, 26.5, 27.5))


def key_all(rig, f):
    for ob in rig.values():
        ob.keyframe_insert("location", frame=f)
        ob.keyframe_insert("rotation_euler", frame=f)
    rig["root"].keyframe_insert("scale", frame=f)


# ============================================================
# FILM: tnff_hideout  (14 s)
# ============================================================
HIDE_LEN = 14.0


def film_hideout(glb_dir, out_dir, preview):
    F.setup_scene((0.01, 0.015, 0.01), 0.006)
    rng = random.Random(158)
    frames = int(HIDE_LEN * FPS)
    brick = M.mat_cel("brick", (0.34, 0.27, 0.22), rim=0.3, freeze=False)
    stone = M.mat_cel("stone", (0.30, 0.31, 0.29), rim=0.3, freeze=False)
    water = M.mat_emit("water", (0.10, 0.22, 0.12), 0.8)
    wood = M.mat_cel("wood", (0.42, 0.28, 0.16), rim=0.3, freeze=False)
    paper = M.mat_cel("paper", (0.92, 0.88, 0.76), rim=0.1, freeze=False, shadow_tint=(0.6, 0.55, 0.5))
    ink = M.mat_emit("ink", (0.45, 0.04, 0.04), 1.0)
    ink2 = M.mat_emit("ink2", (0.10, 0.08, 0.10), 1.0)
    tube("tunnel", 4.0, 40.0, (-14.0, 0, 1.0), brick)
    for i in range(14):
        tube("rib", 3.92, 0.35, (-32.0 + i * 3.0, 0, 1.0), stone, seg=28)
    M.box("channel", (40.0, 1.4, 0.05), (-14.0, 0, -2.2), water, line=0)
    for y in (-2.0, 2.0):
        M.box("walkway", (40.0, 1.6, 0.3), (-14.0, y, -1.9), stone, line=0.01)
    # The hideout: a wide chamber at the tunnel's end (x -6..6)
    M.box("platform", (12.0, 9.0, 0.3), (0, 0, -0.15), stone, line=0.01)
    for x in (-6.0, 6.0):
        M.box("hw", (0.4, 9.0, 5.0), (x, 0, 2.3), brick, line=0.01) if x > 0 else None
    M.box("back", (12.0, 0.4, 5.0), (0, 4.5, 2.3), brick, line=0.01)
    M.box("front", (12.0, 0.4, 5.0), (0, -4.5, 2.3), brick, line=0.01)
    M.box("roof", (12.0, 9.0, 0.3), (0, 0, 4.7), stone, line=0)
    for i in range(6):
        cx, cy = rng.uniform(-5, 5), rng.choice((-3.6, 3.6))
        M.box("crate", (0.9, 0.9, 0.9), (cx, cy, 0.45), wood, line=0.01)
    M.box("table", (1.8, 1.1, 0.08), (0, 0, 0.84), wood, line=0.01)
    for x in (-0.8, 0.8):
        for y in (-0.45, 0.45):
            M.box("leg", (0.08, 0.08, 0.8), (x, y, 0.4), wood, line=0.006)
    M.box("plan", (1.0, 0.7, 0.005), (0, 0, 0.885), paper, line=0)
    title = text("title", "OPERATION: TAKEDOWN", (0, 0.24, 0.89), 0.075, ink)
    F.ell("liver_a", 0.13, (1.3, 0.8, 0.02), (-0.12, -0.04, 0.889), ink, seg=16, rings=6)
    F.ell("liver_b", 0.09, (1.2, 0.8, 0.02), (0.1, -0.06, 0.889), ink, seg=16, rings=6)
    for i in range(7):                                                     # Corridors on the plan
        a = rng.uniform(-0.4, 0.4)
        M.box("route", (rng.uniform(0.15, 0.35), 0.006, 0.002), (rng.uniform(-0.38, 0.38), rng.uniform(-0.3, 0.12), 0.889), ink2, line=0).rotation_euler.z = a
    for i, (x, y) in enumerate(((-0.36, -0.22), (0.3, 0.08), (0.36, -0.24))):
        M.box("x%d" % i, (0.05, 0.008, 0.002), (x, y, 0.89), ink, line=0).rotation_euler.z = 0.78
        M.box("x%db" % i, (0.05, 0.008, 0.002), (x, y, 0.89), ink, line=0).rotation_euler.z = -0.78
    lamp = light("lamp", "POINT", (0, 0, 2.1), (1.0, 0.78, 0.45), 260.0, shadow=True)
    lamp.data.shadow_soft_size = 0.2
    M.sphere("bulb", 0.07, (0, 0, 2.1), M.mat_emit("bulb", (1.0, 0.85, 0.5), 8.0), line=0)
    M.cyl("cord", 0.008, 2.5, (0, 0, 3.4), stone, line=0)
    light("tunnel_fill", "POINT", (-14, 0, 2.5), (0.3, 0.6, 0.35), 140.0)
    arch = M.load_rig(os.path.join(glb_dir, "architect.glb"), F.HERO_ARCH, "A_")
    war = M.load_rig(os.path.join(glb_dir, "warrior.glb"), F.HERO_WAR, "W_")
    nl = nl_rig(glb_dir)
    seats = ((arch, 0.0, -1.15, PI / 2), (war, -1.35, 0.15, 0.0), (nl, 1.35, 0.25, PI))
    for f in range(1, frames + 1):
        t = (f - 1) / FPS
        tt = twos(t)
        for i, (rig, x, y, face) in enumerate(seats):
            M.place(rig, x, y, face)
            talk = (int(tt * 1.3) + i) % 3 == 0                         # They take turns talking (we hear nothing)
            M.pose(rig, 1.0, 0.85, 0.12, None, 0.0)
            if talk:
                rig["sh_n"].rotation_euler.y = -0.7 - 0.25 * math.sin(tt * 6.0 + i)
                rig["el_n"].rotation_euler.y = -0.6
                rig["head"].rotation_euler.y = 0.15 + 0.08 * math.sin(tt * 8.0)
            else:
                rig["head"].rotation_euler.y = 0.3                        # Looking down at the plan
            if i == 0 and t > 8.0:                                       # The Architect taps the title
                rig["sh_n"].rotation_euler.y = -1.0
                rig["el_n"].rotation_euler.y = -0.9
            key_all(rig, f)
        lamp.data.energy = 260.0 + 25.0 * math.sin(t * 9.0) * math.sin(t * 3.1)
        lamp.data.keyframe_insert("energy", frame=f)
    F.finish_interp()
    F.shot("H1", 0.0, 4.5, lambda u, t: (V((-26.0, 0.6, 1.2)).lerp(V((-7.5, 0.2, 1.8)), ease(u)), V((0, 0, 1.0)), 24), frames)
    F.shot("H2", 4.5, 8.5, lambda u, t: (V((3.6 * math.cos(-2.3 + 1.6 * u), 3.6 * math.sin(-2.3 + 1.6 * u), 2.3)), V((0, 0, 1.15)), 30), frames,
           focus=lambda u, t, p: (p - V((0, 0, 1.1))).length, fstop=2.2)
    F.shot("H3", 8.5, HIDE_LEN, lambda u, t: (V((0.25, -0.75, 2.9)).lerp(V((0.04, -0.42, 1.62)), ease(k01(u, 0.0, 0.6))), V((0, 0.1, 0.885)), 32 + 6 * ease(k01(u, 0.3, 0.9))), frames,
           focus=lambda u, t, p: (p - V((0, 0.2, 0.885))).length, fstop=2.6)
    F.compositor(frames, HIDE_LEN, [(4.5, 4.583, "inv"), (11.0, 11.083)], grade=((0.98, 1.0, 0.96), (1.08, 1.0, 0.9)))
    F.render(out_dir, "tnff_hideout", HIDE_LEN, preview, (1.0, 3.5, 5.0, 7.0, 9.0, 10.5, 12.0, 13.5))


# ============================================================
# FILM: tnff_keys  (11 s)
# ============================================================
KEYS_LEN = 11.0


def liver(rng, flesh_m, sub_m, loc):
    root = M.empty("liver", loc)
    F.ell("lobe_a", 1.0, (1.3, 0.95, 0.75), (-0.6, 0, 0), flesh_m, parent=root, line=0.012, seg=24, rings=14)
    F.ell("lobe_b", 0.75, (1.2, 0.9, 0.7), (0.85, 0.05, -0.05), flesh_m, parent=root, line=0.012, seg=24, rings=14)
    for i in range(12):
        F.ell("substance", rng.uniform(0.25, 0.48), (1, 1, 0.6), (rng.uniform(-1.5, 1.5), rng.uniform(-0.7, 0.7), rng.uniform(0.2, 0.6)), sub_m,
              parent=root, seg=12, rings=8)
    return root


def film_keys(glb_dir, out_dir, preview):
    F.setup_scene((0.02, 0.01, 0.03), 0.01)
    rng = random.Random(1580)
    frames = int(KEYS_LEN * FPS)
    metal = M.mat_cel("metal", (0.22, 0.23, 0.27), rim=0.5, freeze=False)
    flesh = M.mat_cel("flesh", (0.55, 0.12, 0.10), rim=0.6, freeze=False, shadow_tint=(0.35, 0.05, 0.15))
    sub = M.mat_cel("substance", (0.05, 0.04, 0.08), rim=0.8, freeze=False, shadow_tint=(0.15, 0.05, 0.3))
    glass = M.mat_emit("glass", (0.5, 0.85, 1.0), 0.25, alpha=0.12)
    gold = M.mat_emit("gold", (1.0, 0.8, 0.3), 3.0)
    red = M.mat_emit("warn", (1.0, 0.18, 0.12), 5.0)
    M.box("floor", (14, 12, 0.1), (0, 0, -0.05), metal, line=0)
    M.box("back", (14, 0.3, 6), (0, 4.5, 3), metal, line=0.01)
    M.box("tank", (5.2, 3.4, 3.2), (0, 2.0, 1.9), glass, line=0.01)
    M.box("tank_base", (5.4, 3.6, 0.3), (0, 2.0, 0.15), metal, line=0.01)
    lv = liver(rng, flesh, sub, (0, 2.0, 1.9))
    for i in range(3):
        M.cyl("tube", 0.1, 2.5, (-1.2 + 1.2 * i, 2.0, 4.6), flesh, line=0.006)
    con = M.box("console", (3.0, 0.8, 1.0), (0, -1.4, 0.5), metal, line=0.012)
    text("shutdown", "IMMEDIATE SHUTDOWN", (0, -1.81, 0.72), 0.17, red, rot=(PI / 2, 0, 0))
    slots = [V((-0.9 + 0.9 * i, -1.25, 1.02)) for i in range(3)]
    for p in slots:
        M.box("slot", (0.22, 0.08, 0.04), p, M.mat_emit("slot", (1.0, 0.7, 0.25), 2.0), line=0)
    keys = [M.box("key%d" % i, (0.05, 0.03, 0.22), slots[i] + V((0, -0.35, 0.55)), gold, line=0.004) for i in range(3)]
    lights_w = [light("warn%d" % i, "POINT", (x, -2.2, 2.4), (1.0, 0.2, 0.15), 0.0) for i, x in enumerate((-3.0, 0.0, 3.0))]
    light("tank_light", "POINT", (0, 2.0, 4.0), (0.9, 0.45, 0.4), 450.0, shadow=True)
    light("fill", "AREA", (0, -5, 4), (0.6, 0.7, 1.0), 300.0).data.size = 6.0
    arch = M.load_rig(os.path.join(glb_dir, "architect.glb"), F.HERO_ARCH, "A_")
    war = M.load_rig(os.path.join(glb_dir, "warrior.glb"), F.HERO_WAR, "W_")
    nl = nl_rig(glb_dir)
    people = ((arch, -0.9), (war, 0.0), (nl, 0.9))
    ins = (3.9, 5.5, 7.1)                                                 # When each key goes in
    for f in range(1, frames + 1):
        t = (f - 1) / FPS
        tt = twos(t)
        pulse = 1.0 + 0.04 * math.sin(t * (4.0 + 4.0 * k01(t, 7.5, 11.0)))
        lv.scale = (pulse, pulse, pulse)
        keyp(lv, f, "scale")
        for i, (rig, x) in enumerate(people):
            walk_to(rig, (x, -6.0), (x, -2.35), t, 0.0 + i * 0.25, 2.6 + i * 0.25, PI / 2, tt)
            reach = ease(k01(t, ins[i] - 0.7, ins[i] - 0.2))
            rig["sh_n"].rotation_euler.y = -1.0 * reach
            rig["el_n"].rotation_euler.y = -0.5 * reach
            key_all(rig, f)
            # The key: in the near hand, then down into its slot
            hand = V((x + 0.05, -2.35 + 0.35 + 0.35 * reach, 0.95 + 0.35 * reach))
            k = keys[i]
            if t < ins[i] - 0.2:
                k.location = hand
            else:
                k.location = slots[i] + V((0, 0, 0.1 - 0.1 * ease(k01(t, ins[i] - 0.2, ins[i]))))
            keyp(k, f, "location")
        alarm = k01(t, 7.3, 7.6)
        for lw in lights_w:
            lw.data.energy = alarm * (400.0 if int(t * 4) % 2 == 0 else 120.0)
            lw.data.keyframe_insert("energy", frame=f)
    F.finish_interp()
    F.shot("K1", 0.0, 3.2, lambda u, t: (V((5.5, -6.5, 2.6)).lerp(V((4.6, -5.6, 2.4)), ease(u)), V((0, 0.5, 1.4)), 24), frames)
    F.shot("K2", 3.2, 7.9, lambda u, t: (V((3.4, -1.9, 1.75)).lerp(V((2.6, -1.8, 1.55)), ease(u)), V((0, -1.6, 1.05)), 34), frames,
           focus=lambda u, t, p: (p - V((0, -1.5, 1.05))).length, fstop=2.4)
    F.shot("K5", 7.9, KEYS_LEN, lambda u, t: (V((0.6, -5.2, 1.3)).lerp(V((0.3, -4.4, 1.35)), ease(u)), V((0, 1.6, 1.9)), 28), frames)
    F.compositor(frames, KEYS_LEN, [(ins[0], ins[0] + 0.083, "", -8.0), (ins[1], ins[1] + 0.083, "inv", -8.0), (ins[2], ins[2] + 0.083, "", -8.0), (7.6, 7.683, "inv", -8.0)],
                 grade=((1.0, 0.96, 0.98), (1.08, 0.98, 0.92)))
    F.render(out_dir, "tnff_keys", KEYS_LEN, preview, (1.5, 3.5, 4.0, 5.2, 6.8, 7.4, 8.5, 10.0))


# ============================================================
# FILM: tnff_storm  (14 s)
# ============================================================
STORM_LEN = 14.0


def mat_patchwork(name):
    """Every material in the world squished together: stone, rust, wood, glass, flesh, gold, brick, bone, moss..."""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    N, L = nt.nodes.new, nt.links.new
    out = N("ShaderNodeOutputMaterial")
    tc = N("ShaderNodeTexCoord")
    vo = N("ShaderNodeTexVoronoi")
    vo.inputs["Scale"].default_value = 0.6
    L(tc.outputs["Object"], vo.inputs["Vector"])
    bw = N("ShaderNodeRGBToBW")
    L(vo.outputs["Color"], bw.inputs[0])
    ramp = N("ShaderNodeValToRGB")
    ramp.color_ramp.interpolation = "CONSTANT"
    cols = [(0.45, 0.44, 0.42), (0.55, 0.26, 0.12), (0.40, 0.26, 0.14), (0.35, 0.75, 0.85), (0.85, 0.52, 0.48),
            (0.95, 0.75, 0.25), (0.62, 0.20, 0.14), (0.90, 0.88, 0.78), (0.25, 0.45, 0.18), (0.30, 0.32, 0.38)]
    els = ramp.color_ramp.elements
    els[0].color = (*cols[0], 1)
    els[1].position = 1.0 / len(cols)
    els[1].color = (*cols[1], 1)
    for i in range(2, len(cols)):
        e = els.new(i / len(cols))
        e.color = (*cols[i], 1)
    L(bw.outputs[0], ramp.inputs[0])
    dif = N("ShaderNodeBsdfDiffuse")
    s2r = N("ShaderNodeShaderToRGB")
    L(dif.outputs[0], s2r.inputs[0])
    bw2 = N("ShaderNodeRGBToBW")
    L(s2r.outputs[0], bw2.inputs[0])
    shade = N("ShaderNodeValToRGB")
    shade.color_ramp.interpolation = "CONSTANT"
    shade.color_ramp.elements[0].color = (0.4, 0.35, 0.5, 1)
    shade.color_ramp.elements[1].position = 0.25
    L(bw2.outputs[0], shade.inputs[0])
    mul = N("ShaderNodeMix")
    mul.data_type = "RGBA"
    mul.blend_type = "MULTIPLY"
    M._sock(mul.inputs, "Factor_Float").default_value = 1.0
    L(ramp.outputs[0], M._sock(mul.inputs, "A_Color"))
    L(shade.outputs[0], M._sock(mul.inputs, "B_Color"))
    em = N("ShaderNodeEmission")
    L(M._sock(mul.outputs, "Result_Color"), em.inputs["Color"])
    L(em.outputs[0], out.inputs["Surface"])
    return m


def film_storm(glb_dir, out_dir, preview):
    F.setup_scene((0.05, 0.04, 0.07), 0.0)
    F.sky_dome((0.06, 0.05, 0.10), (0.35, 0.22, 0.28), (0.10, 0.10, 0.16), (0.55, 0.38, 0.34))
    rng = random.Random(1581)
    frames = int(STORM_LEN * FPS)
    ground = M.mat_cel("ground", (0.24, 0.20, 0.18), rim=0.2, freeze=False)
    rock = M.mat_cel("rock", (0.18, 0.16, 0.17), rim=0.3, freeze=False)
    cloud = M.mat_cel("storm", (0.07, 0.06, 0.11), rim=0.7, freeze=False, shadow_tint=(0.15, 0.08, 0.3))
    patch = mat_patchwork("patchwork")
    M.box("ground", (600, 600, 1), (0, 0, -0.5), ground, line=0)
    for i in range(16):
        x = rng.uniform(-160, 160)
        cone("mount", rng.uniform(14, 30), rng.uniform(18, 40), (x, rng.uniform(150, 220), 8), rock, seg=7)
    c0 = V((0, 120, 46))
    core = F.ell("skin_under", 30.0, (1.25, 1.0, 0.82), c0, patch, line=0.03, seg=48, rings=24)
    blobs = []
    for i in range(230):                                                   # The Storm's black substance over all of it
        d = V((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 1))).normalized()
        d.x *= 1.25
        d.z *= 0.82
        p = c0 + d * 30.0 + d * rng.uniform(0.0, 2.0)
        r = rng.uniform(6.5, 11.0)
        ob = F.ell("blob", r, (1, 1, 0.8), p, cloud, seg=12, rings=8)
        peel = i < 205                                                     # Most of it comes off
        blobs.append((ob, p, d, rng.uniform(4.6, 9.0) if peel else 99.0))
    for i in range(30):                                                    # The cloud skirt down to the ground
        a = i * math.tau / 30
        F.ell("skirt", rng.uniform(8, 14), (1, 1, 0.7), (math.cos(a) * 34, 120 + math.sin(a) * 26, rng.uniform(4, 14)), cloud, seg=12, rings=8)
    bolts = [F.bolt("bolt%d" % i, c0 + V((rng.uniform(-30, 30), rng.uniform(-20, 0), -20)), V((rng.uniform(-40, 40), rng.uniform(80, 110), 0)), M.mat_emit("bolt", (0.85, 0.8, 1.0), 10.0), rng) for i in range(4)]
    sun = light("sun", "SUN", (0, 0, 50), (1.0, 0.85, 0.75), 3.0)
    sun.rotation_euler = (0.9, 0.0, 2.6)
    fl = light("flash", "POINT", (0, 80, 30), (0.8, 0.85, 1.0), 0.0)
    for f in range(1, frames + 1):
        t = (f - 1) / FPS
        tt = twos(t)
        shud = ease(k01(t, 3.6, 4.2)) * (1.0 - ease(k01(t, 11.0, 12.0)))
        jit = 0.6 * shud * math.sin(tt * 37.0)
        core.location = c0 + V((jit, 0, 0.5 * jit))
        keyp(core, f, "location")
        for ob, p, d, t0 in blobs:
            u = ease(k01(t, t0, t0 + 1.8))
            ob.location = p + d * 16.0 * u + V((0, 0, -26.0 * u * u)) + V((jit, 0, 0))
            s = 1.0 - u
            ob.scale = (s, s, s * 0.8)
            keyp(ob, f, "location", "scale")
        on = [a <= t < a + 0.12 for a in (1.2, 4.0, 6.6, 9.1)]
        fl.data.energy = 4e5 if any(on) else 0.0
        fl.data.keyframe_insert("energy", frame=f)
        for i, b in enumerate(bolts):
            show(b, on[i], f)
    F.finish_interp()
    F.shot("S1", 0.0, 4.8, lambda u, t: (V((-6.0, -6.0, 2.5)).lerp(V((-3.0, 4.0, 3.0)), ease(u)), V((0, 120, 40)), 22), frames)
    F.shot("S2", 4.8, 9.0, lambda u, t: (V((60.0, 10.0, 30.0)).lerp(V((50.0, 22.0, 34.0)), ease(u)), c0, 30), frames, shake=0.12)
    F.shot("S3", 9.0, STORM_LEN, lambda u, t: (V((10.0, 70.0, 40.0)).lerp(V((26.0, 20.0, 30.0)), ease(u)), c0 + V((0, 0, 4)), 40 - 12 * ease(u)), frames)
    F.compositor(frames, STORM_LEN, [(4.0, 4.083, "inv", -12.0), (6.6, 6.683, "inv", -12.0), (9.1, 9.183, "inv", -12.0)],
                 grade=((1.0, 0.97, 0.98), (1.06, 1.0, 0.95)))
    F.render(out_dir, "tnff_storm", STORM_LEN, preview, (1.0, 3.0, 4.5, 6.0, 7.5, 9.5, 11.0, 13.0))


def main():
    argv = sys.argv[sys.argv.index("--") + 1:]
    glb_dir, out_dir, film = os.path.abspath(argv[0]), os.path.abspath(argv[1]), argv[2]
    preview = len(argv) > 3 and argv[3] == "preview"
    os.makedirs(out_dir, exist_ok=True)
    {"tnff_door": film_door, "tnff_hideout": film_hideout, "tnff_keys": film_keys, "tnff_storm": film_storm}[film](glb_dir, out_dir, preview)


if __name__ == "__main__":
    main()
