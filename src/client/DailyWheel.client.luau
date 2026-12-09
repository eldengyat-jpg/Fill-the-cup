-- Daily wheel (owner 2026-12-08): one free spin per UTC day. Opened by the SPIN rail tile in ShopClient
-- (OpenWheel event) or by any ProximityPrompt tagged "DailyWheel" (the lobby wheel model).
-- The server rolls and grants (ShopService "spinWheel"); this script only asks, then spins the wheel so
-- the pointer stops on the server's slice.
-- Look: common prizes get wide slices, rare ones thin (slice size follows sqrt of the odds, with a floor so
-- every prize stays readable). The real % chance of each slice is on its pill on the gold rim.
-- The wedges are a fan of thin rotated frames inside a round CanvasGroup (Roblox UI has no pie shapes).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local ProximityPromptService = game:GetService("ProximityPromptService")

local player = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Catalog = require(ReplicatedStorage.Shared:WaitForChild("Catalog"))
local Style = require(ReplicatedStorage.Shared:WaitForChild("Style"))
local ShopNet = ReplicatedStorage:WaitForChild("PourNet"):WaitForChild("Shop")
local Sfx = require(script.Parent:WaitForChild("Sfx"))
local Models = ReplicatedStorage:WaitForChild("PoLModels", 10)

local WHEEL = Config.WHEEL
local SPIN_TIME = 4.6 -- seconds of the main spin (Quint Out: fast start, long teasing slow-down)
local TURNS = 6 -- full turns before the stop
local WAIT_LIMIT = 4 -- seconds to wait for the server's answer before giving the button back
local MIN_SIZE = 2.4 -- slice size floor, in sqrt(%) units: keeps the rare slices (~30 deg) wide enough to read
local BULBS = 18
-- Coin slice colours in wheel order (Style ramps, so it matches the rail and shop). Chair slice: rainbow.
local RAMPS = { "info", "purple", "go", "premium", "pour", "pink", "danger" }
-- Prize art by coin amount (coin, then Catalog.PRIZE_ICONS: sack, cash bag, chest, gold bars, crown).
local ART = {
	[25] = Catalog.ICONS.coin,
	[50] = Catalog.ICONS.coin,
	[75] = Catalog.PRIZE_ICONS[1],
	[100] = Catalog.PRIZE_ICONS[2],
	[150] = Catalog.PRIZE_ICONS[3],
	[250] = Catalog.PRIZE_ICONS[4],
	[500] = Catalog.PRIZE_ICONS[5],
}

-- Slice angles: start and size in degrees, clockwise from the top.
local starts, sizes = {}, {}
do
	local total = 0
	for i, s in WHEEL do
		sizes[i] = math.max(math.sqrt(s.weight), MIN_SIZE)
		total += sizes[i]
	end
	local acc = 0
	for i in WHEEL do
		sizes[i] = sizes[i] / total * 360
		starts[i] = acc
		acc += sizes[i]
	end
end

local openEvent = script.Parent:FindFirstChild("OpenWheel") or Instance.new("BindableEvent")
openEvent.Name = "OpenWheel"
openEvent.Parent = script.Parent

local gui = Instance.new("ScreenGui")
gui.Name = "WheelHud"
gui.DisplayOrder = 7 -- above the shop HUD (5) and this window's own scrim (6)
gui.ResetOnSpawn = false
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

-- Dim shade under the window; it takes every tap, and tapping it closes the wheel.
local scrim = Instance.new("ScreenGui")
scrim.Name = "WheelScrim"
scrim.DisplayOrder = gui.DisplayOrder - 1
scrim.ResetOnSpawn = false
scrim.ScreenInsets = Enum.ScreenInsets.None
scrim.Enabled = false
scrim.Parent = gui.Parent
local shade = Instance.new("TextButton")
shade.AutoButtonColor = false
shade.Text = ""
shade.Selectable = false
shade.BackgroundColor3 = Color3.new(0, 0, 0)
shade.BackgroundTransparency = 0.45
shade.BorderSizePixel = 0
shade.Size = UDim2.fromScale(1, 1)
shade.Parent = scrim

