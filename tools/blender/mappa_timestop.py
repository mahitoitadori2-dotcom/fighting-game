"""THE LAST STRETCH - "ls_timestop" as a MAPPA-STYLE ANIMATED CUTSCENE (~26 s, 24 fps).

Run headless (no window):
  blender -b --factory-startup --python tools/blender/mappa_timestop.py -- <hero_glb_dir> <out_dir> [preview]
  preview: renders a handful of key frames at half size (fast check) instead of the whole film.

Style (MAPPA - Jujutsu Kaisen / Chainsaw Man, not plain outline anime):
  * cel shading with HARD shadow shapes tinted purple-blue, rim light, thin dark lines (not thick ink)
  * the light does the work: volumetric moon shafts, coloured point lights, bloom (compositor glare),
    colour grade (teal shadows / warm highlights), chromatic aberration, vignette
  * characters animated ON TWOS (stepped poses), the camera moves on ones with MOTION BLUR + DEPTH OF FIELD
  * VFX: rain, a frozen lightning bolt, a shockwave, sparks, embers, smoke, fire; IMPACT FRAMES (inverted)
Story (the user's): the Architect, in his cell in Halcyon, STOPS TIME - the world drains to cold grey,
the rain hangs, the bars blast off and hang, he walks through the frozen guards tearing their limbs off
(limbs + blood beads hang in the air), sparks a fire under the Storm's spiral pillar - time comes back,
and HALCYON BURNS.
Writes frames/f_####.png, then ls_timestop.mp4 (to watch) and ls_timestop.ogv (Godot) into <out_dir>.
"""
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Vector

FPS = 24
OFF = 6.6                 # The Extermination Point opening (2.5 -> 14.22) pushes the old film back by this much
SEG_A, SEG_B = 2.5, 7.62 + OFF
LENGTH = 26.0 + OFF
W, H = 1280, 720
T_FREEZE = 7.8            # Time stops (impact frame just before)
T_RESUME = 21.75          # Time comes back (impact frame just before)


def k01(t, a, b):
    return max(0.0, min(1.0, (t - a) / max(b - a, 1e-4)))


def ease(x):
    return x * x * (3.0 - 2.0 * x)


def twos(t):
    """Character time on twos (12 poses a second)."""
    f = int(round(t * FPS))
    return (f - f % 2) / FPS


# ============================================================
# MATERIALS
# ============================================================
SC = None
FREEZE_MATS = []


def _drive(sock, prop):
    fc = sock.driver_add("default_value")
    d = fc.driver
    d.type = "AVERAGE"
    v = d.variables.new()
    v.type = "SINGLE_PROP"
    v.targets[0].id_type = "SCENE"
    v.targets[0].id = SC
    v.targets[0].data_path = '["%s"]' % prop


def _sock(sockets, ident):
    for s in sockets:
        if s.identifier == ident:
            return s
    for s in sockets:
        if s.name == ident:
            return s
    raise KeyError(ident)


def mat_cel(name, col, freeze=True, rim=0.35, glow=0.0, glow_prop=None, shadow_tint=(0.26, 0.25, 0.44)):
    """MAPPA cel: hard 2-tone shadow (tinted), coloured light, rim light, freeze-to-grey, optional glow."""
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
    ramp.color_ramp.elements[0].color = (0, 0, 0, 1)
    ramp.color_ramp.elements[1].position = 0.3
    ramp.color_ramp.elements[1].color = (1, 1, 1, 1)
    L(bw.outputs[0], ramp.inputs[0])

    def vm(op, a, b=None):
        n = N("ShaderNodeVectorMath")
        n.operation = op
        for i, x in enumerate((a, b)):
            if x is None:
                continue
            if isinstance(x, tuple):
                n.inputs[i].default_value = x
            else:
                L(x, n.inputs[i])
        return n.outputs[0]

    def fm(op, a, b):
        n = N("ShaderNodeMath")
        n.operation = op
        for i, x in enumerate((a, b)):
            if isinstance(x, float):
                n.inputs[i].default_value = x
            else:
                L(x, n.inputs[i])
        return n.outputs[0]

    # Light colour (normalised), so orange fire light tints orange and the blue core tints blue
    lum = fm("MAXIMUM", bw.outputs[0], 0.05)
    tint = vm("DIVIDE", s2r.outputs[0], None)
    cmb = N("ShaderNodeCombineXYZ")
    for i in range(3):
        L(lum, cmb.inputs[i])
    L(cmb.outputs[0], tint.node.inputs[1])
    tint = vm("MINIMUM", tint, (1.6, 1.6, 1.6))
    lit = vm("MULTIPLY", (col[0], col[1], col[2]), tint)
    shadow = (col[0] * shadow_tint[0], col[1] * shadow_tint[1], col[2] * shadow_tint[2])
    mix = N("ShaderNodeMix")
    mix.data_type = "VECTOR"
    L(ramp.outputs[0], _sock(mix.inputs, "Factor_Float"))
    _sock(mix.inputs, "A_Vector").default_value = shadow
    L(lit, _sock(mix.inputs, "B_Vector"))
    base = _sock(mix.outputs, "Result_Vector")
    # Rim light (cold, from the moon side), hard-edged
    lw = N("ShaderNodeLayerWeight")
    lw.inputs["Blend"].default_value = 0.35
    rr = N("ShaderNodeValToRGB")
    rr.color_ramp.interpolation = "CONSTANT"
    rr.color_ramp.elements[0].color = (0, 0, 0, 1)
    rr.color_ramp.elements[1].position = 0.78
    rr.color_ramp.elements[1].color = (rim * 0.55, rim * 0.7, rim, 1)
    L(lw.outputs["Facing"], rr.inputs[0])
    rimlit = vm("MULTIPLY", rr.outputs[0], ramp.outputs[0])
    base = vm("ADD", base, rimlit)
    # Freeze: the world drains to a cold grey while time is stopped
    if freeze:
        gray = N("ShaderNodeRGBToBW")
        L(base, gray.inputs[0])
        cold = vm("SCALE", (0.80, 0.86, 1.0), None)
        L(gray.outputs[0], _sock(cold.node.inputs, "Scale"))
        fv = N("ShaderNodeValue")
        fv.name = "FREEZE"
        _drive(fv.outputs[0], "freeze")
        mx2 = N("ShaderNodeMix")
        mx2.data_type = "VECTOR"
        L(fv.outputs[0], _sock(mx2.inputs, "Factor_Float"))
        L(base, _sock(mx2.inputs, "A_Vector"))
        L(cold, _sock(mx2.inputs, "B_Vector"))
        base = _sock(mx2.outputs, "Result_Vector")
        FREEZE_MATS.append(m)
    em = N("ShaderNodeEmission")
    L(base, em.inputs["Color"])
    shader = em.outputs[0]
    if glow > 0.0 or glow_prop:
        e2 = N("ShaderNodeEmission")
        e2.inputs["Color"].default_value = (*col, 1)
        e2.inputs["Strength"].default_value = glow
        if glow_prop:
            gv = N("ShaderNodeValue")
            _drive(gv.outputs[0], glow_prop)
            L(gv.outputs[0], e2.inputs["Strength"])
        add = N("ShaderNodeAddShader")
        L(shader, add.inputs[0])
        L(e2.outputs[0], add.inputs[1])
        shader = add.outputs[0]
    L(shader, out.inputs["Surface"])
    return m


def mat_emit(name, col, strength, alpha=1.0, freeze=False):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = (*col, 1)
    em.inputs["Strength"].default_value = strength
    sh = em.outputs[0]
    if alpha < 1.0:
        tr = nt.nodes.new("ShaderNodeBsdfTransparent")
        mx = nt.nodes.new("ShaderNodeMixShader")
        mx.inputs[0].default_value = alpha
        nt.links.new(tr.outputs[0], mx.inputs[1])
        nt.links.new(sh, mx.inputs[2])
        sh = mx.outputs[0]
    nt.links.new(sh, out.inputs["Surface"])
    if alpha < 1.0 and hasattr(m, "surface_render_method"):
        m.surface_render_method = "BLENDED"
    return m


def mat_shell(name, col, strength):
    """Glowing edge, see-through middle (the shockwave)."""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    lw = nt.nodes.new("ShaderNodeLayerWeight")
    lw.inputs["Blend"].default_value = 0.32
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = (*col, 1)
    em.inputs["Strength"].default_value = strength
    tr = nt.nodes.new("ShaderNodeBsdfTransparent")
    mx = nt.nodes.new("ShaderNodeMixShader")
    nt.links.new(lw.outputs["Facing"], mx.inputs[0])
    nt.links.new(tr.outputs[0], mx.inputs[1])
    nt.links.new(em.outputs[0], mx.inputs[2])
    nt.links.new(mx.outputs[0], out.inputs["Surface"])
    return m


LINE = None


def lines(ob, thick=0.008):
    """Thin dark-navy line (MAPPA lines are fine, not thick black ink)."""
    ob.data.materials.append(LINE)
    md = ob.modifiers.new("line", "SOLIDIFY")
    md.thickness = thick
    md.offset = 1.0
    md.use_flip_normals = True
    md.material_offset = len(ob.data.materials) - 1


# ============================================================
# GEOMETRY HELPERS
# ============================================================
def obj_from_bm(name, bm, mat, smooth=True, line=0.0, parent=None):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    if smooth:
        for p in me.polygons:
            p.use_smooth = True
    me.materials.append(mat)
    ob = bpy.data.objects.new(name, me)
    SC.collection.objects.link(ob)
    if parent is not None:
        ob.parent = parent
    if line > 0:
        lines(ob, line)
    return ob


def box(name, size, loc, mat, line=0.012, parent=None):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]))
    ob = obj_from_bm(name, bm, mat, smooth=False, line=line, parent=parent)
    ob.location = loc
    return ob


def cyl(name, r, h, loc, mat, line=0.006, seg=10, parent=None):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r, radius2=r, depth=h)
    ob = obj_from_bm(name, bm, mat, line=line, parent=parent)
    ob.location = loc
    return ob


