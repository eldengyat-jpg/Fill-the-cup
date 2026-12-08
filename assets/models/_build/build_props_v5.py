"""Pour or Lose! [1v1] - glass, bottle and duel table, v5 pass (backlog item 5: "cups, bottles, tables look ugly").

Target: the owner-approved sheets assets/ui/sheets/world/w8_bottle_and_glass.webp and w2_duel_table.webp.
In game (docs/screens/audit-2026-12-08/05-table.jpg) the v3 glass read as a white ghost, the bottle as a medicine jar
and the table as a plain plank bench.

Contract with the scripts (WorldBuilder, ViewModel, TableClient), unchanged from v3/v4 so no script edits are needed:
- part names: Glass + Liquid (+ Trim), Bottle + Cap + Liquid (+ Label -> BottleLabel), DuelTable + Divider;
- Glass part bbox 1.06 x 1.06 x 1.48 (rim r 0.53, ViewModel GLASS_R/GLASS_H); liquid r 0.42, base 0.205, full 1.16;
- Bottle part bbox z 0-2.0 (grip 0.62 above the bottom = Position - 0.38), liquid r 0.535, base 0.12, full 1.0,
  spout = neck top at 2.0;
- DuelTable bbox 10.5 x 5.5 x 3.6 (top 3.6), thin underside on the sitters' side (+Y) so knees clear, legs at X +-4.4;
  Divider 0.55 tall on top at X = 0;
- no modelled tick marks: WorldBuilder adds the 25/50/75/100 % ticks.

Run headless:  blender -b --factory-startup --python build_props_v5.py
Writes FBX/GLB/previews into THIS checkout's assets/models (ROOT derived from this file), plus
_build/review/<name>_game.png: the in-game look (shell about 0.55 transparent, orange juice at 70 %).
"""
import os, sys, math

HERE = os.path.dirname(os.path.abspath(globals().get("__file__") or globals()["POL_V5_FILE"]))
LIB = os.path.join(HERE, "build_models.py")
ns = {"__name__": "pol_lib", "__file__": LIB}
exec(compile(open(LIB, encoding="utf-8").read(), LIB, "exec"), ns)
ns["ROOT"] = os.path.dirname(HERE)
ns["REVIEW"] = os.path.join(HERE, "review")
B, M, Vector, lc, origin, paint_top = ns["B"], ns["M"], ns["Vector"], ns["lc"], ns["origin"], ns["paint_top"]
import bpy

GLASS_TINT = "#BFE6FF"      # light blue: the shell keeps an outline at Transparency 0.55 instead of a white ghost
FROST, RIM = "#E3F5FF", "#F4FBFF"
LIQ = "#D6D6D6"             # near-white; MeshPart.Color tints it per drink


def m_glass(c):
    g = B("Glass", light=False)
    # Same outer silhouette and floor as v3 (contract), a touch more taper so it reads as a tumbler, light-blue tint.
    g.lathe([(0, 0), (0.40, 0), (0.45, 0.012), (0.468, 0.045), (0.472, 0.10), (0.524, 1.41), (0.531, 1.445),
             (0.522, 1.472), (0.503, 1.48), (0.485, 1.474), (0.476, 1.45), (0.437, 0.25), (0.432, 0.222),
             (0.415, 0.203), (0.38, 0.195), (0, 0.195)], GLASS_TINT, steps=32)
    glass = g.obj(c)
    # Trim (opaque): frosted base puck inside the clear floor, rolled rim band, small gold star at the 100 % line.
    t = B("Trim", w=0.015, seg=1, light=False)
    t.cyl(0.43, 0.425, 0.15, FROST, loc=(0, 0, 0.025), seg=32, w=0.02, bseg=1)
    ns["torus"](t, 0.527, 0.024, RIM, loc=(0, 0, 1.448), n=32, m=8)   # rolled rim band round the lip
    t.star(0.085, 0.04, 0.04, "#FFC93C", loc=(0.27, -0.53, 1.30), rot=(90, 0, 0))
    trim = t.obj(c)
    L = B("Liquid", w=0.04, seg=2, light=False)
    L.cyl(0.42, 0.42, 1.16, LIQ, loc=(0, 0, 0.205), seg=32)
    liq = L.obj(c)
    paint_top(liq, "#FFFFFF")
    origin(liq, (0, 0, 0.205))
    return [glass, liq, trim], dict(
        cls={"Glass": "small", "Liquid": "small", "Trim": "small"}, cap=2500, sym={"Glass": "X", "Liquid": "X", "Trim": None},
        xray=True,
        pivot="Glass: bottom centre; bbox centre 0.74 up. Liquid: centre of its base, 0.205 above the glass bottom "
              "= Glass.Position.Y - 0.535. Trim shares the glass's bottom centre (opaque, no collision).",
        notes="v5 tumbler (sheet w8): light-blue shell (Transparency 0.55, SmoothPlastic), opaque Trim = frosted base puck, "
              "rolled white rim band and a small gold star at the 100 % line on the camera side. Glass bbox, rim r 0.53, "
              "height 1.48 and the liquid (r 0.42, base 0.205, full 1.16) are unchanged from v3.")


