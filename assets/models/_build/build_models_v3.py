"""Pour or Lose! [1v1] - Roblox-ready low-poly models.

Run inside Blender 5.x (MCP execute_blender_code: exec(open(path).read())) or headless:
    blender -b --factory-startup --python build_models.py
Builds every model in its own scene "PoL_Models" (never touches other scenes), runs the LihFolk
quality gate on every mesh part, exports assets/models/<name>.fbx, renders
assets/models/previews/<name>.png and rewrites assets/models/README.md.

Units: 1 Blender unit = 1 stud. Front of every model = -Y in Blender (= -Z LookVector in Roblox after
the FBX axis conversion). Players sit on the +Y side of the table, facing -Y.
"""
import bpy, bmesh, math, os, sys, json, random
from mathutils import Vector, Matrix, Euler

SKILL = r"C:\Users\Administrator\.claude\plugins\cache\lihfolk\lihfolk\2.5.0\skills\roblox-blender-modeling\scripts"
ROOT = r"C:\Users\Administrator\Documents\SLOP GAME FILL UP THE CUP\assets\models"
REVIEW = os.environ.get("POL_REVIEW", os.path.join(ROOT, "_build", "review"))
sys.path.append(SKILL)
import importlib, lihfolk_bpy as lf, lihfolk_curves as lc
importlib.reload(lf); importlib.reload(lc)

ONLY = globals().get("POL_ONLY")      # optional list of model names to rebuild

# ------------------------------------------------------------------ palette
WOOD, WOOD2, WOOD_D, WOOD_M = "#F0A85A", "#E39A4A", "#9A5A2C", "#C27838"     # warm honey oak
GLASS, JUICE, JUICE_TOP = "#EAF9FF", "#FF8000", "#FFC23D"
LIQUID_TINT = "#D6D6D6"   # liquids ship near-white; MeshPart.Color sets the drink colour in Studio
GOLD, GOLD_D, PURPLE, PURPLE_D = "#FFC93C", "#E0A21F", "#8E44D9", "#6C2DB0"
CREAM = "#FFF0CF"


# ------------------------------------------------------------------ scene
def scene():
    sc = bpy.data.scenes.get("PoL_Models") or bpy.data.scenes.new("PoL_Models")
    if bpy.context.window:
        bpy.context.window.scene = sc
    sc.unit_settings.system = "NONE"; sc.unit_settings.scale_length = 1.0
    return sc


def collection(name):
    sc = bpy.context.scene
    old = bpy.data.collections.get(name)
    if old:
        for o in list(old.objects):
            me = o.data; bpy.data.objects.remove(o, do_unlink=True)
            if me and me.users == 0: bpy.data.meshes.remove(me)
        bpy.data.collections.remove(old)
    c = bpy.data.collections.new(name); sc.collection.children.link(c)
    return c


def M(loc=(0, 0, 0), rot=(0, 0, 0), scale=(1, 1, 1)):
    return (Matrix.Translation(Vector(loc)) @ Euler([math.radians(a) for a in rot]).to_matrix().to_4x4()
            @ Matrix.Diagonal((*scale, 1)))


def _smooth(e0, e1, x):
    t = min(max((x - e0) / (e1 - e0), 0.0), 1.0)
    return t * t * (3 - 2 * t)


