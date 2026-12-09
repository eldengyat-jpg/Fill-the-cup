# Polish plan: lobby rail buttons, UI fixes, map fixes (2026-12-08)

Source: a live Studio audit on 2026-12-08, with screenshots in `docs/screens/audit-2026-12-08/`. Three AI reviewers rated the screenshots:
- a map art director
- a UI/UX designer
- a rail/button designer

Their findings are merged below, and I picked one answer wherever they disagreed. Sections 2 and 3 are built; each has its own status list.

Standing rules:
- No publishing.
- Robux products stay OFF until real product IDs exist.
- The BOO! jumpscare is on (owner, 2026-12-08); Reduced flashes/motion get a soft version.
- Genre conventions only; never copy a specific game.

Coordination: the "Game audit and final polish" session owns the PourWorld layout. In its branch `claude/game-audit-polish-05b970`, the fence has moved, the showroom is at SZ0 = 72, and the stage and tables have moved. Do map items with that session, not against it.

## Scores today (1-10)

| Area | Score | Reviewer |
|---|---|---|
| Lobby HUD | 6 | UI |
| Match HUD | 5 | UI (older capture) |
| Results | 6 | UI (older capture) |
| Shop window | 4 | UI (older capture) |
| Phone readability | 5 | UI |
| Map composition | 5 | Map |
| Ground and paths | 3 | Map |
| Props and set dressing | 5 | Map |
| Landmarks | 6 | Map |
| Colour and lighting | 5 | Map |

The strongest pieces are the QUICK PLAY button, the drink statue, the How to Play board and the chair showroom.

## 1. Left rail: SHOP, SKINS, CODES, TROLL (do first)

All four icons already exist and are uploaded (`Catalog.luau`). See `docs/screens/audit-2026-12-08/07-button-icons.png`.

| Order | Tile | Style role | Icon | Opens |
|---|---|---|---|---|
| 1 | SHOP | `premium` (gold) | `Catalog.ICON_SHOP` (pink bag) | Shop window (drinks) |
| 2 | SKINS | `info` (blue) | `Catalog.ICONS.chair` | Chair skins window |
| 3 | CODES | `pink` | `Catalog.ICONS.gift` | Codes window |
| 4 | TROLL | `purple` | `Catalog.ICONS.troll` | Troll window |

**SHOP tile verdict: keep it, with a light redesign.**
- Move it from orange `pour` to gold `premium`. Orange is also the HOLD TO POUR colour, while gold reads as money and makes the pink bag stand out.
- Make the shop window `premium` too, so the tile and the window it opens match.
- Shrink every rail icon to `fromScale(0.95, 0.95)` at Y 0.42, so icons stop covering their caption.
- Keep green (`go`) for QUICK PLAY only.

Layout:
- **Size and position:**
  - Tiles are 104x104 with a 12 px gap.
  - PC: one column, keeping the current `h/900` scale and the (16, 0.45) anchor.
  - Phone: a 2x2 grid, switched in `layoutLobby()`. A 4-tile column would run into the top bar and the cash readout.
- **No list layout:** don't put a `UIListLayout` on the rail. `Style.slab` parents its shadow as a sibling, so a layout would turn the shadows into cells. Use manual offsets, or one holder Frame per tile.
- **Cash:** the polish branch (merged 2026-12-08) already moved the cash readout to the top-left on phones. Build on that: keep it clear of the 2x2 grid, and on PC move it into the rail, under the tiles, on a `Style.panel` pill (DUSK at 0.22, 3 px stroke, radius 14). Today the green `$10` text is almost the same colour as the grass, and on phones the thumbstick sits on top of it.
- **Badges** (`Style.setBadge`):
  - SHOP shows "!" when an unowned drink is affordable.
  - SKINS shows the count of new chairs.
  - CODES shows "!" until it is first opened.
  - TROLL has no badge.
  - Badges bob ±3 px (Sine, 0.6 s).
  - Only one element on screen pulses at a time.
  - Everything respects `Style.reduced()`.
- **Entrance:** a staggered `Style.popIn` per tile, 0.05 s apart.
- **Open windows:** hide the rail and the cash while any window is open. Today the SHOP tile stays tappable above the scrim, and the cash shows twice.

### SKINS (chair skins)

**Catalog:** add a `Catalog.chairs` list with the prices from `docs/chair-art-prompts.md`:

| Chair | Price |
|---|---|
| Default | free |
| Candy | $750 |
| Gamer | $1,500 |
| Throne | $3,000 |
| Lava | $4,000 |
| Cloud | $7,500 |

**Server** (`ShopService.server.luau`, in the same style as the drink ops):
- Add `buyChair` and `equipChair` ops, using `p.chairs` and `p.equipped.chair`.
- When a player sits, clone the equipped `Chair_*` from PoLModels in place of `Chair_Default`, so the opponent sees it.

