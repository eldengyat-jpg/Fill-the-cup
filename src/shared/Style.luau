-- Pour or Lose! UI style v2: vibrant, simple, reactive (docs/references.md). Client-only helpers.
-- Slabs: the TextButton is the face that receives input; a soft shadow is a synced sibling behind it.
-- Hover tilts the face and pushes the shadow out; press squishes; release bounces back.
-- Change a slab only through setRole / setDim / its Text property (mirrored to the inner label).

local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")

local Style = {}

local hex = Color3.fromHex
Style.FONT = Enum.Font.GothamBlack -- renders Montserrat Black: the chunky arcade look
Style.INK = hex("121212")
Style.DUSK = hex("15151F")
Style.DUSK_HI = hex("2C2C3A")
Style.DUSK_LO = hex("2A2A36")
Style.GOLD = hex("FFD23A")
Style.WHITE = Color3.new(1, 1, 1)
Style.MID = hex("E4E4EC")
Style.RED = hex("FF3B4E")
Style.GREEN = hex("5BE33B")
Style.CASH = hex("6BFF4A")

-- role = { face top, face bottom, header/accent }
Style.ROLES = {
	go = { hex("7CF24E"), hex("33B81E"), hex("1F7A12") },
	pour = { hex("FFC23A"), hex("FF7A00"), hex("B04E00") },
	pourHot = { hex("FFE59A"), hex("FFA43A"), hex("B04E00") },
	info = { hex("4FC0FF"), hex("1677E8"), hex("0E4FA0") },
	premium = { hex("FFEB4A"), hex("FFBE0B"), hex("A86F00") },
	danger = { hex("FF5A6A"), hex("E0142E"), hex("8E0A1C") },
	neutral = { hex("B98AFF"), hex("7A45E8"), hex("4A2595") },
	purple = { hex("C77DFF"), hex("8A2BE2"), hex("561A8E") },
	pink = { hex("FF7EC8"), hex("F0388F"), hex("9C1458") },
	done = { hex("EDEDF2"), hex("BDBDCB"), hex("75758A") },
}

local SHADOW = Vector2.new(0, 6)
local SHADOW_HOVER = Vector2.new(5, 10)

-- Reduced motion: the Roblox setting or the in-game one (Player attribute ReducedMotion).
function Style.reduced()
	local lp = Players.LocalPlayer
	return GuiService.ReducedMotionEnabled or (lp ~= nil and lp:GetAttribute("ReducedMotion") == true)
end

-- In-game Reduced flashes setting (Player attribute ReducedFlashes). Gate any screen flash on this.
function Style.reducedFlashes()
	local lp = Players.LocalPlayer
	return lp ~= nil and lp:GetAttribute("ReducedFlashes") == true
end

function Style.corner(p, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r or 8)
	c.Parent = p
	return c
end

function Style.stroke(p, th, color, mode)
	local s = Instance.new("UIStroke")
	s.Color = color or Style.INK
	s.Thickness = th or 3
	s.LineJoinMode = Enum.LineJoinMode.Round
	s.ApplyStrokeMode = mode or Enum.ApplyStrokeMode.Border
	s.Parent = p
	return s
end

local function apply(obj, props)
	if props then
		for k, v in props do
			(obj :: any)[k] = v
		end
	end
end

-- Outlined text. opts.stroke = outline px (default 2.5), opts.font = Enum.Font.
function Style.label(parent, props, opts)
	opts = opts or {}
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Font = opts.font or Style.FONT
	t.TextScaled = true
	t.TextColor3 = Style.WHITE
	t.TextStrokeTransparency = 1
	t.Text = ""
	apply(t, props)
	if (opts.stroke or 2.5) > 0 then
		Style.stroke(t, opts.stroke or 2.5, Style.INK, Enum.ApplyStrokeMode.Contextual)
	end
	t.Parent = parent
	return t
end

local slabs = setmetatable({}, { __mode = "k" })

