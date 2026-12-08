"""Pour or Lose! [1v1] - glass, bottle and duel table, mock-up variant B: "blocky toy, matches the v6 chairs".

Same box-built language as build_chairs_v6.py: crisp small bevels (0.015-0.05, 1 seg), flat bright colour blocks,
trims 0.02-0.05 proud. Octagonal (8 flat facets, flats facing +-X/+-Y) tumbler and bottle; slab-built table.

Contract (assets/models/_variants/BRIEF.md), unchanged from v5:
- Glass part bbox 1.06 x 1.06 x 1.48 (apothem 0.53 at the rim), origin bottom centre; Liquid r 0.42, base 0.205, full 1.16;
- Bottle part z 0-2.0, bbox 1.2 x 1.2 (apothem 0.60), origin = grip 0.62 up; Liquid r 0.535, base 0.12, full 1.0;
- DuelTable bbox 10.5 x 5.5, top 3.60, knee room on +Y, legs at x +-4.4 / y +-1.9; Divider at X = 0, <= 0.6 x 0.6.

Run headless:  blender -b --factory-startup --python build.py
Writes into THIS folder only: <name>.fbx, glb/, previews/, _build/stats.json, review/scene_game.png, review/closeup.png.
"""
import os, math

HERE = os.path.dirname(os.path.abspath(globals().get("__file__")))
BUILD = os.path.normpath(os.path.join(HERE, "..", "..", "_build"))
import bpy
for o in list(bpy.data.objects):                     # factory cube / light / camera
    bpy.data.objects.remove(o, do_unlink=True)

LIB = os.path.join(BUILD, "build_models.py")
ns = {"__name__": "pol_lib", "__file__": LIB}
exec(compile(open(LIB, encoding="utf-8").read(), LIB, "exec"), ns)
ns["ROOT"] = HERE
ns["REVIEW"] = os.path.join(HERE, "review")
os.makedirs(os.path.join(HERE, "_build"), exist_ok=True)
V6 = os.path.join(BUILD, "build_chairs_v6.py")
v6 = {"__name__": "pol_v6", "__file__": V6, "POL_RUN_V6": False}          # reuse BB / bx / mbx, build no chairs
exec(compile(open(V6, encoding="utf-8").read(), V6, "exec"), v6)
B, Vector, origin, paint_top = ns["B"], ns["Vector"], ns["origin"], ns["paint_top"]
BB, bx, mbx = v6["BB"], v6["bx"], v6["mbx"]
lc = ns["lc"]

LIQ = "#D6D6D6"                     # near-white; MeshPart.Color tints it per drink
TINT, RIMC, FOOTC = "#BFE6FF", "#F4FBFF", "#7CC8FF"
K = 1 / math.cos(math.radians(22.5))  # apothem -> circumradius of the octagon


def olathe(t, prof, col, w=None, seg=None):
    """Octagonal lathe: prof = [(apothem, z)], flats face +-X / +-Y. a == 0 ends are poles; with no poles the profile
    is a closed loop (a ring)."""
    bm = t.bm
    def fn():
        rings = []
        for a, z in prof:
            if a < 1e-6: rings.append([bm.verts.new((0, 0, z))])
            else: rings.append([bm.verts.new((a * K * math.cos(math.radians(22.5 + 45 * j)),
                                              a * K * math.sin(math.radians(22.5 + 45 * j)), z)) for j in range(8)])
        pairs = list(zip(rings, rings[1:]))
        if len(rings[0]) > 1 and len(rings[-1]) > 1: pairs.append((rings[-1], rings[0]))
        new = []
        for A, C in pairs:
            for j in range(8):
                j2 = (j + 1) % 8
                if len(A) == 1: new.append(bm.faces.new((A[0], C[j], C[j2])))
                elif len(C) == 1: new.append(bm.faces.new((A[j], A[j2], C[0])))
                else: new.append(bm.faces.new((A[j], A[j2], C[j2], C[j])))
        bmesh.ops.recalc_face_normals(bm, faces=new)   # the bevel picks edges by face angle: needs consistent normals
        bm.normal_update()
    return t._run(col, fn, w, seg)


bmesh = ns["bmesh"]


def oring(t, a0, a1, z0, z1, col, w=0.02):
    """Octagonal band: inner apothem a0, outer a1."""
    return olathe(t, [(a0, z0), (a1, z0), (a1, z1), (a0, z1)], col, w=w, seg=1)


