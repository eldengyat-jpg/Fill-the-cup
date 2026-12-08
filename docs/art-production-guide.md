# Pour or Lose! [1v1]: icon and thumbnail production guide

This guide shows how to make each icon and thumbnail step by step, to get the look of the top Roblox games. The research behind it is in `docs/icon-thumbnail-research.md`.

**The look we want.** Polished 3D renders of **real Roblox avatars** and **our real props** (the table, the white divider, the clear bottles and cups). Soft studio light, glossy plastic, a strong rim light, a plain background, **one big face with one loud emotion**, and a big number that shows what is at stake.

**What to avoid.** No painted 2D art and no thick black cartoon outlines. Painted art like that is why the first set felt off.

**The rule that makes it work.** Never let the AI invent the characters. Always **render the real thing in Studio first**, then let ChatGPT or Gemini **polish** that render. Add all text yourself at the end, in Photopea. Don't let the AI write it.

---

## Part 0: What you need

| Tool | Use | Cost |
|---|---|---|
| Roblox Studio | Pose avatars and props, take reference shots | free |
| ChatGPT (image generation) or Gemini | Polish the render | your plan |
| Photopea (photopea.com) | Add text, numbers, VS, arrows; crop; export | free in the browser |
| Font: **Luckiest Guy** (Google Fonts) | All titles. It is the font the game already uses | free |
| Font: **Lilita One** or **Fredoka Bold** (Google Fonts) | Small labels | free |

Install both fonts on your PC first. Photopea can also load them from the font menu (search the name).

---

## Part 1: Build the photo set in Studio (about 15 minutes, done once)

Do all of this in a **copy** of the place, or in a new baseplate, so the real game stays clean.

### 1.1 Make a clean stage
1. File > New > **Baseplate**.
2. Copy one duel table from the game: `Workspace.PourWorld.Tables.Table1`. Copy it with its chairs, bottles, cups and divider, then paste it into the new place at the origin.
3. Delete the baseplate texture, or set the Baseplate **Color** to `95, 210, 90` (grass green) and **Material** to SmoothPlastic.
4. **Lighting** (Explorer > Lighting), set exactly:
   - `Technology` = **Future**
   - `Brightness` = **3**
   - `ClockTime` = **14**
   - `Ambient` = `110, 110, 130`
   - `OutdoorAmbient` = `150, 150, 170`
   - `EnvironmentDiffuseScale` = **1**
   - `EnvironmentSpecularScale` = **1**
   - `ShadowSoftness` = **0.3**
5. Insert into Lighting:
   - **Atmosphere**: Density **0**.
   - **ColorCorrectionEffect**: Saturation **0.25**, Contrast **0.1**.
   - **BloomEffect**: Intensity **0.4**, Size **24**, Threshold **0.95**.
6. **Rim light:** insert a Part named `RimLight`, size 1x1x1, Transparency 1, Anchored, placed **behind** the characters and above them. Put a **SpotLight** in it:
   - Brightness **8**, Range **30**, Angle **60**
   - Color white for most shots, or the drink colour for the VS shot
   - Face it toward the back of the heads

   This is the glowing outline the top icons have. It replaces the black ink outline.
7. **Fill light:** a second Part in front of the faces, 8 studs away, with a **PointLight**: Brightness **2**, Range **16**, warm white `255, 240, 220`.

### 1.2 Put real avatars in
Run these two lines in the **Command Bar** (View > Command Bar):
```lua
local m = game.Players:CreateHumanoidModelFromUserId(YOUR_USER_ID); m.Name = "Hero"; m.Parent = workspace
local r = game.Players:CreateHumanoidModelFromUserId(1); r.Name = "Rival"; r.Parent = workspace
```
- Replace `YOUR_USER_ID` with your Roblox user id: the number in your profile URL.
- `1` loads the classic Roblox account avatar. For a "bacon hair" rival, use any public avatar you like the look of, or build one: Avatar tab > **Rig Builder** > R15 > Block Avatar, then add a hair accessory from the Toolbox.
- Give the two players **different colours**: the Hero in **orange**, the Rival in **blue**. Do this with BodyColors or Shirt colours. Orange against blue is the whole VS identity.
- Make sure both have a **visible face** with a strong expression. Use a dynamic head with an animatable face, or a classic face decal. Good classic choices are any "shocked", "grin" or "angry" faces from the catalog. Pick one per character for each shot.