function Style.slab(parent, text, role, props)
	local b = Instance.new("TextButton")
	b.AutoButtonColor = false
	b.BackgroundColor3 = Style.WHITE
	b.BorderSizePixel = 0
	b.Text = text
	b.TextTransparency = 1
	b.TextScaled = true
	b.Font = Style.FONT
	b.ZIndex = 3
	apply(b, props)
	Style.corner(b, 8)
	local st = Style.stroke(b, 3)
	local grad = Instance.new("UIGradient")
	grad.Rotation = 90
	grad.Parent = b
	local scale = Instance.new("UIScale")
	scale.Parent = b

	local gloss = Instance.new("Frame")
	gloss.Name = "Gloss"
	gloss.Active = false
	gloss.BackgroundColor3 = Style.WHITE
	gloss.BackgroundTransparency = 0.8
	gloss.BorderSizePixel = 0
	gloss.Position = UDim2.new(0, 5, 0, 4)
	gloss.Size = UDim2.new(1, -10, 0.36, 0)
	gloss.ZIndex = b.ZIndex
	Style.corner(gloss, 5)
	gloss.Parent = b

	local lbl = Style.label(b, {
		Name = "Label",
		Active = false,
		Text = text,
		Size = UDim2.fromScale(1, 1),
		ZIndex = b.ZIndex,
	}, { stroke = 2.5 })
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0.2, 0)
	pad.PaddingBottom = UDim.new(0.2, 0)
	pad.PaddingLeft = UDim.new(0.08, 0)
	pad.PaddingRight = UDim.new(0.08, 0)
	pad.Parent = lbl

	local shadow = Instance.new("Frame")
	shadow.Name = b.Name .. "Shadow"
	shadow.Active = false
	shadow.BorderSizePixel = 0
	shadow.BackgroundColor3 = Color3.new(0, 0, 0)
	shadow.BackgroundTransparency = 0.55
	shadow.ZIndex = b.ZIndex - 1
	Style.corner(shadow, 8)
	local shadowScale = Instance.new("UIScale")
	shadowScale.Parent = shadow

	local off = SHADOW
	local function sync()
		shadow.AnchorPoint = b.AnchorPoint
		shadow.Size = b.Size
		shadow.Position = b.Position + UDim2.fromOffset(off.X, off.Y)
		shadow.Rotation = b.Rotation
		shadow.Visible = b.Visible
		lbl.Text = b.Text
	end
	b.ChildAdded:Connect(function(c)
		if c:IsA("UISizeConstraint") or c:IsA("UIAspectRatioConstraint") then
			c:Clone().Parent = shadow
		end
	end)
	for _, prop in { "Position", "Size", "AnchorPoint", "Visible", "Text", "Rotation" } do
		b:GetPropertyChangedSignal(prop):Connect(sync)
	end
	sync()
	shadow.Parent = parent
	b.Parent = parent

	local state = { role = role, dim = false, grad = grad, shadow = shadow, st = st, lbl = lbl, scale = scale, shadowScale = shadowScale }
	slabs[b] = state
	Style.setRole(b, role)

	local function to(s, rot, shadowOff, t, style)
		local info = TweenInfo.new(t, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		TweenService:Create(scale, info, { Scale = s }):Play()
		TweenService:Create(shadowScale, info, { Scale = s }):Play()
		off = shadowOff
		if Style.reduced() then -- read live: the setting can change after the slab is built
			sync()
			return
		end
		TweenService:Create(b, info, { Rotation = rot }):Play()
		TweenService:Create(shadow, info, { Position = b.Position + UDim2.fromOffset(shadowOff.X, shadowOff.Y) }):Play()
	end
	local hover, down = false, false
	b.MouseEnter:Connect(function()
		hover = true
		if not down then
			to(1.06, -2.5, SHADOW_HOVER, 0.12)
		end
	end)
	b.MouseLeave:Connect(function()
		hover = false
		if not down then
			to(1, 0, SHADOW, 0.14)
		end
	end)
	b.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			down = true
			to(0.92, 0, Vector2.new(0, 2), 0.06)
		end
	end)
	b.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			down = false
			if hover then
				to(1.06, -2.5, SHADOW_HOVER, 0.22, Enum.EasingStyle.Back)
			else
				to(1, 0, SHADOW, 0.22, Enum.EasingStyle.Back)
			end
		end
	end)
	b.Destroying:Connect(function()
		shadow:Destroy()
	end)
	return b
