# HUD and polish ideas — 2026-12-07

This is a read-only review. Line numbers are from the current files. Items already listed in `docs/audit-2026-12-07.md` are not repeated here. That covers sound, the rematch timer, shop on phones, naming, the tutorial and the late reveal. The items the other session is working on are also left out.

Effort: S = under 30 min, M = about 1–2 h, L = half a day or more.

## 1. Bottom HUD (LOCK IN / POUR BACK / POUR)

Ranked by value over effort.

| # | Change | Where | Why | Effort |
|---|---|---|---|---|
| 1 | **Hide Roblox touch controls while seated.** Set `GuiService.TouchControlsEnabled = false` when you take the seat and back to `true` when you leave. | `TableClient.client.luau:978-980` (seat), `:1011-1020` (leave) | The mobile jump button sits bottom-right, where POUR is. The thumbstick zone sits bottom-left, under LOCK IN. *Guess (verify on a phone):* the jump button draws over POUR and can eat the touch. Jumping is already off (`setJump(false)`), so the controls do nothing useful at the table. | S |
| 2 | **Clear locked state.** On lock, set LOCK IN to role `done` with text "LOCKED ✓". Dim POUR and POUR BACK with `Style.setDim`. Reset all three when a new round starts. | `:1032-1034` (private `locked`), `:995-997` (new round reset) | Today only the LOCK IN text changes. It stays bright green, and POUR and POUR BACK still look live. A tap on them now does nothing, with no sign why. | S |
| 3 | **Input prompts follow the device.** `KEYS` is read once (`UserInputService.KeyboardEnabled`). Relabel on `UserInputService.LastInputTypeChanged`: gamepad "POUR · RT", "BACK · LT", "LOCK IN · X"; touch "HOLD TO POUR". Give the first-round hint a gamepad version too. | `:266-281`, `:1000` | A console player sees "HOLD TO POUR" and no button hints, even though RT, LT and X work (`:1148-1149`, `:1216`). A touch laptop gets the "LMB" labels. Audit item 16 says ship to Console only if the gamepad flow is complete. | S–M |
| 4 | **Gamepad reach for the other buttons.** Bind Perfect and Steal to gamepad buttons (for example `ButtonY` and `ButtonL1`, labelled on the slab). Set `GuiService.SelectedObject = rematchBtn` when Results opens, and `botBtn` when Waiting shows. | `:1190-1195`, `:836-842` | Nothing in `src` sets `SelectedObject` or `Selectable`. Without the virtual cursor, a gamepad player can't arm an ability, rematch, play the bot or leave. | M |
| 5 | **Held state beyond colour.** Add `Style.setHeld(b, on)`, which tweens the slab's own `UIScale` to about 0.95 and keeps it there while held. Call it from `startPour` / `startBack` / `releaseHold`. Add a small `HapticService` motor pulse while pouring on gamepad and phone, and one bump on lock. | `Style.luau:199-214`, `TableClient:1054-1080` | The press squish only plays when the finger or mouse is on the button itself. LMB-in-world, Space and RT only swap the gradient to `pourHot`, which is subtle at 80 px. Haptics make a hold feel physical on phone and pad. Nothing in `src` uses haptics. | S |
| 6 | **Show when POUR or BACK can't act.** If `s.bottle[idx] == 0`, dim POUR and label it "BOTTLE EMPTY". Dim POUR BACK while `draft < 1`. | `:989-1001` (round start), `:1306-1315` (per frame) | With an empty bottle, `startPour` sets the button to `pourHot`, and `:1277` releases it the same frame. The button flickers with no message. POUR BACK at 0 does nothing either. This happens during Last Call when an empty player holds an ability charge. | S |
| 7 | **Even text size across the row.** Each slab is `TextScaled` on its own, so "POUR BACK · RMB" in the 0.24-wide slab renders smaller than "LOCK IN" and "POUR · LMB". Use one row-wide max text size (`UITextSizeConstraint`). Or make two-line labels: a big verb ("POUR") and a small key line ("LMB · SPACE"). That also gives #3 a natural place to go. | `Style.luau:123-135`, `TableClient:267-281` | Three text sizes in one row looks unpolished and weakens hierarchy. The key hints currently make the verbs smaller. | M |
| 8 | **Cap width on wide screens.** Add a `UISizeConstraint` (for example MaxSize 1100×150) to `controls`. | `:256-262` | Width is 0.9 of the screen with no cap. On a 2560-px monitor POUR is about 830×80 px, a long thin bar, and LOCK IN sits at the far left edge. The lobby button and panels already have caps (`:53-56`, `:320`). | S |
| 9 | **Urgency on LOCK IN.** When the timer reaches 3 or less and you have not locked, start `Style.pulse(lockBtn)` and stop it on lock or round end. | Timer hook `:188-198` | The timer turns red, but nothing at thumb level reacts. The server auto-locks anyway, so this is about feel rather than rules: it gives a last-second "slam it" beat. | S |
| 10 | **Hover tilt on touch** *(guess)*. Skip the hover tween when `UserInputService.TouchEnabled and not MouseEnabled`. | `Style.luau:187-198` | On some phones a tap fires `MouseEnter` but no `MouseLeave`. That leaves a slab scaled to 1.06 and tilted −2.5°. Check on a device before changing. | S |

