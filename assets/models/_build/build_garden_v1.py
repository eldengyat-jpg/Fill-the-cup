"""Pour or Lose! [1v1] - garden + info-stage props v1.

Owner brief (2026-12-08): the ball bushes, the rock clusters and the part-built benches look bad, and the info stage
(HOW TO PLAY + leaderboard) needs a big upgrade. Concepts: assets/ui/sheets/world/w12_garden_props.webp (bushes,
rocks, benches) and w11_info_stage.webp (stage). Genre style only, all shapes original.

Only these new props; it never rebuilds the kit, the chairs or the glass / bottle / table (other sessions own those).
Run headless:  blender -b --factory-startup --python build_garden_v1.py
Writes per-model FBX/GLB/previews into THIS checkout's assets/models, plus two bundles for one Studio import each:
garden_kit.fbx (bushes, rocks, benches) and stage_kit.fbx (mascot cup, orange fan, bottle kiosk, trophy, pole, bunting).
Units 1 = 1 stud, front = -Y (Roblox front), pivot = bottom centre.
"""
import os, math, random

HERE = os.path.dirname(os.path.abspath(globals().get("__file__") or globals()["POL_GARDEN_FILE"]))
LIB = os.path.join(HERE, "build_models.py")
ns = {"__name__": "pol_lib", "__file__": LIB}
exec(compile(open(LIB, encoding="utf-8").read(), LIB, "exec"), ns)
ns["ROOT"] = os.path.dirname(HERE)                          # worktree assets/models, not the main checkout
ns["REVIEW"] = os.path.join(HERE, "review")
B, M, Vector, bmesh, bpy = ns["B"], ns["M"], ns["Vector"], ns["bmesh"], ns["bpy"]
rock, prism, torus, recolor = ns["rock"], ns["prism"], ns["torus"], ns["recolor"]

LEAF_D, LEAF, LEAF_L, LEAF_T = "#2F8A3C", "#3E9A45", "#5CC24F", "#86DC5E"
STONE, STONE_T, STONE_D = "#B8A898", "#D6CABC", "#8E8074"
WOOD, WOOD2, WOOD_D, WOOD_E = "#F0A85A", "#E39A4A", "#9A5A2C", "#F7CF92"
IRON = "#33386E"
PINK, YELLOW, WHITE, PURPLE, CYAN = "#FF6FB5", "#FFD23A", "#FFFFFF", "#9A5BEA", "#4FD8FF"


def lobe(t, r, col, loc, scale=(1, 1, 0.85), seed=0, top=LEAF_T):
    """Faceted leaf lobe: a jittered icosphere (320 tris), lighter on its up-facing facets."""
    rnd = random.Random(seed)
    def fn():
        vs = bmesh.ops.create_icosphere(t.bm, subdivisions=2, radius=r)["verts"]
        for v in vs:
            v.co += Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1))) * r * 0.07
        bmesh.ops.transform(t.bm, matrix=M(loc, (0, 0, rnd.uniform(0, 360)), scale), verts=vs)
        t.bm.normal_update()
    new = t._run(col, fn, 0, 0)
    for f in new:
        if f.normal.z > 0.75: f[t.cid] = t._ix(top)
        elif f.normal.z < -0.3: f[t.cid] = t._ix(LEAF_D)
    return new


def flower(t, x, y, z, col, r=0.5, tilt=(0, 0, 0)):
    t.star(r, r * 0.62, 0.22, col, loc=(x, y, z), rot=tilt)       # >= 0.2 deep: the star's fixed 0.06 bevel collapses thinner
    t.cyl(r * 0.36, r * 0.3, 0.08, YELLOW if col != YELLOW else "#FF9A1F", loc=(x, y, z + 0.11), rot=tilt, seg=6, w=0)


def tuft(t, x, y, s=1.0, seed=0):
    """Grass tuft: three thin leaning blades."""
    rnd = random.Random(seed)
    for k in range(3):
        a = k * 2.1 + rnd.uniform(-0.3, 0.3)
        t.gem(0.12 * s, 0.9 * s, LEAF_L if k % 2 else LEAF, loc=(x + math.cos(a) * 0.12 * s, y + math.sin(a) * 0.12 * s, 0.3 * s),
              rot=(math.degrees(math.sin(a)) * 0.35, -math.degrees(math.cos(a)) * 0.35, 0), n=3)


