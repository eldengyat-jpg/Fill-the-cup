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
WOOD, WOOD2, WOOD_D, WOOD_M = "#E0A15A", "#D2914C", "#8A5530", "#A86A35"
GLASS, JUICE = "#D8F6FF", "#FF7A00"
GOLD, GOLD_D, PURPLE, PURPLE_D = "#FFC93C", "#E0A21F", "#8E44D9", "#6C2DB0"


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


class B:
    """Mesh builder: closed primitives in one bmesh, one flat colour per primitive (vertex colours)."""
    def __init__(s, name):
        s.name = name; s.bm = bmesh.new(); s.cid = s.bm.faces.layers.int.new("cid"); s.pal = []

    def _ix(s, col):
        if col not in s.pal: s.pal.append(col)
        return s.pal.index(col)

    def _run(s, col, fn):
        before = set(s.bm.faces); fn()
        new = [f for f in s.bm.faces if f not in before]
        i = s._ix(col)
        for f in new: f[s.cid] = i
        return new

    def box(s, size, col, loc=(0, 0, 0), rot=(0, 0, 0), taper=1.0, taper_y=None):
        """size = full extents, loc = centre. taper scales the top face (x, y)."""
        def fn():
            vs = bmesh.ops.create_cube(s.bm, size=1.0)["verts"]
            for v in vs:
                if v.co.z > 0:
                    v.co.x *= taper; v.co.y *= taper if taper_y is None else taper_y
            bmesh.ops.transform(s.bm, matrix=M(loc, rot, size), verts=vs)
        return s._run(col, fn)

    def cyl(s, r1, r2, h, col, loc=(0, 0, 0), rot=(0, 0, 0), seg=12, sx=1.0, sy=1.0):
        """Base centre at loc, along local +Z."""
        def fn():
            vs = bmesh.ops.create_cone(s.bm, cap_ends=True, cap_tris=True, segments=seg, radius1=r1,
                                       radius2=r2, depth=h, matrix=Matrix.Translation((0, 0, h / 2)))["verts"]
            bmesh.ops.transform(s.bm, matrix=M(loc, rot, (sx, sy, 1)), verts=vs)
        return s._run(col, fn)

    def ball(s, r, col, loc=(0, 0, 0), scale=(1, 1, 1), rot=(0, 0, 0), u=10, v=6):
        def fn():
            vs = bmesh.ops.create_uvsphere(s.bm, u_segments=u, v_segments=v, radius=r)["verts"]
            bmesh.ops.transform(s.bm, matrix=M(loc, rot, scale), verts=vs)
        return s._run(col, fn)

    def gem(s, r, h, col, loc=(0, 0, 0), rot=(0, 0, 0), n=4):
        """Double pyramid (diamond): n-sided girdle radius r, total height h."""
        def fn():
            ring = [s.bm.verts.new((r * math.cos(2 * math.pi * j / n), r * math.sin(2 * math.pi * j / n), 0)) for j in range(n)]
            top = s.bm.verts.new((0, 0, h * 0.4)); bot = s.bm.verts.new((0, 0, -h * 0.6))
            for j in range(n):
                s.bm.faces.new((ring[j], ring[(j + 1) % n], top)); s.bm.faces.new((ring[(j + 1) % n], ring[j], bot))
            bmesh.ops.transform(s.bm, matrix=M(loc, rot), verts=ring + [top, bot])
        return s._run(col, fn)

    def lathe(s, prof, col, steps=16, loc=(0, 0, 0), alt=None):
        """(r, z) profile bottom -> top; r == 0 ends become poles (closed shell). alt = checker colour."""
        ia, ib = s._ix(col), s._ix(alt or col)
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
                f[s.cid] = ia if (j + k) % 2 == 0 else ib

    def loft(s, stations, col):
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
        return s._run(col, fn)

    def obj(s, coll, name=None):
        name = name or s.name
        bmesh.ops.recalc_face_normals(s.bm, faces=s.bm.faces)
        me = bpy.data.meshes.new(name); s.bm.to_mesh(me); s.bm.free()
        ob = bpy.data.objects.new(name, me); coll.objects.link(ob)
        ids = [a.value for a in me.attributes["cid"].data]
        me.attributes.remove(me.attributes["cid"])
        att = me.color_attributes.new("Col", "BYTE_COLOR", "CORNER")
        for p in me.polygons:
            c = lc.hex_rgb(s.pal[ids[p.index]])
            for li in p.loop_indices:
                att.data[li].color_srgb = (c[0], c[1], c[2], 1.0)
        me.color_attributes.active_color = me.color_attributes["Col"]
        me.color_attributes.render_color_index = me.color_attributes.active_color_index
        lc.vertex_color_material(ob)
        return ob


