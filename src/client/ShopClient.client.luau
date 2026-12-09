-- Lobby HUD and shop: SHOP tile rail, cash readout, shop window (buy / equip drinks), group gift.
-- Lobby only: hidden while seated (the match HUD owns the screen then).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GroupService = game:GetService("GroupService")
local TweenService = game:GetService("TweenService")
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local Catalog = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Catalog"))
local Style = require(ReplicatedStorage.Shared:WaitForChild("Style"))
local net = ReplicatedStorage:WaitForChild("PourNet")
local ShopNet = net:WaitForChild("Shop")
local Sfx = require(script.Parent:WaitForChild("Sfx"))
local Device = require(script.Parent:WaitForChild("Device"))

local gui = Instance.new("ScreenGui")
gui.Name = "ShopHud"
gui.DisplayOrder = 5 -- the shop window sits above the lobby HUD
gui.ResetOnSpawn = false
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets -- keep clear of the Roblox top bar buttons
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

local function label(parent, props, opts)
	return Style.label(parent, props, opts)
end

local function image(parent, id, props)
	local im = Instance.new("ImageLabel")
	im.BackgroundTransparency = 1
	im.Image = id
	im.ScaleType = Enum.ScaleType.Fit
	im.Active = false
	for k, v in props do
		(im :: any)[k] = v
	end
	im.Parent = parent
	return im
end

-- Rail and cash live in one full-size frame; layoutLobby reads its size, so a test can shrink it to a
-- phone's safe area and see the real phone layout.
local lobby = Instance.new("Frame")
lobby.Name = "Lobby"
lobby.BackgroundTransparency = 1
lobby.Size = UDim2.fromScale(1, 1)
lobby.Parent = gui

-- Left rail: big square icon tiles. Placed by offsets in layoutLobby (no UIListLayout: each slab's
-- shadow is a sibling Frame in the rail and a layout would treat it as a cell).
local rail = Instance.new("Frame")
rail.Name = "Rail" -- the tutorial pop-up (Guide.luau) docks beside it
rail.BackgroundTransparency = 1
rail.AnchorPoint = Vector2.new(0, 0.5)
rail.Position = UDim2.new(0, 16, 0.45, 0)
rail.Size = UDim2.fromOffset(112, 452)
rail.Parent = lobby
local TILE, GAP = 104, 12
local function railTile(caption, role, icon)
	local b = Style.tile(rail, "", caption, role, { Size = UDim2.fromOffset(TILE, TILE) })
	image(b.Icon, icon, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromScale(1.05, 1.05), ZIndex = b.ZIndex })
	return b
end
local shopBtn = railTile("SHOP", "premium", Catalog.ICON_SHOP)
local skinsBtn = railTile("SKINS", "info", Catalog.ICONS.chair)
local codesBtn = railTile("CODES", "pink", Catalog.ICONS.gift)
local trollBtn = railTile("TROLL", "purple", Catalog.ICONS.troll)
local wheelBtn = railTile("SPIN", "pour", Catalog.ICONS.wheel)
local tiles = { shopBtn, skinsBtn, codesBtn, trollBtn, wheelBtn }

-- Bottom-left cash readout. The wrap carries the device scale; cashBox keeps its own pop scale.
local cashWrap = Instance.new("Frame")
cashWrap.BackgroundTransparency = 1
cashWrap.AnchorPoint = Vector2.new(0, 1)
cashWrap.Position = UDim2.new(0, 18, 1, -14)
cashWrap.Size = UDim2.fromOffset(300, 96)
cashWrap.Parent = lobby
local cashBox = Instance.new("Frame")
cashBox.BackgroundTransparency = 1
cashBox.Size = UDim2.fromOffset(300, 64)
cashBox.Parent = cashWrap
-- Dark pill behind the number so it reads on the bright grass; the cash icon overlaps its left end.
Style.panel(cashBox, { Position = UDim2.fromOffset(30, 6), Size = UDim2.fromOffset(262, 52), ZIndex = 1 }, 26)
image(cashBox, Catalog.ICON_CASH, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.fromOffset(68, 68), ZIndex = 2 })
local coinsLabel = label(cashBox, {
	ZIndex = 2,
	Position = UDim2.fromOffset(74, 4),
	Size = UDim2.new(1, -74, 1, -8),
	Text = "…", -- until the profile arrives (not "$0", which reads as a wiped save)
	TextColor3 = Style.CASH,
	TextXAlignment = Enum.TextXAlignment.Left,
}, { stroke = 4 })
local coinsScale = Instance.new("UIScale")
coinsScale.Parent = cashBox