def m_bottle(c):
    G = (0, 0, 0.62)
    b = B("Bottle", light=False)
    # Juice bottle: rounded base, straight body (inner r 0.55 up to 1.12 for the liquid), soft dome shoulders,
    # a slimmer neck with a collar ring and a thread lip at 2.0 (spout).
    b.lathe([(0, 0), (0.40, 0), (0.53, 0.03), (0.59, 0.10), (0.60, 0.20), (0.60, 1.12), (0.59, 1.22), (0.55, 1.33),
             (0.47, 1.44), (0.36, 1.53), (0.25, 1.60), (0.215, 1.64), (0.215, 1.66), (0.28, 1.67), (0.29, 1.70),
             (0.28, 1.73), (0.215, 1.74), (0.215, 1.98), (0.20, 2.0), (0.175, 2.0), (0.17, 1.98), (0.175, 1.72),
             (0.19, 1.63), (0.30, 1.53), (0.41, 1.44), (0.50, 1.33), (0.545, 1.22), (0.55, 1.12), (0.55, 0.17),
             (0.535, 0.125), (0.49, 0.105), (0, 0.10)], GLASS_TINT, steps=24)
    bottle = b.obj(c)
    k = B("Cap", w=0.03, seg=1, light=False)
    k.cyl(0.25, 0.245, 0.24, "#F2353D", loc=(0, 0, 1.86), seg=24, w=0.04, bseg=2)     # smaller screw cap
    k.cyl(0.21, 0.205, 0.03, "#FF6B6B", loc=(0, 0, 2.095), seg=24, w=0.01, bseg=1)    # lighter top disc
    for j in range(12):                                                               # grip ribs
        a = 360 * j / 12
        k.box((0.04, 0.05, 0.17), "#D92A32", loc=(0.25 * math.cos(math.radians(a)), 0.25 * math.sin(math.radians(a)), 1.975),
              rot=(0, 0, a), w=0, seg=0)
    cap = k.obj(c)
    # Label: two side panels (sheet w8 column 2) on +-X, so the level still shows through the front and back windows.
    lb = B("Label", w=0, seg=0, light=False)
    def panel(a0, a1, r0, r1, z0, z1, col, n=10):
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
        panel(a - 64, a + 64, 0.604, 0.625, 0.40, 0.95, "#FFD23A")
        panel(a - 64, a + 64, 0.604, 0.634, 0.91, 0.98, "#E8243A")
        panel(a - 64, a + 64, 0.604, 0.634, 0.37, 0.44, "#E8243A")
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
        pivot="Grip 0.62 above the bottle bottom; Bottle, Cap and Label share it as file origin. "
              "Bottle part bbox z 0-2.0, centre 1.0: grip = Bottle.Position - 0.38 (up axis). "
              "Liquid base 0.50 below the grip = Bottle.Position - 0.88; Liquid.Position = that + Size.Y/2.",
        notes="v5 juice bottle (sheet w8): light-blue shell (Transparency 0.5), slimmer neck with a collar ring, smaller "
              "red ribbed cap, Label = yellow side panels with red stripes on +-X, so the level shows through the front "
              "and back windows (Label imports as BottleLabel). Liquid r 0.535, base 0.12, full 1.0, spout at the neck "
              "top, unchanged from v3.")


