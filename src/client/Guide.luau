-- New-player tutorial: four animated step cards (SIT DOWN, POUR, LOCK IN, BIGGER CUP WINS), each shown
-- when the player needs it and moved on by doing it, plus a one-line coach pill for later tips.
-- The server turns it on (op "guide") for players whose profile has not finished a match yet, in the
-- lobby and again at match start. Which card shows comes from TutorialSteps.stepFor (pure, tested).
-- Nothing here pauses the timer.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Style = require(ReplicatedStorage.Shared:WaitForChild("Style"))
local Config = require(ReplicatedStorage.Shared:WaitForChild("Config"))
local Catalog = require(ReplicatedStorage.Shared:WaitForChild("Catalog"))
local TutorialSteps = require(ReplicatedStorage.Shared:WaitForChild("TutorialSteps"))
local Sfx = require(script.Parent:WaitForChild("Sfx"))

local Guide = { on = false }

local refs -- { gui, quickPlay, pour, lock, kind = "pc" | "touch" | "pad", toServer }
local pill, label
local stage = nil -- "lock" once round 1 is locked (coach line), else nil
local round = 0
local abilityShown = false

-- Tutorial state fed to TutorialSteps.stepFor.
local st = { on = false, seated = false, phase = nil, round = 0, poured = 0, locked = false }

----------------------------------------------------------------- step card art and copy
-- verb[kind]: the word on the bouncing bubble over the button to press.
local STEPS = {
	{
		title = "SIT DOWN",
		role = "info",
		sub = { pc = "Click QUICK PLAY or sit at a table", touch = "Tap QUICK PLAY or sit at a table", pad = "Pick QUICK PLAY or sit at a table" },
		verb = { pc = "CLICK", touch = "TAP", pad = "A" },
		target = "quickPlay",
	},
	{
		title = "HOLD TO POUR",
		role = "pour",
		sub = { pc = "Hold left-click to fill your cup", touch = "Hold POUR to fill your cup", pad = "Hold RT to fill your cup" },
		verb = { pc = "HOLD", touch = "HOLD", pad = "RT" },
		target = "pour",
		aimX = 0.1, -- left part of POUR: the STEAL CUP label sits over its right half
	},
	{
		title = "LOCK IN",
		role = "go",
		sub = { pc = "Click LOCK IN before time runs out", touch = "Tap LOCK IN before time runs out", pad = "Press X before time runs out" },
		verb = { pc = "CLICK", touch = "TAP", pad = "X" },
		target = "lock",
	},
	{
		title = "BIGGER CUP WINS!",
		role = "premium",
		sub = { all = "One bottle lasts the WHOLE match!" },
	},
	done = {
		title = "YOU'RE READY!",
		role = "go",
		sub = { all = ("First to %d wins · save your juice"):format(Config.WIN_TARGET) },
	},
}

