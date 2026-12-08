"""Pour or Lose! [1v1] - variant D "game-show arcade duel": glass, bottle and duel table mock-up.

The table is a competition stage piece: two-tone top (orange half, pink half), white edge band, a cyan Glow strip
(Neon in Studio) along the front edge and up/along the divider, a navy scoreboard-fin divider with a gold cap, solid
podium front with a gold star per player, podium end blocks. Glass = sporty tumbler with a yellow RimBand and a navy
BaseRing. Bottle = squeeze bottle with a navy grip sleeve (Label) and a yellow pull-top cap with a white nozzle.

Contract: assets/models/_variants/BRIEF.md (same part names / sizes as v5).
Run headless:  blender -b --factory-startup --python build.py
Writes only into this folder (ROOT overridden below).
"""
import os, math

HERE = os.path.dirname(os.path.abspath(globals().get("__file__") or globals()["POL_D_FILE"]))
LIB = os.path.normpath(os.path.join(HERE, "..", "..", "_build", "build_models.py"))

import bpy
# --factory-startup leaves a Cube, Camera and Light in the default scene: render() would show them.
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o, do_unlink=True)

ns = {"__name__": "pol_lib", "__file__": LIB}
exec(compile(open(LIB, encoding="utf-8").read(), LIB, "exec"), ns)
ns["ROOT"] = HERE
ns["REVIEW"] = os.path.join(HERE, "review")
ns["ONLY"] = None
os.makedirs(os.path.join(HERE, "_build"), exist_ok=True)
print("ROOT ->", ns["ROOT"])
B, Vector, lc, origin, paint_top = ns["B"], ns["Vector"], ns["lc"], ns["origin"], ns["paint_top"]

GLASS_TINT = "#BFE6FF"
LIQ = "#D6D6D6"
WHITE, NAVY, NAVY_L, GOLD, YELLOW, CYAN = "#F7F5FF", "#2A2D72", "#3D42A0", "#FFC52E", "#FFD21F", "#2EF2FF"
ORANGE, PINK, ORANGE_D, PINK_D = "#FF8A1A", "#FF3D8E", "#EC5F0C", "#D9267A"


def ring(t, loop, col, n=32):
    """Closed ring around Z with an arbitrary closed (r, z) cross-section (watertight, no caps needed)."""
    def fn():
        rs = [[t.bm.verts.new((r * math.cos(2 * math.pi * i / n), r * math.sin(2 * math.pi * i / n), z)) for r, z in loop]
              for i in range(n)]
        m = len(loop)
        for i in range(n):
            A, Bq = rs[i], rs[(i + 1) % n]
            for j in range(m):
                t.bm.faces.new((A[j], Bq[j], Bq[(j + 1) % m], A[(j + 1) % m]))
    return t._run(col, fn, 0, 0)


def flat(ob, col):
    """Every corner one colour (Neon part: no AO, no bevel highlight)."""
    c = lc.hex_rgb(col); att = ob.data.color_attributes["Col"]
    for d in att.data: d.color_srgb = (c[0], c[1], c[2], 1.0)