def m_table(c):
    """v5 (sheet w2): one chunky orange slab with a darker border and a lighter inset top, a player-coloured stripe at
    each end (orange at Blender +X = Roblox lane 1, berry at -X), front and end aprons (none on the sitters' side),
    chunky tapered legs with feet, a rounded divider bar."""
    t = B("DuelTable", w=0.08, seg=2); dv = B("Divider", w=0.12, seg=2)
    BORDER, TOP, APRON, LEG, FOOT = "#E07A26", "#FFAD3D", "#C96F2B", "#D97F30", "#9A5222"
    t.box((10.5, 5.5, 0.42), BORDER, loc=(0, 0, 3.29), w=0.14, seg=2)            # slab z 3.08-3.50
    t.box((8.6, 4.9, 0.12), TOP, loc=(0, 0, 3.54), w=0.05, seg=1)                # inset top, top 3.60
    for sx, col in ((1, "#FF5F00"), (-1, "#FF3F86")):
        t.box((0.55, 4.9, 0.12), col, loc=(sx * 4.62, 0, 3.54), w=0.05, seg=1)   # player stripe, top 3.60
    t.box((9.6, 0.3, 0.38), APRON, loc=(0, -2.45, 2.89), w=0.06, seg=1)          # front apron (camera side)
    for sx in (-1, 1):
        t.box((0.3, 4.3, 0.38), APRON, loc=(sx * 4.95, -0.15, 2.89), w=0.06, seg=1)   # end aprons
    for x in (-4.4, 4.4):
        for y in (-1.9, 1.9):
            t.box((0.95, 0.95, 3.0), LEG, loc=(x, y, 1.6), taper=1.12, w=0.1, seg=2)  # legs, wider at the top
            t.box((1.15, 1.15, 0.22), FOOT, loc=(x, y, 0.11), w=0.06, seg=1)          # feet
        t.box((0.4, 2.85, 0.4), APRON, loc=(x, 0, 0.75), w=0.06, seg=1)               # side stretchers
    dv.box((0.55, 5.0, 0.42), "#B8692A", loc=(0, 0, 3.81))                       # divider bar 3.60-4.02
    dv.box((0.42, 4.86, 0.13), "#E08A3A", loc=(0, 0, 4.085), w=0.05, seg=1)      # lighter cap, top 4.15
    tab = t.obj(c); div = dv.obj(c)
    return [tab, div], dict(cls={"DuelTable": "medium", "Divider": "small"}, cap=2500, sym={"DuelTable": None, "Divider": "X"},
        pivot="Bottom centre (floor), both parts. DuelTable bbox centre is 1.80 above the floor, so top = Position.Y + 1.80.",
        notes="v5 (sheet w2): orange slab 10.5 x 5.5 with a darker border, lighter inset top (top 3.60) and a player stripe "
              "at each end (orange at Blender +X, berry at -X: check against the lane colours in Studio). Front and end "
              "aprons only, so the sitters' side (+Y) underside stays at 3.08 for knee room. Legs at X +-4.4. "
              "Divider: rounded bar 0.55 tall on top at X = 0.")


def game_look(name):
    """Render the in-game look: shell 0.55 transparent like Studio, liquid orange at 70 %."""
    col = bpy.data.collections.get("PoL_" + name)
    parts = [o for o in col.objects if o.type == "MESH"]
    shell = next(o for o in parts if o.name.endswith("__Glass") or o.name.endswith("__Bottle"))
    liq = next(o for o in parts if o.name.endswith("__Liquid"))
    old_s, old_l, old_scale = shell.data.materials[0], liq.data.materials[0], liq.scale.z
    gm = old_s.copy(); bs = next(n for n in gm.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    bs.inputs["Alpha"].default_value = 0.45; bs.inputs["Roughness"].default_value = 0.2
    try: gm.surface_render_method = "BLENDED"
    except Exception: gm.blend_method = "BLEND"
    lm = bpy.data.materials.new("PoL_PreviewJuice"); lm.use_nodes = True
    lb = next(n for n in lm.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    lb.inputs["Base Color"].default_value = (1.0, 0.33, 0.0, 1); lb.inputs["Roughness"].default_value = 0.3
    shell.data.materials[0] = gm; liq.data.materials[0] = lm; liq.scale.z = 0.7
    try:
        ns["render"](parts, os.path.join(ns["REVIEW"], name + "_game.png"), pretty=True)
    finally:
        shell.data.materials[0] = old_s; liq.data.materials[0] = old_l; liq.scale.z = old_scale
        bpy.data.materials.remove(gm); bpy.data.materials.remove(lm)


ns["MODELS"] = {"glass": m_glass, "bottle": m_bottle, "table": m_table}
ns["ONLY"] = globals().get("POL_PROPS")
stats = ns["run"]()
for nm in ("glass", "bottle"):
    if not ns["ONLY"] or nm in ns["ONLY"]:
        game_look(nm)
