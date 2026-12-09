-- Pour or Lose! client: lobby button, table camera, HUD, hold-to-pour, reveal.
-- Renders only what the server sends. Your own draft is shown locally; the opponent's never arrives.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Catalog = require(ReplicatedStorage.Shared:WaitForChild("Catalog"))
local net = ReplicatedStorage:WaitForChild("PourNet")
local ToServer = net:WaitForChild("ToServer")
local ToClient = net:WaitForChild("ToClient")
local tablesFolder = workspace:WaitForChild("PourWorld"):WaitForChild("Tables")

local Style = require(ReplicatedStorage.Shared:WaitForChild("Style"))
local Rules = require(ReplicatedStorage.Shared:WaitForChild("Rules"))
local VM = require(script.Parent:WaitForChild("ViewModel"))
local PrizeRoll = require(script.Parent:WaitForChild("PrizeRoll"))
local StreakPopup = require(script.Parent:WaitForChild("StreakSaverPopup"))
local Sfx = require(script.Parent:WaitForChild("Sfx"))
local Guide = require(script.Parent:WaitForChild("Guide"))
local Device = require(script.Parent:WaitForChild("Device"))
local INK = Style.INK
local GOLD = Style.GOLD
local GREEN = Style.GREEN

local function now()
	return workspace:GetServerTimeNow()
end

----------------------------------------------------------------- UI kit (docs/style-guide.md)
local gui = Instance.new("ScreenGui")
gui.Name = "PourHud"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets -- keep clear of the Roblox top bar buttons
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

local function text(parent, props, opts)
	return Style.label(parent, props, opts)
end
local function button(parent, label, role, props)
	return Style.slab(parent, label, role, props)
end

-- Lobby
local quickPlay = button(gui, "QUICK PLAY", "go", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -22),
	Size = UDim2.new(0.34, 0, 0, 84),
})
local qpLimit = Instance.new("UISizeConstraint")
qpLimit.MinSize = Vector2.new(220, 64)
qpLimit.MaxSize = Vector2.new(420, 90)
qpLimit.Parent = quickPlay
-- Phones: a wider, slightly shorter button closer to the bottom edge, under the thumbs.
local function layoutLobby()
	local mobile = Device.kind() == "mobile"
	quickPlay.Position = UDim2.new(0.5, 0, 1, mobile and -10 or -22)
	quickPlay.Size = UDim2.new(mobile and 0.42 or 0.34, 0, 0, mobile and 68 or 84)
	qpLimit.MinSize = Vector2.new(mobile and 240 or 220, mobile and 56 or 64)
end
layoutLobby()
player:GetAttributeChangedSignal("ForceDevice"):Connect(layoutLobby)
Style.pulse(quickPlay)

-- Hint toast: a dark pill that pops in mid-screen and fades away.
local toastPill = Style.panel(gui, {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0.56, 0),
	Size = UDim2.fromOffset(0, 46),
	AutomaticSize = Enum.AutomaticSize.X,
	Visible = false,
	ZIndex = 20,
}, 23)
local toastPad = Instance.new("UIPadding")
toastPad.PaddingLeft = UDim.new(0, 22)
toastPad.PaddingRight = UDim.new(0, 22)
toastPad.Parent = toastPill
local toastScale = Instance.new("UIScale")
toastScale.Parent = toastPill
local toast = text(toastPill, {
	Size = UDim2.fromOffset(0, 46),
	AutomaticSize = Enum.AutomaticSize.XY,
	TextScaled = false,
	TextWrapped = true,
	TextSize = 22,
	ZIndex = 21,
}, { stroke = 3 })
toastPill.AutomaticSize = Enum.AutomaticSize.XY
-- Long hints wrap instead of running off a phone screen.
local toastMax = Instance.new("UISizeConstraint")
toastMax.Parent = toast
local function fitToast()
	local cam = workspace.CurrentCamera
	toastMax.MaxSize = Vector2.new(math.max(200, (cam and cam.ViewportSize.X or 800) * 0.85 - 44), math.huge)
end
fitToast()
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fitToast)
end
local toastToken = 0
-- high: sit above the cup (first-person pour view) instead of on it.
local function showToast(msg, secs, high)
	toastToken += 1
	local my = toastToken
	toast.Text = msg
	toastPill.Position = high and UDim2.new(0.5, 0, 0.36, 0) or UDim2.new(0.5, 0, 0.56, 0)
	toastPill.Visible = true
	if not Style.reduced() then
		toastScale.Scale = 0.8
		TweenService:Create(toastScale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
	task.delay(secs or 2.5, function()
		if toastToken == my then
			toastPill.Visible = false
		end
	end)
end

-- Match HUD
local hud = Instance.new("Frame")
hud.Name = "Match"
hud.BackgroundTransparency = 1
hud.Size = UDim2.fromScale(1, 1)
hud.Visible = false
hud.Parent = gui

-- Top HUD ("juice tickets": docs/hud-case-study.md, art sheet6a_hud_mockup): one drink plate per
-- player with five round cups, a gold stopwatch medallion between them and a ROUND ribbon under it.
-- Seat 2 sits on the screen's left (tables face the camera rotated), so plate 2 is the left one.
local SUB_FONT = Enum.Font.BuilderSansExtraBold
local CARTOON = Enum.Font.LuckiestGuy
local CREAM = Color3.fromHex("FFF6DC")
local RIBBON_RED = Color3.fromHex("FF4A5A")
local HUD_W, HUD_H, PLATE_W, PLATE_H, PLATE_Y, MED = 700, 196, 310, 96, 30, 136
local CUP, LIQ_LOW = 36, 1 - 437 / 512 -- cup liquid art spans y 126..437 of its 512 px frame
local topBar = Instance.new("Frame")
topBar.Name = "TopBar"
topBar.BackgroundTransparency = 1
topBar.AnchorPoint = Vector2.new(0.5, 0)
topBar.Position = UDim2.new(0.5, 0, 0, 6)
topBar.Size = UDim2.fromOffset(HUD_W, HUD_H)
topBar.Parent = hud
local topScale = Instance.new("UIScale")
topScale.Parent = topBar

local function img(parent, id, props)
	local i = Instance.new("ImageLabel")
	i.BackgroundTransparency = 1
	i.Image = id
	i.ScaleType = Enum.ScaleType.Fit
	for k, v in props do
		(i :: any)[k] = v
	end
	i.Parent = parent
	return i
end
local function popScale(obj, from)
	if Style.reduced() then
		return
	end
	local sc = obj:FindFirstChildOfClass("UIScale")
	if not sc then
		sc = Instance.new("UIScale")
		sc.Parent = obj
	end
	sc.Scale = from
	TweenService:Create(sc, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

local plates = {}
for side = 1, 2 do
	local onLeft = side == 2
	local p = { cups = {} }
	local holder = Instance.new("Frame")
	holder.Name = "Plate" .. side
	holder.BackgroundTransparency = 1
	holder.Position = UDim2.fromOffset(onLeft and 0 or HUD_W - PLATE_W, PLATE_Y)
	holder.Size = UDim2.fromOffset(PLATE_W, PLATE_H)
	holder.ZIndex = 1
	holder.Parent = topBar
	-- Bottle left: a small chip hanging under the plate, away from the ribbon.
	local chip = Style.panel(holder, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(onLeft and 0.45 or 0.55, 0, 1, -6),
		Size = UDim2.fromOffset(164, 36),
		BackgroundTransparency = 0.1,
		ZIndex = 1,
	}, 17)
	p.bottle = text(chip, {
		Position = UDim2.fromOffset(0, 6),
		Size = UDim2.new(1, 0, 1, -6),
		TextScaled = false,
		TextSize = 24,
		Text = "BOTTLE 100%",
		TextColor3 = GOLD,
	}, { stroke = 2.5 })
	local shadow = Instance.new("Frame")
	shadow.BackgroundColor3 = Style.INK
	shadow.BackgroundTransparency = 0.55
	shadow.BorderSizePixel = 0
	shadow.Position = UDim2.fromOffset(0, 6)
	shadow.Size = UDim2.fromScale(1, 1)
	shadow.ZIndex = 2
	Style.corner(shadow, 22)
	shadow.Parent = holder
	local face = Instance.new("Frame")
	face.BackgroundColor3 = Style.WHITE
	face.BorderSizePixel = 0
	face.Size = UDim2.fromScale(1, 1)
	face.ZIndex = 3
	Style.corner(face, 22)
	p.edge = Style.stroke(face, 3.5) -- turns gold on the leader's plate
	face.Parent = holder
	p.grad = Instance.new("UIGradient")
	p.grad.Rotation = 90
	p.grad.Parent = face
	local rim = Instance.new("Frame")
	rim.BackgroundTransparency = 1
	rim.Position = UDim2.fromOffset(5, 5)
	rim.Size = UDim2.new(1, -10, 1, -10)
	Style.corner(rim, 17)
	p.rim = Style.stroke(rim, 3, Style.WHITE)
	rim.Parent = face
	local gloss = Instance.new("Frame")
	gloss.BackgroundColor3 = Style.WHITE
	gloss.BackgroundTransparency = 0.8
	gloss.BorderSizePixel = 0
	gloss.Position = UDim2.fromOffset(12, 8)
	gloss.Size = UDim2.new(1, -24, 0.3, 0)
	Style.corner(gloss, 12)
	gloss.Parent = face
	-- Content starts after the medallion on the right plate; the left plate's cups end under it.
	local x0 = onLeft and 0 or 28
	p.x0 = x0
	p.icon = img(holder, "", { Position = UDim2.fromOffset(x0 - 8, 2), Size = UDim2.fromOffset(90, 90), ZIndex = 4 })
	-- Fixed size: TextScaled plus truncation cut names to ~6 letters ("SQUIDG..."). 26 x the 0.6 phone floor = 16 px.
	p.name = text(holder, {
		Position = UDim2.fromOffset(x0 + 84, 10),
		Size = UDim2.fromOffset(188, 38),
		TextScaled = false,
		TextSize = 26,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextColor3 = CREAM,
		ZIndex = 6, -- over the pour stream, which passes behind the name
	}, { font = CARTOON, stroke = 3 })
	for k = 1, Config.WIN_TARGET do
		local cup = img(holder, Catalog.ICONS.cupEmpty, {
			AnchorPoint = Vector2.new(0.5, 0.5), -- scales about its centre in the pour
			Position = UDim2.fromOffset(x0 + 84 + (k - 1) * (CUP + 2) + CUP / 2, 52 + CUP / 2),
			Size = UDim2.fromOffset(CUP, CUP),
			ZIndex = 4,
		})
		local clip = Instance.new("Frame")
		clip.BackgroundTransparency = 1
		clip.ClipsDescendants = true
		clip.AnchorPoint = Vector2.new(0, 1)
		clip.Position = UDim2.fromScale(0, 1)
		clip.Size = UDim2.fromScale(1, LIQ_LOW)
		clip.Parent = cup
		local liquid = img(clip, Catalog.ICONS.cupLiquid, {
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0, 1),
			Size = UDim2.fromOffset(CUP, CUP),
		})
		p.cups[k] = { img = cup, clip = clip, liquid = liquid, won = false }
	end
	-- Locked-in stamp sits on the drink icon; the YOU tag sits on the outer top corner of your plate.
	p.check = img(holder, Catalog.ICONS.check, {
		Position = UDim2.fromOffset(x0 + 30, -20),
		Size = UDim2.fromOffset(48, 48),
		ZIndex = 6,
		Visible = false,
	})
	p.youTag = img(holder, Catalog.ICONS.youTag, {
		Position = UDim2.fromOffset(onLeft and 18 or PLATE_W - 98, -50),
		Size = UDim2.fromOffset(80, 80),
		ImageColor3 = GOLD,
		ZIndex = 5,
		Visible = false,
	})
	-- The tag art is a blank bubble: the crown and YOU go on it (pill body spans y 0.26..0.6).
	img(p.youTag, Catalog.ICONS.crown, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.27, 0.43),
		Size = UDim2.fromScale(0.26, 0.26),
	})
	text(p.youTag, {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0.42, 0.44),
		Size = UDim2.fromScale(0.44, 0.24),
		Text = "YOU",
		TextXAlignment = Enum.TextXAlignment.Left,
	}, { font = CARTOON, stroke = 2.5 })
	plates[side] = p