def m_glass(c):
    g = B("Glass", light=False)
    # Sporty tumbler: straight-ish taper, wall narrows under a thin flared clear lip; inner wall >= 0.435 from 0.19 up.
    g.lathe([(0, 0), (0.40, 0), (0.44, 0.012), (0.458, 0.045), (0.462, 0.10), (0.505, 1.36), (0.507, 1.455),
             (0.53, 1.468), (0.528, 1.478), (0.515, 1.48), (0.495, 1.478), (0.482, 1.462), (0.476, 1.44),
             (0.437, 0.25), (0.435, 0.215), (0.425, 0.195), (0, 0.19)], GLASS_TINT, steps=32)
    glass = g.obj(c)
    rb = B("RimBand", light=False)        # yellow band just under the lip, clear of the 100 % tick (1.34-1.39)
    ring(rb, [(0.497, 1.395), (0.522, 1.395), (0.53, 1.405), (0.53, 1.452), (0.522, 1.462), (0.497, 1.462)], YELLOW)
    rim = rb.obj(c)
    br = B("BaseRing", w=0.03, seg=2, light=False)   # thick navy puck that swallows the glass foot, top under the liquid
    br.cyl(0.515, 0.505, 0.20, NAVY, loc=(0, 0, 0), seg=32)
    br.cyl(0.519, 0.519, 0.035, WHITE, loc=(0, 0, 0.14), seg=32, w=0.01, bseg=1)   # thin white sport stripe
    base = br.obj(c)
    L = B("Liquid", w=0.04, seg=2, light=False)
    L.cyl(0.42, 0.42, 1.16, LIQ, loc=(0, 0, 0.205), seg=32)
    liq = L.obj(c)
    paint_top(liq, "#FFFFFF")
    origin(liq, (0, 0, 0.205))
    return [glass, liq, rim, base], dict(
        cls={"Glass": "small", "Liquid": "small", "RimBand": "small", "BaseRing": "small"}, cap=2500, sym="X", xray=True,
        pivot="Glass: bottom centre. Liquid: centre of its base, 0.205 above the glass bottom. RimBand and BaseRing "
              "share the glass's bottom centre (opaque, no collision).",
        notes="D sporty tumbler: light-blue shell, opaque yellow RimBand (z 1.395-1.462, above the 100 % tick) and navy "
              "BaseRing puck with a white stripe (z 0-0.20, under the liquid base). Glass bbox and liquid unchanged.")


def m_bottle(c):
    G = (0, 0, 0.62)
    b = B("Bottle", light=False)
    # Squeeze bottle: rounded foot, straight body (inner r 0.55 to 1.13), soft dome, short wide neck to 2.0.
    b.lathe([(0, 0), (0.42, 0), (0.54, 0.025), (0.59, 0.08), (0.60, 0.17), (0.60, 1.13), (0.585, 1.25), (0.545, 1.36),
             (0.47, 1.46), (0.37, 1.54), (0.29, 1.59), (0.255, 1.63), (0.25, 1.66), (0.25, 1.98), (0.235, 2.0),
             (0.19, 2.0), (0.185, 1.98), (0.19, 1.66), (0.205, 1.62), (0.31, 1.54), (0.42, 1.46), (0.50, 1.36),
             (0.54, 1.25), (0.55, 1.13), (0.55, 0.15), (0.54, 0.11), (0.50, 0.095), (0, 0.09)], GLASS_TINT, steps=24)
    bottle = b.obj(c)
    k = B("Cap", w=0.03, seg=1, light=False)
    k.cyl(0.30, 0.29, 0.30, YELLOW, loc=(0, 0, 1.64), seg=16, w=0.04, bseg=2)        # pull-top collar over the neck
    k.cyl(0.29, 0.17, 0.07, YELLOW, loc=(0, 0, 1.935), seg=16, w=0.02, bseg=1)       # collar shoulder
    k.cyl(0.15, 0.13, 0.15, WHITE, loc=(0, 0, 1.99), seg=12, w=0.03, bseg=1)         # push-pull nozzle
    k.cyl(0.10, 0.08, 0.05, CYAN, loc=(0, 0, 2.13), seg=12, w=0.015, bseg=1)         # nozzle tip
    k.cyl(0.312, 0.312, 0.05, NAVY, loc=(0, 0, 1.68), seg=16, w=0.01, bseg=1)        # navy grip ring on the collar
    for j in range(8):                                                               # collar grip ribs
        a = 360 * j / 8
        k.box((0.04, 0.05, 0.16), "#E0A800", loc=(0.30 * math.cos(math.radians(a)), 0.30 * math.sin(math.radians(a)), 1.84),
              rot=(0, 0, a), w=0, seg=0)
    cap = k.obj(c)
    # Label = grip sleeve: two navy side panels on +-X with yellow edge bands and cyan grip ribs; front/back stay clear.
    lb = B("Label", w=0, seg=0, light=False)
    def panel(a0, a1, r0, r1, z0, z1, col, n=8):
        bm = lb.bm
        before = set(bm.faces)
        rings = []
        for r in (r0, r1):
            rings.append([[bm.verts.new((r * math.cos(math.radians(a0 + (a1 - a0) * i / n)),
                                          r * math.sin(math.radians(a0 + (a1 - a0) * i / n)), z)) for i in range(n + 1)]
                          for z in (z0, z1)])
        (ib, it), (ob, ot) = rings
        for i in range(n):
            bm.faces.new((ob[i], ob[i + 1], ot[i + 1], ot[i])); bm.faces.new((ib[i + 1], ib[i], it[i], it[i + 1]))
            bm.faces.new((ib[i], ib[i + 1], ob[i + 1], ob[i])); bm.faces.new((it[i + 1], it[i], ot[i], ot[i + 1]))
        bm.faces.new((ib[0], ob[0], ot[0], it[0])); bm.faces.new((ob[n], ib[n], it[n], ot[n]))
        idx = lb._ix(col)
        for f in set(bm.faces) - before: f[lb.cid] = idx
    for a in (0, 180):
        panel(a - 62, a + 62, 0.608, 0.628, 0.32, 1.02, NAVY)   # chord midpoints clear the r 0.6 shell
        panel(a - 64, a + 64, 0.610, 0.642, 0.97, 1.06, YELLOW)
        panel(a - 64, a + 64, 0.610, 0.642, 0.28, 0.37, YELLOW)
        for z in (0.56, 0.74):
            panel(a - 50, a + 50, 0.612, 0.640, z, z + 0.045, CYAN, n=6)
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
        cls={"Bottle": "small", "Cap": "small", "Liquid": "small", "Label": "small"}, cap=3000, sym="X", xray=True,
        pivot="Grip 0.62 above the bottle bottom; Bottle, Cap and Label share it. Liquid base 0.50 below the grip.",
        notes="D squeeze bottle: light-blue shell (z 0-2.0, r 0.6), yellow pull-top Cap (navy grip ring, white nozzle, "
              "cyan tip, top 2.18), Label = navy grip sleeve on +-X with yellow edges and cyan ribs (out to r 0.642, "
              "like v5's label). Liquid r 0.535, base 0.12, full 1.0.")


