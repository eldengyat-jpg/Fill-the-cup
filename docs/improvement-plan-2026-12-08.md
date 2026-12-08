# Improvement plan, 2026-12-08 (after the second blind review)

Findings: docs/reviews-2026-12-08.md. Sources: 9 blind Sonnet reviews (wave 1: bugs, data, client; wave 2: quality score, FTUE, UI, security, data/monetization, performance, regression, map).
Owner rules still apply: no public publish, product ids stay 0, jumpscare off, genre conventions only.

Status key: [x] done on branch `claude/game-audit-polish-05b970`, [ ] to do, [owner] needs an owner decision first.

## Batch A: correctness (small, safe)
- [x] Phone UI: top HUD drops below LEAVE on narrow screens, cash readout top-left on phones, LEAVE 96x46 and ability buttons 48 tall.
- [x] runReveal: fade the drum and clear the announce when a reveal is cancelled (regression #1).
- [x] Bot op: per-table spawn token so only the latest BOT press may start or clean up (regression #2).
- [x] PurchaseService: pcall the commit, always clear `pending`; PlayerData.commit pcalls `fn` so `committing` never sticks (regression #3).
- [x] PlayerData: leave save waits at most 8 s for commits (fits BindToClose) (regression #4, data #10).
- [x] PlayerData: session token in `_lock`; a bare job match is not ours, a missing lock on a non-release save means lost (data #4, #5).
- [x] PlayerData: autosave skips a player while a commit is in flight (data #6).
- [x] Leaderboard name lookup: cache failures for 5 min (regression #6).
- [x] TableClient: nil-guard CurrentCamera at load; cancel the camera tween when the table camera is released (regression #7).
- [x] Meta.postScores: UpdateAsync with math.max instead of SetAsync (data #13).
- [x] PurchaseService: startup assert that product ids are distinct; warn once per unknown id (data #8).

- [x] Autosave every 40 s (a third of the 120 s lock) and staggered up to 8 s per player (lihfolk datastore-safety check).
- [x] A profile written by a newer release (`v` > SCHEMA) is never loaded or overwritten (temporary profile instead).
- [ ] Not done on purpose: dirty-flag autosave. Autosave also renews the 120 s lock, so it must write every 40 s.

## Batch B: security and economy
- [x] Rate-limit bucket (~30/s) for draft/arm; `arm` echo only on change (security #5).
- [x] `invited`: max 3 holds per waiting stint, no refresh in the first 50 s of a hold (security #3). Still resets the solo timeout, so the hold cap is the bound.
- [x] LaunchData join: only seat the joiner when the inviter fired `invited` recently and they are friends (security #4).
- [x] Anti-collusion: after 3 human matches against the same opponent in an hour (per server), no prize, wins, streak or leaderboard credit; results say why (security #1).
- [x] Buy buttons only when the feature is on, the profile is durable and it is not practice (server sends buyPerfect/buySteal); Streak Saver offer needs a saveable profile (data #2, #3).
- [x] Streak Saver receipt with nothing to restore grants one Perfect charge instead (data #1).
- [ ] Streak Saver: server decides when the prompt is allowed (do before products go live).
- [owner] Rage quit: pay the leader the full prize instead of 40 coins? Owner chose 40 on 2026-12-07 (security #2). Not changed.

## Batch M: map (map review)
- [x] Invisible walls moved just inside the fence (sides 90.2, corners on x+z=174), since the fence no longer collides. Walk tests stop at 89.1.
- [x] Corner gaps you could walk into and fall: invisible EdgeFloor at grass height + diagonal corner barriers. Tested in Studio: standing at (90, 84.5) holds.
- [x] South flanks filled (hedge run, palm, rock clusters each side); rock moved off the lantern at (-87,-64); east stage planter; haze 0.9 to 0.6.
- [ ] Not taken: moving tables back in to x +-27/+-57 (owner asked to spread the lobby). Spawn yaw and statue position left as is.

## Batch C: performance (mobile)
- [x] StreakTags loop at ~20 Hz, skip tags beyond 90 studs, write `Enabled` only on change.
- [x] ViewModel readouts: stop easing once settled.
- [x] Choosing loop: setFill and texts only when the whole number changes; timer/ring at 10 Hz.
- [x] Reveal VFX (steal, perfect, splash, glow) skipped for far tables that are not yours.
- [x] Table billboards: cup amount off while empty, MaxDistance 55, AlwaysOnTop only on cup/bottle numbers. (TextScaled kept.)
- [x] Fence and palms are decoration (no collision); EdgeBarrier blocks the edge. Rocks keep collision.
- [x] How-to board PixelsPerStud 50; sea Reflectance 0.
- [x] Fence template RenderFidelity Performance; fence, palm and hedge templates CollisionFidelity Box (Studio-only, in PoLModels).
- [ ] Fence: low-poly segment (~200 tris instead of 1008). Needs a Blender pass.
- [x] PointLights checked: 7 in the world, none in LanternPost. No change needed.

## Batch D: UI polish
- [x] Gamepad: gold selection ring, shop opens focused on the first item, View/Select button = LEAVE (two-press confirm).
- [ ] Shop close button and POUR BACK at least 44 px on phones.
- [ ] PrizeRoll and HUD minimum text sizes on phones.
- [ ] Style.FONT: GothamBlack to BuilderSans (check every label still fits).

## Batch E: first-time player and retention (FTUE review)
- [x] First-time player alone for 15 s (Config.FIRST_BOT_AFTER): the practice bot starts by itself (once per waiting stint; logs AutoBot).
- [ ] Coaching through match 2.
- [x] Daily first-win bonus: +$50 (Config.DAILY_WIN_BONUS) on the first win each UTC day, bot or human, not for capped pair matches; results line shows it.
- [x] Next-goal bar under the lobby cash: progress to the cheapest drink you don't own, gold + TAP TO BUY when affordable, tap opens the shop. (Chairs are not sold, so drinks are the goal.)
- [x] Events: QuickPlayPressed, ShopBuy, DayPlayed, ReturnNextDay, DailyFirstWin, AutoBot, PairCapped (BotPicked already existed).
- [ ] Still no ShopOpened / GuideDone events (need a client-to-server ping).
- [x] Shorter reveal from round 3 on: drum roll 1.2 s to 0.3 s (Config.QUICK_REVEAL_FROM / QUICK_SUSPENSE); the match-deciding reveal keeps the full beat. Measured: 3.4 s rounds 1-2, 2.5 s after.
- [owner] Day streak, cheap first purchase, REVENGE/SHARE loop: scope calls for the owner.

## Before products go live (not now)
Real ids in Config.PRODUCTS, prices from GetProductInfoAsync, purchase log store, two-server lock test in a private place, store backup. Full checklist: docs/reviews-2026-12-08.md (Data and monetization).

## Studio state
Everything marked [x] is pushed to the Team Create place (find/replace patches checked by length and checksum), the world was rebuilt, playtested (bot match runs, no script errors, corner gap holds, session lock written and released) and saved as v78.
