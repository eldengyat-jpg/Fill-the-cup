# Cup and drink icon prompts (v6 glass and bottle)

These prompts redraw the 2D cup and drink icons so they match the v6 3D glass and bottle (commit 0cfce9c).
The image tool is not chosen yet, so every prompt stands alone:
- paste one whole quote block per message;
- the **Negative** line works inline ("Avoid: ...") or pasted into a separate negative-prompt field.

Generate each icon as its own square image, not a sheet. Sheets drift in size and position, and the cups must line up
to the pixel.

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

If the tool renders at 1024 x 1024, double every number: the band is **y 252 to 874**. Downscale to 512 with a smooth
filter before checking.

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

Every prompt below already starts with this text. Edit it here first, then copy the change into each prompt.

> Style: a single bright, chunky cartoon game UI icon in a polished mobile-game style. Thick dark-navy outline (#160F2B) around every shape, about 12 px at 512 px, with round joins. Soft cel shading with one highlight tone and one shadow tone, saturated candy colours, slightly exaggerated proportions, small white shine marks. Light comes from the upper left. Front-on view with the camera slightly above. One object, centred, filling the square canvas with a small margin. Square 512 x 512 (or 1024 x 1024) PNG with a fully transparent background (alpha). If transparency is not possible, use a solid flat #FF00FF magenta background with no gradient and no shadow. No text, no letters, no numbers, no labels, no logos, no watermark, no ground shadow, no border, no frame. Original design only.

**Shared negative** (each prompt adds its own items):

> Avoid: text, letters, numbers, logos, real product labels or brand marks, watermark, signature, background scene, gradient background, checkerboard pattern drawn into the image, drop shadow on the background, frame or border, photorealism, 3D render look, thin or sketchy outlines, grey outlines, multiple objects, cropped edges, perspective from below, motion blur, noise.

---

## Prompts

### 1. Cup socket, empty (`hud_cup_empty.png`)

Make this first. It is the master for the mask (#2) and sets the glass for all 8 drinks.

> Style: a single bright, chunky cartoon game UI icon in a polished mobile-game style. Thick dark-navy outline (#160F2B) around every shape, about 12 px at 512 px, with round joins. Soft cel shading with one highlight tone and one shadow tone, saturated candy colours, slightly exaggerated proportions, small white shine marks. Light comes from the upper left. Front-on view with the camera slightly above. One object, centred, filling the square canvas with a small margin. Square 512 x 512 (or 1024 x 1024) PNG with a fully transparent background (alpha). If transparency is not possible, use a solid flat #FF00FF magenta background with no gradient and no shadow. No text, no letters, no numbers, no labels, no logos, no watermark, no ground shadow, no border, no frame. Original design only.
>
> An empty clear drinking tumbler, seen front-on with the camera slightly above. The glass is clearly taller than it is wide (about 1.45 to 1), with straight walls that taper from a wide rim down to a narrower base (the base is about three quarters of the rim width). Pale icy-blue glass tint (#DDF2FF), slightly see-through, with a darker blue (#A9D4F5) shading band on the right wall and one long white shine stripe down the left wall. At the top, a thick rolled near-white rim ring (#F4FBFF) drawn as a clean ellipse. At the bottom, a thick solid frosted base like a pale icy puck (#E3F5FF), about one ninth of the glass height. A small chunky gold five-point star (#FFC93C, orange shadow, white shine) sits on the front wall, left of centre, about 30 % down from the top of the canvas, tilted slightly: it marks the "full" line. The inside of the glass is empty and clean, with a faint flat ellipse for the floor just above the frosted base. Layout on a 512 canvas: rim ring 300 px wide, rim ellipse from 12 % to 22 % down, glass bottom at 97 % down. The empty inside must be one simple clear area from 25 % to 85 % down, because a liquid layer is placed there in game.
>
> Negative: Avoid: text, letters, numbers, logos, real product labels or brand marks, watermark, signature, background scene, gradient background, checkerboard pattern drawn into the image, drop shadow on the background, frame or border, photorealism, 3D render look, thin or sketchy outlines, grey outlines, multiple objects, cropped edges, perspective from below, motion blur, noise, liquid, ice, straw, handle, stem, wine glass, mug, paper cup, plastic cup lid, squat short glass, straight-sided cylinder, faceted or cut-crystal glass, patterns on the glass, more than one star.

**Liquid band:** the empty interior must cover y 126–437 so the mask (#2) fits inside the walls at every row.

### 2. Cup liquid mask (`hud_cup_liquid.png`)

**Main path: trace it from the final #1 in an image editor. Do not generate it.** A generated mask will not line up
with the cup. Steps:
1. Open the final, fitted `hud_cup_empty.png` (512 x 512) and add a new transparent layer.
2. Select the inside of the glass between the inner walls, rows 126 to 437 only. Follow the taper row by row: it must not be a rectangle, or it pokes past the walls near the base.
3. Give the top an ellipse for the full surface: back edge at y 126, front edge at about y 160. Give the bottom a slight curve ending exactly on y 437.
4. Fill with pure white `#FFFFFF`. Optional: a light grey (`#E6E6E6` to `#D0D0D0`) shadow strip down the right side. The game multiplies the mask by the drink colour, so white becomes the drink colour and grey becomes a darker shade. Use no colour and no outline: the cup's outline stays on the cup.
5. **Cut a star-shaped hole:** select the star's pixels on the cup layer, grow the selection by 2 px and delete them from the mask. The mask draws on top of the cup, so without the hole a full cup hides the 100 % star. Do the same for the left shine stripe if it should show through the juice.
6. Hide the cup layer and export only the mask as `hud_cup_liquid.png`: 512 x 512, transparent.
7. Erase any half-transparent edge pixels below row 437. They would show as a thin sliver in an empty cup.

**Fallback prompt** (only if no editor is available; expect to fix it by hand anyway):

> Style: a flat game sprite mask on a fully transparent background. Square 512 x 512 PNG with alpha. If transparency is not possible, use a solid flat #FF00FF magenta background. No text, no letters, no numbers, no watermark. Original design only.
>
> A solid white (#FFFFFF) silhouette of the liquid inside a tapered drinking tumbler, with no glass, no outline and no colour. The shape is a slightly tapered column, wider at the top than at the bottom (bottom about four fifths of the top width). It has a flat oval top surface (a slightly brighter white ellipse) and a gently curved bottom. It starts exactly 25 % down from the top of the canvas and ends exactly 85 % down. It is about 270 px wide at the top and 210 px wide at the bottom, centred left to right. Optional soft light-grey shading down the right edge only. A small five-point star-shaped hole (fully transparent) cuts through the shape, left of centre, near the top, about 30 % down from the top of the canvas.
>
> Negative: Avoid: text, letters, numbers, logos, watermark, glass, cup, outline, colour, tint, gradient background, bubbles, ice, straw, reflections, drop shadow, anything outside the white shape, anything above 25 % or below 85 % of the canvas height.

**Liquid band:** nonzero-alpha bounding box exactly y 126 to 437 (`getbbox()` gives `y0 = 126`, `y1 = 437`).

### 3. Drinks (8 icons, `drink_<id>.png`)

All 8 use the same glass as #1, at the same position and angle, filled to the 100 % line. One garnish sits on the
left side of the rim.
- **No straw:** the straw is the Juice Steal symbol, and the glass tips during the pour.
- **No ice above the surface.**

Only the drink line changes between prompts. Flavour readability comes from the liquid colour and the garnish.

Each prompt below is complete. The shared part is repeated so each one can be pasted alone.

#### 3.1 Water (`drink_water.png`, liquid `#2FA8FF`)

> Style: a single bright, chunky cartoon game UI icon in a polished mobile-game style. Thick dark-navy outline (#160F2B) around every shape, about 12 px at 512 px, with round joins. Soft cel shading with one highlight tone and one shadow tone, saturated candy colours, slightly exaggerated proportions, small white shine marks. Light comes from the upper left. Front-on view with the camera slightly above. One object, centred, filling the square canvas with a small margin. Square 512 x 512 (or 1024 x 1024) PNG with a fully transparent background (alpha). If transparency is not possible, use a solid flat #FF00FF magenta background with no gradient and no shadow. No text, no letters, no numbers, no labels, no logos, no watermark, no ground shadow, no border, no frame. Original design only.
>
> A clear drinking tumbler full of a drink, seen front-on with the camera slightly above. The glass is clearly taller than wide (about 1.45 to 1), with straight walls tapering from a wide rim to a narrower base. Pale icy-blue glass (#DDF2FF), a thick rolled near-white rim ring (#F4FBFF), a thick solid frosted icy base (#E3F5FF), one white shine stripe down the left wall, and a small chunky gold five-point star (#FFC93C) on the front wall, left of centre, at the top edge of the drink. The drink fills the glass to the star line: a flat oval top surface starting 25 % down from the top of the canvas, and the drink's bottom resting on the frosted base 85 % down. No drink above 25 % or below 85 %. The drink colour is bold and saturated, shown clearly through the glass.
> Drink: clear sky-blue water (#2FA8FF), lighter at the top surface, with three or four small round air bubbles inside. Garnish: a bright yellow lemon wedge hooked on the left side of the rim.
>
> Negative: Avoid: text, letters, numbers, logos, real product labels or brand marks, watermark, signature, background scene, gradient background, checkerboard pattern drawn into the image, drop shadow on the background, frame or border, photorealism, 3D render look, thin or sketchy outlines, grey outlines, multiple objects, cropped edges, perspective from below, motion blur, noise, straw, umbrella, ice cubes sticking out, handle, stem, mug, paper cup, squat short glass, drink overflowing or spilling, drink above the rim, pastel or washed-out drink colour.

#### 3.2 Tangerine Pop (`drink_tangerine.png`, liquid `#FF8A1E`)

> Style: a single bright, chunky cartoon game UI icon in a polished mobile-game style. Thick dark-navy outline (#160F2B) around every shape, about 12 px at 512 px, with round joins. Soft cel shading with one highlight tone and one shadow tone, saturated candy colours, slightly exaggerated proportions, small white shine marks. Light comes from the upper left. Front-on view with the camera slightly above. One object, centred, filling the square canvas with a small margin. Square 512 x 512 (or 1024 x 1024) PNG with a fully transparent background (alpha). If transparency is not possible, use a solid flat #FF00FF magenta background with no gradient and no shadow. No text, no letters, no numbers, no labels, no logos, no watermark, no ground shadow, no border, no frame. Original design only.
>
> A clear drinking tumbler full of a drink, seen front-on with the camera slightly above. The glass is clearly taller than wide (about 1.45 to 1), with straight walls tapering from a wide rim to a narrower base. Pale icy-blue glass (#DDF2FF), a thick rolled near-white rim ring (#F4FBFF), a thick solid frosted icy base (#E3F5FF), one white shine stripe down the left wall, and a small chunky gold five-point star (#FFC93C) on the front wall, left of centre, at the top edge of the drink. The drink fills the glass to the star line: a flat oval top surface starting 25 % down from the top of the canvas, and the drink's bottom resting on the frosted base 85 % down. No drink above 25 % or below 85 %. The drink colour is bold and saturated, shown clearly through the glass.
> Drink: bright tangerine-orange soda (#FF8A1E), lighter orange at the top surface, with many small fizzy bubbles rising inside. Garnish: a round orange slice hooked on the left side of the rim.
>
> Negative: Avoid: text, letters, numbers, logos, real product labels or brand marks, watermark, signature, background scene, gradient background, checkerboard pattern drawn into the image, drop shadow on the background, frame or border, photorealism, 3D render look, thin or sketchy outlines, grey outlines, multiple objects, cropped edges, perspective from below, motion blur, noise, straw, umbrella, ice cubes sticking out, handle, stem, mug, paper cup, squat short glass, drink overflowing or spilling, drink above the rim, pastel or washed-out drink colour.

#### 3.3 Grape Fizz (`drink_grape.png`, liquid `#8E44E0`)

> Style: a single bright, chunky cartoon game UI icon in a polished mobile-game style. Thick dark-navy outline (#160F2B) around every shape, about 12 px at 512 px, with round joins. Soft cel shading with one highlight tone and one shadow tone, saturated candy colours, slightly exaggerated proportions, small white shine marks. Light comes from the upper left. Front-on view with the camera slightly above. One object, centred, filling the square canvas with a small margin. Square 512 x 512 (or 1024 x 1024) PNG with a fully transparent background (alpha). If transparency is not possible, use a solid flat #FF00FF magenta background with no gradient and no shadow. No text, no letters, no numbers, no labels, no logos, no watermark, no ground shadow, no border, no frame. Original design only.
>
> A clear drinking tumbler full of a drink, seen front-on with the camera slightly above. The glass is clearly taller than wide (about 1.45 to 1), with straight walls tapering from a wide rim to a narrower base. Pale icy-blue glass (#DDF2FF), a thick rolled near-white rim ring (#F4FBFF), a thick solid frosted icy base (#E3F5FF), one white shine stripe down the left wall, and a small chunky gold five-point star (#FFC93C) on the front wall, left of centre, at the top edge of the drink. The drink fills the glass to the star line: a flat oval top surface starting 25 % down from the top of the canvas, and the drink's bottom resting on the frosted base 85 % down. No drink above 25 % or below 85 %. The drink colour is bold and saturated, shown clearly through the glass.
> Drink: vivid purple grape soda (#8E44E0), lighter violet at the top surface, with many small fizzy bubbles rising inside. Garnish: a small bunch of three round purple grapes with a green leaf, hooked on the left side of the rim.
>
> Negative: Avoid: text, letters, numbers, logos, real product labels or brand marks, watermark, signature, background scene, gradient background, checkerboard pattern drawn into the image, drop shadow on the background, frame or border, photorealism, 3D render look, thin or sketchy outlines, grey outlines, multiple objects, cropped edges, perspective from below, motion blur, noise, straw, umbrella, ice cubes sticking out, handle, stem, wine glass, mug, paper cup, squat short glass, drink overflowing or spilling, drink above the rim, pastel or washed-out drink colour.

#### 3.4 Blue Raspberry (`drink_blueraz.png`, liquid `#1F5BFF`)

> Style: a single bright, chunky cartoon game UI icon in a polished mobile-game style. Thick dark-navy outline (#160F2B) around every shape, about 12 px at 512 px, with round joins. Soft cel shading with one highlight tone and one shadow tone, saturated candy colours, slightly exaggerated proportions, small white shine marks. Light comes from the upper left. Front-on view with the camera slightly above. One object, centred, filling the square canvas with a small margin. Square 512 x 512 (or 1024 x 1024) PNG with a fully transparent background (alpha). If transparency is not possible, use a solid flat #FF00FF magenta background with no gradient and no shadow. No text, no letters, no numbers, no labels, no logos, no watermark, no ground shadow, no border, no frame. Original design only.
>
> A clear drinking tumbler full of a drink, seen front-on with the camera slightly above. The glass is clearly taller than wide (about 1.45 to 1), with straight walls tapering from a wide rim to a narrower base. Pale icy-blue glass (#DDF2FF), a thick rolled near-white rim ring (#F4FBFF), a thick solid frosted icy base (#E3F5FF), one white shine stripe down the left wall, and a small chunky gold five-point star (#FFC93C) on the front wall, left of centre, at the top edge of the drink. The drink fills the glass to the star line: a flat oval top surface starting 25 % down from the top of the canvas, and the drink's bottom resting on the frosted base 85 % down. No drink above 25 % or below 85 %. The drink colour is bold and saturated, shown clearly through the glass.
> Drink: electric royal-blue slushy (#1F5BFF), visibly icy and grainy with tiny white ice flecks, flat on top (no dome). Garnish: two plump blue raspberries on a small pick, hooked on the left side of the rim.
>
> Negative: Avoid: text, letters, numbers, logos, real product labels or brand marks, watermark, signature, background scene, gradient background, checkerboard pattern drawn into the image, drop shadow on the background, frame or border, photorealism, 3D render look, thin or sketchy outlines, grey outlines, multiple objects, cropped edges, perspective from below, motion blur, noise, straw, umbrella, ice cubes sticking out, slushy dome above the rim, handle, stem, mug, paper cup, squat short glass, drink overflowing or spilling, pastel or washed-out drink colour, same blue as the glass.

#### 3.5 Cherry Cola (`drink_cherrycola.png`, liquid `#8B1428`)

> Style: a single bright, chunky cartoon game UI icon in a polished mobile-game style. Thick dark-navy outline (#160F2B) around every shape, about 12 px at 512 px, with round joins. Soft cel shading with one highlight tone and one shadow tone, saturated candy colours, slightly exaggerated proportions, small white shine marks. Light comes from the upper left. Front-on view with the camera slightly above. One object, centred, filling the square canvas with a small margin. Square 512 x 512 (or 1024 x 1024) PNG with a fully transparent background (alpha). If transparency is not possible, use a solid flat #FF00FF magenta background with no gradient and no shadow. No text, no letters, no numbers, no labels, no logos, no watermark, no ground shadow, no border, no frame. Original design only.
>
> A clear drinking tumbler full of a drink, seen front-on with the camera slightly above. The glass is clearly taller than wide (about 1.45 to 1), with straight walls tapering from a wide rim to a narrower base. Pale icy-blue glass (#DDF2FF), a thick rolled near-white rim ring (#F4FBFF), a thick solid frosted icy base (#E3F5FF), one white shine stripe down the left wall, and a small chunky gold five-point star (#FFC93C) on the front wall, left of centre, at the top edge of the drink. The drink fills the glass to the star line: a flat oval top surface starting 25 % down from the top of the canvas, and the drink's bottom resting on the frosted base 85 % down. No drink above 25 % or below 85 %. The drink colour is bold and saturated, shown clearly through the glass.
> Drink: dark cherry-red cola (#8B1428) with a thin band of pale pink foam at the very top (the foam is the top of the drink and starts 25 % down, not higher), and small bubbles inside. Garnish: one glossy red cherry with a stem, hooked on the left side of the rim.
>
> Negative: Avoid: text, letters, numbers, logos, real product labels or brand marks, watermark, signature, background scene, gradient background, checkerboard pattern drawn into the image, drop shadow on the background, frame or border, photorealism, 3D render look, thin or sketchy outlines, grey outlines, multiple objects, cropped edges, perspective from below, motion blur, noise, straw, umbrella, ice cubes sticking out, foam overflowing the rim, handle, stem, mug, paper cup, squat short glass, drink spilling, near-black or brown drink colour.

#### 3.6 Sour Apple (`drink_sourapple.png`, liquid `#7CE03A`)

> Style: a single bright, chunky cartoon game UI icon in a polished mobile-game style. Thick dark-navy outline (#160F2B) around every shape, about 12 px at 512 px, with round joins. Soft cel shading with one highlight tone and one shadow tone, saturated candy colours, slightly exaggerated proportions, small white shine marks. Light comes from the upper left. Front-on view with the camera slightly above. One object, centred, filling the square canvas with a small margin. Square 512 x 512 (or 1024 x 1024) PNG with a fully transparent background (alpha). If transparency is not possible, use a solid flat #FF00FF magenta background with no gradient and no shadow. No text, no letters, no numbers, no labels, no logos, no watermark, no ground shadow, no border, no frame. Original design only.
>
> A clear drinking tumbler full of a drink, seen front-on with the camera slightly above. The glass is clearly taller than wide (about 1.45 to 1), with straight walls tapering from a wide rim to a narrower base. Pale icy-blue glass (#DDF2FF), a thick rolled near-white rim ring (#F4FBFF), a thick solid frosted icy base (#E3F5FF), one white shine stripe down the left wall, and a small chunky gold five-point star (#FFC93C) on the front wall, left of centre, at the top edge of the drink. The drink fills the glass to the star line: a flat oval top surface starting 25 % down from the top of the canvas, and the drink's bottom resting on the frosted base 85 % down. No drink above 25 % or below 85 %. The drink colour is bold and saturated, shown clearly through the glass.
> Drink: neon lime-green sour apple drink (#7CE03A), lighter yellow-green at the top surface, with a few small bubbles. Garnish: a crisp green apple slice with a white flesh edge, hooked on the left side of the rim.
>
> Negative: Avoid: text, letters, numbers, logos, real product labels or brand marks, watermark, signature, background scene, gradient background, checkerboard pattern drawn into the image, drop shadow on the background, frame or border, photorealism, 3D render look, thin or sketchy outlines, grey outlines, multiple objects, cropped edges, perspective from below, motion blur, noise, straw, umbrella, ice cubes sticking out, handle, stem, mug, paper cup, squat short glass, drink overflowing or spilling, drink above the rim, dark or olive green, pastel or washed-out drink colour.

#### 3.7 Peach Cream (`drink_peach.png`, liquid `#FFB38A`)

> Style: a single bright, chunky cartoon game UI icon in a polished mobile-game style. Thick dark-navy outline (#160F2B) around every shape, about 12 px at 512 px, with round joins. Soft cel shading with one highlight tone and one shadow tone, saturated candy colours, slightly exaggerated proportions, small white shine marks. Light comes from the upper left. Front-on view with the camera slightly above. One object, centred, filling the square canvas with a small margin. Square 512 x 512 (or 1024 x 1024) PNG with a fully transparent background (alpha). If transparency is not possible, use a solid flat #FF00FF magenta background with no gradient and no shadow. No text, no letters, no numbers, no labels, no logos, no watermark, no ground shadow, no border, no frame. Original design only.
>
> A clear drinking tumbler full of a drink, seen front-on with the camera slightly above. The glass is clearly taller than wide (about 1.45 to 1), with straight walls tapering from a wide rim to a narrower base. Pale icy-blue glass (#DDF2FF), a thick rolled near-white rim ring (#F4FBFF), a thick solid frosted icy base (#E3F5FF), one white shine stripe down the left wall, and a small chunky gold five-point star (#FFC93C) on the front wall, left of centre, at the top edge of the drink. The drink fills the glass to the star line: a flat oval top surface starting 25 % down from the top of the canvas, and the drink's bottom resting on the frosted base 85 % down. No drink above 25 % or below 85 %. The drink colour is bold and saturated, shown clearly through the glass.
> Drink: soft creamy peach-orange smoothie (#FFB38A), smooth and opaque, with a swirl of cream-white on the flat top surface. The cream stays inside the glass and level with the drink: no whipped-cream dome. Garnish: a fuzzy peach slice with a pink blush, hooked on the left side of the rim.
>
> Negative: Avoid: text, letters, numbers, logos, real product labels or brand marks, watermark, signature, background scene, gradient background, checkerboard pattern drawn into the image, drop shadow on the background, frame or border, photorealism, 3D render look, thin or sketchy outlines, grey outlines, multiple objects, cropped edges, perspective from below, motion blur, noise, straw, umbrella, whipped-cream dome above the rim, ice cubes, handle, stem, mug, paper cup, squat short glass, drink overflowing or spilling, beige or grey drink colour.

#### 3.8 Strawberry Lemonade (`drink_strawlem.png`, liquid `#FF6F9C`)

> Style: a single bright, chunky cartoon game UI icon in a polished mobile-game style. Thick dark-navy outline (#160F2B) around every shape, about 12 px at 512 px, with round joins. Soft cel shading with one highlight tone and one shadow tone, saturated candy colours, slightly exaggerated proportions, small white shine marks. Light comes from the upper left. Front-on view with the camera slightly above. One object, centred, filling the square canvas with a small margin. Square 512 x 512 (or 1024 x 1024) PNG with a fully transparent background (alpha). If transparency is not possible, use a solid flat #FF00FF magenta background with no gradient and no shadow. No text, no letters, no numbers, no labels, no logos, no watermark, no ground shadow, no border, no frame. Original design only.
>
> A clear drinking tumbler full of a drink, seen front-on with the camera slightly above. The glass is clearly taller than wide (about 1.45 to 1), with straight walls tapering from a wide rim to a narrower base. Pale icy-blue glass (#DDF2FF), a thick rolled near-white rim ring (#F4FBFF), a thick solid frosted icy base (#E3F5FF), one white shine stripe down the left wall, and a small chunky gold five-point star (#FFC93C) on the front wall, left of centre, at the top edge of the drink. The drink fills the glass to the star line: a flat oval top surface starting 25 % down from the top of the canvas, and the drink's bottom resting on the frosted base 85 % down. No drink above 25 % or below 85 %. The drink colour is bold and saturated, shown clearly through the glass.
> Drink: bright pink strawberry lemonade (#FF6F9C), lighter pink at the top surface, with small bubbles and two or three tiny strawberry seeds floating inside. Garnish: a whole red strawberry with green leaves and a thin yellow lemon wheel, both hooked on the left side of the rim.
>
> Negative: Avoid: text, letters, numbers, logos, real product labels or brand marks, watermark, signature, background scene, gradient background, checkerboard pattern drawn into the image, drop shadow on the background, frame or border, photorealism, 3D render look, thin or sketchy outlines, grey outlines, multiple objects, cropped edges, perspective from below, motion blur, noise, straw, umbrella, ice cubes sticking out, handle, stem, mug, paper cup, squat short glass, drink overflowing or spilling, drink above the rim, red or magenta drink colour, pastel or washed-out drink colour.

**Liquid band (all 8):** the drink, foam and cream sit between y 126 and 437. Garnishes may rise above the rim, but stay
at least 8 px inside the canvas edge.

### 4. Perfect Pour ability (`ab_perfect.png`)

The v6 juice bottle, tipped, pours a glowing golden stream into the v6 glass. Everything liquid (the juice inside the
bottle, the stream and the juice in the glass) sits between y 126 and 437.

Layout on the 512 canvas:
- **Bottle:** upper left, tipped about 110° so the neck points down to the right. Its body can rise above y 126, but the juice inside pools toward the neck and stays at or below y 126. The spout opening is near x 300, y 230.
- **Stream:** falls from the spout to the glass surface, y 230 to about y 330.
- **Glass:** lower right, about 230 px tall. Rim near y 290, juice from y 330 to y 437, frosted base from y 437 down to about y 490.

> Style: a single bright, chunky cartoon game UI icon in a polished mobile-game style. Thick dark-navy outline (#160F2B) around every shape, about 12 px at 512 px, with round joins. Soft cel shading with one highlight tone and one shadow tone, saturated candy colours, slightly exaggerated proportions, small white shine marks. Light comes from the upper left. Front-on view with the camera slightly above. One small icon scene, centred, filling the square canvas with a small margin. Square 512 x 512 (or 1024 x 1024) PNG with a fully transparent background (alpha). If transparency is not possible, use a solid flat #FF00FF magenta background with no gradient and no shadow. No text, no letters, no numbers, no labels, no logos, no watermark, no ground shadow, no border, no frame. Original design only.
>
> A magic "perfect pour" moment. In the upper left, a chubby round juice bottle is tipped well past sideways, its neck pointing down to the right. The bottle is clear pale icy-blue plastic (#DDF2FF) with round shoulders, a short neck with a collar ring and no cap (it is open). On each side of the body is a plain yellow label panel (#FFD23A) with a red band (#E8243A) along its top and bottom edges, with nothing written on it. Through the clear middle of the bottle, golden juice pools toward the neck. Its red ribbed screw cap (#F2353D, vertical grip ribs, lighter red top) pops off into the air just above the bottle with a small motion arc. A smooth glowing golden juice stream (#FFC93C core, white-hot centre line) arcs from the open neck down into a clear tapered tumbler in the lower right. The tumbler is clearly taller than wide, with pale icy-blue glass, a thick rolled near-white rim ring, a thick frosted icy base and a small gold star on the front wall near the top. It is filling with glowing golden juice up to just below the star. Four-point gold sparkles around the stream and the glass. All the juice (inside the bottle, the stream and inside the glass) stays between 25 % and 85 % of the canvas height. The glass's frosted base sits below 85 %.
>
> Negative: Avoid: text, letters, numbers, logos, real product labels or brand marks, writing on the label, fruit picture on the label, watermark, signature, background scene, gradient background, checkerboard pattern drawn into the image, drop shadow on the background, frame or border, photorealism, 3D render look, thin or sketchy outlines, grey outlines, cropped edges, motion blur, noise, glass bottle with a long thin neck, wine bottle, jug, carton, can, cap still on the bottle, splashes or spilled juice, juice overflowing the glass, straw, hand.

### 5. Juice Steal ability (`ab_steal.png`)

A sneaky cartoon hand sips from the v6 glass with a striped bendy straw. The glass sits lower right, as in #4. The juice
in it sits between y 330 and y 437, and the straw carries no visible juice.

> Style: a single bright, chunky cartoon game UI icon in a polished mobile-game style. Thick dark-navy outline (#160F2B) around every shape, about 12 px at 512 px, with round joins. Soft cel shading with one highlight tone and one shadow tone, saturated candy colours, slightly exaggerated proportions, small white shine marks. Light comes from the upper left. Front-on view with the camera slightly above. One small icon scene, centred, filling the square canvas with a small margin. Square 512 x 512 (or 1024 x 1024) PNG with a fully transparent background (alpha). If transparency is not possible, use a solid flat #FF00FF magenta background with no gradient and no shadow. No text, no letters, no numbers, no labels, no logos, no watermark, no ground shadow, no border, no frame. Original design only.
>
> A sneaky juice steal. In the lower right, a clear tapered tumbler, clearly taller than wide, with pale icy-blue glass (#DDF2FF), a thick rolled near-white rim ring (#F4FBFF), a thick frosted icy base (#E3F5FF) and a small gold star (#FFC93C) on the front wall near the top. It holds bright orange juice (#FF8A1E) with a few bubbles, filled about two thirds. From the upper left, a cartoon hand in a purple sleeve cuff with a gold button reaches in sneakily. It pinches a pink-and-white striped bendy straw that dips into the juice. Three short yellow "sneaky" tick marks near the hand and a purple swoosh motion line on the left. The juice stays between 60 % and 85 % of the canvas height. The glass's frosted base sits below 85 %. The straw is empty: no juice shows inside it.
>
> Negative: Avoid: text, letters, numbers, logos, real product labels or brand marks, watermark, signature, background scene, gradient background, checkerboard pattern drawn into the image, drop shadow on the background, frame or border, photorealism, 3D render look, thin or sketchy outlines, grey outlines, cropped edges, motion blur, noise, juice inside the straw, spilled juice, squat short glass, mug, paper cup, bottle, realistic hand, creepy or scary hand, claws, gloves with logos.

---

## Fit step (after generating, before the checklist)

Image tools will not land on exact pixel rows. For each delivered image:
1. Remove the background if it is magenta (`#FF00FF`), and erase the leftover pink fringe.
2. Scale the image down to 512 x 512 (from 1024, or crop to square first).
3. Make two horizontal guide lines at y 126 and y 437.
4. Scale and move the icon until its liquid sits inside the guides. For the cup and drinks, the full surface's back edge should touch y 126, and the liquid bottom should touch y 437.
5. Cup and drinks: put the result over the final `hud_cup_empty.png` at 50 % opacity. The glass outlines should match within about 4 px.
6. Make the mask (#2) last, from the fitted cup.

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
| Mask band | alpha bbox `y0 = 126`, `y1 = 437` exactly, no pixels with alpha > 0 below row 437 | `hud_cup_liquid.png` |
| Mask colour | only white and light grey, no hue, no outline | `hud_cup_liquid.png` |
| Mask fit | over `hud_cup_empty.png`, the white stays inside the inner walls at every row. The star (and the shine stripe, if cut) shows through a hole | `hud_cup_liquid.png` |
| Liquid band | with guides at y 126 and 437, all liquid (drink, foam, cream, bottle contents, stream) is between them | drinks, `ab_perfect`, `ab_steal` |
| Same glass | at 50 % over `hud_cup_empty.png`, rim, walls and base match within about 4 px | 8 drinks |
| No text | no letters, numbers, logos or label writing anywhere, including the bottle label | all 12 |
| Matching outline | navy `#160F2B` (not black or grey), about 12 px at 512, same weight as the other icons in `icons2/` | all except the mask |
| v6 match | tapered tumbler taller than wide, white rolled rim ring, thick frosted base, gold star at the full line; bottle with red ribbed cap and yellow label with red bands | all except the mask |
| Readability | at 36 px (cup) and 90 px (drinks) the glass shape, star and drink colour still read. Enlarge the star if it vanishes | cup, drinks |
| Original | no recognisable existing game, brand or character | all 12 |

## After delivery (follow-ups, not done here)

- **Pour animation lip offset.** In the pour, the drink icon is the glass that flies out and tips 70°. The lip offset in `TableClient.client.luau` (line 489: `cx - 44, top - 14`, tuned for the old squat 96 px glass art) needs retuning for the taller glass. The new rim's right lip sits at about x 406, y 86 of the 512 frame (x 76, y 16 at 96 px), before the tip.
- Upload, then swap the ids in `src/shared/Catalog.luau` (drinks `icon`, `ICONS.cupEmpty`, `ICONS.cupLiquid`, `ICONS.perfect`, `ICONS.steal`). The leaderboard banner picks up the new tangerine icon on its own.
- Check the shop card in Studio: the taller glass in the 108 px-high image slot may want a slightly smaller margin.
