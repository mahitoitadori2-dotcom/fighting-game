"""MAPPA-STYLE ANIMATED CUTSCENES - more films in the style of ls_timestop (mappa_timestop.py is the toolkit:
cel materials, rigs, the Halcyon set, lines). One film per run:

  blender -b --factory-startup --python tools/blender/mappa_films.py -- <hero_glb_dir> <out_dir> <film> [preview]

Films:
  ls_capture   The Last Stretch, end of level 142: the three walk into Halcyon at night in the rain, the
               Stormists stare, the guards block the street, storm-rods knock all three down, the cells
               slam shut (the Warrior across the street, the Nightmare Lord next door) - and the guard who
               will laugh at them walks up. (The ls_timestop film starts right there.)
  tf_the_sun   Level 50, the MAJOR PHASE CHANGE: The Sun -> THE CONSUMER (the orange glow swallows her).
Writes frames/f_####.png, <film>.mp4 (to watch) and <film>.ogv (Godot) into <out_dir>.
"""
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mappa_timestop as M                                             # noqa: E402  (the toolkit)

FPS = M.FPS
W, H = M.W, M.H
V = Vector
k01, ease, twos = M.k01, M.ease, M.twos


# ============================================================
# SHARED: cameras, compositor, render
# ============================================================
def shot(name, t0, t1, path, frames, focus=None, fstop=2.0, shake=0.0):
    """One camera for one shot (switched by a timeline marker). path(u, t) -> (pos, look, lens)."""
    cam = bpy.data.objects.new(name, bpy.data.cameras.new(name))
    M.SC.collection.objects.link(cam)
    cam.data.sensor_width = 36
    cam.data.clip_start = 0.02
    if focus is not None:
        cam.data.dof.use_dof = True
        cam.data.dof.aperture_fstop = fstop
    f0 = int(t0 * FPS) + 1
    f1 = min(int(t1 * FPS) + 1, frames)
    rng = random.Random(hash(name) & 0xffff)
    for f in range(max(1, f0 - 1), min(frames, f1 + 1) + 1):
        t = (f - 1) / FPS
        u = k01(t, t0, t1)
        pos, look, ln = path(u, t)
        if shake > 0:
            pos = pos + V((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1))) * shake
        cam.location = pos
        cam.rotation_euler = (look - pos).to_track_quat("-Z", "Y").to_euler()
        cam.data.lens = ln
        cam.keyframe_insert("location", frame=f)
        cam.keyframe_insert("rotation_euler", frame=f)
        cam.data.keyframe_insert("lens", frame=f)
        if focus is not None:
            cam.data.dof.focus_distance = focus(u, t, pos)
            cam.data.keyframe_insert("dof.focus_distance", frame=f)
    m = M.SC.timeline_markers.new(name, frame=f0)
    m.camera = cam
    if M.SC.camera is None:
        M.SC.camera = cam
    return cam


def compositor(frames, length, impacts, grade=((0.94, 1.0, 1.06), (1.06, 1.0, 0.93))):
    """Bloom, colour grade, chromatic aberration, vignette, hard black/white IMPACT FRAMES, fade in/out."""
    S = M._sock
    ng = bpy.data.node_groups.new("mappa", "CompositorNodeTree")
    M.SC.compositing_node_group = ng
    N, L = ng.nodes.new, ng.links.new
    rl = N("CompositorNodeRLayers")
    gl = N("CompositorNodeGlare")
    gl.inputs["Type"].default_value = "Bloom"
    gl.inputs["Quality"].default_value = "High"
    gl.inputs["Highlights Threshold"].default_value = 0.9
    gl.inputs["Strength"].default_value = 0.85
    gl.inputs["Size"].default_value = 0.7
    L(rl.outputs["Image"], gl.inputs["Image"])
    cb = N("CompositorNodeColorBalance")
    cb.inputs["Color Lift"].default_value = (*grade[0], 1)
    cb.inputs["Color Gain"].default_value = (*grade[1], 1)
    L(gl.outputs["Image"], cb.inputs["Image"])
    hs = N("CompositorNodeHueSat")
    hs.inputs["Saturation"].default_value = 1.12
    L(cb.outputs["Image"], hs.inputs["Image"])
    ld = N("CompositorNodeLensdist")
    ld.inputs["Dispersion"].default_value = 0.018
    L(hs.outputs["Image"], ld.inputs["Image"])
    el = N("CompositorNodeEllipseMask")
    el.inputs["Size"].default_value = (0.95, 0.8)
    bl = N("CompositorNodeBlur")
    try:
        bl.inputs["Size"].default_value = (260, 260)
    except (TypeError, ValueError):
        bl.inputs["Size"].default_value = 260
    L(el.outputs[0], bl.inputs["Image"])
    vig = N("ShaderNodeMix")
    vig.data_type = "RGBA"
    vig.blend_type = "MULTIPLY"
    S(vig.inputs, "Factor_Float").default_value = 1.0
    L(ld.outputs["Image"], S(vig.inputs, "A_Color"))
    lift = N("ShaderNodeMix")
    lift.data_type = "RGBA"
    S(lift.inputs, "A_Color").default_value = (0.45, 0.45, 0.5, 1)
    S(lift.inputs, "B_Color").default_value = (1, 1, 1, 1)
    L(bl.outputs[0], S(lift.inputs, "Factor_Float"))
    L(S(lift.outputs, "Result_Color"), S(vig.inputs, "B_Color"))
    imp_hs = N("CompositorNodeHueSat")                                 # IMPACT FRAMES: hard black / white...
    L(S(vig.outputs, "Result_Color"), imp_hs.inputs["Image"])
    imp_bc = N("CompositorNodeBrightContrast")
    L(imp_hs.outputs[0], imp_bc.inputs["Image"])
    inv = N("CompositorNodeInvert")                                    # ...then (some of them) inverted
    L(imp_bc.outputs[0], inv.inputs["Color"])
    fade = N("ShaderNodeMix")
    fade.data_type = "RGBA"
    S(fade.inputs, "B_Color").default_value = (0, 0, 0, 1)
    L(inv.outputs[0], S(fade.inputs, "A_Color"))
    out = N("NodeGroupOutput")
    ng.interface.new_socket("Image", in_out="OUTPUT", socket_type="NodeSocketColor")
    L(S(fade.outputs, "Result_Color"), out.inputs[0])
    for f in range(1, frames + 1):
        t = (f - 1) / FPS
        cur = [im for im in impacts if im[0] <= t < im[1]]
        hit = bool(cur)
        inverted = hit and len(cur[0]) > 2 and cur[0][2] == "inv"
        cutoff = float(cur[0][3]) if hit and len(cur[0]) > 3 else 18.0      # Bright scenes need a lower cutoff
        inv.inputs["Fac"].default_value = 1.0 if inverted else 0.0
        inv.inputs["Fac"].keyframe_insert("default_value", frame=f)
        imp_hs.inputs["Saturation"].default_value = 0.0 if hit else 1.0
        imp_bc.inputs["Contrast"].default_value = 100.0 if hit else 0.0
        imp_bc.inputs["Brightness"].default_value = cutoff if hit else 0.0
        S(fade.inputs, "Factor_Float").default_value = max(1.0 - k01(t, 0.0, 0.5), k01(t, length - 0.7, length))
        for s2 in (imp_hs.inputs["Saturation"], imp_bc.inputs["Contrast"], imp_bc.inputs["Brightness"], S(fade.inputs, "Factor_Float")):
            s2.keyframe_insert("default_value", frame=f)
    if ng.animation_data and ng.animation_data.action:
        M._set_interp(ng.animation_data.action, "CONSTANT")


def render(out_dir, film, length, preview, preview_times):
    frames = int(length * FPS)
    r = M.SC.render
    r.engine = "BLENDER_EEVEE"
    r.resolution_x, r.resolution_y = W, H
    r.resolution_percentage = 50 if preview else 100
    r.fps = FPS
    r.use_motion_blur = True
    M.SC.eevee.taa_render_samples = 8 if preview else 24
    M.SC.eevee.use_shadows = True
    M.SC.eevee.volumetric_tile_size = "8"
    M.SC.eevee.use_volumetric_shadows = True
    M.SC.view_settings.view_transform = "Standard"
    M.SC.frame_start, M.SC.frame_end = 1, frames
    for ob in M.SC.objects:                                            # Shadow budget: few shadow casters
        if ob.type == "LIGHT" and ob.data.type == "POINT" and not ob.get("shadow"):
            ob.data.use_shadow = False
    if preview:
        for t in preview_times:
            M.SC.frame_set(int(t * FPS) + 1)
            r.filepath = os.path.join(out_dir, "preview_%05.2f.png" % t)
            bpy.ops.render.render(write_still=True)
            print("FILM preview", t, M.SC.camera.name)
        return
    os.makedirs(os.path.join(out_dir, "frames"), exist_ok=True)
    r.image_settings.file_format = "PNG"
    r.filepath = os.path.join(out_dir, "frames", "f_")
    bpy.ops.render.render(animation=True)
    print("FILM frames done:", frames)
    vs = bpy.data.scenes.new("video")
    vs.render.resolution_x, vs.render.resolution_y = W, H
    vs.render.fps = FPS
    se = vs.sequence_editor_create()
    coll = se.strips if hasattr(se, "strips") else se.sequences
    strip = coll.new_image("frames", os.path.join(out_dir, "frames", "f_0001.png"), 1, 1)
    for f in range(2, frames + 1):
        strip.elements.append("f_%04d.png" % f)
    vs.frame_start, vs.frame_end = 1, frames
    for fmt, codec, ext in (("MPEG4", "H264", "mp4"), ("OGG", "THEORA", "ogv")):
        if hasattr(vs.render.image_settings, "media_type"):
            vs.render.image_settings.media_type = "VIDEO"
        vs.render.image_settings.file_format = "FFMPEG"
        vs.render.ffmpeg.format = fmt
        vs.render.ffmpeg.codec = codec
        if codec == "H264":
            vs.render.ffmpeg.constant_rate_factor = "HIGH"
        else:
            vs.render.ffmpeg.video_bitrate = 3000
        vs.render.filepath = os.path.join(out_dir, film + "." + ext)
        with bpy.context.temp_override(scene=vs):
            bpy.ops.render.render(animation=True, scene=vs.name)
        print("FILM video:", vs.render.filepath)


def key_rig(rig, f):
    for ob in rig.values():
        ob.keyframe_insert("location", frame=f)
        ob.keyframe_insert("rotation_euler", frame=f)


def finish_interp():
    """Characters on twos (constant poses), everything else linear."""
    for ob in bpy.data.objects:
        ad = ob.animation_data
        if ad is None or ad.action is None:
            continue
        constant = ("rig_" in ob.name and not ob.name.endswith("rig_root")) or ob.name.startswith("folk_body")
        M._set_interp(ad.action, "CONSTANT" if constant else "LINEAR")


def bolt(name, a, b, mat, rng, segs=7):
    """A zig-zag lightning bolt from a to b (hidden: scale 0)."""
    root = M.empty(name, (0, 0, 0))
    pts = [a]
    for i in range(1, segs):
        p = a.lerp(b, i / segs)
        pts.append(p + V((rng.uniform(-0.25, 0.25), rng.uniform(-0.25, 0.25), rng.uniform(-0.2, 0.2))))
    pts.append(b)
    for p, q in zip(pts, pts[1:]):
        seg = M.cyl("bolt_seg", 0.035, (q - p).length, (p + q) / 2, mat, line=0, seg=6, parent=root)
        seg.rotation_euler = (q - p).to_track_quat("Z", "Y").to_euler()
    root.scale = (0, 0, 0)
    return root


# ============================================================
# FILM: ls_capture  (21 s)
# ============================================================
CAPTURE_LEN = 21.0


def townsperson(i, x, y, rng):
    """A Halcyon townsperson: robe, head, arms (simple shapes; they turn to stare)."""
    cols = [(0.30, 0.42, 0.62), (0.62, 0.32, 0.28), (0.34, 0.50, 0.32), (0.66, 0.58, 0.34), (0.42, 0.34, 0.52), (0.50, 0.50, 0.54)]
    skin = [(0.95, 0.80, 0.66), (0.80, 0.60, 0.45), (0.62, 0.44, 0.30)][i % 3]
    robe = M.mat_cel("folk_robe%d" % i, cols[i % len(cols)])
    skm = M.mat_cel("folk_skin%d" % i, skin)
    root = M.empty("folk_root", (x, y, 0))
    body = M.empty("folk_body", (0, 0, 0), root)
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=12, radius1=0.32, radius2=0.18, depth=1.35)
    r = M.obj_from_bm("folk", bm, robe, line=0.008, parent=body)
    r.location = (0, 0, 0.68)
    M.sphere("folk_head", 0.17, (0, 0, 1.55), skm, seg=12, rings=8, line=0.008, parent=body)
    for s in (-1, 1):
        arm = M.cyl("folk_arm", 0.06, 0.55, (0, s * 0.24, 1.05), robe, line=0.006, parent=body)
        arm.rotation_euler = (s * 0.15, 0, 0)
    sc = rng.uniform(0.82, 1.05) if i % 7 else 0.7                    # (a child now and then)
    root.scale = (sc, sc, sc)
    return root, body