def ground(ob):
    bpy.context.view_layer.update()
    zmin = min(v.co.z for v in ob.data.vertices)
    ob.data.transform(ns["Matrix"].Translation((0, 0, -zmin)))
    return ob


def meta(cls, cap, notes, sym=None):
    return dict(cls=cls, cap=cap, sym=sym, pivot="Bottom centre (floor).", notes=notes)


# ------------------------------------------------------------------ bushes
def g_bush(c, name, lobes, flowers=()):
    t = B(name, w=0, light=False)
    for i, (x, y, z, r, sx, sz) in enumerate(lobes):
        lobe(t, r, LEAF if i % 2 == 0 else LEAF_L, (x, y, z), (sx, sx, sz), seed=i * 7 + len(name))
    for x, y, z, col in flowers:
        flower(t, x, y, z, col, tilt=(-45 if y < 0 else 0, 0, 0))
    ob = ground(t.obj(c, smooth=False))
    return [ob], meta({name: "rock"}, 1000, "Faceted leaf lobes (flat shaded), lighter tops. CanCollide off in game.")


def garden_bush_s(c):
    return g_bush(c, "GardenBushS", [(0, 0.1, 1.15, 1.05, 1.1, 0.95), (-0.75, 0.15, 0.75, 0.78, 1, 0.9),
                                     (0.78, 0.05, 0.8, 0.8, 1, 0.9), (0.05, -0.62, 0.62, 0.7, 1, 0.85)])


def garden_bush_w(c):
    return g_bush(c, "GardenBushW", [(0, 0.1, 1.45, 1.35, 1.1, 0.9), (-1.6, 0.2, 1.0, 1.05, 1.05, 0.88),
                                     (1.65, 0.1, 1.05, 1.08, 1.05, 0.88), (-2.45, 0, 0.62, 0.72, 1, 0.85),
                                     (2.5, -0.1, 0.62, 0.72, 1, 0.85), (-0.6, -0.85, 0.7, 0.85, 1, 0.85),
                                     (0.75, -0.8, 0.68, 0.82, 1, 0.85)])


def garden_bush_f(c):
    return g_bush(c, "GardenBushF", [(0, 0.1, 1.45, 1.35, 1.1, 0.9), (-1.6, 0.2, 1.0, 1.05, 1.05, 0.88),
                                     (1.65, 0.1, 1.05, 1.08, 1.05, 0.88), (-2.4, 0, 0.6, 0.7, 1, 0.85),
                                     (2.45, -0.1, 0.6, 0.7, 1, 0.85), (-0.6, -0.85, 0.7, 0.85, 1, 0.85),
                                     (0.75, -0.8, 0.68, 0.82, 1, 0.85)],
                  flowers=[(0.3, -0.4, 2.62, PINK), (-1.4, -0.55, 1.95, YELLOW), (1.6, -0.6, 1.95, WHITE),
                           (-0.5, 0.5, 2.55, WHITE), (2.3, -0.4, 1.25, PINK)])


# ------------------------------------------------------------------ rock clusters
def g_rocks(c, name, stones, tufts, bush=()):
    t = B(name, w=0, light=False)
    for i, (x, y, w_, d, h, rz) in enumerate(stones):
        ca, sa = math.cos(math.radians(rz)), math.sin(math.radians(rz))
        def st(z, k):
            return (x, y, z, w_ / 2 * k, d / 2 * k)
        rock(t, [st(0, 0.92), st(h * 0.35, 1.0), st(h * 0.8, 0.82), st(h, 0.55)], STONE, top=STONE_T, jit=0.06 * h,
             seed=i * 11 + len(name), w=0.08, cut=0.55)
    for f in t.bm.faces:                                        # dark undersides / lower sides
        f.normal_update()
        if f[t.cid] == t._ix(STONE) and f.calc_center_median().z < 0.25: f[t.cid] = t._ix(STONE_D)
    for i, (x, y, s) in enumerate(tufts):
        tuft(t, x, y, s * 0.6, seed=i)
    for i, (x, y, z, r) in enumerate(bush):
        lobe(t, r, LEAF if i % 2 == 0 else LEAF_L, (x, y, z), (1.05, 1.05, 0.9), seed=40 + i)
    ob = ground(t.obj(c, smooth=False))
    return [ob], meta({name: "rock"}, 1000, "2-4 faceted warm-grey rocks leaning together, grass tufts at the foot. "
                      "Model colour already final: do not tint in Studio.")