local panel, body, close = Style.window(gui, "DAILY SPIN", "pour", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(0.72, 0.86),
	Visible = false,
	ZIndex = 5,
})
local limit = Instance.new("UISizeConstraint")
limit.MaxSize = Vector2.new(820, 600)
limit.Parent = panel
local fit = Instance.new("UIScale")
fit.Parent = panel
-- Short screens draw the window smaller; the logical size grows to match so the layout still fits.
local function refit()
	local s = math.clamp(gui.AbsoluteSize.Y / 600, 0.7, 1) -- 0.7 floor keeps 20 px text >= 14 px drawn
	fit.Scale = s
	panel.Size = UDim2.fromScale(0.72 / s, 0.86 / s)
end
refit()
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(refit)

-- Free cursor while open (works in first person too).
local modal = Instance.new("TextButton")
modal.Modal = true
modal.BackgroundTransparency = 1
modal.Text = ""
modal.Size = UDim2.fromOffset(0, 0)
modal.Parent = panel

local Z = body.ZIndex + 1

local function circle(parent, scale, color, z)
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.5, 0.5)
	f.Size = UDim2.fromScale(scale, scale)
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.ZIndex = z
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = f
	f.Parent = parent
	return f
end

local function gradient(parent, top, bottom, rotation)
	local g = Instance.new("UIGradient")
	g.Rotation = rotation or 90
	g.Color = ColorSequence.new(top, bottom)
	g.Parent = parent
	return g
end

-- Centre `f` at radius r (fraction of the parent's size) along `angle` (0 = straight up, clockwise),
-- turned so its top points outward.
local function polar(f, angle, r)
	local a = math.rad(angle)
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.5 + r * math.sin(a), 0.5 - r * math.cos(a))
	f.Rotation = angle
end

-- Width of a slice of `deg` degrees at radius r, as a fraction of the wheel size.
local function arc(deg, r)
	return 2 * r * math.sin(math.rad(deg) / 2)
end

local function pct(w)
	return ("%g%%"):format(w)
end

-- 3D preview of a PoLModels chair in a ViewportFrame (same camera as the SKINS cards). Returns the
-- model so callers can turn it, or nil if the model is missing.
local function chairView(vp, chairId)
	vp.BackgroundTransparency = 1
	vp.Ambient = Color3.fromRGB(190, 190, 200)
	vp.LightColor = Color3.new(1, 1, 1)
	vp.LightDirection = Vector3.new(-0.6, -1, 0.8)
	local c = Catalog.chairById[chairId]
	local src = Models and c and Models:FindFirstChild(c.model)
	if not src then
		return nil
	end
	local m = src:Clone()
	m:PivotTo(CFrame.new())
	m.Parent = vp
	local cam = Instance.new("Camera")
	cam.FieldOfView = 30
	cam.CFrame = CFrame.lookAt(Vector3.new(4.5, 4.6, -10), Vector3.new(0, 2.6, 0)) -- chairs face -Z
	cam.Parent = vp
	vp.CurrentCamera = cam
	return m
end

---------------------------------------------------------------- wheel (left)
local holder = Instance.new("Frame")
holder.BackgroundTransparency = 1
holder.AnchorPoint = Vector2.new(0.5, 0.5)
holder.Position = UDim2.fromScale(0.3, 0.52)
holder.Size = UDim2.fromScale(0.54, 0.86)
holder.ZIndex = Z
holder.Parent = body
local square = Instance.new("UIAspectRatioConstraint")
square.AspectRatio = 1
square.Parent = holder

-- Static marquee frame behind the disc: ink outline, gold band, chasing bulbs.
circle(holder, 1.13, Style.INK, Z)
local band = circle(holder, 1.1, Style.WHITE, Z + 1)
gradient(band, Style.ROLES.premium[1], Style.ROLES.premium[3])
local bulbs = {}
local BULB_ON, BULB_OFF = Color3.fromHex("FFFBE0"), Color3.fromHex("C98A12")
for i = 1, BULBS do
	local b = circle(holder, 0.032, BULB_OFF, Z + 2)
	polar(b, (i - 0.5) * 360 / BULBS, 0.525)
	Style.stroke(b, 1.5, Style.INK)
	bulbs[i] = b
end

