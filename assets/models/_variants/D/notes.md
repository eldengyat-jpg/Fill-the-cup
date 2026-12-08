# Variant D: game-show arcade duel

The table is a competition stage piece: a two-tone top (orange half, pink half) inside a white edge band, deep-tone end stripes, a navy rail divider with a gold scoreboard fin, and a cyan Neon `Glow` strip along the front edge, up the divider nose and along the divider top. The podium front has a gold star per player.
The glass is a sporty tumbler with a yellow `RimBand` and a navy `BaseRing` puck with a white stripe. The bottle is a squeeze bottle with a navy grip sleeve (`Label`, with yellow edges and cyan ribs) and a yellow pull-top `Cap` with a white nozzle.

| Model | Tris (cap) | Parts | Gate |
|---|---|---|---|
| glass | 2,368 (2,500) | Glass 960, Liquid 384, RimBand 384, BaseRing 640 | PASS |
| bottle | 2,952 (3,000) | Bottle 1,248, Cap 704, Liquid 384, Label 616 | PASS |
| table | 1,736 (3,000) | DuelTable 1,308, Divider 392, Glow 36 | PASS |

Contract kept: **yes**. `build.py` checks it on every run, and every check prints `OK`:
- Glass bbox 1.06 x 1.06 x 1.48.
- Bottle z 0-2.0, r 0.6.
- DuelTable 10.5 x 5.5, top 3.600.
- Divider 0.58 wide x 0.58 tall.
- Knee room: no table vertex below z 3.05 in y 1.5-2.75 except the legs at (+-4.4, 1.9).
- No shell vertex inside either liquid.

Odd or worth knowing:
- **Orange is at Blender -X and pink at +X**, so each half matches its lane colour in `scene_game.png`. v5 put orange at Blender +X (= Roblox lane 1). Check the mapping in Studio, and swap the two colours if a lane sits on the wrong half.
- **`Glow` needs Neon in Studio.** It is one flat cyan colour (no AO or bevel shading). The renders fake Neon with an emission material.
- **The podium front, stars and front Glow strip barely show from the game camera.** It looks down on the top. They do show in `previews/table.png` and from the side.
- **The bottle `Label` sleeve sticks out to r 0.642**, as v5's label did. The `Bottle` part itself stays within r 0.6.
- **The `Cap` nozzle top is at z 2.18**, above the 2.0 spout point.
- **The `RimBand` sits at z 1.395-1.462**, clear of the 100 % tick (1.34-1.39).
- **The `BaseRing` swallows the glass foot** (z 0-0.20) and stays under the liquid base at 0.205.
- **The renders turn off shadows from the shells.** Otherwise the clear shell shades the juice grey in EEVEE.
- **The juice still looks pale through the shell.** That is the 45 % shell alpha the brief asks for.