-- The pop-up: a small game window on the left (studded header with the step title and the red X to
-- skip, solid dusk body with the art, one line and four progress pips). Slides in from the left edge.
local W, H, HEAD = 300, 156, 46
local pop, popScale, panel, header, headWash, titleLbl, artBox, artWash, artScale, subLbl, skipBtn
local pips = {}
local arts = {} -- step key -> { frame, play() }
local bubble, bubbleText
local popHud, rail -- the pop-up's own ScreenGui; the lobby rail (ShopHud.Lobby.Rail) once it exists
local loops = {} -- running art tweens (stopped on every step change)
local showing = nil -- step key on screen
local doneShown = false -- the YOU'RE READY card shows once
local bubbleTw, slideTw = nil, nil
local token = 0 -- bumps on every step change; delayed beats check it
local offsetControls, offsetAbove = 182, 272 -- px from the bottom edge (TableClient's applyLayout)
local offsetTop = 0 -- px from the top edge to the bottom of the score plates (under LEAVE too)
local lastAbove = false

local function stopLoops()
	for _, tw in loops do
		tw:Cancel()
	end
	table.clear(loops)
end

-- Tween that stops on the next step change. Skipped under reduced motion.
local function play(obj, info, goal)
	if Style.reduced() then
		return
	end
	local tw = TweenService:Create(obj, info, goal)
	table.insert(loops, tw)
	tw:Play()
end
local function loop(t)
	return TweenInfo.new(t, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
end

local function img(parent, id, props)
	local im = Instance.new("ImageLabel")
	im.BackgroundTransparency = 1
	im.Image = id
	im.ScaleType = Enum.ScaleType.Fit
	for k, v in props do
		(im :: any)[k] = v
	end
	im.Parent = parent
	return im
end

-- A cup that fills from the bottom: the liquid mask sits in a bottom-anchored clip frame at the
-- cup's full size, so growing the clip reveals more liquid instead of squashing it.
local function cup(parent, w, h, color, props)
	local f = Instance.new("Frame")
	f.BackgroundTransparency = 1
	f.Size = UDim2.fromOffset(w, h)
	for k, v in props do
		(f :: any)[k] = v
	end
	f.Parent = parent
	local clip = Instance.new("Frame")
	clip.BackgroundTransparency = 1
	clip.ClipsDescendants = true
	clip.AnchorPoint = Vector2.new(0, 1)
	clip.Position = UDim2.fromScale(0, 1)
	clip.Size = UDim2.fromScale(1, 0)
	clip.ZIndex = f.ZIndex
	clip.Parent = f
	img(clip, Catalog.ICONS.cupLiquid, {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.fromOffset(w, h),
		ImageColor3 = color,
		ZIndex = f.ZIndex,
	})
	img(f, Catalog.ICONS.cupEmpty, { Size = UDim2.fromScale(1, 1), ZIndex = f.ZIndex + 1 })
	return f, clip
end

-- Art for each step: the game's own icons, moving gently.
local function buildArt(z)
	local function holder()
		local f = Instance.new("Frame")
		f.BackgroundTransparency = 1
		f.Size = UDim2.fromScale(1, 1)
		f.Visible = false
		f.ZIndex = z
		f.Parent = artBox
		return f
	end

	-- 1 SIT DOWN: the chair floats up and down.
	do
		local f = holder()
		local chair = img(f, Catalog.ICONS.chair, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(66, 66), ZIndex = z })
		arts[1] = { frame = f, play = function()
			chair.Position = UDim2.new(0.5, 0, 0.5, 3)
			play(chair, loop(0.9), { Position = UDim2.new(0.5, 0, 0.5, -3) })
		end }
	end

	-- 2 POUR: the cup fills smoothly, pauses full, starts again.
	do
		local f = holder()
		local _, clip = cup(f, 52, 62, Style.ROLES.pour[2], { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = z })
		arts[2] = { frame = f, play = function()
			clip.Size = UDim2.fromScale(1, Style.reduced() and 0.6 or 0.05)
			play(clip, TweenInfo.new(1.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, false, 0.6), { Size = UDim2.fromScale(1, 0.72) })
		end }
	end

	-- 3 LOCK IN: a little LOCK IN slab breathing.
	do
		local f = holder()
		local b = Instance.new("Frame")
		b.AnchorPoint = Vector2.new(0.5, 0.5)
		b.Position = UDim2.fromScale(0.5, 0.5)
		b.Size = UDim2.fromOffset(70, 34)
		b.BackgroundColor3 = Style.WHITE
		b.ZIndex = z
		Style.corner(b, 8)
		Style.stroke(b, 3)
		local g = Instance.new("UIGradient")
		g.Rotation = 90
		g.Color = ColorSequence.new(Style.ROLES.go[1], Style.ROLES.go[2])
		g.Parent = b
		local pad = Instance.new("UIPadding")
		pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 7), UDim.new(0, 7)
		pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 6), UDim.new(0, 6)
		pad.Parent = b
		Style.label(b, { Size = UDim2.fromScale(1, 1), Text = "LOCK IN", ZIndex = z + 1 }, { stroke = 2 })
		local sc = Instance.new("UIScale")
		sc.Parent = b
		b.Parent = f
		arts[3] = { frame = f, play = function()
			sc.Scale = 1
			play(sc, loop(0.7), { Scale = 1.08 })
		end }
	end

	-- 4 BIGGER CUP WINS: two cups fill, the crown lands on the bigger one.
	do
		local f = holder()
		local _, left = cup(f, 32, 40, Style.ROLES.go[2], { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.3, 0, 1, -8), ZIndex = z })
		local _, right = cup(f, 32, 40, Style.ROLES.purple[2], { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.72, 0, 1, -8), ZIndex = z })
		local crown = img(f, Catalog.ICONS.crown, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.3, 0, 1, -48), Size = UDim2.fromOffset(28, 24), ZIndex = z + 2 })
		local crownScale = Instance.new("UIScale")
		crownScale.Parent = crown
		arts[4] = { frame = f, play = function()
			if Style.reduced() then
				left.Size, right.Size, crownScale.Scale = UDim2.fromScale(1, 0.8), UDim2.fromScale(1, 0.45), 1
				return
			end
			left.Size, right.Size, crownScale.Scale = UDim2.fromScale(1, 0), UDim2.fromScale(1, 0), 0
			local fill = TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.Out, 0, false, 0.15)
			play(left, fill, { Size = UDim2.fromScale(1, 0.8) })
			play(right, fill, { Size = UDim2.fromScale(1, 0.45) })
			play(crownScale, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, 0.95), { Scale = 1 })
		end }
	end

	-- done: the check mark pops in.
	do
		local f = holder()
		local check = img(f, Catalog.ICONS.check, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(58, 58), ZIndex = z })
		local sc = Instance.new("UIScale")
		sc.Parent = check
		arts.done = { frame = f, play = function()
			sc.Scale = Style.reduced() and 1 or 0.4
			play(sc, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
		end }
	end
end

local function buildPopup(gui)
	local Z = 42
	pop = Instance.new("Frame")
	pop.Name = "TutorialPop"
	pop.BackgroundTransparency = 1
	pop.Size = UDim2.fromOffset(W, H)
	pop.Visible = false
	pop.ZIndex = Z
	-- Own ScreenGui at DisplayOrder 6: over the lobby rail (ShopHud 5), under TROLL / wheel / Streak Saver (7)
	-- and Settings (9). Same insets as the HUD, so restPos' HUD-relative offsets still land right.
	popHud = Instance.new("ScreenGui")
	popHud.Name = "TutorialHud"
	popHud.DisplayOrder = 6
	popHud.ResetOnSpawn = false
	popHud.IgnoreGuiInset = gui.IgnoreGuiInset
	popHud.ScreenInsets = gui.ScreenInsets
	popHud.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	popHud.Parent = gui.Parent
	pop.Parent = popHud
	popScale = Instance.new("UIScale")
	popScale.Parent = pop

	-- Drop shadow, like the slabs.
	local shadow = Instance.new("Frame")
	shadow.BackgroundColor3 = Color3.new(0, 0, 0)
	shadow.BackgroundTransparency = 0.55
	shadow.BorderSizePixel = 0
	shadow.Position = UDim2.fromOffset(0, 6)
	shadow.Size = UDim2.fromScale(1, 1)
	shadow.ZIndex = Z
	Style.corner(shadow, 14)
	shadow.Parent = pop

	-- Body: the same solid dusk as the game's windows.
	panel = Style.panel(pop, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0, BackgroundColor3 = Style.WHITE, ZIndex = Z + 1 }, 14)
	panel:FindFirstChildOfClass("UIStroke").Thickness = 4
	local body = Instance.new("UIGradient")
	body.Rotation = 90
	body.Color = ColorSequence.new(Style.DUSK_HI, Style.DUSK)
	body.Parent = panel

	-- Header: studded role colour, step title, red X (skip).
	header = Instance.new("Frame")
	header.Size = UDim2.new(1, 0, 0, HEAD)
	header.BackgroundColor3 = Style.WHITE
	header.BorderSizePixel = 0
	header.ZIndex = Z + 2
	Style.corner(header, 14)
	Style.stroke(header, 3)
	headWash = Instance.new("UIGradient")
	headWash.Rotation = 90
	headWash.Parent = header
	header.Parent = panel
	Style.studs(header, header.ZIndex)
	titleLbl = Style.label(header, {
		Position = UDim2.fromOffset(14, 7),
		Size = UDim2.new(1, -66, 1, -14),
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = Z + 3,
	}, { stroke = 3 })
	local cap = Instance.new("UITextSizeConstraint")
	cap.MaxTextSize = 30
	cap.Parent = titleLbl
	-- The red X skips the tutorial. Never gamepad-selectable, so a stray A press can't end it.
	skipBtn = Style.slab(header, "X", "danger", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -7, 0.5, -1),
		Size = UDim2.fromOffset(36, 36),
		Selectable = false,
		ZIndex = Z + 4,
	})
	local function skip()
		if refs.toServer then
			refs.toServer:FireServer("skipGuide")
		end
		Guide.on = false
		st.on = false
		Guide.hide()
	end
	skipBtn.Activated:Connect(skip)
	-- Phones draw the card at 0.6 (a 22 px X): an invisible hit box keeps the tap target >= 44 px on screen.
	local hit = Instance.new("TextButton")
	hit.Text = ""
	hit.BackgroundTransparency = 1
	hit.Selectable = false
	hit.AnchorPoint = Vector2.new(0.5, 0.5)
	hit.Position = UDim2.fromScale(0.5, 0.5)
	hit.ZIndex = Z + 5
	hit.Parent = skipBtn
	hit.Activated:Connect(skip)
	local function sizeHit()
		local n = math.max(36, math.ceil(44 / math.max(popScale.Scale, 0.1)))
		hit.Size = UDim2.fromOffset(n, n)
	end
	sizeHit()
	popScale:GetPropertyChangedSignal("Scale"):Connect(sizeHit)

	-- Art tile on the left of the body.
	artBox = Instance.new("Frame")
	artBox.Position = UDim2.fromOffset(12, HEAD + 12)
	artBox.Size = UDim2.fromOffset(86, 86)
	artBox.BackgroundColor3 = Style.WHITE
	artBox.ZIndex = Z + 2
	Style.corner(artBox, 12)
	Style.stroke(artBox, 3)
	artWash = Instance.new("UIGradient")
	artWash.Rotation = 90
	artWash.Parent = artBox
	local shine = Instance.new("Frame") -- soft light across the top, like the slabs' gloss
	shine.BackgroundColor3 = Style.WHITE
	shine.BackgroundTransparency = 0.8
	shine.BorderSizePixel = 0
	shine.Position = UDim2.fromOffset(5, 4)
	shine.Size = UDim2.new(1, -10, 0.34, 0)
	shine.ZIndex = Z + 2
	Style.corner(shine, 8)
	shine.Parent = artBox
	artScale = Instance.new("UIScale")
	artScale.Parent = artBox
	artBox.Parent = panel
	buildArt(Z + 3)

	-- One line (wraps to two), then progress pips.
	subLbl = Style.label(panel, {
		Position = UDim2.fromOffset(110, HEAD + 10),
		Size = UDim2.new(1, -122, 0, 62),
		TextScaled = false,
		TextSize = 20,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = Z + 2,
	}, { stroke = 2.5 })
	for i = 1, TutorialSteps.COUNT do
		local d = Instance.new("Frame")
		d.AnchorPoint = Vector2.new(0.5, 0.5)
		d.Position = UDim2.fromOffset(118 + (i - 1) * 22, HEAD + 86)
		d.Size = UDim2.fromOffset(12, 12)
		d.ZIndex = Z + 2
		Style.corner(d, 6)
		Style.stroke(d, 2)
		d.Parent = panel
		pips[i] = d
	end

	-- Bubble over the button to press: "TAP", "HOLD", "X"... a speech bubble pointing down at it.
	-- Layers are siblings in one holder (children always draw over their parent): shadow 43, pointer 44
	-- behind the pill 45, then a stroke-less gold diamond 46 over the seam so pill and pointer read as one.
	bubble = Instance.new("Frame")
	bubble.Name = "TutorialBubble"
	bubble.AnchorPoint = Vector2.new(0.5, 1)
	bubble.BackgroundTransparency = 1
	bubble.Size = UDim2.fromOffset(0, 40)
	bubble.AutomaticSize = Enum.AutomaticSize.X
	bubble.Visible = false
	bubble.ZIndex = 45
	bubble.Parent = gui
	local shade = Instance.new("Frame")
	shade.Name = "Shadow"
	shade.Position = UDim2.fromOffset(0, 3)
	shade.Size = UDim2.fromScale(1, 1)
	shade.BackgroundColor3 = Style.INK
	shade.BackgroundTransparency = 0.6
	shade.BorderSizePixel = 0
	shade.ZIndex = 43
	Style.corner(shade, 12)
	shade.Parent = bubble
	local function diamond(z)
		local d = Instance.new("Frame")
		d.AnchorPoint = Vector2.new(0.5, 0.5)
		d.Position = UDim2.new(0.5, 0, 1, 0) -- centred on the pill's bottom edge: only the lower half shows
		d.Size = UDim2.fromOffset(12, 12)
		d.Rotation = 45
		d.BackgroundColor3 = Style.GOLD
		d.BorderSizePixel = 0
		d.ZIndex = z
		d.Parent = bubble
		return d
	end
	Style.stroke(diamond(44), 3)
	local pill = Style.panel(bubble, {
		Name = "Pill",
		Size = UDim2.fromScale(0, 1),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = Style.GOLD,
		BackgroundTransparency = 0,
		ZIndex = 45,
	}, 12)
	diamond(46).Name = "Seam"
	local bpad = Instance.new("UIPadding")
	bpad.PaddingLeft, bpad.PaddingRight = UDim.new(0, 14), UDim.new(0, 14)
	bpad.Parent = pill
	bubbleText = Style.label(pill, {
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromScale(0, 1),
		TextScaled = false,
		TextSize = 24,
		TextColor3 = Style.INK,
		ZIndex = 47,
	}, { stroke = 0 })