def sphere(name, r, loc, mat, seg=12, rings=8, line=0.0, parent=None):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=rings, radius=r)
    ob = obj_from_bm(name, bm, mat, line=line, parent=parent)
    ob.location = loc
    return ob


def empty(name, loc=(0, 0, 0), parent=None):
    e = bpy.data.objects.new(name, None)
    SC.collection.objects.link(e)
    e.parent = parent
    e.location = loc
    return e


def merged_boxes(name, items, mat):
    """Many small boxes in ONE mesh (rain, embers): items = [(center, size)]."""
    bm = bmesh.new()
    for c, s in items:
        r = bmesh.ops.create_cube(bm, size=1.0)
        for v in r["verts"]:
            v.co = Vector((c[0] + v.co.x * s[0], c[1] + v.co.y * s[1], c[2] + v.co.z * s[2]))
    return obj_from_bm(name, bm, mat, smooth=False)


# ============================================================
# CHARACTERS (the heroes' Blender models + a rig of empties at the Hero3D joints)
# ============================================================
def load_rig(glb, palette, prefix, line=0.009, extra=None):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=glb)
    new = set(bpy.data.objects) - before
    parts = {}
    mats = {}
    for o in new:
        if o.type != "MESH":
            continue
        key = o.name.split(".")[0]
        if key == "sword":
            continue
        bm = bmesh.new()
        bm.from_mesh(o.data)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(o.data)
        bm.free()
        for p in o.data.polygons:
            p.use_smooth = True
        for i, slot in enumerate(o.data.materials):
            sk = slot.name.split(".")[0] if slot else "chest"
            if sk not in mats:
                spec = palette.get(sk, ((0.6, 0.6, 0.6), {}))
                mats[sk] = mat_cel(prefix + sk, spec[0], **spec[1])
            o.data.materials[i] = mats[sk]
        parts[key] = o
    for o in new:
        o.parent = None
    rig = {}

    def e(nm, parent, loc):
        rig[nm] = empty(prefix + "rig_" + nm, loc, parent)
        return rig[nm]

    def attach(part, parent):
        src = parts[part]
        ob = src.copy()
        SC.collection.objects.link(ob)
        ob.parent = parent
        ob.location = (0, 0, 0)
        ob.rotation_euler = (0, 0, 0)
        lines(ob, line)
        return ob

    root = e("root", None, (0, 0, 0))
    hips = e("hips", root, (0, 0, 0.95))
    attach("chest", hips)
    head = e("head", hips, (0.02, 0, 1.08))
    attach("head", head)
    for side, tag in ((1.0, "n"), (-1.0, "f")):
        hp = e("hip_" + tag, hips, (0, -side * 0.16, 0))
        attach("thigh", hp)
        kn = e("knee_" + tag, hp, (0, 0, -0.475))
        attach("shin", kn)
        sh = e("sh_" + tag, hips, (0, -side * 0.48, 0.8))
        attach("upperarm", sh)
        el = e("el_" + tag, sh, (0, 0, -0.425))
        attach("forearm", el)
    for o in new:
        bpy.data.objects.remove(o, do_unlink=True)
    for nm, ob in rig.items():
        ob["base_loc"] = tuple(ob.location)
    if extra:
        extra(rig)
    return rig


def pose(rig, stand=1.0, head_up=1.0, lean=0.0, walk=None, arm_up=0.0):
    """stand 0 = kneeling upright, 1 = standing; walk = phase (radians) or None; arm_up 0..1 = near arm raised."""
    knee = 1.57 * (1.0 - stand)
    bob = 0.0
    legs = [0.0, 0.0]
    kn = [knee, knee]
    arms = [0.0, 0.0]
    if walk is not None:
        legs = [-0.45 * math.sin(walk), 0.45 * math.sin(walk)]
        kn = [max(0.0, -math.cos(walk)) * 0.7, max(0.0, math.cos(walk)) * 0.7]
        arms = [0.35 * math.sin(walk), -0.35 * math.sin(walk)]
        bob = abs(math.sin(walk)) * 0.03
    rig["hips"].location.z = 0.58 + 0.37 * stand + bob
    rig["hips"].rotation_euler.y = lean
    for i, tag in enumerate(("n", "f")):
        rig["hip_" + tag].rotation_euler.y = legs[i] - 0.04 * (1.0 - stand)
        rig["knee_" + tag].rotation_euler.y = kn[i]
        a = arms[i] - 0.22 * (1.0 - stand)
        if tag == "n":
            a = a * (1.0 - arm_up) - 1.75 * arm_up
        rig["sh_" + tag].rotation_euler = (0.1 if tag == "n" else -0.1, a, 0)
        rig["el_" + tag].rotation_euler.y = -0.35 * (1.0 - stand) - 0.15 - 0.2 * arm_up
    rig["head"].rotation_euler.y = 0.5 * (1.0 - head_up) - 0.06 * head_up


def place(rig, x, y, face):
    rig["root"].location = (x, y, 0)
    rig["root"].rotation_euler.z = face