def film_capture(glb_dir, out_dir, preview):
    S = M.build(glb_dir)                                               # The Halcyon set + everyone (from the toolkit)
    frames = int(CAPTURE_LEN * FPS)
    rng = random.Random(142)
    # Hide what belongs to the time-stop film
    for key in ("shock", "spark", "sigil", "core_red", "visor_red", "bolt_root", "embers"):
        S[key].scale = (0, 0, 0)
    S["red_l"].data.energy = 0.0
    S["core_light"].data.energy = 6.0
    # Townsfolk along the street
    folk = []
    for i in range(16):
        x = -33.0 + i * 1.3 + rng.uniform(-0.3, 0.3)
        y = (2.9 if i % 2 == 0 else -2.9) + rng.uniform(-0.2, 0.2)
        if y > 0 and x > -22.5:
            y = -2.9 - rng.uniform(0, 0.3)
        root, body = townsperson(i, x, y, rng)
        folk.append({"root": root, "body": body, "x": x, "y": y, "seed": rng.random() * 6})
    # The storm-rod bolts: from each blocking guard's spear tip to one of the three
    bolt_m = M.mat_emit("rodbolt", (0.55, 0.85, 1.0), 22.0)
    block = [(-11.3, 1.6), (-11.0, 0.5), (-11.2, -0.6), (-11.5, -1.7)]
    party_stop = {"arch": V((-14.2, 0.6)), "war": V((-14.4, -0.7)), "nl": V((-15.6, 0.0))}
    bolts = []
    for i, (gx, gy) in enumerate(block):
        target = list(party_stop.values())[i % 3]
        bolts.append(bolt("rodbolt", V((gx - 0.4, gy, 2.0)), V((target.x, target.y, 1.3)), bolt_m, rng))
    hit_l = []
    for who, p in party_stop.items():
        l = bpy.data.objects.new("hit_l", bpy.data.lights.new("hit_l", "POINT"))
        M.SC.collection.objects.link(l)
        l.location = (p.x, p.y, 1.4)
        l.data.color = (0.5, 0.8, 1.0)
        hit_l.append(l)
    guards = S["guards"]
    lg = guards[-1]                                                    # The laughing guard (toolkit's last one)
    for f in range(1, frames + 1):
        t = (f - 1) / FPS
        tt = twos(t)
        # --- rain + the moon's lightning flash at the start ---
        S["rain_root"].location.z = -((t * 14.0) % 16.0)
        S["rain_root"].keyframe_insert("location", frame=f)
        M.SC["freeze"] = 0.0
        M.SC["core"] = 0.3 + 2.5 * (1.0 if 11.0 <= t < 11.5 else 0.0)
        M.SC.keyframe_insert('["freeze"]', frame=f)
        M.SC.keyframe_insert('["core"]', frame=f)
        # --- the three walk in, are blocked, knocked down (12.0), then wake up in the cells (cut at 16) ---
        walk = k01(t, 0.0, 9.4)
        for key, rig, y, lag in (("arch", S["arch"], 0.6, 0.0), ("war", S["war"], -0.7, 0.2), ("nl", S["nl"], 0.0, 1.3)):
            if t < 16.0:
                stop = party_stop[key]
                x = lerp(-38.0 - lag, stop.x, walk)
                M.place(rig, x, y if t < 9.4 else stop.y, 0.0)
                fall = ease(k01(tt, 12.15, 12.75))
                if walk < 1.0:
                    M.pose(rig, 1.0, 1.0, 0.0, tt * 7.0 + lag, 0.0)
                else:
                    M.pose(rig, 1.0, 1.0, 0.06 if t < 12.1 else 0.0, None, 0.0)
                    if key == "arch" and 11.0 <= t < 12.1:             # The core flares - he could fight
                        rig["sh_n"].rotation_euler.y = -0.5
                    if key == "war" and 10.0 <= t < 12.1:              # The Warrior raises his fists
                        rig["sh_n"].rotation_euler.y = -1.2
                        rig["sh_f"].rotation_euler.y = -1.0
                        rig["el_n"].rotation_euler.y = -1.6
                rig["root"].rotation_euler.y = -1.5 * fall
                rig["hips"].location.z -= 0.05 * fall
            else:                                                      # In the cells
                if key == "arch":
                    M.place(rig, -12.0, 5.2, -math.pi / 2)
                    M.pose(rig, 0.0, 0.0, 0.18)
                elif key == "war":
                    M.place(rig, -12.0, -5.6, math.pi / 2)
                    M.pose(rig, 0.0, 0.0, 0.5)
                else:
                    M.place(rig, -15.0, 4.3, -math.pi / 2)
                    M.pose(rig, 1.0, 1.0, 0.0)
                rig["root"].rotation_euler.y = 0.0
            key_rig(rig, f)
        # --- the guards: step out of the crowd and block the street, rods lowered; then stand over them ---
        for gi, g in enumerate(guards):
            rig = g["rig"]
            if g.get("laugh"):
                if t < 19.0:                                           # (one of the blockers at first)
                    bx, by = block[3]
                    M.place(rig, bx + 0.2, by, math.pi)
                    M.pose(rig, 1.0, 1.0, 0.0, None, 0.0)
                else:                                                  # ...then he walks up to the cells and LAUGHS
                    w = ease(k01(t, 19.0, 19.9))
                    M.place(rig, lerp(-11.3, -10.9, w), lerp(-1.7, 2.3, w), math.pi / 2)
                    if w < 1.0:
                        M.pose(rig, 1.0, 1.0, 0.0, tt * 7.0, 0.0)
                    else:
                        bob = abs(math.sin(tt * 13.0))
                        M.pose(rig, 1.0, 1.0, -0.18 - 0.08 * bob, None, 0.0)
                        rig["head"].rotation_euler.y = -0.45 - 0.15 * bob
                        rig["sh_f"].rotation_euler = (-0.2, -1.5, 0)
                        rig["sh_n"].rotation_euler = (0.5, -0.3, 0)
                        rig["el_n"].rotation_euler.y = -1.6
            else:
                if gi < 3 and t >= 16.0:
                    M.place(rig, -6.5 - gi * 1.4, -2.4 if gi % 2 else 2.2, math.pi)
                    M.pose(rig, 1.0, 1.0, 0.0, None, 0.0)
                elif gi < 3:
                    bx, by = block[gi]
                    sx, sy = bx + 3.0, (3.0 if by > 0 else -3.0)
                    m = ease(k01(t, 7.6 + gi * 0.2, 9.0 + gi * 0.2))
                    M.place(rig, lerp(sx, bx, m), lerp(sy, by, m), math.pi)
                    M.pose(rig, 1.0, 1.0, 0.0, tt * 7.0 if 0.0 < m < 1.0 else None, 0.0)
                    if m >= 1.0 and t < 16.0:
                        rig["sh_n"].rotation_euler.y = -1.35            # Rod lowered at them
                else:
                    M.place(rig, -2.0 + gi * 2.5, 1.2 if gi % 2 else -1.2, math.pi)
                    M.pose(rig, 1.0, 1.0, 0.0, None, 0.0)
            key_rig(rig, f)
        # --- the storm-rods fire (12.0 - 12.45) ---
        on = 12.0 <= t < 12.45
        for i, b in enumerate(bolts):
            vis = on and random.Random(f * 3 + i).random() < 0.8
            b.scale = (1, 1, 1) if vis else (0, 0, 0)
            b.keyframe_insert("scale", frame=f)
        for l in hit_l:
            l.data.energy = 2500.0 if on else 0.0
            l.data.keyframe_insert("energy", frame=f)
        # --- the townsfolk turn to stare as the three pass, flinch at the bolts ---
        mid = lerp(-38.0, -14.2, walk)
        for p in folk:
            look = math.atan2(0.0 - p["y"], mid - p["x"])
            flinch = ease(k01(t, 12.0, 12.6))
            p["root"].rotation_euler.z = look
            p["body"].location = (-0.4 * flinch, 0, 0)
            p["body"].rotation_euler.y = -0.25 * flinch + 0.04 * math.sin(tt * 2 + p["seed"])
            p["root"].keyframe_insert("rotation_euler", frame=f)
            p["body"].keyframe_insert("location", frame=f)
            p["body"].keyframe_insert("rotation_euler", frame=f)
        # --- the cell bars: up in the roof until the cut, then they SLAM down one after another ---
        for key, at in (("arch", 16.4), ("nl", 17.0), ("war", 17.9)):
            drop = ease(k01(t, at, at + 0.12)) if t >= 16.0 else 0.0
            for b, bar in enumerate(S["bars"][key]):
                bar.location.z = 1.65 + 3.4 * (1.0 - drop)
                bar.keyframe_insert("location", frame=f)
    finish_interp()
    ax = -12.0
    party = lambda t: V((lerp(-38.0, -14.4, k01(t, 0.0, 9.4)), 0.0, 0.0))
    shot("K1", 0.0, 3.0, lambda u, t: (V((-60, -12, 9)).lerp(V((-52, -8, 4.5)), ease(u)), V((-34, 0, 3)).lerp(party(t) + V((0, 0, 1.5)), ease(u)), 30), frames)
    shot("K2", 3.0, 6.5, lambda u, t: (party(t) + V((3.2, -4.0, 1.5)), party(t) + V((0, 0, 1.3)), 32), frames,
         focus=lambda u, t, p: (p - (party(t) + V((0, 0, 1.3)))).length, fstop=2.4)
    shot("K3", 6.5, 8.0, lambda u, t: (V((-23.6, -4.2, 1.7)), party(t) + V((0, 0, 1.3)), 45), frames,
         focus=lambda u, t, p: (p - (party(t) + V((0, 0, 1.3)))).length, fstop=1.8)
    shot("K4", 8.0, 10.0, lambda u, t: (V((-8.8, 0.3, 0.4)).lerp(V((-9.2, 0.1, 0.5)), ease(u)), V((-14.5, 0, 1.4)), 26), frames)
    shot("K5", 10.0, 10.5, lambda u, t: (V((-12.4, -1.3, 1.6)), V((-14.4, -0.7, 1.55)), 40), frames, shake=0.004)
    shot("K6", 10.5, 11.0, lambda u, t: (V((-13.6, -0.4, 1.75)), V((-15.6, 0.0, 1.75)), 40), frames, shake=0.004)
    shot("K7", 11.0, 11.5, lambda u, t: (V((-12.2, 1.3, 1.3)), V((-14.2, 0.6, 1.4)), 38), frames, shake=0.006)
    shot("K8", 11.5, 14.0, lambda u, t: (V((-18.0, -2.6, 1.2)).lerp(V((-18.4, -2.2, 1.5)), ease(u)), V((-13.4, 0, 1.3)), 30), frames, shake=0.01)
    shot("K9", 14.0, 16.0, lambda u, t: (V((-13.0, -1.6, 4.4)).lerp(V((-13.4, -1.2, 3.8)), ease(u)), V((-14.6, 0, 0.2)), 30), frames)
    shot("K10", 16.0, 17.6, lambda u, t: (V((ax + 0.18, 0.4, 1.4)), V((ax, 5.2, 1.2)), 30), frames)
    shot("K11", 17.6, 19.0, lambda u, t: (V((ax - 0.18, -0.9, 1.3)), V((ax, -5.6, 0.9)), 32), frames)
    shot("K12", 19.0, CAPTURE_LEN, lambda u, t: (V((-8.4, -1.6, 1.5)).lerp(V((-8.9, -1.2, 1.55)), ease(u)), V((-11.2, 3.0, 1.6)), 30), frames)
    compositor(frames, CAPTURE_LEN, [(8.0, 8.083, "inv"), (11.32, 11.487), (12.0, 12.083, "inv"), (12.1, 12.183), (12.7, 12.783, "inv"), (16.4, 16.483), (17.0, 17.083, "inv"), (17.9, 17.983), (20.0, 20.083, "inv")])
    render(out_dir, "ls_capture", CAPTURE_LEN, preview, (1.5, 4.5, 7.2, 9.0, 10.2, 10.7, 11.2, 11.55, 12.2, 13.0, 15.0, 16.5, 18.2, 19.5, 20.3, 20.8))


def lerp(a, b, k):
    return a + (b - a) * k


# ============================================================
# A fresh scene (films that don't use the Halcyon set)
# ============================================================
def setup_scene(sky=(0.9, 0.6, 0.3), haze=0.004):
    """A fresh scene. haze 0 = no world volume (it swallows a bright sky; use sky_dome() then)."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    M.SC = bpy.context.scene
    M.FREEZE_MATS.clear()
    for p in ("freeze", "core", "flash", "burn"):
        M.SC[p] = 0.0
    M.LINE = M.mat_emit("line", (0.04, 0.035, 0.07), 1.0)
    M.LINE.use_backface_culling = True
    w = bpy.data.worlds.new("w")
    M.SC.world = w
    w.use_nodes = True
    bg = w.node_tree.nodes["Background"]
    bg.inputs[0].default_value = (*sky, 1)
    if haze > 0:
        vs = w.node_tree.nodes.new("ShaderNodeVolumeScatter")
        vs.inputs["Density"].default_value = haze
        vs.inputs["Anisotropy"].default_value = 0.5
        w.node_tree.links.new(vs.outputs[0], w.node_tree.nodes["World Output"].inputs["Volume"])
    return bg


def sky_dome(top_a, low_a, top_b, low_b, prop="burn"):
    """A huge sphere around everything: a vertical gradient that turns from (a) to (b) with the scene prop."""
    m = bpy.data.materials.new("sky")
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    N, L = nt.nodes.new, nt.links.new
    out = N("ShaderNodeOutputMaterial")
    tc = N("ShaderNodeTexCoord")
    sep = N("ShaderNodeSeparateXYZ")
    L(tc.outputs["Object"], sep.inputs[0])
    mr = N("ShaderNodeMapRange")
    mr.inputs["From Min"].default_value = -0.2
    mr.inputs["From Max"].default_value = 0.8
    L(sep.outputs[2], mr.inputs["Value"])
    bv = N("ShaderNodeValue")
    M._drive(bv.outputs[0], prop)
    cols = []
    for a, b in ((low_a, low_b), (top_a, top_b)):
        mx = N("ShaderNodeMix")
        mx.data_type = "RGBA"
        L(bv.outputs[0], M._sock(mx.inputs, "Factor_Float"))
        M._sock(mx.inputs, "A_Color").default_value = (*a, 1)
        M._sock(mx.inputs, "B_Color").default_value = (*b, 1)
        cols.append(M._sock(mx.outputs, "Result_Color"))
    grad = N("ShaderNodeMix")
    grad.data_type = "RGBA"
    L(mr.outputs[0], M._sock(grad.inputs, "Factor_Float"))
    L(cols[0], M._sock(grad.inputs, "A_Color"))
    L(cols[1], M._sock(grad.inputs, "B_Color"))
    em = N("ShaderNodeEmission")
    L(M._sock(grad.outputs, "Result_Color"), em.inputs["Color"])
    L(em.outputs[0], out.inputs["Surface"])
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=32, v_segments=16, radius=1.0)
    me = bpy.data.meshes.new("sky")
    bm.to_mesh(me)
    bm.free()
    me.materials.append(m)
    ob = bpy.data.objects.new("sky", me)
    M.SC.collection.objects.link(ob)
    ob.scale = (150, 150, 150)
    return ob


def mat_burn(name, col_a, col_b, glow_a=0.0, glow_b=0.0, alpha=1.0):
    """Cel colour that turns from col_a to col_b (and glows more) as the scene's "burn" goes 0 -> 1."""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    N, L = nt.nodes.new, nt.links.new
    out = N("ShaderNodeOutputMaterial")
    dif = N("ShaderNodeBsdfDiffuse")
    s2r = N("ShaderNodeShaderToRGB")
    L(dif.outputs[0], s2r.inputs[0])
    bw = N("ShaderNodeRGBToBW")
    L(s2r.outputs[0], bw.inputs[0])
    ramp = N("ShaderNodeValToRGB")
    ramp.color_ramp.interpolation = "CONSTANT"
    ramp.color_ramp.elements[0].color = (0.45, 0.4, 0.5, 1)
    ramp.color_ramp.elements[1].position = 0.3
    ramp.color_ramp.elements[1].color = (1, 1, 1, 1)
    L(bw.outputs[0], ramp.inputs[0])
    bv = N("ShaderNodeValue")
    M._drive(bv.outputs[0], "burn")
    mix = N("ShaderNodeMix")
    mix.data_type = "RGBA"
    L(bv.outputs[0], M._sock(mix.inputs, "Factor_Float"))
    M._sock(mix.inputs, "A_Color").default_value = (*col_a, 1)
    M._sock(mix.inputs, "B_Color").default_value = (*col_b, 1)
    col = M._sock(mix.outputs, "Result_Color")
    mul = N("ShaderNodeMix")
    mul.data_type = "RGBA"
    mul.blend_type = "MULTIPLY"
    M._sock(mul.inputs, "Factor_Float").default_value = 1.0
    L(col, M._sock(mul.inputs, "A_Color"))
    L(ramp.outputs[0], M._sock(mul.inputs, "B_Color"))
    em = N("ShaderNodeEmission")
    L(M._sock(mul.outputs, "Result_Color"), em.inputs["Color"])
    gm = N("ShaderNodeMath")
    gm.operation = "MULTIPLY_ADD"
    L(bv.outputs[0], gm.inputs[0])
    gm.inputs[1].default_value = glow_b - glow_a
    gm.inputs[2].default_value = 1.0 + glow_a
    L(gm.outputs[0], em.inputs["Strength"])
    sh = em.outputs[0]
    if alpha < 1.0:
        tr = N("ShaderNodeBsdfTransparent")
        mx = N("ShaderNodeMixShader")
        mx.inputs[0].default_value = alpha
        L(tr.outputs[0], mx.inputs[1])
        L(sh, mx.inputs[2])
        sh = mx.outputs[0]
        if hasattr(m, "surface_render_method"):
            m.surface_render_method = "BLENDED"
    L(sh, out.inputs["Surface"])
    return m


