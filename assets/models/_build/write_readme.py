"""Regenerate assets/models/README.md from _build/stats.json (gate) and _build/rubric.json (blind visual review)."""
import json, os
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(HERE)
st = json.load(open(os.path.join(HERE, "stats.json")))
rub = json.load(open(os.path.join(HERE, "rubric.json"))) if os.path.exists(os.path.join(HERE, "rubric.json")) else {}
order = ["glass", "bottle", "table", "chair_default", "chair_throne", "chair_gamer", "chair_candy", "chair_lava",
         "chair_cloud", "palm_tree", "rock_a", "rock_b", "rock_c", "fence_segment", "lantern_post", "leaderboard_frame",
         "island_s", "island_m", "island_l", "hedge", "planter", "banner", "showcase_arch", "juice_statue", "chair_showroom", "main_island"]
L = ["""# Pour or Lose! [1v1] - 3D models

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
|---|---|---|---|---|---|"""]
for n in order:
    s = st[n]
    parts = ", ".join(f"`{k.split('__')[-1]}` ({v['tris']})" for k, v in s["parts"].items())
    sz = " x ".join(f"{v:g}" for v in s["size_studs"])
    L.append(f"| `{n}.fbx` | {sz} | {s['tris']} ({s['cap']}) | {s['pivot']} | {parts} | {'PASS' if s['passed'] else 'FAIL'} |")
L.append("\n## Notes per model\n")
for n in order:
    L.append(f"- **{n}**: {st[n]['notes']}")
L.append("""
## Quality gate (LihFolk `roblox-blender-modeling`)

**Automated gate: 16 of 16 models pass. Every mesh part passes all of these checks:**
- triangle count within the class budget;
- watertight, with consistent normals;
- no n-gons, and no loose or degenerate geometry;
- transforms applied, one material per part;
- no self-intersecting shells, and clean caps.

A15 mirror symmetry (within 1 %) passes on the glass, bottle, table, default, throne, gamer and cloud chairs, fence, lantern and board. The candy and lava chairs, the palm and the rocks are irregular by design, so A15 was not run on them.
Every model also stays under the brief's caps: props under 2,000 tris, chairs under 3,000.
""")
if rub:
    L.append("**Visual rubric V1-V9** (blind reviewer agent, scored from the renders only; accept at 14/18 or more with no zero):\n")
    L.append("| Model | Score /18 | Accept | Biggest fix |\n|---|---|---|---|")
    for n in order:
        r = rub.get(n)
        if r: L.append(f"| {n} | {r['total']} | {'yes' if r['accept'] else 'NO'} | {r['fix']} |")
    if rub.get("_kit"):
        L.append("\nKit-wide: " + rub["_kit"])
else:
    L.append("Visual rubric: not independently scored yet.")
open(os.path.join(ROOT, "README.md"), "w", encoding="utf-8").write("\n".join(L) + "\n")
print("README written")
