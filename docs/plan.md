# Pour or Lose! [1v1]
## One-to-three-day Roblox launch plan and single-Claude handoff

**Recommended Roblox name** · Pour or Lose! [1v1]  
**Thumbnail text** · POUR OR LOSE!  
**Tagline** · Win the round. Save your juice.  
**Format** · A quick, mobile-first 1v1 party game for friends and strangers  
**Project scope** · A complete standalone Roblox release alongside Protect the President  
**Player pitch** · One bottle each. Pour more to win a round. Make it last.

The moment to design around is winning a round and realizing you fell for the other player's bluff. Their glass barely fills, yours towers over it, and then the bottle meters show what it cost you. A spectator should understand who won the round and who is in better shape for the rest of the match.

## 1. The complete player loop

**Release target.** Aim for a playable public candidate in three days with one Claude session. Day 1 proves the real 1v1 and bot practice. Day 2 adds the small lobby and saved progression. Day 3 integrates and tests the free wheel and steal mode, then enables each shop offer only after its own tests pass. Release the tested set if the build and audience checks pass. Keep unfinished paid cosmetics and later polish out of the first release if they threaten the three-day target.

| Step | Player experience | Starting target |
|---|---|---|
| Spawn | Arrive on a sunny floating island facing the tables. An occupied table with a free seat gets the clearest sign. | The nearest table is a few seconds away |
| Sit | Press **Quick Play** to be seated at a physical table, or select a chair manually. If you sit alone, choose **Wait for Player** or **Play Bot** right there. A waiting human table reads **1/2 · Join**. | One action per player |
| Get ready | The camera settles on the table. Both bottles fill. Show **Win 40–300 coins** without revealing a prize. | About 1 second |
| Choose | Secretly choose how much to pour. Lock in to commit. The reveal starts as soon as both players lock. | Up to 7 seconds |
| Reveal | Both glass representations in the first-person reveal overlay fill together. Show the exact amounts, award the point, and show how much juice each player has left. | About 2 seconds |
| Finish | Show the final score, reveal the winner’s committed coin prize and play a short table-local finisher. Offer **Rematch** and **Leave** immediately. | At least 10 seconds after results appear |

Aim for most first-to-five matches to finish in about 60–90 seconds after the second player sits. Measure it on real phones and shorten animation dead time first. Use one spawn and one shared lobby. Players can watch an active table from outside its chairs.

## 2. Exact launch rules

- Each player starts with **100 juice**. Use whole units. **The first player to win five rounds wins the match.** There is no five-round cap. A tied pour gives neither player a round win. The score always reads **ROUND WINS · X–Y**. Display **MATCH POINT** by either player at four, including both sides at 4–4.
- The round starts with an empty glass. Hold **Pour** on touch, hold left mouse on the Pour button, or hold Space on desktop. The stream stays on and the fill climbs while held. Release immediately to stop and hold again to continue. Start with a shared tuning of **20 whole units per second**. Clamp to the remaining bottle balance and stop the stream if the player releases, loses input focus, locks or runs out of juice. Use 100 glass capacity, so 51 units displays as **51% FULL**. Each player sees a live **0–100%** tick-mark scale on the glass, the exact percentage beside it, and a separate **BOTTLE LEFT** gauge. Preview the projected bottle balance privately, and debit once at round settlement. **Lock In** commits the accumulated pour. Keep the seven-second countdown and use the auto-lock rule below. No subtracting a released pour. The divider conceals the opponent’s draft visually. The server keeps the real draft private.
- Players can see both locked-in indicators and both public bottle balances as of the previous reveal. During selection, only a player can see their own draft amount. Keep visible bottle tilts and streams for the reveal, so spectators and opponents cannot infer a pending pour.
- Higher amount earns one point. A tied pour earns zero points for both players. Both players spend the amount poured, including on ties. Remaining juice carries to the next round and has no value after the match.
- At the deadline, auto-lock the server’s accumulated pour, including any hold clipped at the deadline. An untouched draft auto-locks 0. A player who deliberately locks 0 made a valid choice. Display **Auto-locked** privately. Only an explicit accepted Lock In can arm a gameplay ability. With an empty bottle, auto-lock 0 unless the player owns and can arm an ability. In that case, allow an explicit lock before the timer auto-locks without an ability.
- Stop immediately when either player reaches five round wins. If both bottles are empty after settling a nonterminal round and any eligible steal, refill both to 100 and clear the cups for the next round. Run one short **Both bottles refilled** beat and keep the score. If only one bottle is empty, that player auto-locks 0 with no refill and their opponent may conserve the remaining juice. This makes overspending matter. Keep the two-round mutual-idle no-contest rule, and also end without payout after three consecutive 0–0 pours to prevent a deadlock. A positive pour resets that counter. A tie never adds a win.
- A departure before round one cancels without coins or streak changes. A departure in live play before terminal commit ends as **Opponent left**, awards no prize, and resets only the departing player’s human-match streak. A departure after committed win or draw can skip effects but never retroactively cancels the result. Log abandons by round and score; reconsider a capped consolation only if denial repeats in playtests.
- Both players must accept **Rematch** within the 10-second results window. A rematch creates a new match with full bottles and a clean score. If one leaves or the prompt expires, release the seats and return both players to normal lobby controls.

