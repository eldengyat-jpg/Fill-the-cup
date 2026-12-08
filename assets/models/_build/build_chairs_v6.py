"""Pour or Lose! [1v1] - chairs v6: blocky pass.

Owner brief (2026-12-07): the v5 chairs read blobby and messy. Rebuild them in the clean "blocky" Roblox style of the
trend 1v1 table games: box-built shapes, small crisp bevels, flat bright colour blocks, one focal feature each.
Genre style only; each chair keeps its own identity and palette from the approved c1-c6 sheets.
Ceiling 12,000 tris per chair (owner); the default chair sits at every table seat, so it stays the leanest.
Owner on the first style test (2026-12-08): "a little extra pinch" of detail, use a few more triangles.

Style rules (LihFolk vault: Low-Poly and Stylized Modeling; Bevels, Chamfers and Edge Highlights):
- boxes only, sizes on a 0.01-stud grid; round things become stepped blocks, octagons, pixel discs or 45-degree diamonds;
- bevel 0.03-0.05 (1 seg) on small parts, 0.07-0.1 (2 seg) on big slabs: about 2 px at play distance, crisp not soft;
- trims, panels, piping and stripes stand 0.02-0.05 proud of the face they sit on: never flush and coplanar (z-fighting);
- paint: bevel-edge highlight, a light top/underside shade and only a faint contact AO (per-box AO reads dirty);
- no surface darker than ~0.06 luminance (vault palette rule), so the lava basalt is plum-grey, not black.

Fit rules: chair_fit() from build_models.py, unchanged (seat top 2.13 at Y -0.25, footprint, armrests, R15 dummy).

Run inside Blender (MCP): exec(open(path).read()) with POL_V6_FILE = path and optional POL_CHAIRS = ["chair_default", ...].
Writes FBX/GLB/previews into THIS checkout's assets/models (ROOT is derived from this file's path).
"""
import os, sys, math

HERE = os.path.dirname(os.path.abspath(globals().get("__file__") or globals()["POL_V6_FILE"]))
LIB = os.path.join(HERE, "build_models.py")
ns = {"__name__": "pol_lib", "__file__": LIB}
exec(compile(open(LIB, encoding="utf-8").read(), LIB, "exec"), ns)

ns["ROOT"] = os.path.dirname(HERE)                          # worktree assets/models, not the main checkout
ns["REVIEW"] = os.path.join(HERE, "review")
B, Vector, lc, lf, smooth = ns["B"], ns["Vector"], ns["lc"], ns["lf"], ns["_smooth"]


class BB(B):
    """B with blocky paint: same bevel highlight, softer top-light, faint AO only on tall shells."""
    def _paint(s):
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
            if f[s.bev]:
                base = tuple(c + (1 - c) * 0.28 for c in base)
            nz = f.normal.z
            k = 1.04 if nz > 0.6 else (0.84 if nz < -0.6 else 1.0)
            lo, hi = zr[shell[f]]
            cols = []
            for l in f.loops:
                ao = 1.0
                if hi - lo > 0.6:
                    ao = 0.86 + 0.14 * smooth(0.0, 0.35, (l.vert.co.z - lo) / (hi - lo))
                m = k * ao
                c3 = [x * m for x in base]
                gy = sum(c3) / 3; sat = 1 + (1 - m) * 0.9
                cols.append(tuple(min(max(gy + (x - gy) * sat, 0), 1) for x in c3))
            out.append(cols)
        return out


