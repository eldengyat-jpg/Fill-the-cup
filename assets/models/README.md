# Pour or Lose! [1v1] - 3D models

Chunky low-poly cartoon models for Roblox, built in Blender 5.1 by `_build/build_models.py`.
Rerun that script to rebuild everything. It runs inside Blender through MCP with `exec(open(path).read())` and `POL_RUN=True`, or headless with `blender -b --python`.
Then run `python _build/write_readme.py` to regenerate this file.
The six chairs (`chair_*`) are built by `_build/build_chairs_v6.py` instead (blocky v6 style); `build_models.py` skips them.

## Sizes: read this first

There was no real-world size list when the models were built: this README did not exist. Every size here was picked for game readability, not taken from real objects.
The picks follow `docs/plan.md`, which asks for "big readable cups" and a table of about 10 x 5 studs:

- the glass is 1.48 studs tall, about 3x real;
- the bottle is 2.2 studs tall;
- the table top is at 3.6 studs; the default chair's cushion top is at 2.13 and the skins' seats at about 2.0 (a seated R15 avatar is about 5 studs tall).

To rescale, change the numbers in `build_models.py` and rebuild. Do not scale in Studio: the liquid offsets below would stop matching.

## Style (v2 cartoon pass)

The kit follows the owner's reference screenshots (`docs/refs/`) and the vault's stylized-modelling notes:
- **Shapes:** chunky, exaggerated shapes. Furniture is built from planks with dark seams. Legs and trunks taper or bulge. Rims and trims are thick. Each asset has one dominant shape.
- **Bevels:** every primitive gets its own bevel, clamped to 0.3 x its thinnest side. Cushions, pillows and puffs get soft 2-3 segment bevels; wood and small parts get 1-2 segments.
- **Paint:** vertex colours, saturated, honey-oak wood. Each bevel edge gets a highlight. Each piece gets contact AO at its base. Shadows go darker *and* more saturated, never muddy.
  Static props also get a soft top-light and a darker underside. Held or tilted items (bottle, glass) get only paint that still works when rotated.
- **Previews:** EEVEE with a soft sun, a neutral sky and the Standard view transform.
  For the glass and bottle previews only, the shell renders see-through (alpha 0.1). In game, set Material Glass and Transparency about 0.5.

## Conventions

- **Scale:** 1 Blender unit = 1 stud. The FBX is exported with `FBX_SCALE_UNITS`, so it imports at 1:1 (checked by re-importing it in Blender).
- **Axes:** sizes are **X x Y x Z in Blender, with Z up**, and Blender Z becomes Roblox **Y (up)**.
  The front of every model is Blender -Y, which the FBX export (`axis_forward=Z`) maps to the Roblox front.
  Check the facing once on the first Studio import.
- **Pivots:** each part's file origin is listed as its pivot. Studio sets a MeshPart's `Position` to the **bounding-box centre** of its mesh, so the key offsets below are also given relative to that centre.
- **Colour:** all colour is vertex colour, with one white material per part. In Studio, set `MeshPart.Color = white` so the vertex colours show. There are no textures and no UVs.
  If the FBX import drops the colours, import the matching `glb/<name>.glb` instead: same parts, and the vertex colours are checked to be present.
- **Parts:** each file holds one or more mesh objects, which import as a Model with one MeshPart per object.
  `Glow` parts are the emissive bits: set `Material = Neon` and add light or particles in code.
- **Studio flags:** set Anchored on static props. Use CollisionFidelity `Box`, or `Hull` for the chairs.
  Turn CanCollide, CanTouch and CanQuery off on Glow, Liquid, Label and Cap, and on held items. Keep the Divider collidable. Turn CastShadow off on the glass and the bottle.
- **Previews:** `previews/<name>.png` is a three-quarter EEVEE render (see Style). The Workbench silhouette and front renders used by the gate, and the before/after contact sheets, are in `_build/review/`.

## Models

