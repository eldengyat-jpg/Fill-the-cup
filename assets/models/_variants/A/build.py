"""Pour or Lose! [1v1] - variant A: concept-faithful, polished glass, bottle and duel table.

Direction: match the owner's sheets (assets/ui/sheets/world/w8_bottle_and_glass.webp, w2_duel_table.webp) as closely as
the size contract in ../BRIEF.md allows. Tapered tumbler with a thick clear base, lip ring and gold star; juice bottle
with round shoulders, collar, red ribbed cap and yellow/red side-panel label; chunky orange table with a darker border
band, lighter top, orange/pink player stripes, a raised wooden divider and chunky square legs.

Run headless (from anywhere):
    "/c/Program Files/Blender Foundation/Blender 5.1/blender.exe" -b --factory-startup --python build.py
Writes everything into this folder: glass/bottle/table .fbx, glb/, previews/, review/ (scene_game.png, closeup.png),
_build/stats.json.
"""
import os, math

HERE = os.path.dirname(os.path.abspath(globals().get("__file__") or globals()["POL_VA_FILE"]))
REPO_MODELS = os.path.dirname(os.path.dirname(HERE))                    # assets/models
LIB = os.path.join(REPO_MODELS, "_build", "build_models.py")
ns = {"__name__": "pol_lib", "__file__": LIB}
exec(compile(open(LIB, encoding="utf-8").read(), LIB, "exec"), ns)
ns["ROOT"] = HERE
ns["REVIEW"] = os.path.join(HERE, "review")
os.makedirs(os.path.join(HERE, "_build"), exist_ok=True)
B, Vector, origin, paint_top, lc = ns["B"], ns["Vector"], ns["origin"], ns["paint_top"], ns["lc"]
import bpy

GLASS_TINT = "#BFE6FF"      # light blue shell (Transparency ~0.55 in game): lip, base, shoulders
WALL_TINT = "#E8F5FF"       # paler wall over the juice: light blue is near orange's complement and greys it


def tint_wall(b, z0, z1):
    """Repaint the lathe faces between z0 and z1 (the wall the juice is seen through) with WALL_TINT."""
    i = b._ix(WALL_TINT)
    for f in b.bm.faces:
        zc = sum(v.co.z for v in f.verts) / len(f.verts)
        if z0 < zc < z1: f[b.cid] = i
LIQ = "#D6D6D6"             # near-white; the game tints it per drink


def clearance(inner, liq, steps, floor, base):
    """Self-check: every liquid vertex sits inside the lathe's inner wall (faceted chord) and above its floor, at full,
    half and 2 % fill (the game scales the liquid on Z from its base). inner = [(r, z)] of the inner wall, z strictly
    monotonic. Returns the smallest radial margin."""
    pts = sorted(inner, key=lambda p: p[1])
    def r_at(z):
        for (r0, z0), (r1, z1) in zip(pts, pts[1:]):
            if z0 <= z <= z1:
                return r0 + (r1 - r0) * (z - z0) / (z1 - z0)
        raise AssertionError(f"liquid z {z:.3f} outside the inner wall")
    k = math.cos(math.pi / steps)
    worst = 1e9
    for f in (1.0, 0.5, 0.02):
        for v in liq.data.vertices:
            z = base + (v.co.z - base) * f
            assert z > floor, f"liquid below the floor at z {z:.3f}"
            worst = min(worst, r_at(z) * k - math.hypot(v.co.x, v.co.y))
    assert worst > 0.002, f"liquid pokes through the inner wall (margin {worst:.4f})"
    return worst