-- Next goal: progress toward the cheapest drink you don't own yet. Tap opens the shop.
local goal = Instance.new("TextButton")
goal.AutoButtonColor = false
goal.Text = ""
goal.BackgroundColor3 = Style.INK
goal.BackgroundTransparency = 0.3
goal.Position = UDim2.fromOffset(4, 68)
goal.Size = UDim2.fromOffset(284, 26)
goal.Visible = false
goal.Parent = cashWrap
Style.corner(goal, 13)
Style.stroke(goal, 2, Style.INK, Enum.ApplyStrokeMode.Border)
local goalFill = Instance.new("Frame")
goalFill.BorderSizePixel = 0
goalFill.BackgroundColor3 = Style.CASH
goalFill.Size = UDim2.fromScale(0, 1)
goalFill.Parent = goal
Style.corner(goalFill, 13)
local goalText = label(goal, {
	Position = UDim2.fromOffset(10, 3),
	Size = UDim2.new(1, -20, 1, -6),
	ZIndex = goal.ZIndex + 1,
}, { stroke = 2 })
local goalFor = nil
local function renderGoal(p)
	local target = nil
	for _, d in Catalog.drinks do
		if not p.drinks[d.id] and (not target or d.price < target.price) then
			target = d
		end
	end
	goal.Visible = target ~= nil
	if not target then
		return
	end
	local frac = math.clamp(p.coins / target.price, 0, 1)
	goalText.Text = frac >= 1 and ("READY: " .. string.upper(target.name) .. " · TAP TO BUY")
		or ("NEXT: " .. string.upper(target.name) .. " · " .. Style.cash(p.coins) .. "/" .. Style.cash(target.price))
	goalFill.BackgroundColor3 = frac >= 1 and Style.GOLD or Style.CASH
	if goalFor == target.id and not Style.reduced() then
		TweenService:Create(goalFill, TweenInfo.new(0.4, Enum.EasingStyle.Quad), { Size = UDim2.fromScale(frac, 1) }):Play()
	else
		goalFill.Size = UDim2.fromScale(frac, 1)
	end
	goalFor = target.id
end

-- Lobby layout by device: phones get a smaller rail and cash readout tucked to the edges, PC scales
-- with screen height. Text stays >= 12 px drawn (smallest lobby text is the 20 px tile caption).
local railScale = Instance.new("UIScale")
railScale.Parent = rail
local wrapScale = Instance.new("UIScale")
wrapScale.Parent = cashWrap
local function layoutLobby()
	local h = lobby.AbsoluteSize.Y
	local mobile = Device.kind() == "mobile"
	local sc = mobile and math.clamp(h / 520, 0.62, 0.9) or math.clamp(h / 900, 0.8, 1.15)
	railScale.Scale = mobile and math.clamp(h / 540, 0.6, 0.8) or sc -- 0.6 floor: 20 px captions draw at 12 px
	wrapScale.Scale = sc
	-- Phones: cash and goal pill on top, the rail 10 px under them (they overlapped and hid SHOP's badge).
	-- 16 px from the safe-area edge keeps the tiles off a camera cutout.
	local cashTop = 12
	rail.AnchorPoint = mobile and Vector2.new(0, 0) or Vector2.new(0, 0.5)
	rail.Position = mobile and UDim2.fromOffset(16, cashTop + math.ceil(cashWrap.Size.Y.Offset * sc) + 10) or UDim2.new(0, 16, 0.45, 0)
	-- PC: one column. Phones: rows of three (five tiles as 2x2 + 1 would push the last row down into
	-- the touch thumbstick).
	local cols = mobile and 3 or 1
	for i, b in tiles do
		b.Position = UDim2.fromOffset(((i - 1) % cols) * (TILE + GAP), math.floor((i - 1) / cols) * (TILE + GAP))
	end
	local rows = math.ceil(#tiles / cols)
	rail.Size = UDim2.fromOffset(cols * TILE + (cols - 1) * GAP + 8, rows * TILE + (rows - 1) * GAP + 8)
	if not mobile then
		-- Short PC windows: five tiles reached down into the cash bar. Shrink the column (0.6 floor) and
		-- keep it 10 px above the cash, centred at 45 % when there is room.
		local cashTopPc = h - 14 - cashWrap.Size.Y.Offset * sc
		local rs = math.clamp((cashTopPc - 10 - 8) / rail.Size.Y.Offset, 0.6, sc)
		local railH = rail.Size.Y.Offset * rs
		railScale.Scale = rs
		rail.AnchorPoint = Vector2.new(0, 0)
		rail.Position = UDim2.fromOffset(16, math.max(8, math.min(h * 0.45 - railH / 2, cashTopPc - 10 - railH)))
	end
	-- Phones: cash goes top-left, clear of QUICK PLAY and the thumbstick at the bottom.
	cashWrap.AnchorPoint = mobile and Vector2.new(0, 0) or Vector2.new(0, 1)
	cashWrap.Position = mobile and UDim2.fromOffset(16, cashTop) or UDim2.new(0, 18, 1, -14)
end
layoutLobby()
lobby:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutLobby)
player:GetAttributeChangedSignal("ForceDevice"):Connect(layoutLobby)

-- Shop window.
local panel, body, close = Style.window(gui, "SHOP", "premium", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.new(0.8, 0, 0.82, 0),
	Visible = false,
	ZIndex = 5,
})
-- Solid window body (Style.window) over a dim, blurred world (scrim hides the HUD behind).
local scrim = Instance.new("ScreenGui") -- own edge-to-edge gui, just under the shop window
scrim.Name = "ShopScrim"
scrim.DisplayOrder = gui.DisplayOrder - 1
scrim.ResetOnSpawn = false
scrim.ScreenInsets = Enum.ScreenInsets.None
scrim.Enabled = false
scrim.Parent = gui.Parent
local shade = Instance.new("Frame")
shade.BackgroundColor3 = Color3.new(0, 0, 0)
shade.BackgroundTransparency = 0.45
shade.BorderSizePixel = 0
shade.Size = UDim2.fromScale(1, 1)
shade.Parent = scrim
local limit = Instance.new("UISizeConstraint")
limit.MaxSize = Vector2.new(820, 560)
limit.Parent = panel
-- Short screens (landscape phones): draw the whole window smaller so a full row of cards shows.
local fit = Instance.new("UIScale")
fit.Parent = panel
local function fitScale()
	return math.clamp(gui.AbsoluteSize.Y / 600, 0.6, 1)