class B:
    """Cartoon mesh builder. Closed primitives in one bmesh; each primitive gets its own bevel
    (width clamped to 0.3 x its thinnest side, edges sharper than `angle` only) and one flat colour.
    obj() then paints the vertex colours: bevel-edge highlight, per-shell contact AO at the bottom,
    and (light=True, static props only) a soft top-light / dark underside. Rotation-proof paint only
    (light=False) for held or tilted items."""
    def __init__(s, name, w=0.08, seg=2, angle=35, light=True):
        s.name, s.w, s.seg, s.angle, s.light = name, w, seg, angle, light
        s.bm = bmesh.new(); s.cid = s.bm.faces.layers.int.new("cid"); s.bev = s.bm.faces.layers.int.new("bev")
        s.pal = []

    def _ix(s, col):
        if col not in s.pal: s.pal.append(col)
        return s.pal.index(col)

    def _run(s, col, fn, w=None, seg=None, alt=None):
        before = set(s.bm.faces); fn()
        new = [f for f in s.bm.faces if f not in before]
        i, ia = s._ix(col), s._ix(alt or col)
        for f in new: f[s.cid] = f[s.cid] if alt is not None and f[s.cid] == ia else i
        w = s.w if w is None else w; seg = s.seg if seg is None else seg
        if w > 0 and seg > 0:
            vs = list({v for f in new for v in f.verts})
            lo, hi = lf._bounds([v.co for v in vs]); dims = [d for d in (hi - lo) if d > 1e-4]
            w = min(w, 0.3 * min(dims)) if dims else w
            es = [e for e in {e for f in new for e in f.edges}
                  if len(e.link_faces) == 2 and e.calc_face_angle(0) > math.radians(s.angle)]
            if es:
                r = bmesh.ops.bevel(s.bm, geom=es, offset=w, segments=seg, profile=0.5, affect="EDGES",
                                    clamp_overlap=True, face_strength_mode="ALL")
                for f in r["faces"]: f[s.bev] = 1
                for f in r["faces"]:            # bevel faces inherit the colour of the face they came from
                    if f[s.cid] < 0: f[s.cid] = i
        return new

    def box(s, size, col, loc=(0, 0, 0), rot=(0, 0, 0), taper=1.0, taper_y=None, w=None, seg=None):
        """size = full extents, loc = centre. taper scales the top face (x, y)."""
        def fn():
            vs = bmesh.ops.create_cube(s.bm, size=1.0)["verts"]
            for v in vs:
                if v.co.z > 0:
                    v.co.x *= taper; v.co.y *= taper if taper_y is None else taper_y
            bmesh.ops.transform(s.bm, matrix=M(loc, rot, size), verts=vs)
        return s._run(col, fn, w, seg)

    def cyl(s, r1, r2, h, col, loc=(0, 0, 0), rot=(0, 0, 0), seg=12, sx=1.0, sy=1.0, w=None, bseg=None):
        """Base centre at loc, along local +Z."""
        def fn():
            vs = bmesh.ops.create_cone(s.bm, cap_ends=True, cap_tris=True, segments=seg, radius1=r1,
                                       radius2=r2, depth=h, matrix=Matrix.Translation((0, 0, h / 2)))["verts"]
            bmesh.ops.transform(s.bm, matrix=M(loc, rot, (sx, sy, 1)), verts=vs)
        return s._run(col, fn, w, bseg)

    def ball(s, r, col, loc=(0, 0, 0), scale=(1, 1, 1), rot=(0, 0, 0), u=10, v=6):
        def fn():
            vs = bmesh.ops.create_uvsphere(s.bm, u_segments=u, v_segments=v, radius=r)["verts"]
            bmesh.ops.transform(s.bm, matrix=M(loc, rot, scale), verts=vs)
        return s._run(col, fn, 0, 0)

    def gem(s, r, h, col, loc=(0, 0, 0), rot=(0, 0, 0), n=4):
        """Double pyramid (diamond): n-sided girdle radius r, total height h."""
        def fn():
            ring = [s.bm.verts.new((r * math.cos(2 * math.pi * j / n), r * math.sin(2 * math.pi * j / n), 0)) for j in range(n)]
            top = s.bm.verts.new((0, 0, h * 0.4)); bot = s.bm.verts.new((0, 0, -h * 0.6))
            for j in range(n):
                s.bm.faces.new((ring[j], ring[(j + 1) % n], top)); s.bm.faces.new((ring[(j + 1) % n], ring[j], bot))
            bmesh.ops.transform(s.bm, matrix=M(loc, rot), verts=ring + [top, bot])
        return s._run(col, fn, 0, 0)

    def lathe(s, prof, col, steps=16, loc=(0, 0, 0), alt=None, w=0, seg=0):
        """(r, z) profile bottom -> top; r == 0 ends become poles (closed shell). alt = checker colour."""
        ia = s._ix(alt or col)
        def fn():
            rings = []
            for r, z in prof:
                if r < 1e-6: rings.append([s.bm.verts.new((loc[0], loc[1], loc[2] + z))])
                else: rings.append([s.bm.verts.new((loc[0] + r * math.cos(2 * math.pi * j / steps),
                                                     loc[1] + r * math.sin(2 * math.pi * j / steps), loc[2] + z)) for j in range(steps)])
            for k in range(len(rings) - 1):
                A, Bq = rings[k], rings[k + 1]
                for j in range(steps):
                    j2 = (j + 1) % steps
                    if len(A) == 1: f = s.bm.faces.new((A[0], Bq[j], Bq[j2]))
                    elif len(Bq) == 1: f = s.bm.faces.new((A[j], A[j2], Bq[0]))
                    else: f = s.bm.faces.new((A[j], A[j2], Bq[j2], Bq[j]))
                    f[s.cid] = ia if (alt and (j + k) % 2) else -1
        return s._run(col, fn, w, seg, alt)

    def loft(s, stations, col, w=0, seg=0):
        """stations: [(centre, xdir, ydir, half_w, half_h)] -> closed rectangular tube with quad end caps."""
        def fn():
            rings = []
            for c, xd, yd, hw, hh in stations:
                c, xd, yd = Vector(c), Vector(xd).normalized(), Vector(yd).normalized()
                rings.append([s.bm.verts.new(c + xd * a * hw + yd * b * hh) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
            for A, Bq in zip(rings, rings[1:]):
                for j in range(4):
                    s.bm.faces.new((A[j], A[(j + 1) % 4], Bq[(j + 1) % 4], Bq[j]))
            s.bm.faces.new(rings[0][::-1]); s.bm.faces.new(rings[-1])
        return s._run(col, fn, w, seg)

    def star(s, ro, ri, depth, col, loc=(0, 0, 0), rot=(0, 0, 0), n=5):
        """Chunky 5-point star in the XY plane, extruded `depth` along Z (closed shell)."""
        def fn():
            pts = [(ro if k % 2 == 0 else ri) for k in range(2 * n)]
            ring = lambda z: [s.bm.verts.new((r * math.cos(math.pi / 2 + math.pi * k / n), r * math.sin(math.pi / 2 + math.pi * k / n), z)) for k, r in enumerate(pts)]
            A, Bq = ring(-depth / 2), ring(depth / 2)
            ca, cb = s.bm.verts.new((0, 0, -depth / 2)), s.bm.verts.new((0, 0, depth / 2))
            m = 2 * n
            for k in range(m):
                k2 = (k + 1) % m
                s.bm.faces.new((A[k], A[k2], Bq[k2], Bq[k])); s.bm.faces.new((A[k2], A[k], ca)); s.bm.faces.new((Bq[k], Bq[k2], cb))
            bmesh.ops.transform(s.bm, matrix=M(loc, rot), verts=A + Bq + [ca, cb])
        return s._run(col, fn, 0.06, 1)

    def _paint(s):
        """Per-corner sRGB colours, in bmesh face/loop order (to_mesh keeps that order)."""
        bm = s.bm; bm.normal_update()
        shell = {}; n = 0
        for f in bm.faces:
            if f in shell: continue
            shell[f] = n; st = [f]
            while st:
                g = st.pop()
                for e in g.edges:
                    for h in e.link_faces:
                        if h not in shell: shell[h] = n; st.append(h)
            n += 1
        zr = {}
        for f, i in shell.items():
            lo, hi = zr.get(i, (1e9, -1e9))
            for v in f.verts: lo, hi = min(lo, v.co.z), max(hi, v.co.z)
            zr[i] = (lo, hi)
        out = []
        for f in bm.faces:
            base = lc.hex_rgb(s.pal[max(f[s.cid], 0)])
            if f[s.bev]:                                   # chamfer catches the light
                base = tuple(c + (1 - c) * 0.22 for c in base)
            k = 1.0
            if s.light:
                nz = f.normal.z
                k = 1.06 if nz > 0.6 else (0.80 if nz < -0.6 else 1.0)
            lo, hi = zr[shell[f]]
            cols = []
            for l in f.loops:
                ao = 1.0
                if hi - lo > 0.25:
                    ao = 0.70 + 0.30 * _smooth(0.0, 0.5, (l.vert.co.z - lo) / (hi - lo))
                m = k * ao
                c3 = [x * m for x in base]                 # darker AND more saturated in shadow (cartoon, not muddy)
                gy = sum(c3) / 3; sat = 1 + (1 - m) * 0.9
                cols.append(tuple(min(max(gy + (x - gy) * sat, 0), 1) for x in c3))
            out.append(cols)
        return out

    def obj(s, coll, name=None, smooth=True):
        name = name or s.name
        bmesh.ops.recalc_face_normals(s.bm, faces=s.bm.faces)
        cols = s._paint()
        me = bpy.data.meshes.new(name); s.bm.to_mesh(me); s.bm.free()
        ob = bpy.data.objects.new(name, me); coll.objects.link(ob)
        for nm in ("cid", "bev"):
            if nm in me.attributes: me.attributes.remove(me.attributes[nm])
        att = me.color_attributes.new("Col", "BYTE_COLOR", "CORNER")
        for p, fc in zip(me.polygons, cols):
            for li, c in zip(p.loop_indices, fc):
                att.data[li].color_srgb = (c[0], c[1], c[2], 1.0)
        me.color_attributes.active_color = me.color_attributes["Col"]
        me.color_attributes.render_color_index = me.color_attributes.active_color_index
        mat = lc.vertex_color_material(ob)
        bsdf = next((n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
        if bsdf is not None: bsdf.inputs["Roughness"].default_value = 0.85    # matte cartoon look in previews
        t = ob.modifiers.new("LF_Tri", "TRIANGULATE"); t.min_vertices = 5
        lf._activate(ob)
        if smooth:
            wn = ob.modifiers.new("LF_WeightedNormal", "WEIGHTED_NORMAL")
            wn.use_face_influence = True; wn.keep_sharp = True; wn.weight = 50
            bpy.ops.object.shade_smooth()
        else:
            bpy.ops.object.shade_flat()
        return ob


def fin(ob, *a, **k):
    """Kept for old call sites: bevel, paint and normals now happen per primitive in B."""
    return ob


def origin(ob, p):
    p = Vector(p); ob.data.transform(Matrix.Translation(-p)); ob.location = p
    return ob


def unit(o):
    return Vector(o).normalized()


# ------------------------------------------------------------------ models
# each returns (parts, meta); parts[0] is the main mesh. meta: cls per part, cap, sym, pivot, notes.

def m_glass(c):
    g = B("Glass", light=False)
    # v3 clean tumbler: thin straight-ish wall (flare 0.045), rounded lip, thick clear floor. One closed shell.
    g.lathe([(0, 0), (0.40, 0), (0.455, 0.012), (0.478, 0.045), (0.483, 0.10), (0.525, 1.41), (0.531, 1.445),
             (0.522, 1.472), (0.503, 1.48), (0.485, 1.474), (0.476, 1.45), (0.437, 0.25), (0.432, 0.222),
             (0.415, 0.203), (0.38, 0.195), (0, 0.195)], GLASS, steps=32)
    glass = g.obj(c)
    L = B("Liquid", w=0.04, seg=2, light=False)
    L.cyl(0.42, 0.42, 1.16, LIQUID_TINT,  # near-white: Studio tints it per drink (Color multiplies vertex colours)
          loc=(0, 0, 0.205), seg=32)
    liq = L.obj(c)
    paint_top(liq, "#FFFFFF")
    origin(liq, (0, 0, 0.205))
    return [glass, liq], dict(
        cls={"Glass": "small", "Liquid": "small"}, cap=2000, sym="X", xray=True,
        pivot="Glass: bottom centre; bbox centre 0.74 up. Liquid: centre of its base, 0.205 above the glass bottom "
              "= Glass.Position.Y - 0.535. Liquid.Position.Y = Glass.Position.Y - 0.535 + Liquid.Size.Y/2.",
        notes="v3 clean tumbler, rim radius 0.53, height 1.48 (ViewModel GLASS_R/GLASS_H). Liquid is a straight cylinder "
              "(r 0.42, full height 1.16) with a lighter top surface; fill f (0-1): Liquid.Size.Y = 1.16*f with the base fixed. "
              "Glass: SmoothPlastic, Transparency 0.6 in Studio (no refraction). Liquid: SmoothPlastic, tint by Color.")


def paint_top(ob, col):
    """Recolour faces pointing up (a liquid's surface)."""
    c = lc.hex_rgb(col); me = ob.data; att = me.color_attributes["Col"]
    for p in me.polygons:
        if p.normal.z > 0.7:
            for li in p.loop_indices: att.data[li].color_srgb = (c[0], c[1], c[2], 1.0)


def m_bottle(c):
    G = (0, 0, 0.62)                        # grip point (VM hand); Bottle bbox z 0-2.0 so grip = Position - 0.38
    b = B("Bottle", light=False)
    # v3 clear soda bottle, no label: straight body, round shoulders, neck collar, thread lip. Thick closed shell
    # (outer profile up, inner profile down) so it reads as glass when see-through.
    b.lathe([(0, 0), (0.42, 0), (0.54, 0.025), (0.59, 0.09), (0.60, 0.18), (0.60, 1.10), (0.585, 1.21), (0.535, 1.34),
             (0.44, 1.47), (0.33, 1.585), (0.265, 1.68), (0.25, 1.74), (0.30, 1.75), (0.30, 1.79), (0.25, 1.80),
             (0.245, 1.98), (0.23, 2.0), (0.20, 2.0), (0.195, 1.98), (0.20, 1.74), (0.215, 1.66), (0.28, 1.575),
             (0.39, 1.46), (0.49, 1.33), (0.538, 1.21), (0.55, 1.10), (0.55, 0.17), (0.535, 0.125), (0.49, 0.105),
             (0, 0.10)], GLASS, steps=24)
    bottle = b.obj(c)
    k = B("Cap", w=0.04, seg=2, light=False)
    k.cyl(0.305, 0.295, 0.30, "#F2353D", loc=(0, 0, 1.83), seg=24)          # screw cap over the thread lip
    k.cyl(0.255, 0.25, 0.035, "#FF6B6B", loc=(0, 0, 2.125), seg=24, w=0.012, bseg=1)   # lighter top disc
    for j in range(18):                                                    # grip ribs, flush with the cap
        a = 360 * j / 18
        k.box((0.045, 0.06, 0.22), "#D92A32", loc=(0.30 * math.cos(math.radians(a)), 0.30 * math.sin(math.radians(a)), 1.975),
              rot=(0, 0, a), w=0, seg=0)
    cap = k.obj(c)
    L = B("Liquid", w=0.05, seg=2, light=False)
    L.cyl(0.535, 0.535, 1.0, LIQUID_TINT, loc=(0, 0, 0.12), seg=32)
    liq = L.obj(c)
    paint_top(liq, "#FFFFFF")
    for o in (bottle, cap):
        origin(o, G)
    origin(liq, (0, 0, 0.12))
    for o in (bottle, cap, liq):                              # whole bottle: grip at world origin
        o.location -= Vector(G)
    return [bottle, cap, liq], dict(
        cls={"Bottle": "small", "Cap": "small", "Liquid": "small"}, cap=2500, sym="X", xray=True,  # cap over 2000: thick see-through shell (inner + outer wall)
        pivot="Grip 0.62 above the bottle bottom; Bottle and Cap share it as file origin. "
              "Bottle part bbox z 0-2.0, centre 1.0: grip = Bottle.Position - 0.38 (up axis). "
              "Liquid base 0.50 below the grip = Bottle.Position - 0.88; Liquid.Position = that + Size.Y/2.",
        notes="v3 clear soda bottle, no label, so the level shows as it drains. Pour spout = neck top, +1.0 above the Bottle "
              "part's bbox centre (+1.38 from the grip); pour axis = bottle up. Red ribbed cap. Liquid: straight cylinder "
              "r 0.535, full height 1.0; amount a (0-1): Size.Y = 1.0*a with the base fixed. Bottle: SmoothPlastic, "
              "Transparency 0.5 in Studio.")


def m_table(c):
    t = B("DuelTable", w=0.06, seg=1); dv = B("Divider", w=0.18, seg=2)
    rnd = random.Random(5)
    widths = [0.98, 1.06, 0.94, 1.06, 0.98]                     # five planks, varied widths, dark seams between
    y = -sum(widths) / 2 - 0.02 * 2
    for i, wd in enumerate(widths):
        tone = [WOOD, WOOD2, "#EAA152", WOOD2, WOOD][i]
        t.box((10.2, wd, 0.42), tone, loc=(0, y + wd / 2, 3.39 + rnd.uniform(-0.015, 0.015)), w=0.1, seg=2)
        y += wd + 0.05
    t.box((9.4, 4.4, 0.2), "#5E3418", loc=(0, 0, 3.12), w=0.04, seg=1)          # dark seam backing under the planks
    t.box((9.0, 0.32, 0.42), WOOD_D, loc=(0, -2.0, 2.92))                       # front apron only: the player side stays open for knees
    for x in (-4.55, 4.55):
        t.box((0.32, 3.8, 0.42), WOOD_D, loc=(x, 0, 2.92))                      # aprons (short)
        for yy in (-1.95, 1.95):
            t.box((0.9, 0.9, 2.9), WOOD_M, loc=(x, yy, 1.45), taper=1.18, w=0.1, seg=2)   # chunky legs, wider at the top
            t.box((1.1, 1.1, 0.28), WOOD_D, loc=(x, yy, 0.14))                  # feet
        t.box((0.4, 3.4, 0.4), WOOD_D, loc=(x, 0, 0.75))                        # side stretchers
    t.box((8.6, 0.4, 0.4), WOOD_D, loc=(0, -1.95, 0.75))                         # front stretcher
    dv.box((0.5, 5.6, 2.7), "#FAF7F0", loc=(0, 0.4, 4.95))                       # matte-white lane divider
    for yy in (-1.8, 2.0):
        dv.box((1.1, 0.5, 0.3), "#E9E3D6", loc=(0, yy, 3.72), w=0.08, seg=1)     # little feet holding it
    tab = t.obj(c); div = dv.obj(c)
    return [tab, div], dict(cls={"DuelTable": "medium", "Divider": "small"}, cap=2000, sym="X",
        pivot="Bottom centre (floor), both parts. DuelTable bbox centre is 1.80 above the floor, so top = Position.Y + 1.80.",
        notes="Top surface at 3.60 studs, 10.2 x 5.2 studs of honey-oak planks, long side along X. Players sit side by side on "
              "the +Y (back) side facing -Y (front). The player side has no apron: knees clear up to the plank backing underside at 3.02 "
              "(0.89 above the 2.13 cushion top); front and side aprons bottom out at 2.71. Legs at X +-4.55. Divider: separate part on X = 0, "
              "0.5 thick, 2.7 above the top, Y -2.4 to +3.2, on two small feet. Lanes: glass at X -/+2.5, bottle at X -/+3.6, both Y +0.8.")


def chair_default(c):
    """v3 Corner Diner: clean wood frame, round tapered legs, cream seat and back pads."""
    t = B("Chair_Default", w=0.08, seg=2)
    t.box((2.8, 2.55, 0.3), WOOD, loc=(0, -0.08, 1.67), w=0.12, seg=2)              # seat board (top 1.82)
    t.box((2.5, 2.25, 0.34), CREAM, loc=(0, -0.13, 1.96), w=0.15, seg=3)            # seat pad (top 2.13)
    for x in (-1.08, 1.08):
        t.cyl(0.15, 0.21, 1.52, WOOD_M, loc=(x, -1.02, 0), seg=12, w=0.04, bseg=1)   # front legs, taper down
        t.box((0.44, 0.44, 4.62), WOOD_M, loc=(x, 1.1, 2.31), taper=0.82, w=0.1, seg=2)  # rear leg + back post
        t.box((0.18, 1.9, 0.2), WOOD_D, loc=(x, 0.04, 0.5), w=0.05, seg=1)           # side stretchers
    t.box((2.0, 0.18, 0.2), WOOD_D, loc=(0, 0.04, 0.5), w=0.05, seg=1)               # cross stretcher
    t.box((2.2, 0.32, 1.25), CREAM, loc=(0, 0.93, 3.55), w=0.14, seg=3)             # back pad
    t.box((2.95, 0.5, 0.42), WOOD, loc=(0, 1.1, 4.47), w=0.16, seg=2)               # top rail
    t.box((2.1, 0.26, 0.24), WOOD_D, loc=(0, 1.1, 2.62), w=0.06, seg=1)             # low back rail
    ch = t.obj(c)
    return [ch], dict(cls={"Chair_Default": "medium"}, cap=3000, sym="X", pivot="Bottom centre (floor).",
        notes="v3 'Corner Diner': wood frame, tapered round front legs, cream seat and back pads. Seat pad top at 2.13 studs; "
              "wooden seat at 1.82. Backrest on +Y; the sitter faces -Y. Nothing in the front half rises above 2.13.")


def chair_throne(c):
    t = B("Chair_Throne", w=0.07, seg=2); g = B("Glow", w=0)
    t.box((3.2, 3.2, 0.36), GOLD_D, loc=(0, 0, 0.18))                     # plinth
    t.box((2.8, 2.8, 1.45), GOLD, loc=(0, 0, 1.0), taper=1.04)            # body
    t.box((2.5, 2.4, 0.42), PURPLE, loc=(0, -0.1, 1.86), w=0.16, seg=3)                  # cushion
    for x in (-1.4, 1.4):
        t.box((0.5, 2.6, 0.7), GOLD, loc=(x, 0, 2.0))                     # armrests
        t.box((0.6, 2.3, 0.26), PURPLE, loc=(x, -0.05, 2.42), w=0.1, seg=2)
        t.box((0.5, 0.5, 4.1), GOLD, loc=(x, 1.15, 3.55))                 # back posts
        t.ball(0.36, GOLD_D, loc=(x, 1.15, 5.75), u=8, v=6)               # finials
    t.box((2.4, 0.5, 3.4), PURPLE, loc=(0, 1.15, 3.6), w=0.18, seg=3)                     # back panel
    t.box((2.4, 0.3, 0.35), GOLD_D, loc=(0, 1.0, 2.3))
    t.box((3.0, 0.55, 0.5), GOLD, loc=(0, 1.15, 5.35))                    # crown bar
    for x, h in ((-0.85, 0.9), (0, 1.3), (0.85, 0.9)):
        t.box((0.55, 0.45, h), GOLD, loc=(x, 1.15, 5.55 + h / 2), taper=0.3, w=0.03, seg=1)   # crown spikes
    g.gem(0.42, 0.95, "#FF2E63", loc=(0, 0.98, 4.0), rot=(90, 45, 0))     # centre gem on the back panel
    for x, h in ((-0.85, 0.9), (0, 1.3), (0.85, 0.9)):
        g.gem(0.16, 0.36, "#4FF3FF", loc=(x, 1.15, 5.55 + h + 0.12), rot=(0, 0, 45))
    ch = fin(t.obj(c), w=0.05, ang=50); gl = fin(g.obj(c), w=0.02, ang=60)
    return [ch, gl], dict(cls={"Chair_Throne": "medium", "Glow": "small"}, cap=3000, sym="X",
        pivot="Bottom centre (floor), both parts.", notes="Glow = gems (centre ruby, spike tips). Neon in Studio.")


def chair_gamer(c):
    t = B("Chair_Gamer", w=0.06, seg=1); g = B("Glow", w=0.03, seg=1)
    BLK, RED, RED_D = "#2B2B33", "#E8333A", "#B8222A"
    t.cyl(0.45, 0.45, 0.3, BLK, loc=(0, 0, 0.32), seg=10)                 # hub
    for k in range(5):
        a = 90 + k * 72
        d = Vector((math.cos(math.radians(a)), math.sin(math.radians(a)), 0))
        t.box((1.5, 0.34, 0.26), BLK, loc=(d * 0.9) + Vector((0, 0, 0.45)), rot=(0, 0, a))
        t.ball(0.22, "#55556A", loc=d * 1.55 + Vector((0, 0, 0.22)), u=8, v=6)   # casters
    t.cyl(0.18, 0.18, 1.3, "#55556A", loc=(0, 0, 0.4), seg=10)           # gas column
    t.box((2.6, 2.6, 0.5), BLK, loc=(0, 0, 1.75), w=0.16, seg=3)          # seat
    for x in (-1.15, 1.15):
        t.box((0.5, 2.5, 0.36), RED, loc=(x, -0.05, 2.0), w=0.12, seg=2)                # seat bolsters
        t.box((0.28, 0.28, 0.75), BLK, loc=(x * 1.27, 0.2, 2.25))         # arm posts
        t.box((0.5, 1.5, 0.24), RED_D, loc=(x * 1.27, 0.1, 2.7))          # arm pads
        t.box((0.5, 0.6, 3.3), RED, loc=(x, 1.25, 3.75), taper=0.85)      # back wings
    t.box((2.0, 0.5, 3.6), BLK, loc=(0, 1.35, 3.8))                       # back
    t.box((0.7, 0.2, 3.1), RED, loc=(0, 1.08, 3.65))                      # racing stripe
    t.box((1.3, 0.4, 0.6), "#F4F4F8", loc=(0, 1.0, 5.15), w=0.14, seg=3)                # head pillow
    t.box((2.0, 0.4, 0.5), BLK, loc=(0, 1.3, 5.6), taper=0.8)            # top
    for x in (-1.15, 1.15):
        g.box((0.2, 0.14, 3.0), "#3CF2FF", loc=(x * 1.18, 0.95, 3.75))     # wing LED strips
    g.box((2.4, 0.16, 0.16), "#3CF2FF", loc=(0, -1.3, 1.55))                # under-seat strip
    g.cyl(0.5, 0.5, 0.1, "#3CF2FF", loc=(0, 0, 0.36), seg=10)            # hub ring
    ch = fin(t.obj(c), w=0.06, ang=50); gl = fin(g.obj(c), w=0.02)
    return [ch, gl], dict(cls={"Chair_Gamer": "medium", "Glow": "small"}, cap=3000, sym="X",
        pivot="Bottom centre (floor), both parts.", notes="Glow = cyan LED strips + hub ring. Neon in Studio.")


def chair_candy(c):
    t = B("Chair_Candy", w=0.05, seg=1); g = B("Glow", w=0)
    CONE, CONE_D, PINK, MINT, CREAM = "#F2B56B", "#D8914A", "#FF8AC8", "#7FF0C8", "#FFF3E0"
    for x in (-1.0, 1.0):                                                 # candy-cane legs, striped
        for y in (-1.0, 1.0):
            for i in range(3):
                t.cyl(0.22, 0.22, 0.52, "#FF3B5C" if i % 2 == 0 else "#FFFFFF", loc=(x, y, i * 0.48), seg=8)
    t.box((2.8, 2.8, 0.5), CONE, loc=(0, 0, 1.62))                        # wafer seat
    t.box((2.95, 2.95, 0.22), PINK, loc=(0, 0, 1.95))                     # frosting
    for x in (-1.2, -0.4, 0.4, 1.2):                                      # front drips
        t.ball(0.22, PINK, loc=(x, -1.42, 1.78 - 0.1 * (abs(x) < 1)), scale=(1, 0.6, 1.6), u=8, v=6)
    # backrest: giant cone + scoop
    t.lathe([(0, 0), (0.12, 0.05), (0.45, 0.6), (0.78, 1.2), (1.05, 1.8), (1.05, 1.95), (0, 1.95)], CONE,
            steps=12, loc=(0, 1.1, 1.95), alt=CONE_D)
    t.box((2.4, 0.35, 1.9), CONE_D, loc=(0, 1.3, 2.85), taper=1.15, taper_y=1.0)   # wafer back
    t.ball(1.25, PINK, loc=(0, 1.1, 4.4), scale=(1, 0.85, 0.8), u=12, v=7)
    for k in range(6):                                                    # scoop drips over the cone rim
        a = math.radians(30 + 60 * k)
        t.ball(0.28, PINK, loc=(1.05 * math.cos(a), 1.1 + 0.85 * math.sin(a), 3.85), scale=(1, 1, 1.4), u=8, v=6)
    t.ball(0.85, MINT, loc=(0, 1.15, 5.35), scale=(1, 0.85, 0.75), u=10, v=6)
    t.ball(0.32, "#E8203A", loc=(0, 1.15, 6.1), u=8, v=6)                 # cherry
    t.cyl(0.04, 0.03, 0.45, "#3D7A2A", loc=(0, 1.15, 6.25), rot=(0, 20, 0), seg=6)
    rnd = random.Random(7)
    cols = ["#FFF25C", "#5CC8FF", "#FFFFFF", "#B57BFF"]
    for k in range(14):                                                   # sprinkles on the big scoop
        th = math.radians(rnd.uniform(-70, 70)); ph = math.radians(rnd.uniform(15, 70))
        n = Vector((math.sin(th) * math.cos(ph), -math.cos(th) * math.cos(ph), math.sin(ph)))
        p = Vector((0, 1.1, 4.4)) + Vector((n.x * 1.25, n.y * 1.25 * 0.85, n.z * 1.25 * 0.8))
        g.box((0.09, 0.09, 0.28), cols[k % 4], loc=p, rot=(rnd.uniform(0, 180), rnd.uniform(0, 180), 0))
    ch = fin(t.obj(c), w=0.05, ang=50); gl = fin(g.obj(c), style="faceted")
    return [ch, gl], dict(cls={"Chair_Candy": "medium", "Glow": "small"}, cap=3000, sym=None,
        pivot="Bottom centre (floor), both parts.",
        notes="Glow = sprinkles (Neon, or leave as plain plastic). Body is near-symmetric; sprinkles are random.")


def chair_lava(c):
    t = B("Chair_Lava", w=0.09, seg=1); g = B("Glow", w=0.03, seg=1)
    R1, R2, R3, LAVA, LAVA2 = "#4E3D45", "#64505A", "#382B33", "#FF6A13", "#FFC21A"
    t.box((3.1, 3.0, 1.0), R3, loc=(0, 0, 0.5), taper=0.92)               # base rock
    t.box((2.9, 2.8, 0.75), R1, loc=(0, 0, 1.35), rot=(0, 0, 3))          # seat block
    t.box((2.7, 2.6, 0.3), R2, loc=(0, 0, 1.85), rot=(0, 0, -2))          # seat slab (top 2.0)
    t.box((2.9, 0.9, 2.7), R1, loc=(0, 1.15, 3.2), taper=0.85)            # back block
    for x, h, w in ((-1.0, 1.6, 0.9), (0.05, 2.3, 1.1), (1.05, 1.3, 0.85)):
        t.box((w, 0.8, h), R2, loc=(x, 1.15, 4.4 + h / 2), taper=0.18, rot=(0, (x * 6), 0), w=0.02, seg=1)  # volcanic spikes
    for x in (-1.5, 1.5):
        t.box((0.6, 2.4, 0.9), R3, loc=(x, -0.05, 2.25), taper=0.85)      # arm rocks
    # lava cracks (Glow), embedded half into the front faces
    g.box((0.38, 0.16, 0.9), LAVA, loc=(-0.6, -1.5, 0.55), rot=(0, 20, 0))
    g.box((0.38, 0.16, 0.7), LAVA, loc=(0.55, -1.5, 0.5), rot=(0, -25, 0))
    g.box((1.6, 0.16, 0.3), LAVA2, loc=(0.0, -1.41, 1.35))
    g.box((0.38, 0.16, 1.6), LAVA, loc=(-0.45, 0.7, 3.3), rot=(0, 15, 0))
    g.box((0.38, 0.16, 1.2), LAVA, loc=(0.5, 0.7, 3.0), rot=(0, -20, 0))
    for x, h in ((-1.0, 1.6), (0.05, 2.3), (1.05, 1.3)):
        a = math.radians(x * 6)
        g.box((0.26, 0.5, 0.26), LAVA2, loc=(x + math.sin(a) * h / 2, 1.15, 4.4 + h / 2 + math.cos(a) * h / 2 - 0.08))  # glowing tips
    ch = fin(t.obj(c), w=0.06); gl = fin(g.obj(c), w=0.02)
    return [ch, gl], dict(cls={"Chair_Lava": "medium", "Glow": "small"}, cap=3000, sym=None,
        pivot="Bottom centre (floor), both parts.", notes="Glow = lava cracks + spike tips (Neon orange). Rock is deliberately irregular.")


def chair_cloud(c):
    t = B("Chair_Cloud", w=0); g = B("Glow", w=0)
    W, W2 = "#FFFFFF", "#DDEBFF"
    puffs = [  # (x, y, z, r, sx, sy, sz, col): few big soft puffs
        (0, -0.1, 0.95, 1.2, 1.35, 1.2, 0.8, W2),
        (0, -0.1, 1.55, 1.15, 1.3, 1.2, 0.45, W),
        (-1.45, 0.0, 1.9, 0.75, 1, 1.4, 1.0, W), (1.45, 0.0, 1.9, 0.75, 1, 1.4, 1.0, W),
        (0, 1.2, 3.0, 1.2, 1.25, 0.65, 1.0, W),
        (0, 1.25, 3.95, 1.0, 1.45, 0.7, 0.75, W),                                  # one wide rounded back puff
    ]
    for x, y, z, r, sx, sy, sz, col in puffs:
        t.ball(r, col, loc=(x, y, z), scale=(sx, sy, sz), u=14, v=8)
    bands = ["#FF4D6D", "#FFB020", "#FFE94D", "#5BE37D", "#4DA6FF"]
    cz, cy = 2.0, 1.6
    for i, col in enumerate(bands):
        r = 2.9 - i * 0.28
        st = []
        for k in range(17):
            a = math.pi * k / 16
            d = Vector((math.cos(a), 0, math.sin(a)))
            st.append((Vector((0, cy, cz)) + d * r, d, (0, 1, 0), 0.13, 0.18))
        g.loft(st, col)
    ch = fin(t.obj(c), w=0.05, ang=50); gl = fin(g.obj(c), w=0.02, ang=50)
    return [ch, gl], dict(cls={"Chair_Cloud": "medium", "Glow": "small"}, cap=3000, sym="X",
        pivot="Bottom centre (floor), both parts.", notes="Glow = rainbow arch (Neon). Cloud seat top ~2.0 studs.")


def p_palm(c):
    t = B("PalmTree", w=0.08, seg=1); rnd = random.Random(3)
    pts = []
    z = 0.0; x = 0.0
    for i in range(8):
        h = 1.2
        lean = 0.10 + 0.05 * i
        r1 = 0.78 - i * 0.05
        pts.append((x, z))
        ang = math.degrees(math.atan2(lean, h))
        t.cyl(r1, r1 + 0.1, h + 0.12, "#9C6B3E" if i % 2 else "#B98250", loc=(x, 0, z), rot=(0, ang, 0), seg=8)
        x += lean; z += h
    top = Vector((x, 0, z))
    t.ball(0.6, "#6E8B2E", loc=top + Vector((0, 0, 0.1)), scale=(1, 1, 0.7), u=8, v=6)
    for k in range(3):                                                    # coconuts
        a = math.radians(40 + k * 120)
        t.ball(0.34, "#6B4425", loc=top + Vector((0.45 * math.cos(a), 0.45 * math.sin(a), -0.35)), u=8, v=6)
    for k in range(8):                                                    # fronds
        a = math.radians(k * 45 + rnd.uniform(-10, 10))
        d = Vector((math.cos(a), math.sin(a), 0)); side = Vector((-d.y, d.x, 0))
        L = rnd.uniform(4.0, 4.8); st = []
        for i in range(7):
            u = i / 6
            p = top + d * (L * u) + Vector((0, 0, 1.0 * u - 2.6 * u * u + 0.2))
            hw = max(0.08, 1.25 * math.sin(math.pi * min(u * 0.92 + 0.06, 1.0)))
            st.append((p, side, Vector((0, 0, 1)) - d * ((1.0 - 5.2 * u) / L), hw, 0.1))
        t.loft(st, "#4CC84A" if k % 2 else "#35A83A")
    ob = fin(t.obj(c), w=0.03, ang=50)
    return [ob], dict(cls={"PalmTree": "tree"}, cap=2000, sym=None, pivot="Bottom centre of the trunk (floor).",
        notes="Leans toward +X. Fronds are thin closed slabs; CollisionFidelity Box or a trunk-only collider.")


def p_rock(c, name, chunks, seed, top="#D3DAE8"):
    rnd = random.Random(seed)
    t = B(name, w=0, light=False)
    for (cx, cy, sx, sy, sz, rz) in chunks:
        def fn(cx=cx, cy=cy, sx=sx, sy=sy, sz=sz, rz=rz):
            before = set(t.bm.verts)
            vs = bmesh.ops.create_cube(t.bm, size=1.0)["verts"]
            es = list({e for v in vs for e in v.link_edges})
            bmesh.ops.bevel(t.bm, geom=vs + es, offset=0.22, segments=2, affect="EDGES", profile=0.6)
            new = [v for v in t.bm.verts if v not in before]
            for v in new:
                v.co += Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-0.6, 1))) * 0.06
                if v.co.z > 0: v.co.x *= 0.85; v.co.y *= 0.85
            bmesh.ops.transform(t.bm, matrix=M((cx, cy, sz / 2), (0, 0, rz), (sx, sy, sz)), verts=new)
        t._run("#8C92A0", fn)
    ob = t.obj(c, smooth=False)
    lf.finish(ob, "faceted")
    lc.paint(ob, lambda i: (top if i.normal.z > 0.7 else "#C4CCDC") if i.normal.z > 0.45 else ("#97A1B6" if i.normal.z > -0.2 else "#6A7387"), name="Col")
    lc.vertex_color_material(ob)
    bpy.context.view_layer.update()
    zmin = min((ob.matrix_world @ v.co).z for v in ob.data.vertices)
    ob.data.transform(Matrix.Translation((0, 0, -zmin)))
    return [ob], dict(cls={name: "rock"}, cap=1000, sym=None, pivot="Bottom centre (floor).",
        notes="Flat-shaded faceted rock, light top / mid sides / dark underside.")


def p_fence(c):
    t = B("FenceSegment", w=0.06, seg=1)
    for x in (-4.0, 4.0):
        t.box((0.6, 0.6, 3.0), WOOD_D, loc=(x, 0, 1.5), w=0.1, seg=2)
        t.box((0.7, 0.7, 0.6), WOOD_M, loc=(x, 0, 3.27), taper=0.15, w=0.03, seg=1)
    for z in (0.95, 2.15):
        t.box((7.6, 0.24, 0.4), WOOD_D, loc=(0, 0.12, z))
    for i in range(7):
        x = -3.0 + i * 1.0
        t.box((0.7, 0.18, 2.3), WOOD if i % 2 == 0 else WOOD2, loc=(x, -0.12, 1.35))
        t.box((0.7, 0.18, 0.45), WOOD if i % 2 == 0 else WOOD2, loc=(x, -0.12, 2.70), taper=0.35, taper_y=1.0, w=0.03, seg=1)
    ob = fin(t.obj(c), w=0.05)
    return [ob], dict(cls={"FenceSegment": "medium"}, cap=2000, sym="X", pivot="Bottom centre (floor).",
        notes="Tiles every 8 studs along X: the end posts sit on X = +-4, so neighbours share a post (identical overlap). "
              "Pickets face -Y.")


def p_lantern(c):
    t = B("LanternPost", w=0.06, seg=2); g = B("Glow", w=0.05, seg=1)
    ST, ST2, DK, ROOF = "#9DA3AE", "#7E8591", "#4A3426", "#D9433B"
    t.box((1.6, 1.6, 0.5), ST2, loc=(0, 0, 0.25), taper=0.9)
    t.box((1.1, 1.1, 0.4), ST, loc=(0, 0, 0.65))
    t.box((0.85, 0.85, 5.3), DK, loc=(0, 0, 3.4), taper=0.8)
    t.box((1.5, 1.5, 0.22), DK, loc=(0, 0, 6.05))                          # lantern floor
    for x in (-0.6, 0.6):
        for y in (-0.6, 0.6):
            t.box((0.18, 0.18, 1.2), DK, loc=(x, y, 6.75))
    t.box((1.5, 1.5, 0.18), DK, loc=(0, 0, 7.4))
    t.box((2.5, 2.5, 0.32), ROOF, loc=(0, 0, 7.62), taper=0.75, w=0.08, seg=2)   # wide eave
    t.box((1.7, 1.7, 0.6), ROOF, loc=(0, 0, 8.0), taper=0.25, w=0.04, seg=1)     # roof peak
    t.ball(0.24, GOLD, loc=(0, 0, 8.4), u=8, v=6)
    g.box((0.95, 0.95, 1.05), "#FFD84A", loc=(0, 0, 6.72))                 # light core
    ob = fin(t.obj(c), w=0.05, ang=50); gl = fin(g.obj(c), w=0.04)
    return [ob, gl], dict(cls={"LanternPost": "small", "Glow": "tiny"}, cap=2000, sym="X",
        pivot="Bottom centre (floor), both parts.", notes="Glow = light core (Neon + PointLight).")


def p_board(c):
    t = B("LeaderboardFrame", w=0.08, seg=2); s = B("Screen", w=0.03, seg=1); h = B("Header", w=0.14, seg=2)
    for x in (-6.4, 6.4):
        t.box((0.8, 0.8, 10.6), WOOD_D, loc=(x, 0.2, 5.3))
        t.box((1.4, 1.4, 0.5), WOOD_M, loc=(x, 0.2, 0.25), taper=0.85)
        t.box((1.0, 1.0, 0.5), WOOD_M, loc=(x, 0.2, 10.75), taper=0.3)
    t.box((12.0, 0.5, 7.6), WOOD_D, loc=(0, 0.25, 6.4))                     # back panel
    for z in (2.55, 10.25):
        t.box((12.6, 0.7, 0.6), WOOD, loc=(0, -0.05, z))                    # top / bottom trim
    for x in (-5.95, 5.95):
        t.box((0.6, 0.7, 7.2), WOOD, loc=(x, -0.05, 6.4))                   # side trim
    s.box((11.3, 0.1, 7.1), "#1E2A44", loc=(0, -0.02, 6.4))                 # SurfaceGui screen
    h.box((7.0, 0.6, 1.7), "#FFC93C", loc=(0, -0.05, 11.4), taper=0.92, taper_y=1.0)
    t.star(1.3, 0.6, 0.45, GOLD, loc=(0, 0.05, 13.0), rot=(90, 0, 0))                # star topper (front-facing)
    ob = fin(t.obj(c), w=0.07); sc = fin(s.obj(c), w=0.02); hd = fin(h.obj(c), w=0.07)
    return [ob, sc, hd], dict(cls={"LeaderboardFrame": "medium", "Screen": "tiny", "Header": "tiny"}, cap=2000, sym="X",
        pivot="Bottom centre (floor), all parts.",
        notes="Screen: front face (-Y, Roblox Front) for a SurfaceGui with the rows. Header: SurfaceGui title "
              "(\"TOP POURERS\"). Board face 11.3 x 7.1 studs.")


def p_island(c, name, W, D, seed, trees=1):
    """Blocky sky island: grass cap with an overhang lip, dirt band, stacked tiers of rock blocks that taper
    to a jagged bottom, then small top details (blocky trees, bushes, rocks, flowers). Origin = centre of the
    grass top (z 0). Snapped to a 0.5-stud grid for a chunky voxel-ish read."""
    rnd = random.Random(seed)
    snap = lambda v: round(v * 2) / 2
    s = W / 32.0
    GR, DIRT, DIRT2 = "#6CC24A", "#9A6436", "#87552D"
    STONE = ["#8E96A3", "#7D8592", "#A2A9B4"]
    LEAF, LEAF2, TRUNK = "#4FAE3B", "#66C44C", "#8A5A2E"
    t = B(name, w=0.35, seg=1)
    # outline: one core block plus four lobes pushed out at jittered angles
    rects = [(0.0, 0.0, snap(W * 0.62), snap(D * 0.62))]
    for k in range(6):
        a = math.radians(60 * k + rnd.uniform(-20, 20))
        w, d = snap(W * rnd.uniform(0.34, 0.5)), snap(D * rnd.uniform(0.34, 0.5))
        cx, cy = snap(math.cos(a) * (W - w) / 2), snap(math.sin(a) * (D - d) / 2)
        rects.append((cx, cy, w, d))
    lip = 0.6 * s
    for i, (cx, cy, w, d) in enumerate(rects):
        t.box((w + 2 * lip, d + 2 * lip, 1.4 * s), GR, loc=(cx, cy, -0.7 * s), w=0.3 * s)          # grass cap, overhangs the dirt
        t.box((w, d, 3.2 * s), DIRT if i % 2 == 0 else DIRT2, loc=(cx, cy, -1.4 * s - 1.6 * s))  # dirt band
        if i:                                                  # grass drips over the dirt on the outer side of each lobe
            ux, uy = (cx / (abs(cx) + abs(cy) + 1e-6)), (cy / (abs(cx) + abs(cy) + 1e-6))
            for k in range(2):
                ox = cx + ux * (w / 2) + (rnd.uniform(-0.3, 0.3) * w if abs(uy) > abs(ux) else 0)
                oy = cy + uy * (d / 2) + (rnd.uniform(-0.3, 0.3) * d if abs(ux) >= abs(uy) else 0)
                t.box((snap(1.5 * s) + 0.5, snap(1.5 * s) + 0.5, snap(rnd.uniform(1.0, 2.0) * s) + 0.5), GR,
                      loc=(ox, oy, -1.4 * s - 0.6 * s), w=0.2 * s)
    z = -4.6 * s
    for f, h in ((0.86, 5.5), (0.66, 5.0), (0.46, 4.5), (0.26, 4.0)):                          # rock tiers
        for cx, cy, w, d in rects:
            hh = snap(h * s * rnd.uniform(0.8, 1.35))
            jx, jy = snap(rnd.uniform(-0.06, 0.06) * W), snap(rnd.uniform(-0.06, 0.06) * D)
            t.box((max(snap(w * f), 1.5), max(snap(d * f), 1.5), hh), rnd.choice(STONE),
                  loc=(cx * f + jx, cy * f + jy, z + 0.3 - hh / 2))
            if rnd.random() < 0.5:                             # smaller block jutting out: breaks up the flat faces
                bw, bd, bh = snap(w * f * 0.4) + 0.5, snap(d * f * 0.4) + 0.5, snap(hh * 0.55) + 0.5
                t.box((bw, bd, bh), rnd.choice(STONE), loc=(cx * f + jx + snap(rnd.uniform(-0.3, 0.3) * w * f),
                      cy * f + jy + snap(rnd.uniform(-0.3, 0.3) * d * f), z + 0.3 - hh * rnd.uniform(0.3, 0.7)))
        z -= h * s * 0.8
    t.box((snap(2.5 * s) + 0.5, snap(2.5 * s) + 0.5, snap(4 * s)), STONE[1], loc=(0, 0, z + 0.3 - 2 * s))  # bottom spike

    s = s * 1.25                                               # details a touch bigger than the island scale
    def spot(r=0.36):
        while True:
            cx, cy, w, d = rnd.choice(rects)
            x, y = cx + rnd.uniform(-r, r) * w, cy + rnd.uniform(-r, r) * d
            if (x, y) != (0, 0):
                return x, y
    used = []
    def free(x, y, rad):
        ok = all((x - u) ** 2 + (y - v) ** 2 > (rad + ur) ** 2 for u, v, ur in used)
        if ok: used.append((x, y, rad))
        return ok
    n = 0
    while n < trees:                                                       # blocky cartoon trees
        x, y = spot(0.3)
        if not free(x, y, 3.0 * s): continue
        h = 4.5 * s * rnd.uniform(0.9, 1.2)
        t.box((1.0 * s, 1.0 * s, h), TRUNK, loc=(x, y, h / 2), w=0.12 * s)
        t.box((4.2 * s, 4.2 * s, 2.4 * s), LEAF, loc=(x, y, h + 0.6 * s), w=0.35 * s)
        t.box((3.0 * s, 3.0 * s, 1.8 * s), LEAF2, loc=(x + 0.2 * s, y - 0.2 * s, h + 2.4 * s), w=0.3 * s)
        t.box((1.6 * s, 1.6 * s, 1.0 * s), LEAF, loc=(x, y, h + 3.6 * s), w=0.2 * s)
        n += 1
    for k in range(3 + trees * 2):                                          # bushes
        x, y = spot()
        if not free(x, y, 1.2 * s): continue
        t.box((1.8 * s, 1.6 * s, 1.2 * s), LEAF2 if k % 2 else LEAF, loc=(x, y, 0.5 * s), rot=(0, 0, rnd.uniform(0, 90)), w=0.25 * s)
        t.box((1.1 * s, 1.1 * s, 0.9 * s), LEAF, loc=(x + 0.4 * s, y + 0.3 * s, 1.2 * s), rot=(0, 0, rnd.uniform(0, 90)), w=0.2 * s)
    for k in range(3 + trees):                                              # rocks half sunk in the grass
        x, y = spot()
        if not free(x, y, 1.0 * s): continue
        t.box((1.5 * s, 1.1 * s, 1.0 * s), rnd.choice(STONE), loc=(x, y, 0.3 * s), rot=(0, 0, rnd.uniform(0, 90)), w=0.25 * s)
    for k in range(5 + trees * 3):                                          # flowers: tiny unbevelled cubes
        x, y = spot(0.42)
        if not free(x, y, 0.3 * s): continue
        t.box((0.35 * s, 0.35 * s, 0.35 * s), rnd.choice(["#FF7BB0", "#FFD84A", "#FFFFFF"]), loc=(x, y, 0.17 * s), w=0, seg=0)
    ob = t.obj(c, smooth=False)
    return [ob], dict(cls={name: "medium"}, cap=4000, sym=None,
        pivot="Centre of the grass top (file origin at z 0); everything hangs below except the top details.",
        notes=f"Blocky floating island, {W} x {D} studs footprint (plus a {lip:.1f}-stud grass overhang). Grass top at the "
              "origin; rock tiers taper to a jagged bottom. Decoration: CanCollide off, Anchored, CastShadow on.")


MODELS = {
    "glass": m_glass, "bottle": m_bottle, "table": m_table, "chair_default": chair_default,
    "chair_throne": chair_throne, "chair_gamer": chair_gamer, "chair_candy": chair_candy,
    "chair_lava": chair_lava, "chair_cloud": chair_cloud,
    "palm_tree": p_palm,
    "rock_a": lambda c: p_rock(c, "Rock_A", [(0, 0, 3.0, 2.6, 2.0, 12), (1.7, -0.9, 1.1, 1.0, 0.8, 35), (-1.3, -1.1, 0.7, 0.7, 0.5, -15)], 11, top="#7CCB4A"),
    "rock_b": lambda c: p_rock(c, "Rock_B", [(-0.5, 0, 2.8, 2.4, 2.2, -8), (1.4, -0.5, 1.6, 1.5, 1.2, 30)], 22, top="#7CCB4A"),
    "rock_c": lambda c: p_rock(c, "Rock_C", [(0, 0, 1.9, 1.8, 3.4, 5), (1.2, -0.6, 1.3, 1.2, 1.0, -20), (-1.0, 0.7, 1.0, 1.0, 0.8, 40)], 33, top="#8FD45A"),
    "fence_segment": p_fence, "lantern_post": p_lantern, "leaderboard_frame": p_board,
    "island_s": lambda c: p_island(c, "IslandBlockS", 20, 16, 7, trees=1),
    "island_m": lambda c: p_island(c, "IslandBlockM", 30, 24, 19, trees=1),
    "island_l": lambda c: p_island(c, "IslandBlockL", 42, 34, 41, trees=2),
}


# ------------------------------------------------------------------ render / export
def bbox(parts):
    bpy.context.view_layer.update()
    pts = [o.matrix_world @ Vector(c) for o in parts for c in o.bound_box]
    lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    return lo, hi


def render(parts, path, d=(0.75, -1.0, 0.55), size=768, xray=False, silhouette=False, frame=None, pretty=False):
    """pretty=True: EEVEE, soft sun + sky, Standard view (the owner-facing preview). Otherwise Workbench (gate renders)."""
    s = bpy.context.scene
    others = [o for o in s.objects if o not in parts and o.type in {"MESH", "CURVE"} and not o.hide_render]
    for o in others: o.hide_render = True
    lo, hi = bbox(frame or parts); ctr = (lo + hi) / 2; rad = (hi - lo).length / 2
    cd = bpy.data.cameras.new("PoL_Cam"); cd.lens = 60
    cam = bpy.data.objects.new("PoL_Cam", cd); s.collection.objects.link(cam); s.camera = cam
    cam.location = ctr + unit(d) * rad * 3.3
    cam.rotation_euler = (ctr - cam.location).to_track_quat("-Z", "Y").to_euler()
    s.render.resolution_x = s.render.resolution_y = size; s.render.resolution_percentage = 100
    try: s.view_settings.view_transform = "Standard"
    except TypeError: pass
    if s.world is None: s.world = bpy.data.worlds.new("PoL_World")
    sh = s.display.shading
    sun = None
    try:
        if pretty:
            for eng in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE"):
                try: s.render.engine = eng; break
                except TypeError: pass
            try: s.eevee.taa_render_samples = 32
            except Exception: pass
            s.render.film_transparent = True
            w = s.world; w.use_nodes = True
            bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
            bg.inputs[0].default_value = (1.0, 0.97, 0.93, 1); bg.inputs[1].default_value = 0.55
            sd = bpy.data.lights.new("PoL_Sun", "SUN"); sd.energy = 2.6; sd.angle = math.radians(12)
            sun = bpy.data.objects.new("PoL_Sun", sd); s.collection.objects.link(sun)
            sun.rotation_euler = Euler((math.radians(45), 0, math.radians(30)))
        else:
            s.render.engine = "BLENDER_WORKBENCH"
            if silhouette:
                s.render.film_transparent = False; s.world.color = (1, 1, 1)
                sh.light = "FLAT"; sh.color_type = "SINGLE"; sh.single_color = (0, 0, 0)
                sh.show_cavity = False; sh.show_object_outline = False; sh.show_xray = False; sh.show_shadows = False
            else:
                s.render.film_transparent = True
                sh.light = "STUDIO"; sh.color_type = "VERTEX"; sh.show_cavity = True
                sh.cavity_type = "BOTH"; sh.show_object_outline = True; sh.object_outline_color = (0.1, 0.08, 0.1)
                sh.show_shadows = True; sh.shadow_intensity = 0.35
                sh.show_xray = xray; sh.xray_alpha = 0.55
        s.render.filepath = path
        bpy.ops.render.render(write_still=True)
    finally:
        sh.show_xray = False
        bpy.data.objects.remove(cam, do_unlink=True)
        if sun: bpy.data.objects.remove(sun, do_unlink=True)
        for o in others: o.hide_render = False
    return path


def export_fbx(parts, path):
    bpy.ops.object.select_all(action="DESELECT")
    for o in parts: o.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.export_scene.fbx(filepath=path, use_selection=True, apply_scale_options="FBX_SCALE_UNITS",
        axis_forward="Z", axis_up="Y", add_leaf_bones=False, bake_anim=False, use_mesh_modifiers=True,
        mesh_smooth_type="FACE", colors_type="SRGB")
    return path


def export_glb(parts, path):
    bpy.ops.object.select_all(action="DESELECT")
    for o in parts: o.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, use_active_scene=True, export_apply=True,
        export_yup=True, export_normals=True, export_vertex_color="ACTIVE", export_draco_mesh_compression_enable=False)
    return path