def oband(t, a0, a1, z0, z1, col, k0, k1, w=0.015):
    """Partial octagonal band over the flats between corners k0..k1 (corner k at 22.5 + 45 k degrees), closed ends."""
    bm = t.bm
    def fn():
        rings = [[bm.verts.new((a * K * math.cos(math.radians(22.5 + 45 * k)), a * K * math.sin(math.radians(22.5 + 45 * k)), z))
                  for a, z in ((a0, z0), (a1, z0), (a1, z1), (a0, z1))] for k in range(k0, k1 + 1)]
        new = [bm.faces.new((A[i], A[(i + 1) % 4], C[(i + 1) % 4], C[i])) for A, C in zip(rings, rings[1:]) for i in range(4)]
        new += [bm.faces.new(rings[0]), bm.faces.new(rings[-1][::-1])]
        bmesh.ops.recalc_face_normals(bm, faces=new); bm.normal_update()
    return t._run(col, fn, w, 1)


def face_box(t, ang, a, size, col, z0, z1, w=0.02):
    """Box on the octagon flat at angle `ang`: size = (radial depth, tangential width), centred at apothem a."""
    r = math.radians(ang)
    t.box((size[0], size[1], z1 - z0), col, loc=(a * math.cos(r), a * math.sin(r), (z0 + z1) / 2), rot=(0, 0, ang), w=w, seg=1)


# ------------------------------------------------------------------ glass
def m_glass(c):
    g = BB("Glass", w=0.01, seg=1)
    # outside up: stepped thick foot, faceted taper, straight rim collar; inside down: wall parallel to the taper.
    olathe(g, [(0, 0), (0.49, 0), (0.49, 0.10), (0.46, 0.10), (0.505, 1.40), (0.53, 1.40), (0.53, 1.48),
               (0.48, 1.48), (0.48, 1.30), (0.44, 0.195), (0, 0.195)], TINT)
    glass = g.obj(c, smooth=False)
    t = BB("Trim", w=0.02, seg=1)
    oring(t, 0.522, 0.558, 1.405, 1.475, RIMC, w=0.01)       # rim band, 0.028 proud, above the 100 % line (1.365)
    oring(t, 0.47, 0.512, 0.004, 0.09, FOOTC, w=0.01)        # coloured foot band, 0.022 proud of the foot
    trim = t.obj(c, smooth=False)
    L = B("Liquid", w=0.04, seg=2, light=False)
    L.cyl(0.42, 0.42, 1.16, LIQ, loc=(0, 0, 0.205), seg=32)
    liq = L.obj(c)
    paint_top(liq, "#FFFFFF")
    origin(liq, (0, 0, 0.205))
    return [glass, liq, trim], dict(
        cls={"Glass": "small", "Liquid": "small", "Trim": "small"}, cap=2500, sym={"Glass": "X", "Liquid": "X", "Trim": "X"},
        xray=True,
        pivot="Glass: bottom centre. Liquid: centre of its base, 0.205 above the glass bottom. Trim shares the glass origin.",
        notes="Variant B: octagonal tumbler (flats face +-X/+-Y, apothem 0.53 at the rim so bbox 1.06 x 1.06 x 1.48), "
              "stepped thick foot, straight rim collar. Trim (opaque) = white rim band and a sky-blue foot band. "
              "Liquid unchanged (r 0.42, base 0.205, full 1.16); inner apothem >= 0.44 everywhere.")