def bx(t, x0, x1, y0, y1, z0, z1, col, w=0.05, seg=1, rot=(0, 0, 0)):
    """Box by extents (Blender: X right, -Y front, Z up); rot turns it about its centre."""
    return t.box((x1 - x0, y1 - y0, z1 - z0), col, loc=((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), rot=rot, w=w, seg=seg)


def mbx(t, x0, x1, *a, **k):
    """Box and its mirror across X = 0 (x0, x1 on the +X side)."""
    bx(t, x0, x1, *a, **k); bx(t, -x1, -x0, *a, **k)


def diamond(t, s, col, loc, d=0.2, w=0.04):
    """A square of side s turned 45 degrees in the XZ plane (faces -Y), depth d: the blocky 'gem / ball'."""
    return t.box((s, d, s), col, loc=loc, rot=(0, 45, 0), w=w, seg=1)


def tuft(t, x, y, z0, z1, s, col):
    """Small square turned 45 degrees about Z, lying on a seat top (a quilting tuft)."""
    bx(t, x - s / 2, x + s / 2, y - s / 2, y + s / 2, z0, z1, col, w=0.02, rot=(0, 0, 45))


def pixel_disc(t, ctr, R, cell, d, colfn, w=0.025, half=False):
    """Pixel-art disc in the XZ plane (faces -Y): one bevelled box per cell inside radius R. colfn(x, z, r) -> colour.
    half=True keeps only cells with z > 0 (a rising sun)."""
    cx, cy, cz = ctr; n = int(R / cell) + 1
    for i in range(-n, n):
        for j in range(-n, n):
            x, z = (i + 0.5) * cell, (j + 0.5) * cell
            r = math.hypot(x, z)
            if r > R - cell * 0.15 or (half and z < 0): continue
            t.box((cell, d, cell), colfn(x, z, r), loc=(cx + x, cy, cz + z), w=w, seg=1)


def radial(t, a_deg, r, size, col, z0, z1, ctr=(0, 0), w=0.03):
    """Box on the side face of a Z-axis octagon/cylinder: size = (radial depth, tangential width), z0..z1."""
    a = math.radians(a_deg)
    t.box((size[0], size[1], z1 - z0), col, loc=(ctr[0] + r * math.cos(a), ctr[1] + r * math.sin(a), (z0 + z1) / 2),
          rot=(0, 0, a_deg), w=w, seg=1)


def pixels(t, cells, y0, y1, col, w=0.02):
    """List of (x0, x1, z0, z1) rectangles on a -Y facing plane between y0 and y1 (pixel cracks, bolts, drips)."""
    for x0, x1, z0, z1 in cells:
        bx(t, x0, x1, y0, y1, z0, z1, col, w=w)


def fit(parts, meta, round_seat=None):
    return ns["_fit_meta"](parts, meta, round_seat)


# ------------------------------------------------------------------ chairs
def chair_default(c):
    """Common. Blocky diner chair: red box cushion with piping and four tufts on a cream shell with a red diner stripe,
    square chrome legs with collars, foot caps and rubber pads, side and cross rails, chrome back posts with collars,
    cream back frame with a darker inner border, a red back cushion with four diamond tufts and a little red badge."""
    t = BB("Chair_Default", w=0.05, seg=1)
    RED, RED_L, RED_D = "#E8394A", "#FF6B78", "#B81F33"
    CREAM, CREAM_D, CHR, CHR_H, CHR_D, CAP, RUB = "#FFF3DE", "#E9D7B8", "#C3CEE0", "#E6EDF8", "#8E9BB4", "#3A3F55", "#2C3042"
    # seat
    bx(t, -1.12, 1.12, -1.25, 0.86, 1.76, 2.13, RED, w=0.09, seg=2)              # cushion, top 2.13
    bx(t, -1.15, 1.15, -1.28, 0.89, 1.86, 1.95, RED_L, w=0.03)                   # piping band, 0.03 proud
    for x in (-0.45, 0.45):
        for y in (-0.75, 0.3):
            tuft(t, x, y, 2.08, 2.145, 0.16, RED_D)                              # tufts, 0.015 proud (dummy starts at 2.15)
    bx(t, -1.22, 1.22, -1.24, 0.98, 1.48, 1.78, CREAM, w=0.07, seg=2)            # shell
    bx(t, -1.18, 1.18, -1.18, 0.92, 1.4, 1.5, CREAM_D, w=0.04)                   # underside lip
    # legs
    for x in (-0.92, 0.92):
        for y in (-0.92, 0.66):
            bx(t, x - 0.16, x + 0.16, y - 0.16, y + 0.16, 0.26, 1.42, CHR, w=0.05)       # leg
            bx(t, x - 0.2, x + 0.2, y - 0.2, y + 0.2, 1.26, 1.42, CHR_H, w=0.04)         # collar under the shell
            bx(t, x - 0.21, x + 0.21, y - 0.21, y + 0.21, 0.1, 0.32, CAP, w=0.05)        # foot cap
            bx(t, x - 0.24, x + 0.24, y - 0.24, y + 0.24, 0.0, 0.12, RUB, w=0.04)        # rubber pad
        bx(t, x - 0.1, x + 0.1, -0.78, 0.52, 0.62, 0.78, CHR_D, w=0.03)            # side rail
    for y in (-0.92, 0.66):
        bx(t, -0.78, 0.78, y - 0.08, y + 0.08, 0.92, 1.06, CHR_D, w=0.03)          # cross rail
    # back
    for x in (-0.78, 0.78):
        bx(t, x - 0.15, x + 0.15, 0.86, 1.16, 1.7, 2.95, CHR, w=0.05)            # back post
        bx(t, x - 0.19, x + 0.19, 0.82, 1.2, 2.62, 2.8, CHR_H, w=0.04)            # post collar at the frame
    bx(t, -1.2, 1.2, 0.84, 1.24, 2.8, 4.42, CREAM, w=0.08, seg=2)                # back frame
    bx(t, -1.04, 1.04, 0.79, 0.9, 2.9, 4.32, CREAM_D, w=0.03)                    # inner border, 0.05 proud
    bx(t, -1.25, 1.25, 0.8, 1.28, 4.3, 4.46, CREAM_D, w=0.05)                    # top cap
    bx(t, -0.5, 0.5, 0.86, 1.22, 4.44, 4.56, CREAM, w=0.04)                      # cap crest step
    bx(t, -0.96, 0.96, 0.62, 0.9, 3.0, 4.22, RED, w=0.09, seg=2)                 # back cushion, front 0.62
    for x in (-0.42, 0.42):
        for z in (3.3, 3.92):
            diamond(t, 0.16, RED_D, (x, 0.61, z), d=0.08, w=0.02)                # tufts
    diamond(t, 0.2, RED, (0, 0.77, 4.47), d=0.08, w=0.02)                        # badge on the cap crest
    ch = t.obj(c)
    meta = dict(cls={"Chair_Default": "medium"}, cap=12000, sym="X", pivot="Bottom centre (floor).", view=(-0.75, -1.0, 0.45),
        notes="v6 blocky: red box cushion with piping and four tufts (top 2.13) on a cream shell, "
              "square chrome legs with collars, foot caps, rubber pads and rails, chrome back posts, cream back frame "
              "(top 4.56) with an inner border, a tufted red back cushion and a small red badge.")
    return fit([ch], meta)


def chair_throne(c):
    """Legendary. Blocky royal throne: massive gold seat box on two-tier feet with base and rim bands, a front apron with
    a purple crest, side panels, purple cushions with piping and tufts, gold armrests with front panels and diamond knobs,
    side pillars, a dark-gold frame behind the back cushion, a crown band with two blue gems, three stepped crown points
    and a big ruby diamond (Glow) in a gold bezel."""
    t = BB("Chair_Throne", w=0.05, seg=1)
    G, G_D, G_H, P, P_L, P_T, BLU = "#FFC93C", "#E09A1A", "#FFE38A", "#7A3CF0", "#9A63FF", "#3E1690", "#4FC0FF"
    # base
    for x in (-1.12, 1.12):
        for y in (-0.92, 0.9):
            bx(t, x - 0.31, x + 0.31, y - 0.31, y + 0.31, 0.0, 0.14, G_D, w=0.04)   # foot plinth
            bx(t, x - 0.25, x + 0.25, y - 0.25, y + 0.25, 0.12, 0.36, G, w=0.05)    # foot block
    bx(t, -1.42, 1.42, -1.22, 1.2, 0.32, 1.38, G, w=0.08, seg=2)                # seat box
    bx(t, -1.45, 1.45, -1.25, 1.23, 0.32, 0.44, G_D, w=0.04)                    # base band
    bx(t, -1.45, 1.45, -1.25, 1.23, 1.3, 1.42, G_H, w=0.04)                     # rim band
    bx(t, -1.18, 1.18, -1.27, -1.17, 0.56, 1.18, G_D, w=0.05)                   # apron panel, 0.05 proud
    diamond(t, 0.38, P, (0, -1.25, 0.87), d=0.1, w=0.03)                        # purple crest
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 1.4, sx * 1.47))
        bx(t, x0, x1, -0.95, 0.95, 0.56, 1.18, G_D, w=0.03)                      # side panel, 0.05 proud
        t.box((0.08, 0.28, 0.28), P, loc=(sx * 1.44, 0, 0.87), rot=(45, 0, 0), w=0.03, seg=1)   # side crest
    bx(t, -1.08, 1.08, -1.2, 0.82, 1.4, 2.13, P, w=0.1, seg=2)                  # seat cushion, top 2.13
    bx(t, -1.11, 1.11, -1.23, 0.85, 1.82, 1.9, P_L, w=0.02)                     # piping, 0.03 proud
    # armrests
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 1.12, sx * 1.48))
        bx(t, x0, x1, -0.82, 0.9, 1.38, 2.42, G, w=0.06)                         # arm block
        bx(t, x0, x1, -0.86, 0.94, 2.4, 2.56, G_H, w=0.05)                       # arm top
        bx(t, *sorted((sx * 1.17, sx * 1.43)), -0.87, -0.8, 1.5, 2.3, G_D, w=0.03)   # arm front panel
        diamond(t, 0.26, G_H, (sx * 1.3, -0.68, 2.44), d=0.38, w=0.04)           # knob, top 2.62, inner x 1.12
    # back
    bx(t, -1.45, 1.45, 0.84, 1.36, 1.38, 4.55, G, w=0.08, seg=2)                 # back slab
    mbx(t, 1.2, 1.5, 0.78, 1.42, 1.38, 4.5, G, w=0.05)                           # side pillars, 0.06 proud
    mbx(t, 1.17, 1.5, 0.74, 1.42, 3.36, 3.5, G_H, w=0.03)                        # pillar ring
    bx(t, -1.12, 1.12, 0.79, 0.9, 2.18, 4.37, G_D, w=0.03)                       # frame behind the cushion
    bx(t, -1.0, 1.0, 0.62, 0.9, 2.3, 4.25, P, w=0.1, seg=2)                      # back cushion, front 0.62
    for x in (-0.45, 0.45):
        for z in (2.85, 3.7):
            diamond(t, 0.16, P_T, (x, 0.6, z), d=0.08, w=0.02)                   # tufts
    # crown
    bx(t, -1.5, 1.5, 0.78, 1.42, 4.5, 4.92, G_D, w=0.06)                         # crown band
    bx(t, -1.4, 1.4, 0.74, 1.3, 4.58, 4.84, G, w=0.05)                           # band face, 0.04 proud
    for x in (-0.86, 0.86):
        diamond(t, 0.2, BLU, (x, 0.71, 4.71), d=0.08, w=0.02)                    # side gems
    for x, h in ((-1.12, 0.2), (0.0, 0.3), (1.12, 0.2)):
        bx(t, x - 0.24, x + 0.24, 0.86, 1.32, 4.9, 4.92 + h, G, w=0.05)          # crown point
        bx(t, x - 0.13, x + 0.13, 0.96, 1.22, 4.9 + h, 5.08 + h + (0.08 if not x else 0), G_H, w=0.04)   # stepped tip
    bx(t, -0.5, 0.5, 0.68, 0.8, 4.3, 5.18, G_H, w=0.05)                          # ruby bezel
    ch = t.obj(c)
    g = BB("Glow", w=0.03, seg=1)
    diamond(g, 0.62, "#E8243A", (0, 0.62, 4.74), d=0.14, w=0.04)                 # ruby (1.4x): Neon in Studio
    gl = g.obj(c)
    meta = dict(cls={"Chair_Throne": "hero", "Glow": "tiny"}, cap=12000, sym="X", pivot="Bottom centre (floor), both parts.",
        view=(-0.75, -1.0, 0.45),
        notes="v6 blocky: gold seat box on two-tier feet, apron with a purple crest, side panels, purple cushions with "
              "piping and tufts (seat top 2.13), gold armrests with front panels and diamond knobs (top 2.62), side "
              "pillars, crown band with blue gems and three stepped points (top 5.46). Glow = ruby diamond (Neon).")
    return fit([ch, gl], meta)