end

function Style.setRole(b, role)
	local s = slabs[b]
	if not s then
		return
	end
	s.role = role
	local c = Style.ROLES[role] or Style.ROLES.neutral
	s.grad.Color = ColorSequence.new(c[1], c[2])
	local dark = role == "done"
	s.lbl.TextColor3 = dark and Style.INK or Style.WHITE
	local ls = s.lbl:FindFirstChildOfClass("UIStroke")
	if ls then
		ls.Enabled = not dark
	end
end

-- Dimmed slabs stay tappable (abilities after lock) but read as inactive.
function Style.setDim(b, dim)
	local s = slabs[b]
	if not s or s.dim == dim then
		return
	end
	s.dim = dim
	b:SetAttribute("Dim", dim) -- Sfx skips the click on dimmed buttons
	b.BackgroundTransparency = dim and 0.45 or 0
	s.shadow.BackgroundTransparency = dim and 0.85 or 0.55
	s.lbl.TextTransparency = dim and 0.3 or 0
end

-- Square icon tile for the side rails: emoji icon, caption, optional red badge.
function Style.tile(parent, icon, caption, role, props)
	local b = Style.slab(parent, "", role, props)
	local s = slabs[b]
	s.lbl.Visible = false
	local ic = Style.label(b, {
		Name = "Icon",
		Active = false,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.06),
		Size = UDim2.fromScale(0.78, 0.6),
		Text = icon,
		ZIndex = b.ZIndex,
	}, { stroke = 0 })
	ic.Font = Enum.Font.SourceSans
	Style.label(b, {
		Name = "Caption",
		Active = false,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 0.95),
		Size = UDim2.fromScale(0.92, 0.28),
		Text = caption,
		ZIndex = b.ZIndex,
	}, { stroke = 3 })
	local badge = Instance.new("TextLabel")
	badge.Name = "Badge"
	badge.AnchorPoint = Vector2.new(0.5, 0.5)
	badge.Position = UDim2.new(1, -4, 0, 4)
	badge.Size = UDim2.fromOffset(30, 30)
	badge.BackgroundColor3 = Style.RED
	badge.Font = Style.FONT
	badge.TextScaled = true
	badge.TextColor3 = Style.WHITE
	badge.Visible = false
	badge.ZIndex = b.ZIndex + 1
	Style.corner(badge, 8)
	Style.stroke(badge, 2.5)
	badge.Parent = b
	return b
end

function Style.setBadge(b, n)
	local badge = b:FindFirstChild("Badge")
	if badge then
		badge.Visible = n ~= nil and n ~= 0 and n ~= ""
		badge.Text = tostring(n or "")
	end
end

-- Dark translucent body with a crisp outline (refs: panel bodies over a blurred world).
function Style.panel(parent, props, radius)
	local f = Instance.new("Frame")
	f.BackgroundColor3 = Style.DUSK
	f.BackgroundTransparency = 0.22
	f.BorderSizePixel = 0
	apply(f, props)
	Style.corner(f, radius or 8)
	Style.stroke(f, 3)
	f.Parent = parent
	return f
end

-- Raised stud pattern for coloured headers (classic Roblox studs, drawn with frames).
function Style.studs(parent, zindex)
	local box = Instance.new("Frame")
	box.Name = "Studs"
	box.BackgroundTransparency = 1
	box.ClipsDescendants = true
	box.Size = UDim2.fromScale(1, 1)
	box.ZIndex = zindex or parent.ZIndex
	box.Active = false
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(14, 14)
	grid.CellPadding = UDim2.fromOffset(8, 8)
	grid.Parent = box
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 5)
	pad.PaddingTop = UDim.new(0, 5)
	pad.Parent = box
	for _ = 1, 160 do
		local s = Instance.new("Frame")
		s.BackgroundColor3 = Style.WHITE
		s.BackgroundTransparency = 0.86
		s.BorderSizePixel = 0
		s.ZIndex = box.ZIndex
		s.Active = false
		Style.corner(s, 4)
		s.Parent = box
	end
	box.Parent = parent
	return box
end

