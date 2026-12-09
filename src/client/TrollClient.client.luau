-- TROLL window (opened by the TROLL rail tile in ShopClient through the OpenTroll event) and what a
-- trolled player sees. The server checks every troll; this script only asks.
-- While Config.PRODUCTS.troll is 0 the window still opens, but PAY reads SOON and the server refuses.
-- Layout: players on the left (avatar, name, @username), trolls on the right (picture, name, what it
-- does), PAY and the "block trolls on me" switch under the trolls.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Debris = game:GetService("Debris")
local SoundService = game:GetService("SoundService")

local player = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Catalog = require(ReplicatedStorage.Shared:WaitForChild("Catalog"))
local Style = require(ReplicatedStorage.Shared:WaitForChild("Style"))
local ShopNet = ReplicatedStorage:WaitForChild("PourNet"):WaitForChild("Shop")
local TROLL = Config.TROLL

local PRICE = 19
local FLASH_GAP = 3 -- seconds: even a server bug can never flash the screen twice in a row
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

-- Full-screen gui for the troll effects, so they also cover the top-bar inset.
local fxGui = Instance.new("ScreenGui")
fxGui.Name = "TrollFx"
fxGui.DisplayOrder = 50
fxGui.ResetOnSpawn = false
fxGui.IgnoreGuiInset = true
fxGui.ScreenInsets = Enum.ScreenInsets.None
fxGui.Parent = gui.Parent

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
	Size = UDim2.fromScale(0.75, 0.8),
	Visible = false,
	ZIndex = 5,
})
local limit = Instance.new("UISizeConstraint")
limit.MaxSize = Vector2.new(780, 540)
limit.Parent = panel
local fit = Instance.new("UIScale")
fit.Parent = panel
-- Short screens draw the window smaller; the logical size grows to match so the layout still fits.
local function refit()
	local s = math.clamp(gui.AbsoluteSize.Y / 600, 0.6, 1)
	fit.Scale = s
	panel.Size = UDim2.fromScale(0.75 / s, 0.8 / s)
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
-- Text >= 20 px so it stays >= 12 px drawn at the 0.6 phone scale.
local function text(parent, props, stroke)
	local l = Style.label(parent, props, { stroke = stroke or 2 })
	l.TextScaled = false
	l.TextSize = props.TextSize or 20
	l.TextTruncate = Enum.TextTruncate.AtEnd
	l.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
	return l
end
-- A pickable row: dark plate, 14 px corner, INK outline; picked = purple plate with a gold outline.
local function row(parent, props)
	local r = Instance.new("TextButton")
	r.AutoButtonColor = false
	r.Text = ""
	r.BackgroundColor3 = Style.DUSK_HI
	r.BorderSizePixel = 0
	r.ZIndex = Z
	for k, v in props do
		(r :: any)[k] = v
	end
	Style.corner(r, 14)
	local st = Style.stroke(r, 3, Style.INK, Enum.ApplyStrokeMode.Border)
	r.Parent = parent
	local function set(picked)
		r.BackgroundColor3 = picked and Style.ROLES.purple[3] or Style.DUSK_HI
		st.Color = picked and Style.GOLD or Style.INK
		st.Thickness = picked and 4 or 3
	end
	set(false)
	return r, set
end
local function round(im)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = im
end
local function column(x, w, title)
	local f = Instance.new("Frame")
	f.BackgroundTransparency = 1
	f.Position = UDim2.new(x, x == 0 and 0 or 8, 0, 0)
	f.Size = UDim2.new(w, -8, 1, 0)
	f.ZIndex = Z
	f.Parent = body
	text(f, { Size = UDim2.new(1, 0, 0, 28), Text = title, TextSize = 22, ZIndex = Z }, 3)
	return f
end

