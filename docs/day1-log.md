# Day 1 log (2026-12-07)

## Where the code lives
- Disk is the source of truth: `src/shared` (Config, Rules), `src/server` (WorldBuilder, TableService), `src/client` (TableClient).
- Studio copies: ReplicatedStorage.Shared, ServerScriptService.Server, StarterPlayerScripts.Client. They're pushed through the Studio MCP (the local HTTP sync was blocked by the Assistant HTTP allowlist).
- Rules tests: `lune run tests/run.luau` (51 pass: the worked example, ties, refills, 4–4, fifth win, 0–0 / idle / round cap, Perfect Pour, Juice Steal, Last Call, prize roll, bot legality).

## Tested in Studio (1 player + bot)
- Quick Play seats you at a table, the table camera locks, and the solo panel shows Play Bot / Leave Table. Pass.
- Play Bot starts a practice match. Bot locks in after a short random delay. Pass.
- Hold to Pour: 1.5 s hold gives about 35% (20/s plus input lag). The private cup preview fills, and the bottle preview drops. Pass.
- Lock In, then the reveal: both cups fill, the score and the sign update, and bottles drop. Pass.
- Full match to results: Last Call ended it correctly (you 0 juice, bot 5 juice needing 2 wins). Results panel shows. Pass.
- Rematch vs bot starts a new practice match at 0–0. Pass.
- Leave mid-match: free camera restored, jump re-enabled, bot removed, HUD hidden. Pass.
- Server rejects nothing valid: scripted lock 33 was accepted and echoed privately. Pass.

## Not tested yet
- **Two real players** (needs 2 clients). In Studio: Test tab → Clients and Servers → 2 Players → Start. On both clients, walk to the same table and press E on each chair, or press Quick Play on both. Check:
  1. the match starts when the second player sits;
  2. you never see the other player's cup fill before the reveal;
  3. one player leaving mid-match gives the other the "Opponent left" toast (and +40 coins if they were ahead after round 1);
  4. both players pressing Rematch starts a new match.
- Floating labels (cup % numbers, BOTTLE LEFT numbers, seat names, "OPEN · SIT"). They exist with the right text, but the screenshot tool doesn't draw them. Check by eye.
- Phone layout (Device Simulator).
- Sounds: none yet.

## Known gaps carried to Day 2
- Coins are in memory only. Persistence (DataStore), shop, sodas, group gift come next.
- Perfect Pour and Juice Steal: rules are done and tested. No buttons or products yet (switches off in Config.FEATURES).
- Chair Pop is a quick bounce. No sound or particles yet.

# Day 2 log (2026-12-07)

## Added
- `src/server/PlayerData.luau`: saved profiles (coins, wins, streak, best streak, owned drinks, equipped drink, group gift claim, bot daily cap).
  - DataStore `PourOrLose_v1`, using UpdateAsync with a session lock, retries, 60 s autosave, and save on leave and on shutdown.
  - If saving fails on a live server, the shop stays locked. In Studio a temporary profile with 1000 test coins is used instead.
- `src/server/ShopService.server.luau`: buy/equip drinks, group gift (off until `Config.GROUP_ID` is set), and leaderstats (Coins, Wins, Streak).
- `src/shared/Catalog.luau`: Water plus 7 drinks (150–800 coins). A drink only changes the liquid color.
- `src/client/ShopClient.client.luau`: SHOP button and panel. Hidden while seated.
- Match server now pays through PlayerData:
  - human wins add Wins and Streak, and a loss resets Streak;
  - leaving after round 1 began resets the leaver's Streak;
  - bot wins pay 10 coins, capped at 100 per UTC day;
  - each lane shows its player's drink color.