-- Window: studded coloured header with a big title and a square red X, dark body below.
-- Returns panel, body, close.
function Style.window(parent, title, role, props)
	local panel = Style.panel(parent, props, 14)
	panel.BackgroundTransparency = 0 -- opaque: windows sit over HUD buttons that would show through
	panel.BackgroundColor3 = Style.WHITE -- the gradient below gives the body its colour
	panel:FindFirstChildOfClass("UIStroke").Thickness = 4
	local c = Style.ROLES[role] or Style.ROLES.danger
	-- Solid dusk body, faintly tinted with the window's colour at the top.
	local bodyWash = Instance.new("UIGradient")
	bodyWash.Name = "BodyWash"
	bodyWash.Rotation = 90
	bodyWash.Color = ColorSequence.new(c[3]:Lerp(Style.DUSK_HI, 0.7), Style.DUSK)
	bodyWash.Parent = panel
	local header = Instance.new("Frame")
	header.Name = "Header"
	header.Size = UDim2.new(1, 0, 0, 74)
	header.BackgroundColor3 = Style.WHITE
	header.BorderSizePixel = 0
	header.ZIndex = panel.ZIndex + 1
	Style.corner(header, 14)
	Style.stroke(header, 3)
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(c[1], c[2])
	g.Parent = header
	header.Parent = panel
	Style.studs(header, header.ZIndex)
	Style.label(header, {
		Name = "Title",
		Position = UDim2.new(0, 22, 0, 10),
		Size = UDim2.new(0.6, 0, 1, -20),
		Text = title,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = header.ZIndex + 1,
	}, { stroke = 3.5 })
	local close = Style.slab(header, "X", "danger", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, -2),
		Size = UDim2.fromOffset(54, 54),
		ZIndex = header.ZIndex + 2,
	})
	-- Phones draw windows at UIScale 0.6: grow the X so it stays at least 44 px on screen.
	close:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		local scale = close.AbsoluteSize.X / close.Size.X.Offset
		local want = scale > 0 and math.max(54, math.ceil(44 / scale)) or 54
		if want ~= close.Size.X.Offset then
			close.Size = UDim2.fromOffset(want, want)
		end
	end)
	local body = Instance.new("Frame")
	body.Name = "Body"
	body.BackgroundTransparency = 1
	body.Position = UDim2.new(0, 14, 0, 86)
	body.Size = UDim2.new(1, -28, 1, -100)
	body.ZIndex = panel.ZIndex + 1
	body.Parent = panel
	return panel, body, close
end

-- Blur the world behind open windows. Counted so two windows don't fight.
local blurCount = 0
function Style.blur(on)
	blurCount = math.max(0, blurCount + (on and 1 or -1))
	local b = Lighting:FindFirstChild("UIBlur")
	if not b then
		b = Instance.new("BlurEffect")
		b.Name = "UIBlur"
		b.Size = 0
		b.Parent = Lighting
	end
	TweenService:Create(b, TweenInfo.new(0.18), { Size = blurCount > 0 and 14 or 0 }):Play()
end

-- Pop a window open (scale from 0.85 with a bounce). to: resting scale (a fit-to-screen scale), default 1.
function Style.popIn(gui, to)
	to = to or 1
	local sc = gui:FindFirstChildOfClass("UIScale")
	if not sc then
		sc = Instance.new("UIScale")
		sc.Parent = gui
	end
	if Style.reduced() then
		sc.Scale = to
		return
	end
	sc.Scale = 0.85 * to
	TweenService:Create(sc, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = to }):Play()
end

-- Looping CTA pulse; returns stop().
function Style.pulse(gui)
	local sc = gui:FindFirstChildOfClass("UIScale")
	if not sc or Style.reduced() then
		return function() end
	end
	local alive = true
	task.spawn(function()
		local t0 = os.clock()
		while alive and gui.Parent do
			if gui.Visible and gui.GuiState ~= Enum.GuiState.Press and gui.GuiState ~= Enum.GuiState.Hover then
				sc.Scale = 1 + 0.03 + 0.03 * math.sin((os.clock() - t0) * math.pi / 0.6)
				local st = slabs[gui]
				if st then
					st.shadowScale.Scale = sc.Scale
				end
			end
			RunService.RenderStepped:Wait()
		end
	end)
	return function()
		alive = false
	end