-- The disc spins as one rendered texture (CanvasGroup), clipped round by its UICorner.
-- Layers out from the hub: wedges (to r 0.42), ink line, gold rim with % pills (to r 0.48), ink edge.
local disc = Instance.new("CanvasGroup")
disc.AnchorPoint = Vector2.new(0.5, 0.5)
disc.Position = UDim2.fromScale(0.5, 0.5)
disc.Size = UDim2.fromScale(1, 1)
disc.BackgroundColor3 = Style.INK
disc.BorderSizePixel = 0
disc.ZIndex = Z + 3
local discCorner = Instance.new("UICorner")
discCorner.CornerRadius = UDim.new(0.5, 0)
discCorner.Parent = disc
local rim = circle(disc, 0.96, Style.WHITE, 1)
gradient(rim, Style.GOLD, Style.ROLES.premium[2], 0)
circle(disc, 0.86, Style.INK, 2)

local R = 0.42 -- wedge radius
local labels = {} -- slice -> UIScale of its prize (popped on a win)
local turning = {} -- chair models turned slowly while open (the jackpot card only: one inside the disc would redraw the whole CanvasGroup every frame)
local ramp = 0
for i, s in WHEEL do
	local start, size = starts[i], sizes[i]
	local c
	if not s.chair then
		ramp += 1
		c = Style.ROLES[RAMPS[(ramp - 1) % #RAMPS + 1]]
	end
	-- Spokes about 2.5 degrees apart; each is light at the rim and deeper toward the hub.
	local n = math.max(3, math.ceil(size / 2.5))
	local w = arc(size / n, R) * 1.45 -- a little wider than the gap at the rim, so no seams
	for k = 0, n - 1 do
		local f = Instance.new("Frame")
		f.BorderSizePixel = 0
		f.BackgroundColor3 = Style.WHITE
		f.Size = UDim2.fromScale(w, R + 0.01)
		f.ZIndex = 3
		polar(f, start + (k + 0.5) * size / n, (R + 0.01) / 2)
		if c then
			gradient(f, c[1], c[2])
		else -- chair slice: a pastel rainbow sweep, so the mythic slice reads special at a glance
			local hue = Color3.fromHSV(k / n * 0.8, 0.45, 1)
			gradient(f, hue, Color3.fromHSV(k / n * 0.8, 0.7, 0.95))
		end
		f.Parent = disc
	end
	local d = Instance.new("Frame") -- divider on the slice's leading edge
	d.BorderSizePixel = 0
	d.BackgroundColor3 = Style.INK
	d.Size = UDim2.fromScale(0.011, R)
	d.ZIndex = 4
	polar(d, start, R / 2)
	d.Parent = disc

	local mid = start + size / 2
	-- % pill on the gold rim.
	local pill = Instance.new("Frame")
	pill.BackgroundColor3 = Style.INK
	pill.BackgroundTransparency = 0.1
	pill.BorderSizePixel = 0
	pill.Size = UDim2.fromScale(math.min(0.12, arc(size, 0.455) * 0.8), 0.045)
	pill.ZIndex = 5
	polar(pill, mid, 0.455)
	local pc = Instance.new("UICorner")
	pc.CornerRadius = UDim.new(0.5, 0)
	pc.Parent = pill
	Style.label(pill, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.86, 0.8),
		Text = pct(s.weight),
		TextColor3 = s.chair and Style.ROLES.pink[1] or Style.WHITE,
		ZIndex = 6,
	}, { stroke = 0 })
	pill.Parent = disc

	-- Prize: amount near the rim, its art below it (the chair slice shows the 3D chair).
	local lab = Instance.new("Frame")
	lab.BackgroundTransparency = 1
	local lw = math.min(0.2, arc(size, 0.3) * 0.9)
	lab.Size = UDim2.fromScale(lw, 0.26)
	lab.ZIndex = 5
	polar(lab, mid, 0.29)
	local sc = Instance.new("UIScale")
	sc.Parent = lab
	Style.label(lab, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromScale(1, 0.24),
		Text = s.chair and string.upper(Catalog.chairById[s.chair].name) or Style.cash(s.coins),
		ZIndex = 7,
	}, { stroke = 2.5 })
	local holderArt = Instance.new("Frame")
	holderArt.BackgroundTransparency = 1
	holderArt.AnchorPoint = Vector2.new(0.5, 0)
	holderArt.Position = UDim2.fromScale(0.5, 0.26)
	holderArt.Size = UDim2.fromScale(1, 0.7)
	holderArt.ZIndex = 6
	holderArt.Parent = lab
	local artFit = Instance.new("UIAspectRatioConstraint")
	artFit.Parent = holderArt
	local art
	if s.chair then
		art = Instance.new("ViewportFrame")
		if not chairView(art, s.chair) then
			art:Destroy()
			art = nil
		end
	end
	if not art then
		art = Instance.new("ImageLabel")
		art.BackgroundTransparency = 1
		art.ScaleType = Enum.ScaleType.Fit
		art.Image = s.chair and Catalog.ICONS.chair or ART[s.coins] or Catalog.ICONS.coin
	end
	art.Size = UDim2.fromScale(1, 1)
	art.ZIndex = 6
	art.Parent = holderArt
	lab.Parent = disc
	labels[i] = sc
