-- TROLL window (opened by the TROLL rail tile in ShopClient through the OpenTroll event) and the
-- flash a trolled player sees. The server checks every troll; this script only asks.
-- While Config.PRODUCTS.troll is 0 the window still opens, but PAY reads SOON and the server refuses.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Style = require(ReplicatedStorage.Shared:WaitForChild("Style"))
local ShopNet = ReplicatedStorage:WaitForChild("PourNet"):WaitForChild("Shop")

local PRICE = 19
local FLASH_GAP = 3 -- seconds: even a server bug can never strobe the screen
local PAY_GAP = 1 -- seconds between PAY presses

local openEvent = script.Parent:FindFirstChild("OpenTroll") or Instance.new("BindableEvent")
openEvent.Name = "OpenTroll"
openEvent.Parent = script.Parent

local gui = Instance.new("ScreenGui")
gui.Name = "TrollHud"
gui.DisplayOrder = 7 -- above the shop HUD (5) and this window's own scrim (6)
gui.ResetOnSpawn = false
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

-- Full-screen gui for the flash, so it also covers the top-bar inset.
local flashGui = Instance.new("ScreenGui")
flashGui.Name = "TrollFlash"
flashGui.DisplayOrder = 50
flashGui.ResetOnSpawn = false
flashGui.IgnoreGuiInset = true
flashGui.ScreenInsets = Enum.ScreenInsets.None
flashGui.Parent = gui.Parent

-- Dim shade under the window. It takes every tap, so the lobby rail can't open a second window
-- underneath; tapping it closes TROLL.
local scrim = Instance.new("ScreenGui")
scrim.Name = "TrollScrim"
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

local panel, body, close = Style.window(gui, "TROLL", "purple", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(0.7, 0.8),
	Visible = false,
	ZIndex = 5,
})
local limit = Instance.new("UISizeConstraint")
limit.MaxSize = Vector2.new(620, 540)
limit.Parent = panel
local fit = Instance.new("UIScale")
fit.Parent = panel
-- Short screens draw the window smaller; the logical size grows to match so the layout still fits.
local function refit()
	local s = math.clamp(gui.AbsoluteSize.Y / 600, 0.6, 1)
	fit.Scale = s
	panel.Size = UDim2.fromScale(0.7 / s, 0.8 / s)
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
-- Same look as SHOP / SKINS / CODES: opaque gradient cards (14 px corner, 3 px INK stroke, gold when
-- picked), dark tag pills, and text >= 20 px so it stays >= 12 px drawn at the 0.6 phone scale.
local function text(parent, props, stroke)
	local l = Style.label(parent, props, { stroke = stroke or 2 })
	l.TextScaled = false
	l.TextSize = props.TextSize or 20
	l.TextTruncate = Enum.TextTruncate.AtEnd
	return l
end
local function card(parent, role, props)
	local c = Instance.new("TextButton")
	c.AutoButtonColor = false
	c.Text = ""
	c.BackgroundColor3 = Style.WHITE
	c.BorderSizePixel = 0
	c.ZIndex = Z
	for k, v in props or {} do
		(c :: any)[k] = v
	end
	Style.corner(c, 14)
	local wash = Instance.new("UIGradient")
	wash.Rotation = 90
	wash.Parent = c
	local st = Style.stroke(c, 3, Style.INK, Enum.ApplyStrokeMode.Border)
	c.Parent = parent
	local function set(picked)
		local r = Style.ROLES[picked and "go" or role]
		wash.Color = ColorSequence.new(r[1], r[3]) -- light top, deep bottom
		st.Color = picked and Style.GOLD or Style.INK
		st.Thickness = picked and 4 or 3
	end
	set(false)
	return c, set
end
local function pill(parent, role, words)
	local tag = Instance.new("Frame")
	tag.AnchorPoint = Vector2.new(1, 0.5)
	tag.AutomaticSize = Enum.AutomaticSize.X
	tag.Position = UDim2.new(1, -10, 0.5, 0)
	tag.Size = UDim2.fromOffset(0, 28)
	tag.BackgroundColor3 = Style.ROLES[role][3]
	tag.BorderSizePixel = 0
	tag.ZIndex = parent.ZIndex + 1
	Style.corner(tag, 14)
	Style.stroke(tag, 2.5, Style.INK, Enum.ApplyStrokeMode.Border)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 10)
	pad.PaddingRight = UDim.new(0, 10)
	pad.Parent = tag
	tag.Parent = parent
	local l = text(tag, { AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromScale(0, 1), Text = words, ZIndex = tag.ZIndex + 1 })
	l.TextTruncate = Enum.TextTruncate.None
	return tag