def fin(ob, w=0.06, ang=40, style="soft"):
    lf.finish(ob, style, bevel_width=w, smooth_angle=ang)
    t = ob.modifiers.new("LF_Tri", "TRIANGULATE"); t.min_vertices = 5     # only n-gons the bevel made
    if hasattr(t, "keep_custom_normals"): t.keep_custom_normals = True
    if style == "soft":
        ob.modifiers.move(len(ob.modifiers) - 1, 1)                       # bevel -> tri -> weighted normal
    return ob


def origin(ob, p):
    p = Vector(p); ob.data.transform(Matrix.Translation(-p)); ob.location = p
    return ob


def unit(o):
    return Vector(o).normalized()


# ------------------------------------------------------------------ models
# each returns (parts, meta); parts[0] is the main mesh. meta: cls per part, cap, sym, pivot, notes.

def m_glass(c):
    g = B("Glass")
    # hollow tumbler: outer wall, flat rim, inner wall, thick base
    g.lathe([(0, 0), (0.48, 0), (0.48, 0.15), (0.43, 0.17), (0.50, 1.40), (0.445, 1.40), (0.385, 0.16), (0, 0.16)], GLASS, steps=16)
    glass = fin(g.obj(c), w=0.025)
    L = B("Liquid")
    L.cyl(0.375, 0.375, 1.185, JUICE, loc=(0, 0, 0.165), seg=16)
    liq = fin(L.obj(c), w=0.03)
    origin(liq, (0, 0, 0.165))
    return [glass, liq], dict(
        cls={"Glass": "small", "Liquid": "small"}, cap=2000, sym="X", xray=True,
        pivot="Glass: bottom centre; its bbox centre is 0.70 up. Liquid: centre of its base, 0.165 above the glass bottom "
              "= Glass.Position.Y - 0.535. So Liquid.Position.Y = Glass.Position.Y - 0.535 + Liquid.Size.Y/2.",
        notes="Liquid is a straight cylinder (r 0.375, full height 1.185 studs) so a Y-scale never pokes through "
              "the tapered wall. Fill f (0-1): Liquid.Size.Y = 1.185*f, base stays at 0.165 above the glass "
              "bottom (move it by half the size change). Glass: Material Glass, Transparency ~0.5. "
              "Liquid: SmoothPlastic, Color = juice colour.")