end
disc.Parent = holder

-- Soft gloss over the top half (static, so the wheel reads as a shiny plate while it turns).
local gloss = circle(holder, 0.84, Style.WHITE, Z + 4)
gloss.BackgroundTransparency = 0
local glossFade = Instance.new("UIGradient")
glossFade.Rotation = 90
glossFade.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.72),
	NumberSequenceKeypoint.new(0.45, 0.94),
	NumberSequenceKeypoint.new(0.5, 1),
	NumberSequenceKeypoint.new(1, 1),
})
glossFade.Parent = gloss

-- Hub and pointer pin (round cap with a tip that points down into the wheel).
local hub = circle(holder, 0.17, Style.WHITE, Z + 5)
gradient(hub, Style.ROLES.premium[1], Style.ROLES.premium[2])
Style.stroke(hub, 3, Style.INK)
local hubIcon = Instance.new("ImageLabel")
hubIcon.BackgroundTransparency = 1
hubIcon.ScaleType = Enum.ScaleType.Fit
hubIcon.Image = Catalog.ICONS.star
hubIcon.AnchorPoint = Vector2.new(0.5, 0.5)
hubIcon.Position = UDim2.fromScale(0.5, 0.5)
hubIcon.Size = UDim2.fromScale(0.72, 0.72)
hubIcon.ZIndex = Z + 6
hubIcon.Parent = hub
local hubScale = Instance.new("UIScale")
hubScale.Parent = hub

local pin = Instance.new("Frame")
pin.BackgroundTransparency = 1
pin.AnchorPoint = Vector2.new(0.5, 0.5)
pin.Position = UDim2.fromScale(0.5, 0.015)
pin.Size = UDim2.fromScale(0.12, 0.12)
pin.ZIndex = Z + 7
pin.Parent = holder
local tip = Instance.new("Frame")
tip.AnchorPoint = Vector2.new(0.5, 0.5)
tip.Position = UDim2.fromScale(0.5, 0.66)
tip.Size = UDim2.fromScale(0.58, 0.58)
tip.Rotation = 45
tip.BackgroundColor3 = Style.WHITE
tip.BorderSizePixel = 0
tip.ZIndex = Z + 7
gradient(tip, Style.ROLES.danger[1], Style.ROLES.danger[2], 45)
Style.corner(tip, 4)
Style.stroke(tip, 3, Style.INK)
tip.Parent = pin
local cap = circle(pin, 0.8, Style.WHITE, Z + 8)
cap.Position = UDim2.fromScale(0.5, 0.42)
gradient(cap, Style.ROLES.danger[1], Style.ROLES.danger[2])
Style.stroke(cap, 3, Style.INK)
local shine = circle(cap, 0.3, Style.WHITE, Z + 9)
shine.Position = UDim2.fromScale(0.36, 0.34)
shine.BackgroundTransparency = 0.3

---------------------------------------------------------------- side column (right)
local side = Instance.new("Frame")
side.BackgroundTransparency = 1
side.Position = UDim2.fromScale(0.62, 0)
side.Size = UDim2.fromScale(0.38, 1)
side.ZIndex = Z
side.Parent = body

local function text(parent, props, stroke)
	props.ZIndex = props.ZIndex or Z + 2
	return Style.label(parent, props, { stroke = stroke or 2.5 })
end

-- Jackpot card: the mythic prize, turning in 3D, with its odds (same card look as SKINS).
local cloud
for _, s in WHEEL do
	cloud = cloud or (s.chair and s)
