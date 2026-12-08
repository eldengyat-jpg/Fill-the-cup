# Shop / HUD icon renders (Blender 5.x, scene PoL_Icons). exec() this, then call render_drink(...).
import bpy, math
from mathutils import Vector
sc = bpy.data.scenes["PoL_Icons"]
OUT = "C:/Users/Administrator/Documents/SLOP GAME FILL UP THE CUP/assets/ui/icons/"

def lin(h):
    h = h.lstrip("#"); c = [int(h[i:i+2], 16) / 255 for i in (0, 2, 4)]
    return tuple(((x + 0.055) / 1.055) ** 2.4 if x > 0.04045 else x / 12.92 for x in c)

def mat(name, color, rough=0.35, alpha=1.0, emit=0.0):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (*color, 1); b.inputs["Roughness"].default_value = rough
    b.inputs["Alpha"].default_value = alpha
    b.inputs["Emission Color"].default_value = (*color, 1); b.inputs["Emission Strength"].default_value = emit
    m.surface_render_method = "BLENDED" if alpha < 1 else "DITHERED"
    return m

def coll(name):
    c = bpy.data.collections.get(name) or bpy.data.collections.new(name)
    if c.name not in sc.collection.children:
        sc.collection.children.link(c)
    return c

def put(o, c):
    for x in o.users_collection:
        x.objects.unlink(o)
    c.objects.link(o)
    return o

def smooth(o):
    for p in o.data.polygons:
        p.use_smooth = True

def clear(c):
    for o in list(c.objects):
        bpy.data.objects.remove(o, do_unlink=True)

def wheel(gc, rind, flesh, loc=(-0.6, 0.35, 2.55)):
    bpy.ops.mesh.primitive_cylinder_add(vertices=48, radius=0.62, depth=0.14)
    o = put(bpy.context.object, gc); o.name = "Wheel"; smooth(o)
    o.data.materials.append(mat("Rind_" + rind, lin(rind), 0.4, 1, 0.25))
    b = o.modifiers.new("B", "BEVEL"); b.width = 0.05; b.segments = 3
    bpy.ops.mesh.primitive_cylinder_add(vertices=48, radius=0.5, depth=0.16)
    f = put(bpy.context.object, coll("NoLine")); f.parent = o; smooth(f)
    f.data.materials.append(mat("Flesh_" + flesh, lin(flesh), 0.3, 1, 0.3))
    for k in range(4):
        bpy.ops.mesh.primitive_cube_add(size=1)
        s = put(bpy.context.object, coll("NoLine")); s.parent = o
        s.scale = (0.98, 0.035, 0.17); s.rotation_euler = (0, 0, k * math.pi / 4)
        s.data.materials.append(mat("Pith", (0.98, 0.95, 0.85), 0.4, 1, 0.3))
    o.location = loc
    # Face the camera (cylinder axis toward the eye), leaning back a little like it sits on the rim.
    cam = sc.objects["IconCam"].location
    d = (cam - Vector(loc)).normalized()
    d.z += 0.25
    o.rotation_euler = d.normalized().to_track_quat("Z", "Y").to_euler()

def berries(gc, col, pts, r=0.34, stem=False):
    for (x, y, z) in pts:
        bpy.ops.mesh.primitive_uv_sphere_add(segments=32, ring_count=16, radius=r, location=(x, y, z))
        o = put(bpy.context.object, gc); o.name = "Berry"; smooth(o)
        o.data.materials.append(mat("Berry_" + col, lin(col), 0.2, 1, 0.25))
    if stem:
        x, y, z = pts[0]
        cu = bpy.data.curves.new("Stem", "CURVE"); cu.dimensions = "3D"; cu.bevel_depth = 0.04
        sp = cu.splines.new("BEZIER"); sp.bezier_points.add(1)
        a, b = sp.bezier_points
        a.co = (x, y, z + r * 0.85); a.handle_left = (x, y, z); a.handle_right = (x + 0.02, y, z + 0.45)
        b.co = (x + 0.28, y, z + 0.8); b.handle_left = (x + 0.1, y, z + 0.8); b.handle_right = (x + 0.4, y, z + 0.8)
        cu.materials.append(mat("StemM", lin("4E8B2E"), 0.5, 1, 0.2))
        put(bpy.data.objects.new("Stem", cu), gc)

def strawberry(gc, loc=(-0.6, 0.5, 2.55)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=32, ring_count=16, radius=0.36, location=loc)
    o = put(bpy.context.object, gc); smooth(o)
    o.scale = (1, 1, 1.25)
    o.data.materials.append(mat("Berry_E8304A", lin("E8304A"), 0.25, 1, 0.3))
    bpy.ops.mesh.primitive_cone_add(vertices=6, radius1=0.3, radius2=0.0, depth=0.18, location=(loc[0], loc[1], loc[2] + 0.48))
    l = put(bpy.context.object, gc)
    l.data.materials.append(mat("Leaf", lin("3FAE3A"), 0.5, 1, 0.25))

