-- Streak Saver offer (owner 2026-12-08): a centred "SAVE YOUR STREAK!" window after a loss that ended a
-- streak. Colour plan: a cool navy-to-purple body so the warm gold-to-orange CTA is the brightest thing on
-- screen; the flame badge and number are warm too; "No thanks" is quiet grey. No timer: the server offer has
-- no deadline. X, No thanks, the shade, B / Backspace and buying all close it. Closing keeps the offer: the
-- Results panel's SAVE STREAK button stays until the offer ends. TableClient decides when to show it.
-- Vertical rhythm: header | 16 | badge | 8 | subtext | 14 | CTA | 10 | No thanks | 16.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ContextActionService = game:GetService("ContextActionService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style"))

local player = Players.LocalPlayer
local Popup = {}

local hex = Color3.fromHex
local W = 460 -- logical width; refit() picks the height and the scale
local HEADER, PAD, SIDE = 74, 16, 20 -- Style.window header height; top/bottom gap; body side padding
local BADGE, SUB, CTA_MIN, LINK = 100, 20, 56, 20 -- block heights (logical px)
local FLAME = "rbxassetid://140383622499151" -- icons2/flame_1.png (StreakTags orange tier)
local ROBUX = "rbxasset://textures/ui/common/robux@3x.png" -- Roblox's own Robux glyph (ships with every client)
local MUTED = hex("B4B4CC")
local QUIET = hex("8A8AA3")
local WARM = hex("FF9A3C")

local gui = Instance.new("ScreenGui")
gui.Name = "StreakSaverHud"
gui.DisplayOrder = 7 -- TROLL's tier: over the match HUD, under Settings (9) and the gear (10); OpenWindow keeps them apart
gui.ResetOnSpawn = false
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

-- Dim shade under the window; it takes every tap, and tapping it closes the window.
local scrim = Instance.new("ScreenGui")
scrim.Name = "StreakSaverScrim"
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

-- Same window as SETTINGS / TROLL (corner, outline, studded purple header, red X), with a navy-to-purple
-- body that carries a faint warm glow under the badge.
local panel, body, close = Style.window(gui, "SAVE YOUR STREAK!", "purple", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(W, 330),
	Visible = false,
	ZIndex = 5,
})
panel.BodyWash.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, hex("3A2361")),
	ColorSequenceKeypoint.new(0.3, hex("4A2A5E")), -- warm hint under the badge
	ColorSequenceKeypoint.new(1, hex("151A3A")),
})
-- Title centred with the same room on both sides as the X takes on the right (refit sets the width).
local title = panel.Header.Title
title.AnchorPoint = Vector2.new(0.5, 0.5)
title.Position = UDim2.fromScale(0.5, 0.5)
title.TextXAlignment = Enum.TextXAlignment.Center
local titleMax = Instance.new("UITextSizeConstraint")
titleMax.MaxTextSize = 26
titleMax.Parent = title
body.Position = UDim2.fromOffset(SIDE, HEADER + PAD)
body.Size = UDim2.new(1, -2 * SIDE, 1, -(HEADER + 2 * PAD))
local fit = Instance.new("UIScale")
fit.Parent = panel

-- Free cursor while open (works in first person too).
local modal = Instance.new("TextButton")
modal.Modal = true
modal.BackgroundTransparency = 1
modal.Text = ""
modal.Size = UDim2.fromOffset(0, 0)
modal.Parent = panel

local Z = body.ZIndex + 1
local function circle(parent, size, color, transparency, z)
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.new(0.5, 0, 0, 42)
	f.Size = UDim2.fromOffset(size, size)
	f.BackgroundColor3 = color
	f.BackgroundTransparency = transparency
	f.BorderSizePixel = 0
	f.ZIndex = z
	Style.corner(f).CornerRadius = UDim.new(0.5, 0)
	f.Parent = parent
	return f
end

-- Badge: a soft warm glow (stacked faint rings), a dark disc, the flame on it, the number over its base.
local badge = Instance.new("Frame")
badge.BackgroundTransparency = 1
badge.Size = UDim2.new(1, 0, 0, BADGE)
badge.ZIndex = Z
badge.Parent = body
for _, d in { 116, 106, 98, 92 } do
	circle(badge, d, WARM, 0.93, Z)