# ------------------------------------------------------------------ bottle
def m_bottle(c):
    G = (0, 0, 0.62)
    b = BB("Bottle", w=0.015, seg=1)
    olathe(b, [(0, 0), (0.55, 0), (0.55, 0.07), (0.60, 0.07), (0.60, 1.18), (0.50, 1.18), (0.50, 1.32), (0.38, 1.32),
               (0.38, 1.44), (0.24, 1.44), (0.24, 1.70), (0.29, 1.70), (0.29, 1.78), (0.24, 1.78), (0.24, 2.0),
               (0.19, 2.0), (0.19, 1.39), (0.33, 1.39), (0.33, 1.27), (0.45, 1.27), (0.45, 1.13), (0.55, 1.13),
               (0.55, 0.10), (0, 0.10)], TINT)
    bottle = b.obj(c, smooth=False)
    k = BB("Cap", w=0.04, seg=1)
    RED, RED_L, RED_D = "#E8394A", "#FF6B78", "#B81F33"
    bx(k, -0.31, 0.31, -0.31, 0.31, 1.84, 2.10, RED, w=0.05)                  # square-ish cap, covers the spout
    bx(k, -0.24, 0.24, -0.24, 0.24, 2.08, 2.15, RED_L, w=0.025)               # lighter top step
    for ang in (0, 90, 180, 270):
        for off in (-0.15, 0, 0.15):                                           # grip ribs, 0.025 proud
            r = math.radians(ang)
            k.box((0.05, 0.06, 0.2), RED_D, loc=(0.31 * math.cos(r) - off * math.sin(r), 0.31 * math.sin(r) + off * math.cos(r), 1.96),
                  rot=(0, 0, ang), w=0.015, seg=1)
    cap = k.obj(c, smooth=False)
    lb = BB("Label", w=0.02, seg=1)
    YEL, ORA, LEAF = "#FFD23A", "#FF8A1F", "#5BD13A"
    for k0 in (-2, 2):                                                         # label band over 3 flats per side; the
        oband(lb, 0.58, 0.62, 0.36, 0.98, YEL, k0, k0 + 3)                     # front and back flats stay clear (level)
        oband(lb, 0.58, 0.64, 0.30, 0.38, RED, k0, k0 + 3)                     # red stripes, 0.04 proud
        oband(lb, 0.58, 0.64, 0.96, 1.04, RED, k0, k0 + 3)
    for ang in (225, 315):                                                     # blocky orange + leaf on the front diagonals
        r = math.radians(ang); ca, sa = math.cos(r), math.sin(r)
        lb.box((0.04, 0.22, 0.22), ORA, loc=(0.635 * ca, 0.635 * sa, 0.66), rot=(45, 0, ang), w=0.01, seg=1)   # w < half its 0.04 depth
        lb.box((0.03, 0.1, 0.05), LEAF, loc=(0.64 * ca - 0.06 * sa, 0.64 * sa + 0.06 * ca, 0.81), rot=(30, 0, ang), w=0.01, seg=1)
    label = lb.obj(c, smooth=False)
    L = B("Liquid", w=0.05, seg=2, light=False)
    L.cyl(0.535, 0.535, 1.0, LIQ, loc=(0, 0, 0.12), seg=32)
    liq = L.obj(c)
    paint_top(liq, "#FFFFFF")
    for o in (bottle, cap, label):
        origin(o, G)
    origin(liq, (0, 0, 0.12))
    for o in (bottle, cap, label, liq):
        o.location -= Vector(G)
    return [bottle, cap, liq, label], dict(
        cls={"Bottle": "small", "Cap": "small", "Liquid": "small", "Label": "small"}, cap=3000,
        sym={"Bottle": "X", "Cap": "X", "Liquid": "X", "Label": None}, xray=True,
        pivot="Grip 0.62 above the bottle bottom; Bottle, Cap and Label share it. Liquid base 0.50 below the grip.",
        notes="Variant B: faceted octagonal bottle (apothem 0.60, bbox 1.2 x 1.2 x 2.0) with a stepped foot, two-step "
              "shoulder, collar ring and spout at 2.0; square-ish red cap with grip ribs; Label = yellow panels with red "
              "stripes and a blocky orange on the +-X flats. Liquid unchanged (r 0.535, base 0.12, full 1.0).")