### Prize and shop

| Prize | Starting weight |
|---|---:|
| 40 coins | 80% |
| 100 coins | 17% |
| 300 coins | 3% |

After committing a winner, roll once on the server from the table above. Persist the winner’s total in the same idempotent payout as the win, then animate the result. Tell players the guaranteed 40 and possible bonus at the start without exposing an exact payout. Never reroll a committed reward. In-game coins come from completed wins and buy specific cosmetics. Sitting and rematching cost nothing. Keep this a free prize roll. Players never wager Robux, coins or items. Coins are earned, nontransferable, and spendable on known cosmetics. Cosmetic rewards and purchases live in the shop or results screen. See section 5 for the first offers and paid advantage test.

## 3. Example match from spawn to payout

Alex sits at Table 2. The sign flips to **1/2 · Join**. Sam walks over and taps the other chair. The view eases down to the tabletop. The sign shows **Win 40–300 coins**. Both bottles show **100**.

| Round | Alex pours | Sam pours | Round winner | Score Alex–Sam | Juice left Alex–Sam |
|---|---:|---:|---|---|---|
| 1 | 38 | 4 | Alex | 1–0 | 62–96 |
| 2 | 8 | 16 | Sam | 1–1 | 54–80 |
| 3 | 25 | 24 | Alex | 2–1 | 29–56 |
| 4 | 10 | 20 | Sam | 2–2 | 19–36 |
| 5 | 19 | 36 | Sam | 2–3 | 0–0 |
| Refill | — | — | — | 2–3 | 100–100 |
| 6 | 30 | 31 | Sam | 2–4 | 70–69 |
| 7 | 10 | 20 | Sam | 2–5 | 60–49 |

In round one, a drumroll leads into both cups filling. After a short hold, **38%** and **4%** pop in together. Alex’s cup gets the point and the bottle gauges drop to **62** and **96**, making the cost obvious. Round three feels different because Alex wins by a single unit. In round five, Sam takes the lead **3–2**. Both bottles are empty, so they refill without resetting the score. Sam wins rounds six and seven to reach five. The result reads **SAM WINS · 5–2** and then reveals and awards Sam **100 coins**. The free Chair Pop lifts Alex’s chair for a brief visual gag. Alex can tap **Rematch** as the effect plays. Both accept, and the next match begins.

## 4. Visual design and reveal timing

**Direction.** Chunky sunny Roblox party game. Use a floating lime-grass island, warm honey-oak planked tabletop with a matte-white divider, colorful juice, and big readable cups. Carry the personality through the bottle and chair silhouettes. Keep the sky and terrain visually quiet so the table action dominates.

| Element | Direct build notes |
|---|---|
| Island layout | Start with an island roughly 84 × 64 studs. Spawn on a short central path facing four tables arranged in two loose rows. Keep an open center aisle and a spectator gap behind the chairs. Put the shop button near spawn. Add a clear edge treatment and a fall reset back to spawn. |
| Table kit | One reusable model. Start around 10 × 5 studs. Place both chairs side by side along the same long edge, facing the same direction. Split the tabletop with an opaque matte-white center panel running front to back between the two lanes, about 2.7 studs above the table and extending just behind seated faces. Give each lane one cup, one bottle, a seat prompt and a camera anchor. Mount the prize sign above the front center. Keep the four placements functionally identical. Use a separate overhead seat indicator that disappears when both seats are full. |
| Palette | Sky blue #79CFFF, grass #A6DF68, cream #FFF3D6, dark ink #192846, prize gold #FFC747. Use orange and berry-purple player accents. Both players start with Water and can equip earned sodas. Mark each side with a name and label as well as color. |
| Camera | **Third person** while walking, shopping, or spectating. Switch to a stable seated **first-person** camera when a chair claim is confirmed. Aim slightly down at the bottle, glass and divider. Keep the real player camera first-person through selection, reveal and results. At reveal, show both large cup fills in a side-by-side overlay with names and exact percentages, using server-settled amounts only. Spectators can use the front/table reveal angle. On exit, disconnect or respawn, clear the overlay and restore the free third-person camera. Use a quick fade with no swing or forced camera shake. |
| Phone UI | Landscape is the visual target. Keep the round and score at top center, both bottle balances directly below, and the glasses unobstructed in the middle. Put **Hold to Pour** and **Lock In** inside the bottom safe area. Use comfortably sized touch targets. Test the smallest supported viewport and account for Roblox interface insets. |
| Round reveal | Quick bottle tilt, two short streams, then two visible rising fills. Reveal amount labels when the liquid settles. Give the larger cup a point flash and update the remaining juice on both sides. Use a distinct, softer sound on a tie. |
| Prize and win | Use a short click track and a single stop sound for the winner prize roll. Save the bigger sound and a small burst of particles for the match result. Use a steady camera through the number read. Keep the sound short enough to play repeatedly without fatigue. |

**First-time copy.** Display one short line when the first round begins. **Pour more to win the round. Save juice for the next one.** During play, the HUD should answer what round it is, how much each player has left, and whether their choice is locked.