end
if cloud then
	local c = Catalog.chairById[cloud.chair]
	local pink = Style.ROLES.pink
	local card = Instance.new("Frame")
	card.BackgroundColor3 = Style.WHITE
	card.BorderSizePixel = 0
	card.Position = UDim2.fromScale(0, 0.02)
	card.Size = UDim2.fromScale(1, 0.5)
	card.ZIndex = Z
	Style.corner(card, 12)
	Style.stroke(card, 3)
	gradient(card, pink[1]:Lerp(Style.WHITE, 0.15), pink[3])
	card.Parent = side
	local tag = Instance.new("Frame")
	tag.AutomaticSize = Enum.AutomaticSize.X
	tag.Position = UDim2.fromOffset(8, 8)
	tag.Size = UDim2.fromOffset(0, 30)
	tag.BackgroundColor3 = pink[3]
	tag.BorderSizePixel = 0
	tag.ZIndex = Z + 2
	Style.corner(tag, 14)
	Style.stroke(tag, 2.5, Style.INK, Enum.ApplyStrokeMode.Border)
	local tpad = Instance.new("UIPadding")
	tpad.PaddingLeft = UDim.new(0, 12)
	tpad.PaddingRight = UDim.new(0, 12)
	tpad.Parent = tag
	local tl = text(tag, { Size = UDim2.fromOffset(0, 30), AutomaticSize = Enum.AutomaticSize.X, Text = "MYTHIC · " .. pct(cloud.weight), ZIndex = Z + 3 }, 2)
	tl.TextScaled = false
	tl.TextSize = 20
	tag.Parent = card
	local vp = Instance.new("ViewportFrame")
	vp.AnchorPoint = Vector2.new(0.5, 0)
	vp.Position = UDim2.fromScale(0.5, 0.14)
	vp.Size = UDim2.fromScale(0.9, 0.6)
	vp.ZIndex = Z + 1
	vp.Parent = card
	local m = chairView(vp, cloud.chair)
	if m then
		table.insert(turning, m)
	end
	text(card, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -34), Size = UDim2.new(0.9, 0, 0, 34), Text = string.upper(c.name) .. " CHAIR" }, 3)
	text(card, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.new(0.9, 0, 0, 22), Text = "Own it? Get " .. Style.cash(cloud.dupeCoins), TextColor3 = Style.MID }, 2)
end

local result = text(side, { Position = UDim2.fromScale(0, 0.54), Size = UDim2.fromScale(1, 0.1), Text = "", TextColor3 = Style.CASH }, 3.5)
local resultSub = text(side, { Position = UDim2.fromScale(0, 0.64), Size = UDim2.fromScale(1, 0.055), Text = "", TextColor3 = Style.MID }, 2)
local resultScale = Instance.new("UIScale")
resultScale.Parent = result

local spinBtn = Style.slab(side, "SPIN!", "go", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -34),
	Size = UDim2.new(0.94, 0, 0.17, 0),
	ZIndex = Z + 1,
})
local status = text(side, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 24), Text = "", TextColor3 = Style.MID }, 2)

---------------------------------------------------------------- state
local ready = false -- server says today's spin is unused (profile.wheelReady)
local waiting = false -- asked the server, no answer yet
local spinning = false
local spunOn = nil -- UTC day we last saw the spin as used; a new day asks the server again
local stopPulse = nil

local function utcDay()
	return os.date("!%Y-%m-%d")
end

local function countdown()
	local left = 86400 - os.time() % 86400
	return ("%02d:%02d:%02d"):format(left // 3600, left % 3600 // 60, left % 60)
end

local function render()
	local busy = waiting or spinning
	if busy then
		spinBtn.Text = "SPINNING..."
		status.Text = "Good luck!"
	elseif ready then
		spinBtn.Text = "SPIN!"
		status.Text = "1 free spin every day"
	else
		spinBtn.Text = "SPUN TODAY"
		status.Text = "Next spin in " .. countdown()
	end
	Style.setRole(spinBtn, (ready and not busy) and "go" or "done")
	Style.setDim(spinBtn, busy or not ready)
	if ready and not busy and panel.Visible then
		stopPulse = stopPulse or Style.pulse(spinBtn)
	elseif stopPulse then
		stopPulse()
		stopPulse = nil
		spinBtn.UIScale.Scale = 1
	end
end

-- Bulbs chase slowly while idle, race while spinning, and all blink together on a win.
local bulbMode = "idle"
local function setBulbs(phase)
	for i, b in bulbs do
		local on = bulbMode == "win" and phase % 2 == 0 or bulbMode ~= "win" and (i + phase) % 3 == 0
		b.BackgroundColor3 = on and BULB_ON or BULB_OFF
	end
end
setBulbs(0)

local function kickPointer()
	if Style.reduced() then
		return
	end
	pin.Rotation = -16 -- the passing divider shoves the tip; it springs back
	TweenService:Create(pin, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Rotation = 0 }):Play()
