# Reference pass 1 (owner screenshots, 2026-12-07)

Screenshots: `docs/refs/1.webp` to `9.webp`. They come from two popular "sit at a table and 1v1" trend games. **Use them for genre conventions only.** Do not copy their names, icons, layouts or art one-to-one, and do not use anime IP (no named characters, chairs or bundles).

## What these games share

### Map
- A bright island floating over a cartoon ocean or sky. It is small enough to see whole from spawn.
- Saturated green **stud-textured grass** (the classic Roblox studs) with a wooden fence around the play area.
- Many identical **duel tables** laid out in a grid on open grass. Each table has two chairs. The players sit **side by side or facing each other**.
- Landmarks around the edge:
  - Leaderboard walls ("most wins", "top playtime").
  - A spin wheel.
  - A gate arch at the entrance.
  - A **chair showcase**: a row of pedestals, each with a glowing, animated chair skin and a floating "EXCLUSIVE · NAME" label.
- Palm trees, blocky rocks and sand rings. The props are low-poly and chunky.

### Tables
- Simple wooden table with plain wooden chairs. The chairs are the "skin" slot.
- Over each table floats a billboard with `0/2`, the mode name, and the stake (for example `$100`), in a pixel or stroked font.
- Over each player floats a stack: **rank title** (ROOKIE, FIGHTER), then the **name**, then **wins/cash**.

### HUD
- **Left rail:** big square **icon tiles**. Each tile has an illustrated icon, a stroked label underneath, a coloured tile background (purple, orange, blue, green) and a red count badge (`1`, `2`, `21`).
- **Bottom left:** a large currency readout (icon + big green number) with a `+` buy button. Next to it is a "FRIENDS BOOST +0%" pill with a `+` invite button.
- **Top right:** small dark pills for Daily Rewards, Quests, Invite and Update Log, each with a red badge.
- **Top centre:** a server-wide paid action button ("TROLL ALL" / "JUMPSCARE ALL" style).
- **Right edge:** a stack of offers. Each offer has an illustrated icon, a ribbon ("BEST DEAL!", "MOST POPULAR!"), a name ("2X LUCK") and a green R$ price pill. Also STARTER PACK and VIP.

### Panels (shop, daily)
- The header is a saturated bar (pink-red for the shop, orange for daily rewards) with a **stud texture**. It has a big white stroked title and a square red X.
- The body is **dark translucent** with the world blurred behind it.
- Section titles look like `- PACKS & CHAIRS -`.
- Bundle rows read item + item + item, then a green price slab with a crossed-out "149 VALUE".
- Daily rewards: day cards in a row, a big green **CLAIM**, a blue **SKIP DAY** (R$) and a yellow **CLAIM ALL!** (R$). Tabs underneath: DAILY / GROUP / PLAYTIME.

### Feel
- Everything is **bright and loud**. There is very little dark UI chrome outside the panel bodies.
- Rainbow gradient text is used for premium things ("STARTER PACK").

## Gap list (what we have now, and the change)
| Area | Now | Change to |
|---|---|---|
| Island | Flat green slab, white fence | Stud-texture grass, sand ring, ocean, palms, wood fence, blocky rocks |
| Tables | 4 tables, one per corner, with a divider | A grid of 8+ tables, two chairs each, no divider. Keep the cups and bottles on top. |
| Table label | Sign on a pole | Floating `0/2 · PRACTICE / 1v1 · WIN 40–300` billboard |
| Player label | Name only | Rank title + name + wins |
| Chair skins | Not built (deferred) | A pedestal showcase near spawn, then real chair skins (needs a scope decision) |
| Left rail | Coins pill + one SHOP slab | Square icon tiles: SHOP, DRINKS, DAILY, REWARDS, with red badges |
| Currency | Coins pill on the left | Big bottom-left readout with a `+` button |
| Offers | None | A right-edge stack (2x Coins, Starter Pack) once product ids exist |
| Panels | Dusk panel with an orange gradient header | Stud-textured coloured header, dark translucent body, background blur, square red X |
| Daily rewards | Not built | 7-day panel: CLAIM / SKIP DAY / CLAIM ALL |

## Open questions for the owner
- **Chair skins:** we cut them from the lean launch. These games treat chairs as the main thing you collect. Should chairs come back in?
- **Seating:** should players sit side by side (as in the references) or face each other across the table (as we do now)?
- **Server-wide paid action** ("troll all" style): do we want one at launch?