def m_table(c):
    t = B("DuelTable", w=0.08, seg=2); dv = B("Divider", w=0.05, seg=2); gw = B("Glow", w=0, seg=0, light=False)
    # Top: white edge band slab z 3.10-3.56, two-tone halves z 3.48-3.60 (orange at -X, pink at +X; 0.12 gap at X=0
    # under the divider).
    t.box((10.5, 5.5, 0.46), WHITE, loc=(0, 0, 3.33), w=0.14, seg=2)
    # each half = main pad (x 0.06-4.30) + a deep-tone end stripe (x 4.38-5.0); the 0.08 gap shows the white band
    for sx, col, deep in ((-1, ORANGE, ORANGE_D), (1, PINK, PINK_D)):
        t.box((4.24, 4.9, 0.12), col, loc=(sx * 2.18, 0, 3.54), w=0.04, seg=1)
        t.box((0.62, 4.9, 0.12), deep, loc=(sx * 4.69, 0, 3.54), w=0.04, seg=1)
    # Podium front (camera side -Y): two-tone panels, white centre pillar, a gold star per player, navy plinth.
    for sx, col in ((-1, ORANGE_D), (1, PINK_D)):
        t.box((3.95, 0.30, 2.84), col, loc=(sx * 2.225, -2.43, 1.72), w=0.06, seg=1)
        t.star(0.72, 0.33, 0.10, GOLD, loc=(sx * 2.2, -2.60, 1.85), rot=(90, 0, 0))
        # podium end block (x 3.95-4.85, y -2.62..1.45: stops before the knee zone) + rear leg at (+-4.4, 1.9)
        t.box((0.90, 4.07, 2.86), col, loc=(sx * 4.40, -0.585, 1.71), w=0.08, seg=2)
        t.box((1.0, 1.0, 2.86), col, loc=(sx * 4.40, 1.90, 1.71), w=0.08, seg=2)
        t.box((1.06, 4.2, 0.30), NAVY, loc=(sx * 4.40, -0.60, 0.15), w=0.05, seg=1)     # end-block foot y -2.7..1.5
        t.box((1.15, 1.15, 0.30), NAVY, loc=(sx * 4.40, 1.90, 0.15), w=0.05, seg=1)     # leg foot
    t.box((0.60, 0.36, 2.84), WHITE, loc=(0, -2.44, 1.72), w=0.06, seg=1)
    t.box((8.5, 0.55, 0.32), NAVY, loc=(0, -2.43, 0.16), w=0.05, seg=1)                  # plinth
    # Divider: navy rail with a gold cap, scoreboard fin in the middle with an orange / pink screen on each side.
    dv.box((0.46, 5.5, 0.40), NAVY, loc=(0, 0, 3.80))                     # rail 3.60-4.00, full depth
    dv.box((0.54, 5.42, 0.10), NAVY_L, loc=(0, 0, 4.03), w=0.03, seg=1)   # cap 3.98-4.08
    dv.box((0.52, 1.6, 0.52), NAVY, loc=(0, 0, 3.86))                     # fin 3.60-4.12
    dv.box((0.58, 1.68, 0.08), GOLD, loc=(0, 0, 4.14), w=0.03, seg=1)     # fin cap 4.10-4.18 (0.58 wide/tall)
    for sx, col in ((-1, ORANGE), (1, PINK)):
        dv.box((0.03, 1.30, 0.34), col, loc=(sx * 0.27, 0, 3.90), w=0.01, seg=1)   # side screens, |x| <= 0.285
    # Glow (Neon): front edge strip, up the divider nose, along the divider top.
    gw.box((10.0, 0.08, 0.12), CYAN, loc=(0, -2.735, 3.33))
    gw.box((0.16, 0.08, 0.80), CYAN, loc=(0, -2.765, 3.67))               # z 3.27-4.07, in front of the nose
    gw.box((0.14, 5.36, 0.04), CYAN, loc=(0, 0, 4.09))                    # z 4.07-4.11 on the gold cap
    tab = t.obj(c); div = dv.obj(c); glow = gw.obj(c)
    flat(glow, CYAN)
    return [tab, div, glow], dict(
        cls={"DuelTable": "medium", "Divider": "small", "Glow": "small"}, cap=3000,
        sym={"DuelTable": None, "Divider": "X", "Glow": "X"},
        pivot="Bottom centre (floor), all parts. DuelTable top = 3.60.",
        notes="D game-show table: white edge band, orange half at Blender -X, pink at +X, podium front with gold stars, "
              "end blocks + rear legs at (+-4.4, 1.9); Divider = navy rail + scoreboard fin with gold caps (0.58 tall, "
              "0.58 wide); Glow = cyan strip (Neon) on the front edge, divider nose and divider top.")