## Tested in Studio
- Profile loads in about 1 s with the temporary profile (DataStore 403 now fails fast instead of retrying for 15 s). Pass.
- Fixed: the profile loaded twice (PlayerAdded plus the startup loop), so the second load wiped the first.
- Buy Tangerine (150) and Strawberry Lemonade (800): 1000 → 50. A duplicate buy is blocked, and a fake item id is ignored. Pass.
- Equipped drink tints your cup and bottle at the table (pink, ff6f9c). The bot stays Water. Pass.
- Bot win gives +10 coins, and Wins/Streak are unchanged (practice doesn't count). Pass.

## Real saving (API access on)
- Play 1: real profile loaded (0 coins, not the test 1000). Won a bot match: +10. Pass.
- Stopped, then Play 2: coins=10 loaded at once. Save on leave and the lock release work. No errors. Pass.

## Not tested yet
- Human-match streaks, the +40 rage-quit payout, and the human prize roll. These need 2 players.
- Group gift (needs a group id).

# Day 3 (2026-12-07): abilities and purchases

## Built
- Perfect Pour (opponent + 1, both armed cancel and keep charges) and Juice Steal (25% of the opponent's post-round bottle; fails as "empty" or "full" and keeps the charge).
- Arm during Choosing before your own lock. Only charges that actually fire are spent.
- Practice (bot) matches give one free demo Juice Steal. Real charges are not used against the bot.
- Ability buttons above Pour/Lock. They show ×count, PRACTICE, ARMED ✓, or a R$ price once a product id is set. They hide when there's nothing to use or buy.
- PurchaseService: ProcessReceipt saves first (PlayerData.commit), then grants. Receipt ids are de-duplicated. It returns NotProcessedYet until the profile is saved for real.
- Both products sit behind `Config.PRODUCTS` (0 = no buy button).

## Tested in Studio
- Practice demo steal: arm, then the ARMED ack, then lock 40 vs bot 18. Steal 20 (25% of 82). Bottles 80/62. Demo consumed afterward. Pass.
- The button shows "JUICE STEAL · PRACTICE" at round start and hides after the demo is used. Pass.
- Fixed: client error at TableClient:451 when leaving mid-reveal (mySeat nil).
- Lune rules tests: 51 pass.

## Not tested yet
- Perfect Pour and Steal with real charges in a human match (needs 2 players).
- A real purchase (needs Developer Product ids in Config.PRODUCTS: Perfect Pour 39 R$, Juice Steal 49 R$).

# Day 3b (2026-12-07): "Juice Bar" restyle

Two research passes went into `docs/style-guide.md`: one on genre conventions from the web, one on the LihFolk vault (the Ink and Candy kit, HUD, juice and lighting notes).

## Built
- `Shared/Style` module: tokens and these pieces:
  - Slab buttons: gradient face, ink outline, gloss, a darker lip, press/hover scale, and `setRole`/`setDim`.
  - Outlined labels, dusk panels, a CTA pulse.
  - Big announcements in Luckiest Guy (win gold, lose red, perfect rainbow).
  - Screen flash, UI confetti and a small camera shake. All of these respect Reduced Motion.
- Match HUD:
  - The score pill has names and cup pips that fill in each player's drink colour.
  - Big gold score and timer.
  - Slab controls.
  - ROUND WIN / ROUND LOST / TIE / PERFECT POUR! announcements.
  - YOU WIN shows a flash, confetti, a shake and a gold cup glow. YOU LOSE... shows a red flash.
- World VFX: a juice splash burst at the cup on each reveal, and a gold Highlight on the round winner's cup.
- Shop:
  - Left rail with a coins pill (pops when coins go up) and a SHOP slab.
  - Dusk window with a tangerine header, raised cards and glossy cup previews.
  - Buttons show BUY (premium), NEED (dimmed), EQUIP (info) or EQUIPPED ✓ (done).
- World:
  - Bright cartoon lighting recipe: Atmosphere, Bloom 0.5/24/1.2, grade +0.15 saturation.
  - Saturated grass.
  - Neon lane strips tinted by each seat's drink.
  - Dusk table signs with gold neon trim.
  - "POUR OR LOSE!" entrance arch over the path.
  - Cup and bottle fills are now plastic, so bloom can't smear the levels.
- Fixed:
  - Seat 1 sits on the screen's right. The HUD names, pips, score order and sign now mirror the screen.
  - Studio's WorldBuilder had a drifted camera-anchor line. It now matches disk.

## Tested in Studio
- Real mouse: QUICK PLAY, then PLAY BOT, then hold-to-pour (30%), then the HUD. Pass.
- Scripted full bot match (5-4 win):
  - Every round showed the right announcement, then YOU WIN with a flash and 70 confetti pieces.
  - The results panel showed +10 COINS.
  - No errors. Pass.
- Shop opens with a pop. Cards and states render. QUICK PLAY overlapped the shop window, so the shop now has DisplayOrder 5.
- Sync: Style, TableClient, ShopClient and WorldBuilder byte counts and checksums match disk.

## Not tested yet
- Phone layout and Reduced Motion. Sounds are not added: no licensed audio ids.
- Untested: the PERFECT POUR! rainbow and the ARMED ✓ state on a real click (they need charges or a human match), the juice splash particles (never caught in a capture), and the toast/announcement positions at 0.5/0.38.
- Ability labels shortened to "PERFECT ×n" / "STEAL · FREE" so they stay readable on phones.
- Coins: at the start of this session the Studio profile read 0, but Day 2 had saved 10, and I don't know why. The save code is the same one live players use. After this session's 5-4 bot win, the next play loaded coins=10 with botDay=2026-12-07, so saving works now. Watch for this in the 2-player test.

## Day 4a: UI v2 (vibrant, reactive) + coins to cash

- `Style.luau` v2: flat vibrant role gradients, soft black drop shadow as a synced sibling. Hover: scale 1.06, tilt -2.5 deg, shadow slides to (5,10). Press: squish 0.92. Release: Back bounce. Emoji tiles, studded window headers, world blur behind windows, `Style.cash()`.
- `ShopClient` v2: left SHOP tile, bottom-left cash readout, pink SHOP window with drink cards (BUY / NEED / EQUIP / EQUIPPED).
- Coins are now cash in all player-facing text: leaderstat "Cash", "WIN $40–$300", "+$N", group gift "+$100". The profile field is still `coins` internally.
- Match HUD: white timer, "OPPONENT FOUND!" / "PRACTICE MATCH!" announce at Ready.
- Windows are fully opaque (QUICK PLAY showed through a translucent window).
- Verified in Studio by real mouse: hover tilt, shop open/blur/close, QUICK PLAY, PLAY BOT, PRACTICE MATCH!, pour, YOU LOSE..., results, rematch. Checksums disk = Studio for Style, ShopClient, TableClient, ShopService. Place saved.
- Not checked: phone layout, Reduced Motion, gamepad.
- Note for tests: tool mouse latency can land a hold outside the pour window, so 0% is not always a bug.
- Screens: docs/screens/ui2-*.jpg