end
local disc = circle(badge, 84, hex("120E22"), 0, Z + 1)
Style.stroke(disc, 3)
local flame = Instance.new("ImageLabel")
flame.BackgroundTransparency = 1
flame.Image = FLAME
flame.ScaleType = Enum.ScaleType.Fit
flame.AnchorPoint = Vector2.new(0.5, 0.5)
flame.Position = UDim2.new(0.5, 0, 0, 32)
flame.Size = UDim2.fromOffset(54, 54)
flame.ZIndex = Z + 2
flame.Parent = badge
local num = Style.label(badge, {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0, 78),
	Size = UDim2.fromOffset(0, 54),
	AutomaticSize = Enum.AutomaticSize.X,
	TextScaled = false,
	TextSize = 56,
	ZIndex = Z + 3,
}, { font = Enum.Font.LuckiestGuy, stroke = 4.5 })
local numGrad = Instance.new("UIGradient")
numGrad.Rotation = 90
numGrad.Color = ColorSequence.new(hex("FFE94A"), hex("FF8A00"))
numGrad.Parent = num

local line = Style.label(body, {
	Position = UDim2.new(0, 0, 0, BADGE + 8),
	Size = UDim2.new(1, 0, 0, SUB),
	TextScaled = false,
	TextSize = SUB,
	Font = Enum.Font.BuilderSansExtraBold,
	TextColor3 = MUTED,
	ZIndex = Z,
}, { stroke = 0 })

-- The CTA: the "pour" slab (gold top, orange bottom, dark outline, top shine), full body width.
-- Its own content row so the Robux glyph sits before the price.
local CTA_Y = BADGE + 8 + SUB + 14
local cta = Style.slab(body, "", "pour", {
	Position = UDim2.fromOffset(0, CTA_Y),
	Size = UDim2.new(1, 0, 0, CTA_MIN),
	ZIndex = Z + 1,
})
local ctaRow = Instance.new("Frame")
ctaRow.BackgroundTransparency = 1
ctaRow.Size = UDim2.fromScale(1, 1)
ctaRow.ZIndex = cta.ZIndex
ctaRow.Parent = cta
local ctaList = Instance.new("UIListLayout")
ctaList.FillDirection = Enum.FillDirection.Horizontal
ctaList.HorizontalAlignment = Enum.HorizontalAlignment.Center
ctaList.VerticalAlignment = Enum.VerticalAlignment.Center
ctaList.SortOrder = Enum.SortOrder.LayoutOrder
ctaList.Padding = UDim.new(0, 8)
ctaList.Parent = ctaRow
local function ctaText(order)
	local l = Style.label(ctaRow, {
		Size = UDim2.fromOffset(0, 34),
		AutomaticSize = Enum.AutomaticSize.X,
		TextScaled = false,
		TextSize = 30,
		LayoutOrder = order,
		ZIndex = cta.ZIndex,
	}, { stroke = 2.5 })
	return l
end
local ctaSave = ctaText(1)
ctaSave.Text = "SAVE  ·"
-- Robux glyph with a dark outline: an ink copy behind, a white copy on top.
local robux = Instance.new("ImageLabel")
robux.BackgroundTransparency = 1
robux.Image = ROBUX
robux.ImageColor3 = Style.INK
robux.Size = UDim2.fromOffset(30, 30)
robux.LayoutOrder = 2
robux.ZIndex = cta.ZIndex
robux.Parent = ctaRow
local robuxFace = robux:Clone()
robuxFace.ImageColor3 = Style.WHITE
robuxFace.AnchorPoint = Vector2.new(0.5, 0.5)
robuxFace.Position = UDim2.fromScale(0.5, 0.5)
robuxFace.Size = UDim2.fromOffset(25, 25)
robuxFace.Parent = robux
local ctaPrice = ctaText(3)