def ell(name, r, scale, loc, mat, parent=None, line=0.0, seg=16, rings=10):
    ob = M.sphere(name, r, loc, mat, seg=seg, rings=rings, line=line, parent=parent)
    ob.scale = scale
    return ob


HERO_ARCH = {"leg": ((0.22, 0.86, 0.28), {"freeze": False}), "arm": ((0.22, 0.86, 0.28), {"freeze": False}),
             "chest": ((1.0, 1.0, 1.0), {"freeze": False}), "belt": ((0.25, 0.27, 0.31), {"freeze": False}),
             "foot": ((0.12, 0.13, 0.16), {"freeze": False}), "hand": ((0.08, 0.52, 0.15), {"freeze": False}),
             "head_col": ((1.0, 1.0, 1.0), {"freeze": False}), "visor": ((0.05, 0.06, 0.09), {"freeze": False, "rim": 0.9}),
             "core": ((0.25, 0.75, 1.0), {"freeze": False, "glow": 2.0})}
HERO_WAR = {"leg": ((0.16, 0.12, 0.26), {"freeze": False}), "arm": ((0.16, 0.12, 0.26), {"freeze": False}),
            "chest": ((0.16, 0.12, 0.26), {"freeze": False}), "belt": ((0.32, 0.25, 0.48), {"freeze": False}),
            "foot": ((0.09, 0.07, 0.15), {"freeze": False}), "hand": ((0.09, 0.07, 0.15), {"freeze": False}),
            "head_col": ((0.78, 0.80, 0.86), {"freeze": False}), "dark": ((0.02, 0.02, 0.03), {"freeze": False})}


# ============================================================
# FILM: tf_the_sun  (14.5 s)  THE SUN -> THE CONSUMER
# ============================================================
SUN_LEN = 14.5


def film_the_sun(glb_dir, out_dir, preview):
    bg = setup_scene((0.95, 0.66, 0.32), 0.0)
    sky_dome((0.98, 0.80, 0.50), (1.0, 0.62, 0.30), (0.30, 0.04, 0.02), (0.75, 0.16, 0.04))   # Gold heaven -> blood-orange
    rng = random.Random(50)
    frames = int(SUN_LEN * FPS)
    # ---------- the Sun Peak: a summit of pale rock above a sea of clouds ----------
    rock = M.mat_cel("peak_rock", (0.62, 0.52, 0.44), rim=0.5, freeze=False)
    rock_dk = M.mat_cel("peak_rock_dk", (0.42, 0.34, 0.30), rim=0.4, freeze=False)
    cloudm = mat_burn("cloud_sea", (1.0, 0.86, 0.72), (0.85, 0.32, 0.12), 0.1, 0.6)
    M.box("summit", (16, 12, 2.0), (0, -6, -1.0), rock, line=0.02)
    for i in range(18):
        a = rng.uniform(0, math.tau)
        r = rng.uniform(5.5, 9.5)
        ell("crag", rng.uniform(0.8, 2.2), (1, 1, rng.uniform(0.6, 1.6)), (math.cos(a) * r, -6 + math.sin(a) * r * 0.7, rng.uniform(-0.3, 0.6)),
            rock if i % 2 else rock_dk, line=0.02, seg=7, rings=5)
    for i in range(70):
        a = rng.uniform(0, math.tau)
        r = rng.uniform(12, 70)
        ell("cloud", rng.uniform(4, 9), (1, 1, 0.35), (math.cos(a) * r, math.sin(a) * r, rng.uniform(-9, -4)), cloudm, seg=10, rings=6)
    # ---------- THE SUN ----------
    white = mat_burn("sun_white", (1.0, 0.96, 0.88), (0.55, 0.12, 0.03), 0.1, 0.25)
    gold = mat_burn("sun_gold", (1.0, 0.80, 0.32), (1.0, 0.42, 0.05), 0.6, 2.5)
    pupil = M.mat_cel("sun_pupil", (0.35, 0.2, 0.05), freeze=False)
    aura_m = mat_burn("sun_aura", (1.0, 0.95, 0.75), (1.0, 0.35, 0.05), 0.4, 1.2, alpha=0.06)
    crack_m = M.mat_emit("crack", (1.0, 0.45, 0.06), 14.0)
    root = M.empty("sun_root", (0, 5, 4.6))
    body = M.empty("sun_body", (0, 0, 0), root)
    torso = ell("sun_torso", 0.5, (1, 1, 1.5), (0, 0, 2.0), white, body, line=0.012)
    head = M.empty("sun_head", (0, 0, 3.25), body)
    ell("sun_face", 0.42, (1, 1, 1.05), (0, 0, 0), white, head, line=0.012)
    for z in (-0.13, 0.13):                                              # Serene closed eyes
        M.box("sun_eye", (0.03, 0.12, 0.02), (0.4, z, 0.04), pupil, line=0, parent=head)
    crown = M.empty("sun_crown", (0, 0, 0.5), head)
    bpy.ops.mesh.primitive_torus_add(major_radius=0.32, minor_radius=0.05, major_segments=32, minor_segments=8)
    ring = bpy.context.object
    ring.data.materials.append(gold)
    ring.parent = crown
    spikes = []
    for k in range(9):                                                   # The melted crown of spikes (Consumer)
        a = k * math.tau / 9
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, segments=6, radius1=0.08, radius2=0.0, depth=0.7)
        sp = M.obj_from_bm("crown_spike", bm, gold, parent=crown)
        sp.location = (math.cos(a) * 0.3, math.sin(a) * 0.3, 0.3)
        sp.rotation_euler = (math.sin(a) * 0.5, -math.cos(a) * 0.5 + rng.uniform(-0.3, 0.3), 0)
        sp.scale = (0, 0, 0)
        spikes.append(sp)
    for z in (-1, 1):                                                    # Feathered antennae
        an = M.cyl("antenna", 0.03, 1.0, (0.1, z * 0.18, 0.75), white, line=0.004, parent=head)
        an.rotation_euler = (z * 0.45, -0.3, 0)
    wings = []
    for k in range(4):
        top = k < 2
        side = -1.0 if k % 2 == 0 else 1.0
        piv = M.empty("wing_piv", (-0.15, side * 0.25, 2.55 if top else 1.75), body)
        wr = 1.7 if top else 1.25
        wc = (0, side * (1.6 if top else 1.2), 0.85 if top else -0.55)
        w = ell("wing", wr, (0.07, 1, 1), wc, white, piv, line=0.012, seg=20, rings=12)
        rim = ell("wing_rim", wr * 1.06, (0.05, 1, 1), (wc[0] - 0.03, wc[1], wc[2]), gold, piv, seg=20, rings=12)
        ell("eyespot", wr * 0.3, (0.3, 1, 1), (wc[0] + 0.1, wc[1] * 1.05, wc[2] + 0.05), gold, piv)
        ell("pupil", wr * 0.13, (0.3, 1, 1), (wc[0] + 0.14, wc[1] * 1.05, wc[2] + 0.05), pupil, piv)
        shreds = []
        for s_ in range(7):                                              # Torn-off burning shreds
            bm = bmesh.new()
            for _ in range(3):
                bm.verts.new(V((0, rng.uniform(-0.5, 0.5), rng.uniform(-0.5, 0.5))))
            bm.faces.new(bm.verts)
            sh = M.obj_from_bm("shred", bm, white, parent=piv)
            sh.location = (wc[0], wc[1] + side * rng.uniform(-0.6, 0.6), wc[2] + rng.uniform(-0.7, 0.7))
            sh.scale = (0, 0, 0)
            shreds.append([sh, V(sh.location), V((rng.uniform(-0.5, 0.5), side * rng.uniform(0.8, 2.0), rng.uniform(-1.5, 0.5))), rng.uniform(-4, 4)])
        wings.append({"piv": piv, "side": side, "top": top, "wing": w, "rim": rim, "shreds": shreds})
    cracks = []
    for k in range(26):                                                  # Orange cracks spreading over her
        a = rng.uniform(0, math.tau)
        z = rng.uniform(0.9, 3.6)
        r = 0.43 if z > 2.9 else 0.5 * math.sqrt(max(0.05, 1 - ((z - 2.0) / 1.55) ** 2))
        c = M.box("crack", (0.02, rng.uniform(0.15, 0.4), 0.025), (math.cos(a) * r * 1.02, math.sin(a) * r * 1.02, z), crack_m, line=0, parent=body)
        c.rotation_euler = (rng.uniform(-1, 1), 0, a)
        c.scale = (0, 0, 0)
        cracks.append([c, rng.uniform(2.0, 6.0)])
    maw = M.empty("maw", (0.48, 0, 2.05), body)                          # The MAW in the chest
    ell("maw_hole", 0.32, (0.15, 1, 1.2), (0, 0, 0), M.mat_emit("maw_dark", (0.05, 0.0, 0.0), 1.0), maw)
    ell("maw_fire", 0.2, (0.1, 1, 1.2), (0.03, 0, 0), M.mat_emit("maw_fire", (1.0, 0.5, 0.1), 20.0), maw)
    tooth_m = M.mat_cel("tooth", (0.95, 0.9, 0.8), freeze=False)
    for k in range(14):
        a = k * math.tau / 14
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, segments=5, radius1=0.045, radius2=0.0, depth=0.22)
        tooth = M.obj_from_bm("tooth", bm, tooth_m, parent=maw)
        tooth.location = (0.03, math.cos(a) * 0.3, math.sin(a) * 0.36)
        tooth.rotation_euler = (a + math.pi / 2, 0, 0)
    maw.scale = (0, 0, 0)
    aura = ell("aura", 2.6, (1, 1, 1), (0, 0, 2.2), aura_m, body, seg=24, rings=14)
    shock = M.sphere("heat_shock", 1.0, (0, 5, 6.6), M.mat_shell("heat_m", (1.0, 0.45, 0.1), 10.0), seg=32, rings=16)
    shock.scale = (0, 0, 0)
    embers = M.merged_boxes("embers", [((rng.uniform(-14, 14), rng.uniform(-8, 14), rng.uniform(-2, 12)), (0.04, 0.04, 0.04)) for _ in range(400)],
                            M.mat_emit("ember", (1.0, 0.5, 0.1), 12.0))
    em_root = M.empty("embers_root")
    embers.parent = em_root
    em_root.scale = (0, 0, 0)
    glow = bpy.data.objects.new("sun_glow", bpy.data.lights.new("sun_glow", "POINT"))
    M.SC.collection.objects.link(glow)
    glow.parent = body
    glow.location = (1.0, 0, 2.2)
    glow["shadow"] = True
    key = bpy.data.objects.new("key", bpy.data.lights.new("key", "SUN"))
    M.SC.collection.objects.link(key)
    key.data.energy = 2.6
    key.data.color = (1.0, 0.86, 0.66)
    key.rotation_euler = (V((0, 0, 0)) - V((-4, 10, 8))).to_track_quat("-Z", "Y").to_euler()
    arch = M.load_rig(os.path.join(glb_dir, "architect.glb"), HERO_ARCH, "A_")
    war = M.load_rig(os.path.join(glb_dir, "warrior.glb"), HERO_WAR, "W_")
    for f in range(1, frames + 1):
        t = (f - 1) / FPS
        tt = twos(t)
        burn = ease(k01(t, 2.0, 10.5))
        M.SC["burn"] = burn
        M.SC.keyframe_insert('["burn"]', frame=f)
        sky = V((0.95, 0.66, 0.32)).lerp(V((0.55, 0.12, 0.04)), ease(k01(t, 9.0, 11.2)))
        bg.inputs[0].default_value = (sky.x, sky.y, sky.z, 1)
        bg.inputs[0].keyframe_insert("default_value", frame=f)
        reel = math.sin(tt * 6.0) * 0.12 * (1.0 - k01(t, 2.0, 3.0)) if t < 3.0 else 0.0
        bloat = ease(k01(tt, 4.0, 10.5))
        root.location = (0, 5, 4.6 + math.sin(tt * 1.5) * 0.12 - 0.5 * bloat)
        root.rotation_euler = (reel, 0.2 * math.sin(tt * 3.1) * (1.0 - bloat) - 0.25 * bloat, -math.pi / 2)
        torso.scale = (1.0 + 0.9 * bloat, 1.0 + 0.9 * bloat, 1.5 + 0.6 * bloat)
        head.location = (0.1 * bloat, 0, 3.25 - 0.35 * bloat)
        head.rotation_euler = (0, -0.35 * ease(k01(tt, 10.6, 11.0)), 0)
        ring.scale = V((1, 1, 1)) * (1.0 - 0.5 * ease(k01(tt, 7.0, 8.0)))
        for k, sp in enumerate(spikes):
            g = ease(k01(tt, 7.0 + k * 0.08, 7.8 + k * 0.08))
            sp.scale = (g, g, g * (1.0 + 0.2 * math.sin(tt * 5 + k)))
            sp.keyframe_insert("scale", frame=f)
        for c, at in cracks:
            g = ease(k01(t, at, at + 0.4))
            c.scale = (g, g, g)
            c.keyframe_insert("scale", frame=f)
        for wg in wings:
            flap = math.sin(tt * 3.0) * 0.25 * (1.0 - bloat * 0.6)
            tear = ease(k01(tt, 5.6, 6.6))
            wg["piv"].rotation_euler = (wg["side"] * flap - wg["side"] * 0.35 * tear, 0.25 * tear, 0)
            shrink = 1.0 - 0.42 * tear
            wg["wing"].scale = (0.07, shrink, shrink * (1.0 - 0.15 * tear))
            wg["rim"].scale = (0.05 * (1.0 - tear), shrink, shrink)
            wg["piv"].keyframe_insert("rotation_euler", frame=f)
            wg["wing"].keyframe_insert("scale", frame=f)
            wg["rim"].keyframe_insert("scale", frame=f)
            for sh, base, vel, spin in wg["shreds"]:
                fly = max(0.0, t - 5.8)
                on = 0.0 < fly < 5.0
                sh.location = base + vel * fly + V((0, 0, -0.6 * fly * fly))
                sh.rotation_euler = (spin * fly, spin * 0.6 * fly, 0)
                sh.scale = (1, 1, 1) if on else (0, 0, 0)
                sh.keyframe_insert("location", frame=f)
                sh.keyframe_insert("rotation_euler", frame=f)
                sh.keyframe_insert("scale", frame=f)
        m = ease(k01(tt, 8.8, 10.4))
        maw.scale = (m * 1.6, m * 1.6 * (1.0 + 0.1 * math.sin(tt * 9)), m * 1.6)
        maw.location = (0.5 * (1.0 + 0.9 * bloat) + 0.02, 0, 2.05)
        maw.keyframe_insert("location", frame=f)
        root.scale = V((1, 1, 1)) * (1.0 + 0.35 * bloat)
        root.keyframe_insert("scale", frame=f)
        aura.scale = V((1, 1, 1)) * (1.0 + 0.4 * bloat + 0.05 * math.sin(tt * 4))
        glow.data.energy = 600.0 * (1.0 + 0.3 * math.sin(t * 20.0) * k01(t, 2.0, 3.0)) + 2500.0 * k01(t, 10.8, 11.1) * (1.0 - k01(t, 11.1, 12.5))
        glow.data.color = tuple(V((1.0, 0.96, 0.85)).lerp(V((1.0, 0.45, 0.1)), burn))
        sk = k01(t, 10.95, 12.0)
        shock.scale = V((1, 1, 1)) * (0.5 + 40.0 * ease(sk)) if 0.0 < sk < 1.0 else V((0, 0, 0))
        em_root.scale = (1, 1, 1) if t > 10.9 else (0, 0, 0)
        em_root.location = (0, 0, max(0.0, t - 10.9) * 1.6 - 3.0)
        for ob, attrs in ((root, ("location", "rotation_euler")), (torso, ("scale",)), (head, ("location", "rotation_euler")), (ring, ("scale",)),
                          (maw, ("scale",)), (aura, ("scale",)), (shock, ("scale",)), (em_root, ("scale", "location"))):
            for a_ in attrs:
                ob.keyframe_insert(a_, frame=f)
        glow.data.keyframe_insert("energy", frame=f)
        glow.data.keyframe_insert("color", frame=f)
        heat = ease(k01(tt, 11.0, 11.4))                                 # The heroes shield their faces from the heat
        for rig, x, y in ((arch, -1.3, -5.6), (war, 1.2, -5.9)):
            M.place(rig, x, y, math.pi / 2)
            M.pose(rig, 1.0, 1.0, 0.08 * heat, None, 0.0)
            rig["sh_n"].rotation_euler.y = -1.3 * heat - 0.3
            rig["el_n"].rotation_euler.y = -1.8 * heat - 0.2
            rig["head"].rotation_euler.y = -0.35 + 0.25 * heat
            key_rig(rig, f)
    finish_interp()
    sp = V((0, 5, 4.6))
    shot("U1", 0.0, 2.0, lambda u, t: (V((0.5, -12, 2.2)).lerp(V((0.3, -11, 2.6)), ease(u)), sp + V((0, 0, 2.5)), 28), frames,
         focus=lambda u, t, p: (p - (sp + V((0, 0, 2.5)))).length, fstop=4.0)
    shot("U2", 2.0, 4.0, lambda u, t: ((sp + V((1.0, -3.0, 3.3))).lerp(sp + V((0.8, -2.6, 3.2)), ease(u)), sp + V((0, 0, 3.15)), 45), frames,
         focus=lambda u, t, p: (p - (sp + V((0, 0, 3.15)))).length, fstop=2.0)
    shot("U3", 4.0, 5.5, lambda u, t: (sp + V((1.6, -3.0, 2.2)), sp + V((0, 0, 2.1)), 38), frames, shake=0.01)
    shot("U4", 5.5, 7.0, lambda u, t: ((sp + V((-4.5, -3.5, 3.0))).lerp(sp + V((-5.0, -2.5, 3.4)), ease(u)), sp + V((0, 0.5, 2.4)), 30), frames)
    shot("U5", 7.0, 8.6, lambda u, t: (sp + V((0.9, -2.6, 3.8)), sp + V((0, 0, 3.7)), 40), frames,
         focus=lambda u, t, p: (p - (sp + V((0, 0, 3.7)))).length, fstop=2.0)
    shot("U6", 8.6, 10.8, lambda u, t: ((sp + V((0.4, -6.5, 1.8))).lerp(sp + V((0.2, -5.0, 2.0)), ease(u)), sp + V((0, 0, 2.2)), 32), frames, shake=0.006)
    shot("U7", 10.8, SUN_LEN, lambda u, t: (V((0.9, -9.5, 0.6)).lerp(V((0.4, -11.5, 1.1)), ease(u)), sp + V((0, 0, 2.6)), 22), frames, shake=0.03)
    compositor(frames, SUN_LEN, [(2.0, 2.083, "inv", -40), (4.0, 4.083, "", -40), (5.8, 5.925, "inv", -35), (7.0, 7.083, "", -25), (8.8, 8.883, "inv", -10), (9.6, 9.683, "", 0), (10.8, 10.967), (11.0, 11.083, "inv")], grade=((1.0, 0.97, 0.94), (1.08, 1.0, 0.9)))
    render(out_dir, "tf_the_sun", SUN_LEN, preview, (2.03, 5.85, 3.6, 4.8, 6.0, 6.6, 7.6, 8.2, 9.4, 10.3, 10.9, 11.4, 12.2, 13.0, 13.7, 14.2))