def m_bottle(c):
    G = (0, 0, 0.8)                         # grip point (centre of the label band)
    b = B("Bottle")
    b.lathe([(0, 0), (0.40, 0), (0.48, 0.08), (0.50, 0.20), (0.50, 1.35), (0.44, 1.55), (0.27, 1.78),
             (0.22, 1.90), (0.22, 1.98), (0.29, 1.98), (0.29, 2.12), (0, 2.12)], GLASS, steps=16)
    bottle = fin(b.obj(c), w=0.02, ang=50)
    k = B("Cap")
    k.cyl(0.285, 0.285, 0.32, "#E8333A", loc=(0, 0, 1.97), seg=16)
    k.cyl(0.30, 0.30, 0.08, "#C42A30", loc=(0, 0, 1.98), seg=16)
    for j in range(10):                                         # ribbed cap
        a = 360 * j / 10
        k.box((0.07, 0.09, 0.26), "#C42A30", loc=(0.285 * math.cos(math.radians(a)), 0.285 * math.sin(math.radians(a)), 2.14), rot=(0, 0, a))
    cap = fin(k.obj(c), w=0.03)
    lb = B("Label")
    lb.cyl(0.52, 0.52, 0.66, "#FFD23F", loc=(0, 0, 0.47), seg=16)
    lb.cyl(0.535, 0.535, 0.16, "#FF5A36", loc=(0, 0, 0.72), seg=16)
    label = fin(lb.obj(c), w=0.03)
    L = B("Liquid")
    L.cyl(0.45, 0.45, 1.20, JUICE, loc=(0, 0, 0.13), seg=16)
    liq = fin(L.obj(c), w=0.03)
    for o in (bottle, cap, label):
        origin(o, G)
    origin(liq, (0, 0, 0.13))
    for o in (bottle, cap, label, liq):                       # whole bottle: grip at world origin
        o.location -= Vector(G)
    return [bottle, cap, label, liq], dict(
        cls={"Bottle": "small", "Cap": "small", "Label": "small", "Liquid": "small"}, cap=2000, sym="X", xray=True,
        pivot="Grip = centre of the label band, 0.80 above the bottle bottom; Bottle, Cap and Label share it as file origin. "
              "Bottle part bbox centre is 0.26 ABOVE the grip (grip = Bottle.Position - 0.26 up-axis). "
              "Liquid base is 0.67 below the grip = Bottle.Position - 0.93; Liquid.Position = that + Size.Y/2.",
        notes="Pour spout = neck top, local offset (0, +1.32, 0) studs from the grip in Roblox (Y up), "
              "pour axis = bottle up (+Y); = +1.06 above the Bottle part's bbox centre. Hold the grip in the right hand; tip the bottle forward to pour. "
              "Liquid: straight cylinder r 0.45, full height 1.20; amount a (0-1): Size.Y = 1.20*a, keep its base. "
              "Bottle shell: Material Glass, Transparency ~0.4 so the juice shows. Cap pops off for the pour if wanted.")


def m_table(c):
    t = B("DuelTable"); dv = B("Divider")
    for i, y in enumerate((-1.68, 0.0, 1.68)):                # three planks (top 3.6), small grooves between
        t.box((10.0, 1.64, 0.36), WOOD if i % 2 == 0 else WOOD2, loc=(0, y, 3.42))
    t.box((9.4, 4.3, 0.34), WOOD_D, loc=(0, 0, 3.12))          # thin apron: bottom at 2.95, clears seated thighs / armrests
    for x in (-4.6, 4.6):
        for y in (-1.8, 1.8):
            t.box((0.8, 0.8, 3.1), WOOD_M, loc=(x, y, 1.55), taper=1.1)
            t.box((1.0, 1.0, 0.22), WOOD_D, loc=(x, y, 0.11))  # feet
        t.box((0.36, 3.8, 0.36), WOOD_D, loc=(x, 0, 0.7))      # side stretchers
    t.box((8.9, 0.36, 0.36), WOOD_D, loc=(0, -1.8, 0.7))       # front stretcher (away from the players' legs)
    dv.box((0.5, 5.6, 2.7), "#F4F1EA", loc=(0, 0.4, 4.95))     # matte-white lane divider, 2.7 above the top
    tab = fin(t.obj(c), w=0.07); div = fin(dv.obj(c), w=0.06)
    return [tab, div], dict(cls={"DuelTable": "medium", "Divider": "tiny"}, cap=2000, sym="X",
        pivot="Bottom centre (floor), both parts. DuelTable bbox centre is 1.80 above the floor, so top = Position.Y + 1.80.",
        notes="Top surface at 3.60 studs, 10 x 5 studs, long side along X. Players sit side by side on the +Y (back) "
              "side facing -Y (front). Under-table clearance: apron bottom 2.95 (0.95 above a 2.0 seat), legs at X +-4.6 "
              "so 3.5-wide skins fit in each lane. Divider: separate part on X = 0, from 3.6 to 6.3 high, "
              "0.5 thick, running from Y -2.4 to +3.2 (past seated faces). Lanes: glass at X -/+2.5, bottle at X -/+3.6, both Y +0.8.")