### 1.3 Pose them
- Easiest: Avatar tab > **Animation Editor** > select the Hero > rotate the joints (shoulders, elbows, neck), then leave the pose on frame 0. You don't need to save the animation.
- Quick alternative: with the joint selected, rotate the arm parts with the **Rotate** tool while the rig is **Anchored** (select HumanoidRootPart > Anchored = true).
- The poses each shot needs are listed in Part 3.

### 1.4 Juice levels
Set each cup's `CupFill` part height by hand: select it, set **Size.Y**, then move it so it sits on the cup bottom. Make the juice bright:
- Orange: `255, 140, 30`
- Blue raspberry: `40, 160, 255`
- Material **Glass**, Transparency **0.15** for a glossy look

Bottles: make them **nearly full** for the "winner" and **empty** for the panic shots.

### 1.5 Camera and screenshot
1. Select `Workspace.Camera` and set **FieldOfView = 30**. A low FOV makes a "hero lens" look with no fisheye.
2. Hide everything that isn't in the shot:
   - Studio grid off (View > Grid off)
   - Selection boxes off
   - Hide the Roblox UI
3. Frame the shot, then **maximize the viewport** (View > Full Screen, or undock and maximize the viewport).
4. Take the screenshot with the **Windows Snipping Tool**, or press `Win+Shift+S` and choose Window. Save it as PNG.
5. Take **2-3 angles per shot**: a little left, centre and a little right. The AI works better with the best one.

> Shortcut: ask me in chat to "build the thumbnail stage". I can build 1.1-1.4 in your Studio for you: table, lights, both avatars in orange and blue, and the cups at 97% and 61%. You then only pose the avatars and screenshot.

---

## Part 2: How to run the AI step (same every time)

### 2.1 Start a NEW chat for every image
Old images in a chat leak style into new ones. Start fresh for each asset.

### 2.2 Message 1: attach the Studio screenshot(s), then paste the STYLE LOCK, then the asset prompt from Part 3

**STYLE LOCK (paste at the top of every prompt):**
```
STYLE LOCK — follow exactly:
- This must look like a high-end 3D render of a Roblox game, the way top Roblox game icons and thumbnails look: Roblox Studio / Blender render, soft global illumination, glossy smooth plastic materials, subtle ambient occlusion, clean bright saturated colours, gentle bloom on highlights, shallow depth of field.
- Characters are REAL Roblox avatars: blocky R15 bodies, cylinder-ish heads, Roblox face decals, accessories as simple glossy meshes. Keep the EXACT characters, outfits, colours, faces, props and proportions from the attached reference image. Do not redesign them, do not make them more human, do not add realistic skin, fingers or noses.
- Props are the ones in the reference: a chunky wooden table, a short white divider in the middle, clear plastic juice bottles with red screw caps and NO label, clear plastic tumbler cups (straight sides, no stem, no handle).
- NO black ink outlines. NO painterly brush strokes. NO 2D cartoon illustration. NO anime style. NO watercolor. Separation comes from a bright rim light, not outlines.
- Simple, clean background. The subject is the brightest, sharpest thing in the image.
- NO text, letters or numbers anywhere in the image (I will add text myself).
- Never: Roblox logo, the word Robux, real brand names or labels, anything that looks like alcohol (wine glasses, beer, foam, liquor bottles, cocktails), weapons, blood.
```

### 2.3 Message 2+: fix passes (one fix per message)
Copy whichever matches the problem:
- **It drew outlines or looks painted:** `Same image, but re-render it as a clean 3D render with no outlines and no painted texture — smooth glossy plastic like a Roblox Studio render. Change nothing else.`
- **The faces changed or look human:** `Same image, but restore the exact Roblox avatar faces and blocky heads from my reference. Change nothing else.`
- **The emotion is too weak:** `Same image, but push the expression to the extreme: eyes twice as big, mouth wide open, eyebrows sharply raised. Change nothing else.`
- **Too busy:** `Same image, but remove all background objects and replace the background with a smooth [sky-blue / orange-to-blue / red] gradient. Keep the characters and props exactly.`
- **Juice looks dull:** `Same image, but make the juice brighter and glossier with a glowing light passing through it, and a bright specular highlight on the cup. Change nothing else.`
- **Subject too small:** `Same image, but zoom in so the face fills [80]% of the frame height, cropped at the bottom edge.`
- **It added text anyway:** `Same image with all text, letters and numbers removed.`

### 2.4 When to stop
Shrink the image to **150 px wide** (in Photopea: Image > Image Size) and look at it. If you can name the emotion and the action in one second, it's done. If not, do another fix pass, or go back to Studio and get a closer shot.