end
local function refit()
	local s = fitScale()
	fit.Scale = s
	panel.Size = UDim2.fromScale(0.8 / s, 0.82 / s)
end
refit()
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(refit)
local panelCoins = label(panel.Header, {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -80, 0, 18),
	Size = UDim2.new(0.3, 0, 0, 38),
	TextColor3 = Style.CASH,
	TextXAlignment = Enum.TextXAlignment.Right,
	ZIndex = panel.Header.ZIndex + 1,
}, { stroke = 3 })
-- One caption line under the header (the header already names the window).
local subtitle = label(body, { Size = UDim2.new(1, 0, 0, 24), TextScaled = false, TextSize = 24, Text = "", TextColor3 = Style.MID, ZIndex = body.ZIndex }, { stroke = 2 })

local function makeList()
	local l = Instance.new("ScrollingFrame")
	l.Position = UDim2.fromOffset(0, 32)
	l.Size = UDim2.new(1, 0, 1, -32)
	l.BackgroundTransparency = 1
	l.BorderSizePixel = 0
	l.ScrollBarThickness = 6
	l.VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar
	l.ScrollBarImageColor3 = Style.MID
	l.AutomaticCanvasSize = Enum.AutomaticSize.Y
	l.CanvasSize = UDim2.new()
	l.ZIndex = body.ZIndex
	l.Parent = body
	local g = Instance.new("UIGridLayout")
	g.CellSize = UDim2.new(0.25, -14, 0, 170) -- two full rows fit a 360 px list (phones)
	g.CellPadding = UDim2.new(0, 14, 0, 12)
	g.SortOrder = Enum.SortOrder.LayoutOrder
	g.Parent = l
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 4)
	pad.PaddingBottom = UDim.new(0, 2)
	pad.PaddingLeft = UDim.new(0, 6)
	pad.PaddingRight = UDim.new(0, 4)
	pad.Parent = l
	return l
end
local list = makeList() -- drinks
local chairList = makeList()
chairList.Visible = false