def chair_default(c):
    t = B("Chair_Default")
    t.box((2.6, 2.6, 0.3), WOOD, loc=(0, 0, 1.7))
    t.box((2.3, 2.2, 0.25), "#FFF1D6", loc=(0, -0.1, 1.9))                # cream cushion (top 2.02)
    for x in (-1.0, 1.0):
        for y in (-1.0, 1.0):
            t.box((0.42, 0.42, 1.65), WOOD_M, loc=(x, y, 0.825))
        t.box((0.44, 0.44, 2.6), WOOD_M, loc=(x, 1.05, 3.2), taper=0.9)   # back posts
    for z in (2.95, 3.75):
        t.box((2.0, 0.28, 0.42), WOOD2, loc=(0, 1.05, z))
    t.box((2.9, 0.5, 0.5), WOOD_D, loc=(0, 1.05, 4.55))                   # top rail
    ch = fin(t.obj(c), w=0.06)
    return [ch], dict(cls={"Chair_Default": "medium"}, cap=3000, sym="X", pivot="Bottom centre (floor).",
        notes="Seat top at 2.00 studs. Backrest on +Y; the sitter faces -Y.")


def chair_throne(c):
    t = B("Chair_Throne"); g = B("Glow")
    t.box((3.2, 3.2, 0.36), GOLD_D, loc=(0, 0, 0.18))                     # plinth
    t.box((2.8, 2.8, 1.45), GOLD, loc=(0, 0, 1.0), taper=1.04)            # body
    t.box((2.5, 2.4, 0.36), PURPLE, loc=(0, -0.1, 1.86))                  # cushion
    for x in (-1.4, 1.4):
        t.box((0.5, 2.6, 0.7), GOLD, loc=(x, 0, 2.0))                     # armrests
        t.box((0.56, 2.3, 0.2), PURPLE, loc=(x, -0.05, 2.42))
        t.box((0.5, 0.5, 4.1), GOLD, loc=(x, 1.15, 3.55))                 # back posts
        t.ball(0.36, GOLD_D, loc=(x, 1.15, 5.75), u=8, v=6)               # finials
    t.box((2.4, 0.4, 3.4), PURPLE, loc=(0, 1.2, 3.6))                     # back panel
    t.box((2.4, 0.3, 0.35), GOLD_D, loc=(0, 1.0, 2.3))
    t.box((3.0, 0.55, 0.5), GOLD, loc=(0, 1.15, 5.35))                    # crown bar
    for x, h in ((-0.85, 0.9), (0, 1.3), (0.85, 0.9)):
        t.box((0.55, 0.45, h), GOLD, loc=(x, 1.15, 5.55 + h / 2), taper=0.3)   # crown spikes
    g.gem(0.42, 0.95, "#FF2E63", loc=(0, 0.98, 4.0), rot=(90, 45, 0))     # centre gem on the back panel
    for x, h in ((-0.85, 0.9), (0, 1.3), (0.85, 0.9)):
        g.gem(0.16, 0.36, "#4FF3FF", loc=(x, 1.15, 5.55 + h + 0.12), rot=(0, 0, 45))
    ch = fin(t.obj(c), w=0.05, ang=50); gl = fin(g.obj(c), w=0.02, ang=60)
    return [ch, gl], dict(cls={"Chair_Throne": "medium", "Glow": "small"}, cap=3000, sym="X",
        pivot="Bottom centre (floor), both parts.", notes="Glow = gems (centre ruby, spike tips). Neon in Studio.")


