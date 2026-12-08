# Variant A: concept-faithful, polished

Direction: match the owner's sheets w8 (bottle and glass) and w2 (duel table) as closely as the size contract allows.
Bright, saturated, clean shapes with small bevels, flat vertex colours, no new style ideas.

## Models
| Set | Tris (cap) | Parts (tris) | Gate |
|---|---|---|---|
| glass | 2,120 (2,500) | Glass 1,024, Liquid 384, Trim 712 | PASS |
| bottle | 2,856 (3,000) | Bottle 1,248, Cap 864, Liquid 336, Label 408 | PASS |
| table | 1,148 (3,000) | DuelTable 996, Divider 152 | PASS |

- Glass: outer wall tapers from r 0.447 at the foot to 0.53 at the lip. That is the most taper the straight r 0.42 liquid allows: the wall is 0.036 thick at the liquid base. Thick clear base (floor at 0.195) with a frosted puck inside it. Rolled lip bead plus a white lip ring. Gold star at z 1.27 on the -Y side, 30 deg toward +X. Extras live in `Trim` (opaque).
- Bottle: straight body r 0.60, round shoulders, r 0.25 neck, spout at z 2.0. `Cap` holds an opaque pale collar ring and a red cap with 16 grip ribs and a lighter top disc. `Label` is yellow side panels with red stripes on +-X, so the juice level shows through the front.
- Table: darker orange border slab (z 3.06 to 3.52) and a lighter raised top (top 3.60). Orange stripe at -X, pink stripe at +X. Front apron, plus end aprons that stop at y 1.47. Chunky 0.9 square legs at x +-4.4, y +-1.9. Wooden divider bar with a lighter cap: 0.56 wide, 0.50 tall.

## Contract kept: yes
- Glass part bbox 1.06 x 1.06 x 1.48, origin bottom centre. Liquid r 0.42, base 0.205, full height 1.16, #D6D6D6 with a white top.
- Bottle part z 0 to 2.0, max r 0.60, origin at the grip (0.62). Liquid r 0.535, base 0.12, full height 1.0.
- `build.py` asserts that every liquid vertex clears the faceted inner wall at 100 %, 50 % and 2 % fill. Smallest margins: glass 0.005, bottle 0.007, both at the liquid base.
- Table bbox 10.5 x 5.5, top 3.60. Nothing lies below 3.05 in y 1.5 to 2.75 except the legs. Divider sits at X 0 and is at most 0.6 x 0.6.
- No tick marks. One white material with vertex colours.

## Odd / for the judge
- Two extras stick out past the Glass/Bottle part bbox, which the contract allows for extras:
  - `Trim` lip ring reaches r 0.539, against the 0.53 rim.
  - `Label` panels reach r 0.634.
- The stripes match the brief scene: orange at -X. In game, lane 1 is orange (WorldBuilder `buildLane(.., 1, C.orange)`) at Roblox x -2.5, which is Blender +X after the FBX axis flip. If this table ships, swap the two stripe colours in `m_table`.
- In `scene_game.png` the shells do not cast shadows. With shadows on, a shell darkens the juice inside it to grey.
  - The shell walls in front of the juice use a paler tint (#E8F5FF). The lip, base and bottle shoulders keep the light blue (#BFE6FF) for the outline. Light blue is close to orange's complement, so full light-blue walls turned the orange juice grey.
  - Orange still reads as peach at alpha 0.45. If the juice should pop more in game, a shell Transparency of about 0.65 to 0.7 would help.
- The game's tick marks sit at the glass bbox front face (r 0.50 to 0.55). With the tapered wall they stand off the glass by up to about 0.003 at 25 %. That is still touching at play distance, but check it in Studio.