def garden_rock_s(c):
    return g_rocks(c, "GardenRockS", [(-0.15, 0.1, 1.5, 1.3, 1.6, 15), (0.65, -0.35, 0.9, 0.8, 0.85, -20)],
                   [(-0.9, -0.55, 0.8), (0.95, -0.75, 0.7)])


def garden_rock_m(c):
    return g_rocks(c, "GardenRockM", [(-0.4, 0.15, 2.6, 2.1, 2.3, 10), (1.15, -0.4, 1.4, 1.3, 1.3, -25),
                                      (-1.55, -0.6, 1.0, 0.9, 0.75, 30)],
                   [(0.2, -1.15, 1.0), (-2.0, -0.2, 0.85), (1.9, 0.3, 0.8)])


def garden_rock_l(c):
    return g_rocks(c, "GardenRockL", [(-0.6, 0.0, 3.4, 2.4, 1.9, 5), (1.6, -0.3, 1.6, 1.5, 1.2, -20),
                                      (-2.4, -0.55, 1.2, 1.1, 0.8, 25), (0.5, -1.1, 0.9, 0.8, 0.55, 40)],
                   [(-1.2, -1.35, 1.0), (2.6, -0.8, 0.85), (-3.0, 0.4, 0.8)],
                   bush=[(0.9, 0.75, 2.0, 0.95), (1.75, 0.55, 1.55, 0.75), (0.15, 0.9, 1.55, 0.7)])


# ------------------------------------------------------------------ benches (sitter faces -Y, seat top 1.5)
def garden_bench_iron(c):
    t = B("GardenBenchIron", w=0.05, seg=1)
    for s in (-1, 1):
        x = s * 2.15
        t.box((0.26, 0.3, 1.38), IRON, loc=(x, -0.45, 0.69))                                    # front leg
        t.box((0.26, 0.3, 2.95), IRON, loc=(x, 0.5, 1.47), rot=(-8, 0, 0))                     # rear leg + back upright
        t.box((0.26, 1.25, 0.24), IRON, loc=(x, 0.02, 1.27))                                   # seat rail
        t.box((0.26, 1.15, 0.22), IRON, loc=(x, -0.02, 2.12))                                  # armrest
        t.cyl(0.26, 0.26, 0.26, IRON, loc=(x - 0.13, -0.58, 1.86), rot=(0, 90, 0), seg=10)     # armrest scroll
        t.box((0.26, 0.22, 0.75), IRON, loc=(x, -0.58, 1.6))                                   # armrest post
        t.box((0.46, 0.5, 0.14), IRON, loc=(x, -0.45, 0.07))                                   # feet
        t.box((0.46, 0.5, 0.14), IRON, loc=(x, 0.42, 0.07))
    for k, y in enumerate((-0.5, -0.05, 0.4)):
        t.box((4.5, 0.4, 0.16), WOOD if k % 2 == 0 else WOOD2, loc=(0, y, 1.42), w=0.05, seg=1)       # seat slats, top 1.5
    for k, z in enumerate((2.05, 2.6)):
        t.box((4.5, 0.14, 0.4), WOOD2 if k % 2 == 0 else WOOD, loc=(0, 0.55 + (z - 1.5) * 0.14, z), rot=(-8, 0, 0), w=0.05, seg=1)
    ob = ground(t.obj(c))
    return [ob], meta({"GardenBenchIron": "small"}, 1500, "Oak slat bench with navy iron side frames. Sitter faces -Y.", "X")


