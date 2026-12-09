-- Pre-match prize roll (owner 2026-12-07): a reel of cash prizes spins and lands on the tier the
-- server already rolled. Five rarities from Config.PRIZES; odds shown under the reel.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Style = require(Shared:WaitForChild("Style"))
local Sfx = require(script.Parent:WaitForChild("Sfx"))

local PrizeRoll = {}

local RARITY = {
	Color3.fromHex("B0B7C3"), -- common
	Color3.fromHex("5BD16B"), -- uncommon
	Color3.fromHex("3EA6FF"), -- rare
	Color3.fromHex("B35CFF"), -- epic
	Color3.fromHex("FFC83D"), -- legendary
}
PrizeRoll.RARITY = RARITY

local GOLD = Color3.fromHex("FFD23A")
local Catalog = require(Shared:WaitForChild("Catalog"))

-- Draw tier `i`'s icon inside `holder` (a square frame). Art: assets/ui/icons2/prize_*.png.
function PrizeRoll.icon(holder, i)
	local img = Instance.new("ImageLabel")
	img.BackgroundTransparency = 1
	img.Size = UDim2.fromScale(1, 1)
	img.ScaleType = Enum.ScaleType.Fit
	img.Image = Catalog.PRIZE_ICONS[i] or Catalog.PRIZE_ICONS[1]
	img.ZIndex = holder.ZIndex + 1
	img.Parent = holder
end

local CARD_W, CARD_H, GAP = 118, 150, 10
local PITCH = CARD_W + GAP
local WINDOW_H = CARD_H + 16

-- Spin timing (s). Lands at SPIN + TEASE + 0.6 * SETTLE = 2.69 s, fully settled at 2.83 s: the result shows ~1.3 s of the 4.0 s panel.
local SPIN, TEASE, SETTLE = 2.3, 0.18, 0.35
-- Near miss: the reel overshoots toward the next (better) card and creeps on, then settles back.
-- Both keep the pointers on the prize card's edge (59 px past its centre), so the next card never "counts".
local OVERSHOOT, CREEP = 0.36 * PITCH, 0.44 * PITCH
local TICK_CARDS = 6 -- only the last few cards tick, so the fast part is not a buzz

-- Landing effects grow with the tier (owner 2026-12-08). pop: card scale; shine: light sweep across the card;
-- rings: shockwaves from the card; shake: panel jolt in px; flash: start transparency of a full-screen flash.
local FX = {
	{ pop = 1.10, shine = false, rings = 0, confetti = 0, shake = 0 }, -- common
	{ pop = 1.14, shine = true, rings = 0, confetti = 0, shake = 0 }, -- uncommon
	{ pop = 1.18, shine = true, rings = 1, confetti = 0, shake = 0 }, -- rare
	{ pop = 1.22, shine = true, rings = 2, confetti = 40, shake = 4, flash = 0.75 }, -- epic
	{ pop = 1.28, shine = true, rings = 3, confetti = 100, shake = 8, flash = 0.45 }, -- legendary
}

-- Card k of the reel, placed by hand (no UIListLayout) so a card's UIScale never pushes its neighbours.
local function card(parent, i, k)
	local c = Instance.new("Frame")
	c.Name = "Card"
	c.AnchorPoint = Vector2.new(0.5, 0.5)
	c.Position = UDim2.new(0, (k - 1) * PITCH + CARD_W / 2, 0.5, 0)
	c.Size = UDim2.fromOffset(CARD_W, CARD_H)
	c.BackgroundColor3 = Style.WHITE -- coloured by the Tint gradient
	c.BorderSizePixel = 0
	c.ClipsDescendants = true -- keeps the landing shine inside the card
	c.ZIndex = 52
	Style.corner(c, 10)
	local st = Style.stroke(c, 3, RARITY[i])
	st.Name = "Rim"
	local tint = Instance.new("UIGradient") -- tier-tinted body, lighter at the top
	tint.Name = "Tint"
	tint.Color = ColorSequence.new(Style.DUSK_HI:Lerp(RARITY[i], 0.4), Style.DUSK_HI)
	tint.Rotation = 90
	tint.Parent = c
	local holder = Instance.new("Frame")
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0)
	holder.Position = UDim2.new(0.5, 0, 0, 8)
	holder.Size = UDim2.fromOffset(100, 98)
	holder.ZIndex = 53
	holder.Parent = c
	PrizeRoll.icon(holder, i)
	Style.label(c, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -8),
		Size = UDim2.new(0.9, 0, 0, 34),
		Text = Style.cash(Config.PRIZES[i].coins),
		TextColor3 = i == 5 and GOLD or Style.CASH,
		ZIndex = 56,
	}, { stroke = 3 })
	local shade = Instance.new("Frame") -- dims cards away from the pointers
	shade.Name = "Shade"
	shade.Size = UDim2.fromScale(1, 1)
	shade.BackgroundColor3 = Style.INK
	shade.BackgroundTransparency = 0.44
	shade.BorderSizePixel = 0
	shade.ZIndex = 60
	Style.corner(shade, 10)
	shade.Parent = c
	local sc = Instance.new("UIScale")
	sc.Parent = c
	c.Parent = parent
	return c
