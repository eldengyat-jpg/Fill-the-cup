"""Pour or Lose! [1v1] - glass, bottle and duel table v6: variant E (blind-judge winner, owner pick 2026-12-08) plus fixes.

Fixes from the blind review: cap 15 % smaller, lighter shell tint (juice reads truer), plank seams and bold orange/pink
player halves on the table top (orange at Blender +X = Roblox -X = lane 1), bottle placed 1.5 out from the glass.

Glass and bottle at the concept sheet scale (assets/ui/sheets/world/w8_bottle_and_glass.webp): glass 2.0 tall x 1.4
wide, bottle 2.78 tall (with cap) x 1.3 wide. This BREAKS the glass/bottle size contract on purpose (see notes.md for
the new liquid numbers the scripts would need). The table keeps the normal contract (top 3.6, 10.5 x 5.5, knee room).

Run headless:  blender -b --factory-startup --python build.py
"""
import os, sys, math

HERE = os.path.dirname(os.path.abspath(globals().get("__file__")))
MODELS_DIR = os.path.dirname(HERE)
LIB = os.path.join(MODELS_DIR, "_build", "build_models.py")
ns = {"__name__": "pol_lib", "__file__": LIB}
exec(compile(open(LIB, encoding="utf-8").read(), LIB, "exec"), ns)
ns["ROOT"] = MODELS_DIR
ns["REVIEW"] = os.path.join(HERE, "review")
B, Vector, origin, paint_top = ns["B"], ns["Vector"], ns["origin"], ns["paint_top"]
import bpy

GLASS_TINT, FROST, RIM = "#DDF2FF", "#E3F5FF", "#F4FBFF"
LIQ = "#D6D6D6"

# ---- glass (2.0 tall, rim r 0.70, base r 0.53: clearly tapered, thick base)
G_OUT = [(0, 0), (0.47, 0), (0.51, 0.015), (0.527, 0.05), (0.532, 0.12), (0.688, 1.92), (0.70, 1.955), (0.692, 1.985),
         (0.672, 2.0)]
G_IN = [(0, 0.28), (0.40, 0.28), (0.46, 0.29), (0.475, 0.315), (0.48, 0.36), (0.632, 1.90), (0.645, 1.96), (0.655, 1.99)]
G_STEPS, G_LIQ_R, G_LIQ_BASE, G_LIQ_FULL = 32, 0.45, 0.30, 1.56

# ---- bottle (shell 0 to 2.55 = spout, r 0.65; cap to 2.78)
B_OUT = [(0, 0), (0.48, 0), (0.60, 0.03), (0.645, 0.10), (0.65, 0.22), (0.65, 1.55), (0.64, 1.68), (0.60, 1.82),
         (0.53, 1.95), (0.43, 2.06), (0.34, 2.13), (0.30, 2.17), (0.30, 2.20), (0.38, 2.21), (0.39, 2.25), (0.38, 2.29),
         (0.30, 2.30), (0.30, 2.52), (0.285, 2.55)]
B_IN = [(0, 0.16), (0.54, 0.165), (0.585, 0.19), (0.60, 0.24), (0.60, 1.55), (0.595, 1.68), (0.56, 1.81), (0.49, 1.94),
        (0.39, 2.05), (0.30, 2.12), (0.265, 2.17), (0.25, 2.30), (0.245, 2.53), (0.25, 2.55)]
B_STEPS, B_LIQ_R, B_LIQ_BASE, B_LIQ_FULL, GRIP = 24, 0.575, 0.25, 1.37, 0.80


def inner_r(prof, z):
    for (r0, z0), (r1, z1) in zip(prof, prof[1:]):
        if z0 <= z <= z1 and z1 > z0:
            return r0 + (r1 - r0) * (z - z0) / (z1 - z0)
    raise ValueError(z)


def check_liquid(name, prof, steps, r, base, full):
    """Self-check: the straight liquid cylinder clears the (faceted) inner wall at every height."""
    assert base > prof[0][1], f"{name}: liquid base below the inner floor"
    worst = min(inner_r(prof, base + full * k / 200) * math.cos(math.pi / steps) - r for k in range(201))
    assert worst > 0.005, f"{name}: liquid hits the inner wall (clearance {worst:.4f})"
    print(f"{name}: liquid wall clearance min {worst:.3f}")