-- One window, three modes: SHOP (drinks, gold), SKINS (chairs, blue), CODES (pink, smaller window).
local MODES = {
	shop = { title = "SHOP", role = "premium", sub = "Your drink colors your glass, bottle and side.", max = Vector2.new(820, 560) },
	skins = { title = "SKINS", role = "info", sub = "Looks only. Shows at the table when you sit.", max = Vector2.new(820, 560) },
	codes = { title = "CODES", role = "pink", sub = "Each code works once.", max = Vector2.new(560, 430) },
}

-- CODES mode: gift icon, a sunken text box and a REDEEM slab. The server checks the code and answers
-- with a toast; the answer is also written on the result line under the button.
local codeArea = Instance.new("Frame")
codeArea.BackgroundTransparency = 1
codeArea.Position = UDim2.fromOffset(0, 30)
codeArea.Size = UDim2.new(1, 0, 1, -30)
codeArea.Visible = false
codeArea.ZIndex = body.ZIndex
codeArea.Parent = body
image(codeArea, Catalog.ICONS.gift, {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0),
	Size = UDim2.fromOffset(84, 84),
	ZIndex = body.ZIndex + 1,
})
local codeBox = Instance.new("TextBox")
codeBox.AnchorPoint = Vector2.new(0.5, 0)
codeBox.Position = UDim2.new(0.5, 0, 0, 92)
codeBox.Size = UDim2.new(0.86, 0, 0, 58)
codeBox.BackgroundColor3 = Style.INK
codeBox.Font = Style.FONT
codeBox.TextSize = 28
codeBox.TextColor3 = Style.WHITE
codeBox.PlaceholderText = "ENTER CODE"
codeBox.PlaceholderColor3 = Color3.fromRGB(130, 130, 150)
codeBox.Text = ""
codeBox.ClearTextOnFocus = false
codeBox.ZIndex = body.ZIndex + 1
codeBox.Parent = codeArea
Style.corner(codeBox, 12)
local codeRing = Style.stroke(codeBox, 3, Style.DUSK_HI, Enum.ApplyStrokeMode.Border)
codeBox.Focused:Connect(function()
	codeRing.Color = Style.GOLD -- focus ring
end)
local redeemBtn = Style.slab(codeArea, "REDEEM", "go", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 166),
	Size = UDim2.new(0.5, 0, 0, 56),
	ZIndex = body.ZIndex + 1,
})
local codeResult = label(codeArea, {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 236),
	Size = UDim2.new(1, 0, 0, 26),
	TextScaled = false,
	TextSize = 20,
	TextWrapped = true,
	ZIndex = body.ZIndex + 1,
}, { stroke = 2.5 })
local function redeem()
	if codeBox.Text ~= "" then
		ShopNet:FireServer("redeem", codeBox.Text)
	end
end
redeemBtn.Activated:Connect(redeem)
codeBox.FocusLost:Connect(function(enter)
	codeRing.Color = Style.DUSK_HI
	if enter then
		redeem()
	end
end)

local mode = "shop"
local function setMode(m)
	mode = m
	local d = MODES[m]
	panel.Header.Title.Text = d.title
	local c = Style.ROLES[d.role]
	panel.Header:WaitForChild("UIGradient").Color = ColorSequence.new(c[1], c[2]) -- Style.window always adds it
	panel:WaitForChild("BodyWash").Color = ColorSequence.new(c[3]:Lerp(Style.DUSK_HI, 0.7), Style.DUSK)
	limit.MaxSize = d.max
	subtitle.Text = d.sub
	codeResult.Text = ""
	list.Visible = m == "shop"
	chairList.Visible = m == "skins"
	codeArea.Visible = m == "codes"
end
setMode("shop")

local groupBtn = Style.slab(body, "GROUP GIFT · +$250", "info", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -8),
	Size = UDim2.new(0.5, 0, 0, 48),
	Visible = false,
	ZIndex = body.ZIndex + 1,
})