end

-- One of the two pointers on the reel's centre line: a triangle cut from a rotated square by a CanvasGroup
-- (plain frames do not clip rotated children). down: the top pointer, pointing down into the reel.
local function pointer(window, down)
	local g = Instance.new("CanvasGroup")
	g.AnchorPoint = Vector2.new(0.5, down and 0 or 1)
	g.Position = UDim2.new(0.5, 0, down and 0 or 1, 0)
	g.Size = UDim2.fromOffset(32, 17)
	g.BackgroundTransparency = 1
	g.ZIndex = 58
	local d = Instance.new("Frame")
	d.AnchorPoint = Vector2.new(0.5, 0.5)
	d.Position = UDim2.fromScale(0.5, down and 0 or 1)
	d.Size = UDim2.fromOffset(21, 21)
	d.Rotation = 45
	d.BackgroundColor3 = GOLD
	d.BorderSizePixel = 0
	Style.stroke(d, 2, Style.INK)
	d.Parent = g
	g.Parent = window
	return g, d
end

local function weightedTier(rng)
	local total = 0
	for _, p in Config.PRIZES do
		total += p.weight
	end
	local r = rng:NextNumber() * total
	for i, p in Config.PRIZES do
		r -= p.weight
		if r < 0 then
			return i
		end
	end
	return 1
end

