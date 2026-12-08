"""Pour or Lose! [1v1] - mock-up variant C: retro soda-shop diner (glass, bottle, duel table).

Direction: 1950s soda fountain. Glass = fluted soda-fountain tumbler with a heavy faceted base, slight flare and a
cherry-red rim band. Bottle = aqua retro soda bottle with moulded vertical ribs, a raised ring band, a long neck and a
red crimped crown cap. Table = teal-and-cream checker top, two-tone chrome edge band, red apron, chrome pedestal legs
with red collars, red divider with a chrome rail. Pairs with the cream/red/chrome blocky v6 chairs.

Contract kept (assets/models/_variants/BRIEF.md): part names, Glass bbox 1.06 x 1.06 x 1.48, liquids, bottle grip,
table bbox 10.5 x 5.5 top 3.6, knee room on +Y, legs at x +-4.4 y +-1.9, divider <= 0.6 x 0.6.

Run headless: blender -b --factory-startup --python build.py
"""
import os, sys, math

HERE = os.path.dirname(os.path.abspath(globals().get("__file__") or globals()["POL_VC_FILE"]))
LIB = os.path.normpath(os.path.join(HERE, "..", "..", "_build", "build_models.py"))
ns = {"__name__": "pol_lib", "__file__": LIB}
exec(compile(open(LIB, encoding="utf-8").read(), LIB, "exec"), ns)
ns["ROOT"] = HERE
ns["REVIEW"] = os.path.join(HERE, "review")
os.makedirs(os.path.join(HERE, "_build"), exist_ok=True)
B, Vector, origin, paint_top = ns["B"], ns["Vector"], ns["origin"], ns["paint_top"]
import bpy

GLASS_TINT, GLASS_FLUTE = "#CFEFFF", "#C2E8F8"       # clear pale blue, flutes a shade deeper
BOTTLE_TINT, BOTTLE_RIB = "#DDF7F0", "#C9EFE5"      # retro aqua soda glass
LIQ = "#D6D6D6"
RED, RED_D, RED_L = "#EE2F3B", "#C21F2C", "#FF5A63"
CHROME_HI, CHROME, CHROME_D = "#EEF3F9", "#C5CFDB", "#97A3B2"
TEAL, CREAM, RUBBER = "#22B3AC", "#FFF2D8", "#3F4350"


def flute_lathe(b, prof, col, steps, alt=None):
    """B.lathe with per-ring flutes: prof = [(r, z, f)], odd vertices sit f further in (ribs / facets);
    faces between two fluted rings on odd columns take the `alt` colour (moulded rib stripes)."""
    ia = b._ix(alt or col)
    def fn():
        rings = []
        for r, z, f in prof:
            if r < 1e-6: rings.append(([b.bm.verts.new((0, 0, z))], f))
            else: rings.append(([b.bm.verts.new(((r - f * (j % 2)) * math.cos(2 * math.pi * j / steps),
                                                 (r - f * (j % 2)) * math.sin(2 * math.pi * j / steps), z))
                                 for j in range(steps)], f))
        for k in range(len(rings) - 1):
            (A, fa), (Bq, fb) = rings[k], rings[k + 1]
            for j in range(steps):
                j2 = (j + 1) % steps
                if len(A) == 1: q = b.bm.faces.new((A[0], Bq[j], Bq[j2]))
                elif len(Bq) == 1: q = b.bm.faces.new((A[j], A[j2], Bq[0]))
                else: q = b.bm.faces.new((A[j], A[j2], Bq[j2], Bq[j]))
                q[b.cid] = ia if (alt and fa > 0 and fb > 0 and j % 2) else -1
    return b._run(col, fn, 0, 0, alt)