def chair_gamer(c):
    t = B("Chair_Gamer"); g = B("Glow")
    BLK, RED, RED_D = "#2B2B33", "#E8333A", "#B8222A"
    t.cyl(0.45, 0.45, 0.3, BLK, loc=(0, 0, 0.32), seg=10)                 # hub
    for k in range(5):
        a = 90 + k * 72
        d = Vector((math.cos(math.radians(a)), math.sin(math.radians(a)), 0))
        t.box((1.5, 0.34, 0.26), BLK, loc=(d * 0.9) + Vector((0, 0, 0.45)), rot=(0, 0, a))
        t.ball(0.22, "#55556A", loc=d * 1.55 + Vector((0, 0, 0.22)), u=8, v=6)   # casters
    t.cyl(0.18, 0.18, 1.3, "#55556A", loc=(0, 0, 0.4), seg=10)           # gas column
    t.box((2.6, 2.6, 0.5), BLK, loc=(0, 0, 1.75))                         # seat
    for x in (-1.15, 1.15):
        t.box((0.45, 2.5, 0.32), RED, loc=(x, -0.05, 2.0))                # seat bolsters
        t.box((0.28, 0.28, 0.75), BLK, loc=(x * 1.27, 0.2, 2.25))         # arm posts
        t.box((0.5, 1.5, 0.24), RED_D, loc=(x * 1.27, 0.1, 2.7))          # arm pads
        t.box((0.5, 0.6, 3.3), RED, loc=(x, 1.25, 3.75), taper=0.85)      # back wings
    t.box((2.0, 0.5, 3.6), BLK, loc=(0, 1.35, 3.8))                       # back
    t.box((0.7, 0.2, 3.1), RED, loc=(0, 1.08, 3.65))                      # racing stripe
    t.box((1.3, 0.35, 0.6), "#F4F4F8", loc=(0, 1.0, 5.15))                # head pillow
    t.box((2.0, 0.4, 0.5), BLK, loc=(0, 1.3, 5.6), taper=0.8)            # top
    for x in (-1.15, 1.15):
        g.box((0.2, 0.14, 3.0), "#3CF2FF", loc=(x * 1.18, 0.95, 3.75))     # wing LED strips
    g.box((2.4, 0.16, 0.16), "#3CF2FF", loc=(0, -1.3, 1.55))                # under-seat strip
    g.cyl(0.5, 0.5, 0.1, "#3CF2FF", loc=(0, 0, 0.36), seg=10)            # hub ring
    ch = fin(t.obj(c), w=0.06, ang=50); gl = fin(g.obj(c), w=0.02)
    return [ch, gl], dict(cls={"Chair_Gamer": "medium", "Glow": "small"}, cap=3000, sym="X",
        pivot="Bottom centre (floor), both parts.", notes="Glow = cyan LED strips + hub ring. Neon in Studio.")