-- Plays the roll on `gui`, landing on `tier`. Returns at once; the panel removes itself after `secs`.
-- instant: joined mid-Ready, so skip the reel and show the result. Reduced motion does the same; Reduced
-- flashes keeps the reel and only drops the screen flash and shake.
function PrizeRoll.play(gui, tier, secs, instant)
	local old = gui:FindFirstChild("PrizeRoll")
	if old then
		old:Destroy()
	end
	local calm = instant or Style.reduced()
	if calm then -- live diagnosis (F9 console): why the reel was skipped
		print(("[PrizeRoll] reel skipped: lateJoin=%s robloxReducedMotion=%s inGameReducedMotion=%s"):format(
			tostring(instant), tostring(game:GetService("GuiService").ReducedMotionEnabled),
			tostring(game:GetService("Players").LocalPlayer:GetAttribute("ReducedMotion"))))
	end
	local spin = calm and 0 or math.min(SPIN, secs - 1.7)
	local panel = Style.panel(gui, {
		Name = "PrizeRoll",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.47),
		Size = UDim2.fromOffset(600, 300),
		BackgroundTransparency = 0.08,
		ZIndex = 50,
	}, 16)
	local fit = Instance.new("UIScale") -- shrink on small screens so the reel always fits
	fit.Scale = math.clamp(math.min(gui.AbsoluteSize.X / 640, gui.AbsoluteSize.Y / 360), 0.55, 1)
	fit.Parent = panel
	local header = Style.label(panel, {
		Position = UDim2.new(0, 0, 0, 10),
		Size = UDim2.new(1, 0, 0, 36),
		Text = "OPPONENT FOUND!",
		TextColor3 = GOLD,
		ZIndex = 51,
	}, { stroke = 3 })
	local window = Instance.new("Frame")
	window.AnchorPoint = Vector2.new(0.5, 0)
	window.Position = UDim2.new(0.5, 0, 0, 54)
	window.Size = UDim2.new(1, -24, 0, WINDOW_H)
	window.BackgroundColor3 = Style.INK
	window.BackgroundTransparency = 0.3
	window.ClipsDescendants = true
	window.ZIndex = 51
	Style.corner(window, 12)
	window.Parent = panel
	local reel = Instance.new("Frame")
	reel.BackgroundTransparency = 1
	reel.Size = UDim2.new(0, 0, 1, 0)
	reel.ZIndex = 52
	reel.Parent = window
	-- Cosmetic filler cards follow the real odds; the stopping card is the server's roll.
	local rng = Random.new()
	local N, STOP = 40, 34
	local cards = {}
	for k = 1, N do
		-- The card just past the stop is one tier better, for the near-miss creep (cosmetic only).
		local shown = k == STOP and tier or (k == STOP + 1 and tier < #Config.PRIZES and tier + 1) or weightedTier(rng)
		cards[k] = card(reel, shown, k)
	end
	-- Soft dark fades at both ends of the reel, so cards slide in and out instead of popping at the edge.
	for _, right in { false, true } do
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(right and 1 or 0, 0)
		f.Position = UDim2.fromScale(right and 1 or 0, 0)
		f.Size = UDim2.new(0, 120, 1, 0)
		f.BackgroundColor3 = Style.INK
		f.BorderSizePixel = 0
		f.ZIndex = 57
		Style.corner(f, 12)
		local gr = Instance.new("UIGradient")
		gr.Transparency = NumberSequence.new(right and 1 or 0.05, right and 0.05 or 1)
		gr.Parent = f
		f.Parent = window
	end
	local topPin, topTip = pointer(window, true)
	local botPin, botTip = pointer(window, false)
	local topHome, botHome = topPin.Position, botPin.Position
	local result = Style.label(panel, {
		Position = UDim2.new(0, 0, 0, 54 + CARD_H + 22),
		Size = UDim2.new(1, 0, 0, 32),
		Text = "",
		TextColor3 = RARITY[tier],
		ZIndex = 51,
	}, { stroke = 3 })
	local odds = {}
	for _, p in Config.PRIZES do
		table.insert(odds, ("%s %d%%"):format(p.rarity:sub(1, 1) .. p.rarity:sub(2):lower(), p.weight))
	end
	Style.label(panel, {
		Position = UDim2.new(0, 0, 1, -34),
		Size = UDim2.new(1, 0, 0, 26), -- 26 x the 0.55 small-screen scale = 14 px minimum
		Text = "Odds: " .. table.concat(odds, " · "),
		TextColor3 = Style.MID,
		ZIndex = 51,
	}, { stroke = 2 })

	-- Centre of card k inside the window, as a reel X offset; a positive lean pushes on toward card k + 1.
	local windowW = 600 - 24
	local function xFor(k, lean)
		return windowW / 2 - ((k - 1) * PITCH + CARD_W / 2) - lean
	end
	-- The card under the pointers grows a touch and stays bright; the rest dim with distance (capped at 2 cards).
	local function focus(x)
		local mid = windowW / 2 - x -- pointer position in reel coordinates
		local near = math.floor(mid / PITCH) + 1
		for k = math.max(1, near - 3), math.min(N, near + 3) do
			local d = math.min(math.abs((k - 1) * PITCH + CARD_W / 2 - mid) / PITCH, 2)
			cards[k].UIScale.Scale = 1 + 0.06 * math.max(0, 1 - d)
			cards[k].Shade.BackgroundTransparency = 1 - 0.28 * d
		end
	end
	local function nudge(pin, home, dy) -- fixed home: ticks can overlap mid-tween
		pin.Position = home + UDim2.fromOffset(0, dy)
		TweenService:Create(pin, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = home }):Play()
	end
	-- Landing effects (full motion only).
	local function shine(c)
		local s = Instance.new("Frame")
		s.AnchorPoint = Vector2.new(0.5, 0.5)
		s.Position = UDim2.fromScale(-0.3, 0.5)
		s.Size = UDim2.fromScale(0.45, 1.4)
		s.BackgroundColor3 = Style.WHITE
		s.BorderSizePixel = 0
		s.ZIndex = 59
		local g = Instance.new("UIGradient")
		g.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0.45),
			NumberSequenceKeypoint.new(1, 1),
		})
		g.Rotation = 20
		g.Parent = s
		s.Parent = c
		TweenService:Create(s, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.fromScale(1.3, 0.5) }):Play()
		Debris:AddItem(s, 0.5)
	end
	local function ring(color)
		if not panel.Parent then
			return
		end
		local r = Instance.new("Frame")
		r.AnchorPoint = Vector2.new(0.5, 0.5)
		r.Position = UDim2.new(0.5, 0, 0, 54 + WINDOW_H / 2)
		r.Size = UDim2.fromOffset(CARD_W, CARD_W)
		r.BackgroundTransparency = 1
		r.ZIndex = 59
		Style.corner(r, 999)
		local st = Style.stroke(r, 6, color)
		r.Parent = panel
		local info = TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		TweenService:Create(r, info, { Size = UDim2.fromOffset(CARD_W * 4, CARD_W * 4) }):Play()
		TweenService:Create(st, info, { Thickness = 0, Transparency = 1 }):Play()
		Debris:AddItem(r, 0.6)
	end
	local function shake(px)
		local home = panel.Position
		task.spawn(function()
			for i = 1, 8 do
				if not panel.Parent then
					return
				end
				local a = px * (1 - (i - 1) / 8)
				panel.Position = home + UDim2.fromOffset(rng:NextNumber(-a, a), rng:NextNumber(-a, a))
				task.wait(0.03)
			end
			panel.Position = home
		end)
	end
	local function pop(obj, from, to, dur)
		local sc = obj:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
		sc.Scale = from
		sc.Parent = obj
		TweenService:Create(sc, TweenInfo.new(dur, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = to }):Play()
	end

	local ticker = nil
	reel.Position = UDim2.fromOffset(xFor(3, 0), 8)
	local function land()
		if ticker then
			ticker:Disconnect()
		end
		if not panel.Parent then
			return
		end
		local prize, glow, fx = Config.PRIZES[tier], RARITY[tier], FX[tier]
		local c = cards[STOP]
		if not instant then
			Sfx.play(tier >= 4 and "PrizeRare" or "PrizeLand")
		end
		header.Text = prize.rarity .. " · " .. string.upper(prize.name)
		header.TextColor3 = glow
		result.Text = "WINNER TAKES " .. Style.cash(prize.coins)
		-- Glow in the tier colour: card, pointers, reel window rim and panel outline.
		c.Rim.Thickness = 5
		c.Shade.BackgroundTransparency = 1
		c.Tint.Color = ColorSequence.new(Style.DUSK_HI:Lerp(glow, 0.75), Style.DUSK_HI:Lerp(glow, 0.3))
		topTip.BackgroundColor3 = glow
		botTip.BackgroundColor3 = glow
		panel:FindFirstChildOfClass("UIStroke").Color = glow
		local rim = Style.stroke(window, 4, glow)
		if calm then
			return
		end
		pop(c, fx.pop, 1.08, 0.35)
		pop(result, 1.35, 1, 0.3)
		pop(topPin, 1.4, 1, 0.3)
		pop(botPin, 1.4, 1, 0.3)
		rim.Thickness = 9
		TweenService:Create(rim, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Thickness = 4 }):Play()
		if fx.shine then
			shine(c)
		end
		for r = 1, fx.rings do
			task.delay((r - 1) * 0.12, ring, glow)
		end
		if fx.confetti > 0 then
			Style.confetti(gui, fx.confetti)
		end
		if fx.flash and not Style.reducedFlashes() then
			Style.flash(gui, tier == #Config.PRIZES and GOLD or glow, fx.flash)
		end
		if fx.shake > 0 and not Style.reducedFlashes() then
			shake(fx.shake)
		end
		if tier == #Config.PRIZES then
			pop(header, 1.3, 1, 0.4)
		end
	end
	if spin > 0 then
		focus(reel.Position.X.Offset)
		local tw = TweenService:Create(reel, TweenInfo.new(spin, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), {
			Position = UDim2.fromOffset(xFor(STOP, OVERSHOOT), 8),
		})
		-- One tick each time one of the last few cards reaches the pointers; pitch climbs toward the stop.
		-- Runs until the landing, so the focus follows the creep and settle too.
		local lastCard = nil
		ticker = RunService.RenderStepped:Connect(function()
			if not panel.Parent then
				ticker:Disconnect()
				return
			end
			local x = reel.Position.X.Offset
			focus(x)
			local k = math.floor((windowW / 2 - x - CARD_W / 2) / PITCH) + 1 -- last card centre passed
			local left = STOP - k
			if lastCard and k > lastCard and left < TICK_CARDS then
				Sfx.play("PrizeTick", 1 + 0.05 * (TICK_CARDS - left))
				nudge(topPin, topHome, 3)
				nudge(botPin, botHome, -3)
			end
			lastCard = if lastCard then math.max(lastCard, k) else k
		end)
		tw.Completed:Connect(function()
			if not panel.Parent then
				return
			end
			-- Near miss: creep on toward the next card, then fall back onto the prize.
			local creep = TweenService:Create(reel, TweenInfo.new(TEASE, Enum.EasingStyle.Sine), { Position = UDim2.fromOffset(xFor(STOP, CREEP), 8) })
			creep.Completed:Connect(function()
				if panel.Parent then
					TweenService:Create(reel, TweenInfo.new(SETTLE, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.fromOffset(xFor(STOP, 0), 8) }):Play()
					task.delay(SETTLE * 0.6, land)
				end
			end)
			creep:Play()
		end)
		tw:Play()
	else
		reel.Position = UDim2.fromOffset(xFor(STOP, 0), 8)
		focus(reel.Position.X.Offset)
		land()
		-- Short fade straight to the result: a panel-coloured cover over everything fades out.
		local cover = Instance.new("Frame")
		cover.Size = UDim2.fromScale(1, 1)
		cover.BackgroundColor3 = panel.BackgroundColor3
		cover.BorderSizePixel = 0
		cover.ZIndex = 60
		Style.corner(cover, 16)
		cover.Parent = panel
		TweenService:Create(cover, TweenInfo.new(0.3, Enum.EasingStyle.Quad), { BackgroundTransparency = 1 }):Play()
		Debris:AddItem(cover, 0.35)
	end
	task.delay(secs, function()
		if panel.Parent then
			panel:Destroy()
		end
	end)
	return panel
end

return PrizeRoll