def tris(o):
    dg = bpy.context.evaluated_depsgraph_get(); me = o.evaluated_get(dg).to_mesh()
    n = sum(len(p.vertices) - 2 for p in me.polygons); o.evaluated_get(dg).to_mesh_clear()
    return n


def run():
    scene()
    os.makedirs(os.path.join(ROOT, "previews"), exist_ok=True); os.makedirs(os.path.join(ROOT, "glb"), exist_ok=True); os.makedirs(REVIEW, exist_ok=True)
    stats_path = os.path.join(ROOT, "_build", "stats.json")
    stats = json.load(open(stats_path)) if os.path.exists(stats_path) else {}
    for i, (name, fn) in enumerate(MODELS.items()):
        if ONLY and name not in ONLY: continue
        c = collection("PoL_" + name)
        parts, meta = fn(c)
        # lay models out in a row so the live scene is browsable
        off = Vector((i * 14.0, 0, 0))
        res = {"parts": {}, "fails": []}
        for o in parts:
            ok, fails, r = lf.gate(o, meta["cls"][o.name.split(".")[0]], symmetric=meta["sym"])
            res["parts"][o.name] = {"tris": r["tris"], "gate": ok, "fails": fails,
                                    "sym": r.get("symmetry_error"), "cls": meta["cls"][o.name.split(".")[0]],
                                    "budget_note": r["budget_note"]}
            res["fails"] += [f"{o.name}: {f}" for f in fails]
        lo, hi = bbox(parts)
        res["size_studs"] = [round(v, 2) for v in (hi - lo)]
        res["tris"] = sum(p["tris"] for p in res["parts"].values())
        res["cap"] = meta["cap"]
        if res["tris"] > meta["cap"]: res["fails"].append(f"total tris {res['tris']} > cap {meta['cap']}")
        res["passed"] = not res["fails"]
        res["pivot"] = meta["pivot"]; res["notes"] = meta["notes"]
        export_fbx(parts, os.path.join(ROOT, name + ".fbx"))
        export_glb(parts, os.path.join(ROOT, "glb", name + ".glb"))     # fallback if FBX vertex colours drop
        pv = os.path.join(ROOT, "previews", name + ".png")
        if meta.get("xray"):        # preview only: clear shell as a blended see-through material (export keeps the plain one)
            sh_ob = parts[0]; old = sh_ob.data.materials[0]
            gm = old.copy(); gm.name = "PoL_PreviewGlass"
            bs = next(n for n in gm.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
            bs.inputs["Alpha"].default_value = 0.1; bs.inputs["Roughness"].default_value = 0.15
            try: gm.surface_render_method = "BLENDED"
            except Exception: gm.blend_method = "BLEND"
            gm.use_backface_culling = True
            sh_ob.data.materials[0] = gm
            try: render(parts, pv, pretty=True)
            finally:
                sh_ob.data.materials[0] = old; bpy.data.materials.remove(gm)
        else:
            render(parts, pv, pretty=True)
        render(parts, os.path.join(REVIEW, name + "_silhouette.png"), silhouette=True, size=256)
        render(parts, os.path.join(REVIEW, name + "_front.png"), d=(0, -1, 0.12), size=512, xray=meta.get("xray", False))
        for o in parts:
            o.location += off
            o.name = name + "__" + o.name; o.data.name = o.name      # free short names for the next model
        stats[name] = res
        print(f"{name:18s} tris {res['tris']:5d} size {res['size_studs']} {'PASS' if res['passed'] else 'FAIL'} {res['fails']}")
    json.dump(stats, open(stats_path, "w"), indent=1)
    return stats


if __name__ == "__main__" or globals().get("POL_RUN"):
    run()