def chair_gamer(c):
    """Epic. Blocky esports chair: five-spoke star base with cube casters and axle stubs, chrome gas lift, black bucket
    seat with a lime centre stripe and blue bolsters, padded armrests with blue tops, black backrest with a padded insert,
    lime stripe, blue side wings, shoulder slots and a headrest pillow. Glow: blue LED strips on the wings, a lime pixel
    lightning bolt on the pillow and a lime ring on the gas lift."""
    t = BB("Chair_Gamer", w=0.05, seg=1)
    K, K_H, K_D, BL, BL_D, LM, CH = "#262B3A", "#3A4058", "#191C26", "#3FA9F5", "#1F7FD0", "#9BFF3A", "#C9D2DE"
    for k in range(5):                                                              # star base, one spoke to the back
        ad = 90 + 72 * k; a = math.radians(ad); ca, sa = math.cos(a), math.sin(a)
        t.box((1.1, 0.28, 0.2), K, loc=(ca * 0.6, sa * 0.6, 0.38), rot=(0, 0, ad), w=0.05, seg=1)      # spoke
        t.box((0.24, 0.3, 0.06), K_H, loc=(ca * 1.02, sa * 1.02, 0.5), rot=(0, 0, ad), w=0.02, seg=1)  # spoke tip cap
        t.box((0.3, 0.3, 0.3), K_D, loc=(ca * 1.08, sa * 1.08, 0.15), rot=(0, 0, ad), w=0.06, seg=1)   # caster
        t.box((0.12, 0.36, 0.12), CH, loc=(ca * 1.08, sa * 1.08, 0.15), rot=(0, 0, ad), w=0.02, seg=1) # axle stubs
    bx(t, -0.26, 0.26, -0.26, 0.26, 0.25, 0.6, CH, w=0.05)                       # hub
    bx(t, -0.13, 0.13, -0.13, 0.13, 0.55, 1.3, CH, w=0.03)                       # gas lift
    bx(t, -0.18, 0.18, -0.18, 0.18, 0.98, 1.08, K_H, w=0.02)                     # lift collar
    bx(t, -0.5, 0.5, -0.6, 0.4, 1.16, 1.3, K_D, w=0.03)                          # tilt plate
    # seat
    bx(t, -1.22, 1.22, -1.22, 0.9, 1.28, 1.78, K, w=0.08, seg=2)                 # bucket
    bx(t, -1.0, 1.0, -1.2, 0.8, 1.7, 2.13, K_H, w=0.06, seg=2)                  # insert, top 2.13
    bx(t, -0.1, 0.1, -1.15, 0.75, 2.1, 2.145, LM, w=0.015)                       # lime stripe, 0.015 proud
    mbx(t, 1.02, 1.26, -1.2, 0.85, 1.7, 2.28, BL, w=0.07, seg=2)                 # side bolsters (top 2.28)
    mbx(t, 1.05, 1.27, -1.25, -1.18, 1.82, 2.18, BL_D, w=0.02)                   # bolster front caps
    # armrests
    mbx(t, 1.2, 1.4, -0.3, 0.1, 1.5, 2.45, K, w=0.04)                            # arm posts
    mbx(t, 1.13, 1.47, -0.75, 0.45, 2.42, 2.58, K, w=0.05)                       # arm pads
    mbx(t, 1.16, 1.44, -0.72, 0.42, 2.56, 2.62, BL, w=0.02)                      # blue pad tops, top 2.62
    # backrest
    bx(t, -1.0, 1.0, 0.68, 1.18, 1.8, 4.7, K, w=0.1, seg=2)                      # back slab, top 4.7
    bx(t, -0.72, 0.72, 0.63, 0.9, 2.0, 3.85, K_H, w=0.08, seg=2)                 # padded insert, front 0.63
    bx(t, -0.11, 0.11, 0.58, 0.7, 2.2, 3.75, LM, w=0.03)                         # lime stripe
    mbx(t, 0.92, 1.38, 0.55, 1.2, 2.9, 4.55, BL, w=0.08, seg=2)                  # side wings
    mbx(t, 0.92, 1.3, 0.6, 1.15, 1.9, 2.92, K_H, w=0.06)                         # lumbar side panels
    mbx(t, 0.62, 0.86, 0.63, 0.7, 4.05, 4.4, K_D, w=0.02)                        # shoulder slots
    bx(t, -1.02, 1.02, 0.66, 1.2, 4.62, 4.72, BL_D, w=0.03)                      # top trim
    bx(t, -0.55, 0.55, 0.56, 0.75, 4.2, 4.95, K_H, w=0.08, seg=2)                # headrest pillow, top 4.95
    bx(t, -1.0, 1.0, 1.18, 1.24, 2.4, 4.3, BL_D, w=0.02)                         # blue panel on the back face
    ch = t.obj(c)
    g = BB("Glow", w=0.02, seg=1)
    mbx(g, 1.26, 1.36, 0.51, 0.58, 3.0, 4.45, BL, w=0.02)                        # wing LED strips
    g.box((0.2, 0.06, 0.36), LM, loc=(-0.04, 0.545, 4.73), rot=(0, 28, 0), w=0.02, seg=1)  # bolt: upper slash
    bx(g, -0.17, 0.23, 0.515, 0.575, 4.52, 4.62, LM, w=0.02)                     # bolt: jog to the right
    g.box((0.2, 0.06, 0.36), LM, loc=(0.1, 0.545, 4.42), rot=(0, 28, 0), w=0.02, seg=1)    # bolt: lower slash, offset right
    bx(g, -0.21, 0.21, -0.21, 0.21, 0.75, 0.82, LM, w=0.02)                      # lift ring
    gl = g.obj(c)
    meta = dict(cls={"Chair_Gamer": "hero", "Glow": "small"}, cap=12000, sym={"Chair_Gamer": "X", "Glow": None},
        pivot="Bottom centre (floor), both parts.", view=(-0.75, -1.0, 0.45),
        notes="v6 blocky: five-spoke star base with cube casters, chrome lift, black bucket with a lime stripe and "
              "blue bolsters (seat top 2.13), blue-topped arm pads (top 2.62), black back with padded insert, lime "
              "stripe, blue wings and a headrest pillow (top 4.95). Glow = wing LEDs, pixel bolt, lift ring (Neon).")
    return fit([ch, gl], meta)