# ============================================================
# SCENE
# ============================================================
def build(glb_dir):
    global SC, LINE
    bpy.ops.wm.read_factory_settings(use_empty=True)
    SC = bpy.context.scene
    for p in ("freeze", "core", "flash"):
        SC[p] = 0.0
    LINE = mat_emit("line", (0.04, 0.035, 0.07), 1.0)
    LINE.use_backface_culling = True
    rng = random.Random(1470)
    S = {}
    # ---------- world: night, volumetric haze ----------
    w = bpy.data.worlds.new("w")
    SC.world = w
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (0.010, 0.013, 0.028, 1)
    vs = w.node_tree.nodes.new("ShaderNodeVolumeScatter")
    vs.inputs["Density"].default_value = 0.0045
    vs.inputs["Anisotropy"].default_value = 0.45
    w.node_tree.links.new(vs.outputs[0], w.node_tree.nodes["World Output"].inputs["Volume"])
    # ---------- materials ----------
    stone = mat_cel("stone", (0.36, 0.37, 0.44))
    stone_dk = mat_cel("stone_dk", (0.20, 0.21, 0.27))
    street = mat_cel("street", (0.26, 0.27, 0.33), rim=0.15)
    iron = mat_cel("iron", (0.44, 0.46, 0.54), rim=0.6)
    glass = mat_cel("glass", (0.30, 0.48, 0.58), rim=0.5)
    copper = mat_cel("copper", (0.72, 0.46, 0.24), rim=0.5)
    window = mat_emit("window", (1.0, 0.78, 0.45), 3.0)
    lampm = mat_emit("lamp", (1.0, 0.66, 0.30), 8.0)
    storm_blue = mat_emit("storm_blue", (0.55, 0.85, 1.0), 6.0)
    cloud = mat_cel("cloud", (0.09, 0.09, 0.16), rim=0.25)
    rainm = mat_emit("rain", (0.62, 0.72, 0.95), 1.4, alpha=0.7)
    bolt_m = mat_emit("bolt", (0.80, 0.90, 1.0), 25.0)
    blood = mat_cel("blood", (0.55, 0.02, 0.05), freeze=False, rim=0.8)
    # ---------- ground + the street ----------
    box("ground", (140, 140, 0.2), (0, 0, -0.1), street, line=0)
    for x in range(-40, 41, 4):                                           # Paving lines
        box("pave", (0.04, 9.0, 0.01), (x, 0, 0.005), stone_dk, line=0)
    # ---------- the cell block (north side): three cells facing the street ----------
    cx = {"n1": -18.0, "nl": -15.0, "arch": -12.0}                       # North block (facing the street)
    box("block", (14, 0.5, 4.2), (-15, 7.4, 2.1), stone)                  # Back wall
    box("block_roof", (14, 4.4, 0.4), (-15, 5.4, 4.4), stone_dk)
    box("block_front_top", (14, 0.5, 0.9), (-15, 3.45, 3.75), stone)
    for x in (-19.5, -16.5, -13.5, -10.5):                                # Walls between the cells
        box("cellwall", (0.4, 4.4, 4.2), (x, 5.4, 2.1), stone)
    box("block_floor", (14, 4.4, 0.15), (-15, 5.4, 0.075), stone_dk, line=0)
    S["bars"] = {}
    for key, x in cx.items():
        bars = []
        for b in range(7):
            bars.append(cyl("bar", 0.05, 3.3, (x - 1.1 + b * 0.366, 3.45, 1.65), iron))
        box("barbeam", (3.0, 0.16, 0.16), (x, 3.45, 3.25), iron)
        S["bars"][key] = bars
        box("cellwin", (0.8, 0.12, 0.5), (x, 7.15, 3.0), mat_emit("moonwin", (0.55, 0.65, 0.9), 2.0))
        for b in range(3):
            cyl("winbar", 0.03, 0.5, (x - 0.25 + b * 0.25, 7.1, 3.0), iron, line=0)
    # South block, straight across the street: the WARRIOR's cell faces the Architect's
    box("sblock", (9.4, 0.5, 4.2), (-12, -7.4, 2.1), stone)
    box("sblock_roof", (9.4, 4.4, 0.4), (-12, -5.4, 4.4), stone_dk)
    box("sblock_front_top", (9.4, 0.5, 0.9), (-12, -3.45, 3.75), stone)
    for x in (-16.5, -13.5, -10.5, -7.5):
        box("scellwall", (0.4, 4.4, 4.2), (x, -5.4, 2.1), stone)
    box("sblock_floor", (9.4, 4.4, 0.15), (-12, -5.4, 0.075), stone_dk, line=0)
    for key, x in (("s1", -15.0), ("war", -12.0), ("s3", -9.0)):
        bars = []
        for b in range(7):
            bars.append(cyl("bar", 0.05, 3.3, (x - 1.1 + b * 0.366, -3.45, 1.65), iron))
        box("barbeam", (3.0, 0.16, 0.16), (x, -3.45, 3.25), iron)
        S["bars"][key] = bars
        box("cellwin", (0.8, 0.12, 0.5), (x, -7.15, 3.0), mat_emit("moonwin", (0.55, 0.65, 0.9), 2.0))
    cx["war"] = -12.0
    for x in (-17.5, -12.0 + 1.6):
        wl = bpy.data.objects.new("cell_lantern", bpy.data.lights.new("cell_lantern", "POINT"))
        SC.collection.objects.link(wl)
        wl.location = (x, 2.6, 2.5)
        wl.data.energy = 260.0
        wl.data.color = (1.0, 0.58, 0.28)
        sphere("cell_lamp", 0.16, (x, 2.0, 2.9), mat_emit("lamp2", (1.0, 0.66, 0.30), 8.0), seg=8, rings=6)
    # ---------- towers of glass + copper with lightning rods ----------
    S["tower_tops"] = []
    for side in (-1, 1):
        for i in range(17):
            x = -34.0 + i * 4.3 + rng.uniform(-0.6, 0.6)
            if side == 1 and -21 < x < -8:
                continue                                                  # The cell block is there
            y = (-9.5 - rng.uniform(0, 6)) if side == -1 else (10.5 + rng.uniform(0, 6))
            h = rng.uniform(7.0, 19.0)
            wd = rng.uniform(2.4, 3.6)
            box("tower", (wd, wd, h), (x, y, h / 2), glass if i % 3 else stone, line=0.02)
            box("tcap", (wd * 1.1, wd * 1.1, 0.5), (x, y, h + 0.25), copper)
            cyl("rod", 0.05, 2.4, (x, y, h + 1.6), copper, line=0)
            sphere("rodtip", 0.14, (x, y, h + 2.9), storm_blue)
            for k in range(int(h / 2.2)):                                 # Lit windows facing the street
                if rng.random() < 0.55:
                    box("win", (0.45, 0.05, 0.7), (x + rng.uniform(-wd * 0.3, wd * 0.3), y - side * (wd / 2 + 0.03), 1.4 + k * 2.2), window, line=0)
            S["tower_tops"].append((x, y, h))
    box("palace", (8, 8, 22), (38, 0, 11), stone)
    sphere("palace_dome", 5.0, (38, 0, 23), copper, seg=20, rings=10, line=0.02)
    # ---------- lanterns ----------
    for i in range(7):
        x = -20 + i * 6.5
        ys = [y for y in (-3.8, 3.0) if not ((y > 0 and -19 < x < -9) or (y < 0 and -17.5 < x < -6.5))]
        for y in ys:
            cyl("lpost", 0.06, 3.0, (x, y, 1.5), iron, line=0.004)
            sphere("lamp", 0.2, (x, y, 3.1), lampm, seg=8, rings=6)
            if i % 2 == 0:
                l = bpy.data.objects.new("lantern_light", bpy.data.lights.new("lantern_light", "POINT"))
                SC.collection.objects.link(l)
                l.location = (x, y, 3.0)
                l.data.energy = 160.0
                l.data.color = (1.0, 0.62, 0.32)
    # ---------- the square: the Storm's spiral pillar ----------
    px = 13.0
    cyl("pillar", 0.7, 5.5, (px, 0, 2.75), stone, line=0.012, seg=16)
    cyl("pillar_base", 1.6, 0.5, (px, 0, 0.25), stone_dk, line=0.012, seg=20)
    for i in range(14):
        a = i * 0.65
        r = 0.25 + i * 0.09
        sphere("spiral", 0.13, (px + math.cos(a) * r, math.sin(a) * r, 5.8 + i * 0.13), storm_blue, seg=8, rings=6)
    sl = bpy.data.objects.new("spiral_l", bpy.data.lights.new("spiral_l", "POINT"))
    SC.collection.objects.link(sl)
    sl.location = (px, 0, 6.6)
    sl.data.energy = 300.0
    sl.data.color = (0.5, 0.8, 1.0)
    # ---------- the Storm above ----------
    for i in range(36):
        a = rng.uniform(0, math.tau)
        rr = rng.uniform(8, 45)
        sphere("cloud", rng.uniform(5, 11), (rr * math.cos(a), rr * math.sin(a) * 0.6 + 6, rng.uniform(30, 40)), cloud, seg=10, rings=6)
    # ---------- lights ----------
    moon = bpy.data.objects.new("moon", bpy.data.lights.new("moon", "SUN"))
    SC.collection.objects.link(moon)
    moon.data.energy = 1.6
    moon.data.color = (0.62, 0.72, 1.0)
    moon.data.angle = 0.02
    moon.rotation_euler = (Vector((0, 0, 0)) - Vector((-6.0, 9.0, 14.0))).to_track_quat("-Z", "Y").to_euler()
    S["moon"] = moon
    # ---------- characters ----------
    ARCH = {"leg": ((0.22, 0.86, 0.28), {"freeze": False}), "arm": ((0.22, 0.86, 0.28), {"freeze": False}),
            "chest": ((1.0, 1.0, 1.0), {"freeze": False}), "belt": ((0.25, 0.27, 0.31), {"freeze": False}),
            "foot": ((0.12, 0.13, 0.16), {"freeze": False}), "hand": ((0.08, 0.52, 0.15), {"freeze": False}),
            "head_col": ((1.0, 1.0, 1.0), {"freeze": False}), "visor": ((0.05, 0.06, 0.09), {"freeze": False, "rim": 0.9}),
            "core": ((0.25, 0.75, 1.0), {"freeze": False, "glow_prop": "core"})}
    gcol = (0.20, 0.26, 0.46)
    GUARD = {"leg": ((0.14, 0.17, 0.30), {}), "arm": (gcol, {}), "chest": (gcol, {}), "belt": ((0.72, 0.46, 0.24), {}),
             "foot": ((0.08, 0.08, 0.10), {}), "hand": ((0.10, 0.10, 0.12), {}), "head_col": ((0.74, 0.77, 0.84), {}),
             "dark": ((0.02, 0.02, 0.03), {})}
    WAR = {"leg": ((0.16, 0.12, 0.26), {}), "arm": ((0.16, 0.12, 0.26), {}), "chest": ((0.16, 0.12, 0.26), {}),
           "belt": ((0.32, 0.25, 0.48), {}), "foot": ((0.09, 0.07, 0.15), {}), "hand": ((0.09, 0.07, 0.15), {}),
           "head_col": ((0.78, 0.80, 0.86), {}), "dark": ((0.02, 0.02, 0.03), {})}
    NL = {"leg": ((0.10, 0.09, 0.12), {}), "arm": ((0.10, 0.09, 0.12), {}), "chest": ((0.10, 0.09, 0.12), {}),
          "belt": ((0.85, 0.0, 0.04), {}), "foot": ((0.04, 0.04, 0.05), {}), "hand": ((0.80, 0.06, 0.07), {}),
          "head_col": ((0.80, 0.06, 0.07), {}), "dark": ((1.0, 0.85, 0.2), {"glow": 3.0})}
    S["arch"] = load_rig(os.path.join(glb_dir, "architect.glb"), ARCH, "A_")
    core_l = bpy.data.objects.new("core_light", bpy.data.lights.new("core_light", "POINT"))
    SC.collection.objects.link(core_l)
    core_l.parent = S["arch"]["hips"]
    core_l.location = (0.45, 0, 0.6)
    core_l.data.color = (0.35, 0.75, 1.0)
    core_l.data.energy = 0.0
    S["core_light"] = core_l
    S["war"] = load_rig(os.path.join(glb_dir, "warrior.glb"), WAR, "W_")
    S["nl"] = load_rig(os.path.join(glb_dir, "warrior.glb"), NL, "N_")
    # Guards: the Warrior's model in Halcyon's storm-blue, each with a storm-rod spear
    S["guards"] = []
    gpos = [(-9.0, 1.4), (-5.2, -1.3), (-1.5, 1.2), (2.4, -1.2), (6.0, 1.1)]
    spear_m = mat_cel("spear", (0.72, 0.46, 0.24))
    for gi, (gx, gy) in enumerate(gpos):
        rig = load_rig(os.path.join(glb_dir, "warrior.glb"), GUARD, "G%d_" % gi)
        sp = cyl("spear", 0.03, 2.2, (0.05, 0, -0.2), spear_m, line=0.004, seg=8, parent=rig["el_n"])
        sp.rotation_euler = (0, 0.25, 0)
        sphere("spear_tip", 0.07, (0.33, 0, 0.85), storm_blue, seg=8, rings=6, parent=rig["el_n"])
        S["guards"].append({"rig": rig, "x0": gx, "y": gy, "phase": gi * 1.3, "torn": None, "beads": []})
    # The LAUGHING GUARD in front of the Architect's cell (frozen mid-laugh, first to lose his arms)
    lg = load_rig(os.path.join(glb_dir, "warrior.glb"), GUARD, "GL_")
    sp = cyl("spear", 0.03, 2.2, (0.05, 0, -0.2), spear_m, line=0.004, seg=8, parent=lg["el_f"])
    sp.rotation_euler = (0, 0.25, 0)
    S["guards"].append({"rig": lg, "x0": -10.9, "y": 2.3, "phase": 0.0, "torn": None, "beads": [], "laugh": True})
    # EXTERMINATION POINT on the Architect: the core goes RED (sanity as fuel), a red scan in the visor,
    # then the clock SIGIL of his own time stop forms around the core
    red_m = mat_emit("sanity_green", (0.15, 1.0, 0.32), 6.0)               # (Madness is red; Extermination Point is GREEN)
    S["core_red"] = sphere("core_red", 0.1, (0.29, 0, 0.6), red_m, seg=12, rings=8, parent=S["arch"]["hips"])
    S["visor_red"] = box("visor_red", (0.03, 0.34, 0.035), (0.262, 0, 0.0), red_m, line=0, parent=S["arch"]["head"])
    rl = bpy.data.objects.new("red_l", bpy.data.lights.new("red_l", "POINT"))
    SC.collection.objects.link(rl)
    rl.parent = S["arch"]["hips"]
    rl.location = (0.5, 0, 0.6)
    rl.data.color = (0.2, 1.0, 0.35)
    rl.data.use_shadow = False
    S["red_l"] = rl
    sig_m = mat_emit("sigil", (0.65, 0.9, 1.0), 7.0)
    sig = empty("sigil_root", (0.33, 0, 0.6), S["arch"]["hips"])
    sig.rotation_euler = (0, math.pi / 2, 0)
    bpy.ops.mesh.primitive_torus_add(major_radius=0.26, minor_radius=0.012, major_segments=40, minor_segments=6)
    ring = bpy.context.object
    ring.data.materials.append(sig_m)
    ring.parent = sig
    hands = []
    for ln in (0.2, 0.14):
        pivot = empty("hand_pivot", (0, 0, 0), sig)
        box("clock_hand", (0.012, ln, 0.008), (0, ln / 2, 0), sig_m, line=0, parent=pivot)
        hands.append(pivot)
    for k in range(12):
        a = k * math.tau / 12
        tk = box("tick", (0.01, 0.04, 0.01), (math.cos(a) * 0.3, math.sin(a) * 0.3, 0), sig_m, line=0, parent=sig)
        tk.rotation_euler = (0, 0, a + math.pi / 2)
    S["sigil"], S["sigil_hands"] = sig, hands
    # FLASHBACK set (far away): the Warrior's own time stop - The Fall of the Physic - in purple
    fb_x = -90.0
    box("fb_floor", (30, 30, 0.2), (fb_x, 0, -0.1), mat_emit("fb_floor_m", (0.02, 0.0, 0.04), 1.0), line=0)
    S["fb_war"] = load_rig(os.path.join(glb_dir, "warrior.glb"), WAR, "WF_")
    purple = mat_emit("purple", (0.75, 0.45, 1.0), 10.0)
    fbr = empty("fb_ring_root", (fb_x, 0, 1.4))
    fbr.rotation_euler = (0, math.pi / 2, 0)
    bpy.ops.mesh.primitive_torus_add(major_radius=1.0, minor_radius=0.03, major_segments=48, minor_segments=6)
    fring = bpy.context.object
    fring.data.materials.append(purple)
    fring.parent = fbr
    for k in range(12):
        a = k * math.tau / 12
        tk = box("fb_tick", (0.02, 0.18, 0.02), (math.cos(a) * 1.15, math.sin(a) * 1.15, 0), purple, line=0, parent=fbr)
        tk.rotation_euler = (0, 0, a + math.pi / 2)
    fl = bpy.data.objects.new("fb_l", bpy.data.lights.new("fb_l", "POINT"))
    SC.collection.objects.link(fl)
    fl.location = (fb_x + 1.5, -1.0, 2.2)
    fl.data.color = (0.7, 0.4, 1.0)
    fl.data.energy = 900.0
    S["fb_ring"], S["fb_x"] = fbr, fb_x
    # KNOWLEDGE: streams of light pulled out of the frozen people into him (his time stop feeds on it)
    know_m = mat_emit("knowledge", (0.75, 0.92, 1.0), 9.0)
    S["streams"] = []
    for gi in range(len(S["guards"])):
        S["streams"].append([sphere("know", 0.028, (0, 0, -50), know_m, seg=6, rings=4) for _ in range(10)])
    # ---------- VFX ----------
    drops = []
    for i in range(700):
        p = (rng.uniform(-30, 22), rng.uniform(-9, 7), rng.uniform(0, 16))
        drops.append((p, (0.012, 0.012, 0.42)))
        drops.append(((p[0], p[1], p[2] + 16), (0.012, 0.012, 0.42)))
    rain_root = empty("rain_root")
    rain = merged_boxes("rain", drops, rainm)
    rain.parent = rain_root
    S["rain_root"] = rain_root
    # A lightning bolt in the sky (flashes at the start, then HANGS frozen)
    bolt_root = empty("bolt_root", (-4, 2, 0))
    pts = [Vector((0, 0, 30))]
    for i in range(9):
        pts.append(pts[-1] + Vector((rng.uniform(-1.6, 1.6), rng.uniform(-0.8, 0.8), -3.0)))
    for a, b in zip(pts, pts[1:]):
        seg = cyl("bolt", 0.09, (b - a).length, (a + b) / 2, bolt_m, line=0, seg=6, parent=bolt_root)
        seg.rotation_euler = (b - a).to_track_quat("Z", "Y").to_euler()
    S["bolt_root"] = bolt_root
    shock = sphere("shock", 1.0, (cx["arch"], 5.2, 1.2), mat_shell("shock_m", (0.6, 0.85, 1.0), 12.0), seg=32, rings=16)
    S["shock"] = shock
    spark = sphere("spark", 0.08, (0, 0, 0), mat_emit("spark_m", (1.0, 0.85, 0.55), 30.0), seg=10, rings=8)
    spark_l = bpy.data.objects.new("spark_l", bpy.data.lights.new("spark_l", "POINT"))
    SC.collection.objects.link(spark_l)
    spark_l.parent = spark
    spark_l.data.color = (1.0, 0.6, 0.3)
    S["spark"], S["spark_l"] = spark, spark_l
    # Fires: the square first, then the towers one after another
    flame_r = mat_emit("flame_r", (0.95, 0.18, 0.03), 3.5, alpha=0.85)
    flame_a = mat_emit("flame_a", (1.0, 0.45, 0.08), 5.0)
    flame_b = mat_emit("flame_b", (1.0, 0.82, 0.40), 7.0)
    smoke_m = mat_emit("smoke", (0.05, 0.04, 0.05), 1.0, alpha=0.75)
    fires = []

    def fire(loc, size, start, light=False):
        root = empty("fire", loc)
        for layer, (mat, rad, hgt, n) in enumerate(((flame_r, 0.55, 1.9, 6), (flame_a, 0.42, 1.6, 5), (flame_b, 0.26, 1.2, 3))):
            for k in range(n):
                a = k * math.tau / n + layer * 0.5
                bm = bmesh.new()
                bmesh.ops.create_cone(bm, cap_ends=True, segments=8, radius1=rad * size * 0.5, radius2=0.0, depth=hgt * size * rng.uniform(0.7, 1.2))
                f = obj_from_bm("flame", bm, mat, parent=root)
                f.location = (math.cos(a) * 0.3 * size * (1 - layer * 0.4), math.sin(a) * 0.3 * size * (1 - layer * 0.4), hgt * size * 0.45)
                f.rotation_euler = (rng.uniform(-0.25, 0.25), rng.uniform(-0.25, 0.25), 0)
        smokes = []
        for k in range(3):
            smokes.append(sphere("smoke", 0.9 * size, (rng.uniform(-0.5, 0.5) * size, rng.uniform(-0.5, 0.5) * size, 2.5 * size + k * 1.6 * size),
                                 smoke_m, seg=10, rings=6, parent=root))
        if light:
            l = bpy.data.objects.new("fire_l", bpy.data.lights.new("fire_l", "POINT"))
            SC.collection.objects.link(l)
            l.parent = root
            l.location = (0, 0, 1.5 * size)
            l.data.color = (1.0, 0.5, 0.18)
            l.data.energy = 0.0
            l["max"] = 900.0 * size
        else:
            l = None
        root.scale = (0, 0, 0)
        fires.append({"root": root, "start": start, "size": size, "light": l, "smokes": smokes, "seed": rng.random() * 10})

    fire((px, 0, 0.3), 2.6, T_RESUME, light=True)
    fire((px - 2.5, 1.8, 0), 1.6, T_RESUME + 0.15, light=True)
    fire((px - 2.0, -2.0, 0), 1.4, T_RESUME + 0.2)
    order = sorted(S["tower_tops"], key=lambda q: abs(q[0] - px))
    for i, (x, y, h) in enumerate(order[:18]):
        fire((x, y, h + 0.4), rng.uniform(1.4, 2.4), T_RESUME + 0.35 + i * 0.11, light=(i % 4 == 0))
        if i % 2 == 0:
            fire((x, y - 1.0 * (1 if y > 0 else -1), rng.uniform(2, h * 0.6)), 1.1, T_RESUME + 0.6 + i * 0.11)
    for i in range(4):
        fire((-12 + i * 1.5, 3.0, 4.6), 1.2, T_RESUME + 0.9 + i * 0.1)
    S["fires"] = fires
    blast = bpy.data.objects.new("blast_l", bpy.data.lights.new("blast_l", "POINT"))
    SC.collection.objects.link(blast)
    blast.location = (px, -1.0, 2.5)
    blast.data.color = (1.0, 0.65, 0.3)
    blast.data.energy = 0.0
    S["blast"] = blast
    embers = []
    for i in range(500):
        embers.append(((rng.uniform(-30, 30), rng.uniform(-14, 14), rng.uniform(0, 18)), (0.035, 0.035, 0.035)))
    em_root = empty("embers_root")
    em = merged_boxes("embers", embers, mat_emit("ember", (1.0, 0.55, 0.15), 12.0))
    em.parent = em_root
    S["embers"] = em_root
    for ob in SC.objects:
        if ob.type == "LIGHT" and ob.data.type == "POINT" and ob.name not in ("core_light", "blast_l"):
            ob.data.use_shadow = False
    S["blood_m"] = blood
    S["cx"] = cx
    return S