def band(b, loop, col, steps, z0=0.0):
    """Closed ring: a closed (r, z) section loop revolved around Z (rim bands, labels)."""
    def fn():
        rings = [[b.bm.verts.new((r * math.cos(2 * math.pi * j / steps), r * math.sin(2 * math.pi * j / steps), z + z0))
                  for j in range(steps)] for r, z in loop]
        n = len(rings)
        for k in range(n):
            A, Bq = rings[k], rings[(k + 1) % n]
            for j in range(steps):
                j2 = (j + 1) % steps
                b.bm.faces.new((A[j], A[j2], Bq[j2], Bq[j]))
    return b._run(col, fn, 0, 0)


def checker_slab(b, x0, x1, y0, y1, z0, z1, nx, ny, c1, c2):
    """Closed slab whose top is an nx x ny checker (one watertight shell, no coplanar tile walls)."""
    ia = b._ix(c2)
    def fn():
        bm = b.bm
        T = [[bm.verts.new((x0 + (x1 - x0) * i / nx, y0 + (y1 - y0) * j / ny, z1)) for j in range(ny + 1)] for i in range(nx + 1)]
        D = [[bm.verts.new((x0 + (x1 - x0) * i / nx, y0 + (y1 - y0) * j / ny, z0)) for j in range(ny + 1)] for i in range(nx + 1)]
        for i in range(nx):
            for j in range(ny):
                f = bm.faces.new((T[i][j], T[i + 1][j], T[i + 1][j + 1], T[i][j + 1])); f[b.cid] = ia if (i + j) % 2 else -1
                g = bm.faces.new((D[i][j + 1], D[i + 1][j + 1], D[i + 1][j], D[i][j])); g[b.cid] = -1
        per = [(i, 0) for i in range(nx)] + [(nx, j) for j in range(ny)] + [(i, ny) for i in range(nx, 0, -1)] + [(0, j) for j in range(ny, 0, -1)]
        for k in range(len(per)):
            (a, c), (d, e) = per[k], per[(k + 1) % len(per)]
            f = bm.faces.new((T[a][c], D[a][c], D[d][e], T[d][e])); f[b.cid] = -1
    return b._run(c1, fn, 0, 0, c2)


def m_glass(c):
    g = B("Glass", light=False)
    Fb, Fw = 0.035, 0.014                    # facet depth of the heavy base / flute depth of the lower wall
    flute_lathe(g, [(0, 0, 0), (0.42, 0, 0), (0.475, 0.03, Fb), (0.478, 0.17, Fb), (0.462, 0.205, 0), (0.462, 0.235, 0),
                    (0.468, 0.25, Fw), (0.484, 0.66, Fw), (0.49, 0.70, 0), (0.505, 1.0, 0), (0.514, 1.30, 0),
                    (0.514, 1.45, 0), (0.53, 1.465, 0), (0.525, 1.48, 0), (0.50, 1.48, 0),
                    (0.492, 1.465, 0), (0.488, 1.40, 0), (0.475, 1.0, 0), (0.453, 0.66, 0), (0.44, 0.25, 0),
                    (0.437, 0.22, 0), (0.42, 0.198, 0), (0, 0.195, 0)], GLASS_TINT, 24, alt=GLASS_FLUTE)
    glass = g.obj(c)
    r = B("Rim", light=False)                # opaque cherry-red band just under the clear lip
    band(r, [(0.505, 1.36), (0.522, 1.36), (0.528, 1.37), (0.528, 1.445), (0.522, 1.455), (0.505, 1.455)], RED, 24)
    rim = r.obj(c)
    bs = B("Base", light=False)              # opaque frosted 12-facet puck inside the heavy clear base
    flute_lathe(bs, [(0, 0.015, 0), (0.40, 0.015, 0), (0.43, 0.03, 0.03), (0.43, 0.165, 0.03), (0.40, 0.18, 0),
                     (0, 0.18, 0)], "#EEF8FF", 24, alt="#D8EEFA")
    base = bs.obj(c)
    L = B("Liquid", w=0.04, seg=2, light=False)
    L.cyl(0.42, 0.42, 1.16, LIQ, loc=(0, 0, 0.205), seg=32)
    liq = L.obj(c)
    paint_top(liq, "#FFFFFF")
    origin(liq, (0, 0, 0.205))
    return [glass, liq, rim, base], dict(
        cls={"Glass": "small", "Liquid": "small", "Rim": "small", "Base": "small"}, cap=2500, sym="X", xray=True,
        pivot="Glass: bottom centre. Liquid: centre of its base, 0.205 above the glass bottom. Rim shares the glass origin.",
        notes="Variant C soda-fountain glass: 12-facet heavy base, fluted lower wall, slight flare, opaque frosted Base puck, opaque red Rim band "
              "under a clear lip. Bbox 1.06 x 1.06 x 1.48; liquid r 0.42 base 0.205 full 1.16 (contract).")