end

-- Phones draw the pop-up smaller (20 px line -> 12 px drawn at the 0.6 floor).
local function fitPop()
	popScale.Scale = math.clamp(refs.gui.AbsoluteSize.Y / 700, 0.6, 1)
end

-- Where the pop-up rests: in the lobby just right of the SHOP/SKINS/CODES/TROLL/SPIN rail, top-aligned with
-- it; at a table on the left, mid-height, kept above the pour controls and the bubble over them.
local function restPos()
	local g = refs.gui
	local gs = g.AbsoluteSize
	local h = H * popScale.Scale
	local x, y
	if not st.seated then
		if rail and rail.Visible then
			x = rail.AbsolutePosition.X + rail.AbsoluteSize.X + 12 - g.AbsolutePosition.X
			y = rail.AbsolutePosition.Y - g.AbsolutePosition.Y
			if x + W * popScale.Scale > gs.X - 8 then -- no room right of the rail: under it instead
				x = 16
				y = rail.AbsolutePosition.Y + rail.AbsoluteSize.Y + 12 - g.AbsolutePosition.Y
			end
		else
			x, y = 16, gs.Y * 0.22
		end
		local qpTop = refs.quickPlay.AbsolutePosition.Y - g.AbsolutePosition.Y
		y = math.min(y, qpTop - 70 - h)
	else
		x = 12
		y = math.min(gs.Y * 0.45 - h / 2, gs.Y - offsetControls - 64 - h)
		-- Never over LEAVE or the left score plate: on short phones that wins over the gap above the controls.
		y = math.min(math.max(y, offsetTop + 6), gs.Y - offsetControls - h)
	end
	return UDim2.fromOffset(x, math.max(8, y))
