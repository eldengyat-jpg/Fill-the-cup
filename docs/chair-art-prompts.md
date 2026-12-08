# Chair skins: concept prompts and Blender blueprints

This file covers the six chairs: Default, Candy, Gamer, Throne, Lava and Cloud. Each entry has five parts:
1. Rarity and price.
2. A pasteable ChatGPT concept-sheet prompt.
3. A build blueprint for Blender.
4. A VFX spec.
5. Display notes.

It replaces the older chair prompts in this file and sheets 3 and 4 of `docs/world-art-prompts.md`.

Sources:
- the kit conventions in `assets/models/README.md`;
- the seat and table numbers in `src/server/WorldBuilder.luau`;
- the reference notes in `docs/references.md` and `docs/style-guide.md`;
- the review of the current renders in `assets/models/previews/chair_*.png`;
- the LihFolk VFX rules.

The chairs are cosmetic only: they never change seat position, reach or camera.

---

## Rarity tiers

The colours reuse the `Style.ROLES` ramps, so name plates, shop cards and pedestals can share them.

| Tier | Name-plate gradient (top to bottom) | Stroke | Pedestal rim | Glow level | VFX layers |
|---|---|---|---|---|---|
| Common | `#EDEDF2` to `#BDBDCB` | `#75758A` | matte, no Neon | 0 | none |
| Rare | `#7CC8FF` to `#1677E8` | `#0E4FA0` | Neon rim, no light | 1 | on-sit burst only |
| Epic | `#C77DFF` to `#8A2BE2` | `#561A8E` | Neon rim + PointLight 0.5 | 2 | Neon parts, on-sit and on-win bursts |
| Legendary | `#FFEB4A` to `#FFBE0B` | `#A86F00` | Neon rim + PointLight 0.8 | 3 | idle emitter + one light + on-sit and on-win bursts |
| Mythic | rainbow: `#FF7EC8`, `#FFEB4A`, `#7CF24E`, `#4FC0FF`, `#C77DFF` | `#9C1458` | Neon rim slowly cycling the rainbow + PointLight 0.8 | 4 | two idle layers + one light + on-sit and on-win bursts |

### Chair mapping and prices

The prices are in cash ($ = coins). For scale:
- A human-match win pays about $227 on average. That is the expected value of `Config.PRIZES`: 45 % $100, 28 % $200, 16 % $350, 8 % $500, 3 % $1,000.
- Drinks cost $150 to $800 (`Catalog.luau`).
- A bot win pays $10, capped at $100 a day.

| Chair | Tier | Price | About this many human wins | Why |
|---|---|---|---|---|
| Default | Common | free, owned by everyone | 0 | the starter chair at every table seat |
| Candy | Rare | $750 | 3 to 4 | first unlock, a bit above the top drink, so it feels like a step up |
| Gamer | Epic | $1,500 | 7 | instantly recognisable shape plus LED glow |
| Throne | Legendary | $3,000 | 13 | the "rich" status chair, in gold, ruby and velvet |
| Lava | Legendary | $4,000 | 18 | the most VFX of the Legendaries (embers, glowing cracks) |
| Cloud | Mythic | $7,500 | 33 | floats, rainbow and sun, the long-term chase item |

**Chair ids** (owner-approved 2026-12-08), for save data and the shop:

| Chair | Id | Model |
|---|---|---|
| Default | `diner` | `Chair_Default` |
| Candy | `candy` | `Chair_Candy` |
| Gamer | `gamer` | `Chair_Gamer` |
| Throne | `throne` | `Chair_Throne` |
| Lava | `lava` | `Chair_Lava` |
| Cloud | `cloud` | `Chair_Cloud` |

- `diner` stays the default id because `PlayerData.luau` already saves `chairs = { diner = true }`, so no migration is needed.
- `ShopService` already grants a `bottlecap` group-gift chair. Keep that id reserved for a future seventh chair; it has no model yet. Until it exists, the shop skips ids that have no model.

## Build order

0. Fix the pedestal z-fighting first (see "Display stage and the flicker fix"). It is a code change in `WorldBuilder.luau`, in another session.
1. **Default.** It sets the template for everything else: seat height, seat offset, collider and attachment names. It is also the one at all 16 table seats.
2. **Candy.** This is the cheapest unlock and the first chair players buy.
3. **Gamer.** It is the first chair with a Glow part and the LED pulse.
4. **Throne.** It reuses the Gamer Glow setup and adds the first idle emitter (glints).
5. **Lava.** It has the heaviest Glow mesh and the ember emitter.
6. **Cloud.** It reuses the sparkle emitter from Throne and adds the wisps and the rainbow Beam.

For each chair, do these steps in order:
1. Paste the prompt into ChatGPT and save the sheet as `assets/ui/sheets/chairs/c<n>_<name>.webp`.
2. Model it from the blueprint below.
3. Render the preview.
4. Run the kit gate (tris, watertight, symmetry).
5. Import it to Studio and sit an R15 avatar in it.
6. Add the VFX.

---

## Fit rules for every chair (from the game code)

The table and seat geometry is fixed in `WorldBuilder.luau`. A chair that ignores these numbers will clip or float.

Coordinates are given in Blender, with Z up and the front on -Y. One unit is one stud. On import, Roblox local (X, Y, Z) = Blender (X, Z, Y), and the Roblox front is -Z. Check the facing once on the first import.

| Rule | Value | Why |
|---|---|---|
| Pivot | bottom-centre of the footprint, at Z 0 | `placeBy` and the showroom put the pivot on the floor or the pedestal top |
| Seat top (cushion top) | **2.13** (±0.03), flat over at least 1.8 x 1.8 | the game's invisible `Seat` part is 2.2 x 0.4 x 2.2, with its top at 2.13 |
| Seat centre | 0.25 in front of the pivot (Y = -0.25) | the code puts the chair at 3.9 from the table centre and the Seat at 3.65 |
| Footprint | at most 3.0 x 3.0, centred on the pivot | lanes are 5 studs apart, which leaves 2 or more studs between neighbours |
| Front edge | nothing forward of Y = -1.3 | the table edge is 1.3 in front of the pivot |
| Below the table lip | nothing above Z 2.85 forward of Y = -0.9 | the table's thin lip on the sitter side has its underside at 2.9 |
| Armrests | top at most 2.7, at least 2.2 inner gap, front end at Y -0.9 or further back | a blocky R15 is 4 wide with its arms; low armrests read as "resting on" instead of cutting through the arms |
| Backrest | front face at Y +0.55 or further back at seat height; back face at Y +1.5 or less | a seated R15 torso is about 1 deep, centred on the seat |
| Total height | 4.4 to 5.5 | a seated head reaches about 5.1. The backrest should frame the head, not hide it from the side. |
| Glow parts | separate mesh objects named `Glow` | they get set to Neon in Studio, with no collision |
| Triangle cap | 3,000 per chair (kit gate), `Glow` included | the chair is seen 16 times at the tables |
| Colour | vertex colour, one white material per part | `MeshPart.Color = white`, no textures, no UVs |
| Symmetry | mirror on X (gate A15, within 1 %) unless the entry says otherwise | uneven chairs read as broken at a distance |
| Model contents | no `Seat`, no attachments in the FBX | the game adds the Seat; VFX attachments are made in code from the offsets listed below |