### 2.5 ChatGPT vs Gemini
- Try **both** with the same reference and keep the better one.
- If one of them keeps changing your avatar's face, use the other for that image.
- In either, generate **3-4 tries** of message 1 before you start fixing. Picking the best start saves more time than fixing a weak one.

---

## Part 3: The assets

Each asset lists:
- **Studio shot:** what to set up and screenshot.
- **Prompt:** paste it after the STYLE LOCK, with the screenshot attached.
- **Photopea finish:** the exact text and graphics to add yourself.

### ICON 1: "Pour panic" (main icon, recommended)

**Studio shot**
- Hero only. Hide the Rival and the table.
- The Hero holds a bottle (weld or position it in the right hand), tilted about 110° so it pours toward the camera's lower edge. A cup sits below.
- Face: shocked grin.
- Camera very close: the head and the bottle fill the frame, slightly below eye level, looking up.
- Background: Baseplate hidden, sky only (Lighting ClockTime 14 gives a plain blue sky).

**Prompt**
```
Square image, aspect ratio 1:1, 1024x1024. Roblox game icon.

SUBJECT: Extreme close-up of the attached Roblox avatar. The head and one hand fill 85% of the frame; the head is cropped slightly by the top edge and the cup is cropped by the bottom edge. The avatar is tilting the clear plastic juice bottle (red cap, no label) and a thick, glossy, glowing ORANGE juice stream pours down past the face into a clear plastic tumbler at the bottom edge that is filled right to the brim and just about to overflow — one fat drop hanging over the rim. Expression: wide eyes, eyebrows raised high, big open-mouth excited/shocked grin, one sweat drop on the forehead — "don't spill it!" tension.

CAMERA: Low angle looking slightly up at the face, 35mm-equivalent, very close, shallow depth of field.

LIGHT: Warm key light from upper left; strong white rim light all around the head, hand and bottle so the silhouette pops against the sky; orange light glowing through the juice onto the chin.

BACKGROUND: Smooth bright sky-blue gradient (light cyan at bottom to deeper blue at top). Nothing else.

COMPOSITION: Keep the face and the juice stream inside the central 80% of the square. Corners empty (Roblox rounds them).
```

**Photopea finish:** no text. Optional seasonal version: generate again with `add a red Santa hat on the avatar` for December.

### ICON 2: "VS split" (alternative, very clear 1v1)

**Studio shot**
- Hero (orange) and Rival (blue) side by side, heads close together, facing each other at 3/4 toward the camera. No table.
- Each holds a cup up beside their face: the Hero's cup is **full** of orange juice, the Rival's cup is **low** with blue juice.
- Faces: the Hero has a confident grin, the Rival is panicking.
- Camera: close, waist-up crop or tighter.

**Prompt**
```
Square image, aspect ratio 1:1, 1024x1024. Roblox game icon.

LAYOUT: Background split diagonally from top-right to bottom-left: left half saturated ORANGE with soft radial light rays, right half saturated BLUE with soft radial light rays. The split line runs through the centre between the two heads and is left clean (I will add a "VS" there).

LEFT: The attached orange avatar, head and shoulders, big, leaning toward the centre, confident smug grin, holding up a clear plastic tumbler of glowing orange juice filled almost to the brim.
RIGHT: The attached blue avatar, head and shoulders, big, leaning back in panic, eyes huge, mouth open, two sweat drops, holding up a clear plastic tumbler of glowing blue raspberry juice only about one third full.

Both heads are large (each about 40% of the image height) and close to the centre line. Both cups clearly visible.

LIGHT: Orange rim light on the left avatar, blue rim light on the right avatar, soft white glow along the split line.
```

**Photopea finish**
- Add **"VS"** on the split line, centred.
  - Font Luckiest Guy, size **≈ 30% of the image width**, white fill.
  - Layer Style:
    - **Stroke**: 18 px, Outside, colour `#160F2B`.
    - **Drop Shadow**: `#160F2B` at 60%, distance 10, size 0.
  - Rotate it **-8°**.
- Optional: put a soft white **Outer Glow** behind the "VS" (size 40, 50%).
- Check it at 150 px: the "VS" must still read.

### ICON 3: "Empty bottle shock" (alternative)

**Studio shot**
- Hero only, head and shoulders filling the frame.
- An **empty** bottle (Liquid hidden) held upside down beside the face.
- Face: screaming or horrified.