end

-- Stopwatch medallion: the number counts down while a green ring drains clockwise from 12 o'clock.
local med = img(topBar, Catalog.ICONS.medallion, {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0),
	Size = UDim2.fromOffset(MED, MED),
	ZIndex = 4,
})
local RING_D, RING_T, RING_PAD = 60, 8, 10
local RING_R = RING_D / 2 + RING_T / 2 -- the stroke draws outside the circle, so its centre line sits here
local ring = Instance.new("Frame")
ring.BackgroundTransparency = 1
ring.AnchorPoint = Vector2.new(0.5, 0.5)
ring.Position = UDim2.fromScale(0.5, 0.566) -- centre of the medallion's dark face
ring.Size = UDim2.fromOffset(RING_D + 2 * RING_PAD, RING_D + 2 * RING_PAD)
ring.Visible = false
ring.Parent = med
local function roundFrame(parent)
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = f
	f.Parent = parent
	return f
end
-- Faint track under the coloured arc, so the drained part still reads as part of the dial.
local track = roundFrame(ring)
track.BackgroundTransparency = 1
track.Position = UDim2.fromScale(0.5, 0.5)
track.Size = UDim2.fromOffset(RING_D, RING_D)
Style.stroke(track, RING_T, Color3.new(1, 1, 1)).Transparency = 0.86
local halves = {}
for h = 1, 2 do
	local clip = Instance.new("Frame")
	clip.BackgroundTransparency = 1
	clip.ClipsDescendants = true
	clip.Position = UDim2.fromScale(h == 1 and 0.5 or 0, 0)
	clip.Size = UDim2.fromScale(0.5, 1)
	clip.Parent = ring
	local circ = Instance.new("Frame")
	circ.BackgroundTransparency = 1
	circ.Position = UDim2.new(h == 1 and -1 or 0, RING_PAD, 0, RING_PAD)
	circ.Size = UDim2.new(2, -2 * RING_PAD, 1, -2 * RING_PAD)
	local cr = Instance.new("UICorner")
	cr.CornerRadius = UDim.new(0.5, 0)
	cr.Parent = circ
	circ.Parent = clip
	local st = Style.stroke(circ, RING_T, Style.GREEN)
	local g = Instance.new("UIGradient")
	g.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.5, 0),
		NumberSequenceKeypoint.new(0.501, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	g.Parent = st
	halves[h] = { stroke = st, grad = g }
end
-- Round caps hide the gradient's hard cut: one fixed at 12 o'clock, one riding the moving end with a bright core.
local startCap = roundFrame(ring)
startCap.Size = UDim2.fromOffset(RING_T, RING_T)
startCap.Position = UDim2.new(0.5, 0, 0.5, -RING_R)
local headCap = roundFrame(ring)
headCap.Size = UDim2.fromOffset(RING_T + 2, RING_T + 2)
local headCore = roundFrame(headCap)
headCore.Position = UDim2.fromScale(0.5, 0.5)
headCore.Size = UDim2.fromScale(0.45, 0.45)
headCore.BackgroundColor3 = Color3.new(1, 1, 1)
headCore.BackgroundTransparency = 0.1
-- Green while there is time, fading through gold to red over the last half.
local function ringColor(frac)
	if frac >= 0.5 then
		return Style.GREEN
	elseif frac >= 0.25 then
		return Style.GOLD:Lerp(Style.GREEN, (frac - 0.25) / 0.25)
	end
	return Style.RED:Lerp(Style.GOLD, frac / 0.25)
end
-- Each half shows the arc that is still left: the right half covers 0..180 degrees, the left 180..360.
local function setRing(frac)
	frac = math.clamp(frac, 0, 1)
	halves[1].grad.Rotation = math.min(frac, 0.5) * 360
	halves[2].grad.Rotation = 180 + math.clamp(frac - 0.5, 0, 0.5) * 360
	local col = ringColor(frac)
	for _, half in halves do
		half.stroke.Color = col
	end
	startCap.BackgroundColor3 = col
	headCap.BackgroundColor3 = col
	startCap.Visible = frac > 0
	headCap.Visible = frac > 0
	local a = frac * 2 * math.pi
	headCap.Position = UDim2.new(0.5, math.sin(a) * RING_R, 0.5, -math.cos(a) * RING_R)
end
local timerText = text(med, {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.566),
	Size = UDim2.fromOffset(62, 56),
	TextColor3 = CREAM,
	ZIndex = 2,
}, { font = CARTOON, stroke = 3.5 })
timerText:GetPropertyChangedSignal("Text"):Connect(function()
	if timerText.Text == "" then
		timerText.Text = "VS" -- no clock outside Choosing
		return
	end
	local n = tonumber(timerText.Text)
	local hurry = n ~= nil and n <= 3
	ring.Visible = n ~= nil
	timerText.TextColor3 = hurry and Style.RED:Lerp(Color3.new(1, 1, 1), 0.25) or CREAM
	if n then
		popScale(med, hurry and 1.16 or 1.06)
	end
end)
timerText.Text = "VS"

local ribbon = img(topBar, Catalog.ICONS.ribbon, {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromOffset(HUD_W / 2, 142),
	Size = UDim2.fromOffset(196, 196),
	ImageColor3 = RIBBON_RED,
	ZIndex = 5,
})
local ribbonText = text(ribbon, {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.47),
	Size = UDim2.fromScale(0.6, 0.19),
	TextColor3 = CREAM,
	Text = "ROUND 1",
}, { font = CARTOON, stroke = 3 })

local function setBottles(bottle)
	for side = 1, 2 do
		plates[side].bottle.Text = ("BOTTLE %d%%"):format(bottle[side] or Config.BOTTLE)
	end
end

-- Round win pour (about 1.3 s). Staging: the winning cup grows to 2x and lifts so the fill reads;
-- anticipation and overshoot via Back easing; the plate's drink glass flies over at full size, tips
-- in, one clean stream drops while the cup fills, then the stream cuts, the glass flies home and the
-- cup settles back with a bounce. The plate rises above the medallion while it pours.
local POUR = {
	grow = TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
	fly = TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
	tip = TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
	stream = TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
	fill = TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut),
	untip = TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
	home = TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut),
	settle = TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
}
local POUR_SCALE, POUR_LIFT = 2, 10
local function pourInto(p, k, color)
	local cup = p.cups[k]
	local holder = cup.img.Parent
	local rest = cup.img.Position
	local cx = rest.X.Offset
	local cy = rest.Y.Offset - POUR_LIFT
	local home = UDim2.fromOffset(p.x0 + 37, 47) -- centre of the plate's drink icon
	local sc = cup.img:FindFirstChildOfClass("UIScale")
	if not sc then
		sc = Instance.new("UIScale")
		sc.Parent = cup.img
	end
	holder.ZIndex = 6
	cup.img.ZIndex = 8
	cup.clip.Size = UDim2.fromScale(1, LIQ_LOW)
	TweenService:Create(sc, POUR.grow, { Scale = POUR_SCALE }):Play()
	TweenService:Create(cup.img, POUR.grow, { Position = UDim2.fromOffset(cx, cy) }):Play()

	-- The glass flies in from the icon and parks up-left of the cup; tipped 70 degrees its lip sits
	-- over the cup's centre. Lip = the v2 glass's right rim corner, (378, 110) in its 512 frame:
	-- at 96 px that is (+23, -27) from the centre, which turns to (+33, +12) at 70 degrees.
	local glass = img(holder, p.icon.Image, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = home,
		Size = UDim2.fromOffset(90, 90),
		Rotation = -8,
		ZIndex = 10,
	})
	p.icon.ImageTransparency = 1
	local top = cy - CUP * POUR_SCALE / 2 -- rim of the grown cup
	TweenService:Create(glass, POUR.fly, { Position = UDim2.fromOffset(cx - 33, top - 18), Size = UDim2.fromOffset(96, 96) }):Play()

	local stream = Instance.new("Frame")
	stream.AnchorPoint = Vector2.new(0.5, 0)
	stream.Position = UDim2.fromOffset(cx, top - 6)
	stream.Size = UDim2.fromOffset(11, 0)
	stream.BackgroundColor3 = color:Lerp(Style.WHITE, 0.12)
	stream.BorderSizePixel = 0
	stream.ZIndex = 9
	local cr = Instance.new("UICorner")
	cr.CornerRadius = UDim.new(0.5, 0)
	cr.Parent = stream
	Style.stroke(stream, 2.5)
	local fall = math.floor(CUP * POUR_SCALE * 0.78) -- lip down to the cup's low liquid line

	task.delay(0.24, function()
		TweenService:Create(glass, POUR.tip, { Rotation = 70 }):Play()
	end)
	task.delay(0.34, function()
		stream.Parent = holder
		TweenService:Create(stream, POUR.stream, { Size = UDim2.fromOffset(11, fall) }):Play()
		TweenService:Create(cup.clip, POUR.fill, { Size = UDim2.fromScale(1, 1) }):Play()
	end)
	task.delay(0.86, function()
		-- Cut off from the top so the last of the juice falls in.
		stream.AnchorPoint = Vector2.new(0.5, 1)
		stream.Position = UDim2.fromOffset(cx, top - 6 + fall)
		local cut = TweenService:Create(stream, POUR.stream, { Size = UDim2.fromOffset(11, 0) })
		cut.Completed:Connect(function()
			stream:Destroy()
		end)
		cut:Play()
		TweenService:Create(glass, POUR.untip, { Rotation = 0 }):Play()
	end)
	task.delay(1.0, function()
		local back = TweenService:Create(glass, POUR.home, { Position = home, Size = UDim2.fromOffset(90, 90) })
		back.Completed:Connect(function()
			p.icon.ImageTransparency = 0
			glass:Destroy()
		end)
		back:Play()
		TweenService:Create(sc, POUR.settle, { Scale = 1 }):Play()
		local settle = TweenService:Create(cup.img, POUR.settle, { Position = rest })
		settle.Completed:Connect(function()
			cup.img.ZIndex = 4
			holder.ZIndex = 1
		end)
		settle:Play()
	end)
end