def garden_bench_log(c):
    t = B("GardenBenchLog", w=0.08, seg=1)
    seat = t.box((5.0, 1.3, 0.5), WOOD, loc=(0, -0.05, 1.25), w=0.14, seg=2)                       # split log seat, top 1.5
    t.cyl(0.42, 0.42, 5.2, WOOD, loc=(-2.6, 0.55, 2.55), rot=(0, 90, 0), seg=10, w=0.06, bseg=1)       # back log
    for s in (-1, 1):
        t.box((0.55, 0.55, 1.05), WOOD_D, loc=(s * 1.9, -0.45, 0.52), rot=(-8, s * 8, 0))            # stubby legs
        t.box((0.55, 0.55, 1.05), WOOD_D, loc=(s * 1.9, 0.35, 0.52), rot=(8, s * 8, 0))
        t.box((0.42, 0.42, 1.2), WOOD_D, loc=(s * 1.6, 0.5, 1.95))                                   # back posts
    for x in (-1.2, 0.3, 1.6):
        t.box((0.9, 0.04, 0.06), WOOD_D, loc=(x, -0.72, 1.32))                                       # bark cracks on the front
    t.bm.normal_update()
    for f in t.bm.faces:                                                                            # end grain on log ends
        if f[t.cid] == t._ix(WOOD) and abs(f.normal.x) > 0.8: f[t.cid] = t._ix(WOOD_E)
    ob = ground(t.obj(c))
    return [ob], meta({"GardenBenchLog": "small"}, 1500, "Chunky log bench, split-log seat and a round back log.")


# ------------------------------------------------------------------ stage props
def stage_cup(c):
    """Giant happy juice cup with a domed purple lid and a striped bent straw (the stage mascot)."""
    t = B("StageCup", w=0.06, seg=1)
    CUP, CUP2 = "#FFB52E", "#FFC94A"
    t.lathe([(0, 0), (2.6, 0), (2.75, 0.2), (3.4, 7.6), (0, 7.6)], CUP, steps=20)
    t.lathe([(0, 7.4), (3.75, 7.4), (3.85, 7.7), (3.85, 8.3), (3.7, 8.5), (0, 8.5)], "#E2D6FF", steps=20)   # lid rim
    t.lathe([(0, 8.4), (3.3, 8.4), (3.05, 9.3), (2.4, 10.0), (1.4, 10.4), (0, 10.5)], "#B79CFF", steps=20)   # dome lid
    t.lathe([(0, 1.0), (2.98, 1.0), (3.3, 6.2), (0, 6.2)], CUP2, steps=20)                         # lighter juice band (front)
    # straw: striped vertical run, then a bend toward +X
    for k in range(6):
        t.cyl(0.6, 0.6, 0.8, WHITE if k % 2 == 0 else "#FF4F7A", loc=(0.6, 0.3, 9.6 + k * 0.8), seg=10, w=0.03)
    for k in range(3):
        t.cyl(0.6, 0.6, 0.8, "#FF4F7A" if k % 2 == 0 else WHITE, loc=(0.6 + k * 0.62, 0.3, 14.4 + k * 0.5), rot=(0, 52, 0), seg=10, w=0.03)
    # face on the front (-Y): happy closed eyes, open smile with tongue, blush. surf() = the cup wall at (x, z)
    # (a lathe vertex sits exactly at -Y, so the wall is at -r there and a chord further in at the sides).
    def surf(x, z):
        r = 2.75 + (3.4 - 2.75) * (z - 0.2) / 7.4
        return -math.sqrt(max(r * r - x * x, 0.01)) * 0.99
    INK = "#3A1E10"
    for s in (-1, 1):
        for a in (-1, 1):                                                                   # ^ eye: two tilted bars
            x = s * 1.3 + a * 0.36
            t.box((0.95, 0.4, 0.3), INK, loc=(x, surf(x, 5.3) + 0.08, 5.3 + 0.16), rot=(0, a * s * -32, 0), w=0.06)
        t.cyl(0.55, 0.55, 0.14, "#FF8FB8", loc=(s * 2.0, surf(s * 2.0, 4.0) + 0.06, 4.0), rot=(90, 0, 0), seg=12, w=0)
    mouth = [(1.25 * math.cos(math.pi + math.pi * i / 10), 4.3 + 1.15 * math.sin(math.pi + math.pi * i / 10)) for i in range(11)]
    prism(t, mouth, 0.4, INK, loc=(0, surf(0.6, 3.7) + 0.1, 0), w=0.05, seg=1)
    tongue = [(0.68 * math.cos(math.pi + math.pi * i / 8), 3.48 + 0.46 * math.sin(math.pi + math.pi * i / 8)) for i in range(9)]
    prism(t, tongue, 0.1, "#FF5A6E", loc=(0, surf(0.6, 3.7) - 0.14, 0), w=0.03, seg=1)
    ob = ground(t.obj(c))
    return [ob], meta({"StageCup": "medium"}, 4000, "Giant mascot juice cup (8.5 tall to the lid, straw to ~15.7). Face on -Y.")