# ============================================================
# FILM: tf_enlightened_one  (11.5 s)  THE ENLIGHTENED ONE -> ASCENDED
# ============================================================
ENL_LEN = 11.5


def film_enlightened(glb_dir, out_dir, preview):
    setup_scene((0.2, 0.2, 0.35), 0.0)
    sky_dome((0.08, 0.09, 0.24), (0.85, 0.50, 0.26), (0.85, 0.70, 0.40), (1.0, 0.86, 0.55))   # Indigo dusk -> gold (he ascends)
    rng = random.Random(62)
    frames = int(ENL_LEN * FPS)
    marble = M.mat_cel("marble", (0.74, 0.74, 0.80), rim=0.5, freeze=False)
    gold_t = M.mat_cel("gold_trim", (0.95, 0.74, 0.28), rim=0.6, freeze=False)
    cloudm = mat_burn("clouds", (0.42, 0.42, 0.60), (1.0, 0.86, 0.66), 0.0, 0.4)
    # The Sky Reliquary: a floating marble floor, broken columns, the relics he threw
    M.cyl("floor", 9.0, 0.8, (0, 0, -0.4), marble, line=0.02, seg=40)
    M.cyl("floor_rim", 9.15, 0.25, (0, 0, -0.05), gold_t, line=0.01, seg=40)
    for k in range(10):
        a = k * math.tau / 10
        h = rng.uniform(2.0, 6.5)
        M.cyl("column", 0.45, h, (math.cos(a) * 7.6, math.sin(a) * 7.6, h / 2), marble, line=0.015, seg=14)
        M.cyl("capital", 0.62, 0.3, (math.cos(a) * 7.6, math.sin(a) * 7.6, h + 0.15), gold_t, line=0.01, seg=14)
    for i in range(60):
        a = rng.uniform(0, math.tau)
        r = rng.uniform(14, 70)
        ell("cloud", rng.uniform(4, 9), (1, 1, 0.35), (math.cos(a) * r, math.sin(a) * r, rng.uniform(-10, -4)), cloudm, seg=10, rings=6)
    relic_ms = [M.mat_cel("relic_brass", (0.85, 0.60, 0.25), freeze=False), M.mat_cel("relic_stone", (0.75, 0.72, 0.66), freeze=False),
                mat_burn("relic_gold", (1.0, 0.82, 0.35), (1.0, 0.9, 0.5), 0.1, 0.8)]
    relics = []
    for i in range(26):                                                  # Vases, bells, tablets, candelabras, statue heads
        kind = i % 4
        m = relic_ms[i % 3]
        root = M.empty("relic", (0, 0, 0))
        if kind == 0:
            M.cyl("vase", 0.22, 0.6, (0, 0, 0), m, line=0.008, parent=root, seg=12)
        elif kind == 1:
            bm = bmesh.new()
            bmesh.ops.create_cone(bm, cap_ends=True, segments=12, radius1=0.3, radius2=0.08, depth=0.5)
            M.obj_from_bm("bell", bm, m, line=0.008, parent=root)
        elif kind == 2:
            M.box("tablet", (0.5, 0.1, 0.7), (0, 0, 0), m, line=0.008, parent=root)
        else:
            M.sphere("statue_head", 0.3, (0, 0, 0), m, seg=12, rings=8, line=0.008, parent=root)
        a = rng.uniform(0, math.tau)
        r = rng.uniform(2.0, 6.5)
        relics.append({"root": root, "ground": V((math.cos(a) * r, math.sin(a) * r, 0.25)), "ang": a, "r": rng.uniform(2.2, 4.5),
                       "h": rng.uniform(1.0, 6.0), "spd": rng.uniform(0.6, 1.4) * (1 if i % 2 else -1), "lift": rng.uniform(3.6, 5.2),
                       "tilt": V((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1)))})
    ENL = {"leg": ((0.20, 0.17, 0.30), {"freeze": False}), "arm": ((0.20, 0.17, 0.30), {"freeze": False}),
           "chest": ((0.97, 0.77, 0.24), {"freeze": False, "rim": 0.7}), "belt": ((0.68, 0.48, 0.12), {"freeze": False}),
           "foot": ((0.97, 0.77, 0.24), {"freeze": False}), "hand": ((0.74, 0.46, 0.20), {"freeze": False}),
           "head_col": ((0.96, 0.93, 0.84), {"freeze": False, "rim": 0.8}),
           "eye_gold": ((1.0, 0.85, 0.35), {"freeze": False, "glow_prop": "core"})}
    enl = M.load_rig(os.path.join(glb_dir, "enlightened.glb"), ENL, "E_")
    halo_m = mat_burn("halo", (1.0, 0.86, 0.35), (1.0, 0.97, 0.75), 1.5, 4.0)
    halo = M.empty("halo_root", (-0.25, 0, 0.1), enl["head"])
    halo.rotation_euler = (0, math.pi / 2, 0)
    bpy.ops.mesh.primitive_torus_add(major_radius=0.48, minor_radius=0.04, major_segments=40, minor_segments=8)
    h1 = bpy.context.object
    h1.data.materials.append(halo_m)
    h1.parent = halo
    big = M.empty("big_halo", (-0.6, 0, 1.2), enl["hips"])           # The second, giant halo (ASCENDED)
    big.rotation_euler = (0, math.pi / 2, 0)
    bpy.ops.mesh.primitive_torus_add(major_radius=2.6, minor_radius=0.07, major_segments=64, minor_segments=8)
    h2 = bpy.context.object
    h2.data.materials.append(halo_m)
    h2.parent = big
    for k in range(16):
        a = k * math.tau / 16
        sp = M.box("ray", (0.05, 0.6, 0.05), (math.cos(a) * 3.0, math.sin(a) * 3.0, 0), halo_m, line=0, parent=big)
        sp.rotation_euler = (0, 0, a + math.pi / 2)
    big.scale = (0, 0, 0)
    beam = M.cyl("sky_beam", 1.0, 60.0, (0, 0, 30.0), M.mat_emit("beam", (1.0, 0.96, 0.8), 3.0, alpha=0.4), line=0, seg=24)
    beam.scale = (0, 0, 1)
    lasers = []
    lm = M.mat_emit("laser", (1.0, 0.92, 0.55), 18.0)
    for k in range(4):
        l = M.box("laser", (40.0, 0.08, 0.08), (0, 0, 0), lm, line=0)
        l.scale = (0, 1, 1)
        lasers.append(l)
    glow = bpy.data.objects.new("enl_glow", bpy.data.lights.new("enl_glow", "POINT"))
    M.SC.collection.objects.link(glow)
    glow.parent = enl["hips"]
    glow.location = (0.8, 0, 1.0)
    glow.data.color = (1.0, 0.9, 0.6)
    glow["shadow"] = True
    key = bpy.data.objects.new("key", bpy.data.lights.new("key", "SUN"))
    M.SC.collection.objects.link(key)
    key.data.energy = 1.8
    key.data.color = (0.75, 0.78, 1.0)
    key.rotation_euler = (V((0, 0, 0)) - V((-5, 6, 9))).to_track_quat("-Z", "Y").to_euler()
    for f in range(1, frames + 1):
        t = (f - 1) / FPS
        tt = twos(t)
        asc = ease(k01(t, 3.5, 8.2))
        M.SC["burn"] = asc
        M.SC["core"] = 0.6 + 2.0 * ease(k01(t, 2.0, 3.0)) + 2.5 * asc
        M.SC.keyframe_insert('["burn"]', frame=f)
        M.SC.keyframe_insert('["core"]', frame=f)
        # Down on one knee, breathing hard -> rises, arms spread -> floats high, ASCENDED
        rise = ease(k01(tt, 3.6, 6.4))
        M.place(enl, 0, 0, -math.pi / 2)
        enl["root"].location.z = 3.2 * rise + 0.12 * math.sin(tt * 2.0) * rise
        if rise <= 0.0:
            M.pose(enl, 0.0, ease(k01(tt, 2.0, 2.8)), 0.3 * (1.0 - k01(tt, 2.0, 2.8)) + 0.04 * math.sin(tt * 9.0))
        else:
            M.pose(enl, rise, 1.0, -0.08 * rise)
            for tag, sgn in (("n", 1), ("f", -1)):                       # Arms spread wide
                enl["sh_" + tag].rotation_euler = (sgn * 1.25 * rise, -0.3 * rise, 0)
                enl["el_" + tag].rotation_euler.y = -0.2
            enl["hip_n"].rotation_euler.y = 0.15 * rise
            enl["knee_n"].rotation_euler.y = 0.35 * rise
            enl["knee_f"].rotation_euler.y = 0.15 * rise
        enl["head"].rotation_euler.y = enl["head"].rotation_euler.y - 0.35 * ease(k01(tt, 6.0, 7.0))   # Looks up into the light
        key_rig(enl, f)
        halo.scale = V((1, 1, 1)) * (1.0 + 0.35 * ease(k01(t, 2.2, 3.0)) + 0.1 * math.sin(t * 6) * asc)
        halo.keyframe_insert("scale", frame=f)
        b = ease(k01(t, 6.0, 7.2))
        big.scale = V((1, 1, 1)) * b
        big.rotation_euler = (t * 0.3, math.pi / 2, 0)
        big.keyframe_insert("scale", frame=f)
        big.keyframe_insert("rotation_euler", frame=f)
        bw = ease(k01(t, 5.8, 6.3)) * (1.0 - k01(t, 7.2, 7.95))
        beam.scale = (bw * 1.6, bw * 1.6, 1)
        beam.keyframe_insert("scale", frame=f)
        glow.data.energy = 80.0 + 600.0 * asc + 2000.0 * k01(t, 8.0, 8.2) * (1.0 - k01(t, 8.2, 9.0))
        glow.data.keyframe_insert("energy", frame=f)
        center = V((0, 0, enl["root"].location.z + 1.3))
        for rl in relics:                                                # The hoard rises and orbits him
            lift = ease(k01(t, rl["lift"], rl["lift"] + 1.2))
            orb_a = rl["ang"] + (t - rl["lift"]) * rl["spd"] * lift
            orbit = center + V((math.cos(orb_a) * rl["r"], math.sin(orb_a) * rl["r"], rl["h"] - 2.5))
            rl["root"].location = rl["ground"].lerp(orbit, lift)
            rl["root"].rotation_euler = tuple(rl["tilt"] * (0.6 + t * 1.5 * lift))
            rl["root"].keyframe_insert("location", frame=f)
            rl["root"].keyframe_insert("rotation_euler", frame=f)
        for k, l in enumerate(lasers):                                   # LASERS sweep across the floor
            on = 8.6 + k * 0.35 <= t < 10.6 + k * 0.2
            ang = (k * 0.8 + (t - 8.6) * (0.9 if k % 2 else -0.7))
            l.location = (0, 0, 0.6 if k % 2 == 0 else 2.0)
            l.rotation_euler = (0, 0, ang)
            l.scale = (1 if on else 0, 1, 1)
            l.keyframe_insert("location", frame=f)
            l.keyframe_insert("rotation_euler", frame=f)
            l.keyframe_insert("scale", frame=f)
    finish_interp()
    hp = lambda t: V((0, 0, 3.2 * ease(k01(twos(t), 3.6, 6.4))))
    shot("N1", 0.0, 2.0, lambda u, t: (V((5.5, -6.5, 0.5)).lerp(V((5.0, -5.8, 0.7)), ease(u)), V((0, 0, 0.9)), 28), frames,
         focus=lambda u, t, p: (p - V((0, 0, 0.9))).length, fstop=2.8)
    shot("N2", 2.0, 3.6, lambda u, t: (V((0, -1.7, 1.4)).lerp(V((0, -1.45, 1.42)), ease(u)), V((0.05, 0, 1.45)), 50), frames,
         focus=lambda u, t, p: (p - V((0, 0, 1.45))).length, fstop=1.8, shake=0.003)
    shot("N3", 3.6, 6.0, lambda u, t: (V((3.2, -5.0, 0.8)).lerp(V((3.4, -5.6, 4.0)), ease(u)), hp(t) + V((0, 0, 1.3)), 30), frames)
    shot("N4", 6.0, 8.0, lambda u, t: (V((-1.5, -6.0, 1.0)).lerp(V((-1.0, -5.0, 1.6)), ease(u)), hp(t) + V((0, 0, 1.9)), 28), frames, shake=0.004)
    shot("N5", 8.0, ENL_LEN, lambda u, t: (V((0.6, -12.0, 0.6)).lerp(V((0.4, -10.0, 1.0)), ease(u)), V((0, 0, 4.2)), 22), frames, shake=0.006)
    compositor(frames, ENL_LEN, [(2.2, 2.283, "inv", -10), (3.6, 3.683, "", -10), (5.8, 5.883, "inv", -30), (6.0, 6.125, "", -30), (7.96, 8.127, "", -30), (8.6, 8.683, "inv", -35), (9.4, 9.483, "inv", -35)], grade=((1.0, 0.98, 0.95), (1.05, 1.0, 0.92)))
    render(out_dir, "tf_enlightened_one", ENL_LEN, preview, (1.0, 2.5, 3.2, 4.2, 5.0, 5.8, 6.6, 7.4, 8.05, 8.6, 9.2, 9.8, 10.3, 10.8, 11.1, 11.4))