DRINKS = {
    "water": ("2FA8FF", None),
    "tangerine": ("FF8A1E", ("wheel", "F07A12", "FFB347")),
    "grape": ("8E44E0", ("berries", "7B3FD0", [(-0.55, 0.45, 2.62), (-0.85, 0.42, 2.5), (-0.68, 0.7, 2.42)])),
    "blueraz": ("1F5BFF", ("berries", "2E5BEA", [(-0.6, 0.45, 2.6), (-0.86, 0.5, 2.44)])),
    "cherrycola": ("8B1428", ("cherry", "D5142C", [(-0.62, 0.45, 2.58)])),
    "sourapple": ("7CE03A", ("wheel", "4CB52A", "E9F7B0")),
    "peach": ("FFB38A", ("wheel", "F27D52", "FFD1A1")),
    "strawlem": ("FF6F9C", ("strawberry",)),
}

def tidy():
    sh = sc.objects["Shine"]
    sh.hide_render = True
    sh.scale = (0.04, 0.09, 0.5)
    sh.location.z = 1.55
    b = next(n for n in bpy.data.materials["ShineM"].node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Alpha"].default_value = 0.6

def render_drink(id):
    color, garnish = DRINKS[id]
    gc = coll("Garnish"); clear(gc)
    for o in list(coll("NoLine").objects):
        if o.name != "Shine":
            bpy.data.objects.remove(o, do_unlink=True)
    liq = bpy.data.materials["LiquidM"]
    b = next(n for n in liq.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (*lin(color), 1)
    b.inputs["Emission Color"].default_value = (*lin(color), 1)
    if garnish:
        k = garnish[0]
        if k == "wheel":
            wheel(gc, garnish[1], garnish[2])
        elif k == "berries":
            berries(gc, garnish[1], garnish[2])
        elif k == "cherry":
            berries(gc, garnish[1], garnish[2], 0.3, True)
        elif k == "strawberry":
            strawberry(gc)
    sc.render.filepath = OUT + "drink_" + id + ".png"
    bpy.ops.render.render(write_still=True, scene=sc.name)

# ---------------------------------------------------------------- HUD icons (cash, shop)
def hide_cup(hide):
    for n in ("Glass", "Liquid", "Ice0", "Ice1", "Straw"):
        sc.objects[n].hide_render = hide
    for o in coll("Garnish").objects:
        o.hide_render = hide

def rbox(c, name, size, loc, color, bevel=0.12, rot=(0, 0, 0), emit=0.25, rough=0.35):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot)
    o = put(bpy.context.object, c); o.name = name
    o.scale = size
    bpy.ops.object.transform_apply(scale=True)
    b = o.modifiers.new("B", "BEVEL"); b.width = bevel; b.segments = 4
    smooth(o)
    o.data.materials.append(mat(name + "M", lin(color), rough, 1, emit))
    return o

def dollar(c, loc, rot, size, color, depth=0.08):
    cu = bpy.data.curves.new("Dollar", "FONT"); cu.body = "$"; cu.size = size
    cu.align_x = "CENTER"; cu.align_y = "CENTER"; cu.extrude = depth
    try:
        cu.font = bpy.data.fonts.load("C:/Windows/Fonts/arialbd.ttf", check_existing=True)
    except Exception as e:
        print(e)
    o = put(bpy.data.objects.new("Dollar", cu), coll("NoLine"))
    o.location = loc; o.rotation_euler = rot
    cu.materials.append(mat("Dollar_" + color, lin(color), 0.35, 1, 0.3))
    return o

def coin(c, loc, rot, r=0.75):
    bpy.ops.mesh.primitive_cylinder_add(vertices=64, radius=r, depth=0.22, location=loc, rotation=rot)
    o = put(bpy.context.object, c); smooth(o)
    b = o.modifiers.new("B", "BEVEL"); b.width = 0.06; b.segments = 4
    o.data.materials.append(mat("CoinM", lin("FFC21A"), 0.25, 1, 0.35))
    return o

def render_cash():
    c = coll("Hud"); clear(c); hide_cup(True)
    for o in list(coll("NoLine").objects):
        if o.name != "Shine":
            bpy.data.objects.remove(o, do_unlink=True)
    # Three bills, slightly fanned, plus a gold coin in front.
    for k, (z, yaw) in enumerate([(0.0, -8), (0.32, 6), (0.64, -3)]):
        bill = rbox(c, "Bill%d" % k, (3.0, 1.55, 0.3), (-0.2, 0.2, 1.0 + z), "3DBE4C", 0.06, (0, 0, math.radians(yaw)))
        band = rbox(c, "Band%d" % k, (0.55, 1.62, 0.34), (-0.2, 0.2, 1.0 + z), "E8F7D0", 0.04, (0, 0, math.radians(yaw)))
        put(band, coll("NoLine"))
    # Gold coin standing in front, facing the camera, with a $ on its face.
    cam = sc.objects["IconCam"].location
    pos = Vector((0.9, -0.9, 1.35))
    q = (cam - pos).normalized().to_track_quat("Z", "Y")
    co = coin(c, pos, (0, 0, 0), 0.85); co.rotation_euler = q.to_euler()
    face = pos + (cam - pos).normalized() * 0.13
    dl = dollar(c, face, q.to_euler(), 1.1, "9A6400", 0.03)
    sc.render.filepath = OUT + "hud_cash.png"
    bpy.ops.render.render(write_still=True, scene=sc.name)

def render_shop():
    c = coll("Hud"); clear(c); hide_cup(True)
    for o in list(coll("NoLine").objects):
        if o.name != "Shine":
            bpy.data.objects.remove(o, do_unlink=True)
    # Shopping bag with a rope handle and a gold $ tag.
    rbox(c, "Bag", (2.2, 1.2, 2.3), (0, 0, 1.15), "FF4F7B", 0.1)
    rbox(c, "BagTop", (2.26, 1.26, 0.35), (0, 0, 2.2), "E23A66", 0.06)
    cu = bpy.data.curves.new("Handle", "CURVE"); cu.dimensions = "3D"; cu.bevel_depth = 0.09; cu.bevel_resolution = 4
    for x in (-0.0,):
        sp = cu.splines.new("BEZIER"); sp.bezier_points.add(1)
        a, b = sp.bezier_points
        a.co = (-0.55, 0, 2.3); a.handle_left = (-0.55, 0, 2.0); a.handle_right = (-0.55, 0, 3.3)
        b.co = (0.55, 0, 2.3); b.handle_left = (0.55, 0, 3.3); b.handle_right = (0.55, 0, 2.0)
    cu.materials.append(mat("HandleM", lin("FFF3D6"), 0.4, 1, 0.3))
    put(bpy.data.objects.new("Handle", cu), c)
    cam = sc.objects["IconCam"].location
    d = Vector((cam.x, cam.y, 0)).normalized()
    face = Vector((0, -1, 0))
    co = coin(c, (0, -0.72, 1.15), (math.radians(90), 0, 0), 0.62)
    dollar(c, (0, -0.86, 1.15), (math.radians(90), 0, 0), 0.9, "9A6400", 0.03)
    sc.render.filepath = OUT + "hud_shop.png"
    bpy.ops.render.render(write_still=True, scene=sc.name)

def done_hud():
    clear(coll("Hud")); hide_cup(False)

# ---------------------------------------------------------------- streak flame (two tintable layers)
def teardrop(c, name, r, h, loc, lean=0.0, color=(1, 1, 1), emit=0.4):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=48, ring_count=24, radius=r, location=(0, 0, 0))
    o = put(bpy.context.object, c); o.name = name
    for v in o.data.vertices:
        if v.co.z > 0:
            t = min(v.co.z / r, 1.0)           # 0..1 up the top half
            k = (1 - t) ** 1.4                 # pinch to a point
            v.co.x *= max(k, 0.0); v.co.y *= max(k, 0.0)
            v.co.z = t * h
            v.co.x += lean * t * t * r          # tip curls sideways
    o.location = loc
    smooth(o)
    o.data.materials.append(mat(name + "M", color, 0.5, 1, emit))
    return o

