# Variant E: big and readable, concept scale

Glass and bottle at the w8 concept sheet scale (glass 2.0 tall x 1.4 wide, bottle 2.78 tall x 1.3 wide), so they read
from the game camera. The table is a chunky orange concept-sheet table (w2) with an orange and a berry player stripe.

## Gate and budgets (LihFolk gate, all parts)

| Model | Parts (tris) | Total / cap | Gate |
|---|---|---|---|
| glass | Glass 960, Liquid 384, Trim 888 | 2,232 / 2,500 | PASS |
| bottle | Bottle 1,488, Cap 624, Liquid 384, Label 408 | 2,904 / 3,000 | PASS |
| table | DuelTable 1,068, Divider 152 | 1,220 / 3,000 | PASS |

`build.py` also asserts these on every run:
- each straight liquid clears the faceted inner wall at every height (minimum clearance: glass 0.014, bottle 0.017);
- the table top is exactly 3.600, the table is 10.5 x 5.5, knee room is clear, and the divider is within its limits.

## Contract

**The glass and bottle size contract is NOT kept. This is on purpose (direction E).** The part names are unchanged:
Glass + Liquid + Trim, Bottle + Cap + Liquid + Label. The liquids are still straight cylinders, near-white, with the
origin at the base.

**The table contract is kept:**
- top at z 3.60, bbox 10.5 x 5.5, origin at the bottom centre;
- slab underside at 3.05, nothing on the sitters' side (+Y) below that except the legs at x +-4.4, y +-1.9;
- the end aprons stop at y +-1.4;
- Divider at X = 0, 0.52 tall (3.60 to 4.12), 0.5 wide.

## New numbers the game scripts would need (ViewModel, WorldBuilder, TableClient)

| | v5 contract | Variant E |
|---|---|---|
| Glass part bbox | 1.06 x 1.06 x 1.48 | 1.40 x 1.40 x 2.00 (Trim rim ring makes the set 1.43 wide) |
| Glass rim radius / height | 0.53 / 1.48 | 0.70 / 2.00 (base radius 0.53, clearly tapered) |
| Glass liquid r / base / full height | 0.42 / 0.205 / 1.16 | 0.45 / 0.30 / 1.56 |
| Glass liquid base in Roblox | Glass.Position.Y - 0.535 | Glass.Position.Y - 0.70 |
| Bottle part bbox height (bottom to spout) | 2.00 | 2.55 (max radius 0.65 = 1.30 wide) |
| Bottle total height with cap | about 2.1 | 2.775 (label panels make the set 1.39 wide) |
| Bottle grip above bottom | 0.62 (grip = Bottle.Position - 0.38) | 0.80 (grip = Bottle.Position - 0.475) |
| Bottle liquid r / base / full height | 0.535 / 0.12 / 1.00 | 0.575 / 0.25 / 1.37 (base 0.55 below the grip) |
| Spout (neck top) above bottom | 2.00 | 2.55 (1.75 above the grip) |

## Scene and oddities

- **Bottle moved out to x -/+3.9.** At the brief's spot (x -/+3.7, y 0.8) the bottle footprint overlaps the glass
  footprint by 0.008 studs. At x -/+3.9 they clear by 0.17. The pour animation or bottle rest position in the
  scripts would need the same change.
- **Stripe colours.** Orange is at -X and berry at +X, to match the review scene lanes (orange juice at x -2.5).
  v5 had orange at Blender +X, and its notes say to check the lanes in Studio. To match v5, swap the two colours in
  `m_table` (one line) before shipping.
- **Air ring.** The glass is clearly tapered and the liquid is a straight cylinder. This leaves a visible air ring
  between the juice and the wall near the top (0.18 at the 100 % line). This comes from the straight-cylinder
  contract, not a bug.
- **Star fix.** The star is built facing -Y and then turned 26 degrees about Z after its bevel. `B.star` with a Z
  rotation gives degenerate bevel faces, which fail gate checks A5 and A17.
- **Scene render settings.**
  - The shells use backface culling.
  - The shells cast no shadow. EEVEE shadows a blended shell as solid, which turned the juice grey.
  - The juice still looks pastel, because the light-blue shell at alpha 0.45 sits over it.