-- Quiet text button 10 px under the CTA. Its hit box is centred on the text and grows on small screens so
-- it stays >= 44 px tall on screen (it may reach under the CTA, which sits above it).
local noThanks = Instance.new("TextButton")
noThanks.AutoButtonColor = false
noThanks.BackgroundTransparency = 1
noThanks.AnchorPoint = Vector2.new(0.5, 0.5)
noThanks.Font = Enum.Font.BuilderSansExtraBold
noThanks.Text = "No thanks"
noThanks.TextSize = LINK
noThanks.TextColor3 = QUIET
noThanks.ZIndex = Z
noThanks.Parent = body

-- Compact on every screen: at most ~70 % of the safe-area height, never below 0.7 (20 px text stays
-- >= 14 px). The CTA grows so it stays >= 44 px tall on screen; the window height follows.
local function refit()
	local size = gui.AbsoluteSize
	local h0 = HEADER + PAD + BADGE + 8 + SUB + 14 + CTA_MIN + 10 + LINK + PAD
	local s = math.clamp(math.min(0.7 * size.Y / h0, (size.X - 16) / W, 1), 0.7, 1)
	local ctaH = math.max(CTA_MIN, math.ceil(44 / s))
	local linkY = CTA_Y + ctaH + 10
	local xSize = math.max(54, math.ceil(44 / s)) -- Style.window's X rule
	fit.Scale = s
	title.Size = UDim2.new(1, -2 * (xSize + 24), 0, 40)
	cta.Size = UDim2.new(1, 0, 0, ctaH)
	noThanks.Position = UDim2.new(0.5, 0, 0, linkY + LINK / 2)
	noThanks.Size = UDim2.new(0.6, 0, 0, math.max(44, math.ceil(44 / s)))
	panel.Size = UDim2.fromOffset(W, HEADER + PAD + linkY + LINK + PAD)
end
refit()
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(refit)

local onBuy = nil
local stopPulse = function() end

-- The one open/close path, so OpenWindow, the blur count and the key binding never get stuck.
local function setOpen(open)
	if open == panel.Visible then
		return
	end
	panel.Visible = open
	scrim.Enabled = open
	Style.blur(open)
	if open then
		player:SetAttribute("OpenWindow", "streaksaver") -- closes Settings / TROLL (one window at a time)
		Style.popIn(panel, fit.Scale) -- reduced motion: no bounce
		stopPulse = Style.pulse(cta) -- reduced motion: no pulse (read on every open)
		ContextActionService:BindActionAtPriority("StreakSaverClose", function(_, state)
			if state == Enum.UserInputState.Begin and not UserInputService:GetFocusedTextBox() then
				setOpen(false)
			end
			return Enum.ContextActionResult.Sink
		end, false, 3000, Enum.KeyCode.ButtonB, Enum.KeyCode.Backspace)
		if UserInputService.GamepadEnabled then
			GuiService.SelectedObject = cta
		end
	else
		if player:GetAttribute("OpenWindow") == "streaksaver" then
			player:SetAttribute("OpenWindow", nil)
		end
		stopPulse()
		stopPulse = function() end
		ContextActionService:UnbindAction("StreakSaverClose")
		if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(panel) then
			GuiService.SelectedObject = nil
		end
	end
end

close.Activated:Connect(function()
	setOpen(false)
end)
noThanks.Activated:Connect(function()
	setOpen(false)
end)
shade.Activated:Connect(function()
	setOpen(false)
end)
cta.Activated:Connect(function()
	local buy = onBuy
	setOpen(false)
	if buy then
		buy()
	end
end)
player:GetAttributeChangedSignal("OpenWindow"):Connect(function()
	if player:GetAttribute("OpenWindow") ~= "streaksaver" then
		setOpen(false)
	end
end)

-- lost: the streak to restore; price: Robux amount (number), or a text such as "FREE (STUDIO)";
-- buy: asks the server to prompt.
function Popup.show(lost, price, buy)
	onBuy = buy
	num.Text = tostring(lost)
	line.Text = ("Keep your %d-win streak alive"):format(lost)
	robux.Visible = type(price) == "number"
	ctaPrice.Text = tostring(price)
	setOpen(true)
end

function Popup.hide()
	setOpen(false)
end

return Popup