**Collision.**
- The main mesh uses CollisionFidelity `Box`, with CanQuery and CanTouch off. The Seat does the sitting.
- `Glow` and any thin decoration: CanCollide, CanQuery and CanTouch off, CastShadow off.
- On the display stage, the whole chair is decoration with no collision, because the stage has its own colliders.

**Bevels and paint (kit style).**
- Every primitive gets its own bevel, clamped to 0.3 x its thinnest side.
- Cushions and puffs: 2 to 3 segments. Hard parts: 1 to 2 segments.
- Bevel edges get a highlight, and each part gets contact AO at its base.
- Shadows go darker and more saturated, never grey.
- Readability test: the 64 px silhouette must read from the front and from three-quarter view.

**What the old chairs got wrong** (from the previews):
- Legs and posts were pencil-thin.
- Cushions were flat slabs.
- Details were stuck on like stickers.
- Gems and glow were too small to read.
- Parts floated apart (Cloud).
- Nothing showed rarity.

Each entry below says exactly what to fix.

---

## Shared VFX rules (LihFolk VFX)

- **Client only.** One controller module drives every chair effect through TweenService or a single Heartbeat connection that disconnects when idle.
- **Bursts use `ParticleEmitter:Emit(n)`.** Emitters stay `Enabled = false` except for the idle loops listed per chair.
- **Effect parts:** Anchored, with CanCollide, CanQuery, CanTouch and CastShadow off.
- **Lights:** at most one PointLight per chair, `Shadows = false`, placed above or behind the seat and never inside the avatar.
- **Three tones per effect:** a thin white core, the chair's element colour as the body, and a dark saturated ink tone (never grey).
- **Escalate a few layers.** On-sit is small, on-win is the payoff. Each step is bigger and brighter, not more layers.
- **Idle loops run only when the chair is within 60 studs of the camera.** Beyond 160 studs, halve the counts. Beyond 220 studs, play nothing.
- **Mobile fallback.** On touch devices, set quality to 0.6: emitter rates and `Emit` counts × 0.6, and drop decorative layers (marked "drop on mobile").
- **Reduced motion.** `GuiService.ReducedMotionEnabled` turns off strobes, bobbing and pulses, and keeps static Neon.
- **Triggers:**
  - *idle loop:* on the display and while the chair is empty at a table;
  - *on-sit burst:* when the server confirms the seat claim;
  - *on-win flourish:* the match result, on the winner's chair.

  The loser's chair keeps the existing Chair Pop (`TableClient.chairPop`). Skins at table seats need the chair-equip feature first. Until then, the VFX run on the showroom (idle, plus the on-sit burst replayed every 8 s while a player stands within 12 studs).
- **Attachment offsets** are listed per chair, in chair-local Roblox studs from the pivot (X right, Y up, Z back). Create them in code.

---

## Display stage and the flicker fix

`ChairShowroom` is a curved stage, top 1.0. It has five cylinder pedestals, each with a Neon `PedestalRim` and a chair on top (`WorldBuilder.luau`, the showroom block).

**Why it flickers.** Three pairs of faces are coplanar, so they z-fight, worst at 30 to 70 studs:
1. The `PedestalRim` top face sits exactly at the pedestal top. It is 0.14 thick, centred at `top - 0.07`. The Neon rim and the pedestal top fight over the same plane.
2. The chair pivot is placed exactly on `top`. Every flat-bottomed chair base (Lava plinth, Cloud base, Throne feet) sits on the same plane as the pedestal top.
3. The pedestal bottom sits exactly on the stage top at Y 1.0. You see this through the stage gaps and at the edge.

**Fix.** No two faces may be closer than 0.03 studs. Use 0.05 for anything seen from 30 studs or more.
- **Rim:** make it a band below the top, not a second top. Rim top = pedestal top - 0.05, thickness 0.14, so centre at `top - 0.12`. Rim diameter = pedestal + 0.25, unchanged. Or make it a raised lip 0.05 above the top, with an inner diameter larger than the chair footprint.
- **Chair:** place it at `top + 0.04`. Chair bottoms are bevelled, so the gap does not show.
- **Pedestal:** start it 0.1 below the stage top: height `h + 0.1`, centre lowered by 0.05. The bottom is buried and never coplanar.
- **Inside each model:** no face may sit on another face within 0.03. This covers Glow seams, cushion bottoms and trims. Inset Glow geometry 0.03 to 0.05 into the body. Never lay it flush on top.

**Display layout** (by tier, tallest in the middle). Five slots, left to right as the viewer sees them:

| Slot | Chair | Tier | Pedestal height | Pedestal diameter |
|---|---|---|---|---|
| 1 | Gamer | Epic | 1.25 | 4.2 |
| 2 | Throne | Legendary | 1.5 | 4.4 |
| 3 | Cloud | Mythic | 2.0 | 4.6 |
| 4 | Lava | Legendary | 1.5 | 4.4 |
| 5 | Candy | Rare | 1.0 | 4.0 |

Default is not shown, because everyone owns it.
- **Pedestal body:** the chair's main colour, darkened 25 %.
- **Rim:** the tier colour (the "Pedestal rim" column in the rarity table).
- **Name plate:** a small tier word ("MYTHIC") above the chair name, in the tier gradient and stroke.

---

## Concept-sheet prompts: how to use

Paste one quote block per chat message, at 1536 x 1024 (landscape). Each block is complete on its own.

If a sheet comes out wrong, reply: "redraw with all orthographic views at the same scale, bottoms on one grid line, and the close-up detail panel".

Image models garble numbers. The blueprint tables below are the real sizes; the sheet is for shape, colour and detail.

---

## 1. Default (Common)

**Rarity.** Common, free. It is the chair at all 16 table seats, so it must look good, but quiet.

### Prompt

