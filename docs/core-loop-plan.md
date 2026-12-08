# Core loop v3 plan: first-person pour (draft for owner OK)

This plan replaces the v2 draft. The owner's rules (2026-12-07):

- The game is played in first person.
- You hold the bottle in one hand and the glass in the other.
- Hold to pour.
- Hold the second control to pour some back, so learning the speed is never punished.

**Overrides `docs/plan.md`:**

- plan.md says a released pour can never be subtracted. Now it can, while the round is still open. Lock In, or the timer running out, makes it final.
- plan.md lists Space and the on-screen button as the pour controls. The mouse and gamepad controls below are added.

## 1. The round, beat by beat

| Beat | What the player sees | Time |
|---|---|---|
| Round start | The camera moves from the table shot into your head (first person), looking down at your lane. Your left hand lifts the glass off the table and holds it in front of you. Your right hand grabs the bottle and brings it over the glass. | 0.45 s, input accepted from the first frame |
| Choosing | **Hold POUR**: the bottle tips past the spout angle and a stream runs into the glass, which fills live. **Release**: the bottle tips back upright and the stream breaks with a drip. **Hold POUR BACK**: the glass tips toward the bottle mouth and some juice runs back in. | Until both lock or the timer ends (9 s) |
| Lock In | Both hands set the glass and bottle down on the table and slide out of view. The amount is final. | 0.35 s |
| Drum roll | The screen dims a little, the HUD hides, drum roll. | 2 s |
| Reveal | Cut to the third-person wide shot of both players and both glasses. Each glass shows a % counter ticking up from 0. The winner's glass pops (glow, plus confetti if you won). | about 2 s |
| Next round | Back to first person on the next round start. | |

## 2. Controls

| | Pour | Pour back | Lock in |
|---|---|---|---|
| PC | Hold left mouse button, or hold Space | Hold right mouse button, or hold R | Click the LOCK IN button, or press E |
| Mobile | Hold the **POUR** button | Hold the **POUR BACK** button | Tap **LOCK IN** |
| Gamepad | Hold RT | Hold LT | Press A |

**Mobile button name:** **POUR BACK**, with a curved-arrow icon.

- It pairs with POUR, so the two buttons read as opposites.
- It says exactly what happens to your juice: it goes back into the bottle, so nothing is lost.
- Other names considered: "TAKE BACK" (vaguer), "UNDO" (sounds like it undoes the whole pour), "OOPS!" (fun, but players won't know what it does), "SIP" (suggests the juice is gone, but it isn't).

**Mobile layout (landscape, right thumb):**

- POUR: big round orange button, bottom right.
- POUR BACK: smaller blue button up and to the left of POUR, so the thumb rolls between the two.
- LOCK IN: green slab, bottom left, so it cannot be hit by accident while pouring.
- Every tap target is at least 48 px, with at least 8 px between targets.

**Mouse rules:**

- Clicks on GUI buttons are ignored by the world pour (`gameProcessedEvent`).
- Right-click camera rotate is off while seated, because the camera is scripted.
- If both buttons are held, pour back wins, as the safer action.

## 3. Rules and tuning (server-authoritative)

- **Draft:**
  - The draft is a whole number from 0 to the bottle left.
  - While POUR is held, the server adds 20 units/s. While POUR BACK is held, it removes 10 units/s.
  - Pour back runs at half speed so it works as a fine-tune, not a second pour.
- **Network:**
  - The client sends hold-start and hold-stop for `pour` and `back`.
  - The server integrates from its own timestamps (as `clampPour` does now) and clamps the result.
  - The client shows its own prediction and snaps to the server's draft on each private update.
- **Juice:** pouring back returns juice to the bottle. Only the locked draft is spent.
- **Locking:**
  - Lock In freezes the draft; there is no unlock.
  - When the timer runs out, the server's integrated draft auto-locks, including any hold still in progress.
- **Hidden information:**
  - Your opponent sits beside you, so nothing that shows your draft may replicate.
  - The first-person hands, bottle tilt, stream and glass fill exist only on your own client.
  - Both replicated characters play the same neutral "hands on table" pose during Choosing. Bottle tilts and streams appear only in the reveal, as plan.md requires.