**Minimum original asset list.** One island, one table kit with two scene anchors per side for the bottle and cup, one squat clear soda-bottle shape with rounded shoulders, a ribbed cap and two label colors, one clear cup with a fill mesh, one base chair, one score/prize sign, one juice stream, one splash, and one win effect. Add cosmetic variants off those assets once the match feels good.

### The reveal, beat by beat

Show **38% FULL** and **4% FULL** over their glasses at reveal. Show **BOTTLE LEFT · 62/100** separately. Each glass has the same permanent scale at 0, 25, 50, 75 and 100%. Its number goes up only during its pour animation. The reveal replays both settled pours without spending juice a second time. The server still scores whole units. In a eligible human round, show later liquid movement as a separate effect so the original numbers and point remain legible.

| Time from reveal start | What the player sees and hears |
|---|---|
| 0.00–0.45s | Hide the input controls, frame both cups, and play a short rising drumroll. |
| 0.45–1.05s | Both streams and fill levels animate simultaneously. Keep the amounts hidden. True zero stays empty and a tiny nonzero pour can get one glint. |
| 1.05–1.30s | Hold on the finished cups. Let people guess by eye. |
| 1.30s | Both exact amounts pop in at the same time. Use large white digits with a dark outline directly above each cup. |
| 1.48s | Add a checkmark and outline to the winning cup, click the round point into the score, and show a neutral **TIE** when equal. |
| 1.65–2.10s | Animate both bottle balances down and clear the cups for the next round. A match-ending reveal can hold briefly while the result actions appear. |

Resolve the round once on the server, then send clients a shared reveal timestamp and resolved amounts. Animate the two overlay cups locally in first person and the physical cups for spectators. A late client catches up to the current beat and a player leaving gets their camera back. A muted view still reads through the fill, digits, checkmark, and scoreboard. For reduced motion use static framing, simple fades and no shake. Keep sparkle bursts and win effects clear of the amounts.

## 5. Progression, shop and monetization

**Player loop.** Everyone starts with Water, a plain chair and table, and a free chair-pop win effect. Win matches to earn coins. Equip a soda, chair and win effect that your opponent can see. Keep the first soda attainable from a few ordinary wins. A group gift or daily spin can speed it up, and both are optional.

### Earned cosmetics

| Category | Default | First direct coin unlocks |
|---|---|---|
| Drinks | Water, free | Seven flavors in the catalog below |
| Chairs | Corner Diner, free | See the chair catalog below |
| Finishers | Chair Pop, free | Four higher rarities in the finisher catalog below |

Drinks change the liquid tint, subtle bubbles, bottle skin and stream color. All drinks still hold 100 and use the same pour timing, cup geometry and scoring. Keep player names, assigned color accents on the cup bases, and fixed-view numeric labels so two Water users or matching sodas are still distinguishable. Water needs a visible pale-blue rim reflection and a readable fill surface. Keep the effect subtle through the drumroll, exact numbers and point reveal. Use the same warm wooden table with a matte-white divider at every seat, with fixed geometry, collision, seat positions and camera anchors. Players can equip their own chair and drink. An owned bottle skin can override the bottle’s exterior while using the equipped drink’s liquid appearance. Preview, buy and equip in the same shop panel. List what players get before charging coins.

### Chair catalog

All chairs are cosmetic. Reuse the same seated eye anchor, collision footprint, pose and interact distance even if a mesh looks taller. At launch, build the first three variants. The rest are planned catalog content. Previews should make the backrest, seat and pedestal silhouette obvious. Reuse existing seats and identical camera anchors so looks never change reach or peek angles.

| Chair | Unlock | Visual |
|---|---|---|
| Corner Diner | Free | Warm wooden diner chair with a cream cushion and chunky spindle back |
| Club Bottlecap | Group Gift | Giant navy cap back, with a white ring and gold pull tab motif |
| Fizz Crate | 200 coins | Colorful old soda crate with a padded bottle-label backrest |
| Gumball Seat | 400 coins | Rounded seat pedestal with big candy spheres sealed under its base |
| Ice Pop Racer | 650 coins | Two-tone frozen pop silhouette with a wooden-stick base and clear icy edge |
| Crown Cap Throne | 1,000 coins | Giant gold crimped bottle-cap back and deep cherry upholstery |
| Chrome Float | 79 Robux Afterparty Set | Chrome diner frame, berry seat, and a soft cyan light strip |

### Drink and finisher catalog

Everyone starts with Water. The seven coin unlocks share the same capacity and pour rate. Keep subtle trails and bubbles behind the fill scale.

| Flavor | Coin price | Look |
|---|---:|---|
| Tangerine Pop | 150 | Orange with sparkling citrus bubbles |
| Grape Fizz | 275 | Purple with pale violet bubbles |
| Blue Raspberry | 350 | Electric blue with an icy bubble trail |
| Cherry Cola | 450 | Dark cherry red with a cream foam edge |
| Sour Apple | 550 | Lime green with a sharp fizz trail |
| Peach Cream | 650 | Peach with a faint pale swirl |
| Strawberry Lemonade | 800 | Rosy pink with lemon-yellow bubble highlights |

Rarity describes production value and scope. Preview every effect before buying. Reuse a results effect runner and simulated props. Keep **Rematch** and **Leave** active throughout, support reduced FX, and cancel visuals cleanly when the player leaves or a new match begins.