**Prompt**
```
Square image, aspect ratio 1:1, 1024x1024. Roblox game icon.

SUBJECT: The attached avatar's head and shoulders fill 80% of the frame. Pure horror-comedy expression: eyes huge with tiny pupils, mouth wide open in a scream, eyebrows shooting up, sweat drops flying. Beside the face the avatar holds the clear plastic juice bottle (red cap, no label) UPSIDE DOWN and shakes it — it is completely EMPTY, with one last tiny orange drop hanging from the mouth. Small motion shake lines around the bottle.

LIGHT: Bright key light, strong white rim light around the head and bottle.

BACKGROUND: Smooth warm gradient from red (top) to orange (bottom), with a soft vignette.
```

**Photopea finish:** add a red **"!"** above the head. Use Luckiest Guy, fill `#FF3B4E`, Stroke 14 px `#160F2B`, rotate 10°.

---

### THUMBNAIL 1: "VS duel" (main thumbnail, recommended)

**Studio shot**
- Both avatars **seated at the real table**, divider in the middle, both mid-pour.
- Cups: the Hero's (orange) at **97%**, the Rival's (blue) at **61%**.
- Camera: in front of the table, **low** (at table height), **close**, so the faces are big. FOV 30.
- Faces: the Hero is confident, the Rival is panicking.

**Prompt**
```
Wide image, aspect ratio 16:9, 1920x1080. Roblox game thumbnail.

SCENE: The attached scene — two Roblox avatars seated across the chunky wooden duel table from each other with the short white divider in the middle, both mid-pour. Keep the exact table, divider, bottles, cups and characters.

CAMERA: Low, close, front three-quarter view at table height so both FACES are large (each face about 30-35% of the image height). Cinematic, shallow depth of field.

LEFT (orange side): The orange avatar, confident smug grin, tilting the bottle and pouring a glossy glowing orange stream; its cup is filled to 97%, nearly overflowing.
RIGHT (blue side): The blue avatar, panicking — eyes huge, mouth open, sweat drops flying — pouring a glossy blue raspberry stream; its cup is clearly lower, about 61%.

BACKGROUND: Split diagonally: warm orange with light rays behind the left avatar, electric blue with light rays behind the right avatar. Faint manga speed lines behind each avatar. No island, no fence, no palms — keep it clean.

LIGHT: Orange rim light on the left avatar, blue rim light on the right avatar, juice glowing. Leave clear empty space above each cup and in the upper centre for text I will add.
```

**Photopea finish**
1. **"VS"** at the upper centre, on the split.
   - Luckiest Guy, about 300 px tall, white.
   - Stroke 20 px `#160F2B`, Drop Shadow 12 px.
2. **"97%"** above the orange cup.
   - Luckiest Guy, about 170 px.
   - Fill: **gradient** `#7CFF4A` → `#FFE14A` (top to bottom).
   - Stroke 16 px `#160F2B`.
3. **"61%"** above the blue cup.
   - Same style, but the fill gradient is `#FF6B6B` → `#FF2E4D`.
4. Optional: a small red **"1v1"** badge in the top-right corner.
   - A circle filled `#FF3B4E` with a white 8 px stroke.
   - "1v1" in white Luckiest Guy.
5. Keep all text **at least 60 px from the edges**.

### THUMBNAIL 2: "Steal their cup"

**Studio shot**
- At the table. The Hero (left) leans over the divider, one arm reaching the Rival's full cup and pulling it toward themselves and the camera.
- The Rival (right) is shocked, hands up.
- Camera: front-left 3/4, close on the cup and the two faces.

**Prompt**
```
Wide image, aspect ratio 16:9, 1920x1080. Roblox game thumbnail.

SCENE: The attached duel table scene. ONE huge action: the left avatar (sly, mischievous grin, one eyebrow raised) leans over the white divider and YANKS the right avatar's full clear plastic cup of glowing orange juice toward the camera. The juice sloshes out of the cup in a big glossy arc with flying droplets, frozen in motion. The cup is the closest, sharpest object in the image (large, lower centre).

The right avatar has a GIANT shocked face — jaw dropped, eyes huge, hands up — taking up the right third of the image.

CAMERA: Close front three-quarter view, slight dutch angle (8 degrees), shallow depth of field.

BACKGROUND: Smooth sky-blue gradient with soft blurred green grass at the very bottom. Nothing else.

LIGHT: Bright sunny key light, white rim light on both avatars and the cup, juice glowing. Leave the top-left quarter clear for text.
```

**Photopea finish**
1. **"STEAL THEIR CUP!"** at the top left, on two lines: "STEAL" / "THEIR CUP!".
   - Luckiest Guy, white fill.
   - Stroke 18 px `#160F2B`, rotate -6°.