end

-- Streak flame life: little embers drift up off a flame (any GuiObject) and fade. Engine tweens on loop, so
-- no per-frame Lua. flicker = true also breathes and sways the flame (needs nothing else running it).
-- Reduced motion (read when built): none of it.
local EMBERS = { hex("FFE94A"), hex("FFB13B"), hex("FF7A00") }
function Style.flameLife(flame, count, flicker)
	if Style.reduced() then
		return
	end
	local rng = Random.new()
	for _ = 1, count or 4 do
		local e = Instance.new("Frame")
		e.Active = false
		e.BorderSizePixel = 0
		e.BackgroundColor3 = EMBERS[rng:NextInteger(1, #EMBERS)]
		e.AnchorPoint = Vector2.new(0.5, 0.5)
		local x = rng:NextNumber(0.32, 0.68)
		local size = rng:NextNumber(0.06, 0.1)
		e.Size = UDim2.fromScale(size, size)
		e.Position = UDim2.fromScale(x, 0.35) -- the upper flame, so they show against the background
		e.ZIndex = flame.ZIndex + 1
		Style.corner(e).CornerRadius = UDim.new(0.5, 0)
		e.Parent = flame
		local info = TweenInfo.new(rng:NextNumber(0.9, 1.5), Enum.EasingStyle.Quad, Enum.EasingDirection.Out, -1, false, rng:NextNumber(0.1, 0.9))
		TweenService:Create(e, info, {
			Position = UDim2.fromScale(x + rng:NextNumber(-0.18, 0.18), -0.2),
			Size = UDim2.fromScale(size * 0.3, size * 0.3),
			BackgroundTransparency = 1,
		}):Play()
	end
	if flicker then
		local sc = flame:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
		sc.Parent = flame
		TweenService:Create(sc, TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Scale = 1.06 }):Play()
		flame.Rotation = -4
		TweenService:Create(flame, TweenInfo.new(1.3, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Rotation = 4 }):Play()
	end
end

----------------------------------------------------------------- screen moments
local announceToken = 0
-- kind: "win" (gold), "lose" (red), "perfect" (rainbow), "info" (white)
function Style.announce(gui, text, kind, hold)
	announceToken += 1
	local my = announceToken
	local old = gui:FindFirstChild("Announce")
	if old then
		old:Destroy()
	end
	local lbl = Style.label(gui, {
		Name = "Announce",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.38),
		Size = UDim2.fromScale(0.8, 0.14),
		Text = text,
		ZIndex = 40,
	}, { font = Enum.Font.LuckiestGuy, stroke = 5 })
	local lim = Instance.new("UISizeConstraint")
	lim.MaxSize = Vector2.new(900, 130)
	lim.Parent = lbl
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	if kind == "lose" then
		g.Color = ColorSequence.new(hex("FF9AAE"), hex("E0142E"))
	elseif kind == "info" then
		g.Color = ColorSequence.new(Style.WHITE, hex("E4E4EC"))
	elseif kind == "perfect" then
		g.Rotation = 0
		g.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, hex("FF5E7E")),
			ColorSequenceKeypoint.new(0.25, hex("FFD23A")),
			ColorSequenceKeypoint.new(0.5, hex("7CF24E")),
			ColorSequenceKeypoint.new(0.75, hex("4FC0FF")),
			ColorSequenceKeypoint.new(1, hex("C77DFF")),
		})
	else
		g.Color = ColorSequence.new(hex("FFE94A"), hex("FF8A00"))
	end
	g.Parent = lbl
	local sc = Instance.new("UIScale")
	sc.Parent = lbl
	hold = hold or 1
	if Style.reduced() then
		sc.Scale = 1
	else
		sc.Scale = 0
		lbl.Rotation = -6
		TweenService:Create(sc, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.15 }):Play()
		TweenService:Create(lbl, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Rotation = 0 }):Play()
		task.delay(0.2, function()
			if sc.Parent then
				TweenService:Create(sc, TweenInfo.new(0.12), { Scale = 1 }):Play()
			end
		end)
		if kind == "perfect" then
			task.spawn(function()
				local t0 = os.clock()
				while lbl.Parent do
					g.Offset = Vector2.new(math.sin((os.clock() - t0) * 4) * 0.3, 0)
					RunService.RenderStepped:Wait()
				end
			end)
		end
	end
	task.delay(0.3 + hold, function()
		if announceToken ~= my or not lbl.Parent then
			return
		end
		local info = TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		local drift = kind == "lose" and 0.04 or -0.05
		TweenService:Create(lbl, info, { TextTransparency = 1, Position = UDim2.fromScale(0.5, 0.38 + drift) }):Play()
		local s = lbl:FindFirstChildOfClass("UIStroke")
		if s then
			TweenService:Create(s, info, { Transparency = 1 }):Play()
		end
		task.wait(0.32)
		lbl:Destroy()
	end)
