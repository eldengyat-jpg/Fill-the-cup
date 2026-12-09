# Cup and drink icon prompts (v6 glass and bottle)

These prompts redraw the 2D cup and drink icons so they match the v6 3D glass and bottle (commit 0cfce9c).
The image tool is not chosen yet, so every prompt stands alone:
- paste one whole quote block per message; two sheet prompts make 11 of the 12 icons;
- the **Negative** line works inline ("Avoid: ...") or pasted into a separate negative-prompt field.

Each sheet is a 3 x 2 grid of exact 512 x 512 cells, so cutting it gives finished icons. Sheets can drift in size
and position, so the fit step below lines every cut icon up with the empty cup before upload.

Sources:
- `src/shared/Catalog.luau`: the icon list;
- `src/client/TableClient.client.luau`: the cup and liquid code (lines 141, 255–272, 470–530);
- `assets/models/previews/glass.png`, `assets/models/previews/bottle.png`, `assets/models/_build/review/scene_game.png`;
- `assets/models/_variants/E/notes.md` and `assets/models/_build/build_props_v6.py`: sizes and colours.

---

## What this covers

| # | File (`assets/ui/icons2/`) | Catalog key | Where it shows |
|---|---|---|---|
| 1–8 | `drink_<id>.png` (8 files) | `Catalog.drinks[i].icon` | shop cards (108 px), the top-bar drink icon (90 px), the glass that flies and tips in the pour animation (96 px), the leaderboard banner (tangerine, 72 px) |
| 9 | `hud_cup_empty.png` | `ICONS.cupEmpty` | the 5 round-win cup sockets on each top-bar plate (36 px) |
| 10 | `hud_cup_liquid.png` | `ICONS.cupLiquid` | the white liquid mask inside each socket, tinted to the drink colour and clipped from the bottom to show the pour |
| 11 | `ab_perfect.png` | `ICONS.perfect` | the Perfect Pour ability button (bottle pouring into a glass) |
| 12 | `ab_steal.png` | `ICONS.steal` | the Juice Steal ability button (a straw in a glass) |

Not covered, on purpose:
- **Cup skins:** none exist. `Catalog` has no cup cosmetics. Drinks are the only cup cosmetic, and they change liquid colour only.
- **`hud_cup_full.png`:** in the folder but not in `Catalog` or any script. It is unused, so there is no prompt.
- **A bottle-only icon:** no script shows one. The bottle appears only in Perfect Pour.
- **Trophy (`ICONS.trophy`):** a prize cup, not a drink cup. It stays as it is.
- **The how-to-play board** (`WorldBuilder.luau` line 587, `docs/how-to-play-graphic-prompt.md`): a full illustration, not an icon. If it shows the old glass, redo it from that doc.

---

## The liquid band (hard rule)

`TableClient.client.luau` line 141:

```lua
local CUP, LIQ_LOW = 36, 1 - 437 / 512 -- cup liquid art spans y 126..437 of its 512 px frame
```

The cup socket shows the liquid mask inside a clip frame that grows from the bottom:
- **empty** shows rows 437–512 of the mask;
- **full** shows the whole mask.

So on the 512 x 512 canvas, all liquid art must sit between **y 126 (the full surface, top)** and **y 437 (the bottom of the liquid)**:
- Anything below y 437 shows in an empty cup.
- Anything above y 126 is a fill the game never reaches.

The rule covers every icon that shows liquid:
- the cup and the mask;
- the 8 drinks, so they line up with the cups;
- Perfect Pour and Juice Steal, including the bottle contents and the pour stream.

Foam, whipped cream and bubbles count as liquid. Garnishes, straws, hands and sparkles do not.

On a 3 x 2 sheet of 512 cells the band repeats in each cell: row 1 is y 126–437, row 2 is y 638–949. If a tool renders
cells at 1024, double every number (y 252 to 874), and downscale to 512 with a smooth filter before checking.

The prompts give the band as a percentage too (25 % to 85 % from the top), because most image tools ignore pixel numbers.
Expect to fix the position by hand. See "Fit step" below.

---

## Shared glass geometry (cup and drinks use the same glass)

The v6 glass is 2.0 tall, rim radius 0.70, base radius 0.53: a clearly tapered tumbler. With the liquid band fixed at
126–437, the 3D proportions give this layout on the 512 canvas. Draw the cup and all 8 drinks with this exact
silhouette, position and camera angle:

