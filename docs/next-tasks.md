# START HERE (account switch handoff, 2026-12-08)

Most urgent first. Work top to bottom; the details for each item are in the sections below.

0. **Paused mid-chairs (2026-12-08).** All Claude sessions were stopped. The six chairs were re-modelled from the concept sheets (`assets/models/chair_*.fbx`, previews in `assets/models/previews/`, builder `assets/models/_build/build_models.py`) and a `chair_showroom.fbx` exists. NOT verified: whether the new chairs are imported into Studio `ReplicatedStorage.PoLModels` and live in the lobby, and whether the pedestal flicker is fixed. Check Studio first (open the place, look at the chair display), then review the previews with the owner before more modelling. Studio had no unsaved changes at pause (last save v63+).
1. **Chairs.** Owner pastes the prompts from `docs/chair-art-prompts.md` into ChatGPT (rarity + VFX + blueprints are in that file) and brings the images back. Then model in Blender, import to Studio, fix the glitching pedestals, delete the "CHAIR SKINS" board.
2. **Left rail buttons:** SHOP (exists), SKINS, CODES, TROLL, all in the Juice Bar style.
3. **Leaderboard header overlap** and the **HOW TO PLAY board** (crop, topper).
4. **Square fence + bigger map** spread across the whole square island (match the concept art). DONE 2026-12-08 (square fence on the edge, invisible walls, lobby spread; see docs/improvement-plan-2026-12-08.md).
5. **Cups, bottles, tables** look ugly: research and redo.
6. **TROLL feature** (19 Robux, off until product IDs exist; single flash; BOO! jumpscare ON since 2026-12-08 (owner), softer with Reduced flashes/motion).
7. **Core loop** (first-person pour): owner OK on `docs/core-loop-plan.md` v3 and the "POUR BACK" name first.

How to work: `src/` on disk is the source of truth; the Studio place (Team Create) is not in the repo. Push scripts to Studio with `execute_luau` find/replace patches and verify by byte length plus a byte sum mod 1000003 (newlines as 
). Edit mode is unavailable during a playtest. Several Claude sessions may be open: check `list_sessions` and ask the one that owns Studio before editing. Repo: https://github.com/eldengyat-jpg/Fill-the-cup.git (branch `main`).

---

# Next tasks (owner list, 2026-12-08). Read this first in a new Claude account.

Status: UI v2, new main island, kit models, chair display are live in the Studio place (Team Create, last save v61). Nothing is published. Owner said today's remaining focus is the CHAIR MODELS; everything below is the backlog.

## Do first: chairs
- Chair prompts per chair are in `docs/chair-art-prompts.md` (C1 Default, C2 Throne, C3 Gamer, C4 Candy, C5 Lava, C6 Cloud). Owner pastes them into ChatGPT, brings images back, then model in Blender (kit rules in `assets/models/README.md`) and import to Studio.
- Chair display platforms/pedestals glitch (flicker / z-fighting). Fix.
- Remove the "CHAIR SKINS" backdrop board/button above the display: the owner doesn't know why it exists. Delete it.

## UI / HUD
- Left rail buttons: SHOP, SKINS (chair skins), CODES, TROLL. Same Juice Bar style as the shop (`src/shared/Style.luau`).
- Shop/menu panel background: transparent studded texture look.
- Leaderboard board (`src/server/LeaderboardService.server.luau` + board in WorldBuilder): the "TOP PLAYERS" / "MOST WINS" / "BEST STREAK" headers overlap. Keep the working layout, stop the overlap.
- "HOW TO PLAY" board: looks low quality, image not cropped, star on top looks bad. Redo crop and topper.

## Map
- DONE 2026-12-08. Was: the fence is a circle on a square island. Make the fence square and spread the whole lobby (tables, props) across the full square, like the concept art (`assets/ui/sheets/world/`). Make the island/lobby a bit bigger. Review the whole map layout after.

## Cups, bottles, tables
- Cup and bottle (and the little pictures) still look ugly. Research how top games make them look better, then redo (glass/bottle models are `assets/models/glass.fbx`, `bottle.fbx`).

## TROLL feature (new)
- BUILT 2026-12-08 (not in Studio yet), OFF until `Config.PRODUCTS.troll` gets a real id. Window: `src/client/TrollClient.client.luau`; server: `src/server/Troll.luau` + `troll` op in ShopService (Block switch removed 2026-12-08, owner); receipts in PurchaseService.
- A cute TROLL button opens a menu: pick a player, pick a troll, pay 19 Robux, it fires on that player.
- Simple trolls: (1) screen flash/blind (single short white flash, NO strobing or rapid flashing), (2) make their character ugly for a few seconds, (3) a mild scare only if the owner re-enables it.
- Constraints: the jumpscare stays DISABLED unless the owner turns it on. Purchases must go through a Developer Product and ProcessReceipt on the server (`src/server/PurchaseService.server.luau`); product IDs are not set yet, so keep it switched off until the owner enters real IDs. Server validates target and cooldown. Must follow Roblox rules (no harassment, photosensitivity safe, target can opt out).

## Core loop (plan in `docs/core-loop-plan.md`, owner OK still pending on v3 + "POUR BACK" name)
- First-person pour, left-click pour, right-click pour back (take juice back out), drum roll, third-person reveal with percentages.

## Standing rules
No public publishing. Products off until real IDs. Jumpscare off. Genre conventions only, never copy a specific game.
