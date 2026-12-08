# Pour or Lose! — design teardown (2026-12-07)

Source plan: `docs/plan.md`. The worked example (Alex vs Sam, Sam wins 5–2) checks out round by round and becomes the rules-module test.

## Changes we make unless the owner objects

1. **Client reports its own pour amount.** The plan has the server time PourStart/PourStop edges. Any amount from 0 to the bottle balance is a legal choice, so letting the client report its final whole number cheats nothing. Server timing also makes phone ping jitter land several units off what the player saw, which breaks the "lost by ONE juice" moment. New flow: the client sends private draft updates and a final amount at lock. The server clamps it to the bottle and checks match, round, phase and deadline (with a small grace window). If the deadline hits, the server uses the last draft it received. Hold-to-pour stays as the client feel.
2. **Last Call rule for a one-sided empty bottle.** In real play one bottle usually empties first. The empty player would then sit out while the other pours 1 per round, which is dead time. When one bottle is empty, the empty player auto-locks 0 right away, unless they hold an ability charge they can arm. The other player gets a short timer (3 s). If the player with juice still has at least as many units as the round wins they need, the match is decided: skip straight to results.
3. **One fixed table camera, no first-person overlay.** The server never sends the opponent's draft, so their cup stays empty until the reveal and nothing leaks. One shared camera framing both cups is less work and is the exact thumbnail/TikTok shot. Keep the divider as set dressing.
4. **Hard round cap.** Ties and refills could loop forever. After 25 rounds, end as a no-contest with no payout. Keep the 3× 0–0 rule.

## Owner decisions

5. **Perfect Pour limit.** Uncapped, five charges beat any free player 5–0. That will hurt rematch rates with strangers, the plan's own key metric. Recommendation: 1 Perfect Pour per player per match. The Juice Steal limit stays as in the plan unless the owner says otherwise.
6. **Bot wins pay coins.** Most launch players will be alone on quiet servers. Recommendation: 10 coins per bot win, capped at 100 a day.
7. **Rage-quit payout.** Strangers who are losing will leave. Recommendation: the player left at the table gets the base 40 coins if they were leading and at least one round was played. Risk: alt-account farming, kept small by the 40-coin base.
8. **Scope for speed.** Recommendation:
   - Ship: core match, bot, coins, 3 sodas, Chair Pop, Perfect Pour, Juice Steal, group gift.
   - Build later: daily wheel (only if Day 3 has room), Runaway Pour, Jumpscare, Afterparty Set, extra chairs and finishers.

## Owner answers (2026-12-07)

- Perfect Pour: **no limit**, as in the plan.
- Bot wins: **10 coins each, 100 a day cap**.
- Rage quit: **40 coins** to the player who stays, if they were leading and at least 1 round was played.
- Scope: **lean launch**. Daily wheel only if Day 3 has room.
- Changes 1–4 above: accepted (not objected to).