-------------------------------------------------------------------- players (left)
local left = column(0, 0.46, "PICK A PLAYER")
local list = Instance.new("ScrollingFrame")
list.Position = UDim2.fromOffset(0, 34)
list.Size = UDim2.new(1, 0, 1, -34)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.ScrollBarThickness = 6
list.ScrollBarImageColor3 = Style.MID
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new()
list.ZIndex = Z
list.Parent = left
local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 8)
listLayout.SortOrder = Enum.SortOrder.Name
listLayout.Parent = list
local listPad = Instance.new("UIPadding")
listPad.PaddingTop = UDim.new(0, 4)
listPad.PaddingLeft = UDim.new(0, 4)
listPad.PaddingRight = UDim.new(0, 12)
listPad.PaddingBottom = UDim.new(0, 4)
listPad.Parent = list
local empty = text(left, {
	Position = UDim2.fromOffset(0, 44),
	Size = UDim2.new(1, 0, 0, 52),
	Text = "Nobody else is here yet",
	TextColor3 = Style.MID,
	ZIndex = Z,
})
empty.TextWrapped = true

-------------------------------------------------------------------- trolls (right)
local right = column(0.46, 0.54, "PICK A TROLL")
local KINDS = {
	{ id = "flash", name = "FLASH", does = "Blinds their screen white" },
	{ id = "goofy", name = "GIANT HEAD", does = "Huge head for " .. TROLL.goofyTime .. " s" },
}
if Config.FEATURES.trollScare then
	table.insert(KINDS, { id = "scare", name = "BOO!", does = "A jump scare" }) -- off unless the owner turns it on
end
local kindBtns, kindSet = {}, {}
for i, k in KINDS do
	local r, set = row(right, { Position = UDim2.fromOffset(0, 34 + (i - 1) * 80), Size = UDim2.new(1, 0, 0, 72) })
	local icon = Instance.new("ImageLabel")
	icon.BackgroundColor3 = Style.WHITE
	icon.BackgroundTransparency = 0.85
	icon.Image = TROLL.icons[k.id] ~= "" and TROLL.icons[k.id] or Catalog.ICONS.troll
	icon.ScaleType = Enum.ScaleType.Fit
	icon.Position = UDim2.fromOffset(8, 8)
	icon.Size = UDim2.fromOffset(56, 56)
	icon.ZIndex = Z + 1
	icon.Parent = r
	Style.corner(icon, 10)
	text(r, { Position = UDim2.fromOffset(74, 8), Size = UDim2.new(1, -84, 0, 30), Text = k.name, TextSize = 24, ZIndex = Z + 1 }, 3)
	text(r, { Position = UDim2.fromOffset(74, 38), Size = UDim2.new(1, -84, 0, 24), Text = k.does, TextColor3 = Style.MID, ZIndex = Z + 1 }, 2)
	kindBtns[k.id], kindSet[k.id] = r, set
end
local afterKinds = 34 + #KINDS * 80 + 6
local payBtn = Style.slab(right, "SOON", "go", {
	Position = UDim2.fromOffset(0, afterKinds),
	Size = UDim2.new(1, 0, 0, 58),
	ZIndex = Z,
})
-- "Block trolls on me": a plain row with an ON / OFF switch pill, saved on the server.
local blockRow = Instance.new("TextButton")
blockRow.AutoButtonColor = false
blockRow.Text = ""
blockRow.BackgroundTransparency = 1
blockRow.Position = UDim2.fromOffset(0, afterKinds + 70)
blockRow.Size = UDim2.new(1, 0, 0, 40)
blockRow.ZIndex = Z
blockRow.Parent = right
text(blockRow, { Size = UDim2.new(1, -90, 1, 0), Text = "Block trolls on me", ZIndex = Z + 1 }, 2)
local switch = Instance.new("Frame")
switch.AnchorPoint = Vector2.new(1, 0.5)
switch.Position = UDim2.new(1, -4, 0.5, 0)
switch.Size = UDim2.fromOffset(76, 32)
switch.BorderSizePixel = 0
switch.ZIndex = Z + 1
switch.Parent = blockRow
Style.corner(switch, 16)
Style.stroke(switch, 2.5, Style.INK, Enum.ApplyStrokeMode.Border)
local switchText = text(switch, { Size = UDim2.fromScale(1, 1), Text = "OFF", TextXAlignment = Enum.TextXAlignment.Center, ZIndex = Z + 2 }, 2)

-------------------------------------------------------------------- state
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
	switch.BackgroundColor3 = blocked and Style.ROLES.go[2] or Style.DUSK_LO
	switchText.Text = blocked and "ON" or "OFF"