> Style: a premium stylized 3D game-asset concept sheet for a cartoon Roblox game. Chunky, toy-like proportions with thick parts and big rounded bevels on every edge. Glossy, saturated colours in clean flat colour blocks, with one highlight and one shadow tone per colour and shadows that are darker and more saturated, never grey. A thick dark-navy outline (#160F2B) around every shape. Soft studio light from the upper left, a soft contact shadow and a crisp light rim on the edges. Built from simple low-poly-friendly primitives: bevelled boxes, cylinders, spheres, capsules and wedges. It must read clearly as a 64-pixel thumbnail. Light cool-grey background (#E9EEF5) with a faint 1-stud grid. No text, words, logos or watermark. The only allowed text is small dimension labels in a thin navy font. Original design only; do not copy any existing game's art, chairs or characters.
>
> Layout: the left half holds one large three-quarter hero render from the front-left, slightly above. The top right holds four orthographic views at the same scale with bottoms on one grid line: front, side, back, top. The side view includes a plain grey blocky mannequin, 5 studs tall, sitting on the seat for scale. The bottom right holds a close-up of the backrest tuft button and the leg foot cap, plus a row of colour chips with the palette below.
>
> The chair: "Default", a friendly cartoon diner chair. A thick, puffy cherry-red seat cushion (#E8394A, shadow #B81F33) with a rounded pillow edge sits on a cream-white seat shell (#FFF6E6). Four stubby, thick chrome legs (#C9D2DE, highlight #F4F8FF) taper slightly and splay outward a little, with dark rubber foot caps (#3A3F55) and one chrome cross bar between the front and back legs on each side. Two thick chrome back posts hold a cream frame around a red backrest cushion. The backrest leans back slightly and has one round tufted button in the middle. Simple, cosy and solid; nothing thin or spindly. Seat top 2.1 studs, backrest top 4.4 studs, footprint 2.6 x 2.6 studs.
> Avoid: thin pencil legs, a flat slab seat, a backrest floating on sticks, chrome everywhere, more than one button, any text.

### Blueprint

Overall: 2.6 (X) x 2.6 (Y) x 4.4 (Z). Symmetric on X. Target 1,300 tris (cap 3,000).

| Part (object) | Shape | Size / position (Blender) | Colour | Bevel | Tris |
|---|---|---|---|---|---|
| `Chair_Default`: seat cushion | rounded box, pillow edge | 2.3 x 2.2 x 0.45, Z 1.68 to 2.13, centre Y -0.25 | `#E8394A`, shadow `#B81F33` | 0.15, 3 seg | 220 |
| seat shell | bevelled box | 2.5 x 2.4 x 0.30, Z 1.40 to 1.70 | `#FFF6E6` | 0.08, 2 seg | 120 |
| legs x4 | tapered box 0.34 to 0.26 square, splayed 6° out | Z 0 to 1.42, at X ±1.0, Y ±0.95 | `#C9D2DE`, highlight `#F4F8FF` | 0.05, 1 seg | 240 |
| foot caps x4 | cylinder r 0.2, h 0.12 | at each leg bottom | `#3A3F55` | 0.03, 1 seg | 160 |
| side bars x2 | box 0.16 x 1.9 x 0.16 | Z 0.55, at X ±1.02 | chrome | 1 seg | 80 |
| back posts x2 | box 0.30 x 0.30 | Z 1.70 to 3.0, at X ±0.9, Y +1.0 | chrome | 1 seg | 100 |
| back frame | rounded box, tilted back 8° | 2.4 x 0.30 x 1.5, Z 2.9 to 4.4, Y +1.05 | `#FFF6E6` | 0.1, 2 seg | 120 |
| back cushion | rounded box, inset in the frame | 2.1 x 0.25 x 1.2, front face Y +0.85 | `#E8394A` | 0.1, 3 seg | 200 |
| tuft button | flattened sphere r 0.13 | centre of the cushion, sunk 0.04 | `#B81F33` | n/a | 60 |

**Fix versus the current model:**
- The legs were pencil-thin and straight. Make them thick, tapered and splayed, with foot caps.
- The seat was a flat red slab. Make it a puffy cushion on a cream shell, which gives value contrast.
- The backrest was a red rectangle floating on two sticks. Give it a cream frame, an inset cushion and a button.

**VFX.** None (Common). The free Chair Pop stays the loss gag.
**Display.** Not on the stage. In the shop card, use the Common grey plate.

---

## 2. Candy (Rare)

**Rarity.** Rare, $750. It is the first purchase: playful, readable and cheap to render.

### Prompt

> Style: a premium stylized 3D game-asset concept sheet for a cartoon Roblox game. Chunky, toy-like proportions with thick parts and big rounded bevels on every edge. Glossy, saturated colours in clean flat colour blocks, with one highlight and one shadow tone per colour and shadows that are darker and more saturated, never grey. A thick dark-navy outline (#160F2B) around every shape. Soft studio light from the upper left, a soft contact shadow and a crisp light rim on the edges. Built from simple low-poly-friendly primitives: bevelled boxes, cylinders, spheres, capsules and wedges. It must read clearly as a 64-pixel thumbnail. Light cool-grey background (#E9EEF5) with a faint 1-stud grid. No text, words, logos or watermark. The only allowed text is small dimension labels in a thin navy font. Original design only; do not copy any existing game's art, chairs or characters.
>
> Layout: the left half holds one large three-quarter hero render from the front-left, slightly above. The top right holds four orthographic views at the same scale with bottoms on one grid line: front, side, back, top. The side view includes a plain grey blocky mannequin, 5 studs tall, sitting on the seat for scale. The bottom right holds a close-up of the icing drips with sprinkles and of one gumdrop foot, plus a row of colour chips with the palette below.
>
> The chair: "Candy", a sweet-shop chair. The seat is a thick round cookie (golden biscuit #E8B36A, darker baked edge #C98A45) topped with a thick glossy bubblegum-pink icing layer (#FF7EB6, shadow #E0559A). The icing drips over the edge in four big rounded drips, and a few chunky sprinkles (white, lime #7CF24E, yellow #FFD23A, sky blue #4FC0FF) sit on the icing rim. The backrest is a big round swirl lollipop disc facing forward: a thick candy disc with a pink (#FF4FA0) and white spiral and a glossy rim. It is mounted on a thick white lollipop stick rising from the back of the seat, with two small wrapper bows (mint and yellow) on the disc sides. Four slightly thick legs are red-and-white striped candy sticks (#E8394A and #FFFFFF), each on a gumdrop foot in a different pastel (pink #FF9EC8, blue #9BE7FF, green #B8F27A, yellow #FFE08A). Glossy, delicious and playful. Seat top 2.1 studs, lollipop top 5.0 studs, footprint 2.8 x 2.8 studs.
> Avoid: a square seat, drips hanging under the seat like teeth, a thin flagpole stick, a disc so small it reads as a sign, noisy sprinkles all over, any text.

### Blueprint

Overall: 2.8 x 2.8 x 5.0. Symmetric on X, except the sprinkle placement and foot colours, which are paint only. Target 1,900 tris.

| Part | Shape | Size / position | Colour | Bevel | Tris |
|---|---|---|---|---|---|
| `Chair_Candy`: cookie | cylinder, 24 sides | r 1.25, Z 1.35 to 1.80, centre Y -0.25 | `#E8B36A`, edge band `#C98A45` | 0.08, 2 seg | 200 |
| icing | cylinder, 24 sides, top flat ≥ 1.9 dia | r 1.3, Z 1.80 to 2.13 | `#FF7EB6`, shadow `#E0559A` | 0.12, 3 seg | 220 |
| drips x4 | capsules 0.32 wide, 0.35 to 0.55 long | front, left, right, back-left of the icing edge, merged into it | `#FF7EB6` | round | 160 |
| sprinkles x10 | capsules 0.08 x 0.22 | on the icing rim only (an outer ring 1.0 to 1.2 from centre) | white, `#7CF24E`, `#FFD23A`, `#4FC0FF` | n/a | 120 |
| stick | cylinder r 0.14 | Z 1.8 to 3.2, Y +0.95 | `#FFFFFF` | 0.03, 1 seg | 48 |
| lollipop disc | cylinder r 1.0, 0.35 thick, facing -Y | centre Z 4.0, front face Y +0.75 | spiral `#FF4FA0` / `#FFFFFF` (vertex paint on 3 rings x 24 segments) | 0.1, 2 seg | 400 |
| wrapper bows x2 | two wedges + a knot | at X ±1.05, Z 4.0 | `#7CF24E`, `#FFD23A` | 1 seg | 160 |
| legs x4 | cylinder r 0.17, splayed 4° | Z 0.25 to 1.35, at X ±0.85, Y ±0.6 (around the seat centre) | 5 bands `#E8394A` / `#FFFFFF` | 1 seg | 320 |
| gumdrop feet x4 | dome r 0.26, h 0.25 | at the leg bottoms | `#FF9EC8`, `#9BE7FF`, `#B8F27A`, `#FFE08A` | round | 240 |

**Fix versus the current model:**
- The square pink slab with hard edges becomes a round cookie with soft icing.
- The tooth-like drips under the seat become four drips on the edge.
- The thin stick that held the lollipop like a sign becomes a thicker stick. The disc is lowered so it sits at back height (bottom edge at about 3.0), so it reads as a backrest.
- Gumdrop feet are added.

### VFX (light touch, Rare)

| When | Effect | Where (offset) | Numbers |
|---|---|---|---|
| idle | none; only the Neon Rare rim on the pedestal | n/a | n/a |
| on-sit | sprinkle pop: one emitter, square sprites | `SeatTop` (0, 2.2, 0.25) | Emit 10, Lifetime 0.6 to 0.9, Size 0.15 to 0.25, Speed 6 to 9, SpreadAngle 35, Acceleration (0, -25, 0), Drag 2, colours white, `#FF7EB6`, `#7CF24E`, `#FFD23A`, dark tone `#9C1458` (2 of the 10) |
| on-win | a bigger sprinkle pop, plus the lollipop disc spins 360° (client tween, 0.6 s, Back Out) | `Lolly` (0, 4.0, -0.9) | Emit 18, Speed 8 to 12, otherwise the same |
| mobile | counts × 0.6; no disc spin under reduced motion | | |

**Display.** Pedestal body `#C2508A` (pink darkened), Rare blue rim, height 1.0.

---

## 3. Gamer (Epic)

**Rarity.** Epic, $1,500. It has the first glowing parts, and its streamer-chair shape is readable from across the map.

### Prompt

> Style: a premium stylized 3D game-asset concept sheet for a cartoon Roblox game. Chunky, toy-like proportions with thick parts and big rounded bevels on every edge. Glossy, saturated colours in clean flat colour blocks, with one highlight and one shadow tone per colour and shadows that are darker and more saturated, never grey. A thick dark-navy outline (#160F2B) around every shape. Soft studio light from the upper left, a soft contact shadow and a crisp light rim on the edges. Built from simple low-poly-friendly primitives: bevelled boxes, cylinders, spheres, capsules and wedges. It must read clearly as a 64-pixel thumbnail. Light cool-grey background (#E9EEF5) with a faint 1-stud grid. No text, words, logos or watermark. The only allowed text is small dimension labels in a thin navy font. Original design only; do not copy any existing game's art, chairs, brands or characters.
>
> Layout: the left half holds one large three-quarter hero render from the front-left, slightly above. The top right holds four orthographic views at the same scale with bottoms on one grid line: front, side, back, top. The side view includes a plain grey blocky mannequin, 5 studs tall, sitting on the seat for scale. The bottom right holds a close-up of the headrest pillow with its lime lightning bolt and of the glowing LED edge on a wing, plus a row of colour chips with the palette below.
>
> The chair: "Gamer", a chunky esports racing chair. Main colour glossy black (#1E2230, highlight #3A4058). Bold electric-blue (#3FA9F5) side wings curve forward around the shoulders. One wide neon-lime (#9BFF3A) stripe runs down the middle of the backrest. A thick bucket seat has low blue side bolsters. A separate black headrest pillow carries a lime lightning-bolt shape. Two dark shoulder slots sit near the top. Low padded armrests have blue tops on short black posts. A chrome gas-lift column (#C9D2DE) rises from a black five-spoke star base with five chunky round casters. Each wing has one bright glowing blue LED strip along its front edge, and a glowing lime ring sits on the base hub. It looks fast, clean and premium, with big colour zones, not stripes everywhere. Seat top 2.1 studs, headrest top 5.1 studs, base footprint 3 x 3 studs.
> Avoid: many thin stripes, colour bars that look stuck on, flat wings, a seat with no bolsters, thin spokes, any text or brand marks.

### Blueprint

Overall: 3.0 x 3.0 x 5.1. Symmetric on X. Target 2,300 tris, `Glow` included.

| Part | Shape | Size / position | Colour | Bevel | Tris |
|---|---|---|---|---|---|
| `Chair_Gamer`: star base | 5 spokes, box 0.30 x 1.30 x 0.24, radial | Z 0.25 to 0.49, from the hub | `#1E2230` | 0.06, 2 seg | 200 |
| casters x5 | cylinder r 0.22, w 0.22, on a fork | at the spoke ends, radius 1.35 | `#2C2C3A`, hub `#3FA9F5` | 1 seg | 300 |
| hub | cylinder r 0.36, h 0.28 | Z 0.30 to 0.58 | `#2C2C3A` | 1 seg | 60 |
| gas lift + cover | cylinder r 0.16 + cone r 0.28 | Z 0.58 to 1.30 | `#C9D2DE` / `#1E2230` | 1 seg | 100 |
| seat bucket | rounded box | 2.7 x 2.4 x 0.45, Z 1.30 to 1.75, centre Y -0.25 | `#1E2230` | 0.12, 2 seg | 120 |
| seat insert | rounded box | 2.1 x 2.1 x 0.38, top 2.13 | `#1E2230`, highlight `#3A4058` | 0.12, 3 seg | 160 |
| bolsters x2 | rounded box | 0.28 x 2.2 x 0.55, top 2.30, at X ±1.2 (inner gap 2.12) | `#3FA9F5` | 0.1, 2 seg | 160 |
| backrest | rounded box, tilted back 10° | 2.2 x 0.45 x 2.6, Z 2.2 to 4.75, front face Y +0.6 | `#1E2230` | 0.12, 2 seg | 160 |
| lime stripe | inset box, sunk 0.04 | 0.6 wide, full backrest height | `#9BFF3A` | 1 seg | 60 |
| wings x2 | rounded box, angled 15° forward | 0.38 x 0.55 x 2.2, at X ±1.25, Z 2.4 to 4.6 | `#3FA9F5` | 0.1, 2 seg | 200 |
| headrest pillow | rounded box | 1.15 x 0.30 x 0.55, centre Z 4.65, Y +0.5 | `#1E2230` | 0.12, 3 seg | 120 |
| bolt | extruded zigzag 0.05 deep, sunk 0.02 | 0.45 tall, on the pillow front | `#9BFF3A` | n/a | 40 |
| shoulder slots x2 | dark inset boxes, sunk 0.05 | 0.35 x 0.6, Z 4.1, at X ±0.55 | `#0E1018` | n/a | 40 |
| armrests x2 | post 0.22 square + pad 0.40 x 1.1 x 0.18 | pad top 2.65, at X ±1.25, front end Y -0.9 | `#2C2C3A`, pad top `#3FA9F5` | 1 seg | 200 |
| `Glow`: LED strips x2 | box 0.10 x 0.10 x 2.0, sunk 0.04 into the wing front edge | the wing front edges | `#3FA9F5` (Neon) | 1 seg | 100 |
| `Glow`: hub ring | torus r 0.40, tube 0.06 | around the hub, Z 0.45 | `#9BFF3A` (Neon) | n/a | 120 |

Attachments (Roblox local): `SeatTop` (0, 2.2, 0.25), `Headrest` (0, 4.9, -0.5), `WingL` (-1.25, 4.6, -0.4), `WingR` (1.25, 4.6, -0.4).

**Fix versus the current model:**
- Blue and lime bars were stacked on as separate stickers, with thin cyan strips that were noisy. Use three colour zones (black body, blue wings and bolsters, one lime stripe).
- The wings were flat boards. Angle them forward.
- Add a real bucket seat with bolsters, a headrest pillow with the bolt, and a chunkier base and casters.
- Use one thick LED strip per wing, inset rather than laid on top.

### VFX (Epic)

| When | Effect | Where | Numbers |
|---|---|---|---|
| idle | LED colour pulse: the `Glow` Color tweens `#3FA9F5` to `#9BFF3A` and back | `Glow` parts | 2.0 s each way, Sine InOut; one tween per visible chair |
| on-sit | "boot up": the LED Transparency tweens 1 to 0 bottom-up (0.3 s), then pixel pop | `Headrest` | Emit 10 square sprites, Size 0.18, Lifetime 0.4 to 0.6, Speed 4 to 6, Spread 50, colours white, `#3FA9F5`, `#9BFF3A`, dark `#0E1018` |
| on-win | LED strobe x3 (0.1 s on, 0.1 s off) + pixel burst from both wing tops + PointLight flash | `WingL`, `WingR`; light at `Headrest` | Emit 14 per wing, Speed 6 to 10, Spread 40, upward; PointLight Range 8, Brightness 0 to 2 to 0 over 0.4 s, `#7CC8FF` |
| mobile | no pulse tween (static Neon `#3FA9F5`), bursts × 0.6, strobe skipped under reduced motion | | |

**Display.** Pedestal body `#2A3550`, Epic purple rim with PointLight 0.5, height 1.25.

---

## 4. Throne (Legendary)

**Rarity.** Legendary, $3,000. It is the status chair. It must look massive and rich, not spindly.

### Prompt

> Style: a premium stylized 3D game-asset concept sheet for a cartoon Roblox game. Chunky, toy-like proportions with thick parts and big rounded bevels on every edge. Glossy, saturated colours in clean flat colour blocks, with one highlight and one shadow tone per colour and shadows that are darker and more saturated, never grey. A thick dark-navy outline (#160F2B) around every shape. Soft studio light from the upper left, a soft contact shadow and a crisp light rim on the edges. Built from simple low-poly-friendly primitives: bevelled boxes, cylinders, spheres, capsules and wedges. It must read clearly as a 64-pixel thumbnail. Light cool-grey background (#E9EEF5) with a faint 1-stud grid. No text, words, logos or watermark. The only allowed text is small dimension labels in a thin navy font. Original design only; do not copy any existing game's art, chairs or characters.
>
> Layout: the left half holds one large three-quarter hero render from the front-left, slightly above. The top right holds four orthographic views at the same scale with bottoms on one grid line: front, side, back, top. The side view includes a plain grey blocky mannequin, 5 studs tall, sitting on the seat for scale. The bottom right holds a close-up of the big faceted ruby on the crown band and of one tufted cushion corner, plus a row of colour chips with the palette below.
>
> The chair: "Throne", a cute but grand royal throne. A solid, massive polished-gold body (#FFC93C, highlight #FFE59A, shadow #E8A21E) sits on four round bun feet. The front of the seat box has a scalloped apron. The seat and the back panel are deep royal-purple velvet cushions (#7A3CF0, shadow #5626B8), puffy, with four diamond-tufted buttons each. Two low, thick gold armrests end in round knob caps. A tall arched gold backrest carries a gold crown band with three rounded crown points, each tipped with a small ball. A big faceted ruby (#E8243A, highlight #FF7A8A) sits in a thick gold bezel at the front centre of the crown band, glowing softly. It looks heavy, rich and friendly, never spiky. Seat top 2.1 studs, crown top 5.5 studs, footprint 3 x 3 studs.
> Avoid: thin legs, paw feet with tiny toes, pyramids with balls like chess pieces, a tiny square gem, flat cushions, tassels or fine filigree, any text.

### Blueprint

Overall: 2.9 x 2.9 x 5.5. Symmetric on X. Target 2,300 tris.

| Part | Shape | Size / position | Colour | Bevel | Tris |
|---|---|---|---|---|---|
| `Chair_Throne`: bun feet x4 | flattened sphere r 0.35, h 0.30 | at X ±1.1, Y ±1.05 | `#E8A21E` | round | 240 |
| seat box | bevelled box | 2.9 x 2.7 x 1.05, Z 0.30 to 1.35 | `#FFC93C`, shadow `#E8A21E` | 0.12, 2 seg | 120 |
| front apron | 3 shallow arches, inset 0.05 | on the seat-box front | `#E8A21E` | 1 seg | 80 |
| seat cushion | rounded box + 4 tufts (sunk spheres r 0.07) | 2.25 x 2.15 x 0.78, Z 1.35 to 2.13, centre Y -0.25 | `#7A3CF0`, shadow `#5626B8`, tufts `#4A1FA0` | 0.2, 3 seg | 320 |
| armrests x2 | rounded box 0.35 x 2.0 x 0.40 on a front pillar 0.4 square | top 2.65, at X ±1.28 (inner gap 2.2), front Y -0.9 | `#FFC93C` | 0.1, 2 seg | 200 |
| knob caps x2 | sphere r 0.24 | armrest front ends | `#FFE59A` to `#E8A21E` | round | 160 |
| backrest | arched slab, 12-segment semicircle top | 2.7 x 0.45 x 3.0, Z 2.1 to 5.0, front face Y +0.75 | `#FFC93C` | 0.12, 2 seg | 250 |
| back cushion | rounded box + 4 tufts | 2.0 x 0.25 x 2.0, Z 2.45 to 4.45, front face Y +0.55 | `#7A3CF0` | 0.15, 3 seg | 260 |
| crown band | rounded box | 2.4 x 0.40 x 0.32, Z 4.7 to 5.02 | `#FFC93C` | 0.08, 2 seg | 60 |
| crown points x3 | rounded cone + ball r 0.14 | heights 0.55 / 0.75 / 0.55 above the band; top 5.5 | `#FFC93C`, ball `#FFE59A` | round | 300 |
| bezel | torus r 0.40, tube 0.09 | crown band front centre, Y +0.5 | `#FFE59A` | n/a | 160 |
| `Glow`: ruby | faceted gem (low icosphere, flattened front) r 0.32 | in the bezel, sunk 0.04 | `#E8243A` (Neon) | flat facets | 80 |

Attachments: `SeatTop` (0, 2.2, 0.25), `Crown` (0, 5.3, -0.5), `Gem` (0, 4.86, -0.85).

**Fix versus the current model:**
- The current one is a gold box frame on four spindly legs with fussy paw toes. Make it a massive seat box on bun feet.
- The gem was a tiny red square. Make it a big faceted ruby in a bezel, and make it Glow.
- The crown was pyramids with balls on a bar, which read like chess pieces. Use rounded points rising from an arched back.
- Tuft the cushions.
- Add three gold shades so the gold does not read flat yellow.

### VFX (Legendary)

| When | Effect | Where | Numbers |
|---|---|---|---|
| idle 1 | gold glints over the crown | `Crown` (emitter box 2.4 x 0.6) | Rate 1.5, Lifetime 0.5 to 0.8, Size 0 to 0.35 to 0 (star sprite), Speed 0.2, Rotation random, LightEmission 0.8, colour white to `#FFD23A` |
| idle light | one PointLight | `Gem` | Range 5, Brightness 0.6, `#FF8A6A`, Shadows off |
| on-sit | crown points light up left, middle, right (Neon flash 0.1 s each) + glint burst | `Crown` | Emit 12, Speed 2 to 4, Spread 60 |
| on-win | "royal confetti" falling from above the crown + gem flash | 2 studs above `Crown` | Emit 30 squares, Lifetime 1.2 to 1.6, Size 0.2 to 0.3, Speed 3 to 6, Spread 70, Acceleration (0, -12, 0), RotSpeed ±200, colours `#FFD23A`, `#FFF3B0`, white, dark `#561A8E`; gem PointLight Brightness 0.6 to 2.5 to 0.6 over 0.5 s |
| mobile | glint Rate 0.8, confetti 18, light kept | | |

**Display.** Pedestal body `#B8862A`, Legendary gold rim with PointLight 0.8, height 1.5.

---

## 5. Lava (Legendary)

**Rarity.** Legendary, $4,000. It is the top Legendary: embers and glowing rock, visible from across the map.

### Prompt

> Style: a premium stylized 3D game-asset concept sheet for a cartoon Roblox game. Chunky, toy-like proportions with thick parts and big rounded bevels on every edge. Glossy, saturated colours in clean flat colour blocks, with one highlight and one shadow tone per colour and shadows that are darker and more saturated, never grey. A thick dark-navy outline (#160F2B) around every shape. Soft studio light from the upper left, a soft contact shadow and a crisp light rim on the edges. Built from simple low-poly-friendly primitives: bevelled boxes, faceted rocks, spheres, capsules and wedges. It must read clearly as a 64-pixel thumbnail. Light cool-grey background (#E9EEF5) with a faint 1-stud grid. No text, words, logos or watermark. The only allowed text is small dimension labels in a thin navy font. Original design only; do not copy any existing game's art, chairs or characters.
>
> Layout: the left half holds one large three-quarter hero render from the front-left, slightly above. The top right holds four orthographic views at the same scale with bottoms on one grid line: front, side, back, top. The side view includes a plain grey blocky mannequin, 5 studs tall, sitting on the seat for scale. The bottom right holds a close-up of a glowing crack cut into the rock and of the crater with its lava pool, plus a row of colour chips with the palette below.
>
> The chair: "Lava", a volcanic rock throne. It is built from chunky low-poly faceted basalt with big clean facets: dark plum-charcoal (#2B2633), lighter top faces (#4A4255) and deep shadow (#1A1520). A wide rock plinth carries a flat basalt seat slab with a thin glowing lava seam around its edge. Two low boulder armrests sit at the sides. The backrest is a tall tapered volcano peak with a ring of chunky rocks around a glowing crater pool (#FFD23F hot centre, #FF9A1F body). One thick lava drip runs down the front of the peak. Three bold zig-zag cracks are cut into the rock and glow from inside (#FF9A1F, hot core #FFD23F), sitting in the rock, not on top of it. A few cooled-lava pebbles lie around the plinth. The glow is bright but contained; the rock stays dark and solid. Seat top 2.1 studs, peak top 5.4 studs, footprint 3 x 3 studs.
> Avoid: noisy rock texture, flat grey boxes, orange sticks stuck onto the surface, a gold cap, glow covering everything, smoke clouds, any text.

### Blueprint

Overall: 3.0 x 3.0 x 5.4. The silhouette is symmetric on X. Cracks, pebbles and facet jitter may be uneven, so skip A15 and check the silhouette by eye. Target 1,900 tris + 450 `Glow`.

| Part | Shape | Size / position | Colour | Bevel | Tris |
|---|---|---|---|---|---|
| `Chair_Lava`: plinth | faceted block, jittered verts ±0.06 | 3.0 x 2.9 x 0.70, Z 0 to 0.70 | `#2B2633`, top `#4A4255` | 0.06, 1 seg, flat-shaded | 150 |
| seat block | faceted block | 2.5 x 2.4 x 1.43, Z 0.70 to 2.13, centre Y -0.25 | sides `#2B2633`, top `#4A4255` | 0.08, 1 seg | 150 |
| armrest boulders x2 | faceted block | 0.50 x 1.6 x 0.6, top 2.65, at X ±1.4 (inner gap 2.3), front Y -0.9 | `#2B2633` / `#4A4255` | 1 seg | 200 |
| volcano peak | tapered faceted block | base 2.6 x 0.9 at Z 2.13 to top 1.3 x 0.6 at Z 5.0; front face Y +0.6 | `#2B2633`, shadow `#1A1520` | 1 seg | 260 |
| crater rocks x5 | small faceted blocks in a ring | around the peak top, top 5.4 | `#4A4255` | 1 seg | 300 |
| pebbles x4 | low icospheres r 0.15 to 0.25 | around the plinth | `#3A3240` | flat | 100 |
| (paint) | dark contact AO under each block, warm orange bounce on faces next to cracks | | `#5A2A1A` tint | | |
| `Glow`: seat seam | band 0.08 high, inset 0.04 into the seat block, 0.05 below its top | around the seat edge | `#FF9A1F` (Neon) | n/a | 100 |
| `Glow`: crater pool | flattened disc r 0.45 | inside the crater, 0.05 below the rock rim | `#FFD23F` (Neon) | n/a | 60 |
| `Glow`: drip | 3-capsule chain 0.30 wide, merged | the peak front centre, Z 5.0 down to 4.0 | `#FF9A1F` | round | 120 |
| `Glow`: cracks x3 | zig-zag strips 0.10 to 0.16 wide, sunk 0.04 into the faces | one on the peak front at Z 3.0 to 3.8, one on each armrest outside | `#FF9A1F` (Neon) | n/a | 170 |

Attachments: `SeatTop` (0, 2.2, 0.25), `Crater` (0, 5.3, -1.0), `Base` (0, 0.3, 0).

**Fix versus the current model:**
- The current one is a smooth grey box chair whose "cracks" are orange sticks stuck on the surface.
- It has a random gold cap and no volcano read.
- Make it faceted rock with a tapered peak, a crater with a glowing pool, cracks cut into the rock, boulder armrests and a plum-tinted dark palette so the orange pops.

### VFX (Legendary)

| When | Effect | Where | Numbers |
|---|---|---|---|
| idle 1 | embers | `Crater` | Rate 3, Lifetime 1.2 to 1.8, Size 0.14 to 0 (soft dot), Speed 1.5 to 2.5 up, Spread 20, Acceleration (0, 1, 0), Drag 0.5, colour `#FFF3B0` to `#FF9A1F` to `#5A2A1A`, LightEmission 0.6 |
| idle 2 (drop on mobile) | heat wisp: dark textured puff, light top | `Crater` | Rate 1, Lifetime 2, Size 0.6 to 1.2, Transparency 0.6 to 1, colour `#3A2A35`, Speed 0.6 |
| idle light | one PointLight | `Crater` | Range 6, Brightness 0.8, `#FF9A1F`, Shadows off |
| on-sit | the cracks flare (`Glow` Color `#FFD23F` to `#FF9A1F` over 0.5 s) + ember puff + rock chips | `SeatTop`, `Base` | embers Emit 16, Speed 3 to 6; chips Emit 4, dark `#2B2633`, Size 0.25, Acceleration (0, -30, 0) |
| on-win | mini eruption from the crater + lava blobs + light pulse | `Crater` | embers Emit 30, Speed 10 to 14, Spread 25 up; blobs Emit 3, Size 0.4, `#FF9A1F`, Acceleration (0, -30, 0); PointLight Brightness 0.8 to 2.5 to 0.8 over 0.6 s |
| mobile | ember Rate 1.5, no wisp, light Range 4, bursts × 0.6 | | |

**Display.** Pedestal body `#3A2E3E`, Legendary gold rim with PointLight 0.8, height 1.5. Its PointLight is the chair's one light: use it and skip the pedestal light, so the stage stays at one light per chair.

---

## 6. Cloud (Mythic)

**Rarity.** Mythic, $7,500. It is the chase item: it floats, it has a sun and a rainbow, and it is the centre slot on the stage.

### Prompt

> Style: a premium stylized 3D game-asset concept sheet for a cartoon Roblox game. Chunky, toy-like proportions with thick parts and big rounded shapes. Glossy, saturated colours in clean flat colour blocks, with one highlight and one shadow tone per colour and shadows that are darker and more saturated, never grey. A thick dark-navy outline (#160F2B) around every shape. Soft studio light from the upper left, a soft contact shadow and a crisp light rim on the edges. Built from simple low-poly-friendly primitives: spheres, capsules, cylinders and wedges. It must read clearly as a 64-pixel thumbnail. Light cool-grey background (#E9EEF5) with a faint 1-stud grid. No text, words, logos or watermark. The only allowed text is small dimension labels in a thin navy font. Original design only; do not copy any existing game's art, chairs or characters.
>
> Layout: the left half holds one large three-quarter hero render from the front-left, slightly above. The top right holds four orthographic views at the same scale with bottoms on one grid line: front, side, back, top. The side view includes a plain grey blocky mannequin, 5 studs tall, sitting on the seat for scale. The bottom right holds a close-up of the golden sun crown and of the wisp joining the chair to its base cloud, plus a row of colour chips with the palette below.
>
> The chair: "Cloud", a magical floating cloud armchair. One continuous, puffy cloud body made of overlapping chunky spheres: a fat round seat puff with a flat sitting top, two low round armrest puffs, and a tall rounded backrest of three stacked puffs. All of it is joined into one soft shape, white (#FFFFFF) with sky-blue shading underneath (#8FD3FF, deep shade #5AA8E6). The chair floats just above a small flat round cloud base, joined to it by a thin curling cloud wisp. A glowing golden half-sun with five rounded rays (#FFC93C, hot core #FFE59A) sits on top of the backrest. A soft pastel rainbow arches over the backrest from armrest to armrest (pink #FF7EC8, yellow #FFEB4A, green #7CF24E, blue #4FC0FF, purple #C77DFF), and a few small white sparkle stars float nearby. Dreamy, soft and premium. Seat top 2.1 studs, sun top 5.3 studs, footprint 3 x 3 studs.
> Avoid: separate floating blobs that don't touch, a flat disc seat, loose yellow boxes for sun rays, grey shading, legs, any text.

### Blueprint

Overall: 3.0 x 3.0 x 5.3. Symmetric on X. Target 2,000 tris (rainbow and sparkles are VFX, not geometry).

| Part | Shape | Size / position | Colour | Bevel | Tris |
|---|---|---|---|---|---|
| `Chair_Cloud`: base cloud | 5 flattened spheres r 0.5 to 0.7, clustered | Z 0.05 to 0.75, within r 1.4 | white top, `#8FD3FF` underside | round (u 12, v 8) | 350 |
| wisp | tapered twisted capsule r 0.35 to 0.18 | Z 0.70 to 1.40, Y +0.1, slight S curve | `#E6F4FF` | round | 80 |
| seat puff | ellipsoid 2.4 x 2.3 x 0.75, top flattened to a 1.9-dia flat zone | Z 1.38 to 2.13, centre Y -0.25 | white, shade `#CFEAFF` underneath | round | 300 |
| armrest puffs x2 | ellipsoid 0.50 x 1.4 x 0.6, overlapping the seat puff by 0.2 | top 2.65, centre X ±1.25 (inner gap 2.0 at the top; seat area clear at 2.2), front Y -0.8 | white / `#8FD3FF` | round | 360 |
| backrest puffs x3 | ellipsoids, flattened in Y to 0.9 deep | bottom r 0.85 at Z 3.0; two r 0.65 at Z 3.95, X ±0.45; front faces Y +0.6, backs Y +1.5 | white / `#8FD3FF`, deep `#5AA8E6` in the folds | round | 540 |
| `Glow`: sun | half-disc r 0.45, 0.2 thick + 5 rounded rays 0.15 x 0.5 | backrest top, Z 4.6 to 5.3, Y +1.0, facing -Y | `#FFC93C`, core `#FFE59A` (Neon) | round | 180 |

The puffs must overlap by at least 0.15, so the cloud reads as one body. Join them and keep them watertight (voxel remesh 0.05, then decimate back under budget, or overlap shells and run the gate's self-intersection check). The armrests are narrower at their top than the 2.2 rule, so check fit with a seated R15 dummy. If the arms clip, move the puffs out to X ±1.35 and trim the outer side.

Attachments: `SeatTop` (0, 2.2, 0.25), `Base` (0, 0.4, 0), `ArmL` (-1.25, 2.7, 0.3), `ArmR` (1.25, 2.7, 0.3), `Sun` (0, 5.0, -1.0).

**Fix versus the current model:**
- The seat was a flat white disc.
- The backrest puffs floated as a separate cluster that doesn't touch the seat.
- The sun rays were three loose yellow boxes.
- It didn't read as a chair at all.
- Make it one continuous cloud armchair (seat, armrests and back merged), with a visible wisp to the base, blue shading for form, a solid sun, and the rainbow as a Beam.

### VFX (Mythic)

| When | Effect | Where | Numbers |
|---|---|---|---|
| idle 1 | rainbow arch: a Beam between `ArmL` and `ArmR` | `ArmL`, `ArmR` | CurveSize0 = 2.5 up, CurveSize1 = -2.5 (arch over the back), Width 0.3, ColorSequence `#FF7EC8`, `#FFEB4A`, `#7CF24E`, `#4FC0FF`, `#C77DFF`, Transparency 0.3, LightEmission 0.5, Segments 16, FaceCamera on |
| idle 2 (drop on mobile) | cloud wisps drifting off the base | `Base` | Rate 2, Lifetime 2 to 3, Size 0.8 to 1.6, Transparency 0.4 to 1, colour white to `#8FD3FF`, Speed 0.3, Spread 180 (flat), textured puff sprite |
| idle 3 (display only, off under reduced motion) | gentle bob: the whole model ±0.15 studs on a 2.4 s sine | the model pivot | never while seated (the Seat is anchored) |
| idle light | one PointLight | `Sun` | Range 6, Brightness 0.7, `#FFE59A`, Shadows off |
| on-sit | the rainbow Width tweens 0 to 0.3 (0.4 s, Back Out) + star sparkles | `Sun` | Emit 10 star sprites, Size 0 to 0.4 to 0, Lifetime 0.6, Speed 2 to 4, colours white, `#FFE59A`, dark `#5AA8E6` |
| on-win | "sunburst": radial star burst + rainbow confetti + sun pulse | `Sun`, `SeatTop` | stars Emit 24, Speed 6 to 10, Spread 180 in the facing plane; confetti Emit 12 in the 5 rainbow colours, Acceleration (0, -10, 0); sun `Glow` Size × 1.25 and back (0.4 s); PointLight Brightness 0.7 to 2.2 to 0.7 |
| mobile | static rainbow (no width tween), no wisps, no bob, bursts × 0.6 | | |

**Display.** Pedestal body `#6FA8D6`, Mythic rainbow rim (Color cycles through the 5 rainbow hexes, 6 s loop) with PointLight 0.8, height 2.0, centre slot. Skip the pedestal light: the chair's `Sun` light is the one light.

---

## Blender checklist per chair

1. Block out the silhouette from the blueprint numbers. Check the seat top 2.13, the footprint, and the front-edge and armrest limits against a 5-stud R15 block dummy sitting at seat centre (0, -0.25).
2. Build each part as its own primitive with its own bevel. Name the objects `Chair_<Name>` and `Glow`.
3. Vertex paint: base, highlight on bevels, contact AO, saturated shadow. Use one white material per object.
4. Inset every Glow part 0.03 to 0.05. Check that no face is coplanar with another.
5. Run the kit gate: tris ≤ 3,000, watertight, no n-gons, transforms applied, and A15 mirror where listed.
6. Render the preview (EEVEE, as `assets/models/README.md` describes) next to the old one, and check the 64 px silhouette.
7. Export FBX and GLB. Import to Studio. Set the Glow parts to Neon with collision off. Set the main mesh to CollisionFidelity Box. Sit an R15 at a table and on the display, and check for clipping from the first-person and third-person cameras.