# ============================================================
# FILM: tf_blasphemy_caeser  (13 s)  THE SERPENT GROWS ARMS... AND A FACE - and pulls out the BLASPHEMY BLADE
# ============================================================
CAESER_LEN = 13.0


def _seg(ob, a, b):
    """Place a unit-length (along Z) object between a and b."""
    d = b - a
    ob.location = (a + b) / 2
    ob.rotation_euler = d.to_track_quat("Z", "Y").to_euler()
    ob.scale = (1, 1, max(d.length, 0.01))


def film_caeser(glb_dir, out_dir, preview):
    setup_scene((0.3, 0.05, 0.03), 0.0)
    sky_dome((0.12, 0.02, 0.02), (0.55, 0.10, 0.04), (0.10, 0.01, 0.01), (0.75, 0.16, 0.04))
    rng = random.Random(12)
    frames = int(CAESER_LEN * FPS)
    basalt = M.mat_cel("basalt", (0.20, 0.16, 0.16), rim=0.4, freeze=False)
    stone = M.mat_cel("temple_stone", (0.42, 0.34, 0.30), rim=0.4, freeze=False)
    lava = M.mat_emit("lava", (1.0, 0.36, 0.06), 6.0)
    scale_m = mat_burn("serpent_scale", (0.46, 0.46, 0.48), (0.36, 0.30, 0.30), 0.0, 0.2)
    belly_m = M.mat_cel("serpent_belly", (0.62, 0.58, 0.52), freeze=False)
    magma = mat_burn("magma_glow", (1.0, 0.40, 0.06), (1.0, 0.55, 0.12), 3.0, 9.0)
    eye_m = M.mat_emit("serpent_eye", (1.0, 0.55, 0.08), 12.0)
    flesh = M.mat_cel("flesh", (0.72, 0.30, 0.30), rim=0.6, freeze=False)
    steel = M.mat_cel("blade_steel", (0.70, 0.70, 0.74), rim=0.8, freeze=False)
    skin = M.mat_cel("face_skin", (0.80, 0.74, 0.66), freeze=False)
    # ---------- the volcanic temple ----------
    M.box("ground", (60, 60, 0.4), (0, 4, -0.2), basalt, line=0)
    for i in range(9):                                                   # Lava channels across the floor
        M.box("lava_ch", (rng.uniform(4, 12), rng.uniform(0.3, 0.8), 0.05), (rng.uniform(-14, 14), rng.uniform(-2, 16), 0.02), lava, line=0).rotation_euler.z = rng.uniform(-1, 1)
    for k in range(8):                                                   # Broken columns around the arena
        a = math.pi * (0.1 + 0.8 * k / 7)
        x, y = math.cos(a) * 12, 6 + math.sin(a) * 9
        h = rng.uniform(3, 9)
        M.cyl("column", 0.7, h, (x, y, h / 2), stone, line=0.015, seg=12)
    for k in range(3):                                                   # Lava falls far behind
        M.box("lavafall", (3.0, 0.2, 18.0), (-12 + k * 12, 24, 9), lava, line=0)
    # ---------- THE SERPENT ----------
    coil = []
    n = 34
    for i in range(n):
        s_ = i / (n - 1)
        ang = s_ * 3.2 * math.tau
        rad = 4.2 - 2.4 * s_
        r = 0.35 + 0.6 * s_
        c = V((math.cos(ang) * rad, 6 + math.sin(ang) * rad * 0.8, r + 0.15 * s_))
        ell("coil", r, (1, 1, 0.85), c, scale_m, line=0.015, seg=14, rings=8)
        if i % 2 == 0:                                                   # Magma glowing between the scales
            ell("coil_magma", r * 0.92, (1.04, 1.04, 0.6), c + V((0, 0, -0.08)), magma, seg=10, rings=6)
    base = V((0.6, 6.0, 1.0))                                            # The neck rises out of the coils
    neck = [ell("neck", 0.9 - 0.03 * k, (1, 1, 1), base, scale_m, line=0.015, seg=14, rings=8) for k in range(11)]
    neck_magma = [ell("neck_magma", 0.85 - 0.03 * k, (1.03, 1.03, 0.5), base, magma, seg=10, rings=6) for k in range(0, 11, 2)]
    head = M.empty("head", base)
    ell("skull", 0.8, (1.6, 0.85, 0.7), (0, -0.5, 0), scale_m, head, line=0.015)
    jaw = M.empty("jaw", (0, -0.2, -0.25), head)
    ell("jaw_bone", 0.7, (1.4, 0.75, 0.35), (0, -0.4, -0.1), belly_m, jaw, line=0.012)
    ell("mouth_glow", 0.5, (1.2, 0.6, 0.3), (0, -0.45, 0.1), magma, jaw)
    for sx in (-1, 1):
        ell("eye", 0.12, (1, 1, 0.6), (sx * 0.42, -1.1, 0.25), eye_m, head)
    for k in range(5):                                                   # Bone ridge
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, segments=6, radius1=0.12, radius2=0.0, depth=0.45)
        M.obj_from_bm("ridge", bm, belly_m, parent=head).location = (0, -0.1 + k * 0.3, 0.55)
    # THE FACE in the neck (with its burning laurel)
    face = M.empty("face", (0, 0, 0))
    ell("face_head", 0.42, (1, 0.9, 1.1), (0, 0, 0), skin, face, line=0.012)
    for sx in (-1, 1):
        ell("face_eye", 0.06, (1, 1, 0.6), (sx * 0.15, -0.38, 0.08), eye_m, face)
    M.box("face_mouth", (0.18, 0.03, 0.03), (0, -0.4, -0.15), M.mat_emit("face_mouth_m", (0.1, 0.0, 0.0), 1.0), line=0, parent=face)
    laurel = []
    for k in range(12):                                                  # Laurel leaves of fire
        a = k * math.tau / 12
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, segments=5, radius1=0.07, radius2=0.0, depth=0.35)
        lf = M.obj_from_bm("laurel", bm, M.mat_emit("laurel_fire", (1.0, 0.5, 0.08), 10.0), parent=face)
        lf.location = (math.cos(a) * 0.4, math.sin(a) * 0.35, 0.28)
        lf.rotation_euler = (math.sin(a) * 0.7, -math.cos(a) * 0.7, 0)
        laurel.append(lf)
    # THE ARMS (bone-grey, from the sides of the neck): shoulder -> elbow -> hand
    arms = []
    for sx in (-1, 1):
        up = M.cyl("arm_up", 0.22, 1.0, (0, 0, 0), scale_m, line=0.012, seg=10)
        lo = M.cyl("arm_lo", 0.18, 1.0, (0, 0, 0), scale_m, line=0.012, seg=10)
        hand = M.empty("hand", (0, 0, 0))
        ell("palm", 0.26, (1, 0.7, 1), (0, 0, 0), scale_m, hand, line=0.012)
        for k in range(4):
            fg = M.cyl("finger", 0.05, 0.4, (0.1 * (k - 1.5), -0.25, -0.1), belly_m, line=0.006, parent=hand, seg=6)
            fg.rotation_euler = (1.2, 0, 0)
        for o in (up, lo, hand):
            o.scale = (0, 0, 0)
        arms.append({"sx": sx, "up": up, "lo": lo, "hand": hand})
    # THE BLASPHEMY BLADE: a giant sword grown over with flesh
    blade = M.empty("blade", (0, 0, 0))
    M.box("blade_steel", (0.12, 0.5, 4.6), (0, 0, 2.6), steel, line=0.014, parent=blade)
    M.box("blade_guard", (0.3, 1.2, 0.2), (0, 0, 0.2), flesh, line=0.012, parent=blade)
    M.cyl("blade_grip", 0.09, 0.8, (0, 0, -0.3), flesh, line=0.008, parent=blade)
    for k in range(18):                                                  # The flesh growing over the blade
        ell("blade_flesh", rng.uniform(0.12, 0.28), (0.8, 1, 1.3), (rng.uniform(-0.08, 0.08), rng.uniform(-0.25, 0.25), rng.uniform(0.4, 4.6)), flesh, blade, line=0.008, seg=10, rings=6)
    blade.scale = (0, 0, 0)
    geysers = []
    for k in range(6):
        g = M.cyl("geyser", 0.5, 1.0, (rng.uniform(-8, 8), rng.uniform(1, 12), 0), lava, line=0, seg=10)
        g.scale = (0, 0, 0)
        geysers.append(g)
    embers = M.merged_boxes("embers", [((rng.uniform(-16, 16), rng.uniform(-6, 20), rng.uniform(0, 14)), (0.04, 0.04, 0.04)) for _ in range(350)],
                            M.mat_emit("ember", (1.0, 0.5, 0.1), 10.0))
    em_root = M.empty("embers_root")
    embers.parent = em_root
    glow = bpy.data.objects.new("magma_l", bpy.data.lights.new("magma_l", "POINT"))
    M.SC.collection.objects.link(glow)
    glow.location = (0, 3.5, 3.0)
    glow.data.color = (1.0, 0.45, 0.12)
    glow["shadow"] = True
    key = bpy.data.objects.new("key", bpy.data.lights.new("key", "SUN"))
    M.SC.collection.objects.link(key)
    key.data.energy = 1.4
    key.data.color = (1.0, 0.55, 0.4)
    key.rotation_euler = (V((0, 0, 0)) - V((6, 12, 9))).to_track_quat("-Z", "Y").to_euler()
    war = M.load_rig(os.path.join(glb_dir, "warrior.glb"), HERO_WAR, "W_")

    def neck_points(top, sway):
        pts = []
        for k in range(11):
            u = k / 10
            mid = base.lerp(top, u) + V((sway * math.sin(u * math.pi) * 0.8, 0.8 * math.sin(u * math.pi), 0))
            pts.append(mid)
        return pts

    for f in range(1, frames + 1):
        t = (f - 1) / FPS
        tt = twos(t)
        burn = ease(k01(t, 2.0, 4.0))
        M.SC["burn"] = burn
        M.SC.keyframe_insert('["burn"]', frame=f)
        # The head: slumped on the floor (phase 1 is over) -> rises -> rears high with the blade
        slump = V((0.5, 2.8, 0.9))
        up = V((0.4, 4.6, 6.2))
        rear = V((0.0, 5.0, 7.6))
        if t < 3.0:
            top = slump + V((0, 0, 0.1 * math.sin(tt * 18) * k01(t, 1.0, 3.0)))
        elif t < 8.0:
            top = slump.lerp(up, ease(k01(tt, 3.0, 4.6)))
        else:
            top = up.lerp(rear, ease(k01(tt, 10.5, 11.4)))
        pts = neck_points(top, 0.4 * math.sin(tt * 1.3))
        for k, sp in enumerate(neck):
            sp.location = pts[k]
            pulse = 1.0 + 0.12 * math.sin(tt * 14 - k) * k01(t, 2.0, 4.0) * (1.0 - k01(t, 4.5, 5.0))
            sp.scale = (pulse, pulse, pulse)
            sp.keyframe_insert("location", frame=f)
            sp.keyframe_insert("scale", frame=f)
        for j, sp in enumerate(neck_magma):
            sp.location = pts[j * 2]
            sp.keyframe_insert("location", frame=f)
        head.location = top
        look = 0.6 if t < 3.0 else (0.0 if t < 8.0 else -0.35 * ease(k01(tt, 8.0, 8.6)) + 0.35 * ease(k01(tt, 10.5, 11.0)))
        head.rotation_euler = (look, 0, 0.05 * math.sin(tt * 1.7))
        jaw.rotation_euler = (0.9 * ease(k01(tt, 8.0, 8.5)) * (1.0 - ease(k01(tt, 10.3, 10.6))) + 0.2 * k01(tt, 11.0, 11.3), 0, 0)
        head.keyframe_insert("location", frame=f)
        head.keyframe_insert("rotation_euler", frame=f)
        jaw.keyframe_insert("rotation_euler", frame=f)
        # The face pushes out of the front of the neck, the laurel catches fire
        fp = pts[6] + V((0, -0.95, 0.1))
        fo = ease(k01(tt, 6.0, 7.4))
        face.location = pts[6] + (fp - pts[6]) * fo
        face.scale = V((1, 1, 1)) * (0.2 + 0.8 * fo)
        face.keyframe_insert("location", frame=f)
        face.keyframe_insert("scale", frame=f)
        for k, lf in enumerate(laurel):
            g = ease(k01(tt, 7.2 + k * 0.03, 7.6 + k * 0.03))
            lf.scale = (g, g, g * (1.0 + 0.25 * math.sin(tt * 11 + k)))
            lf.keyframe_insert("scale", frame=f)
        # The arms burst out of the neck; the near arm reaches into the throat and DRAWS THE BLADE
        grow = ease(k01(tt, 4.0, 5.2))
        for a in arms:
            sx = a["sx"]
            sh = pts[5] + V((sx * 0.85, 0, 0))
            if sx < 0:
                rest = sh + V((-1.6, -1.0, -0.8))
                mouth = top + V((0, -1.2, -0.2))
                pulled = top + V((-1.2, -2.6, -1.4))
                if tt < 8.4:
                    hp = rest
                elif tt < 9.0:
                    hp = rest.lerp(mouth, ease(k01(tt, 8.4, 9.0)))
                elif tt < 10.4:
                    hp = mouth.lerp(pulled, ease(k01(tt, 9.0, 10.4)))
                else:
                    hp = pulled.lerp(top + V((-1.6, -1.8, 1.2)), ease(k01(tt, 10.5, 11.2)))
            else:
                hp = sh + V((1.7, -0.9, -0.6 + 0.3 * math.sin(tt * 2)))
            hp = sh.lerp(hp, grow)
            el = (sh + hp) / 2 + V((sx * 0.6, 0.3, -0.4)) * grow
            _seg(a["up"], sh, el)
            _seg(a["lo"], el, hp)
            if grow <= 0.001:
                a["up"].scale = (0, 0, 0)
                a["lo"].scale = (0, 0, 0)
            a["hand"].location = hp
            a["hand"].scale = V((1, 1, 1)) * grow
            for o in (a["up"], a["lo"], a["hand"]):
                o.keyframe_insert("location", frame=f)
                o.keyframe_insert("rotation_euler", frame=f)
                o.keyframe_insert("scale", frame=f)
            if sx < 0:
                hand_pos = hp
        # The blade: hidden in the throat, then drawn out by the near hand (it trails back into the mouth)
        if tt >= 9.0:
            out_k = ease(k01(tt, 9.0, 10.4))
            blade.location = hand_pos
            tip_dir = (top + V((0, -0.6, 0)) - hand_pos)
            if tt >= 10.5:
                tip_dir = V((0.2, -0.3, 1.0))
            blade.rotation_euler = tip_dir.to_track_quat("Z", "Y").to_euler()
            blade.scale = (1, 1, 0.25 + 0.75 * out_k if tt < 10.5 else 1.0)
        else:
            blade.scale = (0, 0, 0)
        blade.keyframe_insert("location", frame=f)
        blade.keyframe_insert("rotation_euler", frame=f)
        blade.keyframe_insert("scale", frame=f)
        for k, g in enumerate(geysers):                                  # Phase 2: magma geysers
            h = ease(k01(t, 10.8 + k * 0.25, 11.2 + k * 0.25)) * (1.0 - k01(t, 12.3 + k * 0.1, 12.8 + k * 0.1))
            g.scale = (0.6 + 0.1 * h, 0.6 + 0.1 * h, 7.0 * h)
            g.location.z = 3.5 * h
            g.keyframe_insert("scale", frame=f)
            g.keyframe_insert("location", frame=f)
        glow.data.energy = 900.0 + 1800.0 * burn + 4000.0 * k01(t, 10.6, 10.8) * (1.0 - k01(t, 10.8, 11.8))
        glow.data.keyframe_insert("energy", frame=f)
        em_root.location = (0, 0, (t * 0.9) % 6.0 - 3.0)
        em_root.keyframe_insert("location", frame=f)
        # The Warrior in the foreground, sword-arm ready, stepping back when the blade comes out
        M.place(war, -1.2, -3.6 - 0.6 * ease(k01(tt, 10.5, 11.0)), math.pi / 2)
        M.pose(war, 1.0, 1.0, 0.05, None, 0.0)
        war["sh_n"].rotation_euler.y = -0.9
        war["el_n"].rotation_euler.y = -1.2
        war["head"].rotation_euler.y = -0.3
        key_rig(war, f)
    finish_interp()
    hd = lambda t: (V((0.5, 2.8, 0.9)) if t < 3.0 else (V((0.5, 2.8, 0.9)).lerp(V((0.4, 4.6, 6.2)), ease(k01(t, 3.0, 4.6)))))
    shot("Q1", 0.0, 2.0, lambda u, t: (V((-4.5, -6.5, 1.0)).lerp(V((-4.0, -6.0, 1.3)), ease(u)), V((0.5, 4.0, 1.4)), 26), frames)
    shot("Q2", 2.0, 4.0, lambda u, t: (V((4.5, -2.0, 1.6)).lerp(V((4.2, -1.6, 2.4)), ease(u)), hd(t) + V((0, 1.2, 0.8)), 30), frames, shake=0.008)
    shot("Q3", 4.0, 6.0, lambda u, t: (V((5.5, -2.5, 4.2)).lerp(V((5.0, -2.0, 4.8)), ease(u)), V((0.5, 5.0, 4.4)), 30), frames, shake=0.012)
    shot("Q4", 6.0, 8.0, lambda u, t: (V((0.9, 1.2, 4.4)).lerp(V((0.7, 1.7, 4.6)), ease(u)), V((0.5, 4.4, 4.5)), 40), frames,
         focus=lambda u, t, p: (p - V((0.5, 4.4, 4.5))).length, fstop=2.2)
    shot("Q5", 8.0, 10.5, lambda u, t: (V((-3.2, 0.8, 5.0)).lerp(V((-3.8, 0.4, 5.4)), ease(u)), V((-0.2, 4.0, 5.4)), 30), frames, shake=0.006)
    shot("Q6", 10.5, CAESER_LEN, lambda u, t: (V((-5.2, -4.6, 0.7)).lerp(V((-5.8, -5.4, 1.0)), ease(u)), V((0, 4.5, 5.2)), 22), frames, shake=0.02)
    compositor(frames, CAESER_LEN, [(3.0, 3.083, "inv"), (4.0, 4.125), (4.4, 4.483, "inv"), (6.0, 6.083), (7.2, 7.283, "inv"), (9.0, 9.083), (9.6, 9.683, "inv"), (10.5, 10.667), (10.8, 10.883, "inv")], grade=((1.0, 0.94, 0.94), (1.08, 0.98, 0.9)))
    render(out_dir, "tf_blasphemy_caeser", CAESER_LEN, preview, (1.0, 2.6, 3.4, 4.4, 5.2, 6.2, 6.9, 7.6, 8.4, 9.2, 9.9, 10.55, 11.0, 11.6, 12.2, 12.8))