end

local function slide(goal, t, dir, done)
	if slideTw then
		slideTw:Cancel()
	end
	if Style.reduced() then
		pop.Position = goal
		if done then
			done()
		end
		return
	end
	slideTw = TweenService:Create(pop, TweenInfo.new(t, Enum.EasingStyle.Quint, dir), { Position = goal })
	if done then
		slideTw.Completed:Connect(function(state)
			if state == Enum.PlaybackState.Completed then
				done()
			end
		end)
	end
	slideTw:Play()
end
local function offLeft(p)
	return UDim2.fromOffset(-(W * popScale.Scale) - 24, p.Y.Offset)
end

local function onScreen(g)
	while g and g:IsA("GuiObject") do
		if not g.Visible then
			return false
		end
		g = g.Parent
	end
	return true
end

-- Pin the bubble just above the current step's button, bobbing. Hidden while that button is hidden
-- (the pour controls appear only once the round starts); render calls this on every snapshot.
local function reaim()
	if bubbleTw then
		bubbleTw:Cancel()
		bubbleTw = nil
	end
	local s = showing and STEPS[showing]
	local target = s and s.target and refs[s.target]
	local verb = s and s.verb and s.verb[refs.kind or "touch"]
	if not target or not verb or not onScreen(target) then
		bubble.Visible = false
		return
	end
	local g = refs.gui
	local x = target.AbsolutePosition.X - g.AbsolutePosition.X + target.AbsoluteSize.X * (s.aimX or 0.5)
	local y = target.AbsolutePosition.Y - g.AbsolutePosition.Y - 14
	bubbleText.Text = verb
	bubble.Position = UDim2.fromOffset(x, y)
	bubble.Visible = true
	if not Style.reduced() then
		bubbleTw = TweenService:Create(bubble, loop(0.8), { Position = UDim2.fromOffset(x, y - 4) })
		bubbleTw:Play()
	end