def chair_candy(c):
    t = B("Chair_Candy"); g = B("Glow")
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
    t = B("Chair_Lava"); g = B("Glow")
    R1, R2, R3, LAVA, LAVA2 = "#3B2F35", "#4E3D42", "#2A2128", "#FF6A13", "#FFC21A"
    t.box((3.1, 3.0, 1.0), R3, loc=(0, 0, 0.5), taper=0.92)               # base rock
    t.box((2.9, 2.8, 0.75), R1, loc=(0, 0, 1.35), rot=(0, 0, 3))          # seat block
    t.box((2.7, 2.6, 0.3), R2, loc=(0, 0, 1.85), rot=(0, 0, -2))          # seat slab (top 2.0)
    t.box((2.9, 0.9, 2.7), R1, loc=(0, 1.15, 3.2), taper=0.85)            # back block
    for x, h, w in ((-1.0, 1.6, 0.9), (0.05, 2.3, 1.1), (1.05, 1.3, 0.85)):
        t.box((w, 0.8, h), R2, loc=(x, 1.15, 4.4 + h / 2), taper=0.18, rot=(0, (x * 6), 0))  # volcanic spikes
    for x in (-1.5, 1.5):
        t.box((0.6, 2.4, 0.9), R3, loc=(x, -0.05, 2.25), taper=0.85)      # arm rocks
    # lava cracks (Glow), embedded half into the front faces
    g.box((0.26, 0.14, 0.9), LAVA, loc=(-0.6, -1.5, 0.55), rot=(0, 20, 0))
    g.box((0.26, 0.14, 0.7), LAVA, loc=(0.55, -1.5, 0.5), rot=(0, -25, 0))
    g.box((1.4, 0.14, 0.22), LAVA2, loc=(0.0, -1.41, 1.35))
    g.box((0.26, 0.14, 1.6), LAVA, loc=(-0.45, 0.7, 3.3), rot=(0, 15, 0))
    g.box((0.26, 0.14, 1.2), LAVA, loc=(0.5, 0.7, 3.0), rot=(0, -20, 0))
    for x, h in ((-1.0, 1.6), (0.05, 2.3), (1.05, 1.3)):
        a = math.radians(x * 6)
        g.box((0.26, 0.5, 0.26), LAVA2, loc=(x + math.sin(a) * h / 2, 1.15, 4.4 + h / 2 + math.cos(a) * h / 2 - 0.08))  # glowing tips
    ch = fin(t.obj(c), w=0.06); gl = fin(g.obj(c), w=0.02)
    return [ch, gl], dict(cls={"Chair_Lava": "medium", "Glow": "small"}, cap=3000, sym=None,
        pivot="Bottom centre (floor), both parts.", notes="Glow = lava cracks + spike tips (Neon orange). Rock is deliberately irregular.")


def chair_cloud(c):
    t = B("Chair_Cloud"); g = B("Glow")
    W, W2 = "#FFFFFF", "#DDEBFF"
    puffs = [  # (x, y, z, r, sx, sy, sz, col): few big soft puffs
        (0, -0.1, 0.95, 1.2, 1.35, 1.2, 0.8, W2),
        (0, -0.1, 1.55, 1.15, 1.3, 1.2, 0.45, W),
        (-1.45, 0.0, 1.9, 0.75, 1, 1.4, 1.0, W), (1.45, 0.0, 1.9, 0.75, 1, 1.4, 1.0, W),
        (0, 1.2, 3.0, 1.2, 1.25, 0.65, 1.0, W),
        (-0.8, 1.2, 4.05, 0.85, 1, 0.75, 1, W), (0.8, 1.2, 4.05, 0.85, 1, 0.75, 1, W),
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
    t = B("PalmTree"); rnd = random.Random(3)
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
            hw = max(0.06, 0.95 * math.sin(math.pi * min(u * 0.92 + 0.06, 1.0)))
            st.append((p, side, Vector((0, 0, 1)) - d * ((1.0 - 5.2 * u) / L), hw, 0.07))
        t.loft(st, "#4CC84A" if k % 2 else "#35A83A")
    ob = fin(t.obj(c), w=0.03, ang=50)
    return [ob], dict(cls={"PalmTree": "tree"}, cap=2000, sym=None, pivot="Bottom centre of the trunk (floor).",
        notes="Leans toward +X. Fronds are thin closed slabs; CollisionFidelity Box or a trunk-only collider.")


def p_rock(c, name, chunks, seed):
    rnd = random.Random(seed)
    t = B(name)
    for (cx, cy, sx, sy, sz, rz) in chunks:
        def fn(cx=cx, cy=cy, sx=sx, sy=sy, sz=sz, rz=rz):
            before = set(t.bm.verts)
            vs = bmesh.ops.create_cube(t.bm, size=1.0)["verts"]
            es = list({e for v in vs for e in v.link_edges})
            bmesh.ops.bevel(t.bm, geom=vs + es, offset=0.18, segments=1, affect="EDGES", profile=0.5)
            new = [v for v in t.bm.verts if v not in before]
            for v in new:
                v.co += Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-0.6, 1))) * 0.06
                if v.co.z > 0: v.co.x *= 0.85; v.co.y *= 0.85
            bmesh.ops.transform(t.bm, matrix=M((cx, cy, sz / 2), (0, 0, rz), (sx, sy, sz)), verts=new)
        t._run("#8C92A0", fn)
    ob = t.obj(c)
    lf.finish(ob, "faceted")
    lc.paint(ob, lambda i: "#A9AFBC" if i.normal.z > 0.55 else ("#7C8290" if i.normal.z > -0.2 else "#5E6370"), name="Col")
    lc.vertex_color_material(ob)
    bpy.context.view_layer.update()
    zmin = min((ob.matrix_world @ v.co).z for v in ob.data.vertices)
    ob.data.transform(Matrix.Translation((0, 0, -zmin)))
    return [ob], dict(cls={name: "rock"}, cap=1000, sym=None, pivot="Bottom centre (floor).",
        notes="Flat-shaded faceted rock, light top / mid sides / dark underside.")