-- Plate colours follow each drink; a round win fills the next cup bottom-up and pops it.
local function setScore(score, drinks)
	for side = 1, 2 do
		local p = plates[side]
		local id = drinks and drinks[side] or "water"
		local c = Catalog.color(id)
		p.grad.Color = ColorSequence.new(c:Lerp(Style.WHITE, 0.22), c:Lerp(Style.INK, 0.28))
		p.icon.Image = Catalog.byId[id] and Catalog.byId[id].icon or ""
		-- Gold edge on the leader's plate; set here, so it waits for the reveal like the cups.
		local leads = score[side] > score[3 - side]
		p.edge.Color = leads and GOLD or Style.INK
		p.edge.Thickness = leads and 5 or 3.5
		for k, cup in p.cups do
			cup.liquid.ImageColor3 = c
			local won = k <= score[side]
			if won ~= cup.won then
				cup.won = won
				if won and k == score[side] and not Style.reduced() then
					pourInto(p, k, c)
				else
					cup.clip.Size = UDim2.fromScale(1, won and 1 or LIQ_LOW)
				end
			end
		end
	end
end

-- Status pill under the top HUD (match point, last call, practice): sizes to its text and pops.
local statusPill = Style.panel(hud, {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 206),
	Size = UDim2.fromOffset(0, 36),
	AutomaticSize = Enum.AutomaticSize.X,
	Visible = false,
}, 18)
local statusPad = Instance.new("UIPadding")
statusPad.PaddingLeft = UDim.new(0, 18)
statusPad.PaddingRight = UDim.new(0, 18)
statusPad.Parent = statusPill
local statusScale = Instance.new("UIScale")
statusScale.Parent = statusPill
local statusText = text(statusPill, {
	Size = UDim2.fromOffset(0, 36),
	AutomaticSize = Enum.AutomaticSize.X,
	TextScaled = false,
	TextSize = 20,
}, { stroke = 2.5 })
statusText:GetPropertyChangedSignal("Text"):Connect(function()
	statusPill.Visible = statusText.Text ~= ""
	if statusPill.Visible and not Style.reduced() then
		statusScale.Scale = 0.85
		TweenService:Create(statusScale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
end)

local pourViewHud = false -- first-person pour view: clear the middle of the screen (applyLayout)
local applyLayout -- device layouts, defined once every HUD piece exists

local leaveBtn = button(hud, "LEAVE", "danger", {
	Position = UDim2.new(0, 12, 0, 12),
	Size = UDim2.new(0, 110, 0, 46),
})

-- Pour controls (bottom safe area)
local controls = Instance.new("Frame")
controls.BackgroundTransparency = 1
controls.AnchorPoint = Vector2.new(0.5, 1)
controls.Position = UDim2.new(0.5, 0, 1, -20)
controls.Size = UDim2.new(0.9, 0, 0, 150)
controls.Visible = false
controls.Parent = hud
-- Cup readout on its own dark plate (it used to sit on the cyan table glow), tinted with your drink.
-- Bottle left is on the scoreboard chips, so no second copy here.
local pctPlate = Style.panel(controls, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.new(0.44, 0, 0, 56) }, 14)
local myPct = text(pctPlate, { Position = UDim2.fromScale(0.04, 0.1), Size = UDim2.fromScale(0.92, 0.8), Text = "0% IN CUP" }, { stroke = 3 })
local pctFit = Instance.new("UITextSizeConstraint")
pctFit.MaxTextSize = 44
pctFit.Parent = myPct
-- LOCK IN on the left, away from the pour thumb; POUR BACK sits beside POUR so the thumb rolls between them.
local KEYS = Device.kind() == "pc" and UserInputService.KeyboardEnabled
local pourBtn = button(controls, KEYS and "POUR · LMB" or "HOLD TO POUR", "pour", {
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, 0, 1, -6),
	Size = UDim2.new(0.36, 0, 0, 80),
})
local backBtn = button(controls, KEYS and "POUR BACK · RMB" or "POUR BACK", "info", {
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(0.62, 0, 1, -6),
	Size = UDim2.new(0.24, 0, 0, 80),
})
-- Hold controls make their own pour sound, not a button click.
pourBtn:SetAttribute("NoClick", true)
backBtn:SetAttribute("NoClick", true)
local lockBtn = button(controls, "LOCK IN", "go", {
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 0, 1, -6),
	Size = UDim2.new(0.3, 0, 0, 80),
})


-- Ability buttons: arm before you lock, tap again to disarm. With no charges they offer the product.
local MarketplaceService = game:GetService("MarketplaceService")
local PERFECT_COLOR = "premium"
local STEAL_COLOR = "purple" -- red stays for LEAVE only
local perfectBtn = button(controls, "PERFECT POUR", PERFECT_COLOR, {
	Position = UDim2.new(0, 0, 0, 0),
	Size = UDim2.new(0.22, 0, 0, 52),
	Visible = false,
})
local stealBtn = button(controls, "STEAL CUP", STEAL_COLOR, {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, 0, 0, 0),
	Size = UDim2.new(0.22, 0, 0, 52),
	Visible = false,
})
for btn, art in { [perfectBtn] = Catalog.ICONS.perfect, [stealBtn] = Catalog.ICONS.steal } do
	local badge = Instance.new("ImageLabel") -- sits half outside the button so the label keeps its width
	badge.BackgroundTransparency = 1
	badge.AnchorPoint = Vector2.new(0.5, 0.5)
	badge.Position = UDim2.new(btn == perfectBtn and 1 or 0, 0, 0, 0)
	badge.Size = UDim2.fromOffset(46, 46)
	badge.Image = art
	badge.ZIndex = btn.ZIndex + 2
	badge.Parent = btn
end
Guide.mount(hud, KEYS and "Hold left-click to pour" or (UserInputService.GamepadEnabled and "Hold RT to pour" or "Hold POUR"), {
	gui = gui, -- step cards also show in the lobby, where hud is hidden
	quickPlay = quickPlay,
	pour = pourBtn,
	lock = lockBtn,
	kind = KEYS and "pc" or (UserInputService.GamepadEnabled and "pad" or "touch"),
	toServer = ToServer,
})
local abil = nil -- latest private ability state from the server
local renderAbilities -- defined after the input helpers

-- Solo panel
local solo = Style.panel(hud, {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -16),
	Size = UDim2.new(0.6, 0, 0, 156),
	Visible = false,
})
local soloLimit = Instance.new("UISizeConstraint")
soloLimit.MinSize = Vector2.new(320, 0)
soloLimit.MaxSize = Vector2.new(620, 210)
soloLimit.Parent = solo
text(solo, { Position = UDim2.new(0, 0, 0, 10), Size = UDim2.new(1, 0, 0, 32), Text = "Waiting for a player..." }, { stroke = 3 })
local botBtn = button(solo, "PLAY BOT +" .. Style.cash(Config.BOT_WIN_COINS), "info", { Position = UDim2.new(0.03, 0, 0, 56), Size = UDim2.new(0.34, 0, 0, 76) })
local inviteBtn = button(solo, "INVITE FRIEND", "go", { Position = UDim2.new(0.39, 0, 0, 56), Size = UDim2.new(0.32, 0, 0, 76) })
local soloLeave = button(solo, "LEAVE", "danger", { Position = UDim2.new(0.73, 0, 0, 56), Size = UDim2.new(0.24, 0, 0, 76) })

-- Results panel
local results = Style.panel(hud, {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -16),
	Size = UDim2.new(0.6, 0, 0, 240),
	Visible = false,
})
local resLimit = soloLimit:Clone()
resLimit.MaxSize = Vector2.new(620, 250)
resLimit.Parent = results
local resTitle = text(results, { Position = UDim2.new(0, 0, 0, 10), Size = UDim2.new(1, 0, 0, 44), TextColor3 = GOLD }, { stroke = 3.5 })
local resPrize = text(results, { Position = UDim2.new(0, 0, 0, 56), Size = UDim2.new(1, 0, 0, 30) }, { stroke = 3 })
-- Streak row: "WIN STREAK 3" after a win; after a loss that ended a streak, the Streak Saver offer.
local resStreak = text(results, { Position = UDim2.new(0, 0, 0, 92), Size = UDim2.new(1, 0, 0, 34), TextColor3 = Color3.fromHex("FF9A3C") }, { stroke = 3 })
local saveBtn = button(results, "SAVE STREAK", "premium", { Position = UDim2.new(0.25, 0, 0, 86), Size = UDim2.new(0.5, 0, 0, 40), Visible = false })
local rematchBtn = button(results, "REMATCH", "go", { Position = UDim2.new(0.04, 0, 0, 142), Size = UDim2.new(0.44, 0, 0, 76) })
local resLeave = button(results, "LEAVE", "danger", { Position = UDim2.new(0.52, 0, 0, 142), Size = UDim2.new(0.44, 0, 0, 76) })
local myStreak = nil -- latest private streak info from the server
local poppedLost = nil -- lost streak the big offer popup already showed for (once per lost streak)
local STREAK_PRICE = 29 -- shortcut: hardcoded like the ability prices; read GetProductInfo once the product exists
local function renderStreak()
	local st = myStreak
	local studioFree = RunService:IsStudio() and Config.PRODUCTS.streakSaver == 0
	local canSave = st and st.canSave and (Config.PRODUCTS.streakSaver ~= 0 or studioFree)
	saveBtn.Visible = canSave == true -- the fallback after the popup is closed, until the offer ends
	if st and st.streak > 0 then
		poppedLost = nil
	end
	if not canSave then
		StreakPopup.hide()
	end
	if canSave then
		local price = studioFree and "FREE (STUDIO)" or ("R$" .. STREAK_PRICE)
		saveBtn.Text = "SAVE STREAK · " .. price -- small: the popup carries the full offer
		resStreak.Text = ""
		-- Pop the big offer once per lost streak. Info re-sent during Results, or a later loss at streak 0
		-- (lostStreak survives it), must not pop it again after X / No thanks.
		if hud.Visible and results.Visible and st.lost ~= poppedLost then
			poppedLost = st.lost
			StreakPopup.show(st.lost, studioFree and "FREE (STUDIO)" or STREAK_PRICE, function()
				ToServer:FireServer("savestreak") -- the server checks the offer, then prompts
			end)
		end
	elseif st and st.streak > 0 then
		resStreak.Text = ("WIN STREAK · %d"):format(st.streak)
	elseif st and st.lost > 0 then
		resStreak.Text = ("STREAK LOST · %d"):format(st.lost)
	else
		resStreak.Text = ""
	end
end
-- Leaving the Results screen (rematch, stand up, unseat) closes the popup; the offer stays on the server.
for _, g in { hud, results } do
	g:GetPropertyChangedSignal("Visible"):Connect(function()
		if not (hud.Visible and results.Visible) then
			StreakPopup.hide()
		end
	end)
end