| Rarity | Finisher | Unlock | Screen action |
|---|---|---|---|
| Common | Chair Pop | Free | Chair springs and lands with a squeak. One prop and a short sound, under 1 second. |
| Uncommon | Foam Face | 300 coins | Their cup spits a foam mustache onto their avatar. They blink, then it slips off. About 1 second. |
| Rare | Deep Freeze | 750 coins | Frost races up their side, freezes the avatar mid-gasp and breaks into chunky ice blocks. About 1.8 seconds. |
| Epic | The Vending Machine | 79 Robux Afterparty Set | Table lighting dims. A vending machine pulls in a visual stand-in and dispenses them inside a giant soda bottle. About 2.3 seconds. |
| Legendary | The Refill | 1,500 coins | A giant clear cup drops over the loser and their chair with a hollow thump. Soda in the winner's equipped flavor rises, a big bubble pops, and the effect clears. About 2.5 seconds with the regular results camera. |

Build Chair Pop, Deep Freeze and The Refill first to establish three different scales. The Refill needs one oversized cup, an animated fill mesh, bubbles and three sound cues. Gate each unfinished item individually. Keep the Vending Machine pass hidden until its listed contents can be delivered.

### Shop and in-match actions

| Offer | Robux | What it delivers |
|---|---:|---|
| **Perfect Pour** | **39** | One saved ability charge. Win the armed round by scoring exactly one percentage point more than the opponent’s ordinary pour, even when the buyer’s bottle cannot supply that amount. |
| **Juice Steal** | **49** | One saved ability charge. After a round that does not end the match, transfer 25% of the opponent’s remaining bottle into yours, subject to the capacity rule below. |
| **Runaway Pour** | **19** test price | One saved visual prank. Make it look like the opponent’s bottle drains after they release Pour. Reveal the prank after about two seconds and show their real state. |
| **Jumpscare** | TBD | Separate cosmetic prank. Keep the asset, sound and price unassigned and the purchase disabled until we choose and review an original or licensed effect. |
| **Afterparty Set** | **79** | One permanent pass with the Neon Fizz skin, Chrome Float chair and The Vending Machine Epic finisher. Preview the exact items. |

Put two ability buttons on the in-match HUD. Show owned counts, effect summaries and the user's live unit price when applicable. Ready an owned charge with a tap before explicitly locking in. If someone chooses to buy during a match, open checkout only on their tap, never pause the round clock, and put verified charges in inventory. A receipt arriving after lock remains available for a later round or match. Do not auto-arm or auto-spend purchases. There is no per-match cap on gameplay abilities. A player can use owned charges in consecutive rounds and arm both Perfect Pour and Juice Steal on the same lock. Each distinct ability can resolve once per player per round. Repeated taps cannot stack identical effects within a scored round. Reset armed choices at the next round. Resolve each effect independently and spend only charges that actually activate. Runaway Pour and Jumpscare share a separate one-prank-per-player limit. Every human match supports these actions without opt-in. The bot demo uses a temporary steal and never spends owned charges or offers checkout.

### Perfect Pour · settlement order

1. Both players’ ordinary pours are committed privately first. An explicit lock can arm Perfect Pour even when the player has zero juice. If a player has zero and owns an available charge, let them choose and lock or let the timer auto-lock 0 without arming. Players with no eligible charge can auto-lock an empty bottle immediately.
2. If exactly one player armed an eligible Perfect Pour, use the opponent’s committed ordinary amount plus **one percentage point** as their official pour. Apply the result even if the player’s normal committed pour would have won. Subtract up to that official amount from the buyer’s bottle, capped by what the bottle actually has. Any shortfall comes from the ability and does not add reusable juice to the buyer’s bottle. Example: opponent locks 42 and buyer has 8 left. Buyer scores **43%** and has **0** reserve.
3. At the top end, an opponent’s 100 gives the buyer a score equivalent to **101%**. Keep the 100-capacity glass visually full and label the effect **100% + 1 BONUS**. If both players arm Perfect Pour in the same round, use both ordinary pours, show **Perfect Pours canceled**, and preserve both charges. Commit a charge once before applying its result. A failed charge leaves the ordinary pour intact. The fifth win can be earned by Perfect Pour, including at 4–4. Track Perfect Pour activations at match point and the opponent’s rematch rate separately. This is deliberately a stronger purchase than a bottle advantage.

### Juice Steal · 25% of what is left

1. The player arms it on an explicit lock before the reveal. Resolve Perfect Pour, subtract both scored pours, and award the point first. Neither activation nor animation can change that point. If the result gives either side their fifth win, skip the steal and retain the charge.
2. Take **25% of the opponent’s remaining bottle after that round**, rounded down to a whole unit. Example: opponent has 72 left and the buyer has 40, so transfer 18 and set their bottles to **54 and 58**. Use the same pre-steal snapshot if both arm it. Keep the 100 cap. If the transfer is zero or the buyer cannot fit the full amount, leave the charge unspent. Show why briefly. A player with an empty bottle who has an eligible charge may explicitly arm it and lock 0, just as with Perfect Pour.
3. After a durably recorded charge consumption, animate the flow **from the opponent’s bottle to the buyer’s bottle over the divider**, then update both reserve gauges together with the actual amounts. Maintain the normal first-person scores. Refill both bottles only if both are empty after abilities settle. Keep the first free wheel charge and the later 10% daily chance.