ns["MODELS"] = {"glass": m_glass, "bottle": m_bottle, "table": m_table}
stats = ns["run"]()
OFFS = {"glass": 0.0, "bottle": 14.0, "table": 28.0}


# ------------------------------------------------------------------ contract self-check
def part(name, p):
    return next(o for o in bpy.data.collections["PoL_" + name].objects if o.name == name + "__" + p)


def local_bbox(name, p):
    o = part(name, p); off = Vector((OFFS[name], 0, 0))
    pts = [o.matrix_world @ Vector(cc) - off for cc in o.bound_box]
    lo = Vector([min(q[i] for q in pts) for i in range(3)]); hi = Vector([max(q[i] for q in pts) for i in range(3)])
    return lo, hi


checks = []
bpy.context.view_layer.update()      # run() moved the parts last: refresh matrix_world before reading it
def chk(label, ok):
    checks.append((label, ok)); print(("OK   " if ok else "FAIL ") + label)

lo, hi = local_bbox("glass", "Glass")
chk(f"Glass bbox {tuple(round(v, 3) for v in hi - lo)} min z {lo.z:.3f}",
    abs(hi.x - lo.x - 1.06) < 0.005 and abs(hi.y - lo.y - 1.06) < 0.02 and abs(hi.z - 1.48) < 0.002 and abs(lo.z) < 0.002)
lo, hi = local_bbox("bottle", "Bottle")   # bottle object origin = grip, so world z -0.62..1.38
chk(f"Bottle z {lo.z + 0.62:.3f}..{hi.z + 0.62:.3f}, max r {max(hi.x, -lo.x, hi.y, -lo.y):.3f}",
    abs(lo.z + 0.62) < 0.002 and abs(hi.z + 0.62 - 2.0) < 0.002 and max(hi.x, -lo.x, hi.y, -lo.y) <= 0.6001)