**Data fix:** PlayerData defaults to `chairs = { diner = true }`, and the group gift grants `chairs.bottlecap`. Neither ID matches the v6 chairs. Map `diner` to `default`, and decide what `bottlecap` becomes: an existing chair, or coins.

**Client:**
- The window reuses the shop cards, with BUY / EQUIP / EQUIPPED states and a rarity colour stripe.
- Use a ViewportFrame preview of each chair model, not a flat swatch.

**World:** this tile replaces the "CHAIR SKINS" world board that is already due for deletion.

### CODES (DONE 2026-12-08: POUR250 = $250, expires 2027-07-01; in Studio v83, redeem playtested)

**Client:**
- A window with a TextBox, a REDEEM slab and a toast for the result.

**Server:**
- Add a `redeem` op on `ShopNet`.
- Keep the code list on the server only (ServerStorage or ServerScriptService), never in Shared, because Shared replicates to every client.
- Clean the input: trim it, uppercase it, and cap it at 20 characters.
- Each code has an expiry date.
- Record the codes each player has redeemed in PlayerData (`p.codes`), and check `PlayerData.ready` first.
- After 5 failed attempts, lock that player out for 60 s, on top of the 0.25 s click limit.
- Rewards are cash or free cosmetics only.

**Owner:** pick the launch codes and their rewards. For example, a code that gives $250.

### TROLL (19 Robux, stays OFF until a product ID exists)

**Config:**
- Add `Config.PRODUCTS.troll = 0`.
- `Config.FEATURES.trollScare` is `true` (owner, 2026-12-08); set it to `false` to hide BOO!.

**Client:**
- The tile and window always show. While the ID is 0, the PAY slab is dimmed and reads "SOON".
- The window has a player list, a troll picker, and PAY. Trolls are anonymous; there is no block toggle (owner, 2026-12-08).
- The trolls are:
  1. one white flash, 0.25 s at most, through `Style.flash`, with no strobing;
  2. a goofy-avatar effect for a few seconds.

**Server flow:**
1. Before the buy prompt opens, store a pending intent `{buyer, target, kind}`.
2. Check the intent:
   - the target is not the buyer;
   - the target is still in the server;
   - the target is in the lobby, not seated. A flash during a pour would be paid griefing of a match.
3. Apply a cooldown per target and per buyer.
4. Check everything again in `PurchaseService.ProcessReceipt`.
5. If the target is no longer valid by then, grant a stored troll charge. Never lose a purchase.

## 2. UI fixes (after the rail)

**Status 2026-12-08 (branch `claude/ui-map-polish-6955bc`).** Fresh captures are in `docs/screens/recapture-2026-12-08/`. The v2 match HUD (drink plates with cup pips) replaced the scoreboard the audit saw, so items 3 and 4 were adapted to it:
- [x] 2. STEAL CUP uses `purple`; red (`danger`) is left for LEAVE only.
- [x] 3. The "% IN CUP" readout sits on its own `Style.panel` plate (up to 44 px text, tinted with your drink). The duplicate was the "% LEFT IN BOTTLE" line under it, so that line is gone. The scoreboard chips keep both bottles, because the rival's bottle is key info, and your own amount still shows on the world bottle and in the pour view.
- [x] 4. The leader's plate gets a gold edge (5 px). It is set with the cups, so it waits for the reveal. Names are not tinted: the plates are already drink-coloured and tinted text would vanish. Empty pips are the cup icons now, so the DUSK_HI pip style no longer applies.
- [ ] 5. Open, for the CODES/shop session (ShopClient is theirs).
- [x] 6. Already built: the HUD LEAVE hides while Results show (`renderMine`).
- [x] Phone sizes: POUR BACK is 62 px tall on phones (already over 44). The phone top HUD floor went from 0.5 to 0.6, so its smallest text (24 px chips, 24 px name floor) draws at 14 px or more. The PrizeRoll odds line went from 20 to 26 px, so 14 px at the 0.55 small-screen scale. The shop close button is still open (ShopClient).
- [x] Leaderboard board: the TOP PLAYERS banner (now y 4-68) no longer covers the MOST WINS / BEST STREAK headers; the panel starts at y 76.

1. **Cash readability:** the pill backing and rail placement from section 1.
2. **Red means three things:** LEAVE, STEAL and the loss screen are all red. Set `STEAL_COLOR = "purple"` and keep `danger` for LEAVE only.
3. **Match HUD cups:**
   - The cups are small, and the "0% FULL" text sits on the cyan table glow. Give the fill % a `Style.panel` plate, 44 px text tinted with the drink colour.
   - Remove the duplicate "BOTTLE LEFT" from the scoreboard.
4. **Scoreboard names:**
   - Colour each player's name and filled pips with their drink colour.
   - Draw empty pips as `DUSK_HI` with a 2 px white stroke.
   - Give the leader's score a gold stroke.