def p_fence(c):
    t = B("FenceSegment")
    for x in (-4.0, 4.0):
        t.box((0.6, 0.6, 3.0), WOOD_D, loc=(x, 0, 1.5))
        t.box((0.7, 0.7, 0.6), WOOD_M, loc=(x, 0, 3.27), taper=0.15)
    for z in (0.95, 2.15):
        t.box((7.6, 0.24, 0.4), WOOD_M, loc=(0, 0.12, z))
    for i in range(7):
        x = -3.0 + i * 1.0
        t.box((0.7, 0.18, 2.3), WOOD if i % 2 == 0 else WOOD2, loc=(x, -0.12, 1.35))
        t.box((0.7, 0.18, 0.45), WOOD if i % 2 == 0 else WOOD2, loc=(x, -0.12, 2.70), taper=0.35, taper_y=1.0)
    ob = fin(t.obj(c), w=0.05)
    return [ob], dict(cls={"FenceSegment": "medium"}, cap=2000, sym="X", pivot="Bottom centre (floor).",
        notes="Tiles every 8 studs along X: the end posts sit on X = +-4, so neighbours share a post (identical overlap). "
              "Pickets face -Y.")


def p_lantern(c):
    t = B("LanternPost"); g = B("Glow")
    ST, ST2, DK, ROOF = "#9DA3AE", "#7E8591", "#4A3426", "#D9433B"
    t.box((1.6, 1.6, 0.5), ST2, loc=(0, 0, 0.25), taper=0.9)
    t.box((1.1, 1.1, 0.4), ST, loc=(0, 0, 0.65))
    t.box((0.65, 0.65, 5.3), DK, loc=(0, 0, 3.4), taper=0.85)
    t.box((1.5, 1.5, 0.22), DK, loc=(0, 0, 6.05))                          # lantern floor
    for x in (-0.6, 0.6):
        for y in (-0.6, 0.6):
            t.box((0.18, 0.18, 1.2), DK, loc=(x, y, 6.75))
    t.box((1.5, 1.5, 0.18), DK, loc=(0, 0, 7.4))
    t.box((2.1, 2.1, 0.7), ROOF, loc=(0, 0, 7.82), taper=0.2)              # roof
    t.ball(0.2, ROOF, loc=(0, 0, 8.25), u=8, v=6)
    g.box((0.95, 0.95, 1.05), "#FFD84A", loc=(0, 0, 6.72))                 # light core
    ob = fin(t.obj(c), w=0.05, ang=50); gl = fin(g.obj(c), w=0.04)
    return [ob, gl], dict(cls={"LanternPost": "small", "Glow": "tiny"}, cap=2000, sym="X",
        pivot="Bottom centre (floor), both parts.", notes="Glow = light core (Neon + PointLight).")