def chair_candy(c):
    """Rare. Blocky sweet-shop chair: octagon cookie seat with a baked band and chocolate chips, pink icing with five
    blocky drips and sprinkles on the rim, candy-cane legs of pink and white bands on stepped pastel gumdrop feet, a white
    stick and a 12-sided lollipop of pink and white rings with a gloss highlight and mint wrapper bows."""
    t = BB("Chair_Candy", w=0.05, seg=1)
    COOK, COOK_D, CHOC, ICE, ICE_D = "#E8B36A", "#C98A45", "#7A4424", "#FF7EB6", "#E0559A"
    PINK, PINK_D, WHITE, RED = "#FF4FA0", "#D62F7F", "#FFFFFF", "#E8394A"
    MINT, YEL = "#7CF2C0", "#FFD23A"
    cy = -0.12                                                                   # octagon centre (front flat at -1.28)
    t.cyl(1.2, 1.2, 0.5, COOK, loc=(0, cy, 1.42), rot=(0, 0, 22.5), seg=8, w=0.06, bseg=1)     # cookie z 1.42-1.92
    t.cyl(1.23, 1.23, 0.1, COOK_D, loc=(0, cy, 1.48), rot=(0, 0, 22.5), seg=8, w=0.02, bseg=1)  # baked band
    for k, (ang, z) in enumerate(((247.5, 1.7), (292.5, 1.62), (202.5, 1.66), (337.5, 1.72), (157.5, 1.64), (22.5, 1.68))):
        radial(t, ang, 1.12, (0.08, 0.16), CHOC, z - 0.06, z + 0.06, ctr=(0, cy), w=0.02)       # chocolate chips
    t.cyl(1.26, 1.26, 0.22, ICE, loc=(0, cy, 1.91), rot=(0, 0, 22.5), seg=8, w=0.05, bseg=1)    # icing, top 2.13
    for ang, z0 in ((270, 1.56), (225, 1.66), (315, 1.62), (180, 1.6), (0, 1.66)):
        radial(t, ang, 1.13, (0.07, 0.3), ICE, z0 + 0.1, 1.95, ctr=(0, cy))                     # drip
        radial(t, ang, 1.13, (0.07, 0.2), ICE_D, z0, z0 + 0.14, ctr=(0, cy))                    # drip bulb
    sprinkle = (WHITE, MINT, YEL, WHITE)
    for k, ang in enumerate((10, 40, 70, 110, 140, 170, 200, 340)):
        a = math.radians(ang)
        t.box((0.2, 0.07, 0.04), sprinkle[k % 4], loc=(math.cos(a), cy + math.sin(a), 2.125),
              rot=(0, 0, ang + 35), w=0.015, seg=1)                              # sprinkle on the rim, 0.03 proud
    # legs and feet
    feet = (MINT,) * 4                                                          # one accent colour: mint
    for k, (x, y) in enumerate(((-0.78, -0.74), (0.78, -0.74), (-0.78, 0.5), (0.78, 0.5))):
        for b in range(5):
            z0 = 0.32 + b * 0.23
            bx(t, x - 0.16, x + 0.16, y - 0.16, y + 0.16, z0, z0 + 0.235, PINK if b % 2 == 0 else WHITE, w=0.03)  # cane band
        bx(t, x - 0.23, x + 0.23, y - 0.23, y + 0.23, 0.0, 0.2, feet[k], w=0.06)          # gumdrop base
        bx(t, x - 0.17, x + 0.17, y - 0.17, y + 0.17, 0.18, 0.34, feet[k], w=0.05)        # gumdrop top step
    # lollipop
    bx(t, -0.17, 0.17, 0.83, 1.07, 1.9, 2.8, WHITE, w=0.05)                      # stick (thicker)
    cz = 3.8                                                                     # disc centre
    for R_, col, y0 in ((1.2, PINK_D, 0.87), (1.0, WHITE, 0.85), (0.76, PINK, 0.83), (0.52, WHITE, 0.81), (0.28, PINK, 0.79)):
        t.cyl(R_, R_, 1.07 - y0, col, loc=(0, 1.07, cz), rot=(90, 15, 0), seg=12, w=0.04, bseg=1)   # rings, each 0.02 proud
    t.box((0.34, 0.04, 0.12), WHITE, loc=(-0.75, 0.845, cz + 0.75), rot=(0, -45, 0), w=0.02, seg=1)   # gloss highlight on the rim
    for sx, col in ((-1, MINT), (1, MINT)):
        bx(t, *sorted((sx * 1.04, sx * 1.22)), 0.87, 1.03, 3.68, 3.92, col, w=0.03)        # bow knot (into the rim)
        bx(t, *sorted((sx * 1.18, sx * 1.44)), 0.89, 1.01, 3.54, 4.06, col, w=0.04)       # bow wings
    ch = t.obj(c)
    meta = dict(cls={"Chair_Candy": "hero"}, cap=12000, sym=None, pivot="Bottom centre (floor).", view=(-0.75, -1.0, 0.45),
        notes="v6 blocky: octagon cookie with a baked band and chocolate chips, pink icing (top 2.13) with five drips "
              "and rim sprinkles, pink candy-cane band legs on stepped mint gumdrop feet, thick white stick and a 12-sided "
              "ring lollipop (top 5.0) with a gloss highlight and mint bows. Round seat: fit rays within r 0.95 of the seat centre.")
    return fit([ch], meta, round_seat=0.95)