end

local function render()
	if not pop then
		return
	end
	-- Lobby: hidden while the rail is (shop or another window open), so it never draws over the shop window.
	popHud.Enabled = st.seated or not rail or rail.Visible
	st.on = Guide.on
	local key = TutorialSteps.stepFor(st)
	if key == "done" and doneShown then
		key = nil
	end
	-- Human matches spin the prize roll over the middle of the screen during Ready.
	if st.phase == "Ready" and refs.gui:FindFirstChild("PrizeRoll") then
		key = nil
	end
	if key == showing then
		if key and not (slideTw and slideTw.PlaybackState == Enum.PlaybackState.Playing) then
			pop.Position = restPos()
		end
		task.defer(reaim)
		return
	end
	showing = key
	token += 1
	local my = token
	stopLoops()
	if key == nil then
		task.defer(reaim)
		if pop.Visible then
			-- Exit: quick slide back off the left edge.
			slide(offLeft(pop.Position), 0.18, Enum.EasingDirection.In, function()
				if token == my then
					pop.Visible = false
				end
			end)
		end
		return
	end
	local s = STEPS[key]
	local kind = refs.kind or "touch"
	titleLbl.Text = s.title
	subLbl.Text = s.sub.all or s.sub[kind]
	local c = Style.ROLES[s.role]
	headWash.Color = ColorSequence.new(c[1], c[2])
	artWash.Color = ColorSequence.new(c[1], c[3])
	local n = key == "done" and TutorialSteps.COUNT + 1 or key
	for i, d in pips do
		d.BackgroundColor3 = i < n and Style.GREEN or (i == n and Style.GOLD or Style.DUSK_HI)
		d.Size = i == n and UDim2.fromOffset(16, 16) or UDim2.fromOffset(12, 12)
	end
	skipBtn.Visible = key ~= "done"
	for _, a in arts do
		a.frame.Visible = false
	end
	arts[key].frame.Visible = true
	arts[key].play()
	fitPop()
	local rest = restPos()
	if not pop.Visible then
		-- Entrance: slide in from the left edge.
		pop.Position = offLeft(rest)
		pop.Visible = true
		slide(rest, 0.4, Enum.EasingDirection.Out)
	else
		-- Next step: the window stays, the art tile pops and the line fades in.
		slide(rest, 0.3, Enum.EasingDirection.Out)
		if not Style.reduced() then
			artScale.Scale = 0.6
			TweenService:Create(artScale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			subLbl.TextTransparency = 1
			TweenService:Create(subLbl, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { TextTransparency = 0 }):Play()
		end
	end
	task.defer(reaim)
	if key == "done" then
		doneShown = true
		task.delay(2.6, function()
			if token == my then
				render() -- doneShown turns "done" into no card
			end
		end)
	end
end

----------------------------------------------------------------- coach pill (later tips)
-- refs: { gui = PourHud, quickPlay, pour, lock (buttons), kind = "pc" | "touch" | "pad", toServer }
function Guide.mount(parent, _hint, r)
	refs = r
	pill = Style.panel(parent, {
		Name = "Coach",
		AnchorPoint = Vector2.new(0.5, 1),
		Size = UDim2.new(0.8, 0, 0, 52),
		BackgroundColor3 = Color3.fromHex("2B2350"),
		Visible = false,
		ZIndex = 40,
	}, 14)
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(760, 80)
	limit.Parent = pill
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 16), UDim.new(0, 16)
	pad.Parent = pill
	label = Style.label(pill, { Size = UDim2.fromScale(1, 1), ZIndex = 41, TextColor3 = Style.GOLD }, { stroke = 2.5 })
	local sc = Instance.new("UIScale")
	sc.Parent = pill
	buildPopup(refs.gui)
	refs.gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if showing then
			fitPop()
			pop.Position = restPos()
			task.defer(reaim)
		end
	end)
	-- The rail scales and moves after the first placement (and hides behind windows): follow it, or the
	-- pop-up stays where the rail-less fallback put it, on top of the rail.
	task.spawn(function()
		rail = refs.gui.Parent:WaitForChild("ShopHud"):WaitForChild("Lobby"):WaitForChild("Rail")
		local function follow()
			popHud.Enabled = st.seated or rail.Visible
			if showing and not st.seated then
				if slideTw then
					slideTw:Cancel()
				end
				pop.Position = restPos()
			end
		end
		for _, prop in { "AbsoluteSize", "AbsolutePosition", "Visible" } do
			rail:GetPropertyChangedSignal(prop):Connect(follow)
		end
		follow()
	end)