# ============================================================
# ANIMATION: one state per frame, keyframed (so motion blur works)
# ============================================================
def arch_state(t):
    """Where the Architect is / what he does at story time t (already on twos)."""
    x0, y0 = -12.0, 5.2
    if t < 10.5:
        return {"x": x0, "y": y0, "face": -math.pi / 2, "stand": 0.0, "head": ease(k01(t, 5.6, 6.8)), "walk": None, "arm": 0.0,
                "lean": 0.18 * (1.0 - k01(t, 5.6, 6.8))}
    if t < 13.0:
        st = ease(k01(t, 10.5, 11.4))
        wy = ease(k01(t, 11.4, 13.0))
        face = -math.pi / 2 + (math.pi / 2) * k01(t, 12.4, 13.0)
        return {"x": x0, "y": y0 - 4.6 * wy, "face": face, "stand": st, "head": 1.0, "walk": (t * 7.5 if wy > 0 and wy < 1 else None), "arm": 0.0, "lean": 0.0}
    if t < 19.0:
        x = x0 + (10.6 - x0) * k01(t, 13.0, 19.0)
        return {"x": x, "y": 0.6, "face": 0.0, "stand": 1.0, "head": 1.0, "walk": t * 7.5, "arm": 0.0, "lean": -0.04}
    arm = ease(k01(t, 19.4, 20.3)) * (1.0 - ease(k01(t, 23.0, 24.0)))
    return {"x": 10.6, "y": 0.6, "face": 0.0, "stand": 1.0, "head": 1.0, "walk": None, "arm": arm, "lean": 0.0}


