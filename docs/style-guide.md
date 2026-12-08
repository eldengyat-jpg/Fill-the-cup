# Pour or Lose! style guide: "Juice Bar" look

This guide comes from two sources: web research on 2025–26 trend/"slop" Roblox games and the LihFolk vault (the Ink and Candy kit, HUD Design, Game Feel and Juice, and Stylized Lighting Recipes). It uses the genre's conventions and copies no other game's assets or layouts.

## Signature
- **Juice versus juice.** Each seat's colour is that player's equipped drink colour (`Catalog.color(s.drinks[i])`). It shows on the lane neon, the score pips and the name tint. Buying a drink changes your side, and the bot stays Water blue.
- **Cup-pip score meter.** Each side has 5 small cup icons, and a cup fills each time that side wins a round. Players can read it in under a second, and it belongs to this game alone.

## Tokens
| Token | Hex | Use |
|---|---|---|
| ink | `#160F2B` | Every outline and text stroke |
| dusk | `#2D2852` | Panel canvas |
| duskRaised | `#3B3566` to `#4A437A` | Cards |
| duskSunken | `#1F1B3D` | Tracks, pips when empty |
| gold | `#FFD24A` | Score, prizes, featured |
| go | `#7BF5A6` to `#25C773`, lip `#12804A` | The one primary action (QUICK PLAY, LOCK IN, REMATCH) |
| pour | `#FFC15A` to `#FF7B22`, lip `#B9480A` | HOLD TO POUR |
| info | `#7CC8FF` to `#3D93F0`, lip `#1D58A8` | PLAY BOT |
| premium | `#FFE27A` to `#FFB224`, lip `#B06B00` | Perfect Pour, Shop |
| danger | `#FF7A98` to `#EE3D66`, lip `#9A1838` | Leave, Juice Steal |
| neutral | `#9C94DB` to `#6E66B3`, lip `#40397A` | Secondary |

## Type
- Use Fredoka One for every label and button. Use Luckiest Guy only for big centre announcements.
- Text is white with an ink UIStroke of about 7% of the text height. Never use a 1 px TextStroke.

## Buttons ("slabs")
- A slab has a face with a vertical gradient (white to 72% grey, multiplied by the role colour) and a gloss strip over the top 42% (white at 0.78).
- The face carries a 3 px ink stroke and a 12 px corner radius. A darker lip sits 6 px below the face.
- Press: scale 0.94 in 0.05 s, then release with Back Out in 0.16 s. Hover: scale 1.04.
- The CTA pulse (QUICK PLAY) scales 1.0 to 1.06 on a 0.6 s sine loop.

## HUD
- **Top centre:** the score pill, a dusk panel with a 4 px ink stroke and a 22 px radius. It holds the names, the cup pips and the bottle readout. The timer is a gold number under the pill.
- **Bottom:** POUR (large, left) and LOCK IN (right). The ability slabs sit above them.
- **Lobby:** a giant pulsing QUICK PLAY at bottom centre. A coins pill and a SHOP rail button sit on the left edge.
- Keep the centre third clear for the table.

## Announcements
- Use Luckiest Guy with a gold gradient and a 5 px ink stroke. Motion: scale 0 to 1.15 with Back Out over 0.18 s, settle to 1, hold, then fade while rising.
- Tiers:
  - Round win: "ROUND WIN!", 1 s.
  - Perfect Pour: "PERFECT!" with a rainbow sweep, 1.2 s.
  - Match win: "YOU WIN!", 2 s, with confetti and a flash.
  - Loss: "YOU LOSE…" in danger red with a small drop, 1.6 s.

## VFX
- **Splash:** an ParticleEmitter burst at the cup rim, tinted with the drink colour, on each reveal fill.
- **Winner cup:** a gold Highlight outline and a sparkle burst.
- **Screen:**
  - Win flash: white at 0.35, fading in 0.25 s.
  - Confetti: 70 UI rectangles in the token colours, about 2 s.
  - Camera shake: 0.25 studs for 0.2 s on a match win only.
- **Reduced motion** (`GuiService.ReducedMotionEnabled`) turns off the shake, the pulse and the confetti.

## World
- **Lighting:**
  - Ambient `(110,110,125)`, OutdoorAmbient `(150,150,160)`, Brightness 2.5, ClockTime 13.5.
  - EnvironmentDiffuseScale 0.3, EnvironmentSpecularScale 0.
  - Atmosphere: Density 0.25, Haze 0.5, Glare 0.
  - Bloom: Intensity 0.5, Size 24, Threshold 1.2.
  - ColorCorrection: Contrast 0.08, Saturation 0.15.
- **Materials:** SmoothPlastic with bright flat colours. Grass is `(74,202,70)`.
- **Neon:** used for accents only (lane strips in the seat colours, table rim).

## Sounds
All sounds are free public Creator Store audio (no uploads used): DailySoundsFX synthesized originals,
plus Roblox-licensed APMOfficial and ProSoundEffects. Ids and volumes live in `src/client/Sfx.luau`.
Pour loop (pitch rises with the fill, lower for pour back), glug on release, lock click, drum roll,
reveal pop, round win coin, round lost power-down, perfect pour, cup steal whoosh, match win sting,
match lose, countdown ticks (last 3 s), button clicks, prize-roll land, shop purchase coin.