end

function Guide.offsets(controls, above, top)
	offsetControls, offsetAbove, offsetTop = controls, above, top or 0
	if pill then
		pill.Position = UDim2.new(0.5, 0, 1, -(lastAbove and offsetAbove or offsetControls))
	end
	if showing then
		pop.Position = restPos()
	end
end

local function say(msg, above)
	if not pill then
		return
	end
	label.Text = msg
	lastAbove = above == true
	-- Above the pour controls or the results panel (TableClient's applyLayout sets both).
	pill.Position = UDim2.new(0.5, 0, 1, -(above and offsetAbove or offsetControls))
	if not pill.Visible then
		pill.Visible = true
		Sfx.play("Notify")
		local sc = pill:FindFirstChildOfClass("UIScale")
		sc.Scale = 0.85
		TweenService:Create(sc, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
end

local function hidePill()
	stage = nil
	if pill then
		pill.Visible = false
	end
end

-- Left the table (or skipped): clear the coach line; a new player sees SIT DOWN again.
function Guide.hide()
	hidePill()
	st.seated, st.phase, st.round, st.poured, st.locked = false, nil, 0, 0, false
	render()
end

-- Server switch. Repeated "on" never resets tutorial progress (it comes from game state).
function Guide.set(on)
	if on ~= Guide.on then
		round, abilityShown, stage = 0, false, nil
	end
	Guide.on = on
	if not on then
		hidePill()
	end
	render()
end

-- Every snapshot of my table. newPhase: the phase or round just changed.
function Guide.phase(s, newPhase)
	if not newPhase then
		return
	end
	st.seated, st.phase, st.round = true, s.phase, s.round
	if s.phase == "Choosing" and s.round == 1 then
		st.poured, st.locked = 0, false -- round 1 just started
	end
	if Guide.on then
		round = s.round
		-- Round 1 and the first reveal belong to the step cards; the pill covers the rest.
		if s.phase == "Choosing" then
			stage = nil
			if s.round == 3 then
				say("Peek at their bottle · pour just enough to beat them")
			else
				hidePill()
			end
		elseif s.phase == "Reveal" and s.round - 1 == 2 then
			say("Poured juice is gone for good · save some for later rounds")
		elseif s.phase == "Results" then
			say("You know how to play! Tap REMATCH to go again", true)
			Guide.on = false -- the server marked the guide done when the match ended
			task.delay(6, hidePill)
		else
			hidePill()
		end
	end
	render()
end

-- Live draft while choosing (whole units).
function Guide.draft(n)
	if Guide.on and st.phase == "Choosing" and st.round == 1 and n > st.poured then
		local was = st.poured
		st.poured = n
		-- Called every frame while pouring: re-render only when the step can change (POUR -> LOCK IN).
		if was < TutorialSteps.POUR_GOAL and n >= TutorialSteps.POUR_GOAL then
			render()
		end
	end
end

function Guide.locked()
	if Guide.on and round == 1 and st.phase == "Choosing" then
		st.locked = true
		stage = "lock"
		say("Locked in! Now wait for your rival…")
		render()
	end
end

-- Ability buttons became visible this round.
function Guide.abilities(visible)
	if Guide.on and visible and round >= 3 and not abilityShown then
		abilityShown = true
		say("Got a PERFECT or STEAL? Tap it before LOCK IN to use it")
	end
end

return Guide