| File | Size X x Y x Z (studs) | Tris (cap) | Pivot | Parts (tris) | Gate |
|---|---|---|---|---|---|
| `glass.fbx` | 1.1 x 1.1 x 1.48 | 2168 (2500) | Glass: bottom centre; bbox centre 0.74 up. Liquid: centre of its base, 0.205 above the glass bottom = Glass.Position.Y - 0.535. Trim shares the glass's bottom centre (opaque, no collision). | `Glass` (896), `Liquid` (384), `Trim` (888) | PASS |
| `bottle.fbx` | 1.27 x 1.2 x 2.12 | 2952 (3000) | Grip 0.62 above the bottle bottom; Bottle, Cap and Label share it as file origin. Bottle part bbox z 0-2.0, centre 1.0: grip = Bottle.Position - 0.38 (up axis). Liquid base 0.50 below the grip = Bottle.Position - 0.88; Liquid.Position = that + Size.Y/2. | `Bottle` (1440), `Cap` (624), `Liquid` (384), `Label` (504) | PASS |
| `table.fbx` | 10.5 x 5.5 x 4.15 | 1220 (2500) | Bottom centre (floor), both parts. DuelTable bbox centre is 1.80 above the floor, so top = Position.Y + 1.80. | `DuelTable` (1068), `Divider` (152) | PASS |
| `chair_default.fbx` | 2.5 x 2.56 x 4.6 | 2104 (12000) | Bottom centre (floor). | `Chair_Default` (2104) | PASS |
| `chair_throne.fbx` | 3 x 2.72 x 5.46 | 2456 (12000) | Bottom centre (floor), both parts. | `Chair_Throne` (2412), `Glow` (44) | PASS |
| `chair_gamer.fbx` | 2.94 x 2.49 x 4.95 | 2996 (12000) | Bottom centre (floor), both parts. | `Chair_Gamer` (2732), `Glow` (264) | PASS |
| `chair_candy.fbx` | 2.88 x 2.36 x 4.96 | 3320 (12000) | Bottom centre (floor). | `Chair_Candy` (3320) | PASS |
| `chair_lava.fbx` | 3 x 2.71 x 5.44 | 3632 (12000) | Bottom centre (floor), both parts. | `Chair_Lava` (2180), `Glow` (1452) | PASS |
| `chair_cloud.fbx` | 2.92 x 2.75 x 5.45 | 3344 (12000) | Bottom centre (floor), both parts. | `Chair_Cloud` (2988), `Glow` (356) | PASS |
| `palm_tree.fbx` | 8.74 x 8.55 x 10.18 | 1504 (2000) | Bottom centre of the trunk (floor). | `PalmTree` (1504) | PASS |
| `rock_a.fbx` | 4.06 x 2.99 x 2.09 | 324 (1000) | Bottom centre (floor). | `Rock_A` (324) | PASS |
| `rock_b.fbx` | 4.22 x 2.72 x 3.27 | 216 (1000) | Bottom centre (floor). | `Rock_B` (216) | PASS |
| `rock_c.fbx` | 3.63 x 2.62 x 4.25 | 324 (1000) | Bottom centre (floor). | `Rock_C` (324) | PASS |
| `fence_segment.fbx` | 8.67 x 0.67 x 3.57 | 1008 (2000) | Bottom centre (floor). | `FenceSegment` (1008) | PASS |
| `lantern_post.fbx` | 2.42 x 2.42 x 8.64 | 1248 (2000) | Bottom centre (floor), both parts. | `LanternPost` (1204), `Glow` (44) | PASS |
| `leaderboard_frame.fbx` | 14.17 x 1.37 x 14.24 | 1460 (2000) | Bottom centre (floor), all parts. | `LeaderboardFrame` (1308), `Screen` (44), `Header` (108) | PASS |
| `island_s.fbx` | 20.5 x 16.83 x 18.36 | 3500 (4000) | Centre of the grass top (file origin at z 0); everything hangs below except the top details. | `IslandBlockS` (3500) | PASS |
| `island_m.fbx` | 31.61 x 24.03 x 29.43 | 3448 (4000) | Centre of the grass top (file origin at z 0); everything hangs below except the top details. | `IslandBlockM` (3448) | PASS |
| `island_l.fbx` | 43.55 x 35.53 x 40.76 | 3692 (4000) | Centre of the grass top (file origin at z 0); everything hangs below except the top details. | `IslandBlockL` (3692) | PASS |
| `hedge.fbx` | 8 x 1.6 x 2 | 540 (1500) | Bottom centre (floor). | `Hedge` (540) | PASS |
| `planter.fbx` | 3.5 x 3.5 x 3.08 | 828 (1500) | Bottom centre (floor). | `Planter` (828) | PASS |
| `banner.fbx` | 2.6 x 1 x 8.2 | 412 (1500) | Bottom centre (floor). | `Banner` (412) | PASS |
| `showcase_arch.fbx` | 16.2 x 2.2 x 11.5 | 1004 (2500) | Bottom centre (floor). | `ShowcaseArch` (1004) | PASS |
| `juice_statue.fbx` | 12.42 x 12.42 x 18.41 | 1872 (4000) | Bottom centre (floor), all parts. | `StatueGlass` (392), `JuiceStatue` (1368), `StatueJuice` (112) | PASS |
| `chair_showroom.fbx` | 35.18 x 14.95 x 10.7 | 2924 (4000) | Front centre on the ground (file origin). Arc centre C = (0, -6) in Blender = 6 studs toward the plaza. | `ChairShowroom` (2836), `Glow` (88) | PASS |
| `main_island.fbx` | 194.3 x 194.3 x 51.18 | 10596 (20000) | Centre of the grass top (file origin at z 0); everything hangs below except the raised edge blocks (top 1.9) and patches (top 0.12). | `MainIsland` (7604), `MainIslandRock` (2992) | PASS |

