# Variant C: retro soda-shop diner

Direction: a 1950s soda fountain. Fluted soda glass with a heavy faceted base and a cherry-red rim, aqua ribbed soda bottle with a red crown cap.
Table: teal-and-cream checker formica, two-tone chrome edge, red aprons, chrome pedestal legs with red collars, red divider with a chrome rail. It pairs with the cream/red/chrome v6 chairs.

| Model | Parts (tris) | Total | Budget | Gate |
|---|---|---|---|---|
| glass | Glass 1008, Liquid 384, Rim 288, Base 192 | 1872 | 2500 | PASS |
| bottle | Bottle 1240, Cap 200, Liquid 384, Label 480 | 2304 | 3000 | PASS |
| table | DuelTable 2080, Divider 444 | 2524 | 3000 | PASS |

(Per-part tris are in `_build/stats.json`.)

Contract kept: yes.
- Glass bbox 1.06 x 1.06 x 1.48, origin bottom centre. Liquid r 0.42, base 0.205, full 1.16. The inner wall stays at r 0.428 or more from 0.205 up.
- Bottle z 0 to 2.0 (the cap reaches 2.075, as in v5), max r 0.6, origin is the grip at 0.62. Liquid r 0.535, base 0.12, full 1.0. Inner wall r 0.54 to 0.552.
- DuelTable 10.5 x 5.5, top 3.60, legs at x +-4.4 y +-1.9. There is no apron on the +Y side; the end aprons stop at y 1.35.
- Divider at X 0: 0.59 tall, 0.48 wide.
- No tick marks.

Extra opaque parts:
- Glass: `Rim` (red band under the clear lip) and `Base` (frosted 12-facet puck inside the heavy base, below the floor at z 0.195).
- Bottle: `Label` (cream neck collar with red pinstripes, above the liquid so it never hides the level).

Odd things:
- The rim band sticks out 0.014 past the glass wall, but stays inside r 0.53.
- The review renders turn off shadow casting for the shells. Otherwise the closed shell shadows the juice and it reads brown.
  The remaining peach / lilac tint comes from the 45 % alpha shell that the brief sets.
  In Studio, check whether the transparent Glass and Bottle cast shadows (CastShadow off if the juice looks dark).
- The ribs and flutes are vertex-colour stripes plus a 0.014 to 0.035 radius step. They show up close and fade at game distance.
- The game camera does not show the table legs; see `previews/table.png`.
