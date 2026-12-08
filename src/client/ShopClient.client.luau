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

-- Left rail: big square icon tiles.
local rail = Instance.new("Frame")
rail.BackgroundTransparency = 1
rail.AnchorPoint = Vector2.new(0, 0.5)
rail.Position = UDim2.new(0, 16, 0.45, 0)
rail.Size = UDim2.fromOffset(112, 360)
rail.Parent = gui
local shopBtn = Style.tile(rail, "", "SHOP", "pour", { Size = UDim2.fromOffset(104, 104) })
image(shopBtn.Icon, Catalog.ICON_SHOP, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.55), Size = UDim2.fromScale(1.15, 1.15), ZIndex = shopBtn.ZIndex })

-- Bottom-left cash readout. The wrap carries the device scale; cashBox keeps its own pop scale.
local cashWrap = Instance.new("Frame")
cashWrap.BackgroundTransparency = 1
cashWrap.AnchorPoint = Vector2.new(0, 1)
cashWrap.Position = UDim2.new(0, 18, 1, -14)
cashWrap.Size = UDim2.fromOffset(300, 96)
cashWrap.Parent = gui
local cashBox = Instance.new("Frame")
cashBox.BackgroundTransparency = 1
cashBox.Size = UDim2.fromOffset(300, 64)
cashBox.Parent = cashWrap
image(cashBox, Catalog.ICON_CASH, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.fromOffset(68, 68) })
local coinsLabel = label(cashBox, {
	Position = UDim2.fromOffset(74, 4),
	Size = UDim2.new(1, -74, 1, -8),
	Text = "$0",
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
	local h = gui.AbsoluteSize.Y
	local mobile = Device.kind() == "mobile"
	local sc = mobile and math.clamp(h / 520, 0.62, 0.9) or math.clamp(h / 900, 0.8, 1.15)
	railScale.Scale = sc
	wrapScale.Scale = sc
	rail.Position = UDim2.new(0, mobile and 8 or 16, mobile and 0.4 or 0.45, 0)
	-- Phones: cash goes top-left, clear of QUICK PLAY and the thumbstick at the bottom.
	cashWrap.AnchorPoint = mobile and Vector2.new(0, 0) or Vector2.new(0, 1)
	cashWrap.Position = mobile and UDim2.fromOffset(8, 6) or UDim2.new(0, 18, 1, -14)
end
layoutLobby()
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutLobby)
player:GetAttributeChangedSignal("ForceDevice"):Connect(layoutLobby)

-- Shop window.
local panel, body, close = Style.window(gui, "SHOP", "pink", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.new(0.8, 0, 0.82, 0),
	Visible = false,
	ZIndex = 5,
})
-- Clear shop: no body fill, cards float over a dim, blurred world (scrim hides the HUD behind).
panel.BackgroundTransparency = 1
panel:FindFirstChildOfClass("UIStroke").Enabled = false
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
label(body, { Size = UDim2.new(1, 0, 0, 34), Text = "- DRINKS -", ZIndex = body.ZIndex }, { stroke = 3 })
label(body, { Position = UDim2.fromOffset(0, 36), Size = UDim2.new(1, 0, 0, 20), Text = "Same juice, same rules. Your drink colors your glass, bottle and side.", TextColor3 = Style.MID, ZIndex = body.ZIndex }, { stroke = 0 })

local list = Instance.new("ScrollingFrame")
list.Position = UDim2.fromOffset(0, 66)
list.Size = UDim2.new(1, 0, 1, -128)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.ScrollBarThickness = 8
list.ScrollBarImageColor3 = Style.MID
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new()
list.ZIndex = body.ZIndex
list.Parent = body
local grid = Instance.new("UIGridLayout")
grid.CellSize = UDim2.new(0.25, -14, 0, 200)
grid.CellPadding = UDim2.new(0, 14, 0, 16)
grid.SortOrder = Enum.SortOrder.LayoutOrder
grid.Parent = list
local listPad = Instance.new("UIPadding")
listPad.PaddingTop = UDim.new(0, 8)
listPad.PaddingLeft = UDim.new(0, 6)
listPad.PaddingRight = UDim.new(0, 10)
listPad.Parent = list

