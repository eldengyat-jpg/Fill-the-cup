# Info stage + garden props: concept prompts (paste into ChatGPT image generation)

Two sheets. Sheet 1 is the big one: the whole north end of the lobby, where the HOW TO PLAY board and the leaderboard stand. Sheet 2 is the small props (bushes, rock clusters, benches) that I will model in Blender.

Use one prompt per chat message, at 1536 x 1024 (landscape). Copy the whole quote block. Image models often garble numbers: if a label comes out wrong, ignore it, the sizes below are the real ones from Studio (2026-12-08).

## Hard limits the model must keep (from the game)

- The area is a strip 100 studs wide (east-west) and about 24 studs deep, at the north edge of a flat grass island. Behind it is the island edge and open sky / sea. In front of it is the main stone path that runs 112 studs south to the spawn.
- Players walk on it, so the floor must stay walkable: steps or ramps up, no gaps wider than 4 studs, nothing taller than 1 stud without a step.
- Two big screens are fixed in size and must both face the spawn (south): the HOW TO PLAY board (about 22 x 13 studs, landscape) in the centre, and the leaderboard board (18 x 13 studs, portrait-ish landscape) on one side. Their pictures are drawn by the game, so in the concept they are plain placeholder panels.
- Blocky cartoon style, built from boxes, cylinders and wedges (Roblox parts), plus a few simple low-poly meshes. No fine detail.
- Colours from the lobby: fresh grass greens, warm cream stone, oak wood, candy pink / orange / purple / cyan accents, dark navy outlines.
- An avatar is 5 studs tall.

Live area now: a 40 x 20 grey stone stage 3 studs high, two 30 x 14 side wings, two small steps, a pink carpet, party bulbs along the front edge, a navy truss arch with three spotlights, the how-to board on wooden legs with an orange HOW TO PLAY sign on top, two banners, small square planters, and two bare wooden posts on the east wing where the leaderboard appears in play. It reads flat and empty. The concept should be a clear upgrade.

---

## Sheet 1: the info stage (HOW TO PLAY + leaderboard)

> Style: bright cartoon game-environment concept art, matching a polished Roblox simulator lobby: chunky blocky shapes with soft bevels, thick dark-navy outlines (#160F2B), saturated candy colours in clean flat blocks, soft cel shading with one highlight and one shadow tone, warm sunny daylight, blue sky and sea behind. Low-poly-friendly: boxes, cylinders, wedges, simple arches, no tiny greebles. No real brand logos, no copied game art, all designs original. The only text allowed is "HOW TO PLAY" and "TOP POURERS" on the two sign headers; every other screen is a plain dark placeholder panel.
>
> A concept sheet for the "info stage" at the north edge of a floating grass island in a cartoon drink-pouring party game. Two views of the same design at the same scale: top, a wide eye-level view from the stone path 40 studs in front, the way an arriving player sees it; bottom-left, a high three-quarter bird's-eye view; bottom-right, a small top-down plan with a 4-stud grid.
> The stage is about 100 studs wide and 24 deep, built in layered tiers: a wide low cream-stone platform (1 stud), a raised centre stage (3 studs) with wide friendly steps down to the path, and two side wings. Centre: a big HOW TO PLAY billboard (22 x 13 placeholder screen) in a thick chunky frame, crowned by a big glossy orange arched sign reading "HOW TO PLAY", with a juice-cup mascot shape or a giant cartoon cup and straw rising behind it. Above and around it, a fun festival structure: candy-striped poles, a curved arch or a fruit-slice shaped canopy, string lights, and a few coloured spotlights. East wing: a leaderboard tower (18 x 13 placeholder screen) in a purple-and-gold trophy frame with a "TOP POURERS" header and a gold cup trophy on top, on a small podium with 1st / 2nd / 3rd steps in gold, silver and bronze in front of it. West wing: mirrors the east wing's weight with something friendly to stand around, such as a giant juice bottle fountain or a drinks kiosk with a striped awning. Dress the whole stage with lush rounded bushes (clumps of 3 to 5 overlapping leafy lobes, two greens, a few flowers), low warm-grey boulder clusters tucked against the stage base, potted palms, bunting flags, and planters along the front edge. Keep the floor in front of both screens open so a crowd of avatars can stand there. Show three or four plain grey avatar silhouettes 5 studs tall for scale.

## Sheet 2: garden props (bushes, rock clusters, benches)

> Style: clean cartoon game prop sheet on a pale blue-white background (#EAF3FF) with a faint grid, grid squares = 1 stud. Bright chunky low-poly cartoon style for a Roblox lobby: thick dark-navy outlines (#160F2B), saturated flat colours, soft cel shading with one highlight and one shadow tone, soft bevels, no tiny detail. No text except small dimension labels in a thin navy font. All designs original.
>
> A prop sheet of garden pieces for a sunny cartoon island, each shown in a three-quarter view and a front view, lined up at the same scale, with a plain grey avatar silhouette 5 studs tall for scale.
> Row 1, bushes: three bush shapes made of 3 to 5 overlapping faceted leafy lobes (low-poly, about 60 to 150 triangles each, not perfect spheres), in two greens (#3E9A45 and #5CC24F) with lighter top highlights: a small round bush 3 studs wide, a wide bush 6 studs wide and 3 tall, and a flowering bush with a few chunky pink, yellow and white blossoms sitting on top.
> Row 2, rocks: three low boulder clusters, each 2 to 4 chunky faceted rocks of different sizes leaning on each other, half sunk into a small grass tuft, warm grey-beige (#B8A898 with #8E8074 shadows), flat-ish tops, 2 to 6 studs wide, never taller than 2.5 studs. One cluster has a small bush growing out of it.
> Row 3, benches: two cartoon park benches 5 studs long: one oak-wood slatted bench with curved cast-iron style side frames in dark navy and three seat slats plus two back slats, and one chunky log bench with a rounded backrest and stubby legs. Seat height 1.5 studs.
</content>
</invoke>
<invoke name="mcp__ccd_turn__update_plan">
<parameter name="advance">true