# Match HUD and win moments: case study and direction

Date: 2026-12-07. Sources: three research passes (Roblox games and docs, top mobile games, our own style audit). We take patterns only and never copy any game's art.

## Why the current top bar and the mockups felt cheap

Everything the owner likes is built from **raised, glossy, coloured objects**:
- `Style.slab` buttons: role gradient, gloss band, drop shadow, Back-ease pop.
- Shop cards, the prize roll and the ChatGPT icons.

The top bar is the opposite:
- It is one flat, translucent dark `Style.panel`, with no gradient, gloss, shadow or icon art.
- It adds a third font (`BuilderSansExtraBold`) and thin 2 px text strokes.
- It crams five rows (name, pips, gauge, score, "FIRST TO 5") into 96 px.
- The timer and status pill float as separate dark disks.

The mockups repeated the same flat look. That is the gap the owner sees.

## What good games do (common patterns)

1. **One compact cluster at the top centre**, mirrored: you on one side, the rival on the other, the timer in the middle (Clash Royale, Brawl Stars, Rocket League Sideswipe; also the Roblox score bar tutorial and Laser Tag sample).
2. **Each side has one fixed colour everywhere**, and the score is drawn as **icon slots that fill** (crown sockets that turn gold), not as a number plus a label.
3. **Every element is a stacked plate:**
   - dark outline
   - lit face
   - darker bottom bevel strip
   - white gloss on the top half
   - hard shadow offset straight down

   Never a single flat Frame.
4. **Text is two-tone** (vertical gradient), with a thick dark outline and a hard shadow underneath.
5. **The timer becomes the drama:** white and calm, then red with a per-second pulse and tick in the last 3 s (Overcooked).
6. **The opponent's lock-in is a stamp.** A check badge slams onto their plate; their amount stays hidden (card battlers).
7. **Results are a hold beat with anticipation:** dim, drumroll, reveal, impact, celebration, reward. Mario Party's suspense reveal is the closest match to our secret pour.
8. **The winner is celebrated in the world too:** a camera push, an emote, a crown, confetti on the character. Rewards fly into the counter afterwards.

Premium vs amateur, in one line: premium is layered plates, two-tone outlined text, one icon family, and staggered overshoot motion; amateur is flat fills, thin strokes, linear fades, and everything appearing at once.

## Direction for Pour or Lose

**"Juice tickets"**: the top bar becomes three chunky slab objects that look like they were cut from the same sheet as our buttons.

- **Two player plates**, one per side, built like `Style.slab`, with the player's own drink colour as the gradient.
  - Each plate holds the drink icon, a small name, and **5 cup sockets**.
  - A won round **fills a cup** with that drink's colour and makes it pop. The cups are the score, so no "2 – 1" number and no "FIRST TO 5" label are needed.
  - Your plate gets a gold rim and a gold "YOU" tag.
- **A timer medallion in the middle**: a gold `premium` slab circle with a draining ring.
  - It goes red and pulses with a tick at 3 s or less.
  - The round number sits on a small ribbon under it.
- **Opponent locked in**: a green check badge stamps onto their plate (scale 1.6 to 1, -15° to 0°, 0.2 s, Back ease).
- **Match point**: the last empty cup glows gold and pulses. **Last call**: the ribbon turns red and reads "LAST CALL".
- **Bottles leave the top bar.** The big % on each bottle at the table already shows them.
- **Fonts**: GothamBlack for everything, LuckiestGuy only for big moments. Drop `SUB_FONT`. Text strokes are 2.5 px or thicker.

### Round win (about 2.6 s, so it stays snappy across up to 9 rounds)

| Time | Beat |
|---|---|
| 0.0 | Both locked. HUD dims slightly, drumroll (already in game) |
| 0.0–0.8 | Both cups fill side by side (already in game) |
| 0.8 | Short hit-stop. The winner's cup flashes, a small world shake, sparkles at the cup |
| 0.9–1.3 | A "ROUND WIN!" ribbon slams in tilted (0 to 1.2 to 1.0) |
| 1.3–1.7 | A juice drop flies from the cup to the winner's plate; the next cup fills and pops |
| 1.7–2.6 | The winner's character does a short cheer; the ribbon exits upward |

### Match win (about 6 s)

| Time | Beat |
|---|---|
| 0.0–0.9 | Same reveal, longer drumroll, slight camera push-in |
| 0.9 | Last cup slams full, bigger shake, gold screen flash |
| 1.2–2.2 | Camera to the winner, victory emote, world confetti, crown drops onto their head |
| 2.2–3.0 | "CHAMPION!" ribbon with slow rotating rays; the prize icon stamps in |
| 3.0–4.5 | Coins fly into the cash counter, which ticks up |
| 4.5–6.0 | REMATCH and LEAVE slabs bounce in. The loser sees a softer "So close!" |

## Build notes (Roblox)

- `UIStroke` does not scale with the screen. Use one stroke width that reads on an 844 x 390 phone (3 px).
- `ParticleEmitter` does not render in a ScreenGui. UI confetti is tweened ImageLabels (`Style.confetti` already does this). Real particles go on world parts (the cup, the character).
- Keep the top-left clear for the LEAVE button and the Roblox top bar; respect `ScreenInsets`.
- Everything respects `Style.reduced()`.

## Art we still need (ChatGPT, Sheet 6 in art-prompts.md)

- Cup socket, empty and full (white, so code can tint it)
- Gold timer medallion frame
- "ROUND WIN!" ribbon
- "CHAMPION!" ribbon with rays
- Green check stamp
- Crown

Everything else is code.