def animate(S, frames):
    sc = SC
    arch = S["arch"]
    rng = random.Random(7)
    tear_dirs = {}
    for f in range(1, frames + 1):
        tf = (f - 1) / FPS                                             # FILM time
        seg = SEG_A <= tf < SEG_B                                      # The Extermination Point opening
        t = tf if tf < SEG_A else (SEG_A if seg else tf - OFF)         # OLD-film time (all the old cues use it)
        tt = twos(t)                                                   # On twos for the characters
        ts = twos(tf)
        frozen = T_FREEZE <= t < T_RESUME
        # --- scene-wide values (drivers read them) ---
        sc["freeze"] = ease(k01(t, T_FREEZE, T_FREEZE + 0.45)) * (1.0 - k01(t, T_RESUME, T_RESUME + 0.12))
        sc["core"] = 0.2 + 3.0 * ease(k01(t, 5.6, 7.4)) + (8.0 if 7.0 <= t < 7.7 else 0.0) + (1.5 if frozen else 0.0)
        sc.keyframe_insert('["freeze"]', frame=f)
        sc.keyframe_insert('["core"]', frame=f)
        S["core_light"].data.energy = 2.0 + 260.0 * ease(k01(t, 5.6, 7.4)) + (600.0 if 7.0 <= t < 7.7 else 0.0) + (60.0 if frozen else 0.0)
        S["core_light"].data.keyframe_insert("energy", frame=f)
        flash = 1.0 if 1.10 <= t < 1.22 or 1.30 <= t < 1.36 else 0.0
        S["moon"].data.energy = 1.6 + 18.0 * flash
        S["moon"].data.keyframe_insert("energy", frame=f)
        # --- rain: falls, HANGS while time is stopped, falls again ---
        rt = t if t < T_FREEZE else (T_FREEZE if t < T_RESUME else t - (T_RESUME - T_FREEZE))
        if seg or tf < SEG_A:
            rt = tf                                                    # (It keeps raining through the opening)
        S["rain_root"].location.z = -((rt * 14.0) % 16.0)
        S["rain_root"].keyframe_insert("location", frame=f)
        # --- the bolt: flashes at 1.1 s, and the one that struck at the freeze hangs in the sky ---
        vis = flash > 0 or (T_FREEZE - 0.15 <= t < T_RESUME)
        S["bolt_root"].scale = (1, 1, 1) if vis else (0, 0, 0)
        S["bolt_root"].keyframe_insert("scale", frame=f)
        # --- shockwave ---
        sk = k01(t, T_FREEZE - 0.05, T_FREEZE + 0.6)
        S["shock"].scale = (Vector((1, 1, 1)) * (0.2 + 45.0 * ease(sk))) if 0.0 < sk < 1.0 else Vector((0, 0, 0))
        S["shock"].keyframe_insert("scale", frame=f)
        # --- the Architect ---
        a = arch_state(tt)
        ac = arch_state(t)
        place(arch, ac["x"], ac["y"], a["face"])
        pose(arch, a["stand"], a["head"], a["lean"], a["walk"], a["arm"])
        arch["head"].rotation_euler.z = 0.0
        # ===== EXTERMINATION POINT (film 2.5 - 14.22): Code Part 876 -> ERROR 030 -> KILL -> he looks around ->
        # the Warrior across the street -> the memory of his time stop -> his own clock sigil =====
        red = 0.0
        sig = 0.0
        if seg:
            head_up = ease(k01(ts, 10.8, 11.4)) if ts < 12.0 else 1.0
            pose(arch, 0.0, head_up, 0.18 * (1.0 - head_up))
            yaw = 0.0
            if 10.8 <= ts < 12.0:                                      # He looks around: left, right, then straight across
                yaw = 0.7 * math.sin((ts - 10.8) / 1.2 * math.tau) * (1.0 - k01(ts, 11.6, 12.0))
            arch["head"].rotation_euler.z = yaw
            if 9.8 <= ts < 10.8:                                       # KILL KILL KILL - the body fights the cell
                j = random.Random(int(ts * 24))
                arch["hips"].location += Vector((j.uniform(-0.04, 0.04), j.uniform(-0.04, 0.04), j.uniform(-0.02, 0.02)))
                arch["hips"].rotation_euler.x = j.uniform(-0.08, 0.08)
            red = ease(k01(tf, 8.3, 8.6)) * (1.0 - k01(tf, 13.6, 13.8))
            # Madness-style: the world drains to hard GREY, only the green stays (sanity burning as fuel)
            sc["freeze"] = 0.45 * ease(k01(tf, 6.0, 7.0)) + 0.45 * red
            sc.keyframe_insert('["freeze"]', frame=f)
            sig = ease(k01(tf, 13.7, 14.0))
            sc["core"] = 0.3 + 1.2 * ease(k01(tf, 5.0, 8.0)) + 2.5 * sig
            sc.keyframe_insert('["core"]', frame=f)
            S["core_light"].data.energy = 5.0 + 90.0 * ease(k01(tf, 5.0, 8.0)) * (1.0 - red) + 220.0 * sig
            S["core_light"].data.keyframe_insert("energy", frame=f)
        flick = 0.65 + 0.35 * random.Random(f).random()
        S["core_red"].scale = Vector((1, 1, 1)) * (red * (1.0 + 0.3 * flick))
        S["visor_red"].scale = Vector((1, 1, 1)) * (ease(k01(tf, 7.0, 7.3)) * (1.0 - k01(tf, 13.6, 13.8)) if seg else 0.0)
        S["red_l"].data.energy = 120.0 * red * flick
        S["sigil"].scale = Vector((1, 1, 1)) * (sig if tf < SEG_B + 0.3 else 0.0)
        for k, hp in enumerate(S["sigil_hands"]):
            hp.rotation_euler.z = -tf * (9.0 if k == 0 else 2.2)
            hp.keyframe_insert("rotation_euler", frame=f)
        for ob in (S["core_red"], S["visor_red"], S["sigil"]):
            ob.keyframe_insert("scale", frame=f)
        S["red_l"].data.keyframe_insert("energy", frame=f)
        # The flashback: the Warrior snaps his fingers - THE FALL OF THE PHYSIC - a purple wave
        place(S["fb_war"], S["fb_x"], 0, 0.0)
        pose(S["fb_war"], 1.0, 1.0, -0.05, None, ease(k01(ts, 13.0, 13.25)))
        S["fb_ring"].scale = Vector((1, 1, 1)) * (0.3 + 4.0 * ease(k01(tf, 13.25, 13.7)))
        S["fb_ring"].keyframe_insert("scale", frame=f)
        for nm, ob in S["fb_war"].items():
            ob.keyframe_insert("location", frame=f)
            ob.keyframe_insert("rotation_euler", frame=f)
        # --- his bars burst outward at 10.8 s and hang in the air (fall when time is back) ---
        for b, bar in enumerate(S["bars"]["arch"]):
            br = random.Random(b * 97 + 5)
            burst = ease(k01(t, 10.8, 11.1))
            after = max(0.0, t - T_RESUME)
            d = Vector(((b - 3) * br.uniform(0.25, 0.45), -br.uniform(1.4, 2.6), br.uniform(0.6, 1.6)))
            base = Vector((S["cx"]["arch"] - 1.1 + b * 0.366, 3.45, 1.65))
            p = base + d * burst
            p.z = max(0.1, p.z - after * after * 4.9)
            bar.location = p
            bar.rotation_euler = (burst * br.uniform(-1.2, 1.2) + after * 2, burst * br.uniform(-0.8, 0.8), burst * br.uniform(-0.6, 0.6))
            bar.keyframe_insert("location", frame=f)
            bar.keyframe_insert("rotation_euler", frame=f)
        # --- the other two prisoners (frozen with the world) ---
        place(S["war"], S["cx"]["war"], -5.6, math.pi / 2)              # Across the street, out cold
        pose(S["war"], 0.0, 0.0, 0.5)
        place(S["nl"], S["cx"]["nl"], 4.3, -math.pi / 2)
        pose(S["nl"], 1.0, 1.0, 0.0, None, 0.0)
        # --- the guards: patrol, FREEZE mid-step, lose limbs as he passes, collapse when time comes back ---
        gt = min(tt, T_FREEZE)
        for gi, g in enumerate(S["guards"]):
            rig = g["rig"]
            if g.get("laugh"):
                gx = g["x0"]
                place(rig, gx, g["y"], math.pi / 2)                       # Faces the Architect's cell
                lt = ts if tf < SEG_B else SEG_B                          # Laughs until time stops (then frozen)
                if tt < T_RESUME:
                    bob = abs(math.sin(lt * 13.0))
                    pose(rig, 1.0, 1.0, -0.18 - 0.08 * bob, None, 0.0)
                    rig["head"].rotation_euler.y = -0.45 - 0.15 * bob     # Head thrown back
                    rig["hips"].location.z += 0.03 * bob
                    rig["sh_f"].rotation_euler = (-0.2, -1.5, 0)          # Pointing at the cell
                    rig["sh_n"].rotation_euler = (0.5, -0.3, 0)           # Hand on his belly
                    rig["el_n"].rotation_euler.y = -1.6
            else:
                gx = g["x0"] + 0.25 * (T_FREEZE - gt)                     # (x0 = where it stands when time stops)
                place(rig, gx, g["y"], math.pi)
                if tt < T_RESUME:
                    pose(rig, 1.0, 1.0, 0.0, gt * 5.5 + g["phase"], 0.0)
            # Tear: when the Architect reaches this guard
            reach = (a["y"] < g["y"] + 0.9) if g.get("laugh") else (a["x"] >= gx - 0.7)
            if g["torn"] is None and frozen and reach:
                g["torn"] = t
                limbs = ["sh_n", "sh_f"] if gi % 2 == 0 else ["sh_f", "hip_n"]
                g["limbs"] = limbs
                for li, ln in enumerate(limbs):
                    tear_dirs[(gi, ln)] = Vector((rng.uniform(-0.3, 0.6), (-1 if ln.endswith("n") else 1) * rng.uniform(0.5, 0.9), rng.uniform(0.3, 0.8)))
                    base = Vector(rig[ln]["base_loc"])
                    for b in range(7):                                     # Blood beads hanging in the air
                        bead = sphere("bead", rng.uniform(0.02, 0.05), base, S["blood_m"], seg=8, rings=6, parent=rig["hips"])
                        bead["off"] = tuple(tear_dirs[(gi, ln)] * rng.uniform(0.2, 0.9) + Vector((rng.uniform(-0.15, 0.15), rng.uniform(-0.15, 0.15), rng.uniform(-0.1, 0.2))))
                        bead["base"] = tuple(base)
                        bead.scale = (0, 0, 0)
                        bead.keyframe_insert("scale", frame=max(1, f - 1))
                        g["beads"].append(bead)
            if g["torn"] is not None:
                since = t - g["torn"]
                after = max(0.0, t - T_RESUME)
                pop = ease(k01(since, 0.0, 0.3))
                for ln in g["limbs"]:
                    d = tear_dirs[(gi, ln)]
                    base = Vector(rig[ln]["base_loc"])
                    p = base + d * 0.55 * pop
                    fall = min(after * after * 4.9, p.z + rig["hips"].location.z - 0.15)
                    rig[ln].location = p + Vector((d.x * after * 1.2, d.y * after * 1.2, -fall))
                    rig[ln].rotation_euler = (d.y * 1.6 * pop + after * 3.0, d.x * 1.2 * pop + after * 2.0, 0)
                    rig[ln].keyframe_insert("location", frame=f)
                    rig[ln].keyframe_insert("rotation_euler", frame=f)
                for bead in g["beads"]:
                    off = Vector(bead["off"])
                    pb = Vector(bead["base"]) + off * pop
                    fall = min(after * after * 4.9, pb.z + rig["hips"].location.z - 0.03)
                    bead.location = pb + Vector((0, 0, -fall))
                    bead.scale = (1, 1, 1)
                    bead.keyframe_insert("location", frame=f)
                    bead.keyframe_insert("scale", frame=f)
            # KNOWLEDGE drains out of the frozen guard into him: the longer, the more
            headp = Vector((gx, g["y"], 2.05))
            core = Vector((ac["x"], ac["y"], 1.55 if a["stand"] > 0.5 else 1.18))
            amount = k01(t, T_FREEZE + 0.5, T_RESUME - 1.0) if frozen else 0.0
            for k, mote in enumerate(S["streams"][gi]):
                if amount <= 0.0 or k >= int(2 + amount * 9):
                    mote.location = (0, 0, -50)
                else:
                    u = (tf * 0.55 + k / 10.0) % 1.0
                    side = Vector((0, 0, 0.35 * math.sin(u * math.pi) + 0.08 * math.sin(tf * 9 + k)))
                    mote.location = headp.lerp(core, u) + side
                mote.keyframe_insert("location", frame=f)
            if tt >= T_RESUME:                                          # Time is back: they drop
                c = ease(k01(tt, T_RESUME, T_RESUME + 0.5))
                rig["root"].rotation_euler.y = -1.45 * c
                rig["hips"].location.z = 0.95 - 0.1 * c
            for nm in ("root", "hips", "head", "hip_n", "hip_f", "knee_n", "knee_f", "sh_n", "sh_f", "el_n", "el_f"):
                if g["torn"] is not None and nm in g.get("limbs", []):
                    continue
                rig[nm].keyframe_insert("location", frame=f)
                rig[nm].keyframe_insert("rotation_euler", frame=f)
        for rig in (arch, S["war"], S["nl"]):
            for nm, ob in rig.items():
                ob.keyframe_insert("location", frame=f)
                ob.keyframe_insert("rotation_euler", frame=f)
        # --- the spark in his raised hand, then the blast ---
        hand = Vector((a["x"] + 0.75 * a["arm"] + 0.1, a["y"] - 0.48, 0.95 + 0.8 + 0.45 * a["arm"]))
        sp = ease(k01(t, 20.2, 21.4))
        S["spark"].location = hand + Vector((0.35, 0, 0.0))
        S["spark"].scale = (Vector((1, 1, 1)) * (0.3 + 2.5 * sp)) if 20.2 <= t < T_RESUME + 0.1 else Vector((0, 0, 0))
        S["spark_l"].data.energy = 400.0 * sp if t < T_RESUME + 0.1 else 0.0
        S["spark"].keyframe_insert("location", frame=f)
        S["spark"].keyframe_insert("scale", frame=f)
        S["spark_l"].data.keyframe_insert("energy", frame=f)
        bl = k01(t, T_RESUME, T_RESUME + 0.1) * (1.0 - k01(t, T_RESUME + 0.1, T_RESUME + 1.6))
        S["blast"].data.energy = 60000.0 * bl
        S["blast"].data.keyframe_insert("energy", frame=f)
        # --- fires (flicker on twos) ---
        for fi in S["fires"]:
            g = ease(k01(t, fi["start"], fi["start"] + 0.45))
            fl = 1.0 + 0.10 * math.sin(tt * 17.0 + fi["seed"]) + 0.06 * math.sin(tt * 29.0 + fi["seed"] * 3)
            fi["root"].scale = Vector((1.0, 1.0, fl)) * g * (1.4 - 0.4 * k01(t, fi["start"] + 0.2, fi["start"] + 0.7))
            fi["root"].keyframe_insert("scale", frame=f)
            for si, s in enumerate(fi["smokes"]):
                s.location.z = (2.5 + si * 1.6 + (t - fi["start"]) * 1.2 % 4.0) * fi["size"] if t > fi["start"] else s.location.z
                s.keyframe_insert("location", frame=f)
            if fi["light"] is not None:
                fi["light"].data.energy = fi["light"]["max"] * g * fl
                fi["light"].data.keyframe_insert("energy", frame=f)
        S["embers"].location = (math.sin(t * 0.7) * 0.6, 0, max(0.0, t - T_RESUME) * 1.8 - 4.0)
        S["embers"].scale = (1, 1, 1) if t >= T_RESUME + 0.2 else (0, 0, 0)
        S["embers"].keyframe_insert("location", frame=f)
        S["embers"].keyframe_insert("scale", frame=f)
    # Characters move ON TWOS: hold each pose (constant interpolation); everything else linear
    for ob in bpy.data.objects:
        ad = ob.animation_data
        if ad is None or ad.action is None:
            continue
        constant = ("rig_" in ob.name and not ob.name.endswith("rig_root")) or ob.name.startswith("bead")
        _set_interp(ad.action, "CONSTANT" if constant else "LINEAR")