# ------------------------------------------------------------------ table
def m_table(c):
    t = BB("DuelTable", w=0.05, seg=1); dv = BB("Divider", w=0.04, seg=1)
    SLAB, TOP, APRON, PANEL, LEG, FOOT = "#E07A26", "#FFB547", "#C96F2B", "#E98A3A", "#D97F30", "#9A5222"
    ORANGE, PINK = "#FF7A1A", "#FF3F86"                                          # -X = orange lane, +X = pink lane
    bx(t, -5.25, 5.25, -2.75, 2.75, 3.12, 3.52, SLAB, w=0.08, seg=2)           # slab
    for y0, y1 in ((-2.45, -0.85), (-0.81, 0.81), (0.85, 2.45)):
        mbx(t, 0.2, 4.42, y0, y1, 3.48, 3.60, TOP, w=0.04)                     # lane top planks, top 3.60, 0.04 seams
    bx(t, -0.18, 0.18, -2.66, 2.66, 3.48, 3.60, APRON, w=0.03)                # centre runner: the divider sits on it
    for sx, col in ((-1, ORANGE), (1, PINK)):
        x0, x1 = sorted((sx * 4.58, sx * 5.06))
        bx(t, x0, x1, -2.45, 2.45, 3.48, 3.60, col, w=0.04)                     # player end panel on top, top 3.60
        x0, x1 = sorted((sx * 4.9, sx * 5.16))
        bx(t, x0, x1, -2.4, 1.4, 2.74, 3.14, APRON, w=0.05)                     # end apron (stops before knee room)
        x0, x1 = sorted((sx * 5.13, sx * 5.2))
        bx(t, x0, x1, -2.2, 1.2, 2.8, 3.08, col, w=0.02)                        # player end panel on the apron, 0.04 proud
    bx(t, -4.9, 4.9, -2.62, -2.3, 2.74, 3.14, APRON, w=0.05)                    # front apron (camera side)
    mbx(t, 0.35, 4.0, -2.67, -2.6, 2.8, 3.08, PANEL, w=0.02)                    # two inset-look panels, 0.05 proud
    for x in (-4.4, 4.4):
        for y in (-1.9, 1.9):
            bx(t, x - 0.38, x + 0.38, y - 0.38, y + 0.38, 0.2, 3.14, LEG, w=0.05)       # block leg
            bx(t, x - 0.45, x + 0.45, y - 0.45, y + 0.45, 2.86, 3.14, PANEL, w=0.04)    # collar under the slab
            bx(t, x - 0.48, x + 0.48, y - 0.48, y + 0.48, 0.0, 0.24, FOOT, w=0.05)      # foot block
        bx(t, x - 0.18, x + 0.18, -1.54, 1.54, 0.62, 0.9, APRON, w=0.03)               # side stretcher, leg to leg
    bx(dv, -0.25, 0.25, -2.35, 2.35, 3.60, 3.98, "#B8692A", w=0.05)             # divider bar
    bx(dv, -0.28, 0.28, -2.45, 2.45, 3.96, 4.08, "#F0A04A", w=0.04)             # lighter cap
    for y in (-2.45, 2.45):
        bx(dv, -0.29, 0.29, y - 0.16, y + 0.16, 3.60, 4.16, "#8E4E1E", w=0.04)  # end posts, top 4.16 (0.56 tall)
    tab = t.obj(c, smooth=False); div = dv.obj(c, smooth=False)
    return [tab, div], dict(cls={"DuelTable": "medium", "Divider": "small"}, cap=3000, sym={"DuelTable": None, "Divider": "X"},
        pivot="Bottom centre (floor), both parts.",
        notes="Variant B: crisp slab 10.5 x 5.5 (z 3.12-3.52) with two lighter lane top panels and player end panels "
              "(orange at Blender -X, pink at +X) flush at 3.60; front and end aprons with raised panels (end aprons "
              "stop at y 1.4: knee room clear); block legs with collars and feet at x +-4.4, y +-1.9; side stretchers. "
              "Divider: bar + cap + end posts, 0.58 wide, 0.56 tall, on top at X = 0.")


ns["MODELS"] = {"glass": m_glass, "bottle": m_bottle, "table": m_table}
ns["ONLY"] = None
stats = ns["run"]()


# ------------------------------------------------------------------ review renders
def lin(h):
    return tuple(((c / 255) / 12.92) if c / 255 <= 0.04045 else (((c / 255) + 0.055) / 1.055) ** 2.4
                 for c in bytes.fromhex(h.lstrip("#"))) + (1.0,)


S = bpy.context.scene
ORDER = list(ns["MODELS"])
for o in S.objects: o.hide_render = True


def place(model, tgt, juice=None, fill=1.0):
    base = Vector((ORDER.index(model) * 14.0, 0, 0))
    out = []
    for o in bpy.data.collections["PoL_" + model].objects:
        n = o.copy(); n.data = o.data.copy(); S.collection.objects.link(n); n.hide_render = False
        n.location = Vector(tgt) + (o.location - base)
        if n.name.split(".")[0].endswith(("__Glass", "__Bottle")):
            gm = n.data.materials[0].copy(); bs = next(x for x in gm.node_tree.nodes if x.type == "BSDF_PRINCIPLED")
            bs.inputs["Alpha"].default_value = 0.45; bs.inputs["Roughness"].default_value = 0.2
            try: gm.surface_render_method = "BLENDED"
            except Exception: gm.blend_method = "BLEND"
            gm.use_backface_culling = True; n.data.materials[0] = gm   # Roblox meshes are single-sided
            n.visible_shadow = False        # EEVEE shadows a 0.45-alpha shell like an opaque one and greys the juice
        if n.name.split(".")[0].endswith("__Liquid") and juice:
            lm = bpy.data.materials.new("Juice"); lm.use_nodes = True
            lb = next(x for x in lm.node_tree.nodes if x.type == "BSDF_PRINCIPLED")
            lb.inputs["Base Color"].default_value = (*juice, 1); lb.inputs["Roughness"].default_value = 0.3
            n.data.materials[0] = lm; n.scale.z = fill
        out.append(n)
    return out