## 2. Small polish across the game

Ranked by value over effort. All items are verified in code unless marked as a guess.

| # | Change | Where | Why | Effort |
|---|---|---|---|---|
| 1 | **Fix the first hint's text.** It says "tap POUR BACK if you overdo it", but POUR BACK is a hold (it streams at 10/s while held). Use "Hold POUR · hold POUR BACK to undo · LOCK IN when happy". | `TableClient:1000` | New players tap once, see nothing happen, and decide it's broken. The hint never mentions LOCK IN at all. | S |
| 2 | **Say whose match point it is.** `mp` collects the names, but only "MATCH POINT" is shown. Show "MATCH POINT · YOU", "· Bob" or "· BOTH". | `:850-855`, `:868-870` | This is the tensest moment of the match, and the pill doesn't say who it is for. | S |
| 3 | **"YOU WIN · 5–3" on your own results.** The title shows your own name in capitals, the same way it shows a stranger's. | `:883` | Second person reads faster and feels better. Keep the name for the loser's view ("BOB WINS"). | S |
| 4 | **One LEAVE at a time.** The top-left `leaveBtn` stays visible during Waiting and Results, next to "LEAVE TABLE" and "LEAVE" in those panels. Hide it in those two phases. | `:250`, `:836-842` | Two red LEAVE buttons on screen look like a bug. Phones have little space. | S |
| 5 | **Pressed REMATCH state.** After a tap, the text becomes "WAITING…", but the button stays bright green and keeps firing. Set role `done` and dim it. Reset in Ready. | `:898-899`, `:1254-1256` | It is clear that your vote counted, and players stop spamming it. The server throttles the spam, but they still don't see that the tap registered. | S |
| 6 | **Opponent-locked beat.** Today it's only a phrase added to the status pill. Also pop the opponent's name or pip side, or flash their `LaneStrip` once. | `:866`, lane strip `:923-925` | "They locked, I'm still pouring" is the core mind-game. Right now it's easy to miss among the round and match point text. | S |
| 7 | **Explain abilities once.** The first time an ability button shows, toast one line on what it does ("PERFECT: beat their cup by 1" / "STEAL: take their whole cup"). When you tap after locking (`count > 0` and `locked`), toast "Locked · abilities set for this round". | `:1159`, `:1182` | The buttons say "PERFECT ×2" or "STEAL CUP" with no explanation, and a tap after lock silently does nothing. This helps both clarity and conversion. | S |
| 8 | **Sell the bot.** Change "PLAY BOT" to "PLAY BOT · +$10 a win" (from `Config.BOT_WIN_COINS`). | `:325` | Most launch players will be alone (design-review #6). Showing the reward helps players choose the bot over waiting. | S |
| 9 | **QUICK PLAY pending state.** On tap, set it to "FINDING…" and dim it. Restore it on the `busy` toast or when the HUD shows. | `:1224-1226`, `:1038-1039` | On slow servers the tap gives no feedback, so players tap again. The server throttles at 0.2 s, but the player still sees nothing. | S |
| 10 | **Move the toast off the cup during Choosing** *(guess on overlap)*. The toast sits at 0.56 of screen height, centred. The 4-s first-round hint plays right over the first-person pour view. Move it to just above `controls` while in Choosing. | `:62`, `:82-96` | Players need to see the cup on their very first pour. | S |
| 11 | **Shop toast matches the match toast.** The shop toast is bare outlined text at 0.12 height, with no pill and no pop. Reuse the dark pill and the pop from `TableClient:60-96`, or move both into `Style.toast`. | `ShopClient:195-207` | "Not enough cash" and "Equipped" read weakly over bright sky. It's also inconsistent with the rest of the game. | S |
| 12 | **Reduced motion is read once per slab.** `local reduced = Style.reduced()` is captured when the slab is built. Read it inside `to()` instead. | `Style.luau:173` | A player who turns on Reduced Motion mid-session still gets slab tilt and shadow tweens. | S |

## Top picks
1. Hide touch controls while seated (HUD #1). Biggest mobile risk, one line each way.
2. Locked and disabled states for the three buttons (HUD #2, #6).
3. Device-aware prompts plus gamepad reach (HUD #3, #4). Needed before turning on Console.
4. Fix the first hint's text, and add whose MATCH POINT and YOU WIN (Polish #1–3). Copy-only, 5 minutes each.
5. Held squish and haptics while pouring (HUD #5): the cheapest "feel" upgrade.
