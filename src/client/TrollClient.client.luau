-- TROLL window (opened by the TROLL rail tile in ShopClient through the OpenTroll event) and what a
-- trolled player sees. The server checks every troll; this script only asks.
-- While Config.PRODUCTS.troll is 0 the window still opens, but PAY reads SOON and the server refuses.
-- Layout: players on the left (avatar, name, @username), big troll art cards on the right, PAY and
-- the "they never see who sent it" line under the cards. Trolls are anonymous.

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
	local s = math.clamp(gui.AbsoluteSize.Y / 600, 0.7, 1) -- 0.7 floor keeps 20 px text >= 14 px drawn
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
-- Text >= 20 px; the window never draws below 0.7 scale (refit), so text stays >= 14 px on phones.
local function text(parent, props, stroke, font)
	local l = Style.label(parent, props, { stroke = stroke or 2, font = font })
	l.TextScaled = false
	l.TextSize = props.TextSize or 20
	l.TextTruncate = Enum.TextTruncate.AtEnd
	l.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
	return l
end
-- A pickable plate (player row or troll card): dark dusk wash; picked = bright purple wash, thick
-- gold outline and a check badge, so the pick never rides on colour alone.
local function pickable(parent, props)
	local r = Instance.new("TextButton")
	r.AutoButtonColor = false
	r.Text = ""
	r.BackgroundColor3 = Style.WHITE
	r.BorderSizePixel = 0
	r.ZIndex = Z
	for k, v in props do
		(r :: any)[k] = v
	end
	Style.corner(r, 14)
	local st = Style.stroke(r, 3, Style.INK, Enum.ApplyStrokeMode.Border)
	local wash = Instance.new("UIGradient")
	wash.Rotation = 90
	wash.Parent = r
	local tick = Instance.new("ImageLabel")
	tick.BackgroundTransparency = 1
	tick.Image = Catalog.ICONS.check
	tick.ScaleType = Enum.ScaleType.Fit
	tick.AnchorPoint = Vector2.new(1, 0)
	tick.Position = UDim2.new(1, -6, 0, 6)
	tick.Size = UDim2.fromOffset(30, 30)
	tick.ZIndex = Z + 3
	tick.Parent = r
	r.Parent = parent
	local c = Style.ROLES.purple
	local function set(picked)
		wash.Color = picked and ColorSequence.new(c[1], c[3]) or ColorSequence.new(Style.DUSK_HI, Style.DUSK_LO:Lerp(c[3], 0.35))
		st.Color = picked and Style.GOLD or Style.INK
		st.Thickness = picked and 4.5 or 3
		tick.Visible = picked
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
	text(f, { Size = UDim2.new(1, 0, 0, 28), Text = title, TextSize = 22, TextColor3 = Style.GOLD, ZIndex = Z }, 3)
	return f
end

-- Saved charges ("2 SAVED") in the header, left of the X; hidden at 0.
local saved = text(panel.Header, {
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -82, 0.5, -2),
	Size = UDim2.fromOffset(160, 34),
	TextSize = 26,
	TextColor3 = Style.GOLD,
	TextXAlignment = Enum.TextXAlignment.Right,
	ZIndex = panel.Header.ZIndex + 1,
}, 3)
saved.Visible = false

-------------------------------------------------------------------- players (left)
local left = column(0, 0.44, "1. PICK A PLAYER")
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
-- Empty state: faded troll art and two short lines, centred in the column.
local empty = Instance.new("Frame")
empty.BackgroundTransparency = 1
empty.AnchorPoint = Vector2.new(0.5, 0.5)
empty.Position = UDim2.new(0.5, 0, 0.5, 14)
empty.Size = UDim2.new(1, 0, 0, 170)
empty.ZIndex = Z
empty.Parent = left
local emptyArt = Instance.new("ImageLabel")
emptyArt.BackgroundTransparency = 1
emptyArt.Image = Catalog.ICONS.troll
emptyArt.ImageTransparency = 0.45
emptyArt.ScaleType = Enum.ScaleType.Fit
emptyArt.AnchorPoint = Vector2.new(0.5, 0)
emptyArt.Position = UDim2.fromScale(0.5, 0)
emptyArt.Size = UDim2.fromOffset(84, 84)
emptyArt.ZIndex = Z
emptyArt.Parent = empty
text(empty, { Position = UDim2.fromOffset(0, 92), Size = UDim2.new(1, 0, 0, 28), Text = "Nobody else is here yet", TextSize = 22, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = Z }, 2.5)
text(empty, { Position = UDim2.fromOffset(0, 124), Size = UDim2.new(1, 0, 0, 24), Text = "Trolls work on lobby players", TextColor3 = Style.MID, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = Z }, 2, Enum.Font.GothamBold)