# ============================================================
# FILM: tf_forge_father  (12 s)  HE MELTS HIMSELF INTO THE METAL -> THE METALLIC ABOMINATION
# ============================================================
FORGE_LEN = 12.0


def mat_chrome(name):
    """Liquid metal: cel shading with a bright moving highlight band (looks wet / chrome)."""
    m = M.mat_cel(name, (0.62, 0.64, 0.70), rim=1.0, freeze=False, shadow_tint=(0.30, 0.30, 0.40))
    return m


def film_forge(glb_dir, out_dir, preview):
    setup_scene((0.05, 0.03, 0.03), 0.0)
    sky_dome((0.03, 0.02, 0.02), (0.30, 0.08, 0.03), (0.04, 0.02, 0.02), (0.45, 0.12, 0.04))
    rng = random.Random(77)
    frames = int(FORGE_LEN * FPS)
    iron = M.mat_cel("forge_iron", (0.24, 0.22, 0.22), rim=0.5, freeze=False)
    coal = mat_burn("coal_armor", (0.14, 0.12, 0.12), (0.45, 0.16, 0.06), 0.0, 0.6)
    molten = mat_burn("molten", (1.0, 0.42, 0.06), (1.0, 0.55, 0.12), 1.5, 3.5)
    lava = M.mat_emit("forge_lava", (1.0, 0.38, 0.06), 6.0)
    chrome = mat_chrome("chrome")
    # ---------- the Heart of the Forge ----------
    M.box("floor", (50, 50, 0.4), (0, 4, -0.2), iron, line=0)
    for i in range(7):
        M.box("channel", (rng.uniform(5, 14), 0.5, 0.05), (rng.uniform(-10, 10), rng.uniform(-2, 14), 0.02), lava, line=0).rotation_euler.z = rng.uniform(-0.6, 0.6)
    junk = []                                                            # Anvils, chains, scrap: pulled into him later
    for i in range(16):
        a = rng.uniform(0, math.tau)
        r = rng.uniform(3.5, 9)
        root = M.empty("junk", (math.cos(a) * r, 5 + math.sin(a) * r * 0.7, 0.3))
        if i % 3 == 0:
            M.box("anvil", (0.9, 0.5, 0.5), (0, 0, 0.25), iron, line=0.012, parent=root)
            M.box("anvil_top", (1.3, 0.55, 0.2), (0, 0, 0.6), iron, line=0.012, parent=root)
        elif i % 3 == 1:
            for k in range(5):
                M.cyl("chain", 0.12, 0.05, (k * 0.22, 0, 0.1), iron, line=0, parent=root, seg=8).rotation_euler = (math.pi / 2 * (k % 2), 0, 0)
        else:
            M.box("scrap", (rng.uniform(0.4, 1.0), rng.uniform(0.2, 0.6), rng.uniform(0.1, 0.4)), (0, 0, 0.15), iron, line=0.01, parent=root)
        junk.append({"root": root, "start": V(root.location), "t0": rng.uniform(6.4, 8.0), "spin": V((rng.uniform(-4, 4), rng.uniform(-4, 4), rng.uniform(-4, 4)))})
    for k in range(6):                                                   # Hanging chains + furnaces in the dark
        x = -12 + k * 5
        M.cyl("hang", 0.06, 10, (x, 16, 9), iron, line=0, seg=6)
        M.box("furnace", (3.0, 2.0, 4.0), (x, 18, 2.0), iron, line=0.02)
        M.box("furnace_mouth", (1.6, 0.1, 1.4), (x, 16.95, 1.4), lava, line=0)
    # ---------- THE FORGE FATHER ----------
    pos = V((0, 5, 0))
    father = M.empty("father", pos)
    body = M.empty("father_body", (0, 0, 0), father)
    torso = ell("torso", 1.4, (1.0, 1.25, 1.2), (0, 0, 3.2), coal, body, line=0.02, seg=16, rings=10)
    ell("belly", 1.2, (1.0, 1.15, 0.9), (0, 0, 2.0), coal, body, line=0.02, seg=16, rings=10)
    headb = M.box("furnace_head", (1.1, 1.1, 1.0), (0, 0, 4.9), coal, line=0.02, parent=body)
    M.box("grille", (0.05, 0.8, 0.6), (-0.56, 0, 4.9), molten, line=0, parent=body)   # The furnace face (looks at -X... turned below)
    for sx in (-1, 1):
        ch = M.cyl("chimney", 0.25, 1.6, (0.9, sx * 0.6, 5.4), coal, line=0.012, parent=body, seg=10)
    plates = []
    for k in range(14):                                                  # Coal-armour plates (they melt and slide off)
        a = rng.uniform(0, math.tau)
        z = rng.uniform(1.6, 4.4)
        pl = M.box("plate", (0.18, rng.uniform(0.6, 1.0), rng.uniform(0.5, 0.9)), (math.cos(a) * 1.45, math.sin(a) * 1.7, z), coal, line=0.012, parent=body)
        pl.rotation_euler = (0, 0, a)
        plates.append([pl, V(pl.location), rng.uniform(3.6, 5.6)])
    cracks = []
    for k in range(30):
        a = rng.uniform(0, math.tau)
        z = rng.uniform(1.4, 4.6)
        c = M.box("mcrack", (0.03, rng.uniform(0.3, 0.8), 0.05), (math.cos(a) * 1.42, math.sin(a) * 1.72, z), molten, line=0, parent=body)
        c.rotation_euler = (rng.uniform(-1, 1), 0, a)
        c.scale = (0, 0, 0)
        cracks.append([c, rng.uniform(1.5, 4.0)])
    arms = []
    for sx in (-1, 1):
        a_ = M.empty("arm", (0, sx * 1.9, 3.8), body)
        ell("shoulder", 0.75, (1, 1, 1), (0, 0, 0), coal, a_, line=0.015)
        ell("upper", 0.5, (1, 1, 2.0), (0, 0, -1.1), coal, a_, line=0.015)
        ell("fist", 0.6, (1, 1, 1), (0, 0, -2.3), coal, a_, line=0.015)
        arms.append(a_)
    hammer = M.empty("hammer", (0, -1.9, 1.4), body)
    M.cyl("handle", 0.12, 3.2, (0, 0, 0), iron, line=0.01, parent=hammer, seg=10)
    M.box("hammer_head", (1.6, 0.9, 0.9), (0, 0, -1.6), iron, line=0.015, parent=hammer)
    hammer.rotation_euler = (0, 0.9, 0)
    for leg_x in (-0.7, 0.7):
        ell("leg", 0.6, (1, 1, 1.5), (0, leg_x, 0.8), coal, body, line=0.015)
    father.rotation_euler.z = -math.pi / 2                              # Facing the camera side (-Y)
    # ---------- the pool + THE METALLIC ABOMINATION ----------
    pool = ell("melt_pool", 1.0, (1, 1, 0.05), (pos.x, pos.y, 0.05), molten, seg=24, rings=8)
    pool.scale = (0, 0, 0)
    abo = M.empty("abomination", pos)
    blob = ell("abo_body", 1.5, (1, 1, 1.4), (0, 0, 2.6), chrome, abo, line=0.02, seg=20, rings=12)
    ell("abo_core", 0.45, (1, 1, 1), (-1.3, 0, 3.4), molten, abo)                     # A molten heart showing through
    ell("abo_head", 0.8, (1.2, 1, 0.9), (0, 0, 4.6), chrome, abo, line=0.018)
    for sx in (-0.3, 0.3):
        ell("abo_eye", 0.12, (0.6, 1, 0.6), (-0.75, sx, 4.7), molten, abo)
    tendrils = []
    for k in range(7):
        a = k * math.tau / 7
        segs = []
        for j in range(8):
            segs.append(ell("tendril", 0.32 - 0.03 * j, (1, 1, 1), (0, 0, 0), chrome, abo, line=0.01, seg=10, rings=6))
        tendrils.append([segs, a])
    spikes = []
    for k in range(12):
        a = rng.uniform(0, math.tau)
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, segments=6, radius1=0.15, radius2=0.0, depth=1.0)
        sp = M.obj_from_bm("abo_spike", bm, chrome, parent=abo)
        sp.location = (math.cos(a) * 1.4, math.sin(a) * 1.4, rng.uniform(1.8, 4.0))
        sp.rotation_euler = (math.sin(a) * 1.2, -math.cos(a) * 1.2, 0)
        spikes.append(sp)
    abo.scale = (0, 0, 0)
    glow = bpy.data.objects.new("forge_l", bpy.data.lights.new("forge_l", "POINT"))
    M.SC.collection.objects.link(glow)
    glow.location = (0, 2.5, 3.0)
    glow.data.color = (1.0, 0.45, 0.12)
    glow["shadow"] = True
    rim = bpy.data.objects.new("rim", bpy.data.lights.new("rim", "SUN"))
    M.SC.collection.objects.link(rim)
    rim.data.energy = 1.6
    rim.data.color = (0.65, 0.72, 1.0)
    rim.rotation_euler = (V((0, 0, 0)) - V((-4, 14, 6))).to_track_quat("-Z", "Y").to_euler()
    for f in range(1, frames + 1):
        t = (f - 1) / FPS
        tt = twos(t)
        burn = ease(k01(t, 1.5, 5.0))
        M.SC["burn"] = burn
        M.SC.keyframe_insert('["burn"]', frame=f)
        melt = ease(k01(tt, 4.8, 7.0))                                    # He pours down into the pool
        father.location = (0, 5, -4.8 * melt)
        father.scale = (1.0 + 0.3 * melt, 1.0 + 0.3 * melt, 1.0 - 0.5 * melt)
        body.rotation_euler = (0, 0.35 * ease(k01(tt, 0.0, 0.8)) - 0.1 * math.sin(tt * 3) * k01(t, 2.0, 4.8), 0)   # Kneeling, shuddering
        hammer.rotation_euler = (0, 0.9 + 0.6 * ease(k01(tt, 0.0, 0.6)), 0)
        for ob, attrs in ((father, ("location", "scale")), (body, ("rotation_euler",)), (hammer, ("rotation_euler",))):
            for a_ in attrs:
                ob.keyframe_insert(a_, frame=f)
        for c, at in cracks:
            g = ease(k01(t, at, at + 0.5))
            c.scale = (g, g * (1.0 + 0.5 * burn), g)
            c.keyframe_insert("scale", frame=f)
        for pl, base_p, at in plates:                                    # The armour slides off, molten
            sl = ease(k01(tt, at, at + 1.4))
            pl.location = base_p + V((0, 0, -2.4 * sl))
            pl.scale = (1.0, 1.0 - 0.3 * sl, 1.0 + 1.4 * sl)
            pl.keyframe_insert("location", frame=f)
            pl.keyframe_insert("scale", frame=f)
        pg = ease(k01(t, 5.0, 7.2)) * (1.0 - 0.6 * ease(k01(t, 8.4, 9.6)))
        pool.scale = (3.5 * pg, 3.5 * pg, 1.0)
        pool.keyframe_insert("scale", frame=f)
        for j in junk:                                                   # Everything metal is dragged into the pool
            k = ease(k01(t, j["t0"], j["t0"] + 1.4))
            p = j["start"].lerp(V((pos.x, pos.y, 0.4)), k) + V((0, 0, 1.5 * math.sin(k * math.pi)))
            j["root"].location = p
            j["root"].rotation_euler = tuple(j["spin"] * k)
            j["root"].scale = V((1, 1, 1)) * (1.0 - k * 0.9)
            for a_ in ("location", "rotation_euler", "scale"):
                j["root"].keyframe_insert(a_, frame=f)
        rise = ease(k01(tt, 8.4, 10.4))                                  # THE METALLIC ABOMINATION rises
        abo.location = (0, 5, -4.0 + 4.0 * rise)
        abo.scale = V((1, 1, 1)) * rise * 1.4 * (1.0 + 0.04 * math.sin(tt * 7))
        abo.rotation_euler = (0, 0, -math.pi / 2 + 0.15 * math.sin(tt * 1.3))
        for a_ in ("location", "scale", "rotation_euler"):
            abo.keyframe_insert(a_, frame=f)
        for segs, a in tendrils:
            for j, sg in enumerate(segs):
                w = tt * 2.6 + a * 2 + j * 0.5
                r = 1.4 + j * 0.42
                sg.location = (math.cos(a) * r, math.sin(a) * r, 2.6 + j * 0.35 + 0.6 * math.sin(w))
                sg.keyframe_insert("location", frame=f)
        blob.scale = (1.0 + 0.06 * math.sin(tt * 5), 1.0 + 0.06 * math.cos(tt * 4), 1.4 + 0.05 * math.sin(tt * 3))
        blob.keyframe_insert("scale", frame=f)
        glow.data.energy = 900.0 + 1500.0 * burn + 3500.0 * k01(t, 10.4, 10.6) * (1.0 - k01(t, 10.6, 11.6))
        glow.data.keyframe_insert("energy", frame=f)
    finish_interp()
    shot("F1", 0.0, 2.0, lambda u, t: (V((5.5, -5.5, 1.2)).lerp(V((5.0, -5.0, 1.6)), ease(u)), V((0, 5, 3.0)), 26), frames)
    shot("F2", 2.0, 4.6, lambda u, t: (V((3.8, -1.8, 4.2)).lerp(V((3.4, -1.2, 4.0)), ease(u)), V((0, 5, 3.6)), 35), frames, shake=0.006,
         focus=lambda u, t, p: (p - V((0, 4.0, 3.6))).length, fstop=2.4)
    shot("F3", 4.6, 7.2, lambda u, t: (V((-4.5, -2.5, 2.4)).lerp(V((-4.0, -3.5, 3.4)), ease(u)), V((0, 5, 1.5)), 28), frames, shake=0.01)
    shot("F4", 7.2, 8.4, lambda u, t: (V((0.5, -1.5, 7.5)), V((0, 5, 0)), 30), frames)
    shot("F5", 8.4, 10.4, lambda u, t: (V((2.5, -3.0, 0.5)).lerp(V((2.2, -3.6, 1.0)), ease(u)), V((0, 5, 2.6)), 26), frames, shake=0.008)
    shot("F6", 10.4, FORGE_LEN, lambda u, t: (V((-2.6, -3.8, 0.6)).lerp(V((-2.9, -4.6, 0.9)), ease(u)), V((0, 5, 3.8)), 22), frames, shake=0.02)
    compositor(frames, FORGE_LEN, [(0.3, 0.425), (1.6, 1.683, "inv"), (3.6, 3.683), (4.8, 4.883, "inv"), (6.4, 6.483), (8.4, 8.483, "inv"), (10.4, 10.567), (10.6, 10.683, "inv")], grade=((0.96, 0.96, 1.04), (1.06, 1.0, 0.92)))
    render(out_dir, "tf_forge_father", FORGE_LEN, preview, (1.0, 2.6, 3.4, 4.2, 5.0, 5.8, 6.6, 7.4, 8.0, 8.8, 9.6, 10.45, 10.8, 11.2, 11.6, 11.9))


