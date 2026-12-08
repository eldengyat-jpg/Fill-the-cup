# Pour or Lose! [1v1] - 3D models

Chunky low-poly cartoon models for Roblox, built in Blender 5.1 by `_build/build_models.py`.
Rerun that script to rebuild everything. It runs inside Blender through MCP with `exec(open(path).read())` and `POL_RUN=True`, or headless with `blender -b --python`.
Then run `python _build/write_readme.py` to regenerate this file.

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
| `glass.fbx` | 1.15 x 1.15 x 1.48 | 720 (2000) | Glass: bottom centre; bbox centre 0.74 up. Liquid: centre of its base, 0.265 above the glass bottom = Glass.Position.Y - 0.475. Liquid.Position.Y = Glass.Position.Y - 0.475 + Liquid.Size.Y/2. | `Glass` (480), `Liquid` (240) | PASS |
| `bottle.fbx` | 1.27 x 1.38 x 2.2 | 1928 (2000) | Grip = centre of the label band, 0.62 above the bottle bottom; Bottle, Cap and Label share it as file origin. Bottle part bbox z 0-2.0, centre 1.0: grip = Bottle.Position - 0.38 (up axis). Liquid base 0.50 below the grip = Bottle.Position - 0.88; Liquid.Position = that + Size.Y/2. | `Bottle` (480), `Cap` (720), `Label` (600), `Liquid` (128) | PASS |
| `table.fbx` | 10.2 x 5.75 x 6.3 | 1652 (2000) | Bottom centre (floor), both parts. DuelTable bbox centre is 1.80 above the floor, so top = Position.Y + 1.80. | `DuelTable` (1456), `Divider` (196) | PASS |
| `chair_default.fbx` | 3 x 2.76 x 5.14 | 1828 (3000) | Bottom centre (floor). | `Chair_Default` (1828) | PASS |
| `chair_throne.fbx` | 3.52 x 3.2 x 7.11 | 1780 (3000) | Bottom centre (floor), both parts. | `Chair_Throne` (1748), `Glow` (32) | PASS |
| `chair_gamer.fbx` | 3.42 x 3.24 x 5.85 | 2100 (3000) | Bottom centre (floor), both parts. | `Chair_Gamer` (1848), `Glow` (252) | PASS |
| `chair_candy.fbx` | 2.95 x 3.78 x 6.68 | 2768 (3000) | Bottom centre (floor), both parts. | `Chair_Candy` (2600), `Glow` (168) | PASS |
| `chair_lava.fbx` | 3.59 x 3.18 x 6.75 | 748 (3000) | Bottom centre (floor), both parts. | `Chair_Lava` (396), `Glow` (352) | PASS |
| `chair_cloud.fbx` | 6.06 x 3.52 x 5.04 | 1836 (3000) | Bottom centre (floor), both parts. | `Chair_Cloud` (1176), `Glow` (660) | PASS |
| `palm_tree.fbx` | 8.74 x 8.55 x 10.18 | 1504 (2000) | Bottom centre of the trunk (floor). | `PalmTree` (1504) | PASS |
| `rock_a.fbx` | 4.06 x 2.99 x 2.09 | 324 (1000) | Bottom centre (floor). | `Rock_A` (324) | PASS |
| `rock_b.fbx` | 4.22 x 2.72 x 2.4 | 216 (1000) | Bottom centre (floor). | `Rock_B` (216) | PASS |
| `rock_c.fbx` | 3.63 x 2.62 x 3.61 | 324 (1000) | Bottom centre (floor). | `Rock_C` (324) | PASS |
| `fence_segment.fbx` | 8.67 x 0.67 x 3.57 | 1008 (2000) | Bottom centre (floor). | `FenceSegment` (1008) | PASS |
| `lantern_post.fbx` | 2.42 x 2.42 x 8.64 | 1248 (2000) | Bottom centre (floor), both parts. | `LanternPost` (1204), `Glow` (44) | PASS |
| `leaderboard_frame.fbx` | 14.17 x 1.37 x 14.24 | 1460 (2000) | Bottom centre (floor), all parts. | `LeaderboardFrame` (1308), `Screen` (44), `Header` (108) | PASS |

## Notes per model