def chair_lava(c):
    """Legendary. Blocky volcanic throne: stepped basalt plinth, seat block with a lighter slab top and rock chunks,
    boulder armrests, a four-tier volcano backrest that narrows to a crater, with rock steps on its flanks. Glow: seat
    seam, crater pool with a hot core, a wide lava flow stepping down every tier with a hot centre line, and pixel
    zig-zag cracks on the seat block, the tiers and the arm boulders."""
    t = BB("Chair_Lava", w=0.05, seg=1)
    R, R_T, R_D, R_L = "#4D3B52", "#6B5873", "#36293B", "#85718C"
    OR, HOT = "#FF9A1F", "#FFD23F"
    bx(t, -1.42, 1.42, -1.22, 1.4, 0.0, 0.4, R_D, w=0.06)                        # plinth
    bx(t, -1.3, 1.3, -1.14, 1.3, 0.36, 0.56, R, w=0.05)                          # plinth step
    bx(t, -1.12, 1.12, -1.2, 0.95, 0.5, 1.98, R, w=0.08, seg=2)                  # seat block
    bx(t, -1.18, 1.18, -1.26, 1.0, 1.94, 2.13, R_T, w=0.07, seg=2)               # seat slab, top 2.13
    mbx(t, 0.95, 1.17, -1.25, -0.7, 0.52, 1.15, R_D, w=0.05)                     # front corner chunks
    mbx(t, 0.4, 0.8, -1.25, -1.15, 0.56, 0.86, R_D, w=0.04)                      # low front chunks
    # armrests
    mbx(t, 1.12, 1.48, -0.7, 0.75, 0.56, 2.2, R, w=0.07, seg=2)                  # arm boulder
    mbx(t, 1.14, 1.46, -0.62, 0.62, 2.15, 2.58, R_T, w=0.06, seg=2)              # arm top, top 2.58
    mbx(t, 1.16, 1.44, -0.74, -0.66, 0.7, 1.3, R_D, w=0.03)                      # arm front chunk
    # volcano backrest: narrows to the crater
    bx(t, -1.42, 1.42, 0.7, 1.45, 1.95, 3.0, R, w=0.08, seg=2)                   # tier 1
    bx(t, -1.12, 1.12, 0.66, 1.4, 2.95, 3.8, R, w=0.08, seg=2)                   # tier 2
    bx(t, -0.82, 0.82, 0.64, 1.36, 3.75, 4.55, R, w=0.07, seg=2)                 # tier 3
    bx(t, -0.62, 0.62, 0.66, 1.34, 4.5, 5.15, R_T, w=0.06, seg=2)                # tier 4
    for z0, z1, hw, y0 in ((2.95, 3.03, 1.44, 0.68), (3.75, 3.83, 1.14, 0.64), (4.5, 4.58, 0.84, 0.62)):
        bx(t, -hw, hw, y0, 1.42, z0, z1, R_L, w=0.02)                            # light ledge, 0.02 proud of the tier
    mbx(t, 1.1, 1.4, 0.74, 1.32, 3.0, 3.32, R_D, w=0.04)                         # flank rock steps
    mbx(t, 0.8, 1.06, 0.72, 1.3, 3.8, 4.08, R_D, w=0.04)
    mbx(t, 0.6, 0.8, 0.72, 1.28, 4.55, 4.78, R_D, w=0.04)
    mbx(t, 1.0, 1.44, 0.66, 1.0, 2.0, 2.5, R_D, w=0.04)                          # tier 1 corner chunks
    bx(t, -0.62, 0.62, 0.62, 0.8, 5.1, 5.38, R_T, w=0.04)                        # crater rim front
    bx(t, -0.62, 0.62, 1.2, 1.38, 5.1, 5.38, R_T, w=0.04)                        # crater rim back
    mbx(t, 0.4, 0.62, 0.62, 1.38, 5.1, 5.38, R_T, w=0.04)                        # crater rim sides, top 5.38
    mbx(t, 0.5, 0.66, 0.6, 0.72, 5.26, 5.44, R_L, w=0.03)                        # rim crags
    ch = t.obj(c)
    g = BB("Glow", w=0.02, seg=1)
    bx(g, -1.15, 1.15, -1.23, 0.98, 1.84, 1.93, OR, w=0.02)                      # seat seam, 0.03 proud
    bx(g, -0.42, 0.42, 0.78, 1.22, 5.15, 5.27, OR, w=0.02)                       # crater pool
    bx(g, -0.22, 0.22, 0.9, 1.1, 5.25, 5.31, HOT, w=0.02)                        # hot core
    # lava flow: wide steps down each tier front (and over each ledge), hot centre line
    flow = [(-0.2, 0.2, 0.6, 0.67, 4.6, 5.4), (-0.24, 0.16, 0.6, 0.67, 4.42, 4.62),
            (-0.14, 0.26, 0.58, 0.65, 3.8, 4.56), (-0.2, 0.2, 0.58, 0.69, 3.64, 3.86),
            (-0.06, 0.34, 0.61, 0.67, 3.0, 3.78), (-0.12, 0.28, 0.62, 0.71, 2.86, 3.06),
            (0.02, 0.38, 0.65, 0.71, 2.3, 2.92)]
    for x0, x1, y0, y1, z0, z1 in flow:
        bx(g, x0, x1, y0, y1, z0, z1, OR, w=0.02)
    for x0, x1, y0, y1, z0, z1 in flow[::2]:
        xc = (x0 + x1) / 2
        bx(g, xc - 0.06, xc + 0.06, y0 - 0.02, y0 + 0.02, z0 + 0.06, z1 - 0.06, HOT, w=0.01)   # hot centre line
    bx(g, 0.0, 0.4, 0.66, 0.74, 2.16, 2.32, HOT, w=0.02)                         # flow foot pooling on the seat
    zig = lambda x, z, s=0.14, n=5: [(x + (0.6 * s if i % 2 else 0), x + (0.6 * s if i % 2 else 0) + s, z - (i + 1) * 0.26, z - i * 0.26 + 0.04) for i in range(n - 2)]   # connected channel
    pixels(g, zig(-0.7, 1.66), -1.23, -1.18, OR)                                 # seat block front cracks
    pixels(g, zig(0.36, 1.52, n=4), -1.23, -1.18, OR)
    pixels(g, zig(-1.2, 2.86, n=4), 0.66, 0.71, OR)                              # tier 1
    pixels(g, zig(0.9, 2.72, n=4), 0.66, 0.71, OR)
    pixels(g, zig(-0.86, 3.68, n=4), 0.62, 0.67, OR)                             # tier 2
    pixels(g, zig(-0.6, 4.46, n=3), 0.6, 0.65, OR)                               # tier 3
    for sx in (-1, 1):                                                           # lava streams down the arm boulders
        for i, (y0, z0, z1) in enumerate(((-0.2, 1.55, 2.2), (-0.12, 1.0, 1.6), (-0.2, 0.6, 1.05))):
            bx(g, *sorted((sx * 1.46, sx * 1.5)), y0, y0 + 0.16, z0, z1, OR, w=0.02)
    gl = g.obj(c)
    meta = dict(cls={"Chair_Lava": "hero", "Glow": "medium"}, cap=12000, sym={"Chair_Lava": "X", "Glow": None},
        pivot="Bottom centre (floor), both parts.", view=(-0.75, -1.0, 0.45),
        notes="v6 blocky: plum basalt (no near-black), stepped plinth, seat block with a lighter slab (top 2.13), "
              "boulder armrests (top 2.58), four-tier volcano back narrowing to a crater (top 5.44). Glow = seat seam, "
              "crater pool + hot core, a wide stepped lava flow with a hot centre line, pixel zig-zag cracks (Neon).")
    return fit([ch, gl], meta)