-------------------------------------------------------------------- trolls (right)
local right = column(0.44, 0.56, "2. PICK A TROLL")
local KINDS = {
	{ id = "flash", name = "FLASH", does = "Screen flash" },
	{ id = "goofy", name = "GIANT HEAD", does = "Big head " .. TROLL.goofyTime .. " s" },
}
if Config.FEATURES.trollScare then
	table.insert(KINDS, { id = "scare", name = "BOO!", does = "Jump scare" }) -- off unless the owner turns it on
end
-- Big art cards side by side; they take whatever height PAY and the footer leave.
local deck = Instance.new("Frame")
deck.BackgroundTransparency = 1
deck.Position = UDim2.fromOffset(0, 36)
deck.Size = UDim2.new(1, 0, 1, -36 - 100)
deck.ZIndex = Z
deck.Parent = right
local deckLayout = Instance.new("UIListLayout")
deckLayout.FillDirection = Enum.FillDirection.Horizontal
deckLayout.Padding = UDim.new(0, 10)
deckLayout.SortOrder = Enum.SortOrder.LayoutOrder
deckLayout.Parent = deck
local kindBtns, kindSet = {}, {}
local n = #KINDS
for i, k in KINDS do
	local r, set = pickable(deck, { LayoutOrder = i, Size = UDim2.new(1 / n, -10 * (n - 1) / n, 1, -4) })
	local plate = Instance.new("Frame")
	plate.BackgroundColor3 = Style.WHITE
	plate.BackgroundTransparency = 0.85
	plate.BorderSizePixel = 0
	plate.Position = UDim2.fromOffset(8, 8)
	plate.Size = UDim2.new(1, -16, 1, -66)
	plate.ZIndex = Z + 1
	plate.Parent = r
	Style.corner(plate, 10)
	local art = Instance.new("ImageLabel")
	art.BackgroundTransparency = 1
	art.Image = TROLL.icons[k.id] ~= "" and TROLL.icons[k.id] or Catalog.ICONS.troll
	art.ScaleType = Enum.ScaleType.Fit
	art.Position = UDim2.fromOffset(4, 4)
	art.Size = UDim2.new(1, -8, 1, -8)
	art.ZIndex = Z + 2
	art.Parent = plate
	local name = text(r, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 6, 1, -30), Size = UDim2.new(1, -12, 0, 28), Text = k.name, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = Z + 1 }, 3)
	name.TextScaled = true -- 20-24 px: "GIANT HEAD" fits narrow phones and the 3-card deck
	local cap = Instance.new("UITextSizeConstraint")
	cap.MinTextSize = 20
	cap.MaxTextSize = 24
	cap.Parent = name
	text(r, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 6, 1, -6), Size = UDim2.new(1, -12, 0, 24), Text = k.does, TextColor3 = Style.MID, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = Z + 1 }, 2, Enum.Font.GothamBold)
	kindBtns[k.id], kindSet[k.id] = r, set
end
local payBtn = Style.slab(right, "SOON", "go", {
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 0, 1, -32),
	Size = UDim2.new(1, 0, 0, 58),
	ZIndex = Z,
})
text(right, {
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.fromScale(0, 1),
	Size = UDim2.new(1, 0, 0, 24),
	Text = "They never see who sent it",
	TextColor3 = Style.MID,
	TextXAlignment = Enum.TextXAlignment.Center,
	ZIndex = Z,
}, 2, Enum.Font.GothamBold)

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
	saved.Visible = charges > 0
	saved.Text = charges .. " SAVED"
end

local function addRow(pl: Player)
	if pl == player or rows[pl] then
		return
	end
	local r, set = pickable(list, { Name = string.lower(pl.DisplayName), Size = UDim2.new(1, 0, 0, 68) })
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
	text(r, { Position = UDim2.fromOffset(70, 8), Size = UDim2.new(1, -112, 0, 28), Text = pl.DisplayName, TextSize = 22, ZIndex = Z + 1 }, 3)
	text(r, { Position = UDim2.fromOffset(70, 36), Size = UDim2.new(1, -112, 0, 24), Text = "@" .. pl.Name, TextColor3 = Style.MID, ZIndex = Z + 1 }, 2, Enum.Font.GothamBold)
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

local function setOpen(open)
	if open == panel.Visible then
		return
	end
	panel.Visible = open
	scrim.Enabled = open
	Style.blur(open)
	if open then
		ShopNet:FireServer("hello") -- fresh charges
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