check_liquid("glass", G_IN, G_STEPS, G_LIQ_R, G_LIQ_BASE, G_LIQ_FULL)
check_liquid("bottle", B_IN, B_STEPS, B_LIQ_R, B_LIQ_BASE, B_LIQ_FULL)


def m_glass(c):
    g = B("Glass", light=False)
    g.lathe(G_OUT + G_IN[::-1], GLASS_TINT, steps=G_STEPS)
    glass = g.obj(c)
    t = B("Trim", w=0.015, seg=1, light=False)
    t.cyl(0.49, 0.48, 0.20, FROST, loc=(0, 0, 0.04), seg=32, w=0.02, bseg=1)       # frosted puck in the thick base
    ns["torus"](t, 0.684, 0.03, RIM, loc=(0, 0, 1.965), n=32, m=8)                 # rolled rim ring
    # Gold star at the 100 % line. Built facing -Y then swung 26 deg round Z: star() with a Z rotation bevels into
    # degenerate faces (gate A5/A17), so the turn happens after the bevel.
    before = set(t.bm.verts)
    t.star(0.13, 0.06, 0.05, "#FFC93C", loc=(0, -0.69, 1.80), rot=(90, 0, 0))
    ns["bmesh"].ops.rotate(t.bm, verts=list(set(t.bm.verts) - before), cent=(0, 0, 0),
                           matrix=ns["Matrix"].Rotation(math.radians(26), 3, "Z"))
    trim = t.obj(c)
    L = B("Liquid", w=0.04, seg=2, light=False)
    L.cyl(G_LIQ_R, G_LIQ_R, G_LIQ_FULL, LIQ, loc=(0, 0, G_LIQ_BASE), seg=32)
    liq = L.obj(c)
    paint_top(liq, "#FFFFFF")
    origin(liq, (0, 0, G_LIQ_BASE))
    return [glass, liq, trim], dict(
        cls={"Glass": "small", "Liquid": "small", "Trim": "small"}, cap=2500,
        sym={"Glass": "X", "Liquid": "X", "Trim": None}, xray=True,
        pivot="Glass: bottom centre (bbox 1.40 x 1.40 x 2.00, centre 1.00 up). Liquid: centre of its base, 0.30 above "
              "the glass bottom = Glass.Position.Y - 0.70. Trim shares the glass bottom centre.",
        notes="Variant E concept-scale tumbler: rim r 0.70, height 2.0, base r 0.53, thick base with frosted puck, "
              "rolled rim ring, gold star at the 100 % line. Liquid r 0.45, base 0.30, full 1.56. BREAKS the size contract.")