def chair(x):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(HERE, "..", "..", "glb", "chair_default.glb"))
    new = [o for o in bpy.data.objects if o not in before]
    for o in new:
        if o.parent is None: o.location += Vector((x, 3.6, 0))
        if o.type == "MESH" and o.data.color_attributes:
            o.data.color_attributes[0].name = "Col"; lc.vertex_color_material(o)
    return new


OR, BE = (1.0, 0.33, 0.0), (0.85, 0.1, 0.45)
place("table", (0, 0, 0))
place("glass", (-2.5, 0.2, 3.6), OR, 0.70); place("bottle", (-3.7, 0.8, 3.6 + 0.62), OR, 0.60)
place("glass", (2.5, 0.2, 3.6), BE, 0.45); place("bottle", (3.7, 0.8, 3.6 + 0.62), BE, 0.80)
chairs = chair(-2.5) + chair(2.5)
close = place("glass", (99.15, 0, 0), OR, 0.70) + place("bottle", (100.85, 0, 0.62), OR, 0.60)
for o in close: o.hide_render = True

gd = bpy.data.meshes.new("Ground"); gd.from_pydata([(-300, -300, 0), (300, -300, 0), (300, 300, 0), (-300, 300, 0)], [], [(0, 1, 2, 3)])
ground = bpy.data.objects.new("Ground", gd); S.collection.objects.link(ground)
gmat = bpy.data.materials.new("Grass"); gmat.use_nodes = True
gb = next(x for x in gmat.node_tree.nodes if x.type == "BSDF_PRINCIPLED")
gb.inputs["Base Color"].default_value = lin("#4ACA46"); gb.inputs["Roughness"].default_value = 0.9
gd.materials.append(gmat)

for eng in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT"):
    try: S.render.engine = eng; break
    except TypeError: pass
try: S.eevee.taa_render_samples = 64
except Exception: pass
S.render.film_transparent = False
try: S.view_settings.view_transform = "Standard"
except TypeError: pass
w = S.world or bpy.data.worlds.new("Sky"); S.world = w; w.use_nodes = True
bg = next(x for x in w.node_tree.nodes if x.type == "BACKGROUND")
bg.inputs[0].default_value = lin("#8CCBFF"); bg.inputs[1].default_value = 1.0
sd = bpy.data.lights.new("Sun", "SUN"); sd.energy = 3.2; sd.color = (1.0, 0.93, 0.82); sd.angle = math.radians(8)
sun = bpy.data.objects.new("Sun", sd); S.collection.objects.link(sun)
sun.rotation_euler = (math.radians(40), 0, math.radians(-25))


def shoot(path, loc, look, lens, rx, ry):
    cd = bpy.data.cameras.new("Cam"); cd.lens = lens
    cam = bpy.data.objects.new("Cam", cd); S.collection.objects.link(cam); S.camera = cam
    cam.location = loc; cam.rotation_euler = (Vector(look) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    S.render.resolution_x, S.render.resolution_y, S.render.resolution_percentage = rx, ry, 100
    S.render.filepath = path
    bpy.ops.render.render(write_still=True)
    bpy.data.objects.remove(cam, do_unlink=True)


shoot(os.path.join(ns["REVIEW"], "scene_game.png"), (0, -9.5, 12.1), (0, 2.0, 4.3), 35, 1280, 720)
for o in S.objects:
    if o.type == "MESH" and o is not ground: o.hide_render = o not in close
shoot(os.path.join(ns["REVIEW"], "closeup.png"), (100.0, -4.4, 2.9), (100.0, 0, 0.85), 50, 1024, 512)
print("VARIANT_B_DONE", {k: (v["tris"], v["passed"], v["fails"]) for k, v in stats.items()})