2. A thick **red curved arrow** from the Rival's side to the stolen cup.
   - Pen tool, stroke 26 px `#FF3B4E`, with a 10 px `#160F2B` outer stroke.
3. A red **"!!"** next to the Rival's head.
   - Luckiest Guy, `#FF3B4E`, stroke 12 px.

### THUMBNAIL 3: "Empty = lose" (teaches the rule)

**Studio shot**
- Close on the Hero. Face on the left half, an empty bottle held upside down on the right half.
- Below it, the Hero's cup half full of orange juice.

**Prompt**
```
Wide image, aspect ratio 16:9, 1920x1080. Roblox game thumbnail.

SUBJECT: Close-up. The attached avatar's panicking face fills the LEFT half of the image: eyes huge, mouth screaming, eyebrows up, sweat drops flying. On the RIGHT, the avatar shakes the clear plastic juice bottle (red cap, no label) upside down — completely EMPTY, one last tiny drop hanging. Below it a clear plastic tumbler only half full of glowing orange juice. Motion shake lines on the bottle.

BACKGROUND: Red alarm gradient (deep red edges, brighter red-orange centre) with a soft vignette. Nothing else.

LIGHT: Bright key light, white rim light on face and bottle. Leave the top-right area clear for text.
```

**Photopea finish**
- **"EMPTY = LOSE!"** at the top right.
  - Luckiest Guy, white fill.
  - Stroke 18 px `#160F2B`.
  - Make the word "LOSE!" bigger and in `#FFE14A`.

### THUMBNAIL 4: "Win streak" (status)

**Studio shot**
- Hero waist-up from a low angle, holding a full cup up like a trophy.
- Three or four empty cups tipped over on the table in front.
- Optional: set the in-game streak tag on the head to 25 with `leaderstats.Streak` in a playtest, and screenshot it. That shows the real flame tag.

**Prompt**
```
Wide image, aspect ratio 16:9, 1920x1080. Roblox game thumbnail.

SUBJECT: The attached avatar, big on the centre-right, waist up, seen from a low angle, smug confident grin, holding a clear plastic tumbler of glowing orange juice filled to the brim high above their head like a trophy, juice glowing. In the foreground on the wooden table, a row of small empty clear plastic cups lying tipped over (defeated rivals).

BACKGROUND: Deep blue evening gradient with soft gold sparkles. Nothing else.

LIGHT: Warm golden light from above on the avatar and the cup, strong rim light, gentle bloom. Leave the left third of the image clear for a big badge I will add.
```

**Photopea finish**
1. A **flame badge** in the left third.
   - Use the streak flame graphic from `docs/gemini-prompts.md` section 4, or draw it: three rounded tongue shapes in `#FF5A1F` (outer), `#FF9A2E` (middle) and `#FFE27A` (inner), with a 14 px `#160F2B` stroke.
2. **"25"** in the middle of the flame.
   - Luckiest Guy, white, stroke 16 px `#160F2B`.
3. **"WIN STREAK"** under the flame.
   - Luckiest Guy, `#FFD23A`, stroke 14 px.

---

## Part 4: Export and upload

1. **Icon**
   - Size: Image > Image Size > **512 x 512**.
   - Export: File > Export as > **PNG**.
2. **Thumbnails**
   - Size: Image > Canvas/Image Size > **1920 x 1080**.
   - Export: PNG, or JPG at quality 90 if the PNG is over the upload limit.
3. **Small-size check:** shrink a copy to 150 px and look at it on a dark and a light background before you upload.
4. **Upload**
   - Creator Hub > your experience > Places > **Icon**, and **Thumbnails**: upload all 4.
   - Turn on **thumbnail personalization**. Roblox staff report about +12% on average.
   - Leave them alone for **7 days** before you judge them.
5. **Order:** Thumbnail 1 (VS duel) first, then Steal, Empty = lose, Win streak.
6. **December:** make a Santa-hat version of Icon 1 and Thumbnail 1. Many top games do this every season.

## Part 5: Final checklist for each image

- [ ] Looks like a 3D Roblox render: no black outlines, no painted texture.
- [ ] Real-looking Roblox avatars, the same ones in every image (yours and the rival).
- [ ] One big face with one loud emotion; you can name it in 1 second at 150 px.
- [ ] Orange vs blue colour identity.
- [ ] Plain background, no clutter.
- [ ] Text added in Photopea, spelled right, Luckiest Guy with a thick `#160F2B` stroke, at least 60 px from the edges.
- [ ] A number where it helps (97% / 61%, 25).
- [ ] No Roblox logo, no "Robux", no brands, nothing that looks like alcohol.