def m_bottle(c):
    G = (0, 0, GRIP)
    b = B("Bottle", light=False)
    b.lathe(B_OUT + B_IN[::-1], GLASS_TINT, steps=B_STEPS)
    bottle = b.obj(c)
    k = B("Cap", w=0.03, seg=1, light=False)
    k.cyl(0.34, 0.335, 0.31, "#F2353D", loc=(0, 0, 2.38), seg=24, w=0.04, bseg=2)     # screw cap 2.38-2.69
    k.cyl(0.28, 0.275, 0.035, "#FF6B6B", loc=(0, 0, 2.685), seg=24, w=0.012, bseg=1)  # lighter top disc to 2.72
    for j in range(12):                                                               # grip ribs
        a = math.radians(360 * j / 12)
        k.box((0.045, 0.05, 0.24), "#D92A32", loc=(0.34 * math.cos(a), 0.34 * math.sin(a), 2.535),
              rot=(0, 0, math.degrees(a)), w=0, seg=0)
    cap = k.obj(c)
    lb = B("Label", w=0, seg=0, light=False)

    def panel(a0, a1, r0, r1, z0, z1, col, n=8):
        bm = lb.bm
        before = set(bm.faces)
        rings = [[[bm.verts.new((r * math.cos(math.radians(a0 + (a1 - a0) * i / n)),
                                  r * math.sin(math.radians(a0 + (a1 - a0) * i / n)), z)) for i in range(n + 1)]
                  for z in (z0, z1)] for r in (r0, r1)]
        (ib, it), (ob, ot) = rings
        for i in range(n):
            bm.faces.new((ob[i], ob[i + 1], ot[i + 1], ot[i])); bm.faces.new((ib[i + 1], ib[i], it[i], it[i + 1]))
            bm.faces.new((ib[i], ib[i + 1], ob[i + 1], ob[i])); bm.faces.new((it[i + 1], it[i], ot[i], ot[i + 1]))
        bm.faces.new((ib[0], ob[0], ot[0], it[0])); bm.faces.new((ob[n], ib[n], it[n], ot[n]))
        idx = lb._ix(col)
        for f in set(bm.faces) - before: f[lb.cid] = idx
    for a in (0, 180):          # side panels on +-X: the level shows through the front and back windows
        panel(a - 60, a + 60, 0.658, 0.682, 0.58, 1.34, "#FFD23A")
        panel(a - 60, a + 60, 0.658, 0.694, 1.30, 1.42, "#E8243A")
        panel(a - 60, a + 60, 0.658, 0.694, 0.50, 0.62, "#E8243A")
    label = lb.obj(c, smooth=False)
    L = B("Liquid", w=0.05, seg=2, light=False)
    L.cyl(B_LIQ_R, B_LIQ_R, B_LIQ_FULL, LIQ, loc=(0, 0, B_LIQ_BASE), seg=32)
    liq = L.obj(c)
    paint_top(liq, "#FFFFFF")
    for o in (bottle, cap, label):
        origin(o, G)
    origin(liq, (0, 0, B_LIQ_BASE))
    for o in (bottle, cap, label, liq):
        o.location -= Vector(G)
    return [bottle, cap, liq, label], dict(
        cls={"Bottle": "small", "Cap": "small", "Liquid": "small", "Label": "small"}, cap=3000, sym="X", xray=True,
        pivot="Grip 0.80 above the bottle bottom; Bottle, Cap and Label share it. Bottle part bbox z 0-2.55 (centre "
              "1.275): grip = Bottle.Position - 0.475. Liquid base 0.55 below the grip.",
        notes="Variant E concept-scale juice bottle: r 0.65, shell 2.55 (spout), cap to 2.78, collar ring, red ribbed "
              "cap, yellow/red side-panel label. Liquid r 0.575, base 0.25, full 1.37. BREAKS the size contract.")