def m_bottle(c):
    G = (0, 0, 0.62)
    b = B("Bottle", light=False)
    F = 0.022                                # moulded rib depth
    flute_lathe(b, [(0, 0, 0), (0.42, 0, 0), (0.565, 0.05, 0), (0.585, 0.13, 0), (0.585, 0.17, F), (0.585, 0.57, F),
                    (0.585, 0.60, 0), (0.60, 0.625, 0), (0.60, 0.695, 0), (0.585, 0.72, 0), (0.585, 0.75, F), (0.585, 1.06, F), (0.585, 1.10, 0),
                    (0.565, 1.20, 0), (0.50, 1.32, 0), (0.38, 1.44, 0), (0.27, 1.56, 0), (0.215, 1.68, 0),
                    (0.20, 1.86, 0), (0.24, 1.90, 0), (0.24, 1.96, 0), (0.20, 2.0, 0), (0.165, 2.0, 0),
                    (0.165, 1.86, 0), (0.18, 1.68, 0), (0.235, 1.56, 0), (0.345, 1.44, 0), (0.465, 1.32, 0),
                    (0.535, 1.20, 0), (0.552, 1.13, 0), (0.552, 0.16, 0), (0.54, 0.12, 0), (0, 0.10, 0)],
                BOTTLE_TINT, 20, alt=BOTTLE_RIB)
    bottle = b.obj(c)
    k = B("Cap", light=False)                # crimped crown cap over the bead, top 2.075
    flute_lathe(k, [(0, 1.94, 0), (0.235, 1.94, 0.03), (0.258, 1.955, 0.03), (0.258, 2.03, 0.03), (0.242, 2.058, 0),
                    (0.20, 2.075, 0), (0, 2.075, 0)], RED, 20, alt=RED_D)
    cap = k.obj(c)
    lb = B("Label", light=False)             # retro neck collar label: cream band between red pinstripes
    band(lb, [(0.205, 1.68), (0.232, 1.68), (0.23, 1.70), (0.204, 1.70)], RED, 20)
    band(lb, [(0.203, 1.705), (0.228, 1.705), (0.222, 1.795), (0.198, 1.795)], CREAM, 20)
    band(lb, [(0.197, 1.80), (0.221, 1.80), (0.22, 1.82), (0.196, 1.82)], RED, 20)
    label = lb.obj(c)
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
        notes="Variant C retro soda bottle: aqua shell, 10 moulded ribs over the body, raised ring band, long neck "
              "with a bead, red crimped crown cap, Label = cream neck collar with red pinstripes (never hides the liquid).")