-- Same dark pill as the match toast, so shop messages read over bright sky.
local toastPill = Style.panel(gui, {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0.12, 0),
	Size = UDim2.fromOffset(0, 46),
	AutomaticSize = Enum.AutomaticSize.X,
	Visible = false,
	ZIndex = 10,
}, 23)
local toastPad = Instance.new("UIPadding")
toastPad.PaddingLeft = UDim.new(0, 22)
toastPad.PaddingRight = UDim.new(0, 22)
toastPad.Parent = toastPill
local toast = label(toastPill, {
	Size = UDim2.fromOffset(0, 46),
	AutomaticSize = Enum.AutomaticSize.X,
	TextScaled = false,
	TextSize = 22,
	Text = "",
	ZIndex = 11,
}, { stroke = 3 })
-- The save failed to load (server sent ready = false): a temporary profile that never saves. Say so,
-- or the player sees $0 and thinks their save was wiped.
local unsavedPill = Style.panel(gui, {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 8),
	Size = UDim2.fromOffset(0, 40),
	AutomaticSize = Enum.AutomaticSize.X,
	Visible = false,
	ZIndex = 10,
}, 20)
unsavedPill.Name = "UnsavedBanner"
toastPad:Clone().Parent = unsavedPill
label(unsavedPill, {
	Size = UDim2.fromOffset(0, 40),
	AutomaticSize = Enum.AutomaticSize.X,
	TextScaled = false,
	TextSize = 18,
	TextColor3 = Style.RED,
	Text = "Couldn't load your save. Progress won't be saved. Please rejoin.",
	ZIndex = 11,
}, { stroke = 3 })

local toastN = 0
local function showToast(msg)
	toastN += 1
	local n = toastN
	toast.Text = msg
	toastPill.Visible = true
	Style.popIn(toastPill)
	Sfx.play("Notify")
	task.delay(2.5, function()
		if toastN == n then
			toastPill.Visible = false
		end
	end)
end

-- While the shop is open the cursor is always free (Modal works even in first person)
-- and the scroll wheel cannot zoom the camera behind it.
local modal = Instance.new("TextButton")
modal.Modal = true
modal.BackgroundTransparency = 1
modal.Text = ""
modal.Size = UDim2.fromOffset(0, 0)
modal.Parent = panel

-- Rail and cash hide while seated (match HUD), while the window is open (it shows its own cash) and
-- while the settings, TROLL or daily wheel window is open (they sat on top of them on phones; the wheel
-- also keeps the cash jump from spoiling the prize before the pointer stops).
local seated = false
local function syncHud()
	local show = not seated and not panel.Visible and player:GetAttribute("OpenWindow") == nil
	rail.Visible = show
	cashWrap.Visible = show -- cash and the next-goal bar
end
player:GetAttributeChangedSignal("OpenWindow"):Connect(syncHud)

local function setOpen(open)
	if open == panel.Visible then
		return
	end
	panel.Visible = open
	scrim.Enabled = open
	syncHud()
	if open then
		ContextActionService:BindActionAtPriority("ShopNoZoom", function()
			return Enum.ContextActionResult.Sink
		end, false, 3000, Enum.UserInputType.MouseWheel)
		-- Gamepad B / Backspace close the shop.
		ContextActionService:BindActionAtPriority("ShopClose", function(_, state)
			if state == Enum.UserInputState.Begin and not UserInputService:GetFocusedTextBox() then
				setOpen(false)
			end
			return Enum.ContextActionResult.Sink
		end, false, 3000, Enum.KeyCode.ButtonB, Enum.KeyCode.Backspace)
		if UserInputService.GamepadEnabled then
			-- Gamepad: land on the first item so the d-pad works straight away.
			for _, c in ({ shop = list, skins = chairList, codes = codeArea })[mode]:GetDescendants() do
				if (c:IsA("GuiButton") or c:IsA("TextBox")) and c.Visible then
					GuiService.SelectedObject = c
					break
				end
			end
		end
	else
		if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(panel) then
			GuiService.SelectedObject = nil
		end
		ContextActionService:UnbindAction("ShopNoZoom")
		ContextActionService:UnbindAction("ShopClose")
	end
	Style.blur(open)
	if open then
		refit()
		Style.popIn(panel, fitScale())
	end
end

local profile = nil
local cards = {}

