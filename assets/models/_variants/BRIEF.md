# Glass / bottle / table mock-up variants (2026-12-08)

The owner is not sold on v5 (`assets/models/_build/build_props_v5.py`, review sheet `docs/screens/props-v5-review.png`).
Each variant agent builds ONE full set (glass + bottle + duel table) in its own art direction, renders it, and reports.
A blind judge then picks the best. Game: "Pour or Lose! [1v1]", a bright cartoon Roblox 1v1 juice-pouring duel
(trend "sit at a table 1v1" games). Genre conventions only; never copy a specific game.

## Inputs
- Concept sheets (owner-approved direction): `assets/ui/sheets/world/w8_bottle_and_glass.webp`, `w2_duel_table.webp`.
- In-game now: `docs/screens/audit-2026-12-08/05-table.jpg`. Chairs style (blocky v6): `assets/models/previews/chair_default.png`.
- Builder library: `assets/models/_build/build_models.py` (class `B`: box, cyl, lathe, ball, star, gem, loft; helpers
  `torus`, `prism`, `origin`, `paint_top`, `render`, `run`). Working example to copy: `assets/models/_build/build_props_v5.py`.
- Blocky style helpers (bx, mbx, BB paint): `assets/models/_build/build_chairs_v6.py`.
- Modelling rules: the LihFolk skill at
  `C:\Users\Administrator\.claude\plugins\cache\lihfolk\lihfolk\2.5.0\skills\roblox-blender-modeling\SKILL.md`.

## Contract (keep it, or the game scripts break)
Part names: Glass + Liquid (+ optional extra opaque parts with other unique names), Bottle + Cap + Liquid (+ optional
`Label` or other unique names), DuelTable + Divider (+ optional unique extras).
- Glass part: bbox 1.06 x 1.06 x 1.48 (rim radius 0.53), origin bottom centre. Liquid: cylinder r 0.42, base at z 0.205,
  full height 1.16, near-white vertex colour (#D6D6D6, top face #FFFFFF; the game tints it per drink and scales it on Z
  from its base). The inner wall must clear the liquid at every height.
- Bottle part: z 0 to 2.0, max radius 0.6, origin = grip point 0.62 above the bottom (Bottle, Cap, extras share it).
  Liquid: cylinder r 0.535, base z 0.12, full height 1.0, near-white; inner wall must clear it. Spout = neck top at z 2.0.
- DuelTable: bbox 10.5 x 5.5, top surface exactly z 3.6, origin bottom centre. Sitters' side is +Y: nothing below
  z 3.05 between y +1.5 and +2.75 except the legs at x +-4.4, y +1.9 (knee room). Divider sits on top at X = 0,
  at most 0.6 tall, at most 0.6 wide.
- No modelled tick marks on the glass (the game adds 25/50/75/100 % ticks).
- Budgets: glass set <= 2,500 tris, bottle set <= 3,000, table set <= 3,000. Vertex colours, one white material.
- Variant E only may break the size contract (see its direction); say so clearly in its notes.

## Output (only inside your own folder `assets/models/_variants/<LETTER>/`)
- `build.py` (copy of the v5 pattern; set `ns["ROOT"]` to your folder, `ns["REVIEW"]` to `<folder>/review`, and
  `os.makedirs(<folder>/_build)` before `run()` because run() writes `<ROOT>/_build/stats.json`).
  Run headless: `"/c/Program Files/Blender Foundation/Blender 5.1/blender.exe" -b --factory-startup --python build.py`.
- `review/scene_game.png` (1280x720): THE key image. Table at the origin, an R15-sized chair
  (`bpy.ops.import_scene.gltf` on `assets/models/glb/chair_default.glb`) behind each lane on the +Y side at x +-2.5,
  y about +3.6, facing -Y. Lane at x -2.5: glass at (-2.5, +0.2, 3.6), bottle at (-2.5 - 1.2, +0.8, 3.6) (bottle origin
  is its grip, so put its bottom on 3.6). Lane at x +2.5: glass at (2.5, 0.2, 3.6), bottle at (3.7, 0.8, 3.6).
  Juice: lane -2.5 orange (1.0, 0.33, 0.0) glass 70 % / bottle 60 %; lane +2.5 berry (0.85, 0.1, 0.45) glass 45 % /
  bottle 80 % (scale the Liquid on Z from its base). Shells about 55 % transparent (Principled alpha 0.45, blended).
  Camera like the game: at (0, -9.5, 12.1) looking at (0, 2.0, 4.3), lens about 35 mm. EEVEE, warm sun, sky-blue
  world, a big flat grass-green ground plane (#4ACA46) at z 0. No text in the image.
- `review/closeup.png` (1024x512): glass and bottle side by side at the same game look, close camera.
- The normal previews/FBX/GLB that run() writes into your folder.
- `notes.md`: the direction in two lines, tris per model, gate PASS/FAIL, contract kept yes/no, anything odd.

## Rules
- Touch nothing outside your own folder: not `assets/models/*.fbx`, not `_build/stats.json`, not src/, not git.
- Headless Blender only. Do not use the Blender MCP or Roblox Studio tools (other sessions use them).
- Look at your own renders and fix obvious problems (floating parts, z-fighting, unreadable shapes) before reporting.
- Final reply: under 120 words: folder, what the direction is, gate results, and the path of scene_game.png.