end

text(body, { Size = UDim2.new(1, 0, 0, 26), Text = "PICK A PLAYER", TextSize = 22, ZIndex = Z }, 3)
local list = Instance.new("ScrollingFrame")
list.Position = UDim2.fromOffset(0, 30)
list.Size = UDim2.new(1, 0, 1, -244)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.ScrollBarThickness = 8
list.ScrollBarImageColor3 = Style.MID
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new()
list.ZIndex = Z
list.Parent = body
local grid = Instance.new("UIGridLayout")
grid.CellSize = UDim2.new(0.5, -10, 0, 52)
grid.CellPadding = UDim2.fromOffset(10, 10)
grid.SortOrder = Enum.SortOrder.Name
grid.Parent = list
local listPad = Instance.new("UIPadding")
listPad.PaddingTop = UDim.new(0, 4)
listPad.PaddingLeft = UDim.new(0, 4)
listPad.PaddingRight = UDim.new(0, 12)
listPad.Parent = list
local empty = text(body, {
	Position = UDim2.fromOffset(0, 60),
	Size = UDim2.new(1, 0, 0, 24),
	Text = "Nobody else is here yet",
	TextColor3 = Style.MID,
	ZIndex = Z,
})

local bottom = Instance.new("Frame")
bottom.BackgroundTransparency = 1
bottom.AnchorPoint = Vector2.new(0, 1)
bottom.Position = UDim2.fromScale(0, 1)
bottom.Size = UDim2.new(1, 0, 0, 206)
bottom.ZIndex = Z
bottom.Parent = body
text(bottom, { Size = UDim2.new(1, 0, 0, 26), Text = "PICK A TROLL", TextSize = 22, ZIndex = Z }, 3)
-- Pill = how long it lasts, so each troll says what it does at a glance.
local KINDS = { { id = "flash", text = "FLASH", time = "0.25 s" }, { id = "goofy", text = "GOOFY", time = "5 s" } }
if Config.FEATURES.trollScare then
	table.insert(KINDS, { id = "scare", text = "BOO!", time = "1 s" }) -- off unless the owner turns it on
end
local kindSet = {}
local kindBtns = {}
for i, k in KINDS do
	local w = 1 / #KINDS
	local c, set = card(bottom, "purple", {
		Position = UDim2.new((i - 1) * w, i == 1 and 0 or 6, 0, 30),
		Size = UDim2.new(w, -6, 0, 60),
	})
	text(c, { Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -100, 1, 0), Text = k.text, TextSize = 22, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = Z + 1 }, 3)
	pill(c, "purple", k.time)
	kindBtns[k.id], kindSet[k.id] = c, set
end
local payBtn = Style.slab(bottom, "SOON", "go", {
	Position = UDim2.fromOffset(0, 102),
	Size = UDim2.new(0.5, -6, 0, 52),
	ZIndex = Z,
})
local blockBtn = Style.slab(bottom, "BLOCK TROLLS: OFF", "done", {
	Position = UDim2.new(0.5, 6, 0, 102),
	Size = UDim2.new(0.5, -6, 0, 52),
	ZIndex = Z,
})
local hint = text(bottom, {
	Position = UDim2.fromOffset(0, 160),
	Size = UDim2.new(1, 0, 0, 46), -- two lines of 20 px on narrow windows
	Text = "Lobby players only. Blocked players never get trolled.",
	TextColor3 = Style.MID,
	ZIndex = Z,
})
hint.TextTruncate = Enum.TextTruncate.None
hint.TextWrapped = true

local profile = nil -- from ShopService's "profile" push
local pickedPlayer: Player? = nil
local pickedKind = "flash"
local rows: { [Player]: TextButton } = {}
local rowSet: { [Player]: (boolean) -> () } = {}