end

local function addRow(pl: Player)
	if pl == player or rows[pl] then
		return
	end
	local r, set = row(list, { Name = string.lower(pl.DisplayName), Size = UDim2.new(1, 0, 0, 68) })
	local face = Instance.new("ImageLabel")
	face.BackgroundColor3 = Style.MID
	face.Position = UDim2.fromOffset(8, 8)
	face.Size = UDim2.fromOffset(52, 52)
	face.ZIndex = Z + 1
	face.Parent = r
	round(face)
	Style.stroke(face, 2.5, Style.INK, Enum.ApplyStrokeMode.Border)
	task.spawn(function()
		local ok, img = pcall(Players.GetUserThumbnailAsync, Players, pl.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
		if ok and face.Parent then
			face.Image = img
		end
	end)
	text(r, { Position = UDim2.fromOffset(70, 8), Size = UDim2.new(1, -80, 0, 28), Text = pl.DisplayName, TextSize = 22, ZIndex = Z + 1 }, 3)
	text(r, { Position = UDim2.fromOffset(70, 36), Size = UDim2.new(1, -80, 0, 24), Text = "@" .. pl.Name, TextColor3 = Style.MID, ZIndex = Z + 1 }, 2)
	r.Activated:Connect(function()
		pickedPlayer = pl
		render()
	end)
	rows[pl], rowSet[pl] = r, set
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
blockRow.Activated:Connect(function()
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

-------------------------------------------------------------------- what the target sees
local function sound(id, volume)
	if id == 0 then
		return
	end
	local s = Instance.new("Sound")
	s.SoundId = "rbxassetid://" .. id
	s.Volume = volume
	s.Parent = SoundService
	s:Play()
	Debris:AddItem(s, 6)
end

-- ONE big flash: the screen goes white, holds, then fades over 1.5 s. Never repeated or pulsed.
-- Reduced motion gets a softer white; the Reduced flashes setting gets only a faint tint.
local lastFlash = -math.huge
local function bigFlash()
	if os.clock() - lastFlash < FLASH_GAP then
		return
	end
	lastFlash = os.clock()
	sound(TROLL.flashSound, 0.9)
	local f = Instance.new("Frame")
	f.BackgroundColor3 = Style.WHITE
	f.BackgroundTransparency = Style.reducedFlashes() and 0.88 or (Style.reduced() and 0.4 or 0)
	f.BorderSizePixel = 0
	f.Size = UDim2.fromScale(1, 1)
	f.Active = false
	f.Parent = fxGui
	task.delay(0.5, function()
		local t = TweenService:Create(f, TweenInfo.new(1.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { BackgroundTransparency = 1 })
		t.Completed:Once(function()
			f:Destroy()
		end)
		t:Play()
	end)
end

-- BOO! (only when FEATURES.trollScare is on): the scare picture pops up full screen for about a
-- second, or a big "BOO!" text if no picture is set yet.
local function scare()
	sound(TROLL.scareSound, 1)
	if TROLL.scareImage == "" then
		Style.announce(fxGui, "BOO!", "info", 0.8)
		return
	end
	local im = Instance.new("ImageLabel")
	im.BackgroundTransparency = 1
	im.Image = TROLL.scareImage
	im.ScaleType = Enum.ScaleType.Fit
	im.AnchorPoint = Vector2.new(0.5, 0.5)
	im.Position = UDim2.fromScale(0.5, 0.5)
	im.Size = UDim2.fromScale(0.6, 0.6)
	im.Parent = fxGui
	TweenService:Create(im, TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.fromScale(1, 1) }):Play()
	task.delay(1.1, function()
		local t = TweenService:Create(im, TweenInfo.new(0.4), { ImageTransparency = 1 })
		t.Completed:Once(function()
			im:Destroy()
		end)
		t:Play()
	end)
end

ShopNet.OnClientEvent:Connect(function(kind, data)
	if kind == "profile" then
		profile = data
		render()
	elseif kind == "trolled" and data == "flash" then
		bigFlash()
	elseif kind == "trolled" and data == "scare" and Config.FEATURES.trollScare then
		scare()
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