def m_table(c):
    """Chunky orange concept-sheet table: thick dark-orange slab, raised light inset top, a player stripe at each end
    (orange at +X = Roblox lane 1, berry at -X), brown tapered legs with feet, wooden divider bar."""
    t = B("DuelTable", w=0.08, seg=2); dv = B("Divider", w=0.1, seg=2)
    BORDER, TOP, APRON, LEG, FOOT = "#E8731E", "#FFB347", "#B8622A", "#B8662A", "#7E431C"
    t.box((10.5, 5.5, 0.43), BORDER, loc=(0, 0, 3.265), w=0.16, seg=2)            # slab z 3.05-3.48
    # Inset top 3.46-3.60: two player halves (orange at +X = Roblox lane 1, berry at -X), three planks each.
    for sx, cols in ((1, ("#FFAE42", "#FFA236")), (-1, ("#FF7FBE", "#FF6FB3"))):
        for j, y in enumerate((-1.645, 0.0, 1.645)):
            t.box((3.95, 1.57, 0.14), cols[j % 2], loc=(sx * 2.275, y, 3.53), w=0.05, seg=1)
    for sx, col in ((1, "#FF6A00"), (-1, "#FF3F86")):
        t.box((0.65, 4.9, 0.14), col, loc=(sx * 4.625, 0, 3.53), w=0.05, seg=1)   # player stripe, top 3.60
    t.box((9.6, 0.3, 0.4), APRON, loc=(0, -2.45, 2.85), w=0.06, seg=1)           # front apron (camera side only)
    for sx in (-1, 1):
        t.box((0.3, 2.8, 0.4), APRON, loc=(sx * 4.75, 0, 2.85), w=0.06, seg=1)   # end aprons, stop at y +-1.4
    for x in (-4.4, 4.4):
        for y in (-1.9, 1.9):
            t.box((1.0, 1.0, 2.83), LEG, loc=(x, y, 1.635), taper=1.12, w=0.1, seg=2)   # legs 0.22-3.05
            t.box((1.2, 1.2, 0.22), FOOT, loc=(x, y, 0.11), w=0.06, seg=1)             # feet
        t.box((0.4, 2.8, 0.4), APRON, loc=(x, 0, 0.8), w=0.06, seg=1)                   # side stretchers
    dv.box((0.5, 4.9, 0.42), "#9C5222", loc=(0, 0, 3.81))                        # divider bar 3.60-4.02
    dv.box((0.38, 4.76, 0.1), "#D9833A", loc=(0, 0, 4.07), w=0.04, seg=1)        # lighter cap, top 4.12
    tab = t.obj(c); div = dv.obj(c)
    # Self-check the table contract.
    vs = [v.co for v in tab.data.vertices]
    top = max(v.z for v in vs)
    assert abs(top - 3.6) < 1e-4, f"table top {top}"
    dx, dy = max(v.x for v in vs) - min(v.x for v in vs), max(v.y for v in vs) - min(v.y for v in vs)
    assert abs(dx - 10.5) < 1e-3 and abs(dy - 5.5) < 1e-3, (dx, dy)
    bad = [v for v in vs if v.z < 3.05 - 1e-4 and 1.5 <= v.y <= 2.75 and abs(abs(v.x) - 4.4) > 0.62]
    assert not bad, f"knee room blocked by {len(bad)} verts, e.g. {bad[0]}"
    dvs = [v.co for v in div.data.vertices]
    assert max(v.z for v in dvs) - 3.6 <= 0.6 and max(abs(v.x) for v in dvs) <= 0.3
    print("table contract OK: top 3.600, 10.5 x 5.5, knee room clear, divider in limits")
    return [tab, div], dict(cls={"DuelTable": "medium", "Divider": "small"}, cap=3000,
        sym={"DuelTable": None, "Divider": "X"},
        pivot="Bottom centre (floor), both parts. Top = Position.Y + 1.80.",
        notes="Variant E chunky orange table: slab 3.05-3.48, raised inset top to 3.60, plank halves and end stripes (orange +X, "
              "berry -X), front and short end aprons only, legs at X +-4.4, divider bar 0.52 tall at X = 0.")


ns["MODELS"] = {"glass": m_glass, "bottle": m_bottle, "table": m_table}
ns["ONLY"] = None
os.makedirs(os.path.join(HERE, "_build"), exist_ok=True)
stats = ns["run"]()


# ------------------------------------------------------------------ review scene
def lin(h):
    return tuple(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in ns["lc"].hex_rgb(h)) + (1,)


def mat(name, rgba, rough=0.6):
    m = bpy.data.materials.new(name); m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = rgba; b.inputs["Roughness"].default_value = rough
    return m


sc = bpy.context.scene
for o in sc.objects: o.hide_render = True
SC = bpy.data.collections.new("E_Scene"); sc.collection.children.link(SC)
shell_mats = {}


def place(name, main, loc, fill=None, juice=None):
    objs = list(bpy.data.collections["PoL_" + name].objects)
    m0 = next(o for o in objs if o.name.endswith("__" + main))
    for o in objs:
        n = o.copy(); n.data = o.data.copy(); SC.objects.link(n); n.hide_render = False
        n.location = Vector(loc) + (o.location - m0.location)
        if o.name.endswith("__Liquid"):
            n.scale.z = fill; n.data.materials[0] = mat("Juice", juice + (1,), 0.3)
        elif o.name.endswith("__Glass") or o.name.endswith("__Bottle"):
            if name not in shell_mats:
                gm = o.data.materials[0].copy()
                bs = next(x for x in gm.node_tree.nodes if x.type == "BSDF_PRINCIPLED")
                bs.inputs["Alpha"].default_value = 0.45; bs.inputs["Roughness"].default_value = 0.2
                try: gm.surface_render_method = "BLENDED"
                except Exception: gm.blend_method = "BLEND"
                gm.use_backface_culling = True     # one wall layer in front of the juice, like a Roblox MeshPart
                shell_mats[name] = gm
            n.data.materials[0] = shell_mats[name]
            n.visible_shadow = False           # EEVEE shadows a blended shell as solid and turns the juice grey
        elif o.name.endswith("__Trim"):
            n.visible_shadow = False           # Studio: CastShadow off on the glass set (stray ring on the table)