local function render()
	for pl, set in rowSet do
		set(pl == pickedPlayer)
	end
	for id, set in kindSet do
		set(id == pickedKind)
	end
	empty.Visible = next(rows) == nil
	local charges = profile and profile.trollCharges or 0
	local on = Config.PRODUCTS.troll ~= 0
	payBtn.Label.Text = not on and "SOON" or charges > 0 and ("USE TROLL (" .. charges .. ")") or ("PAY R$" .. PRICE)
	Style.setDim(payBtn, not on or pickedPlayer == nil)
	local blocked = profile and profile.blockTrolls == true
	blockBtn.Label.Text = blocked and "BLOCK TROLLS: ON" or "BLOCK TROLLS: OFF"
	Style.setRole(blockBtn, blocked and "danger" or "done")
end

local function addRow(pl: Player)
	if pl == player or rows[pl] then
		return
	end
	local c, set = card(list, "neutral", { Name = string.lower(pl.DisplayName) })
	text(c, { Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -24, 1, 0), Text = pl.DisplayName, TextSize = 22, ZIndex = Z + 1 }, 3)
	c.Activated:Connect(function()
		pickedPlayer = pl
		render()
	end)
	rows[pl], rowSet[pl] = c, set
	render()
end
local function removeRow(pl: Player)
	if rows[pl] then
		rows[pl]:Destroy()
		rows[pl], rowSet[pl] = nil, nil
	end
	if pickedPlayer == pl then
		pickedPlayer = nil
	end
	render()
end
for _, pl in Players:GetPlayers() do
	addRow(pl)
end
Players.PlayerAdded:Connect(addRow)
Players.PlayerRemoving:Connect(removeRow)

for id, b in kindBtns do
	b.Activated:Connect(function()
		pickedKind = id
		render()
	end)
end
local lastPay = -math.huge
payBtn.Activated:Connect(function()
	if Config.PRODUCTS.troll == 0 then
		return -- off: the server would refuse anyway, and no prompt can open
	end
	if pickedPlayer and os.clock() - lastPay >= PAY_GAP then
		lastPay = os.clock()
		ShopNet:FireServer("troll", { target = pickedPlayer.UserId, kind = pickedKind })
	end
end)
blockBtn.Activated:Connect(function()
	if profile then
		ShopNet:FireServer("trollBlock", not profile.blockTrolls)
	end
end)

local function setOpen(open)
	if open == panel.Visible then
		return
	end
	panel.Visible = open
	scrim.Enabled = open
	Style.blur(open)
	if open then
		ShopNet:FireServer("hello") -- fresh charges and block state
		render()
		Style.popIn(panel, fit.Scale)
		-- Gamepad B / Backspace close, like the shop.
		ContextActionService:BindActionAtPriority("TrollClose", function(_, state)
			if state == Enum.UserInputState.Begin and not UserInputService:GetFocusedTextBox() then
				setOpen(false)
			end
			return Enum.ContextActionResult.Sink
		end, false, 3000, Enum.KeyCode.ButtonB, Enum.KeyCode.Backspace)
		if UserInputService.GamepadEnabled then
			local first = next(rows) and select(2, next(rows)) or kindBtns.flash
			GuiService.SelectedObject = first
		end
	else
		ContextActionService:UnbindAction("TrollClose")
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

local lastFlash = -math.huge
ShopNet.OnClientEvent:Connect(function(kind, data)
	if kind == "profile" then
		profile = data
		render()
	elseif kind == "trolled" and data == "flash" then
		-- ONE short white flash (Style.flash fades over 0.25 s). Never repeated.
		if os.clock() - lastFlash >= FLASH_GAP then
			lastFlash = os.clock()
			Style.flash(flashGui, Style.WHITE, 0.35)
		end
	elseif kind == "trolled" and data == "scare" and Config.FEATURES.trollScare then
		-- Mild cartoon "BOO!" pop-up: no sound, no image, no flashing. Off by default.
		Style.announce(flashGui, "BOO!", "info", 0.8)
	end
end)

-- Close while seated at a table (the match HUD owns the screen then).
task.spawn(function()
	local matchHud = player.PlayerGui:WaitForChild("PourHud"):WaitForChild("Match")
	matchHud:GetPropertyChangedSignal("Visible"):Connect(function()
		if matchHud.Visible then
			setOpen(false)
		end
	end)
end)

render()