----------------------------------------------------------------- device layouts
-- Two match layouts picked by Device.kind(): "pc" (mouse, keyboard, console pad) and "mobile" (touch
-- first). applyLayout places the top HUD, LEAVE, the pour controls, the panels and the coach line from
-- the profile and the match frame's size, so nothing overlaps; it reruns on every resize and when the
-- first-person pour view opens or closes. Top HUD floor 0.6 keeps its smallest text (24 px) at 14 px on phones.
local LAYOUT = {
	pc = {
		hudMin = 0.6, hudMax = 1.1, hudHeight = 0.22, leaveClear = 150,
		leave = Vector2.new(110, 46), edge = 12,
		ctrlW = 0.9, ctrlMaxW = 1150, btnH = 80, abilityH = 52, abilityW = 0.22, bottom = 20, bottleRow = true,
	},
	mobile = {
		hudMin = 0.6, hudMax = 1, hudHeight = 0.3, leaveClear = 112,
		leave = Vector2.new(96, 46), edge = 6,
		ctrlW = 0.97, ctrlMaxW = 1200, btnH = 62, abilityH = 48, abilityW = 0.27, bottom = 8, bottleRow = false,
	},
}
local panelScale = {}
for _, panel in { solo, results } do
	local sc = Instance.new("UIScale")
	sc.Parent = panel
	panelScale[panel] = sc
end

function applyLayout()
	local L = LAYOUT[Device.kind()]
	local size = hud.AbsoluteSize
	if size.X < 2 then
		return
	end
	local short = size.Y < 520
	-- Top HUD: clear of LEAVE on both sides and under hudHeight of the screen.
	local s = math.clamp(math.min((size.X - 2 * L.leaveClear) / HUD_W, size.Y * L.hudHeight / HUD_H), L.hudMin, L.hudMax)
	if pourViewHud then
		s = math.max(L.hudMin, s * 0.85)
	end
	topScale.Scale = s
	-- Narrow phones: the plates would run under LEAVE, so drop the whole top HUD below it.
	local hudTop = (size.X - 2 * L.leaveClear < HUD_W * s) and (L.edge + L.leave.Y + 6) or 6
	topBar.Position = UDim2.new(0.5, 0, 0, hudTop)
	local hudBottom = hudTop + math.ceil(HUD_H * s)
	local pillH = short and 28 or 36
	statusPill.Position = UDim2.new(0.5, 0, 0, hudBottom + 4)
	statusPill.Size = UDim2.fromOffset(0, pillH)
	statusText.Size = UDim2.fromOffset(0, pillH)
	statusText.TextSize = short and 16 or 20

	leaveBtn.Position = UDim2.fromOffset(L.edge, L.edge)
	leaveBtn.Size = UDim2.fromOffset(L.leave.X, L.leave.Y)

	-- Pour controls: a readout row (abilities left and right, % in the middle) over the button row.
	local btnH = short and math.min(L.btnH, 64) or L.btnH
	local bottleRow = L.bottleRow and not short
	local rowH = math.max(L.abilityH, bottleRow and 64 or 40)
	local ctrlH = rowH + btnH + 6
	controls.Size = UDim2.fromOffset(math.min(size.X * L.ctrlW, L.ctrlMaxW), ctrlH)
	controls.Position = UDim2.new(0.5, 0, 1, -L.bottom)
	for _, b in { pourBtn, backBtn, lockBtn } do
		b.Size = UDim2.new(b.Size.X.Scale, 0, 0, btnH)
	end
	pctPlate.Size = UDim2.new(0.44, 0, 0, bottleRow and 56 or rowH - 4)
	perfectBtn.Size = UDim2.new(L.abilityW, 0, 0, L.abilityH)
	stealBtn.Size = UDim2.new(L.abilityW, 0, 0, L.abilityH)

	-- Solo and results panels shrink to fit between the top HUD and the bottom edge.
	local ps = math.clamp((size.Y - hudBottom - 34) / 250, 0.6, 1)
	local ss = ps
	local mobile = Device.kind() == "mobile"
	if mobile then
		-- Phones: the top HUD is hidden while Waiting, so the solo panel only has to fit the height; results use
		-- all the room under the HUD. Both span most of the width on screen (the UIScale would shrink them to
		-- ~290 px with 7-9 px button text), and the paid SAVE STREAK stays >= 44 px tall.
		ss = math.clamp((size.Y - 40) / 200, 0.6, 1)
		ps = math.clamp((size.Y - hudBottom - 16) / 240, 0.6, 1)
	end
	panelScale[solo].Scale = ss
	panelScale[results].Scale = ps
	solo.Size = UDim2.new(mobile and 0.94 / ss or 0.6, 0, 0, 156)
	results.Size = UDim2.new(mobile and 0.94 / ps or 0.6, 0, 0, 240)
	soloLimit.MaxSize = Vector2.new(mobile and 4000 or 620, 210)
	resLimit.MaxSize = Vector2.new(mobile and 4000 or 620, 250)
	saveBtn.Size = UDim2.new(0.5, 0, 0, mobile and math.clamp(math.ceil(44 / ps), 40, 54) or 40)
	Guide.offsets(L.bottom + ctrlH + 10, 16 + math.ceil(250 * ps) + 10, math.max(L.edge + L.leave.Y, hudTop + math.ceil((PLATE_Y + PLATE_H) * s)))
end
hud:GetPropertyChangedSignal("AbsoluteSize"):Connect(applyLayout)
player:GetAttributeChangedSignal("ForceDevice"):Connect(applyLayout)
applyLayout()

----------------------------------------------------------------- world visuals
local fillBase = {} -- part -> {bottom CFrame, cross-section, max height}
-- Kit liquids are MeshParts standing on Y; legacy cylinders stand on X.
local function fillInfo(p)
	local info = fillBase[p]
	if not info then
		local mesh = p:IsA("MeshPart")
		local h = mesh and p.Size.Y or p.Size.X
		local down = mesh and CFrame.new(0, -h / 2, 0) or CFrame.new(-h / 2, 0, 0)
		info = { bottom = p.CFrame * down, size = p.Size, mesh = mesh, maxH = p:GetAttribute("MaxH") or h }
		fillBase[p] = info
	end
	return info
end
local function setFill(p, frac)
	local info = fillInfo(p)
	frac = math.clamp(frac, 0, 1)
	local h = math.max(0.05, info.maxH * frac)
	if info.mesh then
		p.Size = Vector3.new(info.size.X, h, info.size.Z)
		p.CFrame = info.bottom * CFrame.new(0, h / 2, 0)
	else
		p.Size = Vector3.new(h, info.size.Y, info.size.Z)
		p.CFrame = info.bottom * CFrame.new(h / 2, 0, 0)
	end
	p.Transparency = frac <= 0 and 1 or 0
end
local animTokens = {}
local function animFill(p, from, to, dur)
	animTokens[p] = (animTokens[p] or 0) + 1
	local my = animTokens[p]
	local t0 = os.clock()
	task.spawn(function()
		while animTokens[p] == my do
			local a = math.min((os.clock() - t0) / dur, 1)
			a = 1 - (1 - a) * (1 - a)
			setFill(p, from + (to - from) * a)
			if a >= 1 then
				break
			end
			RunService.RenderStepped:Wait()
		end
	end)
end

local W = {} -- table id -> world refs
for _, model in tablesFolder:GetChildren() do
	local id = model:GetAttribute("TableId")
	local lanes = {}
	for i = 1, 2 do
		local lane = model:WaitForChild("Lane" .. i)
		lanes[i] = {
			cupFill = lane:WaitForChild("CupFill"),
			amount = lane:WaitForChild("Cup"):WaitForChild("Amount"):WaitForChild("Text"),
			bottleFill = lane:WaitForChild("BottleFill"),
			left = lane:WaitForChild("Bottle"):WaitForChild("Left"):WaitForChild("Text"),
			chair = lane:WaitForChild("Chair"),
			strip = lane:FindFirstChild("LaneStrip"),
			name = lane.Chair:WaitForChild("Seat"):WaitForChild("Name"):WaitForChild("Text"),
		}
		setFill(lanes[i].cupFill, 0)
		lanes[i].amount.Parent.Enabled = false -- see numbers()
		lanes[i].left.Parent.Enabled = false
	end
	W[id] = {
		model = model,
		lanes = lanes,
		indicator = model:WaitForChild("Indicator"):WaitForChild("Gui"),
		cam = model:WaitForChild("CamAnchor"),
		shownBottle = { Config.BOTTLE, Config.BOTTLE },
	}
end

local function setBottle(w, i, value, animate)
	local from = w.shownBottle[i] / Config.BOTTLE
	w.shownBottle[i] = value
	w.lanes[i].left.Text = value .. "%"
	if animate then
		animFill(w.lanes[i].bottleFill, from, value / Config.BOTTLE, 0.45)
	else
		setFill(w.lanes[i].bottleFill, value / Config.BOTTLE)
	end
end

local function clearCups(w)
	for i = 1, 2 do
		animTokens[w.lanes[i].cupFill] = (animTokens[w.lanes[i].cupFill] or 0) + 1
		setFill(w.lanes[i].cupFill, 0)
		w.lanes[i].amount.Text = ""
		w.lanes[i].amount.TextColor3 = Color3.new(1, 1, 1)
	end
end

local function chairPop(w, i)
	local chair = w.lanes[i].chair
	local start = chair:GetPivot()
	local t0 = os.clock()
	task.spawn(function()
		while true do
			local a = (os.clock() - t0) / 0.8
			if a >= 1 then
				chair:PivotTo(start)
				break
			end
			chair:PivotTo(start * CFrame.new(0, math.sin(a * math.pi) * 2.5, 0) * CFrame.Angles(math.sin(a * math.pi * 3) * 0.15, 0, 0))
			RunService.RenderStepped:Wait()
		end
	end)
end

----------------------------------------------------------------- state
local snaps = {}
local mySeat: { id: number, idx: number }? = nil

-- Cup and bottle numbers draw only at the table I sit at: they are AlwaysOnTop, so another table's
-- numbers would show through walls (owner 2026-12-09). An empty cup amount stays off (no empty draw).
local function numbers(id)
	local w, s = W[id], snaps[id]
	local on = mySeat ~= nil and mySeat.id == id
	for i = 1, 2 do
		w.lanes[i].amount.Parent.Enabled = on and w.lanes[i].amount.Text ~= ""
		w.lanes[i].left.Parent.Enabled = on and s ~= nil and s.phase ~= "Idle"
	end
end
for id, w in W do
	for i = 1, 2 do
		w.lanes[i].amount:GetPropertyChangedSignal("Text"):Connect(function()
			numbers(id)
		end)
	end
end
local locked = false
local draft = 0 -- float units this round
local pouring = false
local backing = false -- Pour Back held
local pourBy, backBy = nil, nil -- the InputObject (or "key") holding each control
local lastSent = -1
local lastSendAt = 0
local roundToken = 0 -- server's round token from the snapshot, echoed with draft/lock
local playedRevealAt = {}
local firstHintShown = false
local nudgeToken = 0
local stopNudge = {} -- Style.pulse stoppers for the solo-panel buttons

local function myIdx(s)
	for i = 1, 2 do
		if s.userIds[i] == player.UserId then
			return i
		end
	end
	return nil
end

-- Drop both holds without sending (new round, lock, leave).
local function stopPour()
	if pouring then
		pouring = false
		pourBy = nil
		Style.setRole(pourBtn, "pour")
	end
	if backing then
		backing = false
		backBy = nil
		Style.setRole(backBtn, "info")
	end