end

-- Full-screen flash. Reduced flashes: a faint tint that fades slowly instead.
function Style.flash(gui, color, alpha)
	local calm = Style.reducedFlashes()
	local f = Instance.new("Frame")
	f.BackgroundColor3 = color or Style.WHITE
	f.BackgroundTransparency = calm and math.max(alpha or 0.35, 0.88) or (alpha or 0.35)
	f.BorderSizePixel = 0
	f.Size = UDim2.fromScale(1, 1)
	f.ZIndex = 35
	f.Active = false
	f.Parent = gui
	local t = TweenService:Create(f, TweenInfo.new(calm and 0.6 or 0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 })
	t.Completed:Once(function()
		f:Destroy()
	end)
	t:Play()
end

local CONFETTI = { "FF5E7E", "FFD23A", "7CF24E", "4FC0FF", "C77DFF", "FF8A00" }
function Style.confetti(gui, n)
	if Style.reduced() then
		return
	end
	n = n or 70
	local rng = Random.new()
	for _ = 1, n do
		local p = Instance.new("Frame")
		p.BorderSizePixel = 0
		p.Active = false
		p.BackgroundColor3 = hex(CONFETTI[rng:NextInteger(1, #CONFETTI)])
		p.Size = UDim2.fromOffset(rng:NextInteger(8, 14), rng:NextInteger(14, 22))
		p.AnchorPoint = Vector2.new(0.5, 0.5)
		local x = rng:NextNumber(0.05, 0.95)
		p.Position = UDim2.fromScale(x, rng:NextNumber(-0.15, -0.02))
		p.Rotation = rng:NextInteger(0, 360)
		p.ZIndex = 36
		p.Parent = gui
		local dur = rng:NextNumber(1.4, 2.4)
		local t = TweenService:Create(p, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Position = UDim2.fromScale(x + rng:NextNumber(-0.12, 0.12), 1.1),
			Rotation = p.Rotation + rng:NextInteger(-540, 540),
		})
		t.Completed:Once(function()
			p:Destroy()
		end)
		task.delay(rng:NextNumber(0, 0.35), function()
			t:Play()
		end)
	end
end

-- Small camera shake for a Scriptable camera; restores the base CFrame.
function Style.shake(camera, amount, dur)
	if Style.reduced() or camera.CameraType ~= Enum.CameraType.Scriptable then
		return
	end
	local base = camera.CFrame
	local t0 = os.clock()
	task.spawn(function()
		while os.clock() - t0 < dur do
			local k = 1 - (os.clock() - t0) / dur
			local r = Random.new()
			camera.CFrame = base * CFrame.new(r:NextNumber(-1, 1) * amount * k, r:NextNumber(-1, 1) * amount * k, 0)
			RunService.RenderStepped:Wait()
		end
		if camera.CameraType == Enum.CameraType.Scriptable then
			camera.CFrame = base
		end
	end)
end

-- Cash format: 1850 -> "$1,850"; 125000 -> "$125K"; 1250000 -> "$1.25M".
function Style.cash(n)
	n = math.floor(n or 0)
	if n >= 1000000 then
		return "$" .. ("%.2f"):format(n / 1000000):gsub("%.?0+$", "") .. "M"
	end
	if n >= 100000 then
		return (("$%.1fK"):format(n / 1000):gsub("%.0K", "K"))
	end
	local s = tostring(n):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
	return "$" .. s
end

return Style