def stage_orange(c):
    """Half orange slice standing up as a fan (flat face -Y)."""
    t = B("StageOrange", w=0.06, seg=1)
    R, n = 6.0, 16
    half = lambda r, y0=0: [(r * math.cos(math.pi * i / n), y0 + r * math.sin(math.pi * i / n)) for i in range(n + 1)]
    prism(t, half(R), 0.9, "#FF8A1F", loc=(0, 0, 0), w=0.1, seg=2)                       # rind
    prism(t, half(R - 0.45), 0.2, "#FFF3D6", loc=(0, -0.5, 0), w=0.04, seg=1)           # pith ring
    for k in range(6):                                                                    # flesh wedges
        a0, a1 = math.pi * k / 6 + 0.05, math.pi * (k + 1) / 6 - 0.05
        pts = [(0.35 * math.cos((a0 + a1) / 2), 0.35 * math.sin((a0 + a1) / 2))]
        pts += [((R - 0.85) * math.cos(a0 + (a1 - a0) * j / 3), (R - 0.85) * math.sin(a0 + (a1 - a0) * j / 3)) for j in range(4)]
        prism(t, pts, 0.16, "#FFB52E" if k % 2 == 0 else "#FFC24A", loc=(0, -0.66, 0), w=0.05, seg=1)
    for k in range(6):                                                                    # juice glints
        a = math.pi * (k + 0.5) / 6
        t.box((0.5, 0.1, 0.22), "#FFE7A8", loc=(3.2 * math.cos(a), -0.76, 3.2 * math.sin(a)), rot=(0, -math.degrees(a), 0), w=0.03)
    ob = ground(t.obj(c))
    return [ob], meta({"StageOrange": "medium"}, 4000, "Half orange slice fan, R 6, rind 0.9 thick, face -Y.", "X")