-- Locked items show a clean price tag with a progress strip under it, in the buy slab's spot:
-- 30 px tag + 4 px gap + 8 px strip = the slab's 42 px, so every card bottom lines up.
-- Frames, not buttons: no press feedback and the gamepad never selects them. Keyed by the slab.
-- Price text is a fixed 24 px so it stays >= 14 px at the 0.6 phone scale.
local bars = {}
local function lockBar(card, action)
	local bar = Instance.new("Frame")
	bar.AnchorPoint = action.AnchorPoint
	bar.Position = action.Position
	bar.Size = action.Size
	bar.BackgroundTransparency = 1
	bar.Visible = false
	bar.ZIndex = action.ZIndex
	bar.Parent = card
	local tag = Instance.new("Frame")
	tag.BackgroundColor3 = Style.INK
	tag.BackgroundTransparency = 0.45
	tag.BorderSizePixel = 0
	tag.Size = UDim2.new(1, 0, 0, 30)
	tag.ZIndex = bar.ZIndex
	tag.Parent = bar
	Style.corner(tag, 15)
	Style.stroke(tag, 2.5, Style.INK, Enum.ApplyStrokeMode.Border)
	local text = label(tag, { Size = UDim2.fromScale(1, 1), TextScaled = false, TextSize = 24, ZIndex = bar.ZIndex + 1 }, { stroke = 2.5 })
	-- Rounded track, inset to the tag's straight edge so it lines up under the price.
	local track = Instance.new("Frame")
	track.AnchorPoint = Vector2.new(0, 1)
	track.BackgroundColor3 = Style.INK
	track.BackgroundTransparency = 0.5
	track.BorderSizePixel = 0
	track.Position = UDim2.new(0, 12, 1, 0)
	track.Size = UDim2.new(1, -24, 0, 8)
	track.ZIndex = bar.ZIndex
	track.Parent = bar
	Style.corner(track, 4)
	local fill = Instance.new("Frame")
	fill.BorderSizePixel = 0
	fill.BackgroundColor3 = Style.WHITE
	fill.Size = UDim2.fromScale(0, 1)
	fill.ZIndex = bar.ZIndex + 1
	fill.Parent = track
	Style.corner(fill, 4)
	local shine = Instance.new("UIGradient")
	shine.Rotation = 90
	shine.Color = ColorSequence.new(Style.CASH, Style.GREEN)
	shine.Parent = fill
	-- Never thinner than the strip is tall, so a low % is a small round dot, not a sliver.
	local minW = Instance.new("UISizeConstraint")
	minW.MinSize = Vector2.new(8, 0)
	minW.Parent = fill
	bars[action] = { bar = bar, fill = fill, text = text }
end

-- Item card: solid colour gradient (light top, deep bottom), a soft light plate behind the art,
-- and a name capped at one size so long names shrink instead of every name changing size.
local function itemCard(parent, order, top, bottom)
	local card = Instance.new("Frame")
	card.LayoutOrder = order
	card.BackgroundColor3 = Style.WHITE
	card.BorderSizePixel = 0
	card.ZIndex = parent.ZIndex
	Style.corner(card, 14)
	local wash = Instance.new("UIGradient")
	wash.Rotation = 90
	wash.Color = ColorSequence.new(top, bottom)
	wash.Parent = card
	local plate = Instance.new("Frame")
	plate.BackgroundColor3 = Style.WHITE
	plate.BackgroundTransparency = 0.82
	plate.BorderSizePixel = 0
	plate.Position = UDim2.fromOffset(8, 8)
	plate.Size = UDim2.new(1, -16, 0, 84)
	plate.ZIndex = card.ZIndex + 1
	Style.corner(plate, 10)
	plate.Parent = card
	card.Parent = parent
	return card
end
local function itemName(card, text)
	local n = label(card, { Position = UDim2.new(0, 6, 0, 92), Size = UDim2.new(1, -12, 0, 24), Text = text, ZIndex = card.ZIndex + 2 }, { stroke = 3 })
	local cap = Instance.new("UITextSizeConstraint")
	cap.MaxTextSize = 22
	cap.Parent = n
	return n
end

local strokes = {}
for i, d in Catalog.drinks do
	-- Drink colour card: the card itself says the flavour.
	local card = itemCard(list, i, d.color:Lerp(Color3.new(1, 1, 1), 0.3), d.color:Lerp(Color3.new(0, 0, 0), 0.4))
	strokes[d.id] = Style.stroke(card, 3)
	image(card, d.icon, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 6),
		Size = UDim2.new(1, -16, 0, 84),
		ZIndex = card.ZIndex + 2,
	})
	itemName(card, d.name)
	local action = Style.slab(card, "", "go", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -8),
		Size = UDim2.new(1, -20, 0, 42),
		ZIndex = card.ZIndex + 2,
	})
	lockBar(card, action)
	action.Activated:Connect(function()
		if not profile then
			return
		end
		if profile.drinks[d.id] then
			ShopNet:FireServer("equip", d.id)
		else
			ShopNet:FireServer("buy", d.id)
		end
	end)
	cards[d.id] = action
end