- **Abilities** (Perfect Pour, Juice Steal): small buttons above LOCK IN, armed before locking, as now.

## 4. First-person view model (client only)

- **Camera:**
  - CameraType Scriptable at the seat's head position.
  - Pitched about 38° down at the lane, FOV 62.
  - A small breathing sway: about 0.6° at 0.25 Hz, turned off under reduced motion.
  - Your own head and accessories use LocalTransparencyModifier = 1.
- **Hands:**
  - A new kit model, `ViewHands`: two cartoon mitten hands with sleeves, shirt-coloured from the avatar's torso colour, about 600 tris each.
  - The right hand's grip matches the bottle grip (`Bottle.Position - 0.38`, as in the kit README). The left hand cups the glass.
  - The hands are welded to the bottle and glass clones, not to the table props. The table props are hidden locally during Choosing and shown again at lock.
- **Pour pose:**
  - The bottle rotates about its grip from 0° to 105° in 0.18 s (Quad Out).
  - The spout (grip + 1.38 along the bottle's up axis) lines up over the glass mouth.
  - Release returns it in 0.15 s (Quad In).
- **Pour-back pose:** the bottle goes upright with its mouth up, and the glass tilts 70° toward it about the rim nearest the bottle.
- **Stream:**
  - A Beam from the spout attachment to the liquid surface attachment, in the drink colour, 0.12 studs wide, with a texture scroll.
  - A small splash ParticleEmitter at the liquid surface.
  - Stop: the beam shrinks from the top in 0.08 s, then one drip.
- **Fill:**
  - The glass liquid MeshPart scales on Y from its base; `setFill` already supports kit liquids.
  - A slight wobble: the liquid surface tilts ±3° and settles in 0.4 s after each start and stop.
- **Bottle level:** the bottle liquid goes down live with the draft.
- **Sounds** (licensed IDs needed): pour loop with pitch rising as the glass fills, glug on stop, pour-back gurgle, lock clunk, drum roll, reveal pop.

## 5. HUD during first person

- Top: the score bar and timer badge (UI pass of 2026-12-07).
- Next to the glass: a fill readout ("42%") that follows the glass on screen, plus the 25/50/75/100 tick marks on the glass itself.
- Under the readout: BOTTLE LEFT x/100.
- Bottom: the three control buttons. On PC the POUR and POUR BACK buttons still show with their key hints (LMB, RMB) for the first 3 rounds, then shrink to small key-hint chips.
- **First-round hint pill:** "Hold to pour · Right-click to pour back" (PC) or "Hold POUR · POUR BACK if you overdo it" (mobile).

## 6. Build order

1. **Server** (`TableService`, `Rules`):
   - Add the `back` hold.
   - Change the draft integrator to pour 20/s and remove 10/s.
   - Add unit tests in `tests/` for: clamping at 0 and at bottle left, both held at once, timeout while holding, and a lock during a hold.
2. **ViewHands model** (Blender, same kit pipeline and quality gate), imported to `ReplicatedStorage.PoLModels`.
3. **Client `ViewModel` module:**
   - Camera handoff in and out.
   - Hands, bottle and glass clones; pour, back and idle poses; stream and splash.
   - Hide and show the table props.
4. **Input:** a ContextActionService binding for the pour and back actions on all three input types, plus the mobile buttons and layout.
5. **Neutral seated pose** for both replicated characters during Choosing.
6. **Drum roll and reveal:**
   - Reuse `runReveal`.
   - Add the dim, the HUD hide, and the camera cut from first person to the table camera.
7. **Playtest** on PC and on a phone in the device emulator (844 x 390 and 667 x 375):
   - The pour feels controllable at 20/s.
   - Pour back saves an over-pour inside the 9 s timer.
   - Nothing about a draft replicates (check from a second client).

## 7. Open questions for the owner

- ~~Should the 7 s round timer grow to 9 s?~~ **Decided 2026-12-07: 9 s (`Config.CHOOSE_TIME`).**
- ~~Should pour back be half speed or the same speed as pouring?~~ **Decided 2026-12-07: half speed (10 units/s).**