def p_board(c):
    t = B("LeaderboardFrame"); s = B("Screen"); h = B("Header")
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
    ob = fin(t.obj(c), w=0.07); sc = fin(s.obj(c), w=0.02); hd = fin(h.obj(c), w=0.07)
    return [ob, sc, hd], dict(cls={"LeaderboardFrame": "medium", "Screen": "tiny", "Header": "tiny"}, cap=2000, sym="X",
        pivot="Bottom centre (floor), all parts.",
        notes="Screen: front face (-Y, Roblox Front) for a SurfaceGui with the rows. Header: SurfaceGui title "
              "(\"TOP POURERS\"). Board face 11.3 x 7.1 studs.")


MODELS = {
    "glass": m_glass, "bottle": m_bottle, "table": m_table, "chair_default": chair_default,
    "chair_throne": chair_throne, "chair_gamer": chair_gamer, "chair_candy": chair_candy,
    "chair_lava": chair_lava, "chair_cloud": chair_cloud,
    "palm_tree": p_palm,
    "rock_a": lambda c: p_rock(c, "Rock_A", [(0, 0, 3.0, 2.6, 2.0, 12), (1.7, -0.9, 1.1, 1.0, 0.8, 35), (-1.3, -1.1, 0.7, 0.7, 0.5, -15)], 11),
    "rock_b": lambda c: p_rock(c, "Rock_B", [(-0.5, 0, 2.8, 2.4, 2.2, -8), (1.4, -0.5, 1.6, 1.5, 1.2, 30)], 22),
    "rock_c": lambda c: p_rock(c, "Rock_C", [(0, 0, 1.9, 1.8, 3.4, 5), (1.2, -0.6, 1.3, 1.2, 1.0, -20), (-1.0, 0.7, 1.0, 1.0, 0.8, 40)], 33),
    "fence_segment": p_fence, "lantern_post": p_lantern, "leaderboard_frame": p_board,
}


# ------------------------------------------------------------------ render / export
def bbox(parts):
    bpy.context.view_layer.update()
    pts = [o.matrix_world @ Vector(c) for o in parts for c in o.bound_box]
    lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    return lo, hi


def render(parts, path, d=(0.75, -1.0, 0.55), size=768, xray=False, silhouette=False, frame=None):
    s = bpy.context.scene
    others = [o for o in s.objects if o not in parts and o.type in {"MESH", "CURVE"} and not o.hide_render]
    for o in others: o.hide_render = True
    lo, hi = bbox(frame or parts); ctr = (lo + hi) / 2; rad = (hi - lo).length / 2
    cd = bpy.data.cameras.new("PoL_Cam"); cd.lens = 60
    cam = bpy.data.objects.new("PoL_Cam", cd); s.collection.objects.link(cam); s.camera = cam
    cam.location = ctr + unit(d) * rad * 3.3
    cam.rotation_euler = (ctr - cam.location).to_track_quat("-Z", "Y").to_euler()
    s.render.engine = "BLENDER_WORKBENCH"
    s.render.resolution_x = s.render.resolution_y = size; s.render.resolution_percentage = 100
    sh = s.display.shading
    try: s.view_settings.view_transform = "Standard"          # AgX greys out flat cartoon colours
    except TypeError: pass
    if s.world is None: s.world = bpy.data.worlds.new("PoL_World")
    try:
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
        if meta.get("xray"):        # clear shell composited at 40 % over the opaque parts, so the juice reads orange
            render(parts[1:], pv + ".in.png", frame=parts); render(parts[:1], pv + ".sh.png", frame=parts)
            a = bpy.data.images.load(pv + ".in.png"); b = bpy.data.images.load(pv + ".sh.png")
            pa, pb = list(a.pixels), list(b.pixels)
            for i in range(0, len(pa), 4):
                al = pb[i + 3] * 0.4
                for k in range(3): pa[i + k] = pa[i + k] * (1 - al) + pb[i + k] * al
                pa[i + 3] = max(pa[i + 3], al)
            a.pixels = pa; a.filepath_raw = pv; a.file_format = "PNG"; a.save()
            bpy.data.images.remove(a); bpy.data.images.remove(b); os.remove(pv + ".in.png"); os.remove(pv + ".sh.png")
        else:
            render(parts, pv)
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