| Part | Where on the 512 canvas |
|---|---|
| View | front-on, camera slightly above, so the rim reads as a flat ellipse |
| Rim ring (outer) | x 106–406 (300 px wide), ellipse from y 60 (back edge) to y 112 (front edge) |
| Walls | straight, tapering from 300 px wide at the rim to 230 px wide at the base |
| Liquid (full) | top surface ellipse from y 126 (back) to about y 160 (front), body down to y 437, following the inner wall |
| 100 % star | small gold five-point star on the front wall, left of centre, at the front edge of the full surface (about x 190, y 150–180), tilted about 15° |
| Frosted base | thick, solid, frosty pale blue puck from y 437 to y 495, about 230 px wide |
| Outline | thick ink outline, about 12 px at 512, round joins, around the whole glass |

At 3D scale the glass is about 1.43 tall per 1 wide. Keep that: the glass is clearly taller than wide, unlike the old
squat cup.

**Palette** (from `build_props_v6.py`; cartoon-pushed where noted):

| Thing | Hex |
|---|---|
| Outline ink | `#160F2B` (house ink, `docs/style-guide.md`) |
| Glass tint | `#DDF2FF`, shading to `#A9D4F5` on the shadow side |
| Frosted base | `#E3F5FF`, with a `#BFE3FA` inner edge |
| Rim ring | `#F4FBFF` (near white), one `#FFFFFF` shine |
| 100 % star | `#FFC93C`, `#FF9F1C` shadow, `#FFF3B0` shine |
| Bottle shell | the glass tint, `#DDF2FF` |
| Bottle cap | `#F2353D`, ribs `#D92A32`, top disc `#FF6B6B` |
| Bottle label | panel `#FFD23A`, top and bottom bands `#E8243A` |

Drink colours come from `Catalog.drinks` and are listed in each drink prompt.

---

## Shared style block

Both sheet prompts start with a sheet version of this text, and the mask fallback with a short version. Edit it here first, then copy the change into each prompt.