end

local function sendDraft(force)
	if not mySeat or locked then
		return
	end
	local n = math.floor(draft)
	if force or (n ~= lastSent and os.clock() - lastSendAt > 0.2) then
		lastSent = n
		lastSendAt = os.clock()
		ToServer:FireServer("draft", n, roundToken)
	end
end

----------------------------------------------------------------- camera + jump
local camera = workspace.CurrentCamera
local camOn = false
local camTween = nil -- one camera tween at a time, so snapshots, close-ups and shakes never fight
local camFocused = false -- a steal / perfect close-up owns the camera until it ends
local function tweenCam(info, cf)
	if camTween then
		camTween:Cancel()
	end
	camTween = TweenService:Create(camera, info, { CFrame = cf })
	camTween:Play()
end
local function setTableCamera(w)
	if w and VM.active() then
		-- First person owns the camera; VM.exit hands it back.
		camOn = true
		return
	end
	if w then
		camera.CameraType = Enum.CameraType.Scriptable
		if not camOn then
			camera.CFrame = w.cam.CFrame
		elseif not camFocused and (camera.CFrame.Position - w.cam.CFrame.Position).Magnitude > 1 then
			tweenCam(TweenInfo.new(0.35), w.cam.CFrame)
		end
		camOn = true
	elseif camOn then
		camOn = false
		camFocused = false
		if camTween then
			camTween:Cancel() -- a late table tween must not drag the free camera back
			camTween = nil
		end
		camera.CameraType = Enum.CameraType.Custom
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			camera.CameraSubject = hum
		end
	end
end
local function setJump(enabled)
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, enabled)
	end
end
player.CharacterAdded:Connect(function()
	-- Respawn: always restore the free camera.
	VM.stop()
	camOn = true
	setTableCamera(nil)
end)

----------------------------------------------------------------- world VFX (client-only, every table)
-- Tables far from the camera skip particles and ribbons; their cups still end in the right state.
local function far(w)
	local cam = workspace.CurrentCamera
	return cam ~= nil and (w.lanes[1].cupFill.Position - cam.CFrame.Position).Magnitude > 70
end

local function splash(w, i, amount)
	local cup = w.lanes[i].cupFill.Parent:FindFirstChild("Cup")
	if not cup or far(w) then
		return
	end
	local em = cup:FindFirstChild("SplashAt")
	if not em then
		local att = Instance.new("Attachment")
		att.Name = "SplashAt"
		local mesh = cup:IsA("MeshPart") -- kit glass stands on Y; legacy cylinders on X
		att.Position = mesh and Vector3.new(0, cup.Size.Y / 2, 0) or Vector3.new(cup.Size.X / 2, 0, 0)
		att.Parent = cup
		em = Instance.new("ParticleEmitter")
		em.Name = "Splash"
		em.Enabled = false
		em.Lifetime = NumberRange.new(0.35, 0.6)
		em.Speed = NumberRange.new(6, 11)
		em.SpreadAngle = Vector2.new(35, 35)
		em.Acceleration = Vector3.new(0, -40, 0)
		em.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0.1) })
		em.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 0.6) })
		em.EmissionDirection = mesh and Enum.NormalId.Top or Enum.NormalId.Right
		em.Parent = att
	end
	local e = cup.SplashAt.Splash
	e.Color = ColorSequence.new(w.lanes[i].cupFill.Color)
	e:Emit(math.clamp(math.floor(amount / 4), 4, 26))
end

local function winGlow(w, i, secs)
	local cup = w.lanes[i].cupFill.Parent:FindFirstChild("Cup")
	if not cup or far(w) then
		return
	end
	local h = cup:FindFirstChild("WinGlow")
	if not h then
		h = Instance.new("Highlight")
		h.Name = "WinGlow"
		h.FillTransparency = 1
		h.OutlineColor = Style.GOLD
		h.DepthMode = Enum.HighlightDepthMode.Occluded
		h.Parent = cup
	end
	h.Enabled = true
	local my = (h:GetAttribute("T") or 0) + 1
	h:SetAttribute("T", my)
	task.delay(secs or 1.2, function()
		if h:GetAttribute("T") == my then
			h.Enabled = false
		end
	end)
end

-- World point at the glass rim (kit glass stands on Y; legacy cylinders on X).
local function cupTop(w, i)
	local cup = w.lanes[i].cupFill.Parent:FindFirstChild("Cup")
	if not cup then
		return w.lanes[i].cupFill.Position
	end
	return cup:IsA("MeshPart") and (cup.CFrame * Vector3.new(0, cup.Size.Y / 2, 0)) or (cup.CFrame * Vector3.new(cup.Size.X / 2, 0, 0))
end

-- Close-up on both cups for a steal / perfect beat (table camera only), then back.
local function focusCups(w, on)
	if camera.CameraType ~= Enum.CameraType.Scriptable then
		return
	end
	local target = w.cam.CFrame
	if on then
		local mid = (cupTop(w, 1) + cupTop(w, 2)) / 2
		local away = (w.cam.CFrame.Position - mid) * Vector3.new(1, 0, 1)
		local pos = mid + (away.Magnitude > 0.01 and away.Unit or Vector3.zAxis) * 7.5 + Vector3.new(0, 3.2, 0)
		target = CFrame.lookAt(pos, mid + Vector3.new(0, 1.6, 0))
	end
	camFocused = on
	tweenCam(TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), target)
end

local function fxPart(color, size, cf)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material = Enum.Material.SmoothPlastic
	p.Color = color
	p.Size = size
	p.CFrame = cf
	p.Parent = workspace
	return p
end

-- Cup Steal beat (~1.7 s): the rival's juice lifts out of their cup in one smooth arc over the divider
-- and pours into the thief's cup. Drain and fill overlap so it reads as one motion.
local function bezier(p0, p1, p2, p3, t)
	local u = 1 - t
	return p0 * (u * u * u) + p1 * (3 * u * u * t) + p2 * (3 * u * t * t) + p3 * (t * t * t)
end
local function stealFx(w, i, j, fromI, toI, fromJ)
	if far(w) then
		animFill(w.lanes[j].cupFill, fromJ, 0, 0.5)
		animFill(w.lanes[i].cupFill, fromI, toI, 0.5)
		task.wait(1)
		return
	end
	local color = w.lanes[j].cupFill.Color
	local p0, p3 = cupTop(w, j), cupTop(w, i)
	local lift = math.max(4, (p3 - p0).Magnitude * 0.9)
	local p1, p2 = p0 + Vector3.new(0, lift, 0), p3 + Vector3.new(0, lift, 0)
	-- Ribbon along the same curve (a Beam's cubic curve), fading in and out around the droplets.
	local a0 = fxPart(color, Vector3.one * 0.1, CFrame.fromMatrix(p0, Vector3.yAxis, Vector3.xAxis))
	local a1 = fxPart(color, Vector3.one * 0.1, CFrame.fromMatrix(p3, Vector3.yAxis, Vector3.xAxis))
	a0.Transparency, a1.Transparency = 1, 1
	local att0, att1 = Instance.new("Attachment"), Instance.new("Attachment")
	att0.Parent, att1.Parent = a0, a1
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = att0, att1
	beam.CurveSize0, beam.CurveSize1 = lift, -lift -- both handles point up: a clean arch
	beam.Width0, beam.Width1 = 0.42, 0.3
	beam.FaceCamera = true
	beam.LightInfluence = 0.3
	beam.Segments = 24
	beam.Color = ColorSequence.new(color)
	beam.Parent = a0
	local DUR, FLIGHT, N = 1.15, 0.55, 18
	local t0 = os.clock()
	local drops = {}
	for k = 1, N do
		local d = fxPart(color, Vector3.one * 0.42, CFrame.new(p0))
		d.Shape = Enum.PartType.Ball
		d.Transparency = 1
		drops[k] = { part = d, start = (k - 1) / (N - 1) * (DUR - FLIGHT) }
	end
	animFill(w.lanes[j].cupFill, fromJ, 0, 0.75)
	splash(w, j, 10)
	local filled = false
	while true do
		local t = os.clock() - t0
		if t >= DUR then
			break
		end
		-- beam fades in over 0.15 s, out over the last 0.25 s
		local vis = math.min(t / 0.15, 1, (DUR - t) / 0.25)
		beam.Transparency = NumberSequence.new(1 - 0.75 * math.clamp(vis, 0, 1))
		for _, d in drops do
			local u = (t - d.start) / FLIGHT
			if u >= 0 and u <= 1 then
				local e = u * u * (3 - 2 * u) -- smoothstep: eases off the cup and into the other
				d.part.Position = bezier(p0, p1, p2, p3, e)
				d.part.Transparency = 0
			else
				d.part.Transparency = 1
			end
		end
		if not filled and t >= FLIGHT * 0.8 then
			filled = true
			animFill(w.lanes[i].cupFill, fromI, toI, DUR - t + 0.1)
		end
		RunService.RenderStepped:Wait()
	end
	for _, d in drops do
		d.part:Destroy()
	end
	a0:Destroy()
	a1:Destroy()
	splash(w, i, 24)
	task.wait(0.4)
end

-- Perfect Pour beat (~1.1 s): cups sit level, then one last drop falls in for the +1.
local function perfectFx(w, i, fromI, toI)
	if far(w) then
		task.wait(0.85)
		animFill(w.lanes[i].cupFill, fromI, toI, 0.2)
		task.wait(0.25)
		return
	end
	task.wait(0.45)
	local rim = cupTop(w, i)
	local d = fxPart(w.lanes[i].cupFill.Color, Vector3.one * 0.45, CFrame.new(rim + Vector3.new(0, 4, 0)))
	d.Shape = Enum.PartType.Ball
	TweenService:Create(d, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = rim - Vector3.new(0, 0.3, 0) }):Play()
	task.wait(0.4)
	d:Destroy()
	animFill(w.lanes[i].cupFill, fromI, toI, 0.2)
	splash(w, i, 16)
	winGlow(w, i, 0.8)
	task.wait(0.25)
end

----------------------------------------------------------------- reveal
-- late: seconds this client is behind the server's reveal start; the suspense beat shrinks to catch up.
local revealTok = {} -- bumped when a table resets, so a running reveal stops instead of painting stale state
local function suspenseFor(s)
	-- Same rule as the server: s.round is already the next round; the deciding reveal keeps the full beat.
	local ended = s.reveal and s.reveal.ended
	return (not ended and (s.round or 0) > Config.QUICK_REVEAL_FROM) and Config.QUICK_SUSPENSE or Config.SUSPENSE_TIME
end