# ------------------------------------------------------------------ glass
def m_glass(c):
    S = 32
    ro = lambda z: 0.447 + 0.077 * (z - 0.045) / 1.355          # outer wall: 0.447 at the foot -> 0.524 under the lip
    ri = lambda z: 0.43 + 0.05 * (z - 0.22) / 1.22              # inner wall: clears the r 0.42 liquid everywhere
    inner = [(0.482, 1.46), (ri(1.40), 1.40), (ri(0.80), 0.80), (0.43, 0.22), (0.426, 0.198)]
    prof = ([(0, 0), (0.405, 0), (0.437, 0.012), (0.447, 0.045), (ro(0.70), 0.70), (0.524, 1.40),
             (0.53, 1.425), (0.53, 1.458), (0.521, 1.477), (0.505, 1.48), (0.489, 1.477)]
            + inner + [(0.40, 0.195), (0, 0.195)])
    g = B("Glass", light=False)
    g.lathe(prof, GLASS_TINT, steps=S)
    tint_wall(g, 0.30, 1.36)
    glass = g.obj(c)
    L = B("Liquid", w=0.04, seg=2, light=False)
    L.cyl(0.42, 0.42, 1.16, LIQ, loc=(0, 0, 0.205), seg=32)
    liq = L.obj(c)
    margin = clearance(inner, liq, S, 0.195, 0.205)
    paint_top(liq, "#FFFFFF")
    origin(liq, (0, 0, 0.205))
    # Trim (opaque): frosted puck in the thick clear base, white lip ring, gold star near the top on the camera side.
    t = B("Trim", w=0.02, seg=1, light=False)
    t.cyl(0.415, 0.425, 0.15, "#D2EEFF", loc=(0, 0, 0.028), seg=32)
    ns["torus"](t, 0.515, 0.024, "#F7FCFF", loc=(0, 0, 1.452), n=28, m=6)
    phi, zs = 30.0, 1.27
    rs = ro(zs) + 0.012
    # Built axis-aligned (B clamps the bevel by the world bbox, which a turned star would fool), then turned onto
    # the tapered wall: 3.3 deg down for the taper, phi round Z.
    before = set(t.bm.faces)
    t.star(0.10, 0.047, 0.045, "#FFC21A", rot=(90, 0, 0))
    vs = list({v for f in t.bm.faces if f not in before for v in f.verts})
    ns["bmesh"].ops.transform(t.bm, verts=vs, matrix=ns["M"]((rs * math.sin(math.radians(phi)),
                              -rs * math.cos(math.radians(phi)), zs), (3.3, 0, phi)))
    trim = t.obj(c)
    return [glass, liq, trim], dict(
        cls={"Glass": "small", "Liquid": "small", "Trim": "small"}, cap=2500,
        sym={"Glass": "X", "Liquid": "X", "Trim": None}, xray=True,
        pivot="Glass: bottom centre. Liquid: centre of its base, 0.205 above the glass bottom. Trim shares the glass "
              "bottom centre (opaque, no collision).",
        notes=f"Variant A tumbler: outer wall tapers 0.447 -> 0.53 (max the r 0.42 liquid allows; inner margin "
              f"{margin:.3f}), thick clear base with a frosted puck, rolled lip bead + white lip ring, gold star at "
              f"z 1.27 on the -Y side 30 deg toward +X.")


# ------------------------------------------------------------------ bottle
def m_bottle(c):
    S = 24
    G = (0, 0, 0.62)
    sh_o = [(0.27 + 0.33 * math.cos(math.radians(a)), 1.12 + 0.42 * math.sin(math.radians(a))) for a in (20, 40, 60, 78)]
    sh_i = [(0.235 + 0.33 * math.cos(math.radians(a)), 1.12 + 0.385 * math.sin(math.radians(a))) for a in (78, 60, 40, 20)]
    inner = ([(0.205, 2.0), (0.20, 1.98), (0.20, 1.62), (0.215, 1.56)] + sh_i
             + [(0.565, 1.12), (0.565, 0.19), (0.562, 0.15), (0.545, 0.118), (0.50, 0.105)])
    prof = ([(0, 0), (0.40, 0), (0.52, 0.02), (0.58, 0.07), (0.60, 0.15), (0.60, 1.12)] + sh_o
            + [(0.27, 1.54), (0.25, 1.58), (0.25, 1.98), (0.235, 2.0)] + inner + [(0, 0.105)])
    b = B("Bottle", light=False)
    b.lathe(prof, GLASS_TINT, steps=S)
    tint_wall(b, 0.20, 1.13)
    bottle = b.obj(c)
    L = B("Liquid", w=0.05, seg=2, light=False)
    L.cyl(0.535, 0.535, 1.0, LIQ, loc=(0, 0, 0.12), seg=28)
    liq = L.obj(c)
    margin = clearance(inner, liq, S, 0.105, 0.12)
    paint_top(liq, "#FFFFFF")
    # Cap (opaque): pale collar ring, red cap with 16 grip ribs and a lighter top disc.
    k = B("Cap", w=0.03, seg=1, light=False)
    k.cyl(0.37, 0.37, 0.07, "#BDE6FF", loc=(0, 0, 1.67), seg=24, w=0.025, bseg=1)       # collar 1.67-1.74
    k.cyl(0.325, 0.325, 0.32, "#F0283A", loc=(0, 0, 1.76), seg=24, w=0.04, bseg=2)      # cap 1.76-2.08
    k.cyl(0.27, 0.26, 0.03, "#FF6670", loc=(0, 0, 2.075), seg=24, w=0.012, bseg=1)      # top disc to 2.105
    for j in range(16):
        a = 360 * j / 16
        k.box((0.05, 0.05, 0.26), "#D01C2E", loc=(0.33 * math.cos(math.radians(a)), 0.33 * math.sin(math.radians(a)), 1.915),
              rot=(0, 0, a), w=0, seg=0)
    cap = k.obj(c)
    # Label: yellow side panels with red stripes on +-X (sheet w8 column 2), so the juice shows through the front.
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
        panel(a - 60, a + 60, 0.603, 0.622, 0.42, 0.96, "#FFD12E")          # yellow band
        panel(a - 62, a + 62, 0.606, 0.634, 0.90, 0.99, "#EE2436")          # red stripe, top
        panel(a - 62, a + 62, 0.606, 0.634, 0.39, 0.48, "#EE2436")          # red stripe, bottom
    label = lb.obj(c, smooth=False)
    for o in (bottle, cap, label):
        origin(o, G)
    origin(liq, (0, 0, 0.12))
    for o in (bottle, cap, label, liq):
        o.location -= Vector(G)
    return [bottle, cap, liq, label], dict(
        cls={"Bottle": "small", "Cap": "small", "Liquid": "small", "Label": "small"}, cap=3000, sym="X", xray=True,
        pivot="Grip 0.62 above the bottle bottom; Bottle, Cap and Label share it. Bottle bbox z 0-2.0. "
              "Liquid base 0.50 below the grip.",
        notes=f"Variant A juice bottle: straight body r 0.60, round shoulders into a r 0.25 neck (spout at 2.0), "
              f"opaque pale collar + red 16-rib cap in Cap, yellow/red side-panel Label on +-X (inner margin {margin:.3f}).")