def stage_kiosk(c):
    """Juice kiosk with a striped awning and a giant juice bottle on the roof."""
    t = B("StageKiosk", w=0.08, seg=1)
    CREAM, CREAM_E = "#FFF0CF", "#E8CE9A"
    t.box((8.0, 5.0, 3.4), CREAM, loc=(0, 0.3, 1.7), w=0.12, seg=2)                         # counter body
    t.box((7.4, 0.2, 2.2), "#FF9A2E", loc=(0, -2.25, 1.6), w=0.06)                          # orange front panel
    for x in (-2.4, 0, 2.4):
        t.box((0.18, 0.12, 1.9), "#FFC24A", loc=(x, -2.38, 1.6), w=0.03)                    # panel slats
    t.box((8.6, 5.6, 0.4), WOOD, loc=(0, 0.2, 3.6), w=0.1, seg=2)                           # wood counter top
    t.box((8.0, 0.6, 3.2), CREAM_E, loc=(0, 2.5, 5.4), w=0.1)                               # back wall
    t.box((6.8, 0.2, 2.5), "#6B3A2A", loc=(0, 2.15, 5.15), w=0.04)                          # dark window
    for s in (-1, 1):
        t.box((0.7, 0.7, 3.2), CREAM_E, loc=(s * 3.65, -2.0, 5.4), w=0.1)                   # front posts
        t.box((0.7, 4.6, 3.2), CREAM, loc=(s * 3.65, 0.3, 5.4), w=0.1)                      # side walls
    t.box((8.6, 5.6, 0.5), CREAM_E, loc=(0, 0.3, 7.2), w=0.12, seg=2)                       # roof slab
    for k in range(8):                                                                      # striped awning, sloping to the front
        x = -3.85 + k * 1.1
        t.box((1.1, 2.6, 0.22), PINK if k % 2 == 0 else WHITE, loc=(x, -3.0, 6.55), rot=(-22, 0, 0), w=0.04)
        t.box((1.1, 0.2, 0.75), WHITE if k % 2 == 0 else PINK, loc=(x, -4.3, 5.75), w=0.04)                     # valance
    for x in (-2.2, 1.8):                                                                   # two drinks on the counter
        t.cyl(0.42, 0.52, 1.0, "#FFD23A" if x < 0 else "#FF6FB5", loc=(x, -1.4, 3.8), seg=10, w=0.04)
        t.cyl(0.08, 0.08, 1.0, WHITE, loc=(x + 0.15, -1.4, 4.5), rot=(0, 14, 0), seg=6, w=0)
    # giant bottle on the roof
    t.lathe([(0, 7.45), (2.2, 7.45), (2.45, 7.7), (2.55, 11.4), (2.2, 12.4), (1.1, 13.2), (1.0, 13.8), (0, 13.8)], "#FFB52E", steps=18)
    t.lathe([(0, 9.0), (2.6, 9.0), (2.6, 10.6), (0, 10.6)], WHITE, steps=18)                 # label band
    t.lathe([(0, 13.6), (1.25, 13.6), (1.3, 14.9), (1.15, 15.1), (0, 15.1)], PURPLE, steps=18)   # cap
    t.lathe([(0, 11.6), (2.05, 11.6), (1.75, 12.25), (0, 12.25)], "#FFD98A", steps=18)       # glint shoulder
    drop = [(0.55 * math.cos(math.pi * (1 + i / 6)) * 1.0, 9.8 + 0.5 * math.sin(math.pi * (1 + i / 6))) for i in range(7)] + [(0, 10.6)]
    prism(t, drop, 0.12, "#FF8A1F", loc=(0, -2.62, 0), w=0.03, seg=1)                       # juice drop on the label
    ob = ground(t.obj(c))
    return [ob], meta({"StageKiosk": "building"}, 10000, "Juice kiosk (8.6 wide, counter top 3.8) with striped awning; "
                      "giant juice bottle on the roof, cap top ~15.1. Front -Y.", None)


def stage_trophy(c):
    t = B("StageTrophy", w=0.05, seg=1)
    G, GD, GL = "#FFC93C", "#E0A21F", "#FFE59A"
    t.box((2.6, 2.0, 0.5), "#7A3FD0", loc=(0, 0, 0.25), w=0.08, seg=2)                       # purple base
    t.box((2.1, 1.6, 0.6), GD, loc=(0, 0, 0.8), taper=0.85, w=0.06)
    t.lathe([(0, 1.1), (0.4, 1.1), (0.25, 1.5), (0.22, 2.0), (0.5, 2.25), (0, 2.25)], G, steps=12)   # stem
    t.lathe([(0, 2.2), (0.6, 2.2), (1.15, 2.7), (1.45, 3.4), (1.55, 4.1), (1.6, 4.25), (0, 4.25)], G, steps=16)   # bowl
    t.lathe([(0, 4.1), (1.45, 4.1), (1.45, 4.25), (0, 4.25)], GL, steps=16)                  # rim highlight
    for s in (-1, 1):
        torus(t, 0.55, 0.16, G, loc=(s * 1.6, 0, 3.4), rot=(90, 0, 0), n=12, m=6)            # handles
    t.star(0.55, 0.26, 0.2, GL, loc=(0, -1.58, 3.35), rot=(90, 0, 0))                         # star on the bowl front
    ob = ground(t.obj(c))
    return [ob], meta({"StageTrophy": "small"}, 1500, "Gold trophy on a purple base, 4.25 tall. Star faces -Y.", "X")