def _set_interp(action, mode):
    curves = []
    if hasattr(action, "fcurves") and len(action.fcurves) > 0:
        curves = list(action.fcurves)
    else:                                                              # Blender 5: layered actions
        for layer in getattr(action, "layers", []):
            for strip in layer.strips:
                for bag in strip.channelbags:
                    curves.extend(bag.fcurves)
    for fc in curves:
        for kp in fc.keyframe_points:
            kp.interpolation = mode


# ============================================================
# CAMERAS (one per shot, switched with timeline markers - no motion-blur smear across cuts)
# ============================================================
def cameras(S, frames):
    shots = []

    def shot(name, t0, t1, path, focus=None, fstop=2.0, shake=0.0, toff=0.0):
        cam = bpy.data.objects.new(name, bpy.data.cameras.new(name))
        SC.collection.objects.link(cam)
        cam.data.lens_unit = "MILLIMETERS"
        cam.data.sensor_width = 36
        cam.data.clip_start = 0.02
        if focus is not None:
            cam.data.dof.use_dof = True
            cam.data.dof.aperture_fstop = fstop
        f0 = int((t0 + toff) * FPS) + 1
        f1 = min(int((t1 + toff) * FPS) + 1, frames)
        rng = random.Random(hash(name) & 0xffff)
        cam["lens0"] = path(0.0, t0)[2]
        cam["t0"], cam["t1"] = t0 + toff, t1 + toff
        for f in range(max(1, f0 - 1), min(frames, f1 + 1) + 1):
            t = (f - 1) / FPS - toff
            u = k01(t, t0, t1)
            pos, look, ln = path(u, t)
            if shake > 0:
                pos = pos + Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1))) * shake
            cam.location = pos
            cam.rotation_euler = (look - pos).to_track_quat("-Z", "Y").to_euler()
            cam.data.lens = ln
            cam.keyframe_insert("location", frame=f)
            cam.keyframe_insert("rotation_euler", frame=f)
            cam.data.keyframe_insert("lens", frame=f)
            if focus is not None:
                cam.data.dof.focus_distance = focus(u, t, pos)
                cam.data.keyframe_insert("dof.focus_distance", frame=f)
        m = SC.timeline_markers.new(name, frame=f0)
        m.camera = cam
        shots.append(cam)
        if SC.camera is None:
            SC.camera = cam
        return cam

    V = Vector
    ax, ay = -12.0, 5.2

    def arch_pos(t):
        a = arch_state(t)
        return V((a["x"], a["y"], 0.0))

    # 1. Halcyon in the rain (crane down)
    shot("C1", 0.0, 2.5, lambda u, t: (V((-36, -32, 24)).lerp(V((-28, -21, 13)), ease(u)), V((-6, 4, 4)).lerp(V((-11, 4, 2.6)), ease(u)), 24))
    # ===== EXTERMINATION POINT (film time) =====
    S_ = S
    gl = V((-10.9, 2.3, 1.75))
    # 2. Over his shoulder from inside the cell: the guard outside LAUGHS at them
    shot("E2", 2.5, 5.0, lambda u, t: (V((ax + 0.85, 6.3, 1.95)).lerp(V((ax + 0.95, 6.15, 1.9)), ease(u)), gl.lerp(gl + V((0, 0, -0.1)), u), 40),
         focus=lambda u, t, p: (p - gl).length, fstop=2.8)
    # 3. His bowed head through the bars - "CODE PART 876" boots
    shot("E3", 5.0, 6.6, lambda u, t: (V((ax + 0.18, 2.95, 1.25)).lerp(V((ax + 0.18, 3.15, 1.3)), ease(u)), V((ax, ay - 0.2, 1.5)), 42),
         focus=lambda u, t, p: (p - V((ax, ay - 0.2, 1.5))).length, fstop=2.0)
    # 4. Extreme close on the visor: the system feed, the green scan
    shot("E4", 6.6, 8.4, lambda u, t: (V((ax + 0.5, 3.95, 1.5)).lerp(V((ax + 0.4, 4.1, 1.52)), ease(u)), V((ax, ay - 0.25, 1.52)), 50), shake=0.004)
    # 5. ERROR 030 (medium, low, through the bars)
    shot("E5", 8.4, 9.8, lambda u, t: (V((ax + 0.25, 2.6, 0.9)), V((ax, ay, 1.3)), 30), shake=0.012)
    # 6. KILL - the green core, the body fighting the cell
    shot("E6", 9.8, 10.8, lambda u, t: (V((ax + 0.3, 3.85, 1.2)), V((ax, ay - 0.3, 1.25)), 40), shake=0.022)
    # 7. Still trapped - he looks around
    shot("E7", 10.8, 12.0, lambda u, t: (V((ax + 0.18, 2.6, 1.4)), V((ax, ay - 0.1, 1.55)), 40))
    # 8. What he sees: the Warrior, in the cell across the street
    shot("E8", 12.0, 13.0, lambda u, t: (V((ax + 0.12, ay + 0.2, 1.78)).lerp(V((ax + 0.1, ay - 0.2, 1.74)), ease(u)), V((-12, -5.6, 0.95)), 45),
         focus=lambda u, t, p: (p - V((-12, -5.6, 1.0))).length, fstop=2.4)
    # 9. The memory: the Warrior's time stop, The Fall of the Physic (purple)
    fbx = S_["fb_x"]
    shot("E9", 13.0, 13.7, lambda u, t: (V((fbx + 3.4, -2.4, 1.3)).lerp(V((fbx + 2.8, -2.0, 1.4)), ease(u)), V((fbx, 0, 1.45)), 35))
    # 10. His own: the clock sigil forms on the core
    shot("E10", 13.7, SEG_B, lambda u, t: (V((ax + 0.18, 3.25, 1.3)).lerp(V((ax + 0.18, 3.6, 1.28)), ease(u)), V((ax, ay - 0.3, 1.3)), 45), shake=0.004)
    # 4b. IMPACT FRAME: him, medium shot through the bars from low down (inverted by the compositor)
    shot("C4b", 7.62, T_FREEZE, lambda u, t: (V((ax + 0.45, 2.9, 0.85)), V((ax, ay, 1.45)), 40), toff=OFF)
    shot("C5", T_FREEZE, 10.5, lambda u, t: (V((-14.6, -2.6, 1.0)).lerp(V((-13.8, -2.2, 1.5)), ease(u)), V((ax, 4.6, 1.8)).lerp(V((ax, 4.2, 2.6)), ease(u)), 26), toff=OFF)
    # 6. The bars blast off and hang; he stands and steps out (low angle)
    shot("C6", 10.5, 13.0, lambda u, t: (V((ax - 1.6, 0.9, 0.3)).lerp(V((ax - 1.2, -0.6, 0.45)), ease(u)), V((ax, 3.6, 1.7)).lerp(arch_pos(t) + V((0, 0, 1.5)), ease(k01(u, 0.4, 1.0))), 22), toff=OFF)
    # 7. Tracking beside him past the first frozen guards
    shot("C7", 13.0, 15.4, lambda u, t: (arch_pos(t) + V((-2.2, -2.9, 1.5)), arch_pos(t) + V((1.8, 0.4, 1.3)), 32),
         focus=lambda u, t, p: (p - (arch_pos(t) + V((0, 0, 1.3)))).length, fstop=2.8, toff=OFF)
    # 8. Bullet time: orbit a frozen guard as its limbs come off
    g3 = V((-1.5, 1.2, 0))

    def orbit(u, t):
        ang = -2.2 + 2.6 * ease(u)
        return (g3 + V((math.cos(ang) * 3.4, math.sin(ang) * 3.4, 1.2 + 0.4 * u)), g3 + V((0, 0, 1.2)), 30)
    shot("C8", 15.4, 17.4, orbit, focus=lambda u, t, p: (p - (g3 + V((0, 0, 1.2)))).length, fstop=2.0, toff=OFF)
    # 9. From ahead: he walks at the camera, the maimed guards hang behind him
    shot("C9", 17.4, 19.2, lambda u, t: (arch_pos(t) + V((5.2 - 1.0 * u, -1.3, 1.1)), arch_pos(t) + V((0, 0.2, 1.45)), 40),
         focus=lambda u, t, p: (p - (arch_pos(t) + V((0, 0, 1.4)))).length, fstop=1.6, toff=OFF)
    # 10. Over his shoulder at the Storm's pillar; the hand comes up; the spark
    shot("C10", 19.2, T_RESUME, lambda u, t: (V((10.2, -4.2, 1.2)).lerp(V((10.9, -2.9, 1.55)), ease(u)), V((12.0, 0.3, 3.4)).lerp(V((11.5, 0.2, 2.0)), ease(k01(u, 0.3, 0.8))), 26),
         focus=lambda u, t, p: (p - V((11.2, 0.3, 1.9))).length, fstop=2.4, toff=OFF)
    # 11. Time comes back: the blast, then the camera cranes up over burning Halcyon
    shot("C11", T_RESUME, LENGTH - OFF, lambda u, t: (V((4.0, -6.2, 1.5)).lerp(V((1.5, -5.5, 21.0)), ease(k01(u, 0.15, 1.0))), V((11.5, 0, 2.0)).lerp(V((15, 6, 2.0)), ease(k01(u, 0.15, 1.0))), 26 - 4 * u),
         shake=0.02, toff=OFF)
    overlays(S, shots, frames)
    return shots