-- Chair skin cards: a 3D preview of the PoLModels chair, tier wash, tier tag, buy / equip.
local Models = ReplicatedStorage:WaitForChild("PoLModels", 10)
local chairCards, chairStrokes = {}, {}
for i, c in Catalog.chairs do
	local ramp = Style.ROLES[c.role]
	local card = itemCard(chairList, i, ramp[1]:Lerp(Color3.new(1, 1, 1), 0.15), ramp[3])
	chairStrokes[c.id] = Style.stroke(card, 3)
	local vp = Instance.new("ViewportFrame")
	vp.BackgroundTransparency = 1
	vp.AnchorPoint = Vector2.new(0.5, 0)
	vp.Position = UDim2.new(0.5, 0, 0, 6)
	vp.Size = UDim2.new(1, -16, 0, 84)
	vp.Ambient = Color3.fromRGB(190, 190, 200)
	vp.LightColor = Color3.new(1, 1, 1)
	vp.LightDirection = Vector3.new(-0.6, -1, 0.8)
	vp.ZIndex = card.ZIndex + 2
	vp.Parent = card
	local src = Models and Models:FindFirstChild(c.model)
	if src then
		local m = src:Clone()
		m:PivotTo(CFrame.new())
		m.Parent = vp
		local cam = Instance.new("Camera")
		cam.FieldOfView = 30
		cam.CFrame = CFrame.lookAt(Vector3.new(4.5, 4.6, -10), Vector3.new(0, 2.6, 0)) -- chairs face -Z
		cam.Parent = vp
		vp.CurrentCamera = cam
	end
	-- Tier pill: word plus colour, so rarity never rides on colour alone.
	local tag = Instance.new("Frame")
	tag.AutomaticSize = Enum.AutomaticSize.X
	tag.Position = UDim2.fromOffset(4, 4)
	tag.Size = UDim2.fromOffset(0, 30)
	tag.BackgroundColor3 = ramp[3]
	tag.BorderSizePixel = 0
	tag.ZIndex = card.ZIndex + 3
	Style.corner(tag, 14)
	Style.stroke(tag, 2.5, Style.INK, Enum.ApplyStrokeMode.Border)
	local tagPad = Instance.new("UIPadding")
	tagPad.PaddingLeft = UDim.new(0, 10)
	tagPad.PaddingRight = UDim.new(0, 10)
	tagPad.Parent = tag
	tag.Parent = card
	label(tag, { AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromScale(0, 1), TextScaled = false, TextSize = 24, Text = string.upper(c.tier), ZIndex = tag.ZIndex + 1 }, { stroke = 2 })
	-- Chair names are short: a fixed 24 px keeps them >= 14 px at the 0.6 phone scale.
	local chairName = itemName(card, c.name)
	chairName.TextScaled = false
	chairName.TextSize = 24
	chairName.TextTruncate = Enum.TextTruncate.AtEnd
	local action = Style.slab(card, "", "go", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -8),
		Size = UDim2.new(1, -20, 0, 42),
		ZIndex = card.ZIndex + 2,
	})
	lockBar(card, action)
	action.Activated:Connect(function()
		if not profile then
			return
		end
		ShopNet:FireServer((profile.chairs or {})[c.id] and "equipChair" or "buyChair", c.id)
	end)
	chairCards[c.id] = action
end