# ============================================================
# FILM: ls_free  (9 s)  back to the cells in burning Halcyon: the Warrior and the Nightmare Lord walk out
# ============================================================
FREE_LEN = 9.0
HERO_NL = {"leg": ((0.10, 0.09, 0.12), {"freeze": False}), "arm": ((0.10, 0.09, 0.12), {"freeze": False}),
           "chest": ((0.10, 0.09, 0.12), {"freeze": False}), "belt": ((0.85, 0.0, 0.04), {"freeze": False}),
           "foot": ((0.04, 0.04, 0.05), {"freeze": False}), "hand": ((0.80, 0.06, 0.07), {"freeze": False}),
           "head_col": ((0.80, 0.06, 0.07), {"freeze": False}), "dark": ((1.0, 0.85, 0.2), {"freeze": False, "glow": 3.0})}


def film_free(glb_dir, out_dir, preview):
    S = M.build(glb_dir)                                               # The Halcyon set + everyone
    frames = int(FREE_LEN * FPS)
    for key in ("shock", "spark", "sigil", "core_red", "visor_red", "bolt_root"):
        S[key].scale = (0, 0, 0)
    S["red_l"].data.energy = 0.0
    S["core_light"].data.energy = 30.0
    S["moon"].data.color = (1.0, 0.6, 0.4)
    for fi in S["fires"]:                                              # Halcyon is burning
        fi["root"].scale = (1, 1, 1)
        if fi["light"] is not None:
            fi["light"].data.energy = fi["light"]["max"] * 0.8
    for b, bar in enumerate(S["bars"]["arch"]):                        # His own cell: the bars lie on the street
        bar.location = (-13.1 + b * 0.366, 1.2 + (b % 3) * 0.4, 0.06)
        bar.rotation_euler = (math.pi / 2, 0, 0.3 * b)
    for gi, g in enumerate(S["guards"]):                               # The guards lie where time let them fall
        rig = g["rig"]
        M.place(rig, g["x0"], g["y"], math.pi)
        M.pose(rig, 1.0, 1.0, 0.0)
        rig["root"].rotation_euler.y = -1.45
    M.SC["freeze"] = 0.0
    M.SC["core"] = 1.5
    arch, war, nl = S["arch"], S["war"], S["nl"]
    for f in range(1, frames + 1):
        t = (f - 1) / FPS
        tt = twos(t)
        S["rain_root"].location.z = -((t * 14.0) % 16.0)
        S["rain_root"].keyframe_insert("location", frame=f)
        for fi in S["fires"]:
            fl = 1.0 + 0.1 * math.sin(tt * 17.0 + fi["seed"])
            fi["root"].scale = V((1.0, 1.0, fl))
            fi["root"].keyframe_insert("scale", frame=f)
        S["embers"].scale = (1, 1, 1)
        S["embers"].location = (0, 0, (t * 1.5) % 8.0 - 4.0)
        S["embers"].keyframe_insert("location", frame=f)
        # He walks to the Warrior's cell (across the street) and pulls two bars apart
        w = k01(t, 0.0, 2.6)
        side = ease(k01(t, 4.0, 4.9))                                  # ...then he STEPS ASIDE to let the Warrior out
        ax_ = -10.5 + (-12.0 + 10.5) * w + 1.5 * side
        ay_ = 1.5 - 4.4 * w + 0.7 * side
        face = (-math.pi / 2 if w > 0.6 else -math.pi / 2 - 0.5 * (1 - w)) - (math.pi / 2) * side   # turns to watch the cell
        M.place(arch, ax_, ay_, face)
        if w < 1.0 or 0.0 < side < 1.0:
            M.pose(arch, 1.0, 1.0, 0.0, tt * 7.5, 0.0)
        else:
            M.pose(arch, 1.0, 1.0, 0.06, None, 0.0)
            grip = ease(k01(tt, 2.8, 3.2)) * (1.0 - side)
            for tag in ("n", "f"):
                arch["sh_" + tag].rotation_euler.y = -1.4 * grip
                arch["el_" + tag].rotation_euler.y = -0.3 * grip
        key_rig(arch, f)
        pull = ease(k01(tt, 3.2, 4.0))
        for b, bar in enumerate(S["bars"]["war"]):
            side = -1.0 if b < 3 else (1.0 if b > 3 else 0.0)
            bar.location = (-13.1 + b * 0.366 + side * 0.25 * pull, -3.45, 1.65 + (3.0 * pull if b == 3 else 0.0))
            bar.rotation_euler = (0, side * 0.5 * pull, 0)
            bar.scale = (1, 1, 1) if b != 3 or pull < 0.95 else (0, 0, 0)
            for a_ in ("location", "rotation_euler", "scale"):
                bar.keyframe_insert(a_, frame=f)
        # The Warrior gets up and steps out; then the Nightmare Lord's door bursts and he strolls out
        up = ease(k01(tt, 4.0, 5.0))
        out = ease(k01(tt, 5.0, 6.4))
        M.place(war, -12.0, -5.6 + 3.6 * out, math.pi / 2)
        M.pose(war, up, up, 0.5 * (1.0 - up), tt * 7.0 if 0.0 < out < 1.0 else None, 0.0)
        key_rig(war, f)
        burst = ease(k01(tt, 6.2, 6.5))
        for b, bar in enumerate(S["bars"]["nl"]):
            br = random.Random(b * 13 + 1)
            bar.location = (-16.1 + b * 0.366 + (b - 3) * 0.3 * burst, 3.45 - br.uniform(1.0, 2.5) * burst, 1.65 + br.uniform(-1.4, 0.4) * burst)
            bar.rotation_euler = (burst * br.uniform(-1.5, 1.5), burst * br.uniform(-1, 1), 0)
            bar.keyframe_insert("location", frame=f)
            bar.keyframe_insert("rotation_euler", frame=f)
        nout = ease(k01(tt, 6.6, 8.2))
        M.place(nl, -15.0 + 2.2 * nout, 4.3 - 3.6 * nout, -math.pi / 2 + 0.6 * nout)
        M.pose(nl, 1.0, 1.0, -0.05, tt * 6.0 if 0.0 < nout < 1.0 else None, 0.0)
        nl["sh_n"].rotation_euler.y = -0.2                              # Hands... in his pockets, almost
        key_rig(nl, f)
    finish_interp()
    shot("R1", 0.0, 2.6, lambda u, t: (V((-6.5, -1.5, 1.0)).lerp(V((-8.0, -1.8, 1.2)), ease(u)), V((-11.5, -1.5, 1.4)), 30), frames)
    shot("R2", 2.6, 4.2, lambda u, t: (V((-11.0, -1.2, 1.6)).lerp(V((-11.3, -1.5, 1.6)), ease(u)), V((-12.0, -3.4, 1.5)), 35), frames, shake=0.006,
         focus=lambda u, t, p: (p - V((-12.0, -3.4, 1.5))).length, fstop=2.0)
    shot("R3", 4.2, 6.4, lambda u, t: (V((-12.6, 0.2, 1.3)).lerp(V((-12.4, 0.8, 1.4)), ease(u)), V((-12.0, -3.6, 1.4)), 30), frames,
         focus=lambda u, t, p: (p - V((-12.0, -2.8, 1.4))).length, fstop=2.4)
    shot("R4", 6.4, FREE_LEN, lambda u, t: (V((-8.0, -3.0, 0.8)).lerp(V((-8.8, -2.6, 1.0)), ease(u)), V((-13.5, 1.0, 1.6)), 26), frames)
    compositor(frames, FREE_LEN, [(3.4, 3.525), (3.9, 3.983, "inv"), (6.2, 6.325), (6.35, 6.433, "inv")], grade=((1.0, 0.96, 0.98), (1.08, 0.98, 0.9)))
    render(out_dir, "ls_free", FREE_LEN, preview, (1.0, 2.0, 3.0, 3.6, 4.4, 5.2, 6.0, 6.5, 7.0, 7.6, 8.2, 8.8))