# ============================================================
# THE GREEN SYSTEM FEED (Extermination Point) - text on the camera, like Madness's red terminal but green
# ============================================================
FEED = [  # [film t0, t1, text, x (-1..1), y (-1..1), size, align, blink]
    [6.0, 8.4, "> CODE PART 876", -0.92, 0.80, 0.045, "LEFT", False],
    [6.4, 8.4, "> LAST EXPERIENCE // FINISHING MECHANISM", -0.92, 0.70, 0.032, "LEFT", False],
    [6.9, 8.4, "> EXTERMINATION POINT ........ ENGAGED", -0.92, 0.61, 0.032, "LEFT", False],
    [7.3, 8.4, "> WAR MECHANISMS ............. ONLINE", -0.92, 0.52, 0.032, "LEFT", False],
    [7.6, 8.4, "> ENERGY GENERATORS .......... OUTPUT", -0.92, 0.43, 0.032, "LEFT", False],
    [7.9, 8.4, "> CORE LOAD ................... 340%", -0.92, 0.34, 0.032, "LEFT", False],
    [8.15, 8.4, "> MODES FOUND: 0", -0.92, 0.25, 0.04, "LEFT", True],
    [8.4, 9.8, "ERROR 030", 0.0, 0.08, 0.16, "CENTER", True],
    [8.6, 9.8, "LACK OF MODES  //  DEPLETING SANITY", 0.0, -0.16, 0.045, "CENTER", False],
    [8.8, 9.15, "SANITY  64%", 0.0, -0.32, 0.05, "CENTER", False],
    [9.15, 9.5, "SANITY  38%", 0.0, -0.32, 0.05, "CENTER", False],
    [9.5, 9.8, "SANITY  11%", 0.0, -0.32, 0.05, "CENTER", True],
    [12.35, 13.0, "> REFERENCE FOUND:  THE FALL OF THE PHYSIC", -0.92, -0.80, 0.034, "LEFT", False],
    [13.72, SEG_B, "> INPUT OF ALL GODS  //  TIME STOP (FED ON KNOWLEDGE)", -0.92, -0.80, 0.034, "LEFT", False],
]