def chair_cloud(c):
    """Mythic. Blocky cloud armchair built from a few big masses with clear size contrast: one large back puff, two
    medium side puffs, one small top puff, the seat puff and the arm puffs. Every mass is two-tone (white on top, a
    visible sky-blue lower layer). Blue base cloud and wisp below. Gold is kept to two focal points: the Neon half-sun
    sitting fully visible on the top puff, and one star on the back. A faceted four-band rainbow rises behind the back."""
    t = BB("Chair_Cloud", w=0.05, seg=1)
    W, S, S2, S3 = "#FFFFFF", "#BFE6FF", "#8FD3FF", "#5AB4EE"
    G, G_H = "#FFC93C", "#FFE59A"
    P = dict(w=0.1, seg=2)                                                       # kit slab bevel
    # base cloud and wisp: blue family
    bx(t, -1.05, 1.05, -0.85, 0.95, 0.0, 0.22, S3, w=0.06)                       # base shade
    bx(t, -0.95, 0.95, -0.75, 0.85, 0.16, 0.48, S2, **P)                         # base top
    mbx(t, 0.85, 1.25, -0.42, 0.52, 0.06, 0.42, S, **P)                          # base side lobes
    bx(t, -0.42, 0.42, -1.08, -0.68, 0.06, 0.4, S, **P)                          # base front lobe
    bx(t, -0.3, 0.3, -0.07, 0.42, 0.42, 1.42, S, w=0.08, seg=2)                  # wisp column
    # seat mass
    bx(t, -1.12, 1.12, -1.24, 0.92, 1.28, 1.56, S2, **P)                         # seat blue lower layer
    bx(t, -1.1, 1.1, -1.22, 0.95, 1.5, 2.13, W, w=0.08, seg=2)                   # seat puff, top 2.13
    mbx(t, 0.95, 1.34, -0.92, 0.62, 1.5, 2.02, W, **P)                           # side lobes
    mbx(t, 0.97, 1.32, -0.9, 0.6, 1.38, 1.54, S2, w=0.05)                        # their blue lower layer
    bx(t, -0.8, 0.8, -1.29, -0.98, 1.55, 2.02, W, **P)                           # front lobe
    bx(t, -0.78, 0.78, -1.27, -1.0, 1.4, 1.58, S2, w=0.05)                       # its blue lower layer
    # arm masses
    mbx(t, 1.12, 1.46, -0.6, 0.55, 2.04, 2.5, W, **P)                            # arm puff
    mbx(t, 1.15, 1.43, -0.45, 0.35, 2.45, 2.62, W, w=0.06)                       # arm top bump, top 2.62
    mbx(t, 1.13, 1.45, -0.58, 0.53, 1.86, 2.08, S2, w=0.05)                      # arm blue lower layer
    # back: one large puff, two medium side puffs, one small top puff
    bx(t, -1.0, 1.0, 0.62, 1.25, 1.95, 3.75, W, **P)                             # large back puff
    mbx(t, 0.85, 1.45, 0.72, 1.34, 2.3, 3.4, W, **P)                             # medium side puffs, set back
    mbx(t, 0.88, 1.42, 0.74, 1.32, 2.12, 2.34, S2, w=0.05)                       # their blue lower layer
    bx(t, -0.58, 0.58, 0.66, 1.2, 3.6, 4.22, W, **P)                             # small top puff
    bx(t, -1.2, 1.2, 1.25, 1.34, 2.0, 3.3, S, w=0.03)                            # blue back shade
    t.star(0.3, 0.14, 0.08, G, loc=(0, 0.6, 3.0), rot=(90, 0, 0))                # gold star on the back
    # faceted four-band rainbow behind the back (8 facets per band, like the candy octagon)
    RB = ("#FF6FB5", "#FFE03A", "#6FE84A", "#46B8FF")
    zc, n, th = 2.72, 8, 0.15
    for b, col in enumerate(RB):
        ao, bo = 1.42 - th * b, 2.74 - th * b
        ai, bi = ao - th, bo - th
        outer = [(ao * math.cos(math.pi * i / n), zc + bo * math.sin(math.pi * i / n)) for i in range(n + 1)]
        inner = [(ai * math.cos(math.pi * i / n), zc + bi * math.sin(math.pi * i / n)) for i in range(n, -1, -1)]
        ns["prism"](t, outer + inner, 0.16 - 0.01 * b, col, loc=(0, 1.38 + 0.005 * b, 0), w=0.03, seg=1)
    ch = t.obj(c)
    g = BB("Glow", w=0.02, seg=1)
    half = [(0.55 * math.cos(math.pi * i / 8), 4.2 + 0.55 * math.sin(math.pi * i / 8)) for i in range(9)]
    ns["prism"](g, half, 0.22, G, loc=(0, 0.98, 0), w=0.03, seg=1)              # half-sun on the top puff, y 0.87-1.09
    ns["prism"](g, [(0.3 * math.cos(math.pi * i / 6), 4.2 + 0.3 * math.sin(math.pi * i / 6)) for i in range(7)],
                0.06, G_H, loc=(0, 0.86, 0), w=0.015, seg=1)                    # hot core, 0.02 proud
    for a in (18, 54, 90, 126, 162):
        ar = math.radians(a)
        g.box((0.16, 0.22, 0.22), G, loc=(0.7 * math.cos(ar), 0.98, 4.2 + 0.7 * math.sin(ar)), rot=(0, 90 - a, 0), w=0.03, seg=1)
    gl = g.obj(c)
    meta = dict(cls={"Chair_Cloud": "hero", "Glow": "medium"}, cap=12000, sym="X", pivot="Bottom centre (floor), both parts.",
        view=(-0.75, -1.0, 0.45),
        notes="v6 blocky: big two-tone cloud masses (white over sky blue): seat puff (top 2.13), arm puffs (top 2.62), one "
              "large back puff, two side puffs, a small top puff; blue base cloud and wisp; one gold star. Faceted 4-band "
              "rainbow behind the back (top 5.46). Glow = half-sun with hot core and five rays on the top puff (Neon).")
    return fit([ch, gl], meta)


CHAIRS = {"chair_default": chair_default, "chair_throne": chair_throne, "chair_gamer": chair_gamer,
          "chair_candy": chair_candy, "chair_lava": chair_lava, "chair_cloud": chair_cloud}


def build(names=None):
    ns["MODELS"] = {k: v for k, v in CHAIRS.items() if not names or k in names}
    ns["ONLY"] = None
    return ns["run"]()


if globals().get("POL_RUN_V6", True):
    st = build(globals().get("POL_CHAIRS"))