local function runReveal(id, s, late)
	local w = W[id]
	local r = s.reveal
	local mine = mySeat and mySeat.id == id
	local tok = revealTok[id]
	local function stale(sec)
		if sec then
			task.wait(sec)
		end
		return revealTok[id] ~= tok
	end
	clearCups(w)
	-- Drum-roll beat (already inside the server's reveal wait); short from QUICK_REVEAL_FROM on.
	local suspense = math.max(0, suspenseFor(s) - (late or 0))
	local drum = nil
	if mine and suspense > 0.35 then
		Style.announce(gui, "AND THE WINNER IS...", "info", suspense - 0.25)
		drum = Sfx.play("Drum")
	end
	local cancelled = stale(suspense)
	if drum then
		Sfx.fadeOut(drum, 0.15) -- also on a cancelled reveal, or the drum roll plays on
	end
	if cancelled then
		return
	end
	if stale(0.45) then
		return
	end
	if mine then
		Sfx.play("Crash") -- the hit that ends the drum roll, as the cups fill
	end
	-- Cups first show what each side poured; a Cup Steal then moves the rival's cup across.
	local pre = { r.scored[1] - r.steal[1] + r.steal[2], r.scored[2] - r.steal[2] + r.steal[1] }
	-- Perfect Pour (no steal): the perfect cup first matches the rival's, the last drop comes later.
	local stoleAny = r.steal[1] + r.steal[2] > 0
	local perfIdx = nil
	if not stoleAny then
		for i = 1, 2 do
			if r.perfectUsed[i] and pre[i] > 0 then
				perfIdx = i
				pre[i] -= 1
			end
		end
	end
	local function frac(v)
		return math.min(v, Config.BOTTLE) / Config.BOTTLE
	end
	for i = 1, 2 do
		if pre[i] > 0 then
			animFill(w.lanes[i].cupFill, 0, frac(pre[i]), 0.6)
			splash(w, i, pre[i])
		end
	end
	if mine and (pre[1] > 0 or pre[2] > 0) then
		Sfx.play("Splash")
	end
	if stale(0.85) then -- fill 0.6 + hold, numbers at 1.30s
		return
	end
	for i = 1, 2 do
		if r.steal[i] > 0 then
			local j = 3 - i
			if mine then
				Style.announce(gui, (s.names[i] or "?") .. " STOLE THE CUP!", mySeat and mySeat.idx == i and "win" or "lose", 1.5)
			end
			if mine then
				focusCups(w, true)
				Sfx.play("Whoosh")
			end
			stealFx(w, i, j, frac(pre[i]), frac(r.scored[i]), frac(pre[j]))
			if stale() then
				return
			end
			if mine then
				focusCups(w, false)
			end
		end
	end
	if perfIdx then
		if mine then
			Style.announce(gui, "DEAD EVEN...?", "info", 0.5)
		end
		if mine then
			focusCups(w, true)
			task.delay(0.85, Sfx.play, "Perfect") -- lands with the last drop (perfectFx: 0.45 s wait + 0.4 s fall)
		end
		perfectFx(w, perfIdx, frac(pre[perfIdx]), frac(r.scored[perfIdx]))
		if stale() then
			return
		end
		if mine then
			focusCups(w, false)
		end
	end
	for i = 1, 2 do
		local v = r.scored[i]
		local tag = r.steal[i] > 0 and "STOLE " or (r.perfectUsed[i] and "PERFECT " or "")
		w.lanes[i].amount.Text = tag .. (v > Config.BOTTLE and ("100% + " .. (v - Config.BOTTLE)) or (v .. "%"))
	end
	if mine then
		Sfx.play("Pop")
	end
	if stale(0.18) then -- point at 1.48s
		return
	end
	if r.roundWinner then
		local win = w.lanes[r.roundWinner].amount
		win.Text = "✓ " .. win.Text
		win.TextColor3 = GREEN
		w.lanes[3 - r.roundWinner].amount.TextColor3 = Color3.fromRGB(190, 190, 190)
	else
		for i = 1, 2 do
			w.lanes[i].amount.Text = "TIE · " .. w.lanes[i].amount.Text
		end
	end
	if r.roundWinner then
		winGlow(w, r.roundWinner)
	end
	if mine then
		setScore(r.score, s.drinks)
		local me = mySeat and mySeat.idx
		if me and not r.ended then
			if r.perfectUsed[me] and r.roundWinner == me then
				Style.announce(gui, "PERFECT POUR!", "perfect", 0.9)
				Sfx.play("Perfect", 1.2)
			elseif r.roundWinner == me then
				Style.announce(gui, "ROUND WIN!", "win", 0.7)
				Sfx.play("RoundWin")
			elseif r.roundWinner then
				Style.announce(gui, "ROUND LOST", "lose", 0.6)
				Sfx.play("RoundLose", 1.4)
			else
				Style.announce(gui, "TIE!", "info", 0.6)
				Sfx.play("Tie", 0.8)
			end
		end
	end
	if stale(0.17) then -- bottles drop at 1.65s
		return
	end
	for i = 1, 2 do
		setBottle(w, i, r.bottleAfterPour[i], true)
	end
	if stale(0.45) then
		return
	end
	if mine then
		if r.perfectCanceled then
			showToast("Both Perfect Pours canceled · charges kept", 2)
		elseif r.stealCanceled then
			showToast("Both Cup Steals canceled · charges kept", 2)
		elseif mySeat and r.stealFail[mySeat.idx] then
			showToast("Steal kept · their cup was empty", 2)
		end
	end
	if r.refilled then
		if mine then
			showToast("Both bottles refilled!", 1.5)
		end
		if stale(0.4) then
			return
		end
		for i = 1, 2 do
			setBottle(w, i, r.bottle[i], true)
		end
	end
	if not r.ended then
		clearCups(w)
	end
end

----------------------------------------------------------------- HUD per my table
-- While seated the HUD already shows names: mute this table's name billboards and all sit prompts. Sitting
-- or leaving also moves the cup and bottle numbers to (or off) my table.
local ProximityPromptService = game:GetService("ProximityPromptService")
local GuiService = game:GetService("GuiService")
local resultsEnd = nil -- local clock when the rematch window closes (server Config.RESULTS_TIME)
local function quiet(w, on)
	for i = 1, 2 do
		w.lanes[i].name.Parent.Enabled = not on
	end
	for id in W do
		numbers(id)
	end
	if on then
		w.indicator.Enabled = false
	end
	ProximityPromptService.Enabled = not on
end

local function renderMine(s, idx)
	hud.Visible = true
	quickPlay.Visible = false
	solo.Visible = s.phase == "Waiting"
	results.Visible = s.phase == "Results"
	controls.Visible = s.phase == "Choosing"
	topBar.Visible = s.phase ~= "Waiting"
	-- The Waiting and Results panels have their own LEAVE; one red LEAVE on screen at a time.
	leaveBtn.Visible = s.phase ~= "Waiting" and s.phase ~= "Results"
	if s.phase ~= "Reveal" then
		setScore(s.score, s.drinks)
	end
	for side = 1, 2 do
		local p = plates[side]
		p.name.Text = string.upper(s.names[side] or "—")
		p.youTag.Visible = side == idx
		p.rim.Color = side == idx and GOLD or Catalog.color(s.drinks and s.drinks[side] or "water"):Lerp(Style.WHITE, 0.5)
		local locked = s.phase == "Choosing" and s.locks[side] == true
		if locked ~= p.check.Visible then
			p.check.Visible = locked
			if locked then
				popScale(p.check, 1.8)
			end
		end
	end
	local mp = {}
	for i = 1, 2 do
		if s.score[i] == Config.WIN_TARGET - 1 then
			table.insert(mp, s.names[i] or "?")
		end
	end
	local opp = 3 - idx
	myPct.TextColor3 = Catalog.color(s.drinks and s.drinks[idx] or "water"):Lerp(Style.WHITE, 0.35)
	ribbonText.Text = ("ROUND %d"):format(math.max(1, (s.phase == "Reveal" or s.phase == "Results") and (s.played or s.round - 1) or s.round))
	ribbon.ImageColor3 = #mp > 0 and Style.WHITE or RIBBON_RED -- gold ribbon on match point
	if s.phase ~= "Reveal" then
		-- During a reveal the new bottles would give away the result before the cups fill.
		setBottles(s.bottle)
	end

	if s.phase == "Ready" then
		statusText.Text = s.practice and ("PRACTICE · win +" .. Style.cash(Config.BOT_WIN_COINS)) or (s.forFun and "FOR FUN · no prize" or "")
		timerText.Text = ""
	elseif s.phase == "Choosing" then
		local parts = {}
		if #mp > 0 then
			local mpMe = s.score[idx] == Config.WIN_TARGET - 1
			local mpThem = s.score[opp] == Config.WIN_TARGET - 1
			table.insert(parts, "MATCH POINT · " .. (mpMe and mpThem and "BOTH" or (mpMe and "YOU" or string.upper(s.names[opp] or "?"))))
		end
		if s.lastCall then
			table.insert(parts, "LAST CALL")
		end
		statusText.Text = table.concat(parts, "  ·  ")
	elseif s.phase == "Results" and s.result then
		local r = s.result
		local reasonText = {
			zeros = "No contest · three 0–0 rounds",
			idle = "No contest · nobody poured",
			cap = "No contest · round limit",
		}
		if r.winner then
			local who = r.winner == idx and "YOU WIN" or (string.upper(s.names[r.winner] or "?") .. " WINS")
			resTitle.Text = ("%s · %d–%d"):format(who, s.score[r.winner], s.score[3 - r.winner])
			local tierName = r.prizeTier and Config.PRIZES[r.prizeTier] and string.upper(Config.PRIZES[r.prizeTier].name)
			if r.winner == idx then
				resPrize.Text = (r.prize > 0 and ("+" .. Style.cash(r.prize) .. (tierName and (" · " .. tierName) or "")) or (s.practice and "Bot cash cap reached today" or "Same rival too often · no prize this hour"))
					.. ((r.bonus or 0) > 0 and ("  +" .. Style.cash(r.bonus) .. " FIRST WIN TODAY") or "")
			else
				resPrize.Text = r.reason == "lastcall" and "Out of juice · LAST CALL" or (s.practice and "Practice match" or (s.forFun and "For fun · no prize this hour" or (tierName and ("They took the " .. Config.PRIZES[r.prizeTier].name) or "Better luck next time")))
			end
		else
			resTitle.Text = reasonText[r.reason] or "Match over"
			resPrize.Text = ""
		end
		if s.practice then
			myStreak = nil
		end
		renderStreak()
		local mine, theirs = s.rematch[idx], s.rematch[opp]
		rematchBtn.Text = mine and "WAITING…" or (theirs and "THEY WANT A REMATCH!" or "REMATCH")
		Style.setDim(rematchBtn, mine == true)
		statusText.Text = ""
		timerText.Text = ""
	else
		timerText.Text = ""
		statusText.Text = "" -- Waiting: clear the last round's MATCH POINT / locked-in line
	end
end

local function onTable(s)
	local id = s.id
	local prev = snaps[id]
	snaps[id] = s
	local w = W[id]
	if not w then
		return
	end

	-- World displays. An empty seat draws no name; my own table's names stay muted (see quiet). Cup and
	-- bottle numbers only ever draw at my own table (see numbers).
	local mine = mySeat ~= nil and mySeat.id == id
	for i = 1, 2 do
		w.lanes[i].name.Text = s.names[i] or ""
		w.lanes[i].name.Parent.Enabled = not mine and (s.names[i] or "") ~= ""
		-- Each player's equipped drink tints their own lane.
		local c = Catalog.color(s.drinks and s.drinks[i] or "water")
		w.lanes[i].cupFill.Color = c
		w.lanes[i].bottleFill.Color = c
		if w.lanes[i].strip then
			w.lanes[i].strip.Color = c
		end
	end
	numbers(id)
	if s.phase == "Idle" then
		w.indicator.Text.Text = "OPEN · SIT"
		w.indicator.Enabled = true
	elseif s.phase == "Waiting" then
		w.indicator.Text.Text = "1/2 · JOIN"
		w.indicator.Enabled = true
	else
		w.indicator.Enabled = false
	end

	local newPhase = not prev or prev.phase ~= s.phase or prev.round ~= s.round or prev.matchId ~= s.matchId
	if s.phase == "Idle" or s.phase == "Waiting" or s.phase == "Ready" then
		revealTok[id] = (revealTok[id] or 0) + 1
		if mySeat and mySeat.id == id then
			camFocused = false -- a cancelled reveal may have left a close-up on
		end
		clearCups(w)
		for i = 1, 2 do
			setBottle(w, i, Config.BOTTLE, false)
		end
	elseif s.phase == "Choosing" and newPhase then
		clearCups(w)
		for i = 1, 2 do
			setBottle(w, i, s.bottle[i], false)
		end
	elseif s.phase == "Reveal" and s.reveal and playedRevealAt[id] ~= s.revealAt then
		playedRevealAt[id] = s.revealAt
		local late = now() - s.revealAt
		if late < suspenseFor(s) + 0.3 then
			-- A late snapshot still plays, with a shorter drum roll, as long as the fills fit before the next round.
			task.spawn(runReveal, id, s, math.max(0, late))
		else
			-- Late snapshot: snap to the settled state.
			clearCups(w)
			if mySeat and mySeat.id == id then
				setScore(s.reveal.score, s.drinks)
			end
			for i = 1, 2 do
				setBottle(w, i, s.bottle[i], false)
			end
		end
	elseif s.phase == "Results" and newPhase and s.result and s.result.winner then
		chairPop(w, 3 - s.result.winner)
		local me = myIdx(s)
		if me then
			Sfx.play("ChairPop")
		end
		if me == s.result.winner then
			Style.announce(gui, "YOU WIN!", "win", 1.8)
			Sfx.play("Win")
			Style.flash(gui, Color3.new(1, 1, 1), 0.35)
			Style.confetti(gui, 70)
			Sfx.play("Confetti")
			Style.shake(camera, 0.25, 0.2)
			winGlow(w, me, 2.5)
		elseif me then
			Style.announce(gui, "YOU LOSE...", "lose", 1.4)
			Sfx.play("Lose")
			Style.flash(gui, Style.RED, 0.7)
		end
	end

	-- My table?
	local idx = myIdx(s)
	if idx then
		local wasMine = mySeat and mySeat.id == id
		mySeat = { id = id, idx = idx }
		quiet(w, true)
		GuiService.TouchControlsEnabled = false -- the jump button and thumbstick sit under POUR and LOCK IN
		quickPlay.Text = "QUICK PLAY"
		if s.phase == "Results" and newPhase then
			resultsEnd = os.clock() + Config.RESULTS_TIME
		end
		setTableCamera(w)
		setJump(false)
		if s.phase == "Ready" and newPhase then
			myStreak = nil
			if not s.practice and s.prizeTier then
				-- Show the result without the reel only to a genuine late joiner: Ready began over 0.5 s ago.
				-- (prev == nil alone also hit players whose first snapshot of the table was the Ready one.)
				local late = if s.readyAt then now() - s.readyAt > 0.5 else prev == nil
				local secs = Config.PRIZE_ROLL_TIME - 0.2 - (s.readyAt and math.max(0, now() - s.readyAt) or 0)
				PrizeRoll.play(gui, s.prizeTier, math.max(secs, 1), late)
			elseif s.forFun then
				Style.announce(gui, "FOR FUN · no prize", "info", 0.8)
			else
				Style.announce(gui, "PRACTICE MATCH!", "win", 0.8)
			end
		end
		if s.phase == "Choosing" and newPhase then
			Sfx.play("RoundStart")
			roundToken = s.token
			draft = 0
			lastSent = -1
			locked = s.locks[idx]
			stopPour()
			myPct.Text = locked and (s.bottle[idx] == 0 and "BOTTLE EMPTY · AUTO-LOCKED" or "LOCKED · 0%") or "0% IN CUP"
			lockBtn.Text = locked and "LOCKED" or "LOCK IN"
			for _, b in { lockBtn, pourBtn, backBtn } do
				Style.setDim(b, locked)
			end
			if not firstHintShown and s.round == 1 and not Guide.on then
				firstHintShown = true
				-- After the Ready banner fades, so the two don't overlap.
				local hint = KEYS and "Hold left-click to pour · right-click to undo · LOCK IN when happy"
					or (UserInputService.GamepadEnabled and "RT pour · LT undo · X lock in · Y perfect · LB steal · View leave")
					or "Hold POUR · hold POUR BACK to undo · LOCK IN when happy"
				task.delay(0.9, showToast, hint, 4.5, true)
			end
		end
		if s.phase ~= "Choosing" then
			stopPour()
		end
		if s.phase ~= "Ready" then
			local roll = gui:FindFirstChild("PrizeRoll") -- opponent left during Ready, or a late-joiner's roll outlived it
			if roll then
				roll:Destroy()
			end
		end
		if newPhase then
			-- Alone at the table: after a few seconds point at PLAY BOT and INVITE.
			nudgeToken += 1
			for _, stop in stopNudge do
				stop()
			end
			stopNudge = {}
			if s.phase == "Waiting" then
				local my = nudgeToken
				task.delay(Config.SOLO_NUDGE, function()
					if nudgeToken == my then
						showToast("Nobody here yet · PLAY BOT or INVITE a friend", 4, true)
						stopNudge = { Style.pulse(botBtn), Style.pulse(inviteBtn) }
					end
				end)
			end
		end
		Guide.phase(s, newPhase)
		renderMine(s, idx)
		-- Gamepad: land the selection on the main button of each panel (A presses it).
		if UserInputService.GamepadEnabled and newPhase then
			if s.phase == "Results" then
				GuiService.SelectedObject = rematchBtn
			elseif s.phase == "Waiting" then
				GuiService.SelectedObject = botBtn
			elseif GuiService.SelectedObject == rematchBtn or GuiService.SelectedObject == botBtn then
				GuiService.SelectedObject = nil
			end
		end
		if not wasMine then
			camOn = false
			setTableCamera(w)
		end
	elseif mySeat and mySeat.id == id then
		-- I left this table.
		mySeat = nil
		nudgeToken += 1
		for _, stop in stopNudge do
			stop()
		end
		stopNudge = {}
		Guide.hide()
		local roll = gui:FindFirstChild("PrizeRoll")
		if roll then
			roll:Destroy()
		end
		quiet(w, false)
		GuiService.TouchControlsEnabled = true
		stopPour()
		VM.stop()
		hud.Visible = false
		quickPlay.Visible = true
		setTableCamera(nil)
		setJump(true)
	end
end

ToClient.OnClientEvent:Connect(function(kind, data)
	if kind == "table" then
		onTable(data)
	elseif kind == "private" then
		if data.op == "locked" then
			locked = true
			Sfx.play("Lock")
			stopPour()
			draft = data.amount
			myPct.Text = (data.auto and "AUTO-LOCKED · " or "LOCKED · ") .. data.amount .. "%"
			lockBtn.Text = "LOCKED"
			for _, b in { lockBtn, pourBtn, backBtn } do
				Style.setDim(b, true)
			end
			renderAbilities()
			Guide.locked()
		elseif data.op == "guide" then
			Guide.set(data.on == true)
		elseif data.op == "inviteMissed" then
			showToast("Your friend isn't at a table · tap QUICK PLAY", 4)
		elseif data.op == "seatTimeout" then
			showToast("Seat freed after 2 minutes alone · tap QUICK PLAY to rejoin", 4)
		elseif data.op == "abilities" then
			abil = data
			renderAbilities()
		elseif data.op == "loading" then
			showToast("Loading your save · one moment")
			quickPlay.Text = "QUICK PLAY"
		elseif data.op == "busy" then
			showToast("All tables busy · try again in a moment")
			quickPlay.Text = "QUICK PLAY"
			Sfx.play("Error")
		elseif data.op == "streak" then
			myStreak = data
			renderStreak()
		elseif data.op == "opponentLeft" then
			showToast(data.coins > 0 and ("Opponent left · +" .. Style.cash(data.coins)) or "Opponent left", 3)
		end
	end
end)

----------------------------------------------------------------- input
local function canPour()
	local s = mySeat and snaps[mySeat.id]
	return s and s.phase == "Choosing" and not locked and s.deadline and now() < s.deadline
end
local function startPour(by)
	if canPour() then
		pouring = true
		pourBy = by
		Style.setRole(pourBtn, "pourHot")
	end
end
local function startBack(by)
	if canPour() then
		backing = true
		backBy = by
		Style.setRole(backBtn, "neutral")
	end
end
local function releaseHold(kind)
	if kind == "pour" and pouring then
		pouring = false
		pourBy = nil
		Style.setRole(pourBtn, "pour")
		sendDraft(true)
	elseif kind == "back" and backing then
		backing = false
		backBy = nil
		Style.setRole(backBtn, "info")
		sendDraft(true)
	end
end
local function releasePour()
	releaseHold("pour")
	releaseHold("back")
end
-- Does this ended input belong to the one holding a control? Touches match by object (multi-touch),
-- mouse buttons and keys by type and key.
local function heldBy(by, input)
	if by == input then
		return true
	end
	return typeof(by) == "Instance"
		and input.UserInputType ~= Enum.UserInputType.Touch
		and by.UserInputType == input.UserInputType
		and by.KeyCode == input.KeyCode
end

local TAP = { [Enum.UserInputType.MouseButton1] = true, [Enum.UserInputType.Touch] = true }
pourBtn.InputBegan:Connect(function(input)
	if TAP[input.UserInputType] then
		startPour(input)
	end
end)
backBtn.InputBegan:Connect(function(input)
	if TAP[input.UserInputType] then
		startBack(input)
	end
end)
-- PC: hold left / right mouse anywhere in the world (clicks on buttons are gameProcessed).
UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed or not mySeat then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		startPour(input)
	elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
		startBack(input)
	end
end)
-- Release anywhere on screen stops that stream.
UserInputService.InputEnded:Connect(function(input)
	if pouring and heldBy(pourBy, input) then
		releaseHold("pour")
	end
	if backing and heldBy(backBy, input) then
		releaseHold("back")
	end
end)
UserInputService.WindowFocusReleased:Connect(releasePour)