def overlays(S, shots, frames):
    try:
        font = bpy.data.fonts.load("C:/Windows/Fonts/consola.ttf")       # A terminal font (Consolas)
    except Exception:
        font = None
    green = mat_emit("feed", (0.25, 1.0, 0.4), 6.0)
    rng = random.Random(876)
    items = [list(x) for x in FEED]
    for k in range(12):                                                # KILL KILL KILL
        items.append([9.8 + rng.uniform(0.0, 0.5), 10.8, "KILL", rng.uniform(-0.8, 0.8), rng.uniform(-0.75, 0.75), rng.uniform(0.06, 0.2), "CENTER", True])
    items.append([10.0, 10.8, "K  I  L  L", 0.0, 0.0, 0.18, "CENTER", True])
    for k in range(10):                                                # Hex garbage down the right side
        hexs = " ".join("%04X" % rng.randint(0, 65535) for _ in range(4))
        items.append([6.2 + k * 0.12, 9.8, hexs, 0.55, 0.85 - k * 0.07, 0.026, "LEFT", False])
    for it in items:
        t0, t1, text, nx, ny, size, align, blink = it
        for cam in shots:
            a, b = max(t0, cam["t0"]), min(t1, cam["t1"])
            if a >= b:
                continue
            hw = 18.0 / float(cam["lens0"])                            # Half the view width at 1 m
            cu = bpy.data.curves.new("feed", "FONT")
            cu.body = text
            dist = 0.07
            cu.size = size * hw * dist
            cu.align_x = align
            cu.align_y = "CENTER"
            if font:
                cu.font = font
            ob = bpy.data.objects.new("feed", cu)
            SC.collection.objects.link(ob)
            ob.data.materials.append(green)
            ob.parent = cam
            ob.location = (nx * hw * dist, ny * hw * H / W * dist, -dist)
            fa, fb = int(a * FPS) + 1, int(b * FPS) + 1
            for f in range(max(1, fa - 1), min(frames, fb + 1) + 1):
                on = fa <= f < fb and (not blink or random.Random(f * 7 + hash(text)).random() < 0.72)
                ob.scale = (1, 1, 1) if on else (0, 0, 0)
                ob.keyframe_insert("scale", frame=f)
            if ob.animation_data and ob.animation_data.action:
                _set_interp(ob.animation_data.action, "CONSTANT")


# ============================================================
# COMPOSITOR: bloom, grade, chromatic aberration, vignette, impact frames, fade
# ============================================================
def compositor(frames):
    ng = bpy.data.node_groups.new("mappa", "CompositorNodeTree")
    SC.compositing_node_group = ng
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
    cb.inputs["Color Lift"].default_value = (0.94, 1.0, 1.06, 1)      # Teal shadows
    cb.inputs["Color Gain"].default_value = (1.06, 1.0, 0.93, 1)      # Warm highlights
    cb.inputs["Color Gamma"].default_value = (1.0, 1.0, 1.02, 1)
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
    _sock(vig.inputs, "Factor_Float").default_value = 1.0
    L(ld.outputs["Image"], _sock(vig.inputs, "A_Color"))
    lift = N("ShaderNodeMix")                                          # Vignette: 55 % dark at the edges
    lift.data_type = "RGBA"
    _sock(lift.inputs, "A_Color").default_value = (0.45, 0.45, 0.5, 1)
    _sock(lift.inputs, "B_Color").default_value = (1, 1, 1, 1)
    L(bl.outputs[0], _sock(lift.inputs, "Factor_Float"))
    L(_sock(lift.outputs, "Result_Color"), _sock(vig.inputs, "B_Color"))
    imp_hs = N("CompositorNodeHueSat")                                 # IMPACT FRAMES: hard black / white...
    L(_sock(vig.outputs, "Result_Color"), imp_hs.inputs["Image"])
    imp_bc = N("CompositorNodeBrightContrast")
    L(imp_hs.outputs[0], imp_bc.inputs["Image"])
    inv = N("CompositorNodeInvert")                                    # ...then (some of them) inverted
    L(imp_bc.outputs[0], inv.inputs["Color"])
    fade = N("ShaderNodeMix")
    fade.data_type = "RGBA"
    _sock(fade.inputs, "B_Color").default_value = (0, 0, 0, 1)
    L(inv.outputs[0], _sock(fade.inputs, "A_Color"))
    out = N("NodeGroupOutput")
    ng.interface.new_socket("Image", in_out="OUTPUT", socket_type="NodeSocketColor")
    O = OFF
    impact = [(7.62 + O, 7.80 + O), (T_RESUME - 0.20 + O, T_RESUME + O),
              (8.4, 8.49, "inv"), (9.9, 9.99), (10.3, 10.38, "inv"), (10.6, 10.68), (13.25, 13.33, "inv"),
              (10.8 + O, 10.92 + O, "inv"), (13.7 + O, 13.78 + O), (14.8 + O, 14.88 + O, "inv"), (15.6 + O, 15.7 + O),
              (17.0 + O, 17.08 + O, "inv"), (18.0 + O, 18.08 + O), (20.2 + O, 20.28 + O, "inv"), (T_RESUME + 0.12 + O, T_RESUME + 0.2 + O, "inv")]
    # Grain (Extermination Point): noise mixed over the picture
    nz = N("ShaderNodeTexNoise")
    try:
        nz.noise_dimensions = "4D"                                     # (W animates the grain)
    except Exception:
        pass
    nz.inputs["Scale"].default_value = 900.0
    nz.inputs["Detail"].default_value = 0.0
    grain = N("ShaderNodeMix")
    grain.data_type = "RGBA"
    grain.blend_type = "OVERLAY"
    L(fade.outputs[2] if False else _sock(fade.outputs, "Result_Color"), _sock(grain.inputs, "A_Color"))
    L(nz.outputs["Color"], _sock(grain.inputs, "B_Color"))
    L(_sock(grain.outputs, "Result_Color"), out.inputs[0])
    for f in range(1, frames + 1):
        t = (f - 1) / FPS
        cur = [im for im in impact if im[0] <= t < im[1]]
        hit = bool(cur)
        inv.inputs["Fac"].default_value = 1.0 if (hit and len(cur[0]) > 2) else 0.0
        imp_hs.inputs["Saturation"].default_value = 0.0 if hit else 1.0
        imp_bc.inputs["Contrast"].default_value = 100.0 if hit else 0.0
        imp_bc.inputs["Brightness"].default_value = 18.0 if hit else 0.0
        _sock(fade.inputs, "Factor_Float").default_value = max(1.0 - k01(t, 0.0, 0.5), k01(t, LENGTH - 0.7, LENGTH))
        ep = 6.0 <= t < SEG_B - 0.5                                    # The green Madness-style corruption
        g = random.Random(f * 13)
        glitch = ep and t >= 8.4 and g.random() < 0.12
        nz.inputs["W"].default_value = f * 0.37
        _sock(grain.inputs, "Factor_Float").default_value = 0.22 if ep else 0.04
        ld.inputs["Dispersion"].default_value = (0.06 + (0.2 if g.random() < 0.15 else 0.0)) if ep else 0.018
        if glitch:
            inv.inputs["Fac"].default_value = 1.0
            imp_hs.inputs["Saturation"].default_value = 0.0
            imp_bc.inputs["Contrast"].default_value = 60.0
        imp_bc.inputs["Brightness"].default_value += (g.uniform(-6.0, 4.0) if ep else 0.0)
        for s2 in (nz.inputs["W"], _sock(grain.inputs, "Factor_Float"), ld.inputs["Dispersion"]):
            s2.keyframe_insert("default_value", frame=f)
        for s in (inv.inputs["Fac"], imp_hs.inputs["Saturation"], imp_bc.inputs["Contrast"], imp_bc.inputs["Brightness"], _sock(fade.inputs, "Factor_Float")):
            s.keyframe_insert("default_value", frame=f)
    if ng.animation_data and ng.animation_data.action:
        _set_interp(ng.animation_data.action, "CONSTANT")


# ============================================================
# MAIN
# ============================================================
def main():
    argv = sys.argv[sys.argv.index("--") + 1:]
    glb_dir = os.path.abspath(argv[0])
    out_dir = os.path.abspath(argv[1])
    preview = len(argv) > 2 and argv[2] == "preview"
    os.makedirs(os.path.join(out_dir, "frames"), exist_ok=True)
    frames = int(LENGTH * FPS)
    S = build(glb_dir)
    animate(S, frames)
    cameras(S, frames)
    compositor(frames)
    r = SC.render
    r.engine = "BLENDER_EEVEE"
    r.resolution_x, r.resolution_y = W, H
    r.resolution_percentage = 50 if preview else 100
    r.fps = FPS
    r.use_motion_blur = True
    if hasattr(r, "motion_blur_shutter"):
        r.motion_blur_shutter = 0.5
    SC.eevee.taa_render_samples = 8 if preview else 24
    SC.eevee.use_shadows = True
    SC.eevee.volumetric_tile_size = "8"
    SC.eevee.use_volumetric_shadows = True
    SC.view_settings.view_transform = "Standard"
    SC.frame_start, SC.frame_end = 1, frames
    if preview:
        for t in (3.5, 5.8, 7.6, 8.2, 9.0, 10.3, 11.3, 12.5, 13.4, 13.95, 15.4, 18.3, 22.8, 27.1, 28.6, 31.0):
            f = int(t * FPS) + 1
            SC.frame_set(f)
            r.filepath = os.path.join(out_dir, "preview_%05.2f.png" % t)
            bpy.ops.render.render(write_still=True)
            print("MAPPA preview", t, SC.camera.name, tuple(round(v, 2) for v in SC.camera.location))
            if os.environ.get("MAPPA_RAY"):
                dg = bpy.context.evaluated_depsgraph_get()
                cam = SC.camera
                fwd = cam.matrix_world.to_quaternion() @ Vector((0, 0, -1))
                for dx in (-0.3, 0.0, 0.3):
                    d = (cam.matrix_world.to_quaternion() @ Vector((dx, 0, -1))).normalized()
                    hit, loc, nor, idx, ob, mt = SC.ray_cast(dg, cam.matrix_world.translation, d)
                    print("   RAY", dx, ob.name if ob else None, tuple(round(v, 1) for v in loc) if hit else "")
        return
    r.image_settings.file_format = "PNG"
    r.filepath = os.path.join(out_dir, "frames", "f_")
    bpy.ops.render.render(animation=True)
    print("MAPPA frames done:", frames)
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
            vs.render.ffmpeg.video_bitrate = 3000                     # (~12 MB for the web build)
        vs.render.filepath = os.path.join(out_dir, "ls_timestop." + ext)
        with bpy.context.temp_override(scene=vs):
            bpy.ops.render.render(animation=True, scene=vs.name)
        print("MAPPA video:", vs.render.filepath)


if __name__ == "__main__":                                         # (Other films import this file as a toolkit)
    main()