- **glass**: Liquid is a straight cylinder (r 0.385, full height 1.115) with a lighter top surface, so a Y-scale never pokes through the flared wall. Fill f (0-1): Liquid.Size.Y = 1.115*f with the base fixed. Glass: Material Glass, Transparency ~0.5. Liquid: SmoothPlastic; tint by Color for other drinks (vertex colours multiply).
- **bottle**: Squat soda bottle (plan.md): rounded shoulders, ribbed cap, two label colours plus a front badge (badge faces -Y). Pour spout = neck top, (0, +1.38, 0) from the grip = +1.0 above the Bottle part's bbox centre; pour axis = bottle up. Liquid: straight cylinder r 0.54, full height 0.86; amount a (0-1): Size.Y = 0.86*a with the base fixed. Bottle shell: Material Glass, Transparency ~0.4. Paint is rotation-proof (no top-light), so tilting is fine.
- **table**: Top surface at 3.60 studs, 10.2 x 5.2 studs of honey-oak planks, long side along X. Players sit side by side on the +Y (back) side facing -Y (front). The player side has no apron: knees clear up to the plank backing underside at 3.02 (0.89 above the 2.13 cushion top); front and side aprons bottom out at 2.71. Legs at X +-4.55. Divider: separate part on X = 0, 0.5 thick, 2.7 above the top, Y -2.4 to +3.2, on two small feet. Lanes: glass at X -/+2.5, bottle at X -/+3.6, both Y +0.8.
- **chair_default**: 'Corner Diner' look from plan.md. Seat (cushion) top at 2.13 studs; wooden seat at 1.83. Backrest on +Y; the sitter faces -Y.
- **chair_throne**: Glow = gems (centre ruby, spike tips). Neon in Studio.
- **chair_gamer**: Glow = cyan LED strips + hub ring. Neon in Studio.
- **chair_candy**: Glow = sprinkles (Neon, or leave as plain plastic). Body is near-symmetric; sprinkles are random.
- **chair_lava**: Glow = lava cracks + spike tips (Neon orange). Rock is deliberately irregular.
- **chair_cloud**: Glow = rainbow arch (Neon). Cloud seat top ~2.0 studs.
- **palm_tree**: Leans toward +X. Fronds are thin closed slabs; CollisionFidelity Box or a trunk-only collider.
- **rock_a**: Flat-shaded faceted rock, light top / mid sides / dark underside.
- **rock_b**: Flat-shaded faceted rock, light top / mid sides / dark underside.
- **rock_c**: Flat-shaded faceted rock, light top / mid sides / dark underside.
- **fence_segment**: Tiles every 8 studs along X: the end posts sit on X = +-4, so neighbours share a post (identical overlap). Pickets face -Y.
- **lantern_post**: Glow = light core (Neon + PointLight).
- **leaderboard_frame**: Screen: front face (-Y, Roblox Front) for a SurfaceGui with the rows. Header: SurfaceGui title ("TOP POURERS"). Board face 11.3 x 7.1 studs.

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
| chair_default | 17 | yes | Finials and turned spindles are fussy at 64 px. |
| chair_throne | 17 | yes | Back gem is small. |
| chair_gamer | 17 | yes | Thin cyan strips are noisy. |
| chair_candy | 16 | yes | Seat slab is hard-edged next to the soft scoops. |
| chair_lava | 16 | yes | Cracks read as stuck-on slabs (body lightened after review). |
| chair_cloud | 14 | yes | Chair readability: top puffs merged into one back puff after review; not re-scored. |
| palm_tree | 17 | yes | Fronds are flat cards. |
| rock_a | 14 | yes | Moss cap added after review; not re-scored. |
| rock_b | 16 | yes | Moss caps are flat planes. |
| rock_c | 14 | yes | Moss cap added after review; not re-scored. |
| fence_segment | 17 | yes | Rails darkened after review for value contrast. |
| lantern_post | 17 | yes | Shaft thickened after review. |
| leaderboard_frame | 17 | yes | Board face is a dark void until the SurfaceGui is on it. |

Kit-wide: v2 cartoon pass, scored blind against v1: every model is better than or equal to v1, and the set as a whole reads clearly more cartoon and appealing. After the review, small fixes went into the cloud chair, rock_a, rock_c, the lava chair, the fence and the lantern; those were not re-scored. The weakest remaining point: the clear glass and bottle shells may read faintly under Roblox Glass.