# ------------------------------------------------------------------ table
def m_table(c):
    """Blender +Y = sitters' side: below z 3.05 only the legs exist between y 1.5 and 2.75."""
    t = B("DuelTable", w=0.08, seg=2); dv = B("Divider", w=0.08, seg=2)
    BORDER, TOP, LEG, APRON = "#E86410", "#FFA82E", "#C8611F", "#B0521B"
    ORANGE, PINK = "#FF7A00", "#FF3D8B"
    t.box((10.5, 5.5, 0.46), BORDER, loc=(0, 0, 3.29), w=0.15, seg=2)           # border slab 3.06-3.52
    t.box((8.66, 4.9, 0.14), TOP, loc=(0, 0, 3.53), w=0.05, seg=2)              # lighter inset top, top 3.60
    for sx, col in ((-1, ORANGE), (1, PINK)):                                    # player stripes (lane -X orange)
        t.box((0.6, 4.9, 0.14), col, loc=(sx * 4.65, 0, 3.53), w=0.05, seg=2)    # gap 0.02 to the top: no z-fight
    for x in (-4.4, 4.4):
        for y in (-1.9, 1.9):
            t.box((0.9, 0.9, 3.15), LEG, loc=(x, y, 1.575), w=0.1, seg=2)       # chunky legs, into the slab
        t.box((0.3, 2.94, 0.45), APRON, loc=(x, 0, 2.875), w=0.05, seg=1)       # end apron, stops at y 1.47
    t.box((7.94, 0.3, 0.45), APRON, loc=(0, -2.1, 2.875), w=0.05, seg=1)        # front apron (camera side)
    dv.box((0.48, 4.8, 0.42), "#A9551F", loc=(0, 0, 3.81))                       # wooden bar 3.60-4.02
    dv.box((0.56, 4.86, 0.10), "#DB8A44", loc=(0, 0, 4.05), w=0.035, seg=1)      # lighter cap, top 4.10
    tab = t.obj(c); div = dv.obj(c)
    return [tab, div], dict(cls={"DuelTable": "medium", "Divider": "small"}, cap=3000,
        sym={"DuelTable": None, "Divider": "X"},
        pivot="Bottom centre (floor), both parts. Top surface z 3.60.",
        notes="Variant A table: darker orange border slab 10.5 x 5.5 (underside 3.06), lighter raised top, orange "
              "stripe at -X and pink at +X, front + end aprons (end aprons stop at y 1.47 for knee room), 0.9 square "
              "legs at x +-4.4 y +-1.9, wooden divider 0.56 wide 0.50 tall.")


ns["MODELS"] = {"glass": m_glass, "bottle": m_bottle, "table": m_table}
ns["ONLY"] = None
stats = ns["run"]()


# ------------------------------------------------------------------ review renders
def lin(h):
    return tuple(((x + 0.055) / 1.055) ** 2.4 if x > 0.04045 else x / 12.92 for x in lc.hex_rgb(h)) + (1.0,)


sc = bpy.context.scene
for o in sc.objects:
    o.hide_render = True
shot = bpy.data.collections.new("PoL_Shot"); sc.collection.children.link(shot)
OFF = {"glass": Vector((0, 0, 0)), "bottle": Vector((14, 0, 0)), "table": Vector((28, 0, 0))}