-- Keys and gamepad: Space / RT pour, R / LT pour back (sunk so Space doesn't jump).
local function holdAction(kind)
	return function(_, state)
		if not mySeat then
			return Enum.ContextActionResult.Pass
		end
		if state == Enum.UserInputState.Begin then
			if kind == "pour" then
				startPour("key")
			else
				startBack("key")
			end
		elseif state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
			releaseHold(kind)
		end
		return Enum.ContextActionResult.Sink
	end
end
ContextActionService:BindActionAtPriority("PourSpace", holdAction("pour"), false, 3000, Enum.KeyCode.Space, Enum.KeyCode.ButtonR2)
ContextActionService:BindActionAtPriority("PourBack", holdAction("back"), false, 3000, Enum.KeyCode.R, Enum.KeyCode.ButtonL2)

renderAbilities = function()
	local a = abil
	local function show(btn, label, base, count, armed, productId, price, buyable)
		local canBuy = productId ~= 0 and buyable == true
		if not a or (count <= 0 and not canBuy) then
			btn.Visible = false
			return
		end
		btn.Visible = true
		if armed then
			btn.Text = label .. " · ARMED ✓"
			Style.setRole(btn, "go")
		elseif count > 0 then
			btn.Text = label .. (a.practice and " · FREE" or (" ×" .. count))
			Style.setRole(btn, base)
		else
			btn.Text = label .. " · R$" .. price
			Style.setRole(btn, base)
		end
		Style.setDim(btn, locked and not armed)
	end
	show(perfectBtn, "PERFECT", PERFECT_COLOR, a and a.perfect or 0, a and a.armedPerfect, Config.PRODUCTS.perfectPour, 39, a and a.buyPerfect)
	show(stealBtn, "STEAL CUP", STEAL_COLOR, a and a.steal or 0, a and a.armedSteal, Config.PRODUCTS.juiceSteal, 49, a and a.buySteal)
	Guide.abilities(perfectBtn.Visible or stealBtn.Visible)
end

local function abilityTap(kind, productId)
	if not mySeat or not abil then
		return
	end
	local count = kind == "perfect" and abil.perfect or abil.steal
	if count > 0 then
		if not locked then
			ToServer:FireServer("arm", kind, roundToken)
		end
	elseif productId ~= 0 and (kind == "perfect" and abil.buyPerfect or kind == "steal" and abil.buySteal) then
		-- Checkout opens only on tap and never pauses the round clock.
		MarketplaceService:PromptProductPurchase(player, productId)
	end
end
perfectBtn.Activated:Connect(function()
	abilityTap("perfect", Config.PRODUCTS.perfectPour)
end)
stealBtn.Activated:Connect(function()
	abilityTap("steal", Config.PRODUCTS.juiceSteal)
end)
-- Gamepad: Y arms Perfect, LB arms Cup Steal (only while the button shows).
ContextActionService:BindActionAtPriority("AbilityPad", function(_, state, input)
	if state ~= Enum.UserInputState.Begin or not mySeat then
		return Enum.ContextActionResult.Pass
	end
	local perfect = input.KeyCode == Enum.KeyCode.ButtonY
	local btn = perfect and perfectBtn or stealBtn
	if not (btn.Visible and controls.Visible) then
		return Enum.ContextActionResult.Pass
	end
	if perfect then
		abilityTap("perfect", Config.PRODUCTS.perfectPour)
	else
		abilityTap("steal", Config.PRODUCTS.juiceSteal)
	end
	return Enum.ContextActionResult.Sink
end, false, 3000, Enum.KeyCode.ButtonY, Enum.KeyCode.ButtonL1)

local function doLock()
	if mySeat and not locked then
		Sfx.noGlug() -- the Lock click replaces the let-go glug
		stopPour()
		local s = snaps[mySeat.id]
		if s and s.phase == "Choosing" then
			ToServer:FireServer("lock", math.floor(draft), roundToken)
		end
	end
end
lockBtn.Activated:Connect(doLock)
-- Enter / gamepad X lock in, so keyboard and console players never need the cursor.
ContextActionService:BindActionAtPriority("LockIn", function(_, state)
	if not mySeat then
		return Enum.ContextActionResult.Pass
	end
	if state == Enum.UserInputState.Begin then
		doLock()
	end
	return Enum.ContextActionResult.Sink
end, false, 3000, Enum.KeyCode.Return, Enum.KeyCode.ButtonX)
saveBtn.Activated:Connect(function()
	ToServer:FireServer("savestreak") -- the server checks the offer, then prompts (or restores free in Studio)
end)
quickPlay.Activated:Connect(function()
	quickPlay.Text = "FINDING…"
	ToServer:FireServer("quickplay")
	task.delay(4, function()
		if quickPlay.Text == "FINDING…" then
			quickPlay.Text = "QUICK PLAY"
		end
	end)
end)
botBtn.Activated:Connect(function()
	ToServer:FireServer("bot")
end)
-- Invite: the friend's join data carries my UserId; the server seats them at my table.
local SocialService = game:GetService("SocialService")
inviteBtn.Activated:Connect(function()
	local ok, can = pcall(SocialService.CanSendGameInviteAsync, SocialService, player)
	if not (ok and can) then
		showToast("Invites aren't available on this account", 3)
		return
	end
	local opts = Instance.new("ExperienceInviteOptions")
	opts.PromptMessage = "Duel me in Pour or Lose!"
	opts.LaunchData = tostring(player.UserId)
	ToServer:FireServer("invited")
	pcall(SocialService.PromptGameInvite, SocialService, player, opts)
end)
for _, b in { soloLeave, resLeave } do
	b.Activated:Connect(function()
		ToServer:FireServer("leave")
	end)
end
-- Mid-match LEAVE needs a second tap: leaving forfeits and ends your win streak.
local leaveArmedAt = 0
local function pressLeave()
	local s = mySeat and snaps[mySeat.id]
	local live = s and (s.phase == "Ready" or s.phase == "Choosing" or s.phase == "Reveal")
	if live and os.clock() - leaveArmedAt > 2.5 then
		leaveArmedAt = os.clock()
		leaveBtn.Text = "SURE?"
		showToast(s.practice and "Tap LEAVE again to quit" or "Tap LEAVE again · you forfeit and lose your streak", 2.5)
		task.delay(2.5, function()
			if os.clock() - leaveArmedAt >= 2.4 then
				leaveBtn.Text = "LEAVE"
			end
		end)
		return
	end
	leaveBtn.Text = "LEAVE"
	ToServer:FireServer("leave")
end
leaveBtn.Activated:Connect(pressLeave)
-- Gamepad: the View/Select button is LEAVE (same two-press confirm during a match).
ContextActionService:BindActionAtPriority("PourLeave", function(_, state)
	if state == Enum.UserInputState.Begin and leaveBtn.Visible and hud.Visible and mySeat then -- lobby: let Select through
		pressLeave()
		return Enum.ContextActionResult.Sink
	end
	return Enum.ContextActionResult.Pass
end, false, 3000, Enum.KeyCode.ButtonSelect)
do -- Gamepad selection ring in the house gold instead of the default.
	local sel = Instance.new("Frame")
	sel.BackgroundTransparency = 1
	sel.Size = UDim2.fromScale(1, 1)
	local st = Instance.new("UIStroke")
	st.Color = Color3.fromHex("FFD23F")
	st.Thickness = 4
	st.Parent = sel
	local cr = Instance.new("UICorner")
	cr.CornerRadius = UDim.new(0, 14)
	cr.Parent = sel
	player:WaitForChild("PlayerGui").SelectionImageObject = sel
end
rematchBtn.Activated:Connect(function()
	ToServer:FireServer("rematch")
end)

local tickSec = nil
local stopLockPulse = nil
local lastPreview = nil -- skip the preview writes while the whole-number draft is unchanged
RunService.RenderStepped:Connect(function(dt)
	local s = mySeat and snaps[mySeat.id]
	Sfx.pour(s and (backing and "back" or (pouring and "pour")) or "idle", draft / Config.BOTTLE)
	if not s then
		return
	end
	if s.phase == "Choosing" and s.deadline then
		local left = math.max(0, s.deadline - now())
		local secText = tostring(math.ceil(left))
		if timerText.Text ~= secText then
			timerText.Text = secText
		end
		setRing(left / (s.lastCall and Config.LAST_CALL_TIME or Config.CHOOSE_TIME))
		-- Last three seconds tick and LOCK IN pulses while you still have to lock.
		local sec = math.ceil(left)
		if sec ~= tickSec then
			tickSec = sec
			if sec >= 1 and sec <= 3 and not locked then
				Sfx.play("Tick", 1.5, 0.45)
				if not stopLockPulse then
					stopLockPulse = Style.pulse(lockBtn)
				end
			end
		end
	end
	if stopLockPulse and (locked or s.phase ~= "Choosing") then
		stopLockPulse()
		stopLockPulse = nil
		local sc = lockBtn:FindFirstChildOfClass("UIScale")
		if sc then
			sc.Scale = 1
		end
	end
	if s.phase == "Results" and resultsEnd and not s.rematch[mySeat.idx] then
		local n = math.max(0, math.ceil(resultsEnd - os.clock()))
		rematchBtn.Text = (s.rematch[3 - mySeat.idx] and "ACCEPT REMATCH" or "REMATCH") .. " (" .. n .. ")"
	end
	if s.phase == "Choosing" and s.deadline then
		local left = math.max(0, s.deadline - now())
		if left <= 0 then
			releasePour()
		end
	end
	if pouring or backing then
		if not canPour() then
			releasePour()
			return
		end
		local cap = s.bottle[mySeat.idx]
		draft = Rules.stepDraft(draft, dt, pouring, backing, Config, cap)
		if pouring and not backing and draft >= cap then
			releaseHold("pour")
		end
		sendDraft(false)
	end
	-- First-person view while choosing; on lock (or the clock) put everything down and cut back.
	local wantView = s.phase == "Choosing" and not locked and canPour()
	if wantView and not VM.active() then
		local w = W[mySeat.id]
		local lane = w.lanes[mySeat.idx]
		VM.enter({
			seat = lane.chair:FindFirstChild("Seat"),
			lane = lane.cupFill.Parent,
			get = function()
				local st = mySeat and snaps[mySeat.id]
				local left = st and st.bottle[mySeat.idx] or Config.BOTTLE
				local mode = backing and "back" or (pouring and "pour" or "idle")
				return draft / Config.BOTTLE, (left - math.floor(draft)) / Config.BOTTLE, mode, lane.cupFill.Color
			end,
		})
	elseif not wantView and VM.active() and not VM.exiting() then
		local id = mySeat.id
		VM.exit(function()
			if mySeat and mySeat.id == id then
				camOn = true
				setTableCamera(W[id])
			end
		end)
	end
	-- The pour view shows these numbers on the cup and bottle; the HUD copy returns once it is gone.
	local inView = VM.active() and not VM.exiting()
	pctPlate.Visible = not inView
	if inView ~= pourViewHud then
		pourViewHud = inView
		applyLayout()
	end
	local n = math.floor(draft)
	local key = (s.phase == "Choosing" and not locked) and (mySeat.id .. ":" .. n .. ":" .. s.bottle[mySeat.idx]) or nil
	if key and key ~= lastPreview then
		Guide.draft(n)
		myPct.Text = n .. "% IN CUP"
		-- Live private preview on my own cup and bottle only.
		local w = W[mySeat.id]
		setFill(w.lanes[mySeat.idx].cupFill, n / Config.BOTTLE)
		setFill(w.lanes[mySeat.idx].bottleFill, (s.bottle[mySeat.idx] - n) / Config.BOTTLE)
		w.lanes[mySeat.idx].left.Text = (s.bottle[mySeat.idx] - n) .. "%"
	end
	lastPreview = key
end)

ToServer:FireServer("hello")