local groupBtn = Style.slab(body, "GROUP GIFT · +$100", "info", {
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
local toastN = 0
local function showToast(msg)
	toastN += 1
	local n = toastN
	toast.Text = msg
	toastPill.Visible = true
	Style.popIn(toastPill)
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

local function setOpen(open)
	if open == panel.Visible then
		return
	end
	panel.Visible = open
	scrim.Enabled = open
	if open then
		ContextActionService:BindActionAtPriority("ShopNoZoom", function()
			return Enum.ContextActionResult.Sink
		end, false, 3000, Enum.UserInputType.MouseWheel)
		-- Gamepad B / Backspace close the shop.
		ContextActionService:BindActionAtPriority("ShopClose", function(_, state)
			if state == Enum.UserInputState.Begin then
				setOpen(false)
			end
			return Enum.ContextActionResult.Sink
		end, false, 3000, Enum.KeyCode.ButtonB, Enum.KeyCode.Backspace)
		if UserInputService.GamepadEnabled then
			-- Gamepad: land on the first item so the d-pad works straight away.
			for _, c in list:GetDescendants() do
				if c:IsA("GuiButton") and c.Visible then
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

local strokes = {}
for i, d in Catalog.drinks do
	local card = Instance.new("Frame")
	card.LayoutOrder = i
	card.BackgroundColor3 = Style.WHITE
	card.BackgroundTransparency = 0.2
	card.BorderSizePixel = 0
	card.ZIndex = list.ZIndex
	Style.corner(card, 12)
	strokes[d.id] = Style.stroke(card, 3)
	-- Drink colour wash, light at the top: the card itself says the flavour.
	local wash = Instance.new("UIGradient")
	wash.Rotation = 90
	wash.Color = ColorSequence.new(d.color:Lerp(Color3.new(1, 1, 1), 0.55), d.color:Lerp(Color3.new(0, 0, 0), 0.15))
	wash.Transparency = NumberSequence.new(0.35, 0.1)
	wash.Parent = card
	card.Parent = list
	image(card, d.icon, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 4),
		Size = UDim2.new(1, -16, 0, 108),
		ZIndex = card.ZIndex + 1,
	})
	label(card, { Position = UDim2.new(0, 6, 0, 112), Size = UDim2.new(1, -12, 0, 26), Text = d.name, ZIndex = card.ZIndex + 1 }, { stroke = 3 })
	local action = Style.slab(card, "", "go", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -10),
		Size = UDim2.new(1, -20, 0, 44),
		ZIndex = card.ZIndex + 2,
	})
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
	for _, d in Catalog.drinks do
		local b = cards[d.id]
		-- Equipped card gets a thick gold frame.
		strokes[d.id].Color = profile.equipped.drink == d.id and Style.GOLD or Style.INK
		strokes[d.id].Thickness = profile.equipped.drink == d.id and 5 or 3
		if profile.equipped.drink == d.id then
			b.Text = "EQUIPPED ✓"
			Style.setRole(b, "done")
			Style.setDim(b, false)
		elseif profile.drinks[d.id] then
			b.Text = "EQUIP"
			Style.setRole(b, "info")
			Style.setDim(b, false)
		else
			local can = profile.coins >= d.price
			b.Text = (can and "BUY " or "NEED ") .. Style.cash(d.price)
			Style.setRole(b, can and "go" or "neutral")
			Style.setDim(b, not can)
		end
	end
	groupBtn.Visible = profile.groupId ~= 0 and not profile.groupClaimed
	list.Size = UDim2.new(1, 0, 1, groupBtn.Visible and -128 or -70)
end

ShopNet.OnClientEvent:Connect(function(kind, data)
	if kind == "profile" then
		if profile and data.coins < profile.coins then
			Sfx.play("Coin") -- spent coins: a purchase went through
		end
		profile = data
		render()
	elseif kind == "toast" then
		showToast(data)
	end
end)

shopBtn.Activated:Connect(function()
	setOpen(not panel.Visible)
end)
goal.Activated:Connect(function()
	setOpen(true)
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
		local seated = matchHud.Visible
		rail.Visible = not seated
		cashBox.Visible = not seated
		if seated then
			setOpen(false)
		end
	end
	matchHud:GetPropertyChangedSignal("Visible"):Connect(sync)
	sync()
end)