lo, hi = local_bbox("table", "DuelTable")
chk(f"DuelTable bbox {tuple(round(v, 3) for v in hi - lo)} top {hi.z:.3f}",
    abs(hi.x - lo.x - 10.5) < 0.002 and abs(hi.y - lo.y - 5.5) < 0.002 and abs(hi.z - 3.6) < 0.001 and abs(lo.z) < 0.001)
lo, hi = local_bbox("table", "Divider")
chk(f"Divider w {hi.x - lo.x:.3f} h {hi.z - lo.z:.3f} base {lo.z:.3f}", hi.x - lo.x <= 0.6 and hi.z - lo.z <= 0.6 and abs(lo.z - 3.6) < 0.001)
tab = part("table", "DuelTable"); off = Vector((OFFS["table"], 0, 0))
bad = [v for v in (tab.matrix_world @ v.co - off for v in tab.data.vertices)
       if v.z < 3.05 and 1.5 < v.y < 2.75 and not (abs(abs(v.x) - 4.4) <= 0.58 and abs(v.y - 1.9) <= 0.58)]
chk(f"knee room: {len(bad)} table verts in the sitters' zone outside the legs {[tuple(round(c, 3) for c in v) for v in bad[:6]]}", not bad)
liqs = {"glass": ("Liquid", 0.42, 0.205), "bottle": ("Liquid", 0.535, 0.12)}
for nm, shell in (("glass", "Glass"), ("bottle", "Bottle")):
    # inner wall: every shell vertex inside the liquid's z range must sit outside its radius or below/above it
    o = part(nm, shell); lq = part(nm, "Liquid"); r = liqs[nm][1]
    llo, lhi = local_bbox(nm, "Liquid")
    inside = [v for v in (o.matrix_world @ v.co for v in o.data.vertices)
              if llo.z + 1e-4 < v.z < lhi.z - 1e-4 and math.hypot(v.x - (OFFS[nm]), v.y) < r]
    chk(f"{shell}: {len(inside)} shell verts inside the liquid cylinder", not inside)
for nm in ("glass", "bottle", "table"):
    chk(f"{nm} tris {stats[nm]['tris']} gate {'PASS' if stats[nm]['passed'] else 'FAIL ' + str(stats[nm]['fails'])}",
        stats[nm]["passed"])


# ------------------------------------------------------------------ game-look renders
def lin(h):
    return tuple(c ** 2.2 for c in lc.hex_rgb(h))


