# Daily wheel: lobby prop, Blender prompt (paste into ChatGPT)

This is the big standing wheel in the lobby. Walk up to it, press the prompt, and the DAILY SPIN window opens (`src/client/DailyWheel.client.luau`). The model copies the in-game window wheel: the same slices, the same angles, the same colours. A player who sees it in the world knows what the menu will look like.

How to use it:
1. Paste the whole prompt below into ChatGPT, in one message.
2. ChatGPT returns a blueprint plus one Python script. Run the script in Blender 5.x: open the Scripting tab, then Run.
3. Check it against the "Acceptance checks" at the end of the prompt.
4. Then import it into Studio and wire it as described in "After import" at the bottom of this file.

The slice angles come from `Config.WHEEL` (odds 2026-12-08). The UI sizes each slice by the square root of its odds, with a floor (`MIN_SIZE = 2.4`). If the odds change, recompute the angles the same way: `size_i = max(sqrt(weight_i), 2.4)`, then scale so they add up to 360. Then update the table in the prompt.

---

> You are a senior 3D prop artist and Blender Python (bpy) developer. Build a clean, low-poly, stylized cartoon **prize wheel on a stand** for a Roblox game lobby. The game is bright and chunky: think a polished Roblox simulator lobby, not realism.
>
> First give me a short **blueprint**, then **one complete, runnable Blender 5.x Python script** that builds the whole model from primitives and exports it. No add-ons, no image textures, no external files. The script must run top to bottom on an empty scene, in Blender's Scripting tab, with no errors.
>
> ## 1. Blueprint (write this first, before the script)
> - Orthographic **front view** (looking along +Y), **side view** (looking along +X) and **top view** (looking down -Z), drawn in ASCII. Put the key dimensions in studs on each view.
> - A **part table**: object name, primitive(s) used, exact size and position in studs, bevel (width/segments), vertex colour hex, triangle count.
> - A **slice table**: the 8 slices with start angle, end angle and colours (copy the table in section 4).
> - The **pivot** (origin) of each object, and why.
>
> ## 2. Units, axes, pivots (hard rules)
> - 1 Blender unit = 1 Roblox stud. Z is up. The **front** of the model faces **-Y**: the wheel face points toward -Y.
> - Avatar for scale: 5 studs tall. Add a plain grey box avatar stand-in (1 x 1 x 5 studs, named `ScaleRef`) 4 studs in front of the wheel. **Delete it before export** (the script must do this).
> - Object origins:
>   - `DailyWheel_Stand`, `DailyWheel_Frame`, `DailyWheel_Pointer`, `Glow`: **bottom centre of the stand on the floor**, world (0, 0, 0).
>   - `DailyWheel_Disc`: **exactly on the axle centre** (0, -0.55, 9.0). The local Y axis is the spin axis, so code can spin it later by rotating it about its own Y.
> - Apply all scale and rotation (`transform_apply`) except on the origins above. Make sure no object has negative scale.
>
> ## 3. Overall size and silhouette
> - Total size about **13 x 4 x 16.5 studs** (W x D x H). Wheel diameter **12 studs**, centre **9.0 studs** above the floor.
> - One dominant shape: the big round wheel. The stand is chunky and simple, and must never compete with the wheel.
> - Read it from 40 studs away: thick rims, big flat colour blocks, no fine detail.
>
> ## 4. Parts (build exactly these)
> **DailyWheel_Disc** (the spinning face, one object). All of it sits in front of the axle, face toward -Y:
> - **Slice wedges:** 8 pie wedges, outer radius **5.0**, thickness **0.5**. Build each wedge as a flat fan of triangles plus thickness. Use enough rim steps for a smooth edge: 1 vertex per 4 degrees, but no fewer than 6 per wedge.
>   Each wedge is a **separate colour island** (vertex colour), with a radial gradient: the lighter colour at the rim, the deeper colour near the hub.
>   Angles go **clockwise as seen from the front, starting at 12 o'clock (+Z)**:
>
>   | # | Prize | Start deg | End deg | Rim colour | Hub colour |
>   |---|---|---|---|---|---|
>   | 1 | Cloud chair (MYTHIC) | 0.00 | 30.63 | pastel rainbow sweep: #FF9AA2, #FFDAC1, #E2F0CB, #B5EAD7, #C7CEEA (spread across the wedge) | same hues, 25% deeper |
>   | 2 | $25 | 30.63 | 100.52 | #4FC0FF | #1677E8 |
>   | 3 | $150 | 100.52 | 136.61 | #C77DFF | #8A2BE2 |
>   | 4 | $50 | 136.61 | 200.41 | #7CF24E | #33B81E |
>   | 5 | $500 | 200.41 | 231.04 | #FFEB4A | #FFBE0B |
>   | 6 | $75 | 231.04 | 285.18 | #FFC23A | #FF7A00 |
>   | 7 | $250 | 285.18 | 315.81 | #FF7EC8 | #F0388F |
>   | 8 | $100 | 315.81 | 360.00 | #FF5A6A | #E0142E |
>
> - **Dividers:** 8 raised dark-navy (#121212) spokes on the slice lines. Each is 0.12 wide, from radius 1.1 to 5.0, standing **0.08 proud** of the face.
> - **Inner rim line:** a thin dark-navy ring at radius 5.0 to 5.15, 0.08 proud.
> - **Gold rim:** a ring from radius 5.15 to 5.85, 0.7 thick, gold gradient (#FFE27A at the front edge, #D99A0B toward the back), with a 2-segment bevel (0.06). On it, for each slice, a small **flat dark-navy pill** (0.9 x 0.35, rounded ends, 0.03 proud) centred on the slice's middle angle. The game puts the % text there later, so leave the pills blank.
> - **Hub:** a fat cylinder, radius 1.1, 0.9 deep, gold (#FFEB4A to #FFBE0B), 3-segment bevel. Add a chunky **5-point star** on its front, 0.25 proud, white (#FFFFFF) with a #FFD23A rim.
> - **No text and no prize pictures on the wedges.** The game draws them with a SurfaceGui, so changing odds never needs a remodel. Keep each wedge's front face flat and unbroken.
>
> **DailyWheel_Frame** (static marquee ring behind the disc):
> - A torus-like ring, inner radius 5.8, outer radius 6.5, 0.9 deep, centred on the axle and sitting 0.3 behind the disc. Dark navy outer lip (#121212) and gold face (#FFD23A to #A86F00).
> - **Glow bulbs** go on this ring (see `Glow`). The frame only holds 18 shallow sockets, 0.36 wide, evenly spaced, starting at 10 degrees.
>
> **Glow** (one object: all 18 bulbs). Low-poly UV spheres (8 x 6), radius 0.2, sitting in the frame sockets and facing -Y, warm white (#FFFBE0). The game sets this part to Neon and blinks it.
>
> **DailyWheel_Pointer** (static, at 12 o'clock): a cartoon map pin, red (#FF5A6A to #E0142E).
> - Shape: a round cap (radius 0.55) with a down-pointing tip (a 4-sided pyramid, rotated 45 degrees).
> - The tip ends at radius **4.6** from the axle, overlapping the gold rim and the top of the slices, so it clearly points at one slice. Put it 0.35 in front of the disc face so the disc can spin behind it.
> - Add a small white highlight disc (radius 0.18) on the cap's upper left, and a dark-navy outline lip (#121212) all round.
>
> **DailyWheel_Stand** (static):
> - **Base:** a rounded slab, 10 x 4 x 0.8, oak wood (#C8893F top, #8E5A22 sides), with 3 plank seams (dark, 0.04 deep) running along X.
> - **Back posts:** two chunky tapered posts from the base up to the axle, in an A-frame leaning in. Bottom feet at x = ±3.6; they meet behind the hub at z = 9.0. Size 0.8 x 0.8 at the bottom tapering to 0.6, same oak colours.
> - **Axle:** a cylinder along Y, radius 0.35, from the post joint to the back of the disc, grey (#9A9AAE).
> - **Sign (optional, front of the base):** a rounded board 5 x 0.3 x 1.2, candy orange (#FFC23A to #FF7A00), dark-navy outline lip, blank face (the game puts "DAILY SPIN" on it with a SurfaceGui).
>
> ## 5. Style rules
> - Chunky, exaggerated, friendly. Every primitive gets its **own bevel**, clamped to 0.3 x its thinnest side: 2 to 3 segments on rounded parts, 1 to 2 on planks and small parts.
> - **Colour only through vertex colours (Color Attribute, face corner, byte colour).** Use one plain white material per object (Principled BSDF, base colour white, roughness 0.6), wired to the colour attribute so it previews correctly. **No UVs, no image textures.**
> - Paint a bright highlight on bevel edges and darker, more saturated shadows on undersides and contact points (base where the posts meet it, behind the hub). Never muddy grey shadows.
> - Shade smooth with **auto smooth at 35 degrees** (use the "Smooth by Angle" modifier in Blender 5 and apply it).
> - No n-gons in the final mesh (triangulate or quad only), no loose vertices, no interior faces, normals facing outward, merge by distance at 0.001.
>
> ## 6. Budgets
> - Total **8,000 triangles or fewer**. Targets: Disc 3,500, Frame 1,200, Glow 1,000, Pointer 400, Stand 1,600.
> - Print each object's triangle count at the end of the script, and `print("PASS")` or `print("FAIL")` against these caps.
>
> ## 7. Export (the script does this)
> - Delete `ScaleRef`, then select only the five objects.
> - Export FBX to `//daily_wheel.fbx` (next to the .blend; if the file is unsaved, use the home folder). Settings: `apply_scale_options='FBX_SCALE_UNITS'`, `axis_forward='Z'`, `axis_up='Y'`, `use_selection=True`, `mesh_smooth_type='FACE'`, `add_leaf_bones=False`, `bake_anim=False`.
> - Also export GLB to `//daily_wheel.glb` (`export_format='GLB'`, `use_selection=True`, `export_vertex_color='ACTIVE'` or the Blender 5 equivalent) as the fallback if Roblox drops the FBX vertex colours.
> - Render a 1024 x 1024 three-quarter preview with EEVEE to `//daily_wheel_preview.png`: camera at about (14, -22, 12) looking at (0, 0, 8), soft sun, neutral sky, Standard view transform.
>
> ## 8. Acceptance checks (list them and confirm each in the script output)
> 1. The disc origin is exactly on the axle, and rotating the disc about its local Y spins it cleanly with no wobble.
> 2. The slice angles match the table within 0.1 degrees. Slice 1 (rainbow) starts at 12 o'clock and runs clockwise when seen from the front.
> 3. The pointer tip sits at 12 o'clock and is in front of the disc, so it never cuts into it.
> 4. Every object's triangle count is under its cap, and the total is under 8,000.
> 5. Bounding box is about 13 x 4 x 16.5 studs, and the stand sits on z = 0.
> 6. No UVs, vertex colours present, one white material per object.
>
> Write clean, commented code: one function per part (`build_disc()`, `build_frame()`, `build_glow()`, `build_pointer()`, `build_stand()`), helpers for bevels, vertex paint and wedges, and constants at the top for every size and colour.

---

## After import (Studio)

- Import `daily_wheel.fbx` with Studio's Import 3D window. If the colours are missing, use `daily_wheel.glb`. Check the facing once: the wheel face must point toward the spawn path.
- Imported MeshParts usually arrive rotated -90 degrees about X, with a rotated PivotOffset. Never `PivotTo` them. Set `part.CFrame = CFrame.Angles(math.rad(90), 0, 0) * part.CFrame` and `part.PivotOffset = CFrame.new()`. Some imports come in upright with only the PivotOffset rotated; then `PivotOffset = CFrame.new(PivotOffset.Position)` is the whole fix. Check which case you have first.
- Set `MeshPart.Color` to white on every part so the vertex colours show.
- Set `Glow` to Material Neon. Anchor everything. Use CollisionFidelity `Box`. Turn CanCollide off on `Glow` and `DailyWheel_Pointer`.
- To open the menu, add a `ProximityPrompt` to `DailyWheel_Stand` with ActionText "Spin", ObjectText "Daily Spin", HoldDuration 0 and MaxActivationDistance 12. Give the prompt the **CollectionService tag `DailyWheel`** in the Properties > Tags box. `DailyWheel.client.luau` opens the wheel window for any triggered prompt with that tag. No other code is needed.
- Optional, later: spin `DailyWheel_Disc` slowly about its axle for an idle animation, and put SurfaceGui text on the wedges and the base sign.