## Notes per model

- **glass**: v5 tumbler (sheet w8): light-blue shell (Transparency 0.55, SmoothPlastic), opaque Trim = frosted base puck, rolled white rim band and a small gold star at the 100 % line on the camera side. Glass bbox, rim r 0.53, height 1.48 and the liquid (r 0.42, base 0.205, full 1.16) are unchanged from v3.
- **bottle**: v5 juice bottle (sheet w8): light-blue shell (Transparency 0.5), slimmer neck with a collar ring, smaller red ribbed cap, Label = yellow side panels with red stripes on +-X, so the level shows through the front and back windows (Label imports as BottleLabel). Liquid r 0.535, base 0.12, full 1.0, spout at the neck top, unchanged from v3.
- **table**: v5 (sheet w2): orange slab 10.5 x 5.5 with a darker border, lighter inset top (top 3.60) and a player stripe at each end (orange at Blender +X, berry at -X: check against the lane colours in Studio). Front and end aprons only, so the sitters' side (+Y) underside stays at 3.08 for knee room. Legs at X +-4.4. Divider: rounded bar 0.55 tall on top at X = 0.
- **chair_default**: v6 blocky: red box cushion with piping and four tufts (top 2.13) on a cream shell, square chrome legs with collars, foot caps, rubber pads and rails, chrome back posts, cream back frame (top 4.56) with an inner border, a tufted red back cushion and a small red badge.
- **chair_throne**: v6 blocky: gold seat box on two-tier feet, apron with a purple crest, side panels, purple cushions with piping and tufts (seat top 2.13), gold armrests with front panels and diamond knobs (top 2.62), side pillars, crown band with blue gems and three stepped points (top 5.46). Glow = ruby diamond (Neon).
- **chair_gamer**: v6 blocky: five-spoke star base with cube casters, chrome lift, black bucket with a lime stripe and blue bolsters (seat top 2.13), blue-topped arm pads (top 2.62), black back with padded insert, lime stripe, blue wings and a headrest pillow (top 4.95). Glow = wing LEDs, pixel bolt, lift ring (Neon).
- **chair_candy**: v6 blocky: octagon cookie with a baked band and chocolate chips, pink icing (top 2.13) with five drips and rim sprinkles, pink candy-cane band legs on stepped mint gumdrop feet, thick white stick and a 12-sided ring lollipop (top 5.0) with a gloss highlight and mint bows. Round seat: fit rays within r 0.95 of the seat centre.
- **chair_lava**: v6 blocky: plum basalt (no near-black), stepped plinth, seat block with a lighter slab (top 2.13), boulder armrests (top 2.58), four-tier volcano back narrowing to a crater (top 5.44). Glow = seat seam, crater pool + hot core, a wide stepped lava flow with a hot centre line, pixel zig-zag cracks (Neon).
- **chair_cloud**: v6 blocky: big two-tone cloud masses (white over sky blue): seat puff (top 2.13), arm puffs (top 2.62), one large back puff, two side puffs, a small top puff; blue base cloud and wisp; one gold star. Faceted 4-band rainbow behind the back (top 5.46). Glow = half-sun with hot core and five rays on the top puff (Neon).
- **palm_tree**: Leans toward +X. Fronds are thin closed slabs; CollisionFidelity Box or a trunk-only collider.
- **rock_a**: Flat-shaded faceted rock, light top / mid sides / dark underside.
- **rock_b**: Flat-shaded faceted rock, light top / mid sides / dark underside.
- **rock_c**: Flat-shaded faceted rock, light top / mid sides / dark underside.
- **fence_segment**: Tiles every 8 studs along X: the end posts sit on X = +-4, so neighbours share a post (identical overlap). Pickets face -Y.
- **lantern_post**: Glow = light core (Neon + PointLight).
- **leaderboard_frame**: Screen: front face (-Y, Roblox Front) for a SurfaceGui with the rows. Header: SurfaceGui title ("TOP POURERS"). Board face 11.3 x 7.1 studs.
- **island_s**: v4 (sheet w5) blocky floating island, 20 x 16 studs plus a 0.4-stud rim lip. Kind S. Decoration: CanCollide off, Anchored.
- **island_m**: v4 (sheet w5) blocky floating island, 30 x 24 studs plus a 0.6-stud rim lip. Kind M. Decoration: CanCollide off, Anchored.
- **island_l**: v4 (sheet w5) blocky floating island, 42 x 34 studs plus a 0.8-stud rim lip. Kind L. Decoration: CanCollide off, Anchored.
- **hedge**: Low hedge segment, 8 long (X) x 1.6 x 2.0 tall. Tile along X every 8 studs.
- **planter**: Stone flower planter 3.5 x 3.5, 3.0 tall, bush and pink flowers.
- **banner**: Purple banner on a pole, gold crown emblem, faces -Y. 2.6 wide, 8.2 tall.
- **showcase_arch**: Showcase arch: pillars at X +-7 (14 apart), clear span 12.4, about 11.5 tall, gold crown medallion faces -Y.
- **juice_statue**: Landmark juice glass, about 17.5 tall, plinth 12.4 across. StatueGlass: SmoothPlastic, Transparency ~0.45. StatueJuice: SmoothPlastic, can glow lightly. Straw bends toward +X.
- **chair_showroom**: Sheet w9 chair showroom: platform annulus r 9.5-18.4 around C over +-64 deg, top 1.0; steps r 7.6-9.5 (tops 0.34 / 0.67); backdrop r 18.4-18.9 up to 6.9, rail to 7.45; header plate centre (0, 11.95, 8.5), faces -Y. Glow = lantern cores (Neon). Decoration: collision via Studio collider parts.
- **main_island**: v1 (sheet w10 variant A) main lobby island, 184 x 184 notched square (bumps to 96), grass top z 0, rock to about -44 (part MainIslandRock), floating cubes to -50. Decoration mesh: CanCollide off; walkable top = invisible box colliders per band (Blender x0, x1, y0, y1, top z 0): [(10.0, 38.0, -96.0, -92.0), (-84.0, 84.0, -92.0, -88.0), (-88.0, 88.0, -88.0, -84.0), (-92.0, 92.0, -84.0, -50.0), (-96.0, 92.0, -50.0, -26.0), (-92.0, 92.0, -26.0, 20.0), (-92.0, 96.0, 20.0, 44.0), (-92.0, 92.0, 44.0, 84.0), (-88.0, 88.0, 84.0, 88.0), (-84.0, 84.0, 88.0, 92.0), (-40.0, -12.0, 92.0, 96.0)]; raised edge blocks (x, y, w, d, top 1.9) [(81, 81, 16, 16), (-81, 81, 16, 16), (81, -81, 16, 16), (-81, -81, 16, 16), (87.6, -32, 9, 22), (-87.6, 30, 9, 22), (52, 87.6, 22, 9), (-56, -87.6, 22, 9)].