-- Phones draw the shop at UIScale 0.6: BUY / EQUIP and REDEEM grow to stay >= 44 px tall on screen
-- (same rule as Style.window's close X), and the cards grow with them.
local function sizeTaps()
	local tap = math.max(42, math.ceil(44 / fit.Scale))
	for _, l in { list, chairList } do
		l:FindFirstChildOfClass("UIGridLayout").CellSize = UDim2.new(0.25, -14, 0, 128 + tap)
	end
	for _, set in { cards, chairCards } do
		for _, b in set do
			b.Size = UDim2.new(1, -20, 0, tap)
			if bars[b] then
				bars[b].Size = b.Size
			end
		end
	end
	redeemBtn.Size = UDim2.new(0.5, 0, 0, math.max(56, math.ceil(44 / fit.Scale)))
end
sizeTaps()
fit:GetPropertyChangedSignal("Scale"):Connect(sizeTaps)

-- Buy / equip label and colour, shared by drink and chair cards.
local function setAction(b, stroke, equipped, owned, price)
	stroke.Color = equipped and Style.GOLD or Style.INK
	stroke.Thickness = equipped and 5 or 3
	local lock = bars[b]
	local locked = not equipped and not owned and profile.coins < price
	b.Visible = not locked
	lock.bar.Visible = locked
	if locked then
		local frac = math.clamp(profile.coins / price, 0, 1)
		lock.fill.Size = UDim2.fromScale(frac, 1)
		lock.fill.Visible = frac > 0
		lock.text.Text = Style.cash(price)
		return
	end
	if equipped then
		b.Text = "EQUIPPED ✓"
		Style.setRole(b, "done")
		Style.setDim(b, false)
	elseif owned then
		b.Text = "EQUIP"
		Style.setRole(b, "info")
		Style.setDim(b, false)
	else
		b.Text = "BUY " .. Style.cash(price)
		Style.setRole(b, "go")
		Style.setDim(b, false)
	end
end

local shownCash = nil
local function render()
	if not profile then
		return
	end
	coinsLabel.Text = Style.cash(profile.coins)
	panelCoins.Text = Style.cash(profile.coins)
	if shownCash and profile.coins > shownCash and not Style.reduced() then
		coinsScale.Scale = 1.2
		TweenService:Create(coinsScale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
	shownCash = profile.coins
	renderGoal(profile)
	-- Equipped cards get a thick gold frame. Rail badges: "!" when something new is affordable.
	local drinkNew, chairNew = false, false
	for _, d in Catalog.drinks do
		local owned = profile.drinks[d.id]
		setAction(cards[d.id], strokes[d.id], profile.equipped.drink == d.id, owned, d.price)
		drinkNew = drinkNew or (not owned and profile.coins >= d.price)
	end
	local chairs = profile.chairs or {}
	local eqChair = profile.equipped.chair or "default"
	for _, c in Catalog.chairs do
		local owned = chairs[c.id] or c.price == 0
		setAction(chairCards[c.id], chairStrokes[c.id], eqChair == c.id, owned, c.price)
		chairNew = chairNew or (not owned and profile.coins >= c.price)
	end
	Style.setBadge(shopBtn, drinkNew and "!" or nil)
	Style.setBadge(skinsBtn, chairNew and "!" or nil)
	Style.setBadge(wheelBtn, profile.wheelReady and "!" or nil)
	groupBtn.Visible = mode == "shop" and profile.groupId ~= 0 and not profile.groupClaimed
	list.Size = UDim2.new(1, 0, 1, groupBtn.Visible and -90 or -32)
end

ShopNet.OnClientEvent:Connect(function(kind, data)
	if kind == "profile" then
		if profile and data.coins < profile.coins then
			Sfx.play("Purchase") -- spent coins: a purchase went through
		end
		profile = data
		unsavedPill.Visible = data.ready == false
		render()
	elseif kind == "toast" then
		showToast(data)
		if panel.Visible and mode == "codes" then
			codeResult.Text = data
		end
	end
end)

local function openMode(m)
	if panel.Visible and mode == m then
		setOpen(false)
		return
	end
	setMode(m)
	render()
	setOpen(true)
end
shopBtn.Activated:Connect(function()
	openMode("shop")
end)
skinsBtn.Activated:Connect(function()
	openMode("skins")
end)
codesBtn.Activated:Connect(function()
	openMode("codes")
end)
-- The TROLL window lives in TrollClient.client.luau; this tile only opens it.
trollBtn.Activated:Connect(function()
	setOpen(false)
	local open = script.Parent:FindFirstChild("OpenTroll")
	if open then
		open:Fire()
	else
		showToast("Trolls are coming soon!")
	end
end)
-- The daily wheel lives in DailyWheel.client.luau; this tile only opens it.
wheelBtn.Activated:Connect(function()
	setOpen(false)
	local open = script.Parent:FindFirstChild("OpenWheel")
	if open then
		open:Fire()
	end
end)
goal.Activated:Connect(function()
	openMode("shop")
end)
close.Activated:Connect(function()
	setOpen(false)
end)
groupBtn.Activated:Connect(function()
	if profile and profile.groupId ~= 0 then
		pcall(function()
			GroupService:PromptJoinAsync(profile.groupId)
		end)
		ShopNet:FireServer("claimGroup")
	end
end)

-- Ask for the profile now: the server's first push can land before this listener exists.
ShopNet:FireServer("hello")

-- Hide the lobby HUD while seated at a table (the match HUD owns the screen then).
task.spawn(function()
	local matchHud = player.PlayerGui:WaitForChild("PourHud"):WaitForChild("Match")
	local function sync()
		seated = matchHud.Visible
		if seated then
			setOpen(false)
		end
		syncHud()
	end
	matchHud:GetPropertyChangedSignal("Visible"):Connect(sync)
	sync()
end)