def place(name, at, shell_alpha=None, juice=None, fill=1.0):
    out = []
    for o in bpy.data.collections["PoL_" + name].objects:
        n = o.copy(); n.data = o.data.copy(); shot.objects.link(n); n.hide_render = False
        n.location = o.location - OFF[name] + Vector(at)
        part = o.name.split("__")[-1]
        mat = o.data.materials[0].copy(); n.data.materials[0] = mat
        bs = next(x for x in mat.node_tree.nodes if x.type == "BSDF_PRINCIPLED")
        if part in ("Glass", "Bottle") and shell_alpha is not None:
            bs.inputs["Alpha"].default_value = shell_alpha; bs.inputs["Roughness"].default_value = 0.35
            bs.inputs["Specular IOR Level"].default_value = 0.3     # SmoothPlastic-like: little sky glare over the juice
            try: mat.surface_render_method = "BLENDED"
            except Exception: mat.blend_method = "BLEND"
            n.visible_shadow = False                 # else the shell shadows the juice inside to a dull grey
            mat.use_transparency_overlap = False     # one layer, like a single-sided Roblox MeshPart
        if part == "Liquid" and juice:
            for l in list(mat.node_tree.links):
                if l.to_socket == bs.inputs["Base Color"]: mat.node_tree.links.remove(l)
            bs.inputs["Base Color"].default_value = (*juice, 1); bs.inputs["Roughness"].default_value = 0.3
            n.scale.z = fill
        out.append(n)
    return out


ORANGE_J, BERRY_J = (1.0, 0.33, 0.0), (0.85, 0.1, 0.45)
place("table", (0, 0, 0))
place("glass", (-2.5, 0.2, 3.6), 0.45, ORANGE_J, 0.70)
place("bottle", (-3.7, 0.8, 3.6 + 0.62), 0.45, ORANGE_J, 0.60)
place("glass", (2.5, 0.2, 3.6), 0.45, BERRY_J, 0.45)
place("bottle", (3.7, 0.8, 3.6 + 0.62), 0.45, BERRY_J, 0.80)

chair = os.path.join(REPO_MODELS, "glb", "chair_default.glb")
for x in (-2.5, 2.5):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=chair)
    new = [o for o in bpy.data.objects if o not in before]
    for o in new:
        for cl in list(o.users_collection): cl.objects.unlink(o)
        shot.objects.link(o); o.hide_render = False
        if o.parent is None: o.location = (x, 3.6, 0)

bpy.ops.mesh.primitive_plane_add(size=400, location=(0, 0, 0))
ground = bpy.context.active_object
for cl in list(ground.users_collection): cl.objects.unlink(ground)
shot.objects.link(ground); ground.hide_render = False
gm = bpy.data.materials.new("PoL_Grass"); gm.use_nodes = True
gb = next(x for x in gm.node_tree.nodes if x.type == "BSDF_PRINCIPLED")
gb.inputs["Base Color"].default_value = lin("#4ACA46"); gb.inputs["Roughness"].default_value = 0.9
ground.data.materials.append(gm)

for eng in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT"):
    try: sc.render.engine = eng; break
    except TypeError: pass
try: sc.eevee.taa_render_samples = 64
except Exception: pass
sc.render.film_transparent = False
try: sc.view_settings.view_transform = "Standard"
except TypeError: pass
w = sc.world or bpy.data.worlds.new("PoL_World"); sc.world = w; w.use_nodes = True
bg = next(x for x in w.node_tree.nodes if x.type == "BACKGROUND")
bg.inputs[0].default_value = lin("#8CCBFF"); bg.inputs[1].default_value = 0.85
sd = bpy.data.lights.new("PoL_ShotSun", "SUN"); sd.energy = 2.8; sd.color = (1.0, 0.94, 0.84); sd.angle = math.radians(8)
sun = bpy.data.objects.new("PoL_ShotSun", sd); shot.objects.link(sun)
sun.rotation_euler = ns["Euler"]((math.radians(40), math.radians(-12), math.radians(25)))
cd = bpy.data.cameras.new("PoL_ShotCam"); cam = bpy.data.objects.new("PoL_ShotCam", cd); shot.objects.link(cam)
sc.camera = cam


def shoot(path, loc, look, lens, w_px, h_px):
    cam.location = Vector(loc); cd.lens = lens
    cam.rotation_euler = (Vector(look) - cam.location).to_track_quat("-Z", "Y").to_euler()
    sc.render.resolution_x, sc.render.resolution_y, sc.render.resolution_percentage = w_px, h_px, 100
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)


shoot(os.path.join(HERE, "review", "scene_game.png"), (0, -9.5, 12.1), (0, 2.0, 4.3), 35, 1280, 720)
look = Vector((-3.1, 0.5, 4.75)); d = (Vector((0, -9.5, 12.1)) - Vector((0, 2.0, 4.3))).normalized()
shoot(os.path.join(HERE, "review", "closeup.png"), look + d * 6.0, look, 50, 1024, 512)
print("VARIANT_A_DONE", {k: (v["tris"], v["passed"], v["fails"]) for k, v in stats.items()})
