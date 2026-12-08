# Variant B: blocky toy, matches the v6 chairs

Direction: the v6 chair language on the props. Box and octagon (8 flat facets) shapes, crisp 1-segment bevels, flat bright colour blocks, trims 0.02-0.05 proud.
Octagonal tumbler with a stepped foot and a chunky white rim band. Faceted octagonal bottle with a stepped shoulder, a square red cap and a wrap label. Slab table with plank panels, block legs, a post-ended divider and orange/pink end panels.

| Model | Parts (tris) | Total / cap | Gate |
|---|---|---|---|
| glass | Glass 416, Liquid 384, Trim 384 | 1,184 / 2,500 | PASS |
| bottle | Bottle 1,056, Cap 616, Liquid 384, Label 728 | 2,784 / 3,000 | PASS |
| table | DuelTable 1,428, Divider 176 | 1,604 / 3,000 | PASS |

Contract kept: yes.
- Glass part: 1.06 x 1.06 x 1.48, origin at the bottom centre. The octagon's flats face +-X and +-Y with apothem 0.53 at the rim, so the corners reach r 0.574 on the diagonals.
- Glass inner wall: apothem 0.44 at the bottom to 0.48 at the top, which clears the r 0.42 Liquid. The floor is at 0.195.
- Bottle part: 1.2 x 1.2 x 2.0, apothem 0.60. "Max radius 0.6" is read as the bbox half-width. The corners reach 0.65 on the diagonals. Only the bbox matches v5. ViewModel's GLASS_R = 0.53 rim point lands on the +X flat.
- Bottle inner wall: apothem 0.55 up to z 1.13, then steps in. This clears the r 0.535 Liquid, whose top is at 1.12. The spout (neck top) is at 2.0 and the origin is the grip, 0.62 up.
- Liquids are the same as v5: 32-sided cylinders, #D6D6D6 with a white top.
- DuelTable: 10.5 x 5.5, top surface exactly 3.60. Nothing sits below 3.05 in y 1.5-2.75 except the legs at x +-4.4 (the end aprons stop at y 1.4).
- Divider: 0.58 wide and 0.56 tall (3.60 to 4.16), at X = 0. It rests on a darker centre runner in the table top (x +-0.18, top 3.60), so nothing floats.

Things to check:
- Player colours: orange is at Blender -X and pink at +X, to match the review scene (orange juice in lane x -2.5). v5 had orange at +X. Check against the lane order in Studio and swap the two colours in m_table if needed.
- The glass rim band (opaque Trim) sits at z 1.405-1.475, above the 100 % liquid line at 1.365. A full glass and the 100 % tick stay visible.
- Extra parts stick out past the part bboxes: the glass Trim rim band reaches apothem 0.558 and the bottle Label reaches 0.64. The Cap top is at 2.15, above the 2.0 spout, as in v5.
- The label covers the 3 side flats on each side. The front and back flats stay clear, so the liquid level shows through them. A blocky orange badge sits on each front diagonal.
- Review renders only: the shells have backface culling (Roblox meshes are single-sided) and cast no shadow. EEVEE shadowed the 0.45-alpha shell like an opaque one, which turned the juice grey. Exports are unaffected.
- The brief's camera looks down at the table, so no sky shows and the front edge of the table is cropped.