# ============================================================
# FILM: ls_bridge  (15 s)  out of the fire a bridge of light builds itself up into the Storm
# ============================================================
BRIDGE_LEN = 15.0


def film_bridge(glb_dir, out_dir, preview):
    setup_scene((0.05, 0.03, 0.06), 0.0)
    sky_dome((0.04, 0.03, 0.10), (0.45, 0.12, 0.06), (0.06, 0.06, 0.16), (0.40, 0.16, 0.10))
    rng = random.Random(148)
    frames = int(BRIDGE_LEN * FPS)
    rock = M.mat_cel("cliff_rock", (0.24, 0.22, 0.24), rim=0.5, freeze=False)
    glass = M.mat_cel("burnt_glass", (0.18, 0.22, 0.26), rim=0.4, freeze=False)
    plank_m = M.mat_emit("plank", (0.78, 0.92, 1.0), 5.0)
    cloud_m = M.mat_cel("storm_cloud", (0.10, 0.09, 0.16), rim=0.5, freeze=False)
    M.box("cliff", (40, 30, 2.0), (0, 10, -1.0), rock, line=0.02)       # The edge of Halcyon (the drop at y = -5)
    fires = []
    for i in range(12):                                                  # Halcyon burning behind them
        x = -24 + i * 4.4 + rng.uniform(-1, 1)
        h = rng.uniform(5, 13)
        M.box("tower", (2.6, 2.6, h), (x, 14 + rng.uniform(0, 6), h / 2), glass, line=0.02)
        root = M.empty("fire", (x, 14, h))
        for k in range(4):
            bm = bmesh.new()
            bmesh.ops.create_cone(bm, cap_ends=True, segments=8, radius1=0.6, radius2=0.0, depth=rng.uniform(1.6, 3.0))
            fl = M.obj_from_bm("flame", bm, M.mat_emit("flame%d" % (k % 2), (1.0, 0.45 + 0.3 * (k % 2), 0.08), 6.0), parent=root)
            fl.location = (rng.uniform(-0.6, 0.6), rng.uniform(-0.6, 0.6), 1.0)
        fires.append(root)
    storm = []                                                           # THE STORM: a ring of black cloud, lightning inside
    for i in range(22):
        a = i * math.tau / 22
        c = ell("storm", rng.uniform(5, 8), (1, 1, 0.7), (math.cos(a) * 16, -60 + math.sin(a) * 10, 34 + math.sin(a * 3) * 2), cloud_m, seg=12, rings=8)
        storm.append(c)
    eye = ell("storm_eye", 7.0, (1, 1, 1), (0, -62, 34), M.mat_emit("eye_light", (0.55, 0.75, 1.0), 3.0))
    planks = []
    for i in range(46):                                                  # The bridge: from the cliff edge up into the Storm
        k = i / 45
        pp = V((0, -5.0 - 55.0 * k, 0.1 + 33.0 * k * k))
        pl = M.box("plank", (2.4, 1.1, 0.16), pp, plank_m, line=0.01)
        pl.rotation_euler.x = -math.atan2(66.0 * k, 55.0) * 0.95
        pl.scale = (0, 0, 0)
        planks.append(pl)
    rail_l = bpy.data.objects.new("rail_l", bpy.data.lights.new("rail_l", "POINT"))
    M.SC.collection.objects.link(rail_l)
    rail_l.location = (0, -8, 3)
    rail_l.data.color = (0.6, 0.8, 1.0)
    fire_l = bpy.data.objects.new("fire_l", bpy.data.lights.new("fire_l", "SUN"))
    M.SC.collection.objects.link(fire_l)
    fire_l.data.energy = 2.0
    fire_l.data.color = (1.0, 0.55, 0.3)
    fire_l.rotation_euler = (V((0, 0, 0)) - V((0, 12, 6))).to_track_quat("-Z", "Y").to_euler()
    arch = M.load_rig(os.path.join(glb_dir, "architect.glb"), HERO_ARCH, "A_")
    war = M.load_rig(os.path.join(glb_dir, "warrior.glb"), HERO_WAR, "W_")
    nl = M.load_rig(os.path.join(glb_dir, "warrior.glb"), HERO_NL, "N_")
    for f in range(1, frames + 1):
        t = (f - 1) / FPS
        tt = twos(t)
        for i, pl in enumerate(planks):                                  # Plank by plank, from the bottom up
            g = ease(k01(t, 1.6 + i * 0.09, 2.0 + i * 0.09))
            pl.scale = (g, g, g)
            pl.keyframe_insert("scale", frame=f)
        rail_l.data.energy = 600.0 * ease(k01(t, 1.6, 3.0))
        rail_l.data.keyframe_insert("energy", frame=f)
        for i, fr in enumerate(fires):
            fr.scale = (1, 1, 1.0 + 0.12 * math.sin(tt * 15 + i))
            fr.keyframe_insert("scale", frame=f)
        eye.scale = V((1, 1, 1)) * (0.6 + 0.4 * ease(k01(t, 2.0, 7.0)) + 0.04 * math.sin(t * 3))
        eye.keyframe_insert("scale", frame=f)
        # They walk onto it, slowly, side by side
        for rig, off, lag in ((arch, 0.0, 0.0), (war, -1.0, 0.3), (nl, 1.0, 0.6)):
            walk = k01(t, 7.0 + lag, BRIDGE_LEN + 1.5)
            d = 0.0 + 18.0 * walk
            y = -2.0 - d
            k = clamp01((-y - 5.0) / 55.0)
            z = 0.1 + 33.0 * k * k if -y > 5.0 else 0.0
            M.place(rig, off * (1.0 - 0.5 * k), y + abs(off) * 1.2, -math.pi / 2)
            rig["root"].location.z = z
            M.pose(rig, 1.0, 1.0, 0.0, tt * 6.0 if walk > 0.0 else None, 0.0)
            if walk <= 0.0:
                rig["head"].rotation_euler.y = -0.35                     # Looking up at the Storm
            key_rig(rig, f)
    finish_interp()
    shot("G1", 0.0, 4.0, lambda u, t: (V((6.5, -7.5, 1.4)).lerp(V((6.0, -6.8, 2.0)), ease(u)), V((0, 0, 1.8)).lerp(V((0, 2, 3.0)), ease(u)), 26), frames)
    shot("G2", 4.0, 7.0, lambda u, t: (V((-20.0, -2.0, 4.0)).lerp(V((-22.0, -6.0, 7.0)), ease(u)), V((0, -18, 8)).lerp(V((0, -32, 16)), ease(u)), 24), frames)
    shot("G3", 7.0, 11.0, lambda u, t: (V((1.6, 3.2, 1.6)).lerp(V((0.8, 1.0, 1.8)), ease(u)), V((0, -10, 2.0)), 32), frames)
    shot("G4", 11.0, BRIDGE_LEN, lambda u, t: (V((-14.0, -6.0, 3.0)).lerp(V((-16.0, -8.0, 8.0)), ease(u)), V((0, -12, 4.0)).lerp(V((0, -30, 14)), ease(u)), 26), frames)
    compositor(frames, BRIDGE_LEN, [(1.6, 1.683, "inv"), (7.0, 7.083)], grade=((0.96, 0.98, 1.06), (1.06, 1.0, 0.94)))
    render(out_dir, "ls_bridge", BRIDGE_LEN, preview, (1.0, 2.5, 3.5, 5.0, 6.5, 7.5, 9.0, 10.5, 11.5, 12.5, 13.5, 14.4))


def clamp01(x):
    return max(0.0, min(1.0, x))

# ============================================================
# MAIN
# ============================================================
def main():
    argv = sys.argv[sys.argv.index("--") + 1:]
    glb_dir, out_dir, film = os.path.abspath(argv[0]), os.path.abspath(argv[1]), argv[2]
    preview = len(argv) > 3 and argv[3] == "preview"
    os.makedirs(out_dir, exist_ok=True)
    {"ls_capture": film_capture, "tf_the_sun": film_the_sun, "tf_enlightened_one": film_enlightened, "tf_blasphemy_caeser": film_caeser, "tf_forge_father": film_forge, "ls_free": film_free, "ls_bridge": film_bridge}[film](glb_dir, out_dir, preview)


if __name__ == "__main__":
    main()