def scene_renders():
    sc = bpy.context.scene
    for o in sc.objects: o.hide_render = True
    coll = bpy.data.collections.new("D_Scene"); sc.collection.children.link(coll)
    mats = {}

    def shell_mat():
        if "shell" not in mats:
            src = part("glass", "Glass").data.materials[0]
            m = src.copy(); m.name = "D_Shell"
            bs = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
            bs.inputs["Alpha"].default_value = 0.45; bs.inputs["Roughness"].default_value = 0.2
            try: m.surface_render_method = "BLENDED"
            except Exception: m.blend_method = "BLEND"
            m.use_backface_culling = True      # Roblox draws single-sided: one shell layer over the juice
            mats["shell"] = m
        return mats["shell"]

    def juice(rgb):
        m = bpy.data.materials.new("D_Juice"); m.use_nodes = True
        bs = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        bs.inputs["Base Color"].default_value = (*rgb, 1); bs.inputs["Roughness"].default_value = 0.3
        return m

    def setmat(o, m):
        o.material_slots[0].link = "OBJECT"; o.material_slots[0].material = m

    def place(nm, at, rgb=None, fill=None):
        for o in bpy.data.collections["PoL_" + nm].objects:
            n = o.copy(); coll.objects.link(n); n.hide_render = False
            n.location = o.location - Vector((OFFS[nm], 0, 0)) + Vector(at)
            p = o.name.split("__")[-1].split(".")[0]
            if p in ("Glass", "Bottle"):
                setmat(n, shell_mat()); n.visible_shadow = False   # a clear shell must not shade the juice
            elif p == "Liquid": setmat(n, juice(rgb)); n.scale.z = fill
            elif p == "Glow":
                m = n.active_material.copy(); m.name = "D_Neon"
                bs = next(q for q in m.node_tree.nodes if q.type == "BSDF_PRINCIPLED")
                bs.inputs["Emission Color"].default_value = (*lin(CYAN), 1); bs.inputs["Emission Strength"].default_value = 2.5
                setmat(n, m)

    place("table", (0, 0, 0))
    OR, BE = (1.0, 0.33, 0.0), (0.85, 0.1, 0.45)
    place("glass", (-2.5, 0.2, 3.6), OR, 0.70); place("bottle", (-3.7, 0.8, 3.6 + 0.62), OR, 0.60)
    place("glass", (2.5, 0.2, 3.6), BE, 0.45); place("bottle", (3.7, 0.8, 3.6 + 0.62), BE, 0.80)
    chair = os.path.normpath(os.path.join(HERE, "..", "..", "glb", "chair_default.glb"))
    for x in (-2.5, 2.5):
        bpy.ops.object.select_all(action="DESELECT")
        bpy.ops.import_scene.gltf(filepath=chair)
        imp = list(bpy.context.selected_objects)
        for o in imp:
            for cl in list(o.users_collection): cl.objects.unlink(o)
            coll.objects.link(o); o.hide_render = False
        bpy.context.view_layer.update()
        pts = [o.matrix_world @ Vector(cc) for o in imp if o.type == "MESH" for cc in o.bound_box]
        cx = (min(q.x for q in pts) + max(q.x for q in pts)) / 2; cy = (min(q.y for q in pts) + max(q.y for q in pts)) / 2
        mz = min(q.z for q in pts)
        for o in imp:
            if o.parent is None: o.location += Vector((x - cx, 3.6 - cy, -mz))
    # ground, sun, sky
    me = bpy.data.meshes.new("D_Ground"); me.from_pydata([(-80, -80, 0), (80, -80, 0), (80, 80, 0), (-80, 80, 0)], [], [(0, 1, 2, 3)])
    g = bpy.data.objects.new("D_Ground", me); coll.objects.link(g)
    gm = bpy.data.materials.new("D_Grass"); gm.use_nodes = True
    gb = next(n for n in gm.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    gb.inputs["Base Color"].default_value = (*lin("#4ACA46"), 1); gb.inputs["Roughness"].default_value = 0.9
    me.materials.append(gm)
    sd = bpy.data.lights.new("D_Sun", "SUN"); sd.energy = 3.2; sd.color = (1.0, 0.93, 0.80); sd.angle = math.radians(8)
    sun = bpy.data.objects.new("D_Sun", sd); coll.objects.link(sun)
    sun.rotation_euler = (math.radians(40), math.radians(8), math.radians(-25))
    w = sc.world; w.use_nodes = True
    bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs[0].default_value = (0.42, 0.68, 1.0, 1); bg.inputs[1].default_value = 0.9
    sc.render.film_transparent = False
    for eng in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT"):
        try: sc.render.engine = eng; break
        except TypeError: pass
    try: sc.eevee.taa_render_samples = 64
    except Exception: pass
    try: sc.view_settings.view_transform = "Standard"
    except TypeError: pass
    cd = bpy.data.cameras.new("D_Cam"); cam = bpy.data.objects.new("D_Cam", cd); coll.objects.link(cam); sc.camera = cam

    def shot(loc, look, lens, rx, ry, path):
        cd.lens = lens; cam.location = Vector(loc)
        cam.rotation_euler = (Vector(look) - cam.location).to_track_quat("-Z", "Y").to_euler()
        sc.render.resolution_x, sc.render.resolution_y = rx, ry; sc.render.resolution_percentage = 100
        sc.render.filepath = path; bpy.ops.render.render(write_still=True)

    shot((0, -9.5, 12.1), (0, 2.0, 4.3), 35, 1280, 720, os.path.join(ns["REVIEW"], "scene_game.png"))
    tgt = Vector((-3.1, 0.5, 4.55)); d = (Vector((0, -9.5, 12.1)) - Vector((0, 2.0, 4.3))).normalized()
    shot(tgt + d * 7.2, tgt, 50, 1024, 512, os.path.join(ns["REVIEW"], "closeup.png"))


scene_renders()
print("CHECKS", "ALL OK" if all(ok for _, ok in checks) else "SOME FAILED")