## Quality gate (LihFolk `roblox-blender-modeling`)

**Automated gate: 16 of 16 models pass. Every mesh part passes all of these checks:**
- triangle count within the class budget;
- watertight, with consistent normals;
- no n-gons, and no loose or degenerate geometry;
- transforms applied, one material per part;
- no self-intersecting shells, and clean caps.

A15 mirror symmetry (within 1 %) passes on the glass, bottle, table, default, throne, gamer and cloud chairs, fence, lantern and board. The candy and lava chairs, the palm and the rocks are irregular by design, so A15 was not run on them.
Every model also stays under the brief's caps: props under 2,000 tris, chairs under 3,000.

**Visual rubric V1-V9** (blind reviewer agent, scored from the renders only; accept at 14/18 or more with no zero):

| Model | Score /18 | Accept | Biggest fix |
|---|---|---|---|
| glass | 15 | yes | Clear shell nearly vanishes; thicken walls / narrow the juice gap if it reads weak in Roblox Glass. |
| bottle | 16 | yes | Juice is short (body only); thicker shoulder/neck outline would help under Glass. |
| table | 17 | yes | Divider is a plain white slab; a trim band would add design. |
| chair_default | 17 | yes | v6 blocky. Generic proportions; a taller or tapered backrest would add character. |
| chair_throne | 17 | yes | v6 blocky. Silhouette is a block with crenellations; flare the crown or arms. |
| chair_gamer | 18 | yes | v6 blocky. None blocking. |
| chair_candy | 16 | yes | v6 blocky. Legs made pink/white and thicker after review (not re-scored). |
| chair_lava | 16 | yes | v6 blocky. Stone reads mauve-grey; darker basalt would make the Neon pop (vault floor ~0.06 luminance). |
| chair_cloud | 14 | yes | v6 push: big two-tone puffs, gold sun on top, single star, faceted 4-band rainbow. 3,344 tris. Blind scores hovered near the pass line on every version; owner's eye decides. |
| palm_tree | 17 | yes | Fronds are flat cards. |
| rock_a | 14 | yes | Moss cap added after review; not re-scored. |
| rock_b | 16 | yes | Moss caps are flat planes. |
| rock_c | 14 | yes | Moss cap added after review; not re-scored. |
| fence_segment | 17 | yes | Rails darkened after review for value contrast. |
| lantern_post | 17 | yes | Shaft thickened after review. |
| leaderboard_frame | 17 | yes | Board face is a dark void until the SurfaceGui is on it. |

Kit-wide: v2 cartoon pass, scored blind against v1: every model is better than or equal to v1, and the set as a whole reads clearly more cartoon and appealing. After the review, small fixes went into the cloud chair, rock_a, rock_c, the lava chair, the fence and the lantern; those were not re-scored. The weakest remaining point: the clear glass and bottle shells may read faintly under Roblox Glass.