5. **Shop locked items:**
   - Replace the dim purple "NEED $150" slab, which looks tappable, with a progress bar ("$10 / $150").
   - Show a tinted glass silhouette in place of the flat colour swatch.
   - Cut the card height to 170.
   - Make sure text draws at least 14 px on phones.
6. **Results screen:** hide the HUD LEAVE button while results show, so there is only one LEAVE.

The match, results and shop captures are older than the code. Recapture them before building items 3-6.

## 3. Map fixes (do these with the polish session, which owns PourWorld)

**Status 2026-12-08 (branch `claude/ui-map-polish-6955bc`).** Everything is built in `WorldBuilder` from Parts plus the existing kit meshes: a new Blender mesh would need a manual upload in Studio, so none were made.
- [x] 1. The open grass is filled: parasol tables between the front-row decks, flower beds between the back-row decks, a north row of both, benches on the path and on the corner planters, darker grass patches under them.
- [x] 2. The island bands are visible turf now (top 0.15, over the mesh's pale patches) in a calmer green (104, 190, 78), with darker and lighter patches. The PourGrade saturation went from 0.18 to 0.1.
- [x] 3. Each table sits on a 16x12 oak deck with plank seams, joined to the cross path by a 4-wide boardwalk spur.
- [x] 4. A 4.5-stud dirt band under the grass lip, then a dark-earth layer to -9, runs flush along every exposed band edge (an outward rock skirt was tried first and read as a grey plank).
- [x] 5. The stage is 3 studs tall (all of it, wings too), with two 1-stud steps, a row of coloured Neon bulbs under the lip, and a purple truss arch over the how-to board with three coloured spot heads. How-to board: the art is cropped 5 % (its dark margin falls off the screen) and the kit's gold header block and star are covered by a chunky orange HOW TO PLAY sign in the leaderboard's style.
- [x] 6. The kit hedges are replaced by round bushes with flower dots (big plus small ball per spot).
- [x] 7. The raised edge blocks are raised planters now: a stone box (the collider) with a turf bed and flowers on top. The flat pale patches are under the new turf.
- [x] 8. Rocks are clusters of three low kit boulders (Rock_A, Rock_B), half buried, tinted warm. Rock_C (the gravestone) is no longer used.
- Minor: [x] corner pads have a bench and planter flowers; [x] the spawn is a round gold pad on a cream ring (the box is invisible); [x] the clipped hedge is gone with the hedges; [ ] fence colour at one corner not checked; [ ] per-player seat colours not done (optional).

1. **Empty grass:** tables are specks with 20-30 stud gaps. Either fill the gaps or tighten the playable area:
   - flower beds, benches, drink stands, umbrellas;
   - or shrink the playable area to about 140x140.
   - This is a trade-off with the owner's "bigger map" request: fill the space rather than shrink it.
2. **One flat neon green everywhere:**
   - Lower the saturation by about 20%.
   - Add 2-3 grass tones in large patches: darker under props, lighter near paths.
3. **Tables float on bare grass:** give each table a 16x12 wood or beige deck pad, joined to the cross path by a 6-stud spur.
4. **Thin island slab:** the main island reads as a sheet of paper next to the detailed sky islands. Add a 6-10 stud dirt band plus a stepped rock skirt under the edge, or a 4-stud sand beach ring.
5. **Stage:**
   - Today it reads as a flat pink carpet.
   - Raise it 3 studs (about 20x12) with steps, a back arch or truss, and coloured lights.
   - Fix the How to Play board crop and topper while doing this (backlog item).
6. **Hedges:** the 1-stud segmented strips read as plastic curbs. Replace them with 3-4 stud rounded bushes with flower dots, or delete them.
7. **Pale green rectangles:** they look like leftover zone parts and may z-fight. Delete them, or make them raised planters with trim.
8. **Rocks:** single upright grey slabs read as gravestones. Use clusters of 2-3 low, round boulders, half buried, with a warm tint (Blender kit).

Minor fixes:
- Give the corner pads a bench, bushes or a kiosk.
- Make the yellow spawn pad rounded, or put a cup decal on it.
- Check the fence colour, which differs between runs at one corner.
- Fix the clipped end of the hedge left of the statue.
- Side-by-side seating is intentional (owner decision). If it needs to read as a duel, colour the seats and table halves per player.

## Suggested order

1. Build the rail (4 tiles, cash pill, badges) and the SKINS window plus its server ops. This is the most visible change, and the art already exists.
2. Build the CODES window and server.
3. Build the TROLL window, intent flow and cooldowns, behind the product-ID switch.
4. Do UI fixes 2-6 after fresh captures.
5. Do map fixes 1-8 with the polish session, after its current PourWorld rebuild is saved.

## Owner decisions needed

- Launch codes and their rewards.
- What the group-gift `bottlecap` chair becomes.
- Whether the SHOP tile turns gold (recommended) or stays orange.