> Style: a single bright, chunky cartoon game UI icon in a polished mobile-game style. Thick dark-navy outline (#160F2B) around every shape, about 12 px at 512 px, with round joins. Soft cel shading with one highlight tone and one shadow tone, saturated candy colours, slightly exaggerated proportions, small white shine marks. Light comes from the upper left. Front-on view with the camera slightly above. One object, centred, filling the square canvas with a small margin. Square 512 x 512 (or 1024 x 1024) PNG with a fully transparent background (alpha). If transparency is not possible, use a solid flat #FF00FF magenta background with no gradient and no shadow. No text, no letters, no numbers, no labels, no logos, no watermark, no ground shadow, no border, no frame. Original design only.

**Shared negative** (each prompt adds its own items):

> Avoid: text, letters, numbers, logos, real product labels or brand marks, watermark, signature, background scene, gradient background, checkerboard pattern drawn into the image, drop shadow on the background, frame or border, photorealism, 3D render look, thin or sketchy outlines, grey outlines, multiple objects, cropped edges, perspective from below, motion blur, noise.

---

## Prompts

There are 2 sheet prompts for 11 icons. The liquid mask is traced in an editor, not generated (see "Liquid mask" below).

**Sheet layout (both sheets):**
- 1536 x 1024, 3 columns x 2 rows.
- Each cell is exactly 512 x 512, so a cut gives a finished 512 icon with no rescale.
- The liquid band applies inside each cell: row 1 is y 126–437, row 2 is y 638–949.

Order:
1. Generate Sheet A first.
2. When generating Sheet B, attach Sheet A as a reference image and add "match the glass in the reference exactly", if the tool allows it.
3. Sheet B repeats the empty cup in cell 6. Use it to check that both sheets drew the same glass, and keep the better of the two cups.

If the tool cannot make 1536 x 1024, use three 1024 x 1024 sheets of 2 x 2 cells of 512: cells A1–A4, then A5, A6, B1 and B2, then B3–B6. Keep the same glass text and change only the cell list and grid size.

### Sheet A: empty cup and drinks 1–5

Cells, left to right, top row first:

| Cell | File | Liquid |
|---|---|---|
| A1 | `hud_cup_empty.png` | none |
| A2 | `drink_water.png` | `#2FA8FF` |
| A3 | `drink_tangerine.png` | `#FF8A1E` |
| A4 | `drink_grape.png` | `#8E44E0` |
| A5 | `drink_blueraz.png` | `#1F5BFF` |
| A6 | `drink_cherrycola.png` | `#8B1428` |

> Style: a sprite sheet of bright, chunky cartoon game UI icons in a polished mobile-game style. Thick dark-navy outline (#160F2B) around every shape, about 12 px, with round joins. Soft cel shading with one highlight tone and one shadow tone, saturated candy colours, slightly exaggerated proportions, small white shine marks. Light comes from the upper left. Front-on view with the camera slightly above. The image is 1536 x 1024, split into an invisible grid of 3 columns and 2 rows of exactly 512 x 512 cells. Each icon is centred in its own cell with a small margin and never crosses into a neighbouring cell. Every glass is the same size, at the same spot in its cell. Fully transparent background (PNG with alpha). If transparency is not possible, use a solid flat #FF00FF magenta background with no gradient and no shadow. No text, no letters, no numbers, no labels, no logos, no grid lines, no watermark, no ground shadow, no border, no frame. Original designs only.
>
> All six icons use the same drinking tumbler, drawn identically each time. It is clearly taller than wide (about 1.45 to 1), with straight walls tapering from a wide rim to a narrower base (base about three quarters of the rim width). The glass is pale icy blue (#DDF2FF), slightly see-through, with a darker blue (#A9D4F5) shading band on the right wall and one white shine stripe down the left wall. It has a thick rolled near-white rim ring (#F4FBFF) drawn as a clean ellipse, and a thick solid frosted icy base like a pale puck (#E3F5FF), about one ninth of the glass height. A small chunky gold five-point star (#FFC93C, orange shadow, white shine), tilted slightly, sits on the front wall left of centre, about 30 % down from the top of the cell: it marks the "full" line. In each cell the rim ring is about 300 px wide, the rim ellipse runs from 12 % to 22 % down the cell, and the glass bottom sits at 97 % down. When a glass holds a drink, the drink fills it exactly to the star line. Its flat oval top surface starts 25 % down the cell and its bottom rests on the frosted base 85 % down the cell. No drink above 25 % or below 85 % of the cell. Drink colours are bold and saturated, shown clearly through the glass. Drinks have no straw. Each has one garnish hooked on the left side of the rim.
>
> Top row: (1) The tumbler empty and clean. The inside is one simple clear area from 25 % to 85 % down the cell, with a faint flat ellipse for the floor just above the frosted base. (2) Water: clear sky-blue water (#2FA8FF), lighter at the top, with three or four small air bubbles. Garnish: a bright yellow lemon wedge. (3) Tangerine Pop: bright tangerine-orange soda (#FF8A1E) with many small fizzy bubbles. Garnish: a round orange slice.
> Bottom row: (4) Grape Fizz: vivid purple grape soda (#8E44E0) with fizzy bubbles. Garnish: a small bunch of three purple grapes with a green leaf. (5) Blue Raspberry: electric royal-blue slushy (#1F5BFF), icy and grainy with tiny white flecks, flat on top with no dome. Garnish: two plump blue raspberries on a small pick. (6) Cherry Cola: dark cherry-red cola (#8B1428) with a thin band of pale pink foam at the very top (the foam is the top of the drink and starts 25 % down, not higher) and small bubbles. Garnish: one glossy red cherry with a stem.
>
> Negative: Avoid: text, letters, numbers, logos, real product labels or brand marks, watermark, signature, grid lines, background scene, gradient background, checkerboard pattern drawn into the image, drop shadow on the background, frame or border, photorealism, 3D render look, thin or sketchy outlines, grey outlines, icons crossing cell edges, glasses of different sizes or shapes, cropped edges, perspective from below, motion blur, noise, straw, umbrella, ice cubes sticking out, handle, stem, wine glass, mug, paper cup, squat short glass, faceted or cut-crystal glass, more than one star per glass, drink overflowing or spilling, drink above the rim, slushy dome or foam above the rim, pastel or washed-out drink colours, near-black or brown cola.

### Sheet B: drinks 6–8, both ability icons, and the empty cup again

| Cell | File | Liquid |
|---|---|---|
| B1 | `drink_sourapple.png` | `#7CE03A` |
| B2 | `drink_peach.png` | `#FFB38A` |
| B3 | `drink_strawlem.png` | `#FF6F9C` |
| B4 | `ab_perfect.png` | golden juice, `#FFC93C` |
| B5 | `ab_steal.png` | `#FF8A1E` |
| B6 | check copy of `hud_cup_empty.png` | none |

Layout inside cells B4 and B5 keeps all liquid in the band:
- **B4 bottle:** upper left of the cell, tipped about 110°. Its juice pools toward the neck and stays at or below 25 % down the cell. The spout is near x 300, y 230 of the cell.
- **B4 and B5 glass:** lower right of the cell, about 230 px tall. Rim near y 290, juice from about y 330 to y 437, frosted base below y 437.

> Style: a sprite sheet of bright, chunky cartoon game UI icons in a polished mobile-game style. Thick dark-navy outline (#160F2B) around every shape, about 12 px, with round joins. Soft cel shading with one highlight tone and one shadow tone, saturated candy colours, slightly exaggerated proportions, small white shine marks. Light comes from the upper left. Front-on view with the camera slightly above. The image is 1536 x 1024, split into an invisible grid of 3 columns and 2 rows of exactly 512 x 512 cells. Each icon is centred in its own cell with a small margin and never crosses into a neighbouring cell. Fully transparent background (PNG with alpha). If transparency is not possible, use a solid flat #FF00FF magenta background with no gradient and no shadow. No text, no letters, no numbers, no labels, no logos, no grid lines, no watermark, no ground shadow, no border, no frame. Original designs only.
>
> Every glass on this sheet is the same drinking tumbler (if a reference image is attached, match its glass exactly). It is clearly taller than wide (about 1.45 to 1), with straight walls tapering from a wide rim to a narrower base (base about three quarters of the rim width). The glass is pale icy blue (#DDF2FF), slightly see-through, with a darker blue (#A9D4F5) shading band on the right wall and one white shine stripe down the left wall. It has a thick rolled near-white rim ring (#F4FBFF) and a thick solid frosted icy base (#E3F5FF), about one ninth of the glass height. A small chunky gold five-point star (#FFC93C), tilted slightly, sits on the front wall left of centre, near the top: it marks the "full" line. In cells 1, 2, 3 and 6 the glass is drawn full size: rim ring about 300 px wide, rim ellipse from 12 % to 22 % down the cell, glass bottom at 97 % down. In those cells a drink fills it exactly to the star line: flat oval top 25 % down the cell, bottom on the frosted base 85 % down. Drink colours are bold and saturated. Drinks have no straw. Each has one garnish hooked on the left side of the rim. In every cell, all liquid stays between 25 % and 85 % of the cell height.
>
> Top row: (1) Sour Apple: neon lime-green drink (#7CE03A), lighter yellow-green at the top, a few small bubbles. Garnish: a crisp green apple slice with a white flesh edge. (2) Peach Cream: soft creamy peach-orange smoothie (#FFB38A), smooth and opaque, with a swirl of cream-white on the flat top, level with the drink (no whipped-cream dome). Garnish: a fuzzy peach slice with a pink blush. (3) Strawberry Lemonade: bright pink lemonade (#FF6F9C) with small bubbles and a few tiny strawberry seeds floating. Garnish: a whole red strawberry with green leaves and a thin yellow lemon wheel.
> Bottom row: (4) Perfect Pour: in the upper left of the cell, a chubby round juice bottle tipped well past sideways, neck pointing down to the right. It is clear pale icy-blue plastic with round shoulders, a short neck with a collar ring, and no cap. On each side of its body is a plain yellow label panel (#FFD23A) with red bands (#E8243A) along the top and bottom edges, with nothing written on it. Golden juice pools toward the neck. Its red ribbed screw cap (#F2353D, vertical grip ribs, lighter red top) pops off into the air with a small motion arc. A smooth glowing golden juice stream (#FFC93C, white-hot centre line) arcs from the open neck into a smaller copy of the tumbler in the lower right of the cell. The tumbler fills with glowing golden juice up to just below its star. Four-point gold sparkles around it. (5) Juice Steal: in the lower right of the cell, a smaller copy of the tumbler holding bright orange juice (#FF8A1E), about two thirds full, with a few bubbles. From the upper left, a cartoon hand in a purple sleeve cuff with a gold button reaches in sneakily and pinches a pink-and-white striped bendy straw that dips into the juice. The straw is empty. Three short yellow tick marks near the hand and a purple swoosh motion line on the left. (6) The tumbler empty and clean, full size, exactly as described above. The inside is one simple clear area from 25 % to 85 % down the cell.
>
> Negative: Avoid: text, letters, numbers, logos, real product labels or brand marks, writing or fruit pictures on the bottle label, watermark, signature, grid lines, background scene, gradient background, checkerboard pattern drawn into the image, drop shadow on the background, frame or border, photorealism, 3D render look, thin or sketchy outlines, grey outlines, icons crossing cell edges, glasses of different shapes, cropped edges, perspective from below, motion blur, noise, umbrella, ice cubes sticking out, handle, stem, mug, paper cup, squat short glass, more than one star per glass, drink overflowing or spilling, drink above the rim, whipped-cream dome, straw in the drink icons, juice inside the steal straw, cap still on the pouring bottle, long-necked glass bottle, wine bottle, jug, carton, can, realistic or creepy hand, pastel or washed-out drink colours, dark or olive green, beige or grey peach.

### Liquid mask (`hud_cup_liquid.png`)

**Main path: trace it from the final, cut `hud_cup_empty.png` in an image editor. Do not generate it.** A generated mask will not line up
with the cup. Steps:
1. Open the final, fitted `hud_cup_empty.png` (512 x 512) and add a new transparent layer.
2. Select the inside of the glass between the inner walls, rows 126 to 437 only. Follow the taper row by row: it must not be a rectangle, or it pokes past the walls near the base.
3. Give the top an ellipse for the full surface: back edge at y 126, front edge at about y 160. Give the bottom a slight curve ending exactly on y 437.
4. Fill with pure white `#FFFFFF`. Optional: a light grey (`#E6E6E6` to `#D0D0D0`) shadow strip down the right side. The game multiplies the mask by the drink colour, so white becomes the drink colour and grey becomes a darker shade. Use no colour and no outline: the cup's outline stays on the cup.
5. **Cut a star-shaped hole:** select the star's pixels on the cup layer, grow the selection by 2 px and delete them from the mask. The mask draws on top of the cup, so without the hole a full cup hides the 100 % star. Do the same for the left shine stripe if it should show through the juice.
6. Hide the cup layer and export only the mask as `hud_cup_liquid.png`: 512 x 512, transparent.
7. Erase any pixels, even half-transparent edge pixels, on row 437 or below. They would show as a thin sliver in an empty cup.

**Fallback prompt** (only if no editor is available; expect to fix it by hand anyway):

> Style: a flat game sprite mask on a fully transparent background. Square 512 x 512 PNG with alpha. If transparency is not possible, use a solid flat #FF00FF magenta background. No text, no letters, no numbers, no watermark. Original design only.
>
> A solid white (#FFFFFF) silhouette of the liquid inside a tapered drinking tumbler, with no glass, no outline and no colour. The shape is a slightly tapered column, wider at the top than at the bottom (bottom about four fifths of the top width). It has a flat oval top surface (a slightly brighter white ellipse) and a gently curved bottom. It starts exactly 25 % down from the top of the canvas and ends exactly 85 % down. It is about 270 px wide at the top and 210 px wide at the bottom, centred left to right. Optional soft light-grey shading down the right edge only. A small five-point star-shaped hole (fully transparent) cuts through the shape, left of centre, near the top, about 30 % down from the top of the canvas.
>
> Negative: Avoid: text, letters, numbers, logos, watermark, glass, cup, outline, colour, tint, gradient background, bubbles, ice, straw, reflections, drop shadow, anything outside the white shape, anything above 25 % or below 85 % of the canvas height.

**Liquid band:** nonzero-alpha bounding box exactly y 126 to 437 (`getbbox()` gives `y0 = 126`, `y1 = 437`; `y1` is exclusive, so the last mask row is 436). Row 437 itself must be empty: the empty-cup clip starts at y 437, so any pixel on that row shows in an empty cup.

## Fit step (after generating, before the checklist)

Image tools will not land on exact pixel rows. For each delivered image:
1. Remove the background if it is magenta (`#FF00FF`), and erase the leftover pink fringe.
2. Scale the sheet so each cell is 512 x 512 (1536 x 1024 for a 3 x 2 sheet). Cut the cells along the 512 grid and name them from the sheet tables. If an icon crosses a cell edge, cut a 512 square centred on that icon instead.
3. Make two horizontal guide lines at y 126 and y 437.
4. Scale and move the icon until its liquid sits inside the guides. For the cup and drinks, the full surface's back edge should touch y 126, and the liquid bottom should touch y 437.
5. Cup and drinks: put the result over the final `hud_cup_empty.png` at 50 % opacity. The glass outlines should match within about 4 px.
6. Make the liquid mask last, from the fitted cup.

---

## Checklist for delivered PNGs

Run this on every file before upload. It checks size, transparency and the mask band:

```python
# python -I check_icons.py assets/ui/icons2/drink_water.png ...   (needs Pillow)
import sys
from PIL import Image
for f in sys.argv[1:]:
    im = Image.open(f)
    a = im.convert("RGBA").getchannel("A")
    corners = [a.getpixel(p) for p in ((0, 0), (511, 0), (0, 511), (511, 511))]
    print(f, im.size, im.mode, "alpha bbox", a.getbbox(), "corner alpha", corners)
```

| Check | Pass when | Applies to |
|---|---|---|
| Size | exactly `(512, 512)` | all 12 |
| Transparency | mode `RGBA`, all four corners alpha 0, no magenta pixels, no fake checkerboard | all 12 |
| Mask band | alpha bbox `y0 = 126`, `y1 = 437` exactly (exclusive), no pixels with alpha > 0 on row 437 or below | `hud_cup_liquid.png` |
| Mask colour | only white and light grey, no hue, no outline | `hud_cup_liquid.png` |
| Mask fit | over `hud_cup_empty.png`, the white stays inside the inner walls at every row. The star (and the shine stripe, if cut) shows through a hole | `hud_cup_liquid.png` |
| Liquid band | with guides at y 126 and 437, all liquid (drink, foam, cream, bottle contents, stream) is between them | drinks, `ab_perfect`, `ab_steal` |
| Same glass | at 50 % over `hud_cup_empty.png`, rim, walls and base match within about 4 px | 8 drinks |
| No text | no letters, numbers, logos or label writing anywhere, including the bottle label | all 12 |
| Matching outline | navy `#160F2B` (not black or grey), about 12 px at 512, same weight as the other icons in `icons2/` | all except the mask |
| v6 match | tapered tumbler taller than wide, white rolled rim ring, thick frosted base, gold star at the full line; bottle with red ribbed cap and yellow label with red bands | all except the mask |
| Readability | at 36 px (cup) and 90 px (drinks) the glass shape, star and drink colour still read. Enlarge the star if it vanishes | cup, drinks |
| Original | no recognisable existing game, brand or character | all 12 |

## Delivered art (2026-12-09)

The v2 sheets were cut and fitted by script (component cut, then fit to the 512 frame):
- **`hud_cup_empty` and the mask:** taken from sheet 1's empty cup at scale 0.74, with the inner floor on row 436.
- **Mask:** traced from the cup's outline, inset by the wall thickness, with a star hole.
- **Drinks:** the delivered glasses are taller than the spec, and the garnishes rise above the rim. To fit the garnish in the frame with the liquid bottom at 436, all 8 drinks share a smaller glass (about 0.8 of the cup's size). They share one size and one base line. They are deliberately not pixel-matched to the cup: the drink icons never overlay the cup sockets.
- **Ability icons:** scaled so their liquid sits in the band (Perfect Pour 128–434, Steal 309–434).
- The sheet 4 check copy of the empty cup was not used.

## After delivery (follow-ups, not done here)

- **Pour animation lip offset.** In the pour, the drink icon is the glass that flies out and tips 70°. The lip offset in `TableClient.client.luau` (line 489: `cx - 44, top - 14`, tuned for the old squat 96 px glass art) needs retuning for the taller glass. The new rim's right lip sits at about x 406, y 86 of the 512 frame (x 76, y 16 at 96 px), before the tip.
- Upload, then swap the ids in `src/shared/Catalog.luau` (drinks `icon`, `ICONS.cupEmpty`, `ICONS.cupLiquid`, `ICONS.perfect`, `ICONS.steal`). The leaderboard banner picks up the new tangerine icon on its own.
- Check the shop card in Studio: the taller glass in the 108 px-high image slot may want a slightly smaller margin.
