-- Streak Saver offer (owner 2026-12-08): a centred "SAVE YOUR STREAK!" window after a loss that ended a
-- streak. Colour plan: a cool navy-to-purple body so the warm gold-to-orange CTA is the brightest thing on
-- screen; the animated flame is warm too; "No thanks" is quiet grey. No timer: the server offer has no
-- deadline. No thanks (no X), the shade, B / Backspace and buying all close it. Closing keeps the offer: the
-- Results panel's SAVE STREAK button stays until the offer ends. TableClient decides when to show it.
-- Vertical rhythm: header | 16 | flame | 8 | subtext | 14 | CTA | 10 | No thanks | 16.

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
local BADGE, SUB, CTA_MIN, LINK = 104, 20, 56, 20 -- block heights (logical px)
local FLAME = "rbxassetid://140383622499151" -- icons2/flame_1.png (StreakTags orange tier)
local MUTED = hex("B4B4CC")
local QUIET = hex("A3A3BC") -- quieter than the CTA, still easy to find: it is the only way out besides the shade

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

-- Same window as SETTINGS / TROLL (corner, outline, studded purple header) minus the X: "No thanks" is the
-- way out. Navy-to-purple body with a faint warm hint under the flame.
local panel, body, close = Style.window(gui, "SAVE YOUR STREAK!", "purple", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(W, 330),
	Visible = false,
	ZIndex = 5,
})
close:Destroy()
panel.BodyWash.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, hex("3A2361")),
	ColorSequenceKeypoint.new(0.3, hex("4A2A5E")), -- warm hint under the flame
	ColorSequenceKeypoint.new(1, hex("151A3A")),
})
local title = panel.Header.Title
title.AnchorPoint = Vector2.new(0.5, 0.5)
title.Position = UDim2.fromScale(0.5, 0.5)
title.Size = UDim2.new(1, -48, 0, 40)
title.TextXAlignment = Enum.TextXAlignment.Center
local titleMax = Instance.new("UITextSizeConstraint")
titleMax.MaxTextSize = 30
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

-- Hero: one animated flame with the streak number sitting on it (white, thick ink outline).
local badge = Instance.new("Frame")
badge.BackgroundTransparency = 1
badge.Size = UDim2.new(1, 0, 0, BADGE)
badge.ZIndex = Z
badge.Parent = body
local flame = nil
-- Rebuilt on every open so the Reduced motion setting is read fresh (Style.flameLife reads it once).
local function makeFlame()
	if flame then
		flame:Destroy()
	end
	flame = Instance.new("ImageLabel")
	flame.BackgroundTransparency = 1
	flame.Image = FLAME
	flame.ScaleType = Enum.ScaleType.Fit
	flame.AnchorPoint = Vector2.new(0.5, 0.5)
	flame.Position = UDim2.fromScale(0.5, 0.5)
	flame.Size = UDim2.fromOffset(BADGE, BADGE)
	flame.ZIndex = Z
	flame.Parent = badge
	Style.flameLife(flame, 5, true)
end
makeFlame()
local num = Style.label(badge, {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0, math.floor(BADGE * 0.68)), -- the flame's yellow core
	Size = UDim2.fromOffset(0, 50),
	AutomaticSize = Enum.AutomaticSize.X,
	TextScaled = false,
	TextSize = 52,
	ZIndex = Z + 3,
}, { font = Enum.Font.LuckiestGuy, stroke = 4.5 })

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
local CTA_Y = BADGE + 8 + SUB + 14
local cta = Style.slab(body, "SAVE", "pour", {
	Position = UDim2.fromOffset(0, CTA_Y),
	Size = UDim2.new(1, 0, 0, CTA_MIN),
	ZIndex = Z + 1,
})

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
	fit.Scale = s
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
		makeFlame()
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
	cta.Text = "SAVE · " .. (type(price) == "number" and ("R$" .. price) or price)
	setOpen(true)
end

function Popup.hide()
	setOpen(false)
end

return Popup