def stage_pole(c):
    """Candy-striped pole with a gold ball top: 12 tall, bands every 0.8."""
    t = B("StagePole", w=0.04, seg=1)
    t.box((1.3, 1.3, 0.6), "#FFF0CF", loc=(0, 0, 0.3), w=0.08, seg=2)
    for k in range(14):
        t.cyl(0.36, 0.36, 0.8, WHITE if k % 2 == 0 else "#FF4F7A", loc=(0, 0, 0.6 + k * 0.8), rot=(0, 0, k * 20), seg=10, w=0.02)
    t.cyl(0.5, 0.45, 0.25, "#E0A21F", loc=(0, 0, 11.8), seg=10, w=0.03)
    t.ball(0.62, "#FFC93C", loc=(0, 0, 12.6), u=12, v=8)
    ob = ground(t.obj(c))
    return [ob], meta({"StagePole": "small"}, 1500, "Candy pole, gold ball top at 13.2.", "XY")


def stage_bunting(c):
    """Bunting span 12 studs along X between two pole tops, sagging 1.2; triangle flags face -Y."""
    t = B("StageBunting", w=0.02, seg=1)
    L, sag, n = 12.0, 1.2, 9
    yz = lambda x: -sag * (1 - (2 * x / L) ** 2)
    pts = [(-L / 2 + L * i / 12, yz(-L / 2 + L * i / 12)) for i in range(13)]
    for (x0, z0), (x1, z1) in zip(pts, pts[1:]):
        ln = math.hypot(x1 - x0, z1 - z0)
        t.box((ln + 0.04, 0.08, 0.08), "#5A3A2A", loc=((x0 + x1) / 2, 0, (z0 + z1) / 2), rot=(0, -math.degrees(math.atan2(z1 - z0, x1 - x0)), 0), w=0)
    cols = (PINK, YELLOW, PURPLE, CYAN)
    for i in range(n):
        x = -L / 2 + L * (i + 0.5) / n
        z = yz(x)
        prism(t, [(x - 0.5, z), (x, z - 1.15), (x + 0.5, z)][::-1], 0.08, cols[i % 4], loc=(0, 0, 0), w=0.02, seg=1)
    ob = t.obj(c)
    bpy.context.view_layer.update()
    return [ob], meta({"StageBunting": "small"}, 1500, "Pivot = string ends (z 0 at the ends). Scale X for other spans.")


GARDEN = {"garden_bush_s": garden_bush_s, "garden_bush_w": garden_bush_w, "garden_bush_f": garden_bush_f,
          "garden_rock_s": garden_rock_s, "garden_rock_m": garden_rock_m, "garden_rock_l": garden_rock_l,
          "garden_bench_iron": garden_bench_iron, "garden_bench_log": garden_bench_log}
STAGE = {"stage_cup": stage_cup, "stage_orange": stage_orange, "stage_kiosk": stage_kiosk, "stage_trophy": stage_trophy,
         "stage_pole": stage_pole, "stage_bunting": stage_bunting}


def bundle(models, path):
    """One FBX holding every model of a kit, each mesh named after its model part (GardenBushS ...), so one Studio
    Import 3D brings the whole kit. Objects keep the row offsets run() gave them; Studio re-pivots each part."""
    parts = []
    for name in models:
        coll = bpy.data.collections.get("PoL_" + name)
        for o in coll.objects:
            o.name = o.name.split("__")[-1]; o.data.name = o.name
            parts.append(o)
    ns["export_fbx"](parts, path)
    ns["export_glb"](parts, path[:-4] + ".glb")
    print("bundle", path, [o.name for o in parts])


def build(names=None):
    ns["MODELS"] = {k: v for k, v in {**GARDEN, **STAGE}.items() if not names or k in names}
    ns["ONLY"] = None
    st = ns["run"]()
    if not names:
        bundle(GARDEN, os.path.join(ns["ROOT"], "garden_kit.fbx"))
        bundle(STAGE, os.path.join(ns["ROOT"], "stage_kit.fbx"))
    return st


if globals().get("POL_RUN_GARDEN", True):
    build(globals().get("POL_GARDEN"))