### Runaway Pour · the fake drain

Arm an owned prank for the opponent’s next valid release while choosing. Play a short local fake stream and a fake-empty bottle for about two seconds, then restore the normal view and show **PRANK · No juice lost**. Keep actual cup %, reserve, countdown and controls readable and authoritative throughout. Mark the fake drain on the prop only. Play the fake effect only for the target. It never sends additional pour input, reveals a private pour or changes scoring. Trigger only with enough round time left for the gag. If the target locks, leaves or the round changes, clear the overlay immediately. If the effect never started, retain the charge. Keep audio at a comfortable level and support reduced effects. The separate jumpscare is an opt-in presentation preference with a quiet alternate, independent of whether the match has abilities.

### Daily rewards, streaks and purchase handling

- **Group Gift.** Members can claim **100 coins and the Club Bottlecap** once. Use the native community join prompt, verify membership on the server and persist the claim with the reward. Show a retry state if membership is refreshing. The wheel is available independently.
- **Daily Wheel.** One completely free spin per UTC day. The first-ever spin is guaranteed to award one Juice Steal charge and counts as that day’s spin. Show **First spin: guaranteed Juice Steal** before pressing it, and animate directly to that prize. On later days the rewards are **25 coins (50%)**, **60 coins (28%)**, **150 coins (10%)**, **300 coins (2%)**, and **one Juice Steal charge (10%)**. Show every outcome and its odds before spinning. Determine and persist the reward, first-spin-used flag, and UTC day key together before animating. Retry and rejoin must return the same stored outcome. A first spin on the last second of a UTC day is guaranteed once, with the next day using the regular odds. There is no missed-day penalty. Rejoin shows the same result and reset timer. Keep the wheel and winner roll outside purchase options. Show the odds and hide the wheel until earned charges are redeemable. If an ability has to be disabled globally for maintenance, suspend new sales and retain existing charges.
- **Streaks.** Persist current and best human-match streaks. Completed human wins increment the current streak, losses reset it and draws leave it alone. An exit after the first round begins resets the leaving player’s human-match streak without granting the other player a win. A pre-round or server cancellation leaves both unchanged. All live human wins and losses count even when a steal was used. Bot practice never affects either value. Keep paid streak saves out of launch. Revisit them only after there is evidence that players care about streaks and keep any protected display separate from clean records.
- **Roblox purchases.** All repeatable products share one server-side receipt handler. Save the grant and receipt’s PurchaseId together before acknowledging. The permanent set is based on server-verified game pass ownership. If the store or persistence is unavailable, show that state and keep individual purchases disabled until their tests pass. Consumption checks the relevant result or eligible human round, ownership, per-round ability identity and request ID. Keep receipts independent of active table state.
- **What to measure.** Keep 49 Robux per single charge at launch. Record unique eligible shop viewers, first free-charge redemption, paid grants, paid activations, repeat buyers, failed activation reasons, and completions and rematches by steal use. Compare gross Robux per eligible viewer and rematches when testing the bundle. If paid grants happen but activation is low, improve clarity and eligibility feedback first. For any later price test, use a supported Roblox tool when eligible, or compare clearly dated cohorts without calling them a randomized experiment. Public catalogs do not disclose SKU sales, 49-Robux conversion, or profit. [Roblox price optimization](https://create.roblox.com/docs/production/monetization/price-optimization)

Official references · [Developer Products](https://create.roblox.com/docs/production/monetization/developer-products) · [Passes](https://create.roblox.com/docs/production/monetization/passes) · [Paid random items](https://create.roblox.com/docs/production/monetization/paid-random-items) · [Regional pricing](https://create.roblox.com/docs/production/monetization/regional-pricing) · [Roblox group membership](https://create.roblox.com/docs/reference/engine/classes/GroupService)

## 6. Implementation plan

Build in Luau. Inspect the working project and follow its existing folder, module, Studio, and sync conventions. In a blank project, use Roblox Studio services and a simple modular layout.

| Responsibility | Implementation |
|---|---|
| Table controller | Server owns occupant claims and table lifecycle. Assign a unique match ID. Each table runs independently and only has one live match at a time. |
| Match rules | Pure Luau module handles pours, debits, round scores, and the end condition. Keep rules and tuning values together so changing the timer or round count takes one edit. |
| Match state | Tables move through **Waiting → Ready → Choosing → Reveal → Results**. Choosing and Reveal repeat. Departures and resets cancel pending match work and release the table. |
| Selection | Server measures cumulative hold time from validated PourStart and PourStop edges, with at most one active hold per seat. Lock closes an active hold. Use a monotonic server clock, clip duration at the deadline, carry sub-unit time between holds, and quantize to whole units at 20 units per second with the bottle cap. The client predicts its private meter and stops visuals immediately on release, then reconciles to private server acknowledgements. The server only accepts the correct seated player, match, round and phase. Store drafts, live fill, projected bottle and armed ability outside every replicated attribute, shared prop and public snapshot. Send the other player only public lock status until reveal. |
| Public updates | Publish round deadlines and phase snapshots for players and nearby spectators. Clients display countdowns and animate cups and bottles from the server's resolved values. Skip the reveal animation and snap to the current state for clients receiving a late snapshot. |
| Rendering and cleanup | Animate fill meshes and short particle or beam effects locally. Keep effect counts bounded and disconnect unused listeners. Clear round props at match end while preserving seated first person for results. Restore the lobby HUD and third-person camera when the player exits the seat or respawns. |
| Progress and shop | Use a temporary balance for the first Studio slice. For release, persist coins, wins, current and best human-match streaks, earned and purchased charge grants, charge usage, group claims, daily wheel state, and owned or equipped drinks, bottle skins, chairs and finishers. Show **Saving…** while a match grant is pending. Block new economy actions until the profile loads successfully. Use a unique match ID for coin grants and platform receipt IDs for paid grants so retries cannot credit the same award twice. Show payment completion after the server confirms the grant. |

Serialize each table’s transitions. Stamp timers and requests with match, round and phase identity. Accept one settlement when lock, timeout and departure overlap. Base the deadline on when the server receives the action. Ignore stale phase revisions on both client and server. Once terminal, freeze eligibility before processing later departures or rematches. Keep committed results independent of visuals. Persist ordinary win, prize, and streak as one per-user idempotent update. Keep the free wheel’s UTC-day stamp and actual grant together. Keep receipt IDs and paid grants together. For all abilities and pranks, resolve ambiguous charge writes from the durable action ID before any transfer or refund, and gate that ability until retry behavior is proven.

**Walk-up seating.** Players can walk to any table in third person and press **Sit** on either free chair. Two friends already in the same server can pick the same table and sit next to each other without entering a matchmaking menu. A friend can join a seated friend using the other chair’s prompt. Validate walk-up proximity on the server. Both walk-up and Quick Play use the same seat-claim state, so they cannot claim one chair twice or start two matches. Show who is seated and which chair is still open.

Put **Quick Play** near spawn. Pressing it seats the player at a physical table in the same map. The server first claims the free chair at an eligible table where a human is already waiting. If none exists, it seats the player at an empty table. The camera settles on the table and immediately shows **Wait for Player**, **Play Bot**, and **Leave Table**. Wait keeps the chair reserved and the opposite seat open for a human. Play Bot starts practice at that same table and reserves the other seat for the labeled bot. Skip any lobby waiting timer. If another player claims the seat at the same time as a bot request, serialize both claims on the server and honor the first valid one so only one match starts. When two humans sit, hide the solo options and begin the ready countdown. Abilities are available immediately once the match begins. If all tables are occupied, show **All tables busy** and allow a retry. Keep real matches and bot practice on the same physical tables.

**Bot practice.** Use the same match engine, private starts, cup fill and reveal. Label the opponent **Practice Bot** at the table and on results. One server-side policy is enough for launch. Pick a varied legal pour using only its own reserve, the round number and previously revealed results. Commit the bot amount before showing its lock indicator and never read the player’s pending pour. Give its lock a short varied delay and weigh an all-in when either side is on match point using only the bot’s public information. Use a static seated rig and existing pour effects. Practice gives no coins, prize roll or human-match streak credit. Give the player one temporary demo Juice Steal per practice match once the effect is ready. Clearly mark it **Practice only**. It uses the normal transfer rules without spending any item from the player’s inventory.

Keep the shared systems limited to seating, prize selection, lifecycle, payout, rematch, and cosmetics. The Pour or Lose rules, input, and reveal belong to this game. Extract anything more general after a second game actually needs it.

## 7. Build order for one Claude session

| Time | One Claude session | Exit check |
|---|---|---|
| Day 1 · Private table and bot | One functioning duel, Quick Play, server-owned pours and timeout, reveal/results, rematch, default Chair Pop, phone HUD and a labeled bot using the same rules. | Two real clients complete the example. A solo player is seated at a real table and can immediately wait or start and finish bot practice. Exits reset both seat flows. |
| Day 2 · Public core candidate | Add persistence, the small island, starter earned cosmetics and group gift. Reuse the same station everywhere. | No reproducible save loss, duplicate wins, or abandoned table locks. Quiet servers offer bot practice immediately. |
| Day 3 · Wheel, steals and release | Add the free first-spin guarantee and subsequent daily odds. Test inventory, Perfect Pour, the bot demo and both mid-match ability buttons in every human match. Check audience and enable each shop item only when delivered and verified. | First spin gives exactly one charge across retry and rejoin. Later days use normal odds. Practice can never change live inventory, coins or streaks. Publish the verified build once its access checks pass. |

**One integration contract.** Put the shared field names, economy tuning and feature switches in one small shared module. Keep the server authoritative for every grant. Client code owns camera, HUD, cosmetics display, wheel animation and the reveal. Avoid duplicating state between copies of the place. Save a rollback checkpoint after the duel first works and again before monetization is enabled.

**Snapshot fields.** Phase, table ID, match ID, round, both scores, both public bottle balances, lock flags, prize, human or practice match type, and the deadline or reveal timestamp. Send private lock acceptance and armed ability status separately. Publish original and scored pours, any Perfect Pour bonus, the point, and resolved bottle transfers when revealing. Include both original and scored pours plus remaining bottle amounts after abilities so replay and late-state rendering do not infer one from the other.

### Publish check before you spend the evening building

Open the Creator Dashboard early. Roblox lists separate requirements for publishing to 16+ and Trusted Friends and for reaching Kids and Select audiences. The younger-audience path includes additional verification and evaluation. Open Publish Settings → Manage Audience and check this experience’s eligible audience before announcing who can play at launch. Save a private published copy first, complete the content questionnaire accurately, and verify the intended visibility from a second eligible account. If purchases fail but the core and save system pass, the release can go live with checkout hidden. If core tests fail, use the private build and post a teaser with no live link until it passes.

Official references · [Publish games and places](https://create.roblox.com/docs/production/publishing/publish-games-and-places) · [Roblox Kids and Select](https://create.roblox.com/docs/production/publishing/kids-and-select)

### Playtest and release checks

Run 10–15 first-time tests with phone and desktop coverage. Treat **8 of the first 10** finishing without coaching and **8 of 10** explaining why they should save juice as directional goals. Record the numerator and denominator, completion time, auto-locks, abandons and voluntary rematch acceptance for eligible results. Split solo arrivals from invited pairs. Make sure new players understand one sentence: **Pour more this round. Save some for the next.** If a fixed 20–20 strategy, repeated zero pours or final-round waiting makes matches feel repetitive, record the replay and tune only after seeing the issue. Keep the shop out of the first round.

Regression cases: short holds summing to one longer hold, pointer release outside control, client focus loss, duplicate stop, lock versus timeout, two idle rounds, one intentional zero, final all-in, leave before and after terminal commit, reconnect during pending reward, and simultaneous wheel claims near UTC midnight. Verify no remote observer sees draft state. Verify replaying a ledger action cannot double-credit or spend. Use a fresh match ID on rematch.



- **Rules.** Replay the worked example exactly, then test tied pours, empty bottles, ties at the end, both bottles empty at 4–4, someone reaching five, three consecutive 0–0 pours, and a game where a player uses all 100 in round one.
- **Timing.** Test a last-second lock, a missing lock, disconnect and respawn during each phase, both players clicking rematch at once, and one player leaving before a rematch starts. Confirm old match messages cannot change the new match.
- **Payout.** Verify draws and early exits award no full prize, completed matches award once, and retrying a grant leaves the same balance. Play two adjacent tables, then activate all four if you have the clients. Check neighboring displays and sounds, a purchase retry on rejoin, group claim duplication, concurrent wheel requests around midnight UTC, duplicate wheel charge grants, and repeated steal activation. Test 25% rounded down, insufficient bottle room, both players arming steals, both arming Perfect Pour, zero-bottle Perfect Pour, 100% + 1 bonus, fifth-win behavior and late activation. Test either player can trigger Runaway Pour on a valid release, the rematch button stays available, and the permanent set survives rejoin.
- **Usability.** Invite players who haven't heard the rules. Watch them find a seat, choose an amount, understand where their juice went, and decide to rematch. Test touch on a real phone and keyboard on desktop.
- **Measure.** Record spawn to seat, seat to match, match to completed result, first-round timeouts, and rematch accepts. Look at time to first match separately for solo joiners. If strangers rarely reach the table, fix the lobby. If they finish but rarely rematch, review the reveal, pacing, and whether the choices feel meaningful before adding more shop items.

## 8. Launch clips and the next game

The Michael and Mackenzie clips are a source of challenge ideas. Make a shortlist using the actual post links when the team collects them. For each challenge, write its one-sentence rule, the player decision, and the moment that would fill a 10-second clip. Check Roblox for close matches before committing. Prioritize ideas that make sense in one camera angle, work on a phone, create an immediate rematch urge, and reuse the table flow.

Roblox already has target-line pouring games, including [Pour a Perfect Glass](https://www.roblox.com/games/140125813642517/Pour-a-Perfect-Glass). Keep the identity here centered on a finite bottle and winning by outpouring someone each round. Use original models, bottle branding, sound, UI, and promotional footage. For the first promo, start on the round-one **38 vs 4** reveal, show both remaining bottle levels, and cut to Sam reaching five round wins. For the thumbnail, show two giant contrasting cups, one visibly depleted bottle, and two opponents reacting in neighboring seats behind an opaque center divider.

### Roblox benchmarks and naming

[Draw Perfect Circle! catalog](https://robipedia.com/game/draw-perfect-circle-5538491784) lists a 39 Robux Slap Hand pass and a 99 Robux VIP throne and pen. These public prices and the [Pour a Perfect Glass catalog snapshot](https://www.spawnradar.com/games/10777081203/pour-a-perfect-glass) show what developers ask, with no product-level purchase counts. The permanent products are context for price, not evidence that 49 is optimal for a consumable.

| Public example | What players can see | How it informs our release |
|---|---|---|
| [Pour a Perfect Glass](https://rostats.io/games/10777081203) | Listed 9 Robux trolls, 12 Robux Perfect Pour, and 49 Robux VIP and Steal Prevention passes. | The published price band supports a benchmark. The 49 Robux passes are permanent, while our 49 Robux Juice Steal is a single charge and must prove repeat use. Our 39 Robux Perfect Pour is a premium test against the listed 12 Robux assist. |
| [Poison a Friend](https://www.roblox.com/games/97912816908746/Poison-a-Friend) | Free wheel and daily rewards in a cup-centered 1v1. | Use one free daily wheel with an optional lobby entry. |
| [Draw the Other Half!](https://www.roblox.com/games/122701511178560/Draw-the-Other-Half) | An exclusive group chair, plenty of chairs, and public descriptions of win effects. | Make the Club Bottlecap a guaranteed group gift and show off cosmetics at the table. |
| [Throw Knives!](https://www.roblox.com/games/92199832572464/Throw-Knives) | Advertises a visible tomato troll and earnable chair skins. | Make the effect easy to see from either seat. Keep the earnable catalog distinct. |
| [1v1 Minigame Duel](https://www.roblox.com/games/84823811089106/1v1-Minigame-Duel) | Table and chair unlocks tied to earned coins. | Put daily and match coins toward known sodas, chairs and finishers. |

These public listings show what is offered, and the competitor’s traffic shows some demand for the format. We do not have its purchase or conversion data. Measure completed first matches, voluntary rematches, successful Perfect Pour and Juice Steal purchases and uses, and whether players still finish and rematch after steals. Track Afterparty Set previews and verified pass ownership separately from standalone repeat buys. Treat two friends spending 200 Robux as an anecdote if it happens.

**Name pick.** **Pour or Lose! [1v1]** reads quickly and sounds like a challenge friends can send each other. **Pour More! [1v1]** is the clearest backup. **Bottle Bluff [1v1]** is the most strategy-forward backup. Exact-title searches did not surface indexed Roblox matches for the three names, and a private or newly published experience could be missing. Confirm the name in Creator Dashboard. Keep the distinctive rules in the first description line: **One bottle each. Pour more to win a round. Make it last.**

### Three TikToks to capture from the same build

Use 9:16, original game footage and original or cleared audio. Put the cups high enough to clear phone overlay controls. Keep hooks in the first second, let the paused reveal breathe, and end on **Pour or Lose!** with the release link or an accurate teaser caption.

| Clip | Hook overlay | Beat to record |
|---|---|---|
| Bottle bait | **I gave him round one.** | 38 vs 4, bottle balances 62 vs 96, then 19 vs 36 and the comeback. Aim for 12–15 seconds. |
| One-drop win | **I lost by ONE juice.** | 25 vs 24. Show the silent hold, both numbers, and the losing player's reaction. |
| Troll | **He stole my juice AFTER he lost the round.** | Show the original 25 vs 24 score, the bottle-to-bottle siphon, and the opponent’s reaction. Record Runaway Pour as a separate take. Show the fake drain, then the reveal that there was no loss. |

Track clip views and reactions separately from joins, first matches, rematches, and sales. If a clip gets attention but players bounce before seating, put the occupied table closer to spawn. If players make it to results but leave, review reveal clarity and the decision to play again before expanding the shop. Build title two when players choose to rematch and the components you need can be reused. The age of the trend and the time it will stay active are unverified. Prioritize a clean clip and a working play link over predicting the trend.

## 9. Paste this into Claude with the plan attached

> Build **Pour or Lose! [1v1]**, our complete Roblox 1v1 pouring game, with a private core alpha as the Day 1 checkpoint inside the three-day build target. I’m using one Claude session. Follow the attached plan and existing Studio or code-sync conventions. Implement Day 1 first and run it before expanding. Use the staged gates in Section 7 for progression, always-available abilities, paid products and any public release. Use manual friend seating, Quick Play, third-person lobby and first-person table camera, first-to-five rounds, hold-to-pour, whole-number glass percentages, a separate bottle meter, the exact drumroll/fill/pause/number reveal, standardized cup geometry and phone-first controls.
>
> Cover the full planned economy: free winner prize roll, saved coins and human-match streaks, 39 Robux Perfect Pour and 49 Robux Juice Steal of 25% of the rival’s remaining bottle in every live human match, with consecutive uses and both abilities armable together, a one-time server-verified group reward, a free daily wheel reset at 00:00 UTC with one guaranteed Juice Steal on an account’s first spin and a 10% charge slice on later days, a coin shop for sodas, chairs and finishers, the 19 Robux Runaway Pour visual prank and the permanent Afterparty Set. Leave the separate jumpscare disabled until I supply the asset and price. Keep products behind separate switches until I enter the real IDs and tests pass. Implement one durable server receipt path. Preserve the standard match arithmetic and apply Perfect Pour before the point and Juice Steal after it.
>
> Work through the phases without waiting for routine decisions. Test walking to two neighboring chairs with a friend, concurrent manual and Quick Play claims, third-person restoration after every exit, first-person reveal privacy, 4–4 refills, first player to five, the human-versus-bot seat claim race, bot isolation, first-spin replay, consecutive ability use, both abilities armed together, the two sample sequences, empty bottles, ties, late locks, simultaneous steals and global ability-disable behavior, exits, rematches, double reward claims, wheel reset, purchase retries and transferred juice caps. Give me exact Studio steps for anything you cannot run and log what passed. Stop short of public publishing so I can verify the account, audience, and purchase settings first.