end

-- Slice under the pointer for a disc rotation.
local function sliceAt(rot)
	local theta = (-rot) % 360
	for i = #WHEEL, 1, -1 do
		if theta >= starts[i] then
			return i
		end
	end
	return 1
end

local function showResult(slice, dupe)
	local s = WHEEL[slice]
	local big = s.chair ~= nil or s.coins >= 250
	local coins = s.coins or (dupe and s.dupeCoins) or 0
	bulbMode = "win"
	if panel.Visible then
		Sfx.play(big and "PrizeRare" or "PrizeLand")
		Style.confetti(gui, s.chair and 80 or big and 45 or 20)
	end
	if s.chair and not dupe then
		result.Text = "MYTHIC!"
		result.TextColor3 = Style.ROLES.pink[1]
		resultSub.Text = string.upper(Catalog.chairById[s.chair].name) .. " CHAIR UNLOCKED"
	else
		result.TextColor3 = Style.CASH
		resultSub.Text = dupe and ("ALREADY OWN " .. string.upper(Catalog.chairById[s.chair].name)) or "ADDED TO YOUR CASH"
		if Style.reduced() then
			result.Text = "+" .. Style.cash(coins)
		else
			local n = Instance.new("NumberValue") -- count up: the number rolls in, then pops
			n.Changed:Connect(function(v)
				result.Text = "+" .. Style.cash(v)
			end)
			result.Text = "+$0"
			local tw = TweenService:Create(n, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Value = coins })
			tw.Completed:Once(function()
				n:Destroy()
			end)
			tw:Play()
		end
	end
	if not Style.reduced() then
		labels[slice].Scale = 1.35
		TweenService:Create(labels[slice], TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.15 }):Play()
		resultScale.Scale = 0.4
		TweenService:Create(resultScale, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		hubScale.Scale = 1.25
		TweenService:Create(hubScale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
	spinning = false
	render()
end

local function spinTo(slice, dupe)
	waiting = false
	spinning = true
	bulbMode = "spin"
	render()
	-- Land somewhere in the middle 60% of the slice, so it never sits on a line.
	local theta = starts[slice] + sizes[slice] * Random.new():NextNumber(0.2, 0.8)
	local start = disc.Rotation
	local goal = start + TURNS * 360
	goal += (-theta - goal) % 360
	if Style.reduced() then
		disc.Rotation = goal % 360
		showResult(slice, dupe)
		return
	end
	Sfx.play("Whoosh")
	-- Tiny wind-up backwards, then the spin. A tick and a pointer kick each time a divider passes.
	local last, lastTick = sliceAt(disc.Rotation), 0
	local ticker = RunService.RenderStepped:Connect(function()
		local now = sliceAt(disc.Rotation)
		if now ~= last then
			last = now
			if os.clock() - lastTick > 0.045 then -- at full speed dividers pass faster than a sound can play
				lastTick = os.clock()
				Sfx.play("PrizeTick")
				kickPointer()
			end
		end
	end)
	local windUp = TweenService:Create(disc, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Rotation = start - 14 })
	local main = TweenService:Create(disc, TweenInfo.new(SPIN_TIME, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Rotation = goal })
	windUp.Completed:Once(function()
		main:Play()
	end)
	main.Completed:Once(function()
		ticker:Disconnect()
		disc.Rotation = goal % 360 -- keep the number small; same picture
		showResult(slice, dupe)
	end)
	windUp:Play()
end

local function clearResult()
	result.Text, resultSub.Text = "", ""
	for _, sc in labels do
		sc.Scale = 1
	end
end

local waitToken = 0
local lastHello = 0
spinBtn.Activated:Connect(function()
	if not ready or waiting or spinning then
		return
	end
	waiting = true
	clearResult()
	render()
	-- The server drops shop requests closer than 0.25 s apart; opening the window just sent "hello".
	task.delay(math.max(0, 0.3 - (os.clock() - lastHello)), function()
		ShopNet:FireServer("spinWheel")
	end)
	waitToken += 1
	local my = waitToken
	task.delay(WAIT_LIMIT, function()
		if waiting and waitToken == my then -- refused (already spun, saving off): the server sent a toast
			waiting = false
			render()
		end
	end)
end)

ShopNet.OnClientEvent:Connect(function(kind, data)
	if kind == "profile" then
		ready = data.wheelReady == true and data.ready == true
		if not ready then
			spunOn = utcDay()
		end
		render()
	elseif kind == "wheel" and typeof(data) == "table" and WHEEL[data.slice] then
		ready = false
		spunOn = utcDay()
		spinTo(data.slice, data.dupe == true)
	end
end)

---------------------------------------------------------------- open / close
local loop = nil
local seated = false
local function setOpen(open)
	if open == panel.Visible or (open and seated) then
		return
	end
	panel.Visible = open
	scrim.Enabled = open
	Style.blur(open)
	if not open and player:GetAttribute("OpenWindow") == "wheel" then
		player:SetAttribute("OpenWindow", nil) -- the lobby rail and cash show again
	end
	if open then
		-- ShopClient hides the rail and cash (no prize spoiler); settings / TROLL close (one window at a time).
		player:SetAttribute("OpenWindow", "wheel")
		ShopNet:FireServer("hello") -- fresh wheelReady
		lastHello = os.clock()
		if not spinning then
			bulbMode = "idle"
			clearResult()
		end
		render()
		Style.popIn(panel, fit.Scale)
		local t, phase, sec, yaw = 0, 0, os.time(), 0
		loop = RunService.RenderStepped:Connect(function(dt)
			t += dt
			local step = bulbMode == "spin" and 0.06 or bulbMode == "win" and 0.18 or 0.35
			if t >= step and not Style.reduced() then
				t = 0
				phase += 1
				setBulbs(phase)
			end
			if not Style.reduced() then
				yaw += dt * 0.8
				for _, m in turning do
					m:PivotTo(CFrame.Angles(0, yaw, 0))
				end
			end
			if os.time() ~= sec then -- once a second: countdown text, and a new UTC day asks again
				sec = os.time()
				if spunOn and spunOn ~= utcDay() then
					spunOn = nil
					ShopNet:FireServer("hello")
				end
				if not ready and not waiting and not spinning then
					status.Text = "Next spin in " .. countdown()
				end
			end
		end)
		ContextActionService:BindActionAtPriority("WheelClose", function(_, state)
			if state == Enum.UserInputState.Begin and not UserInputService:GetFocusedTextBox() then
				setOpen(false)
			end
			return Enum.ContextActionResult.Sink
		end, false, 3000, Enum.KeyCode.ButtonB, Enum.KeyCode.Backspace)
		if UserInputService.GamepadEnabled then
			GuiService.SelectedObject = spinBtn
		end
	else
		if loop then
			loop:Disconnect()
			loop = nil
		end
		render() -- stops the button pulse
		ContextActionService:UnbindAction("WheelClose")
		if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(panel) then
			GuiService.SelectedObject = nil
		end
	end
end
close.Activated:Connect(function()
	setOpen(false)
end)
shade.Activated:Connect(function()
	setOpen(false)
end)
openEvent.Event:Connect(function()
	setOpen(not panel.Visible)
end)
player:GetAttributeChangedSignal("OpenWindow"):Connect(function()
	if player:GetAttribute("OpenWindow") ~= "wheel" then
		setOpen(false)
	end
end)
-- The lobby wheel model: give it a ProximityPrompt tagged "DailyWheel" (CollectionService) to open this.
ProximityPromptService.PromptTriggered:Connect(function(prompt)
	if prompt:HasTag("DailyWheel") then
		setOpen(true)
	end
end)

-- Close while seated at a table (the match HUD owns the screen then).
task.spawn(function()
	local matchHud = player.PlayerGui:WaitForChild("PourHud"):WaitForChild("Match")
	local function sync()
		seated = matchHud.Visible
		if seated then
			setOpen(false)
		end
	end
	matchHud:GetPropertyChangedSignal("Visible"):Connect(sync)
	sync()
end)

render()