def render_flame():
    c = coll("Hud"); clear(c); hide_cup(True)
    for o in list(coll("NoLine").objects):
        if o.name != "Shine":
            bpy.data.objects.remove(o, do_unlink=True)
    cam = sc.objects["IconCam"]
    old = cam.location.copy(), cam.rotation_euler.copy()
    cam.location = (0, -10, 1.6); cam.rotation_euler = (math.radians(90), 0, 0)
    g = (0.82, 0.82, 0.82)
    teardrop(c, "FlameMain", 1.0, 2.6, (0, 0, 0.6), 0.35, g)
    teardrop(c, "FlameL", 0.55, 1.5, (-0.75, 0.1, 0.55), -0.5, g)
    teardrop(c, "FlameR", 0.5, 1.3, (0.78, 0.1, 0.5), 0.45, g)
    sc.render.filepath = OUT + "streak_flame_outer.png"
    bpy.ops.render.render(write_still=True, scene=sc.name)
    for o in list(c.objects):
        o.hide_render = True
    nl = coll("NoLine")
    core = teardrop(nl, "FlameCore", 0.55, 1.35, (0.05, -0.6, 0.35), 0.25, (1, 1, 1), 1.5)
    sc.render.filepath = OUT + "streak_flame_inner.png"
    bpy.ops.render.render(write_still=True, scene=sc.name)
    bpy.data.objects.remove(core, do_unlink=True)
    clear(c)
    cam.location, cam.rotation_euler = old
    hide_cup(False)
