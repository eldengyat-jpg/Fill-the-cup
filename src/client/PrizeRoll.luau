-- Pre-match prize roll (owner 2026-12-07): a reel of cash prizes spins and lands on the tier the
-- server already rolled. Five rarities from Config.PRIZES; odds shown under the reel.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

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

local function card(parent, i, order)
	local c = Instance.new("Frame")
	c.Name = "Card"
	c.LayoutOrder = order
	c.Size = UDim2.fromOffset(CARD_W, CARD_H)
	c.BackgroundColor3 = Style.DUSK_HI
	c.BorderSizePixel = 0
	c.ZIndex = 52
	Style.corner(c, 10)
	local st = Style.stroke(c, 3, RARITY[i])
	st.Name = "Rim"
	local band = Instance.new("Frame")
	band.Size = UDim2.new(1, 0, 0, 8)
	band.BackgroundColor3 = RARITY[i]
	band.BorderSizePixel = 0
	band.ZIndex = 53
	Style.corner(band, 6)
	band.Parent = c
	local holder = Instance.new("Frame")
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0)
	holder.Position = UDim2.new(0.5, 0, 0, 12)
	holder.Size = UDim2.fromOffset(96, 92)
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
	local sc = Instance.new("UIScale")
	sc.Parent = c
	c.Parent = parent
	return c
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
function PrizeRoll.play(gui, tier, secs)
	local old = gui:FindFirstChild("PrizeRoll")
	if old then
		old:Destroy()
	end
	local spin = Style.reduced() and 0 or math.min(2.8, secs - 1.1)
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
	Style.label(panel, {
		Position = UDim2.new(0, 0, 0, 10),
		Size = UDim2.new(1, 0, 0, 36),
		Text = "OPPONENT FOUND! · WINNER TAKES",
		TextColor3 = GOLD,
		ZIndex = 51,
	}, { stroke = 3 })
	local window = Instance.new("Frame")
	window.AnchorPoint = Vector2.new(0.5, 0)
	window.Position = UDim2.new(0.5, 0, 0, 54)
	window.Size = UDim2.new(1, -24, 0, CARD_H + 16)
	window.BackgroundColor3 = Style.INK
	window.BackgroundTransparency = 0.3
	window.ClipsDescendants = true
	window.ZIndex = 51
	Style.corner(window, 12)
	window.Parent = panel
	local reel = Instance.new("Frame")
	reel.BackgroundTransparency = 1
	reel.Size = UDim2.new(0, 0, 1, 0)
	reel.AutomaticSize = Enum.AutomaticSize.X
	reel.ZIndex = 52
	reel.Parent = window
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.Padding = UDim.new(0, GAP)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = reel
	-- Cosmetic filler cards follow the real odds; the stopping card is the server's roll.
	local rng = Random.new()
	local N, STOP = 40, 34
	local cards = {}
	for k = 1, N do
		cards[k] = card(reel, k == STOP and tier or weightedTier(rng), k)
	end
	local marker = Instance.new("Frame")
	marker.AnchorPoint = Vector2.new(0.5, 0)
	marker.Position = UDim2.new(0.5, 0, 0, 0)
	marker.Size = UDim2.new(0, 4, 1, 0)
	marker.BackgroundColor3 = GOLD
	marker.BorderSizePixel = 0
	marker.ZIndex = 58
	marker.Parent = window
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

	-- Centre of card k inside the window, as a reel X offset (plus a small random lean so it feels live).
	local windowW = 600 - 24
	local function xFor(k, lean)
		return windowW / 2 - ((k - 1) * (CARD_W + GAP) + CARD_W / 2) - lean
	end
	local lean = rng:NextNumber(-CARD_W * 0.3, CARD_W * 0.3)
	reel.Position = UDim2.fromOffset(xFor(3, 0), 8)
	local function land()
		if not panel.Parent then
			return
		end
		reel.Position = UDim2.fromOffset(xFor(STOP, 0), 8)
		local c = cards[STOP]
		c.Rim.Thickness = 5
		Sfx.play(tier >= 4 and "PrizeRare" or "PrizeLand")
		result.Text = Config.PRIZES[tier].rarity .. " · " .. string.upper(Config.PRIZES[tier].name) .. " · " .. Style.cash(Config.PRIZES[tier].coins)
		if not Style.reduced() then
			c.UIScale.Scale = 1.18
			TweenService:Create(c.UIScale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.08 }):Play()
			if tier >= 4 then
				Style.confetti(gui, tier == 5 and 60 or 30)
			end
		end
	end
	if spin > 0 then
		local tw = TweenService:Create(reel, TweenInfo.new(spin, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
			Position = UDim2.fromOffset(xFor(STOP, lean), 8),
		})
		-- One tick each time a card centre passes the window centre; slows down with the reel.
		local lastCard = nil
		local ticker
		ticker = RunService.RenderStepped:Connect(function()
			if not panel.Parent then
				ticker:Disconnect()
				return
			end
			local card = math.floor((windowW / 2 - reel.Position.X.Offset) / (CARD_W + GAP))
			if lastCard and card ~= lastCard then
				Sfx.play("PrizeTick")
			end
			lastCard = card
		end)
		tw.Completed:Connect(function()
			ticker:Disconnect()
			if panel.Parent then
				-- Settle the lean back onto the card centre.
				TweenService:Create(reel, TweenInfo.new(0.2, Enum.EasingStyle.Quad), { Position = UDim2.fromOffset(xFor(STOP, 0), 8) }):Play()
				task.delay(0.2, land)
			end
		end)
		tw:Play()
	else
		land()
	end
	task.delay(secs, function()
		if panel.Parent then
			panel:Destroy()
		end
	end)
	return panel
end

return PrizeRoll
