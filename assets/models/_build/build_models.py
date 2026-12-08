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


def p_rock(c, name, chunks, seed, top="#DCD8E0"):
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
    lc.paint(ob, lambda i: (top if i.normal.z > 0.7 else "#B4B0BA") if i.normal.z > 0.45 else ("#8E8A92" if i.normal.z > -0.2 else "#75707C"), name="Col")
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


# ---- v4 (world blueprint sheets w2-w8, palette w7) -------------------------------------------
P7 = dict(grass="#4ACA46", rim="#34A03C", dirt="#A0703F", rockA="#8E8A92", rockB="#75707C", cream="#F5E9CC",
          creamEdge="#D9C49A", honey="#D9A25B", woodDark="#8A5A2B", sea="#2E9BE6", sky="#8FD3FF", gold="#FFD23A",
          pad="#15151F", navy="#160F2B", orange="#FF7A00", berry="#F0388F", lime="#7CF24E", grape="#8A2BE2",
          blue="#1677E8", lava="#FF9A1F")
LEAF, LEAF2 = "#3FAE3A", "#5BC84C"


def swirl_disc(t, R, th, col, alt, loc, K=5, n=32, arms=4, twist=0.55):
    """Lollipop disc in the XZ plane (faces -Y): spiral wedges in two colours, plain rim and back."""
    t._ix(col); ia = t._ix(alt)
    def fn():
        bm = t.bm; cx, cy, cz = loc
        V = lambda r, a, y: bm.verts.new((cx + r * math.cos(a), cy + y, cz + r * math.sin(a)))
        cf = bm.verts.new((cx, cy - th / 2, cz))
        rings = [[V(R * k / K, 2 * math.pi * j / n + twist * k, -th / 2) for j in range(n)] for k in range(1, K + 1)]
        wedge = lambda j: (j * 2 * arms // n) % 2
        for j in range(n):
            f = bm.faces.new((cf, rings[0][(j + 1) % n], rings[0][j])); f[t.cid] = ia if wedge(j) else -1
        for k in range(K - 1):
            A, Bq = rings[k], rings[k + 1]
            for j in range(n):
                f = bm.faces.new((A[j], A[(j + 1) % n], Bq[(j + 1) % n], Bq[j])); f[t.cid] = ia if wedge(j) else -1
        back = [V(R, 2 * math.pi * j / n + twist * K, th / 2) for j in range(n)]
        for j in range(n):
            f = bm.faces.new((rings[-1][j], rings[-1][(j + 1) % n], back[(j + 1) % n], back[j])); f[t.cid] = -1
        f = bm.faces.new(back); f[t.cid] = -1
    return t._run(col, fn, 0, 0, alt)


def m_table(c):
    """w2: chunky honey-wood duel table, three thick top boards, dark edge trim (no trim on the sitters' side), block legs.
    Low divider strip across the middle."""
    t = B("DuelTable", w=0.08, seg=2); dv = B("Divider", w=0.14, seg=2)
    HONEY, HONEY2, WD, WM = P7["honey"], "#E3AE68", P7["woodDark"], "#B97B3C"
    for i, y in enumerate((-1.735, 0.0, 1.735)):
        t.box((10.2, 1.7, 0.5), HONEY2 if i == 1 else HONEY, loc=(0, y, 3.35), w=0.12, seg=2)     # top boards (top 3.6)
    t.box((10.5, 0.4, 0.32), WD, loc=(0, -2.55, 2.96))                                               # front trim
    for x in (-5.05, 5.05):
        t.box((0.4, 5.5, 0.32), WD, loc=(x, 0, 2.96))                                                # end trims
    t.box((10.5, 0.3, 0.2), WD, loc=(0, 2.6, 3.0), w=0.06, seg=1)                                    # thin lip on the sitters' side
    for x in (-4.4, 4.4):
        for y in (-1.9, 1.9):
            t.box((0.85, 0.85, 2.85), WM, loc=(x, y, 1.425), w=0.1, seg=2)                           # block legs
            t.box((1.0, 1.0, 0.25), WD, loc=(x, y, 0.125), w=0.06, seg=1)                            # feet
        t.box((0.35, 3.0, 0.35), WD, loc=(x, 0, 0.6), w=0.06, seg=1)                                 # side stretchers
    dv.box((0.5, 5.2, 0.55), WD, loc=(0, 0, 3.875))                                                  # low divider strip
    tab = t.obj(c); div = dv.obj(c)
    return [tab, div], dict(cls={"DuelTable": "medium", "Divider": "small"}, cap=2500, sym="X",
        pivot="Bottom centre (floor), both parts. DuelTable bbox centre is 1.80 above the floor, so top = Position.Y + 1.80.",
        notes="v4 (sheet w2): top surface 3.60, 10.2 x 5.2 honey boards, dark trim on the front and ends; the sitters' side (+Y) "
              "has only a thin lip (underside 2.9) so knees clear. Legs at X +-4.4. Divider: low strip 0.55 above the top, X = 0.")


# ---- chairs v5 (owner-approved concept sheets assets/ui/sheets/chairs/c1-c6, blueprint docs/chair-art-prompts.md) ----
# Fit rules (WorldBuilder): seat top 2.13 at seat centre Y -0.25, footprint |x| <= 1.5, -1.3 <= y <= 1.5,
# armrest tops <= 2.7 with a >= 2.2 inner gap, backrest front >= +0.55, nothing above 2.85 forward of y -0.9.
# Where a blueprint row breaks a fit rule (most rows put the seat front at -1.35 to -1.55), the fit rule wins:
# the part is shifted back or shrunk and the builder's notes say so.

def _sp(t, e):
    if abs(t) < 1e-4: return 0.0                  # float32 noise on the sphere's axes would be blown up by t ** e
    return math.copysign(abs(t) ** e, t)


def pillow(t, size, col, loc=(0, 0, 0), rot=(0, 0, 0), p=0.35, u=16, v=10, under=None, under_k=0.25, clamp_top=None):
    """Puffy cushion: a UV sphere pushed toward a superellipsoid (p < 1 = boxier, 1 = ellipsoid). size = full
    extents, loc = centre. under = shadow colour for faces in the lower part (centre below loc.z - under_k * h/2)."""
    hx, hy, hz = (a / 2 for a in size)
    def fn():
        vs = bmesh.ops.create_uvsphere(t.bm, u_segments=u, v_segments=v, radius=1.0)["verts"]
        for q in vs:
            x, y, z = q.co
            q.co = Vector((_sp(x, p) * hx, _sp(y, p) * hy, _sp(z, p) * hz))
        bmesh.ops.transform(t.bm, matrix=M(loc, rot), verts=vs)
        if clamp_top is not None:                     # flat sitting zone on a rounder puff
            for q in vs: q.co.z = min(q.co.z, clamp_top)
    new = t._run(col, fn, 0, 0)
    if under:
        iu = t._ix(under)
        for f in new:
            if f.calc_center_median().z < loc[2] - under_k * hz: f[t.cid] = iu
    return new


def cushion(t, size, col, loc=(0, 0, 0), rot=(0, 0, 0), p=0.3, n=6, face="-y", under=None, under_k=0.25, clamp_top=None,
            buttons=(), depth=0.3, creases=(), cdepth=0.12, sig=0.2, csig=0.08, crease_col=None):
    """Tufted cushion on a cube-sphere (each side an n x n grid pushed to a superellipsoid, p < 1 = boxier), so tuft
    dents and creases land on real vertices. size = full extents, loc = centre. face = the tufted side: '-y' (back
    cushions, facing the sitter; face coords u = x, v = z) or '+z' (seats; u = x, v = y), coords -1..1. buttons = [(u, v)]
    dented by depth x the half thickness; creases = [((u0, v0), (u1, v1))] grooves fading from the first point to the
    second, cdepth deep; crease_col paints the dented faces. Returns (faces, button world positions)."""
    hx, hy, hz = (a / 2 for a in size); H = (hx, hy, hz)
    ax, sg = {"-y": (1, -1), "+z": (2, 1)}[face]; iu, iv = {"-y": (0, 2), "+z": (0, 1)}[face]
    mat = M(loc, rot); dv = {}
    def shape(c):
        d = c.normalized()
        return Vector((_sp(d.x, p) * hx, _sp(d.y, p) * hy, _sp(d.z, p) * hz))
    def dent(u, v):
        k = max([math.exp(-((u - bu) ** 2 + (v - bv) ** 2) / sig ** 2) * depth for bu, bv in buttons] + [0.0])
        for (u0, v0), (u1, v1) in creases:
            du, dv = u1 - u0, v1 - v0; L2 = du * du + dv * dv or 1.0
            s = min(max(((u - u0) * du + (v - v0) * dv) / L2, 0.0), 1.0)
            dist = math.hypot(u - u0 - s * du, v - v0 - s * dv)
            k = max(k, cdepth * (1 - s) * math.exp(-(dist / csig) ** 2))
        return k * H[ax]
    def fn():
        old = set(t.bm.faces)
        vs = bmesh.ops.create_cube(t.bm, size=2.0)["verts"]
        bmesh.ops.subdivide_edges(t.bm, edges=list({e for q in vs for e in q.link_edges}), cuts=n - 1, use_grid_fill=True)
        allv = list({q for f in t.bm.faces if f not in old for q in f.verts})
        for q in allv:
            c = q.co.copy(); s = shape(c)
            if c[ax] * sg > 0.999: dv[q] = dent(c[iu], c[iv]); s[ax] -= sg * dv[q]
            q.co = s
        bmesh.ops.transform(t.bm, matrix=mat, verts=allv)
        if clamp_top is not None:
            for q in allv: q.co.z = min(q.co.z, clamp_top)
    new = t._run(col, fn, 0, 0)
    if under:
        iu_ = t._ix(under)
        for f in new:
            if f.calc_center_median().z < loc[2] - under_k * hz: f[t.cid] = iu_
    if crease_col and dv:
        ic, top = t._ix(crease_col), max(dv.values()) or 1.0
        for f in new:
            if sum(dv.get(q, 0.0) for q in f.verts) / len(f.verts) > 0.3 * top: f[t.cid] = ic
    bw = []
    for bu, bv in buttons:
        c = Vector((0, 0, 0)); c[ax] = sg; c[iu] = bu; c[iv] = bv
        s = shape(c); s[ax] -= sg * dent(bu, bv)
        bw.append(mat @ s)
    return new, bw


def twist_disc(t, R, th, col, alt, loc, n=8, rings=20, turns=1.25, dome=0.06):
    """Swirl lollipop face in the XZ plane (faces -Y): a polar grid whose rings turn by a whole multiple of half a sector,
    so the vertex set stays mirror-symmetric on X (gate A15) while the grid lines follow an Archimedean spiral. Half the
    sectors are painted alt, which gives one clean spiral band along real edges. dome bulges the face toward -Y. The outer
    ring is an n-gon: hide it under a rim torus."""
    ia = t._ix(alt)
    step = 2 * math.pi * turns / rings
    q = round(step / (math.pi / n)); step = q * math.pi / n           # snap the per-ring twist to k * half a sector
    def fn():
        bm = t.bm; cx, cy, cz = loc
        def V(r, a):
            y = -th / 2 - dome * (1 - (r / R) ** 2)
            return bm.verts.new((cx + r * math.cos(a), cy + y, cz + r * math.sin(a)))
        a0 = math.pi / 2                                              # a ring vertex on the mirror axis
        cf = V(0, 0)
        rg = [[V(R * k / rings, a0 + step * k + 2 * math.pi * j / n) for j in range(n)] for k in range(1, rings + 1)]
        for j in range(n):
            f = bm.faces.new((cf, rg[0][(j + 1) % n], rg[0][j])); f[t.cid] = ia if j < n // 2 else -1
        for k in range(rings - 1):
            A, Bq = rg[k], rg[k + 1]
            for j in range(n):
                f = bm.faces.new((A[j], A[(j + 1) % n], Bq[(j + 1) % n], Bq[j])); f[t.cid] = ia if j < n // 2 else -1
        back = [bm.verts.new((cx + R * math.cos(a0 + 2 * math.pi * j / n), cy + th / 2, cz + R * math.sin(a0 + 2 * math.pi * j / n))) for j in range(n)]
        # side wall: outer ring (twisted by step * (rings - 1)) to the back ring; the twist is a whole number of half sectors
        sh = round(step * rings / (2 * math.pi / n))
        for j in range(n):
            f = bm.faces.new((rg[-1][j], rg[-1][(j + 1) % n], back[(j + 1 + sh) % n], back[(j + sh) % n])); f[t.cid] = -1
        f = bm.faces.new(back[::-1]); f[t.cid] = -1
    return t._run(col, fn, 0, 0, alt)


def puff(t, r, col, loc, scale=(1, 1, 1), under=None, deep=None, u=14, v=9):
    """Cloud puff: ball with a blue underside (under) and an optional deeper fold colour (deep) at the very bottom."""
    new = t.ball(r, col, loc=loc, scale=scale, u=u, v=v)
    hz = r * scale[2]
    for f in new:
        z = f.calc_center_median().z
        if deep and z < loc[2] - 0.6 * hz: f[t.cid] = t._ix(deep)
        elif under and z < loc[2] - 0.1 * hz: f[t.cid] = t._ix(under)
    return new


def torus(t, R, r, col, loc=(0, 0, 0), rot=(0, 0, 0), n=20, m=8):
    """Closed ring around local Z."""
    def fn():
        rings = []
        for i in range(n):
            a = 2 * math.pi * i / n
            rings.append([t.bm.verts.new(((R + r * math.cos(2 * math.pi * j / m)) * math.cos(a),
                                          (R + r * math.cos(2 * math.pi * j / m)) * math.sin(a),
                                          r * math.sin(2 * math.pi * j / m))) for j in range(m)])
        for i in range(n):
            A, Bq = rings[i], rings[(i + 1) % n]
            for j in range(m):
                t.bm.faces.new((A[j], Bq[j], Bq[(j + 1) % m], A[(j + 1) % m]))
        bmesh.ops.transform(t.bm, matrix=M(loc, rot), verts=[q for rg in rings for q in rg])
    return t._run(col, fn, 0, 0)


def prism(t, pts, d, col, loc=(0, 0, 0), rot=(0, 0, 0), w=None, seg=None):
    """Outline pts (x, z) extruded d along Y (centred), so the flat face looks at -Y. Caps are n-gons (triangulated
    on export by LF_Tri)."""
    def fn():
        A = [t.bm.verts.new((x, -d / 2, z)) for x, z in pts]; Bq = [t.bm.verts.new((x, d / 2, z)) for x, z in pts]
        n = len(pts)
        for i in range(n):
            j = (i + 1) % n; t.bm.faces.new((A[i], A[j], Bq[j], Bq[i]))
        t.bm.faces.new(A[::-1]); t.bm.faces.new(Bq)
        bmesh.ops.transform(t.bm, matrix=M(loc, rot), verts=A + Bq)
        t.bm.normal_update()                          # _run's bevel picks edges by face angle: needs real normals
    return t._run(col, fn, w, seg)


def cloft(t, stations, col, w=0, seg=0):
    """B.loft with face normals updated before the bevel (B.loft skips that, so its w/seg bevel never fires; left
    as is so the other models keep their geometry)."""
    def fn():
        rings = []
        for c_, xd, yd, hw, hh in stations:
            c_, xd, yd = Vector(c_), Vector(xd).normalized(), Vector(yd).normalized()
            rings.append([t.bm.verts.new(c_ + xd * a * hw + yd * b * hh) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
        for A, Bq in zip(rings, rings[1:]):
            for j in range(4):
                t.bm.faces.new((A[j], A[(j + 1) % 4], Bq[(j + 1) % 4], Bq[j]))
        t.bm.faces.new(rings[0][::-1]); t.bm.faces.new(rings[-1])
        t.bm.normal_update()
    return t._run(col, fn, w, seg)


def roundrect(w, h, r, n=4, top_r=None):
    """CCW (x, z) outline of a w x h rectangle centred on 0 with corner radius r (top corners top_r)."""
    top_r = r if top_r is None else top_r
    pts = []
    for (cx, cz, a0, rr) in ((w / 2 - r, -h / 2 + r, -90, r), (w / 2 - top_r, h / 2 - top_r, 0, top_r),
                             (-w / 2 + top_r, h / 2 - top_r, 90, top_r), (-w / 2 + r, -h / 2 + r, 180, r)):
        for k in range(n + 1):
            a = math.radians(a0 + 90 * k / n)
            pts.append((cx + rr * math.cos(a), cz + rr * math.sin(a)))
    return pts


def rock(t, stations, col, top=None, jit=0.04, seed=0, w=0.08, flat_top=False, cut=0.6):
    """Faceted rock block: a loft through (cx, cy, z, half_x, half_y) stations with octagonal rings (corners cut to
    `cut` of the half size; 1.0 = plain box), jittered, chamfered (seg 1). flat_top keeps the top cap's height exact
    (seat surfaces). top = colour for up-facing faces near the top."""
    rnd = random.Random(seed)
    oct_ = [(-cut, -1), (cut, -1), (1, -cut), (1, cut), (cut, 1), (-cut, 1), (-1, cut), (-1, -cut)] if cut < 1 else            [(-1, -1), (1, -1), (1, 1), (-1, 1)]
    n = len(oct_)
    def fn():
        rings = []
        for cx, cy, z, hx, hy in stations:
            rings.append([t.bm.verts.new((cx + a * hx, cy + b * hy, z)) for a, b in oct_])
        for A, Bq in zip(rings, rings[1:]):
            for j in range(n):
                t.bm.faces.new((A[j], A[(j + 1) % n], Bq[(j + 1) % n], Bq[j]))
        t.bm.faces.new(rings[0][::-1]); t.bm.faces.new(rings[-1])
        for k, rg in enumerate(rings):
            for q in rg:
                dz = 0 if (k == 0 or (flat_top and k == len(rings) - 1)) else rnd.uniform(-1, 1) * jit
                q.co += Vector((rnd.uniform(-1, 1) * jit, rnd.uniform(-1, 1) * jit, dz))
        t.bm.normal_update()
    new = t._run(col, fn, w, 1)
    if top:
        it, ic = t._ix(top), t._ix(col)
        for f in t.bm.faces:
            if f[t.cid] == ic and f.calc_center_median().z > stations[-1][2] - 0.25:
                f.normal_update()
                if f.normal.z > 0.6: f[t.cid] = it
    return new


def recolor(t, faces, fn):
    """fn(face) -> colour hex or None (keep)."""
    for f in faces:
        c = fn(f)
        if c: f[t.cid] = t._ix(c)


def tilt_about(P, ang):
    """Point mapper: rotate about the X axis through P by ang degrees (negative = top leans back, +Y)."""
    R = Matrix.Rotation(math.radians(ang), 3, "X"); P = Vector(P)
    return lambda p: tuple(P + R @ (Vector(p) - P))


def chair_fit(parts, round_seat=None):
    """Fit check against the game's seat (WorldBuilder) and a blocky 5-stud R15 seated at (0, -0.25, 2.13).
    Hard fails: footprint, seat top, table lip, armrest height/gap, backrest front, and any chair geometry touching
    the dummy's torso, head, thighs or upper arms (arms may rest on armrests below z 2.75)."""
    from mathutils.bvhtree import BVHTree
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get()
    bm = bmesh.new()
    for o in parts:
        ev = o.evaluated_get(dg); me = ev.to_mesh(); tmp = me.copy(); tmp.transform(o.matrix_world)
        bm.from_mesh(tmp); bpy.data.meshes.remove(tmp); ev.to_mesh_clear()
    bm.verts.ensure_lookup_table(); bm.faces.ensure_lookup_table()
    tree = BVHTree.FromBMesh(bm)
    V = [q.co.copy() for q in bm.verts]
    lo = Vector([min(p[i] for p in V) for i in range(3)]); hi = Vector([max(p[i] for p in V) for i in range(3)])
    fails, info = [], {}
    tol = 0.005
    if max(-lo.x, hi.x) > 1.5 + tol: fails.append(f"footprint x {lo.x:.2f}..{hi.x:.2f} > +-1.5")
    if lo.y < -1.3 - tol: fails.append(f"front edge y {lo.y:.2f} < -1.3")
    if hi.y > 1.5 + tol: fails.append(f"back y {hi.y:.2f} > 1.5")
    if abs(lo.z) > 0.01: fails.append(f"bottom z {lo.z:.2f} != 0")
    if not 4.4 - tol <= hi.z <= 5.5 + tol: fails.append(f"height {hi.z:.2f} not 4.4-5.5")
    info["bbox"] = [round(v, 2) for v in (*lo, *hi)]
    hs = []
    for i in range(7):
        for j in range(7):
            x, y = -0.9 + 0.3 * i, -1.15 + 1.6 * j / 6
            if round_seat and (x ** 2 + (y + 0.25) ** 2) ** 0.5 > round_seat: continue
            hit = tree.ray_cast(Vector((x, y, 2.6)), Vector((0, 0, -1)), 3.0)[0]
            hs.append(hit.z if hit else -1)
    info["seat_z"] = [round(min(hs), 3), round(max(hs), 3)]
    if min(hs) < 2.10 or max(hs) > 2.16: fails.append(f"seat top {info['seat_z']} not 2.13+-0.03")
    lip = max((p.z for p in V if p.y < -0.9), default=0)
    info["lip_max_z"] = round(lip, 3)
    if lip > 2.85: fails.append(f"z {lip:.2f} above 2.85 forward of y -0.9")
    fwd = [p for p in V if p.z > 2.3 and abs(p.x) > 0.9 and p.y < -0.92]
    if fwd: fails.append(f"armrest front past y -0.9 ({min(p.y for p in fwd):.2f})")
    br = []
    for x in (-0.5, 0.0, 0.5):
        for z in (2.5, 3.2, 3.9):
            hit = tree.ray_cast(Vector((x, -0.25, z)), Vector((0, 1, 0)), 3.0)[0]
            if hit: br.append(hit.y)
    info["backrest_front_y"] = round(min(br), 3) if br else None
    if not br: fails.append("no backrest found behind the sitter")
    elif min(br) < 0.55: fails.append(f"backrest front y {min(br):.2f} < 0.55")
    arm = [p for p in V if abs(p.x) > 0.3 and -0.9 < p.y < 0.5 and 2.4 < p.z < 3.4]
    if arm:
        info["armrest_top"] = round(max(p.z for p in arm), 3); info["armrest_inner_x"] = round(min(abs(p.x) for p in arm), 3)
        if info["armrest_top"] > 2.7 + tol: fails.append(f"armrest top {info['armrest_top']} > 2.7")
        if info["armrest_inner_x"] < 1.1 - tol: fails.append(f"armrest inner gap {2 * info['armrest_inner_x']:.2f} < 2.2")
    boxes = {"torso": ((-1, -0.75, 2.15), (1, 0.25, 4.15)), "head": ((-0.6, -0.85, 4.15), (0.6, 0.35, 5.35)),
             "thighs": ((-1, -1.75, 2.15), (1, 0.25, 3.15)), "armL_upper": ((-2, -0.75, 2.75), (-1, 0.25, 4.15)),
             "armR_upper": ((1, -0.75, 2.75), (2, 0.25, 4.15)), "armL_low": ((-2, -0.75, 2.15), (-1, 0.25, 2.75)),
             "armR_low": ((1, -0.75, 2.15), (2, 0.25, 2.75))}
    touch = {}
    for nm, (a, b) in boxes.items():
        db = bmesh.new()
        vs = bmesh.ops.create_cube(db, size=1.0)["verts"]
        bmesh.ops.transform(db, matrix=M([(a[i] + b[i]) / 2 for i in range(3)], (0, 0, 0), [b[i] - a[i] for i in range(3)]), verts=vs)
        hitn = len(tree.overlap(BVHTree.FromBMesh(db))); db.free()
        inside = sum(1 for p in V if all(a[i] < p[i] < b[i] for i in range(3)))
        touch[nm] = hitn + inside
        if (hitn or inside) and not nm.endswith("_low"): fails.append(f"dummy {nm} touches the chair ({hitn} faces, {inside} verts)")
    info["dummy_contacts"] = touch
    bm.free()
    return dict(fails=fails, info=info)


def _fit_meta(parts, meta, round_seat=None):
    fit = chair_fit(parts, round_seat)
    meta["fit"] = fit
    return [parts[0]] + parts[1:], meta


def spiral_disc(t, R, th, col, alt, loc, K=5, n=28, arms=2, turns=0.85):
    """Lollipop disc in the XZ plane (faces -Y) on an untwisted polar grid; the spiral is paint only (face colour by
    angle + turns * radius), so no quad folds over its neighbour. Plain rim and back."""
    ia = t._ix(alt)
    def fn():
        bm = t.bm; cx, cy, cz = loc
        V = lambda r, a, y: bm.verts.new((cx + r * math.cos(a), cy + y, cz + r * math.sin(a)))
        def paint(f, r, a):
            ph = (a + 2 * math.pi * turns * r / R) / (2 * math.pi) * 2 * arms
            f[t.cid] = ia if int(math.floor(ph)) % 2 else -1
        cf = V(0, 0, -th / 2)
        rings = [[V(R * k / K, 2 * math.pi * j / n, -th / 2) for j in range(n)] for k in range(1, K + 1)]
        for j in range(n):
            f = bm.faces.new((cf, rings[0][(j + 1) % n], rings[0][j])); paint(f, 0.5 * R / K, 2 * math.pi * (j + 0.5) / n)
        for k in range(K - 1):
            A, Bq = rings[k], rings[k + 1]
            for j in range(n):
                f = bm.faces.new((A[j], A[(j + 1) % n], Bq[(j + 1) % n], Bq[j])); paint(f, R * (k + 1.5) / K, 2 * math.pi * (j + 0.5) / n)
        back = [V(R, 2 * math.pi * j / n, th / 2) for j in range(n)]
        for j in range(n):
            f = bm.faces.new((rings[-1][j], rings[-1][(j + 1) % n], back[(j + 1) % n], back[j])); f[t.cid] = -1
        f = bm.faces.new(back); f[t.cid] = -1
    return t._run(col, fn, 0, 0, alt)


def chair_default(c):
    """c1 sheet: friendly diner chair. Puffy cherry cushion on a cream shell, four stubby splayed chrome legs with dark
    foot caps and side bars, two chrome back posts, cream back frame around a tufted red back cushion (leans back 8 deg)."""
    t = B("Chair_Default", w=0.08, seg=2)
    RED, RED_D, CREAM, CHR, CHR_H, CAP = "#E8394A", "#B81F33", "#FFF6E6", "#AFC0E2", "#E4ECFA", "#3A3F55"
    # seat: a tall puffy cushion clamped flat at 2.13, so its sides roll out over the shell (front -1.28, fit rule -1.3)
    cushion(t, (2.3, 2.02, 0.8), RED, loc=(0, -0.27, 1.77), p=0.25, n=6, face="+z", under=RED_D, under_k=0.1, clamp_top=2.13)
    prism(t, roundrect(2.5, 2.28, 0.45, n=3), 0.4, CREAM, loc=(0, -0.155, 1.56), rot=(90, 0, 0), w=0.13, seg=2)   # shell z 1.36-1.76
    for sx in (-1, 1):
        for (yt, yb) in ((-0.82, -0.98), (0.62, 0.78)):
            top, bot = Vector((sx * 0.86, yt, 1.48)), Vector((sx * 1.0, yb, 0.22))
            cloft(t, [(bot, (1, 0, 0), (0, 1, 0), 0.19, 0.19), (top, (1, 0, 0), (0, 1, 0), 0.225, 0.225)], CHR, w=0.13, seg=2)
            t.cyl(0.285, 0.265, 0.3, CAP, loc=(bot.x, bot.y, 0.0), seg=12, w=0.08, bseg=2)     # rubber foot cap z 0-0.30
        f = lambda z, a, b: a + (b - a) * (z - 1.48) / (0.22 - 1.48)
        za = 0.62
        pf = Vector((f(za, sx * 0.86, sx * 1.0), -0.9, za)); pb = Vector((f(za, sx * 0.86, sx * 1.0), 0.7, za))
        t.cyl(0.11, 0.11, (pb - pf).length, CHR_H, loc=tuple(pf), rot=(-90, 0, 0), seg=8, w=0.03, bseg=1)   # side bar
    T = tilt_about((0, 0.95, 2.9), -8)
    for sx in (-1, 1):
        t.cyl(0.16, 0.16, 1.5, CHR, loc=(sx * 0.74, 0.97, 1.62), seg=10, w=0.04, bseg=1)           # back posts z 1.62-3.12
    prism(t, roundrect(2.42, 1.62, 0.55, n=4), 0.38, CREAM, loc=T((0, 1.07, 3.62)), rot=(-8, 0, 0), w=0.12, seg=2)   # back frame, top 4.42
    cr = [((0, 0), (sgu * 0.95, sgv * 0.95)) for sgu in (-1, 1) for sgv in (-1, 1)]
    _, bw = cushion(t, (2.0, 0.56, 1.3), RED, loc=T((0, 0.93, 3.62)), rot=(-8, 0, 0), p=0.32, n=6, face="-y", under=RED_D,
                    under_k=0.55, buttons=[(0, 0)], depth=0.5, sig=0.32, creases=cr, cdepth=0.38, csig=0.13)
    t.ball(0.17, RED_D, loc=tuple(bw[0] + Vector((0, 0.03, 0))), scale=(1, 0.75, 1), u=10, v=6)    # one tuft button in the dent
    ch = t.obj(c)
    meta = dict(cls={"Chair_Default": "medium"}, cap=3000, sym="X", pivot="Bottom centre (floor).", view=(-0.75, -1.0, 0.45),
        notes="v5 (sheet c1): red puffy cushion (top 2.13) on a cream shell, splayed chrome legs with foot caps and side bars, "
              "cream back frame (leans back 8 deg, top 4.4) with a tufted red cushion. Fit deviation: cushion 2.05 deep and "
              "shell 2.3 deep (blueprint 2.2 / 2.4) so the front stops at y -1.3.")
    return _fit_meta([ch], meta)


def chair_throne(c):
    """c4 sheet: massive gold seat box on bun feet with a scalloped apron, puffy tufted purple cushions, thick low gold
    armrests with knob caps, gold back with crown band, three rounded crown points tipped with balls, big ruby (Glow)."""
    t = B("Chair_Throne", w=0.1, seg=1); g = B("Glow", w=0)
    GOLD, GOLD_H, GOLD_D, PURP, PURP_D, TUFT = "#FFC93C", "#FFE59A", "#E8A21E", "#7A3CF0", "#5626B8", "#4A1FA0"
    for sx in (-1, 1):
        for y in (-0.95, 0.95):
            t.ball(0.34, GOLD_D, loc=(sx * 1.08, y, 0.187), scale=(1, 1, 0.55), u=10, v=6)             # bun feet z 0-0.34
    t.box((2.8, 2.5, 1.1), GOLD, loc=(0, 0.0, 0.83), w=0.14, seg=1)                                  # seat box z 0.28-1.38, y -1.25..1.25
    ap = [(-1.2, 0.0), (1.2, 0.0)]
    for k in range(3):                                                                               # 3 hanging scallops, right to left
        xc = 0.8 - 0.8 * k
        for i in range(7):
            u = 1 - 2 * i / 6
            ap.append((xc + 0.4 * u, -0.22 - 0.2 * math.sqrt(max(0.0, 1 - u * u))))
    ap = [ap[0], ap[1]] + [p for i, p in enumerate(ap[2:]) if i == 0 or p != ap[2:][i - 1]]
    prism(t, ap, 0.08, GOLD_D, loc=(0, -1.255, 1.12), w=0.03, seg=1)                                  # apron, 0.02 proud of the box front
    pillow(t, (2.25, 2.08, 0.86), PURP, loc=(0, -0.25, 2.13 - 0.43), p=0.2, u=16, v=10, under=PURP_D)   # seat cushion (front -1.25)
    for x in (-0.45, 0.45):
        for y in (-0.7, 0.2):
            t.ball(0.075, TUFT, loc=(x, y, 2.06), u=6, v=4)                                          # tufts, top 2.135
    for sx in (-1, 1):
        t.box((0.4, 1.65, 0.44), GOLD, loc=(sx * 1.3, 0.275, 2.43), w=0.13, seg=1)                  # armrest z 2.21-2.65, y -0.55..1.1
        t.box((0.38, 0.4, 1.3), GOLD, loc=(sx * 1.3, -0.6, 1.6), w=0.1, seg=1)                   # front pillar
        t.ball(0.25, GOLD_H, loc=(sx * 1.3, -0.64, 2.45), scale=(0.79, 1, 0.96), u=10, v=7)          # big knob cap, top 2.69, front -0.89
    prism(t, roundrect(2.7, 2.75, 0.18, n=3, top_r=0.55), 0.45, GOLD, loc=(0, 0.98, 3.475), w=0.12, seg=1)   # back z 2.1-4.85, front 0.755
    pillow(t, (2.0, 0.34, 2.0), PURP, loc=(0, 0.72, 3.45), p=0.33, u=14, v=10, under=PURP_D, under_k=0.6)   # back cushion, front 0.55
    for x in (-0.42, 0.42):
        for z in (3.0, 3.85):
            t.ball(0.075, TUFT, loc=(x, 0.575, z), u=6, v=4)
    t.box((2.6, 0.44, 0.38), GOLD, loc=(0, 0.93, 4.72), w=0.1, seg=1)                              # crown band z 4.53-4.91
    for x, h, rb in ((-0.92, 0.3, 0.15), (0.0, 0.42, 0.17), (0.92, 0.3, 0.15)):
        t.cyl(0.36, 0.13, h + 0.06, GOLD, loc=(x, 0.93, 4.85), seg=10, w=0.05, bseg=1)                # rounded crown points
        t.ball(rb, GOLD_H, loc=(x, 0.93, 4.91 + h), u=8, v=6)                                         # tops 5.36 / 5.50
    torus(t, 0.36, 0.09, GOLD_H, loc=(0, 0.69, 4.72), rot=(90, 0, 0), n=16, m=6)                  # bezel
    rb = g.lathe([(0, -0.15), (0.33, 0.0), (0.33, 0.04), (0.23, 0.12), (0, 0.13)], "#E8243A", steps=8)    # pavilion, girdle, crown, table
    bmesh.ops.transform(g.bm, matrix=M((0, 0.66, 4.72), (90, 0, 0)), verts=list({q for f in rb for q in f.verts}))   # table faces -Y, sunk in the bezel
    ch = t.obj(c); gl = g.obj(c, smooth=False)
    meta = dict(cls={"Chair_Throne": "medium", "Glow": "small"}, cap=3000, sym="X", pivot="Bottom centre (floor), both parts.",
        view=(-0.75, -1.0, 0.45),
        notes="v5 (sheet c4): gold seat box on bun feet, scalloped apron, tufted purple cushions (seat top 2.13), armrests top "
              "2.65 with knob caps, crown band with three ball-tipped points (top 5.5). Glow = faceted ruby in the bezel (Neon). "
              "Fit deviations: bun feet at y +-0.95 and seat box 2.5 deep (blueprint 1.05 / 2.7) so nothing passes y -1.3.")
    return _fit_meta([ch, gl], meta)


def chair_gamer(c):
    """c3 sheet: esports racing chair. Black shell, electric-blue wings / bolsters / arm pads, one lime stripe, headrest
    pillow with a lime bolt, five-spoke star base on chunky casters, chrome gas lift. Glow = wing LED strips + hub ring."""
    t = B("Chair_Gamer", w=0.08, seg=2); g = B("Glow", w=0.02, seg=1)
    BLK, BLK_H, BLUE, LIME, DARK, CHR, SLOT = "#1E2230", "#2C3246", "#3FA9F5", "#9BFF3A", "#2C2C3A", "#C9D2DE", "#0E1018"
    t.cyl(0.36, 0.34, 0.3, DARK, loc=(0, 0, 0.28), seg=16, w=0.06, bseg=1)                         # hub z 0.28-0.58
    RS = 1.16
    for k in range(5):
        a = math.radians(90 + 72 * k)                                                               # one spoke straight back (+Y)
        d = Vector((math.cos(a), math.sin(a), 0)); sd = Vector((-d.y, d.x, 0))
        cloft(t, [(d * 0.2 + Vector((0, 0, 0.47)), sd, (0, 0, 1), 0.17, 0.13),
                (d * RS + Vector((0, 0, 0.42)), sd, (0, 0, 1), 0.14, 0.1)], BLK, w=0.06, seg=1)   # spoke
        tip = d * RS
        t.box((0.2, 0.2, 0.22), DARK, loc=tip + Vector((0, 0, 0.3)), rot=(0, 0, math.degrees(a)), w=0, seg=0)   # fork
        # wheel: cylinder axis along sd, centred on the spoke tip
        q = sd.normalized(); rz = math.degrees(math.atan2(q.y, q.x)) - 90
        t.cyl(0.19, 0.19, 0.24, DARK, loc=tip - q * 0.12 + Vector((0, 0, 0.19)), rot=(-90, 0, rz), seg=10, w=0, bseg=0)
        t.cyl(0.09, 0.09, 0.28, BLUE, loc=tip - q * 0.14 + Vector((0, 0, 0.19)), rot=(-90, 0, rz), seg=6, w=0, bseg=0)   # blue hub
    t.cyl(0.29, 0.22, 0.34, BLK, loc=(0, 0, 0.56), seg=12, w=0.04, bseg=1)                          # cover cone
    t.cyl(0.16, 0.16, 0.5, CHR, loc=(0, 0, 0.86), seg=12, w=0, bseg=0)                           # chrome gas lift z 0.86-1.36
    t.box((1.0, 1.0, 0.16), BLK, loc=(0, -0.15, 1.33), w=0.05, seg=1)                               # seat plate
    prism(t, roundrect(2.6, 2.3, 0.45, n=3), 0.45, BLK, loc=(0, -0.15, 1.545), rot=(90, 0, 0), w=0.12, seg=1)   # bucket z 1.32-1.77
    pillow(t, (2.1, 2.08, 0.5), BLK_H, loc=(0, -0.25, 2.13 - 0.25), p=0.24, u=16, v=10, under=BLK)  # seat insert, top 2.13
    for sx in (-1, 1):
        pillow(t, (0.3, 2.1, 0.66), BLUE, loc=(sx * 1.22, -0.2, 2.3 - 0.33), p=0.4, u=10, v=6, under="#2B86D0")   # bolsters top 2.30
    T = tilt_about((0, 0.85, 2.05), -8)
    prism(t, roundrect(2.2, 2.65, 0.3, n=3, top_r=0.55), 0.45, BLK, loc=T((0, 0.82, 3.38)), rot=(-8, 0, 0), w=0.12, seg=1)   # backrest
    t.box((0.6, 0.12, 2.3), LIME, loc=T((0, 0.615, 3.3)), rot=(-8, 0, 0), w=0.04, seg=1)          # lime stripe, 0.04 proud
    for sx in (-1, 1):
        t.box((0.34, 0.12, 0.55), SLOT, loc=T((sx * 0.62, 0.62, 4.15)), rot=(-8, 0, 0), w=0, seg=0)   # shoulder slots
        wl = Vector(T((sx * 1.18, 0.9, 3.45))); wr = (-8, 0, -sx * 15)
        t.box((0.38, 0.5, 2.25), BLUE, loc=tuple(wl), rot=wr, w=0.12, seg=2)                         # wings
        Rw = Euler([math.radians(a) for a in wr]).to_matrix()
        g.box((0.1, 0.1, 1.95), BLUE, loc=tuple(wl + Rw @ Vector((sx * 0.1, -0.24, 0))), rot=wr)    # LED strip, 0.04 proud of the front edge
        t.box((0.22, 0.22, 0.95), DARK, loc=(sx * 1.3, -0.25, 1.98), w=0.05, seg=1)                  # arm post
        t.box((0.4, 1.1, 0.13), DARK, loc=(sx * 1.3, -0.35, 2.47), w=0.05, seg=1)                     # arm pad base
        pillow(t, (0.38, 1.06, 0.16), BLUE, loc=(sx * 1.3, -0.35, 2.65 - 0.08), p=0.35, u=10, v=6)   # pad top 2.65
    pillow(t, (1.15, 0.32, 0.6), BLK_H, loc=T((0, 0.57, 4.72)), rot=(-8, 0, 0), p=0.35, u=12, v=8, under=BLK)   # headrest pillow
    bolt = [(0.06, 0.26), (-0.14, -0.01), (-0.01, -0.01), (-0.07, -0.26), (0.15, 0.06), (0.02, 0.06)]
    prism(g, bolt, 0.06, LIME, loc=T((0, 0.41, 4.72)), rot=(-8, 0, 0), w=0.015, seg=1)              # bolt (in Glow: it is the one asymmetric shape), 0.02 proud
    torus(g, 0.38, 0.07, LIME, loc=(0, 0, 0.44), n=16, m=5)                                         # hub ring, sunk 0.05
    ch = t.obj(c); gl = g.obj(c)
    meta = dict(cls={"Chair_Gamer": "medium", "Glow": "small"}, cap=3000, sym={"Chair_Gamer": "X", "Glow": None}, pivot="Bottom centre (floor), both parts.",
        view=(-0.75, -1.0, 0.45),
        notes="v5 (sheet c3): black bucket + insert (top 2.13), blue bolsters and wings, one lime stripe, headrest pillow with a "
              "lime bolt, arm pads top 2.65, five-spoke base. Glow = blue wing LED strips + lime hub ring + the headrest bolt (Neon; the bolt is the one mirror-asymmetric shape, so it lives in Glow and the body keeps A15). Fit deviations: "
              "bucket 2.3 deep centred -0.15 and spoke radius 1.16 with one spoke to the back (blueprint 1.35) so the casters "
              "stay inside y -1.3 and x +-1.5; arm pads at x +-1.3 for the 2.2 gap.")
    return _fit_meta([ch, gl], meta)


def chair_candy(c):
    """c2 sheet: round cookie seat with glossy pink icing and drips, rim sprinkles, candy-cane legs on gumdrop feet,
    swirl lollipop backrest on a thick white stick with two wrapper bows."""
    t = B("Chair_Candy", w=0.06, seg=1)
    COOK, COOK_D, ICE, ICE_D, SWIRL, WHITE, RED = "#E8B36A", "#C98A45", "#FF7EB6", "#E0559A", "#FF4FA0", "#FFFFFF", "#E8394A"
    SY = -0.08                       # seat disc centre: front at y -1.30 (blueprint -0.25 would put the r 1.3 icing at -1.55)
    ck = t.lathe([(0, 1.30), (0.98, 1.30), (1.07, 1.34), (1.12, 1.43), (1.12, 1.74), (1.09, 1.84), (0, 1.84)], COOK, steps=20,
                 loc=(0, SY, 0))                                                                    # cookie z 1.30-1.84
    recolor(t, ck, lambda f: COOK_D if f.calc_center_median().z < 1.45 else None)                  # darker baked bottom edge
    t.lathe([(0, 1.79), (1.16, 1.79), (1.21, 1.84), (1.22, 1.97), (1.20, 2.07), (1.14, 2.12), (1.06, 2.13), (0, 2.13)],
            ICE, steps=20, loc=(0, SY, 0))                                                           # icing z 1.79-2.13, flat top r 1.06
    for deg, L in ((0, 0.55), (60, 0.4), (-60, 0.4), (130, 0.5), (-130, 0.5)):                      # drips, mirrored
        a = math.radians(-90 + deg)
        d = Vector((math.cos(a), math.sin(a), 0))
        p = Vector((0, SY, 0)) + d * 1.115
        t.ball(0.17, ICE, loc=(p.x, p.y, 1.86 - L / 2 + 0.1), scale=(1, 0.58, (L / 2 + 0.12) / 0.17), rot=(0, 0, math.degrees(a) + 90), u=8, v=5)
    cols = [WHITE, "#7CF24E", "#FFD23A", "#4FC0FF", WHITE]
    cols2 = ["#FFD23A", "#4FC0FF", WHITE, "#7CF24E", "#4FC0FF"]
    # sprinkles: on top of the icing only where no thigh or torso sits (back half, outer sides), plus two on the front rim edge
    for k, (deg, rr, zc) in enumerate(((30, 1.185, 2.07), (90, 1.1, 2.13), (125, 1.0, 2.15), (160, 0.98, 2.15))):
        for sgn, cl in ((1, cols[k]), (-1, cols2[k])):
            a = math.radians(-90 + sgn * deg)
            d = Vector((math.cos(a), math.sin(a), 0))
            p = Vector((0, SY, zc)) + d * rr
            t.ball(0.065, cl, loc=tuple(p), scale=(2.4, 1, 1), rot=(0, 0, math.degrees(a) + 90 + 30 * (1 if k % 2 else -1) * sgn), u=6, v=4)
    for sx in (-1, 1):
        for y0, ftc in ((SY - 0.62, "#FF9EC8" if sx < 0 else "#9BE7FF"), (SY + 0.6, "#B8F27A" if sx < 0 else "#FFE08A")):
            top = Vector((sx * 0.72, y0, 1.38)); bot = Vector((sx * 0.8, y0 + (-0.06 if y0 < SY else 0.06), 0.2))
            dirv = (top - bot)
            q = Vector((0, 0, 1)).rotation_difference(dirv.normalized()).to_euler()
            new = t.lathe([(0, 0), (0.17, 0)] + [(0.17, dirv.length * k / 5) for k in range(1, 5)] + [(0.17, dirv.length), (0, dirv.length)],
                          WHITE, steps=8)
            vs = list({q2 for f in new for q2 in f.verts})
            bmesh.ops.transform(t.bm, matrix=M(tuple(bot), tuple(math.degrees(v) for v in q)), verts=vs)
            def band(f, bot=bot, dirv=dirv):
                cc = f.calc_center_median() - bot
                h = cc.dot(dirv.normalized()); ang = math.atan2(cc.y, cc.x)
                return RED if int(math.floor((h + 0.16 * ang / math.pi) / 0.22)) % 2 == 0 else None
            recolor(t, new, band)
            t.lathe([(0, 0), (0.25, 0), (0.29, 0.06), (0.27, 0.17), (0.18, 0.27), (0, 0.3)], ftc, steps=10,
                    loc=(bot.x, bot.y, 0))                                                           # gumdrop foot z 0-0.30
    t.cyl(0.16, 0.16, 2.2, WHITE, loc=(0, 0.95, 1.75), seg=14, w=0.04, bseg=1)                     # stick z 1.75-3.95
    spiral_disc(t, 0.9, 0.32, SWIRL, WHITE, (0, 0.95, 3.98), K=7, n=28, arms=1, turns=1.5)           # disc front y 0.79
    torus(t, 0.92, 0.18, SWIRL, loc=(0, 0.95, 3.98), rot=(90, 0, 0), n=20, m=6)                     # glossy rim, top 5.08
    for sx, bc in ((-1, "#7CF24E"), (1, "#FFD23A")):                                                # wrapper bows (mint / yellow)
        bx = sx * 1.08
        t.ball(0.13, bc, loc=(bx, 0.95, 3.98), scale=(1, 0.9, 1), u=8, v=5)
        for sz in (-1, 1):
            t.ball(1.0, bc, loc=(bx + sx * 0.17, 0.95, 3.98 + sz * 0.15), scale=(0.2, 0.12, 0.17), rot=(0, sx * sz * 30, 0), u=8, v=5)
    ch = t.obj(c)
    meta = dict(cls={"Chair_Candy": "medium"}, cap=3000, sym="X", pivot="Bottom centre (floor).", view=(-0.75, -1.0, 0.45),
        notes="v5 (sheet c2): cookie + pink icing seat (top 2.13), five drips, sprinkles on the back half and rim, candy-cane legs on pastel gumdrop "
              "feet, swirl lollipop backrest (top 5.08) with mint and yellow bows. Fit deviation: round seat centred y -0.08, "
              "icing r 1.22 (blueprint 1.3 at -0.25) so the front stops at y -1.3; seat flat r 1.06 covers r 0.9 around (0, -0.25).")
    return _fit_meta([ch], meta, round_seat=0.85)


def chair_lava(c):
    """c5 sheet: faceted plum-basalt throne. Plinth, seat slab with a glowing seam, low boulder armrests, tapered volcano
    back with a crater ring and glowing pool, one lava drip, zig-zag cracks cut into the rock, pebbles."""
    t = B("Chair_Lava", w=0.08, seg=1); g = B("Glow", w=0.02, seg=1)
    R1, RT, RD, PEB, LAVA, HOT = "#3E3150", "#5E4D73", "#2B2633", "#2B2633", "#FF9A1F", "#FFD23F"   # sheet c5 plum (blueprint hexes read grey-black)
    rock(t, [(0, 0.0, 0.0, 1.4, 1.2), (0, 0.0, 0.4, 1.42, 1.22), (0, 0.0, 0.72, 1.32, 1.12)], R1, top=RT, jit=0.03, seed=1, w=0.1, cut=0.75)          # plinth y -1.2..1.2
    rock(t, [(0, -0.23, 0.6, 1.16, 1.0), (0, -0.23, 1.5, 1.22, 1.03), (0, -0.23, 2.13, 1.2, 1.03)], R1, top=RT, jit=0.025, seed=2, flat_top=True, w=0.1, cut=0.85)   # seat block
    for sx in (-1, 1):
        rock(t, [(sx * 1.12, -0.02, 0.62, 0.34, 0.86), (sx * 1.2, -0.02, 1.5, 0.29, 0.9), (sx * 1.25, -0.02, 2.1, 0.21, 0.84),
                 (sx * 1.29, -0.02, 2.65, 0.16, 0.7)], R1, top=RT, jit=0.015, seed=3 + sx, w=0.1, cut=0.55)                                                     # boulder armrests, top 2.65
    rock(t, [(0, 1.05, 0.65, 1.28, 0.44), (0, 1.05, 2.13, 1.25, 0.42), (0, 1.06, 2.9, 1.12, 0.4), (0, 1.07, 3.7, 0.95, 0.36),
             (0, 1.08, 4.4, 0.78, 0.33), (0, 1.08, 4.98, 0.64, 0.3)], R1, top=RT, jit=0.06, seed=7, w=0.1, cut=0.55)
    for sx in (-1, 1):                                                                              # shoulder boulders at the peak base
        rock(t, [(sx * 0.98, 1.1, 2.0, 0.36, 0.34), (sx * 1.0, 1.1, 2.7, 0.33, 0.32), (sx * 0.9, 1.12, 3.35, 0.2, 0.22)],
             R1, top=RT, jit=0.04, seed=30 + sx, w=0.08, cut=0.5)                                                              # volcano peak, front ~0.63
    rnd = random.Random(11)
    for k in range(7):                                                                              # crater ring, top ~5.4
        a = 2 * math.pi * k / 7 + 0.2
        cx, cy = 0.56 * math.cos(a), 1.08 + 0.27 * math.sin(a)
        h = rnd.uniform(0.3, 0.4)
        rock(t, [(cx, cy, 4.85, 0.21, 0.15), (cx, cy, 5.0 + h, 0.15, 0.11)], RT, jit=0.02, seed=20 + k, w=0.05, cut=0.5)
    for (x, y, r) in ((-1.32, 0.95, 0.17), (1.3, -0.95, 0.15), (1.27, 0.72, 0.2), (-1.28, -1.05, 0.14)):
        b = bmesh.ops.create_icosphere(t.bm, subdivisions=1, radius=r)["verts"]
        bmesh.ops.transform(t.bm, matrix=M((x, y, r * 0.62), (0, 0, rnd.uniform(0, 90)), (1, 1, 0.6)), verts=b)
        for f in {f for q in b for f in q.link_faces}: f[t.cid] = t._ix(PEB)
    # glow
    g.box((2.41, 2.08, 0.08), LAVA, loc=(0, -0.23, 2.03), w=0.02, seg=1)                              # seat seam, 0.06-0.14 below the top
    g.cyl(0.5, 0.5, 0.2, HOT, loc=(0, 1.08, 4.95), sy=0.52, seg=16, w=0.03, bseg=1)                 # crater pool, top 5.18 (rim ~5.35)
    fy = lambda z: 1.05 - 0.42 + (z - 2.13) / (4.98 - 2.13) * (0.42 - 0.3) + 0.0
    for z, r, dy in ((5.12, 0.19, -0.02), (4.8, 0.2, 0.0), (4.45, 0.18, 0.0), (4.12, 0.15, 0.0)):    # thick drip from the pool lip down the front
        g.ball(r, LAVA, loc=(0.06, fy(z) - 0.02 + dy, z), scale=(1, 0.6, 1.35), u=10, v=7)
    def crack(pts, y, sink=0.04, wdt=0.13):
        for (x0, z0), (x1, z1) in zip(pts, pts[1:]):
            L = math.hypot(x1 - x0, z1 - z0); ang = math.degrees(math.atan2(x1 - x0, z1 - z0))
            g.box((wdt, 0.1, L + wdt * 0.8), LAVA, loc=((x0 + x1) / 2, y((z0 + z1) / 2), (z0 + z1) / 2), rot=(0, ang, 0), w=0)   # 0.05 proud
    crack([(-0.3, 2.65), (0.15, 3.05), (-0.18, 3.35), (0.2, 3.85)], lambda z: fy(z) - 0.02, wdt=0.17)           # peak front crack
    for sx in (-1, 1):                                                                              # armrest outer cracks (along y)
        zz = [(-0.55, 1.3), (-0.15, 1.75), (0.15, 1.45), (0.55, 1.95)]
        for (y0, z0), (y1, z1) in zip(zz, zz[1:]):
            L = math.hypot(y1 - y0, z1 - z0); ang = math.degrees(math.atan2(y1 - y0, z1 - z0))
            xo = sx * 1.42                                                                            # outer face ~1.49
            g.box((0.1, 0.13, L + 0.1), LAVA, loc=(xo, (y0 + y1) / 2, (z0 + z1) / 2), rot=(-ang, 0, 0), w=0)
    ch = t.obj(c, smooth=False); gl = g.obj(c)
    meta = dict(cls={"Chair_Lava": "medium", "Glow": "small"}, cap=3000, sym=None, pivot="Bottom centre (floor), both parts.",
        view=(-0.75, -1.0, 0.45),
        notes="v5 (sheet c5): faceted plum basalt, flat seat (top 2.13), boulder armrests (top 2.65), tapered volcano back with "
              "a crater ring (top ~5.4). Glow = seat seam, crater pool, drip and zig-zag cracks (Neon). Silhouette symmetric, "
              "jitter/pebbles/cracks are not (A15 skipped). Fit deviation: plinth 2.9 x 2.4 and seat block 2.06 deep so "
              "nothing passes y -1.3; armrests 0.38 wide at the top for the 2.2 gap inside x +-1.5.")
    return _fit_meta([ch, gl], meta)


def chair_cloud(c):
    """c6 sheet: one continuous puffy cloud armchair (seat puff, arm puffs, three-puff back) on a curling wisp over a small
    base cloud, white with sky-blue shading. Glow = golden half-sun with five rounded rays on the backrest."""
    t = B("Chair_Cloud", w=0); g = B("Glow", w=0)
    W, SH, DP, WISP, SUN, CORE = "#FFFFFF", "#C4E8FF", "#8FD3FF", "#E6F4FF", "#FFC93C", "#FFE59A"   # soft blue under, sky-blue folds
    # base cloud z 0-0.75 within r 1.25
    puff(t, 0.62, W, (0, 0.05, 0.36), scale=(1.15, 1.1, 0.58), under=SH, deep=DP, u=12, v=8)
    for (x, y, r) in ((-0.62, -0.3, 0.42), (0.62, -0.3, 0.42), (-0.58, 0.45, 0.44), (0.58, 0.45, 0.44)):
        puff(t, r, W, (x, y, r * 0.62), scale=(1, 1, 0.62), under=SH, deep=DP, u=8, v=5)
    # wisp: S-curve in Y only (keeps the mirror), each ball overlapping the next by >= 0.15
    for (y, z, r) in ((0.02, 0.78, 0.3), (0.14, 1.0, 0.23), (0.06, 1.2, 0.2), (-0.06, 1.38, 0.25)):
        t.ball(r, WISP, loc=(0, y, z), scale=(1, 1, 0.9), u=6, v=4)
    # seat puff: round superellipsoid clamped flat at 2.13 (front -1.28)
    pillow(t, (2.36, 2.12, 1.0), W, loc=(0, -0.235, 1.86), p=0.45, u=16, v=10, under=SH, under_k=0.2, clamp_top=2.13)
    for deg in (-140, -40, 40, 140, 180):                                                           # rim puffs, scalloped outline
        a = math.radians(-90 + deg)
        x, y = 0.98 * math.cos(a), -0.15 + 0.92 * math.sin(a)
        puff(t, 0.34, W, (x, y, 1.55), scale=(1, 1, 0.85), under=SH, deep=DP, u=8, v=5)
    puff(t, 0.34, W, (0, -1.0, 1.55), scale=(1, 0.85, 0.85), under=SH, deep=DP, u=8, v=5)
    for sx in (-1, 1):
        puff(t, 0.5, W, (sx * 1.05, 0.2, 1.75), scale=(0.9, 1.5, 0.8), under=SH, deep=DP, u=10, v=6)   # big arm base, x 0.6..1.5, top 2.15
        puff(t, 0.3, W, (sx * 1.295, -0.05, 2.3), scale=(0.65, 2.3, 1.17), under=SH, u=10, v=7)    # arm puff, top 2.65, x 1.1..1.49
        puff(t, 0.32, W, (sx * 1.295, -0.6, 2.32), scale=(0.61, 0.95, 0.95), under=SH, u=8, v=5)   # arm front curl, front -0.9
        puff(t, 0.5, W, (sx * 0.95, 1.0, 2.55), scale=(0.95, 0.9, 1.0), under=SH, deep=DP, u=8, v=5)   # back corner puffs joining arms
    puff(t, 0.85, W, (0, 1.05, 3.0), scale=(1.25, 0.53, 1.0), under=SH, deep=DP, u=14, v=8)         # wide back puff, front 0.6
    for sx in (-1, 1):
        puff(t, 0.6, W, (sx * 0.58, 1.06, 3.85), scale=(1, 0.7, 1), under=SH, u=12, v=8)            # back shoulder puffs
    puff(t, 0.6, W, (0, 1.06, 4.2), scale=(1.05, 0.7, 0.9), under=SH, u=10, v=6)                    # back crown puff, top 4.74
    # sun: half disc + five rounded rays on the crown puff, facing -Y
    g.cyl(0.42, 0.42, 0.24, SUN, loc=(0, 1.12, 4.62), rot=(90, 0, 0), seg=16, w=0.05, bseg=1)
    g.ball(0.27, CORE, loc=(0, 0.95, 4.68), scale=(1, 0.35, 1), u=8, v=4)                           # hot core, 0.03 proud
    for k in range(5):
        a = math.radians(18 + 36 * k)
        d = Vector((math.cos(a), 0, math.sin(a)))
        p = Vector((0, 1.0, 4.62)) + d * 0.6
        g.ball(1.0, SUN, loc=tuple(p), scale=(0.11, 0.1, 0.2), rot=(0, 90 - math.degrees(a), 0), u=8, v=4)   # tip 5.42
    ch = t.obj(c); gl = g.obj(c)
    meta = dict(cls={"Chair_Cloud": "medium", "Glow": "small"}, cap=3000, sym="X", pivot="Bottom centre (floor), both parts.",
        view=(-0.75, -1.0, 0.45),
        notes="v5 (sheet c6): one cloud body of overlapping puffs (overlap >= 0.15): flat-topped seat puff (top 2.13) with "
              "scalloped rim puffs, arm puffs (top 2.65), three-puff back, wisp down to a base cloud. Glow = half-sun with "
              "five rays (Neon). The rainbow and sparkles stay VFX (rainbow Beam between ArmL and ArmR), not geometry. Fit "
              "deviation: seat puff 2.1 deep and base within r 1.25 so the front stops at y -1.3; arm puffs only 0.44 wide "
              "at the top for the 2.2 gap.")
    return _fit_meta([ch, gl], meta)


def _mini_palm(t, x, y, s, rnd):
    z = 0.0; px = x
    lean = rnd.choice((-1, 1))
    for i in range(5):
        h = 0.9 * s
        t.cyl(0.42 * s - i * 0.04 * s, 0.46 * s - i * 0.04 * s, h + 0.08 * s, "#9C6B3E" if i % 2 else "#B98250",
              loc=(px, y, z), rot=(0, lean * (8 + 4 * i), 0), seg=8, w=0.03 * s, bseg=1)
        px += lean * (0.12 + 0.07 * i) * s; z += h
    top = Vector((px, y, z))
    for k in range(6):
        a = math.radians(k * 60 + rnd.uniform(-12, 12))
        d = Vector((math.cos(a), math.sin(a), 0)); side = Vector((-d.y, d.x, 0)); L = 2.6 * s; st = []
        for i in range(5):
            u = i / 4
            p = top + d * (L * u) + Vector((0, 0, (0.6 * u - 1.6 * u * u + 0.15) * s))
            hw = max(0.06, 0.75 * s * math.sin(math.pi * min(u * 0.9 + 0.08, 1.0)))
            st.append((p, side, Vector((0, 0, 1)), hw, 0.07 * s))
        t.loft(st, LEAF2 if k % 2 else LEAF)
    for k in range(3):
        a = math.radians(30 + k * 120)
        t.ball(0.22 * s, "#6B4425", loc=top + Vector((0.3 * s * math.cos(a), 0.3 * s * math.sin(a), -0.2 * s)), u=6, v=4)


def _round_tree(t, x, y, s, rnd):
    h = 3.0 * s * rnd.uniform(0.9, 1.15)
    t.box((0.7 * s, 0.7 * s, h), "#8A5A2E", loc=(x, y, h / 2), w=0.08 * s, seg=1)
    t.ball(1.9 * s, LEAF, loc=(x, y, h + 1.2 * s), scale=(1, 1, 0.9), u=10, v=6)
    t.ball(1.1 * s, LEAF2, loc=(x + 0.8 * s, y - 0.6 * s, h + 1.9 * s), u=8, v=5)


def p_island(c, name, W, D, seed, kind="S"):
    """w5 blocky sky island: grass slab with a darker rim lip, dirt band, rock tiers that step in to a point,
    hanging vines and floating pebbles. Top details by size: S palm + rock, M two round trees + flower patch,
    L palm + round tree + rocks + grass tuft. Origin = centre of the grass top (z 0)."""
    rnd = random.Random(seed)
    snap = lambda v: round(v * 2) / 2
    s = W / 32.0
    GR, RIM, DIRT, DIRT2 = P7["grass"], P7["rim"], P7["dirt"], "#8E6236"
    STONE = [P7["rockA"], P7["rockB"], "#A19DA6"]
    t = B(name, w=0.35, seg=1)
    rects = [(0.0, 0.0, snap(W * 0.62), snap(D * 0.62))]
    for k in range(6):
        a = math.radians(60 * k + rnd.uniform(-20, 20))
        w, d = snap(W * rnd.uniform(0.34, 0.5)), snap(D * rnd.uniform(0.34, 0.5))
        rects.append((snap(math.cos(a) * (W - w) / 2), snap(math.sin(a) * (D - d) / 2), w, d))
    lip = 0.6 * s
    for i, (cx, cy, w, d) in enumerate(rects):
        t.box((w + 0.4 * s, d + 0.4 * s, 1.0 * s), GR, loc=(cx, cy, -0.5 * s), w=0.25 * s)          # grass slab
        t.box((w + 2 * lip, d + 2 * lip, 0.7 * s), RIM, loc=(cx, cy, -1.15 * s), w=0.2 * s)          # darker rim lip
        t.box((w, d, 3.2 * s), DIRT if i % 2 == 0 else DIRT2, loc=(cx, cy, -1.5 * s - 1.6 * s), w=0)      # dirt band
        if i:                                                                                         # vines off the lobe's outer side
            n = Vector((cx, cy, 0)).normalized()
            for k in range(rnd.randint(1, 2)):
                along = Vector((-n.y, n.x, 0)) * rnd.uniform(-0.3, 0.3) * max(w, d)
                base = Vector((cx, cy, 0)) + Vector((n.x * (w / 2 + lip * 0.6), n.y * (d / 2 + lip * 0.6), 0)) + along
                L = rnd.randint(2, 4)
                for j in range(L):
                    t.box((0.45 * s, 0.45 * s, 0.8 * s), LEAF if j % 2 else LEAF2, loc=base + Vector((0, 0, -1.6 * s - j * 0.75 * s)), w=0)
    z = -4.7 * s
    for f, h in ((0.86, 5.5), (0.66, 5.0), (0.46, 4.5), (0.26, 4.0)):
        for cx, cy, w, d in rects:
            hh = snap(h * s * rnd.uniform(0.8, 1.35))
            jx, jy = snap(rnd.uniform(-0.06, 0.06) * W), snap(rnd.uniform(-0.06, 0.06) * D)
            t.box((max(snap(w * f), 1.5), max(snap(d * f), 1.5), hh), rnd.choice(STONE), loc=(cx * f + jx, cy * f + jy, z + 0.3 - hh / 2))
            if rnd.random() < 0.5:
                bw, bd, bh = snap(w * f * 0.4) + 0.5, snap(d * f * 0.4) + 0.5, snap(hh * 0.55) + 0.5
                t.box((bw, bd, bh), rnd.choice(STONE), loc=(cx * f + jx + snap(rnd.uniform(-0.3, 0.3) * w * f),
                      cy * f + jy + snap(rnd.uniform(-0.3, 0.3) * d * f), z + 0.3 - hh * rnd.uniform(0.3, 0.7)), w=0)
        z -= h * s * 0.8
    t.box((snap(2.5 * s) + 0.5, snap(2.5 * s) + 0.5, snap(4 * s)), STONE[1], loc=(0, 0, z + 0.3 - 2 * s), w=0)
    for k in range(2 if kind == "S" else 3):                                                         # floating pebbles
        a = rnd.uniform(0, 2 * math.pi); r = rnd.uniform(0.25, 0.4) * W
        t.box((0.9 * s, 0.9 * s, 0.9 * s), rnd.choice(STONE), loc=(r * math.cos(a), r * math.sin(a), z - rnd.uniform(1, 4) * s), rot=(0, 0, rnd.uniform(0, 90)), w=0)

    ds = s * 1.25
    used = []
    def spot(rad, r=0.33):
        for _ in range(200):
            cx, cy, w, d = rnd.choice(rects)
            x, y = cx + rnd.uniform(-r, r) * w, cy + rnd.uniform(-r, r) * d
            if all((x - u) ** 2 + (y - v) ** 2 > (rad + ur) ** 2 for u, v, ur in used):
                used.append((x, y, rad)); return x, y
        return 0.0, 0.0
    def rock(sz):
        x, y = spot(1.2 * sz)
        t.box((1.6 * sz, 1.2 * sz, 1.1 * sz), "#B9BEC9", loc=(x, y, 0.35 * sz), rot=(0, 0, rnd.uniform(0, 90)), w=0.3 * sz)
    if kind in ("S", "L"):
        x, y = spot(3.0 * ds, 0.2); _mini_palm(t, x, y, ds * (1.25 if kind == "L" else 1.0), rnd)
    for _ in range(2 if kind == "M" else (1 if kind == "L" else 0)):
        x, y = spot(2.6 * ds, 0.25); _round_tree(t, x, y, ds, rnd)
    for _ in range({"S": 1, "M": 0, "L": 2}[kind]):
        rock(ds)
    if kind == "M":                                                                                   # flower patch
        x0, y0 = spot(1.8 * ds)
        for k in range(7):
            x, y = x0 + rnd.uniform(-1.2, 1.2) * ds, y0 + rnd.uniform(-1.2, 1.2) * ds
            t.box((0.18 * ds, 0.18 * ds, 0.55 * ds), LEAF, loc=(x, y, 0.27 * ds), w=0, seg=0)
            t.box((0.45 * ds, 0.45 * ds, 0.3 * ds), rnd.choice(["#FF7BB0", "#F0388F", "#FFD23A"]), loc=(x, y, 0.62 * ds), rot=(0, 0, 45), w=0.08 * ds)
    if kind == "L":                                                                                   # grass tuft
        x0, y0 = spot(1.0 * ds)
        for k in range(4):
            a = k * 90 + 20
            t.box((0.25 * ds, 0.25 * ds, 1.1 * ds), LEAF2, loc=(x0, y0, 0.45 * ds), rot=(rnd.uniform(-20, 20), rnd.uniform(-20, 20), a), taper=0.2, w=0, seg=0)
    for k in range(3):                                                                                # bushes
        x, y = spot(1.1 * ds)
        t.box((1.6 * ds, 1.4 * ds, 1.0 * ds), LEAF if k % 2 else LEAF2, loc=(x, y, 0.45 * ds), rot=(0, 0, rnd.uniform(0, 90)), w=0.25 * ds)
    ob = t.obj(c, smooth=False)
    return [ob], dict(cls={name: "medium"}, cap=4000, sym=None,
        pivot="Centre of the grass top (file origin at z 0); everything hangs below except the top details.",
        notes=f"v4 (sheet w5) blocky floating island, {W} x {D} studs plus a {lip:.1f}-stud rim lip. Kind {kind}. "
              "Decoration: CanCollide off, Anchored.")


def _bands(rects, pad=0.0):
    """Union of axis-aligned rects (x0, x1, y0, y1) as horizontal bands (y0, y1, xl, xr). Padding each rect first
    is an exact square offset of the union. Assumes the union is orthogonally convex (one x-run per band)."""
    R = [(a - pad, b + pad, c - pad, d + pad) for a, b, c, d in rects]
    ys = sorted({v for r in R for v in r[2:]})
    out = []
    for a, b in zip(ys, ys[1:]):
        m = (a + b) / 2; cov = [r for r in R if r[2] < m < r[3]]
        if not cov: continue
        xl, xr = min(r[0] for r in cov), max(r[1] for r in cov)
        assert all(r[0] <= xr and r[1] >= xl for r in cov), "union not orthogonally convex"
        if out and out[-1][1] == a and out[-1][2:] == (xl, xr): out[-1] = (out[-1][0], b, xl, xr)
        else: out.append((a, b, xl, xr))
    return out


def _outline(bands):
    """CCW outline (seen from +Z) of a band stack: up the right side, back down the left side."""
    pts = [p for y0, y1, xl, xr in bands for p in ((xr, y0), (xr, y1))]
    pts += [p for y0, y1, xl, xr in reversed(bands) for p in ((xl, y1), (xl, y0))]
    out = []
    for p in pts:
        if out and out[-1] == p: continue
        out.append(p)
    if out[0] == out[-1]: out.pop()
    keep = []                                                   # drop collinear points
    for i, p in enumerate(out):
        a, b = out[i - 1], out[(i + 1) % len(out)]
        if not ((a[0] == p[0] == b[0]) or (a[1] == p[1] == b[1])): keep.append(p)
    return keep


def p_main_island(c):
    """Sheet w10 variant A: the main lobby island. A notched square slab (stepped corners, a few outward bumps), all
    one flat grass top at z 0, darker grass drips over a brown dirt band, raised light-green edge blocks outside the
    fence ring, then chunky grey rock tiers stepping in to a blunt point about 38 below, vines and floating cubes.
    Origin = centre of the grass top. Gameplay needs the r 80 fence circle flat: everything inside r 84 is the plain top."""
    rnd = random.Random(1010)
    GR, RIM, DRIP, DIRT, DIRT2, PATCH, BLOCK = P7["grass"], P7["rim"], "#3CB83F", P7["dirt"], "#8E6236", "#5FD858", "#7CE05A"
    STONE = [P7["rockA"], P7["rockB"], "#A19DA6"]
    t = B("MainIsland", w=0.5, seg=1)
    H = 92.0
    rects = [(-H, H, -84, 84), (-84, 84, -H, H), (-88, 88, -88, 88),               # stepped corners
             (H - 1, 96, 20, 44), (-96, -H + 1, -50, -26), (-40, -12, H - 1, 96), (10, 38, -96, -H + 1)]   # outward bumps
    def prism(pts, z0, z1, col, w=None):
        def fn():
            lo = [t.bm.verts.new((x, y, z0)) for x, y in pts]; hi = [t.bm.verts.new((x, y, z1)) for x, y in pts]
            n = len(pts)
            for i in range(n):
                j = (i + 1) % n; t.bm.faces.new((lo[i], lo[j], hi[j], hi[i]))
            t.bm.faces.new(hi); t.bm.faces.new(lo[::-1])
        return t._run(col, fn, w)
    core = _outline(_bands(rects))
    grass = _outline(_bands(rects, 0.6))
    prism(grass, -2.0, 0.0, GR, w=0.45)                                                     # grass slab with a 0.6 lip
    prism(core, -8.0, -1.6, DIRT, w=0.6)                                                    # dirt band (top hidden in the grass)
    # dirt seams: slightly proud darker bricks on the dirt sides
    def along(pts, step, margin, fn):
        n = len(pts)
        for i in range(n):
            p, q = Vector((*pts[i], 0)), Vector((*pts[(i + 1) % n], 0))
            L = (q - p).length
            if L < 2 * margin + 2: continue
            d = (q - p) / L; nrm = Vector((d.y, -d.x, 0)); s = margin + rnd.uniform(0, step / 2)
            while s < L - margin:
                fn(p + d * s, d, nrm); s += step * rnd.uniform(0.7, 1.3)
    ang = lambda d: math.degrees(math.atan2(d.y, d.x))
    def brick(o, d, nrm):
        if rnd.random() < 0.55:
            w, h = rnd.uniform(5, 10), rnd.uniform(1.6, 2.6)
            t.box((w, 0.9, h), DIRT2, loc=o + nrm * 0.2 + Vector((0, 0, rnd.choice((-4.0, -6.2)))), rot=(0, 0, ang(d)), w=0.2)
    along(core, 11, 4, brick)
    def drip(o, d, nrm):
        if rnd.random() < 0.7:
            w, h = rnd.uniform(5, 12), rnd.uniform(1.5, 3.8)
            t.box((w, 1.4, h + 0.8), DRIP, loc=o + nrm * 0.35 + Vector((0, 0, -1.2 - (h + 0.8) / 2)), rot=(0, 0, ang(d)), w=0.4)
    along(grass, 15, 5, drip)
    def vine(o, d, nrm):
        if rnd.random() < 0.4:
            for j in range(rnd.randint(4, 7)):
                zz = -3.6 - j * 2.4
                t.box((2.0, 1.6, 2.6), LEAF if j % 2 else LEAF2, loc=o + nrm * 0.6 + Vector((0, 0, zz)), rot=(0, 0, ang(d) + (j % 2) * 15), w=0.25)
                sd = 1 if j % 2 else -1
                t.box((2.4, 1.0, 1.3), LEAF2 if j % 2 else LEAF, loc=o + nrm * 0.9 + d * 1.9 * sd + Vector((0, 0, zz + 0.4)), rot=(0, 0, ang(d) + 30 * sd), w=0.2)
    along(core, 22, 8, vine)
    # raised light-green edge blocks, all outside r 84 (fence ring r 80 and its props stay on the flat top)
    blocks = [(81, 81, 16, 16), (-81, 81, 16, 16), (81, -81, 16, 16), (-81, -81, 16, 16),
              (87.6, -32, 9, 22), (-87.6, 30, 9, 22), (52, 87.6, 22, 9), (-56, -87.6, 22, 9)]
    for x, y, w, d in blocks:
        t.box((w, d, 2.6), BLOCK, loc=(x, y, 0.6), w=0.6)                                  # z -0.7 .. 1.9
    # lighter grass patches, 0.08-0.12 above the top, never overlapping
    used = []
    for k in range(9):
        for _ in range(100):
            w, d = rnd.choice((10, 12, 16)), rnd.choice((8, 10, 12))
            x, y = rnd.uniform(-72, 72), rnd.uniform(-72, 72)
            if all(abs(x - u) > (w + uw) / 2 + 2 or abs(y - v) > (d + ud) / 2 + 2 for u, v, uw, ud in used):
                used.append((x, y, w, d)); break
        else: continue
        th = 0.08 + 0.005 * k
        t.box((w, d, th + 0.05), PATCH, loc=(x, y, th - (th + 0.05) / 2), w=0)
    # rock tiers (own part, keeps each mesh under 10k tris): offset chunks that step in, random heights so no two tops are coplanar
    top = t
    t = B("MainIslandRock", w=0.5, seg=1)
    z = -7.4
    for frac, h, n in ((0.9, 10.0, 4), (0.7, 9.0, 3), (0.5, 8.0, 3), (0.3, 7.0, 2)):
        cs = 2 * H * frac / n
        for i in range(n):
            for j in range(n):
                cx, cy = (i - (n - 1) / 2) * cs + rnd.uniform(-1.5, 1.5), (j - (n - 1) / 2) * cs + rnd.uniform(-1.5, 1.5)
                hh = h * rnd.uniform(0.8, 1.3)
                t.box((cs + rnd.uniform(0.5, 3), cs + rnd.uniform(0.5, 3), hh), rnd.choice(STONE), loc=(cx, cy, z - hh / 2), w=0.8)
        for k in range(n * 2):                                                              # bricks proud of the tier sides
            side = rnd.randrange(4); a = rnd.uniform(-0.8, 0.8) * H * frac
            e = H * frac + rnd.uniform(-0.5, 1.5)
            x, y = [(e, a), (-e, a), (a, e), (a, -e)][side]
            bw, bh = rnd.uniform(8, 18), h * rnd.uniform(0.4, 0.7)
            t.box((bw, 4.0, bh) if side > 1 else (4.0, bw, bh), rnd.choice(STONE), loc=(x, y, z - rnd.uniform(0.3, 0.7) * h), w=0.5)
        z -= h * 0.92
    t.box((14.5, 13.5, 5.5), STONE[1], loc=(0.8, -0.6, z - 2.2), w=0.8)                     # blunt point
    for k in range(5):                                                                     # floating cubes
        a = math.radians(72 * k + rnd.uniform(-20, 20)); r = rnd.uniform(55, 95); s = rnd.uniform(5, 8)
        t.box((s, s, s), rnd.choice(STONE), loc=(r * math.cos(a), r * math.sin(a), -rnd.uniform(30, 50)), rot=(rnd.uniform(-15, 15), 0, rnd.uniform(0, 90)), w=0.4)
    ob = top.obj(c, smooth=False); rock = t.obj(c, smooth=False)
    walk = [(round(xl, 2), round(xr, 2), round(y0, 2), round(y1, 2)) for y0, y1, xl, xr in _bands(rects)]
    return [ob, rock], dict(cls={"MainIsland": "building", "MainIslandRock": "building"}, cap=20000, sym=None, walk=walk, blocks=blocks, view=(0.8, -1.0, 0.15),
        pivot="Centre of the grass top (file origin at z 0); everything hangs below except the raised edge blocks (top 1.9) and patches (top 0.12).",
        notes="v1 (sheet w10 variant A) main lobby island, 184 x 184 notched square (bumps to 96), grass top z 0, rock to about -44 (part MainIslandRock), "
              "floating cubes to -50. Decoration mesh: CanCollide off; walkable top = invisible box colliders per band "
              f"(Blender x0, x1, y0, y1, top z 0): {walk}; raised edge blocks (x, y, w, d, top 1.9) {blocks}.")


def p_hedge(c):
    t = B("Hedge", w=0.3, seg=2)
    t.box((8.0, 1.6, 1.6), LEAF, loc=(0, 0, 0.8))
    for x in (-3.0, -1.0, 1.0, 3.0):
        t.box((1.9, 1.45, 0.5), LEAF2, loc=(x, 0, 1.75), w=0.2, seg=2)
    ob = t.obj(c)
    return [ob], dict(cls={"Hedge": "small"}, cap=1500, sym="X", pivot="Bottom centre (floor).",
        notes="Low hedge segment, 8 long (X) x 1.6 x 2.0 tall. Tile along X every 8 studs.")


def p_planter(c):
    t = B("Planter", w=0.12, seg=1); rnd = random.Random(4)
    t.box((3.2, 3.2, 1.2), "#C9C2B5", loc=(0, 0, 0.6))
    t.box((3.5, 3.5, 0.25), "#B3AB9C", loc=(0, 0, 1.25))
    t.box((2.7, 2.7, 1.3), LEAF, loc=(0, 0, 1.95), w=0.35, seg=2)
    for x, y in ((-0.6, -0.5), (0.6, 0.4), (0.0, 0.0)):
        t.box((1.2, 1.2, 0.5), LEAF2, loc=(x, y, 2.7), rot=(0, 0, 30), w=0.18, seg=2)
    for k in range(7):
        a = rnd.uniform(0, 2 * math.pi); r = rnd.uniform(0.4, 1.2)
        t.box((0.4, 0.4, 0.3), rnd.choice(["#FF7BB0", P7["berry"], "#FFFFFF"]), loc=(r * math.cos(a), r * math.sin(a), 2.75 + rnd.uniform(0, 0.2)), rot=(0, 0, 45), w=0.06, seg=1)
    ob = t.obj(c)
    return [ob], dict(cls={"Planter": "small"}, cap=1500, sym=None, pivot="Bottom centre (floor).",
        notes="Stone flower planter 3.5 x 3.5, 3.0 tall, bush and pink flowers.")


def p_banner(c):
    t = B("Banner", w=0.06, seg=1)
    WD, GOLD, GRAPE = P7["woodDark"], P7["gold"], P7["grape"]
    t.box((1.0, 1.0, 0.5), "#B9B5BF", loc=(0, 0, 0.25), w=0.1, seg=1)                                # stone foot
    t.cyl(0.14, 0.14, 7.3, WD, loc=(0, 0, 0.5), seg=8, w=0)                                          # pole
    t.ball(0.25, GOLD, loc=(0, 0, 7.95), u=8, v=6)
    t.box((2.6, 0.2, 0.2), WD, loc=(0, 0, 7.4))                                                      # crossbar
    t.box((2.2, 0.12, 3.6), GRAPE, loc=(0, -0.2, 5.5), w=0.04, seg=1)                                # cloth
    for z in (7.25, 3.75):
        t.box((2.3, 0.18, 0.2), GOLD, loc=(0, -0.2, z), w=0.04, seg=1)                               # gold trims
    t.box((1.0, 0.1, 0.4), GOLD, loc=(0, -0.29, 5.2), w=0.03, seg=1)                                 # crown emblem
    for x, h in ((-0.4, 0.45), (0.0, 0.6), (0.4, 0.45)):
        t.box((0.26, 0.1, h), GOLD, loc=(x, -0.29, 5.4 + h / 2), taper=0.2, w=0.0, seg=0)
    ob = t.obj(c)
    return [ob], dict(cls={"Banner": "small"}, cap=1500, sym="X", pivot="Bottom centre (floor).",
        notes="Purple banner on a pole, gold crown emblem, faces -Y. 2.6 wide, 8.2 tall.")


def p_arch(c):
    t = B("ShowcaseArch", w=0.12, seg=2)
    GRAPE, GOLD, STONE = P7["grape"], P7["gold"], "#B9B5BF"
    for x in (-7.0, 7.0):
        t.box((2.2, 2.2, 0.8), STONE, loc=(x, 0, 0.4))
        t.box((1.6, 1.6, 7.0), GRAPE, loc=(x, 0, 4.3))
        t.box((2.0, 2.0, 0.45), GOLD, loc=(x, 0, 7.95))
    st = []
    for k in range(15):                                                                             # flat arch band
        a = math.pi * k / 14
        p = Vector((-7.0 * math.cos(a), 0, 8.1 + 2.4 * math.sin(a)))
        tng = Vector((7.0 * math.sin(a), 0, 2.4 * math.cos(a))).normalized()
        nrm = Vector((-tng.z, 0, tng.x))
        st.append((p, Vector((0, 1, 0)), nrm, 0.7, 0.55))
    t.loft(st, GRAPE)
    t.cyl(1.3, 1.3, 0.3, GOLD, loc=(0, -0.55, 10.2), rot=(90, 0, 0), seg=20, w=0.06, bseg=1)       # medallion
    t.box((1.1, 0.12, 0.4), GRAPE, loc=(0, -0.72, 9.95), w=0.03, seg=1)                             # crown on it
    for x, h in ((-0.42, 0.45), (0.0, 0.62), (0.42, 0.45)):
        t.box((0.28, 0.12, h), GRAPE, loc=(x, -0.72, 10.15 + h / 2), taper=0.2, w=0, seg=0)
    ob = t.obj(c)
    return [ob], dict(cls={"ShowcaseArch": "medium"}, cap=2500, sym="X", pivot="Bottom centre (floor).",
        notes="Showcase arch: pillars at X +-7 (14 apart), clear span 12.4, about 11.5 tall, gold crown medallion faces -Y.")


def p_statue(c):
    """Landmark: giant juice glass with a bendy striped straw on a round plinth with orange splash petals.
    Parts: JuiceStatue (plinth, petals, straw), StatueGlass (clear shell), StatueJuice (juice)."""
    S = 1.35
    b = B("JuiceStatue", w=0.12, seg=1); rnd = random.Random(9)
    b.lathe([(0, 0), (4.6 * S, 0), (4.6 * S, 0.7 * S), (3.9 * S, 0.7 * S), (3.9 * S, 1.3 * S), (0, 1.3 * S)], "#9A96A0", steps=24)
    b.cyl(4.0 * S, 4.0 * S, 0.12 * S, "#B9B5BF", loc=(0, 0, 1.25 * S), seg=24, w=0)
    for k in range(10):                                                                             # splash petals
        a = 360 * k / 10 + rnd.uniform(-8, 8)
        d = Vector((math.cos(math.radians(a)), math.sin(math.radians(a)), 0))
        b.box((1.4 * S, 0.9 * S, 0.5 * S), P7["orange"] if k % 2 else "#FFB020",
              loc=d * 3.0 * S + Vector((0, 0, 1.45 * S)), rot=(0, -25, a), taper=0.5, w=0.1 * S)
    # bendy straw: straight up through the juice, then a bend out toward +X
    pts = [Vector((0.9 * S, 0.3 * S, 3.0 * S)), Vector((0.9 * S, 0.3 * S, 11.4 * S))]
    for k in range(1, 6):
        a = math.radians(18 * k)
        pts.append(Vector((0.9 * S + 1.2 * S * (1 - math.cos(a)), 0.3 * S, 11.4 * S + 1.2 * S * math.sin(a))))
    pts.append(pts[-1] + Vector((1.9 * S, 0, 0.75 * S)))
    for i in range(len(pts) - 1):
        p0, p1 = pts[i], pts[i + 1]
        seg = (p1 - p0); n = max(1, int(seg.length / (0.9 * S)))
        for j in range(n):
            a0 = p0 + seg * (j / n); L = seg.length / n
            q = Vector((0, 0, 1)).rotation_difference(seg.normalized())
            b.cyl(0.32 * S, 0.32 * S, L + 0.02, "#F2384A" if (i + j) % 2 == 0 else "#FFFFFF", loc=tuple(a0),
                  rot=tuple(math.degrees(v) for v in q.to_euler()), seg=10, w=0)
    base = b.obj(c)
    g = B("StatueGlass", light=False)
    g.lathe([(0, 1.3 * S), (2.5 * S, 1.3 * S), (2.75 * S, 1.45 * S), (3.25 * S, 10.6 * S), (3.3 * S, 10.8 * S),
             (3.05 * S, 10.8 * S), (3.0 * S, 10.6 * S), (2.45 * S, 2.3 * S), (0, 2.3 * S)], "#EAF6FF", steps=28)
    glass = g.obj(c)
    j = B("StatueJuice", w=0.1 * S, seg=1, light=False)
    j.lathe([(0, 2.3 * S), (2.42 * S, 2.3 * S), (2.82 * S, 8.4 * S), (0, 8.4 * S)], P7["orange"], steps=28)
    juice = j.obj(c)
    paint_top(juice, "#FFB347")
    return [glass, base, juice], dict(cls={"JuiceStatue": "medium", "StatueGlass": "small", "StatueJuice": "small"}, cap=4000,
        sym=None, xray=True, pivot="Bottom centre (floor), all parts.",
        notes="Landmark juice glass, about 17.5 tall, plinth 12.4 across. StatueGlass: SmoothPlastic, Transparency ~0.45. "
              "StatueJuice: SmoothPlastic, can glow lightly. Straw bends toward +X.")


def p_showroom(c):
    """Sheet w9: chair showroom. Curved cream-stone platform (top 1) with honey trim and two front steps, a low curved
    backdrop of pink and cream panels with a scalloped valance and a honey top rail, an arched blank header sign over the
    middle, and a honey post with a hanging lantern at each end. Pedestals, plates and colliders are Studio parts.
    Origin: front centre on the ground. The arc centre C is 6 studs in front of the origin (toward the plaza, -Y)."""
    t = B("ChairShowroom", w=0.06, seg=1); g = B("Glow", w=0.02, seg=1)
    CY, A = -6.0, 64.0
    STONE, STONE2, HONEY, HONEY_D = "#F2E3C6", "#F8EDD6", P7["honey"], "#B97B3C"
    PINK, PINK2, CREAM = "#F9B6CD", "#F28DB2", "#FFF0DA"
    def pt(r, deg, z=0.0):
        a = math.radians(deg); return Vector((r * math.sin(a), CY + r * math.cos(a), z))
    def ring(r1, r2, z1, z2, a1, a2, col, n=None):
        n = n or max(2, int(abs(a2 - a1) / 4) + 1)
        st = []
        for k in range(n):
            d = a1 + (a2 - a1) * k / (n - 1); a = math.radians(d)
            rad = Vector((math.sin(a), math.cos(a), 0))
            st.append((pt((r1 + r2) / 2, d, (z1 + z2) / 2), rad, Vector((0, 0, 1)), (r2 - r1) / 2, (z2 - z1) / 2))
        t.loft(st, col)
    ring(9.5, 18.4, 0, 1.0, -A, A, STONE)                       # platform
    ring(9.25, 9.6, 0, 1.06, -A, A, HONEY)                      # front trim
    ring(8.5, 9.3, 0, 0.67, -34, 34, STONE2)                    # upper step
    ring(7.6, 8.5, 0, 0.34, -30, 30, STONE)                     # lower step
    NP = 14
    for k in range(NP):                                         # backdrop panels
        a1 = -A + 2 * A * k / NP; a2 = -A + 2 * A * (k + 1) / NP
        ring(18.4, 18.9, 1.0, 6.9, a1, a2, PINK if k % 2 == 0 else CREAM, n=3)
        am = (a1 + a2) / 2
        q = pt(18.28, am, 6.85)
        t.cyl(0.9, 0.9, 0.14, PINK2 if k % 2 == 0 else CREAM, loc=tuple(q), rot=(-90, 0, -am), seg=12, w=0)   # scallop
    ring(18.0, 19.0, 6.85, 7.85, -A - 1, A + 1, HONEY)          # top rail (hides the upper half of each scallop)
    for s in (-1, 1):                                           # end posts with a hanging lantern
        b = pt(18.6, s * (A + 1.2))
        t.box((0.85, 0.85, 9.0), HONEY_D, loc=tuple(b + Vector((0, 0, 4.5))), rot=(0, 0, -s * (A + 1.2)))
        t.box((1.1, 1.1, 0.35), HONEY, loc=tuple(b + Vector((0, 0, 9.15))), rot=(0, 0, -s * (A + 1.2)))
        inward = (pt(17.0, s * (A + 1.2)) - b).normalized()
        arm = b + inward * 0.9
        t.box((0.25, 1.6, 0.25), HONEY_D, loc=tuple(arm + Vector((0, 0, 8.3))), rot=(0, 0, -s * (A + 1.2)))
        lp = b + inward * 1.6 + Vector((0, 0, 7.4))
        t.box((0.95, 0.95, 0.25), "#5B4A7A", loc=tuple(lp + Vector((0, 0, -0.6))), w=0.03)
        t.box((1.05, 1.05, 0.45), "#5B4A7A", loc=tuple(lp + Vector((0, 0, 0.55))), taper=0.4, w=0.03)
        t.box((0.12, 0.12, 0.25), HONEY_D, loc=tuple(lp + Vector((0, 0, 0.95))), w=0)
        g.box((0.7, 0.7, 0.95), "#FFD98A", loc=tuple(lp))
    # Arched header sign over the middle: honey frame, blank cream plate (text added in Studio), two square posts.
    hy = CY + 18.25
    def plate(x0, zb, ztop, rise, y, d, col):
        st = []
        for k in range(13):
            x = -x0 + 2 * x0 * k / 12
            top = ztop + rise * (1 - (x / x0) ** 2)
            st.append((Vector((x, y, (zb + top) / 2)), Vector((0, 1, 0)), Vector((0, 0, 1)), d, (top - zb) / 2))
        # stations run along X: swap so the loft's cross-section is depth x height
        t.loft([(c_, Vector((0, 1, 0)), Vector((0, 0, 1)), hw, hh) for c_, _, _, hw, hh in st], col)
    plate(4.6, 7.2, 9.2, 1.0, hy, 0.32, HONEY)
    plate(3.9, 7.6, 8.9, 0.85, hy - 0.3, 0.06, CREAM)
    for s in (-1, 1):
        t.box((0.95, 0.95, 3.6), HONEY_D, loc=(s * 5.0, hy, 8.6))
        t.box((1.2, 1.2, 0.3), HONEY, loc=(s * 5.0, hy, 10.55))
    ob = t.obj(c); gl = g.obj(c)
    return [ob, gl], dict(cls={"ChairShowroom": "medium", "Glow": "small"}, cap=4000, sym="X",
        pivot="Front centre on the ground (file origin). Arc centre C = (0, -6) in Blender = 6 studs toward the plaza.",
        notes="Sheet w9 chair showroom: platform annulus r 9.5-18.4 around C over +-64 deg, top 1.0; steps r 7.6-9.5 "
              "(tops 0.34 / 0.67); backdrop r 18.4-18.9 up to 6.9, rail to 7.45; header plate centre (0, 11.95, 8.5), "
              "faces -Y. Glow = lantern cores (Neon). Decoration: collision via Studio collider parts.")


MODELS = {
    # The six chairs are built by build_chairs_v6.py (blocky v6, 2026-12-08). The v5 chair functions above stay only
    # as reference; they are left out here so a full-kit rebuild never overwrites the v6 chair files.
    "glass": m_glass, "bottle": m_bottle, "table": m_table,
    "palm_tree": p_palm,
    "rock_a": lambda c: p_rock(c, "Rock_A", [(0, 0, 3.0, 2.6, 2.0, 12), (1.7, -0.9, 1.1, 1.0, 0.8, 35), (-1.3, -1.1, 0.7, 0.7, 0.5, -15)], 11),
    "rock_b": lambda c: p_rock(c, "Rock_B", [(-0.5, 0, 2.8, 2.4, 3.0, -8), (1.4, -0.5, 1.6, 1.5, 1.4, 30)], 22),
    "rock_c": lambda c: p_rock(c, "Rock_C", [(0, 0, 2.0, 1.9, 4.0, 5), (1.2, -0.6, 1.3, 1.2, 1.2, -20), (-1.0, 0.7, 1.0, 1.0, 0.9, 40)], 33),
    "fence_segment": p_fence, "lantern_post": p_lantern, "leaderboard_frame": p_board,
    "island_s": lambda c: p_island(c, "IslandBlockS", 20, 16, 7, kind="S"),
    "island_m": lambda c: p_island(c, "IslandBlockM", 30, 24, 19, kind="M"),
    "island_l": lambda c: p_island(c, "IslandBlockL", 42, 34, 41, kind="L"),
    "hedge": p_hedge, "planter": p_planter, "banner": p_banner, "showcase_arch": p_arch, "juice_statue": p_statue,
    "chair_showroom": p_showroom, "main_island": p_main_island,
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
            sym = meta["sym"].get(o.name.split(".")[0]) if isinstance(meta["sym"], dict) else meta["sym"]   # per-part override
            ok, fails, r = lf.gate(o, meta["cls"][o.name.split(".")[0]], symmetric=sym)
            res["parts"][o.name] = {"tris": r["tris"], "gate": ok, "fails": fails,
                                    "sym": r.get("symmetry_error"), "cls": meta["cls"][o.name.split(".")[0]],
                                    "budget_note": r["budget_note"]}
            res["fails"] += [f"{o.name}: {f}" for f in fails]
        lo, hi = bbox(parts)
        res["size_studs"] = [round(v, 2) for v in (hi - lo)]
        res["tris"] = sum(p["tris"] for p in res["parts"].values())
        res["cap"] = meta["cap"]
        if res["tris"] > meta["cap"]: res["fails"].append(f"total tris {res['tris']} > cap {meta['cap']}")
        if "fit" in meta:                                    # chairs: seated-R15 fit check (chair_fit)
            res["fit"] = meta["fit"]["info"]; res["fails"] += [f"fit: {f}" for f in meta["fit"]["fails"]]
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
            render(parts, pv, pretty=True, d=meta.get("view", (0.75, -1.0, 0.55)))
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