def m_table(c):
    t = B("DuelTable", w=0.08, seg=2); dv = B("Divider", w=0.1, seg=2)
    checker_slab(t, -5.1, 5.1, -2.6, 2.6, 3.50, 3.60, 10, 5, CREAM, TEAL)          # formica top, top 3.60
    t.box((10.5, 5.5, 0.185), CHROME_HI, loc=(0, 0, 3.4925), w=0.07, seg=2)       # chrome edge band 3.40-3.585
    t.box((10.4, 5.4, 0.22), CHROME_D, loc=(0, 0, 3.31), w=0.05, seg=1)           # darker lower band 3.20-3.42
    t.box((10.0, 0.2, 0.3), RED, loc=(0, -2.5, 3.10), w=0.05, seg=1)              # front apron (camera side)
    for sx in (-1, 1):
        t.box((0.2, 3.75, 0.3), RED, loc=(sx * 4.95, -0.525, 3.10), w=0.05, seg=1)  # end aprons, stop at y 1.35
    for x in (-4.4, 4.4):
        for y in (-1.9, 1.9):
            t.cyl(0.28, 0.28, 3.05, CHROME, loc=(x, y, 0.18), seg=12, w=0)                  # chrome column (ends hidden)
            t.cyl(0.46, 0.46, 0.1, CHROME_HI, loc=(x, y, 3.12), seg=12, w=0.03, bseg=1)   # top flange
            t.cyl(0.36, 0.36, 0.2, RED, loc=(x, y, 1.45), seg=12, w=0.04, bseg=1)        # red collar
            t.cyl(0.56, 0.29, 0.3, CHROME, loc=(x, y, 0.05), seg=12, w=0.03, bseg=1)     # flared pedestal foot
            t.cyl(0.58, 0.58, 0.07, RUBBER, loc=(x, y, 0.0), seg=12, w=0)                 # rubber pad
    dv.box((0.48, 4.9, 0.36), RED, loc=(0, 0, 3.78), w=0.1, seg=2)                # red bar 3.60-3.96
    dv.cyl(0.13, 0.13, 5.0, CHROME_HI, loc=(0, 2.5, 4.06), rot=(90, 0, 0), seg=12, w=0.03, bseg=1)  # chrome rail, top 4.19
    for y in (-2.5, 2.5):
        dv.ball(0.13, CHROME, loc=(0, y, 4.06), u=12, v=6)
    tab = t.obj(c); div = dv.obj(c)
    return [tab, div], dict(cls={"DuelTable": "medium", "Divider": "small"}, cap=3000, sym={"DuelTable": None, "Divider": "X"},
        pivot="Bottom centre (floor), both parts. Top 3.60.",
        notes="Variant C diner table: teal/cream checker formica, two-tone chrome edge band, red front/end aprons (none "
              "on the sitters' side), chrome pedestal legs with red collars at x +-4.4 y +-1.9, red divider with a "
              "chrome rail (0.59 tall, 0.48 wide).")


# ------------------------------------------------------------------ review renders
def lin(h):
    return tuple(((x / 255) / 12.92 if x / 255 <= 0.04045 else ((x / 255 + 0.055) / 1.055) ** 2.4)
                 for x in bytes.fromhex(h.lstrip("#"))) + (1.0,)


def shell_mat(src):
    m = src.copy(); bs = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    bs.inputs["Alpha"].default_value = 0.45; bs.inputs["Roughness"].default_value = 0.2
    try: m.surface_render_method = "BLENDED"
    except Exception: m.blend_method = "BLEND"
    return m


def juice_mat(rgb):
    m = bpy.data.materials.new("VC_Juice"); m.use_nodes = True
    bs = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    bs.inputs["Base Color"].default_value = (*rgb, 1); bs.inputs["Roughness"].default_value = 0.3
    return m


def place(name, main, target, coll, juice=None, pct=None):
    src = [o for o in bpy.data.collections["PoL_" + name].objects if o.type == "MESH"]
    anchor = next(o for o in src if o.name.endswith("__" + main)).location.copy()
    out = []
    for o in src:
        n = o.copy(); n.data = o.data.copy(); n.hide_render = False; coll.objects.link(n)
        n.location = o.location - anchor + Vector(target)
        if o.name.endswith("__Glass") or o.name.endswith("__Bottle"):
            n.data.materials[0] = shell_mat(o.data.materials[0])
            n.visible_shadow = False             # a see-through shell must not black out the juice inside
        if o.name.endswith("__Liquid"):
            n.data.materials[0] = juice_mat(juice); n.scale.z = pct
        out.append(n)
    return out


