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
local function heading(text, y)
	return Style.label(body, { Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, 26), Text = text, ZIndex = Z }, { stroke = 3 })
end

heading("PICK A PLAYER", 0)
local list = Instance.new("ScrollingFrame")
list.Position = UDim2.fromOffset(0, 30)
list.Size = UDim2.new(1, 0, 1, -230)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.ScrollBarThickness = 8
list.ScrollBarImageColor3 = Style.MID
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new()
list.ZIndex = Z
list.Parent = body
local grid = Instance.new("UIGridLayout")
grid.CellSize = UDim2.new(0.5, -10, 0, 48)
grid.CellPadding = UDim2.fromOffset(10, 10)
grid.SortOrder = Enum.SortOrder.Name
grid.Parent = list
local listPad = Instance.new("UIPadding")
listPad.PaddingTop = UDim.new(0, 4)
listPad.PaddingLeft = UDim.new(0, 4)
listPad.PaddingRight = UDim.new(0, 12)
listPad.Parent = list
local empty = Style.label(body, {
	Position = UDim2.fromOffset(0, 60),
	Size = UDim2.new(1, 0, 0, 24),
	Text = "Nobody else is here yet",
	TextColor3 = Style.MID,
	ZIndex = Z,
}, { stroke = 0 })

local bottom = Instance.new("Frame")
bottom.BackgroundTransparency = 1
bottom.AnchorPoint = Vector2.new(0, 1)
bottom.Position = UDim2.fromScale(0, 1)
bottom.Size = UDim2.new(1, 0, 0, 192)
bottom.ZIndex = Z
bottom.Parent = body
Style.label(bottom, { Size = UDim2.new(1, 0, 0, 26), Text = "PICK A TROLL", ZIndex = Z }, { stroke = 3 })
local KINDS = { { id = "flash", text = "FLASH" }, { id = "goofy", text = "GOOFY HEAD" } }
if Config.FEATURES.trollScare then
	table.insert(KINDS, { id = "scare", text = "BOO!" }) -- off unless the owner turns it on
end
local kindBtns = {}
for i, k in KINDS do
	local w = 1 / #KINDS
	kindBtns[k.id] = Style.slab(bottom, k.text, "neutral", {
		Position = UDim2.new((i - 1) * w, i == 1 and 0 or 6, 0, 30),
		Size = UDim2.new(w, -6, 0, 46),
		ZIndex = Z,
	})
end
local payBtn = Style.slab(bottom, "SOON", "go", {
	Position = UDim2.fromOffset(0, 86),
	Size = UDim2.new(0.5, -6, 0, 52),
	ZIndex = Z,
})
local blockBtn = Style.slab(bottom, "BLOCK TROLLS: OFF", "done", {
	Position = UDim2.new(0.5, 6, 0, 86),
	Size = UDim2.new(0.5, -6, 0, 52),
	ZIndex = Z,
})
local hint = Style.label(bottom, {
	Position = UDim2.fromOffset(0, 146),
	Size = UDim2.new(1, 0, 0, 20),
	Text = "Lobby players only. Blocked players never get trolled.",
	TextColor3 = Style.MID,
	ZIndex = Z,
}, { stroke = 0 })
hint.TextScaled = false
hint.TextSize = 24 -- >= 14 px drawn at the smallest window scale (0.6)

local profile = nil -- from ShopService's "profile" push
local pickedPlayer: Player? = nil
local pickedKind = "flash"
local rows: { [Player]: TextButton } = {}

local function render()
	for pl, b in rows do
		Style.setRole(b, pl == pickedPlayer and "go" or "neutral")
	end
	for id, b in kindBtns do
		Style.setRole(b, id == pickedKind and "go" or "neutral")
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
	-- A slab's shadow is a sibling frame, so each grid cell is a plain frame holding one slab.
	local cell = Instance.new("Frame")
	cell.Name = string.lower(pl.DisplayName)
	cell.BackgroundTransparency = 1
	cell.ZIndex = Z
	cell.Parent = list
	local b = Style.slab(cell, pl.DisplayName, "neutral", { Size = UDim2.new(1, 0, 1, -6), ZIndex = Z })
	b.Activated:Connect(function()
		pickedPlayer = pl
		render()
	end)
	rows[pl] = b
	render()
end
local function removeRow(pl: Player)
	if rows[pl] then
		rows[pl].Parent:Destroy()
		rows[pl] = nil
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