GLASS_R, BOTTLE_R = 0.70, 0.65
lanes = []
for sx, juice, gf, bf in ((1, (1.0, 0.33, 0.0), 0.70, 0.60), (-1, (0.85, 0.1, 0.45), 0.45, 0.80)):
    gx, bx = sx * 2.5, sx * 4.0
    clear = math.hypot(bx - gx, 0.8 - 0.2) - GLASS_R - BOTTLE_R
    if clear < 0.1:                     # bigger props would touch at the brief's spot: move the bottle out
        print(f"bottle at x {bx:+.1f} clears the glass by {clear:.3f} studs: moving it to {sx * 3.9:+.1f}")
        bx = sx * 3.9; clear = math.hypot(bx - gx, 0.6) - GLASS_R - BOTTLE_R
    print(f"lane {gx:+.1f}: bottle x {bx:+.1f}, footprint clearance {clear:.3f}")
    assert clear > 0.1
    lanes.append((gx, bx))
    place("glass", "Glass", (gx, 0.2, 3.6), gf, juice)
    place("bottle", "Bottle", (bx, 0.8, 3.6 + GRIP), bf, juice)
place("table", "DuelTable", (0, 0, 0))

for x in (-2.5, 2.5):                   # R15-sized default chair behind each lane, facing -Y (the table)
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(MODELS_DIR, "glb", "chair_default.glb"))
    new = [o for o in bpy.data.objects if o not in before]
    root = bpy.data.objects.new("Chair", None); SC.objects.link(root); root.location = (x, 3.6, 0)
    for o in new:
        for cl in list(o.users_collection): cl.objects.unlink(o)
        SC.objects.link(o); o.hide_render = False
        if o.parent is None: o.parent = root

bpy.ops.mesh.primitive_plane_add(size=400, location=(0, 0, 0))
ground = bpy.context.active_object
for cl in list(ground.users_collection): cl.objects.unlink(ground)
SC.objects.link(ground); ground.data.materials.append(mat("Grass", lin("#4ACA46"), 0.9))

w = sc.world; w.use_nodes = True
bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
bg.inputs[0].default_value = (0.42, 0.68, 1.0, 1); bg.inputs[1].default_value = 1.0
sd = bpy.data.lights.new("E_Sun", "SUN"); sd.energy = 3.2; sd.angle = math.radians(8); sd.color = (1.0, 0.92, 0.80)
sun = bpy.data.objects.new("E_Sun", sd); SC.objects.link(sun)
sun.rotation_euler = (math.radians(40), 0, math.radians(-30))
for eng in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE"):
    try: sc.render.engine = eng; break
    except TypeError: pass
try: sc.eevee.taa_render_samples = 64
except Exception: pass
sc.render.film_transparent = False
try: sc.view_settings.view_transform = "Standard"
except TypeError: pass
cd = bpy.data.cameras.new("E_Cam"); cam = bpy.data.objects.new("E_Cam", cd); SC.objects.link(cam); sc.camera = cam


def shot(path, loc, target, lens, rx, ry):
    cd.lens = lens; cam.location = Vector(loc)
    cam.rotation_euler = (Vector(target) - cam.location).to_track_quat("-Z", "Y").to_euler()
    sc.render.resolution_x, sc.render.resolution_y, sc.render.resolution_percentage = rx, ry, 100
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)


REV = ns["REVIEW"]
shot(os.path.join(REV, "scene_game.png"), (0, -9.5, 12.1), (0, 2.0, 4.3), 35, 1280, 720)
gx, bx = lanes[0]
tgt = Vector(((gx + bx) / 2, 0.5, 5.0))
shot(os.path.join(REV, "closeup.png"), tgt + Vector((0, -11.5, 7.8)).normalized() * 10.0, tgt, 50, 1024, 512)
print("E done", {k: (v["tris"], v["passed"], v["fails"]) for k, v in stats.items()})