def scene_game():
    s = bpy.context.scene
    for o in s.objects: o.hide_render = True
    coll = bpy.data.collections.new("VC_Scene"); s.collection.children.link(coll)
    place("table", "DuelTable", (0, 0, 0), coll); chairs = []
    for x, bx, juice, gp, bp in ((-2.5, -3.7, (1.0, 0.33, 0.0), 0.7, 0.6), (2.5, 3.7, (0.85, 0.1, 0.45), 0.45, 0.8)):
        place("glass", "Glass", (x, 0.2, 3.6), coll, juice, gp)
        place("bottle", "Bottle", (bx, 0.8, 3.6 + 0.62), coll, juice, bp)
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=os.path.join(HERE, "..", "..", "glb", "chair_default.glb"))
        new = [o for o in bpy.data.objects if o not in before]; chairs += new
        for o in new:
            for cl in list(o.users_collection): cl.objects.unlink(o)
            coll.objects.link(o)
        lo, hi = ns["bbox"]([o for o in new if o.type == "MESH"])
        d = Vector((x - (lo.x + hi.x) / 2, 3.6 - (lo.y + hi.y) / 2, -lo.z))
        for o in new:
            if o.parent is None: o.location += d
    bpy.ops.mesh.primitive_plane_add(size=400, location=(0, 0, 0))
    gnd = bpy.context.active_object
    for cl in list(gnd.users_collection): cl.objects.unlink(gnd)
    coll.objects.link(gnd)
    gm = bpy.data.materials.new("VC_Grass"); gm.use_nodes = True
    bs = next(n for n in gm.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    bs.inputs["Base Color"].default_value = lin("#4ACA46"); bs.inputs["Roughness"].default_value = 0.9
    gnd.data.materials.append(gm)
    for eng in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE"):
        try: s.render.engine = eng; break
        except TypeError: pass
    try: s.eevee.taa_render_samples = 64
    except Exception: pass
    s.render.film_transparent = False
    try: s.view_settings.view_transform = "Standard"
    except TypeError: pass
    w = s.world; w.use_nodes = True
    bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs[0].default_value = lin("#8FD3FF"); bg.inputs[1].default_value = 1.0
    sd = bpy.data.lights.new("VC_Sun", "SUN"); sd.energy = 3.2; sd.angle = math.radians(8); sd.color = (1.0, 0.92, 0.80)
    sun = bpy.data.objects.new("VC_Sun", sd); coll.objects.link(sun)
    sun.rotation_euler = (math.radians(40), math.radians(-15), math.radians(-30))
    cd = bpy.data.cameras.new("VC_Cam"); cd.lens = 35
    cam = bpy.data.objects.new("VC_Cam", cd); coll.objects.link(cam); s.camera = cam

    def shot(loc, look, lens, rx, ry, path):
        cd.lens = lens; cam.location = Vector(loc)
        cam.rotation_euler = (Vector(look) - cam.location).to_track_quat("-Z", "Y").to_euler()
        s.render.resolution_x, s.render.resolution_y = rx, ry; s.render.resolution_percentage = 100
        s.render.filepath = path; bpy.ops.render.render(write_still=True)

    shot((0, -9.5, 12.1), (0, 2.0, 4.3), 35, 1280, 720, os.path.join(ns["REVIEW"], "scene_game.png"))
    for o in chairs: o.hide_render = True               # close-up: glass and bottle only
    look = Vector((-3.1, 0.5, 4.6)); dirv = Vector((0, -11.5, 7.8)).normalized()
    shot(look + dirv * 8.3, look, 50, 1024, 512, os.path.join(ns["REVIEW"], "closeup.png"))


ns["MODELS"] = {"glass": m_glass, "bottle": m_bottle, "table": m_table}
stats = ns["run"]()
scene_game()
