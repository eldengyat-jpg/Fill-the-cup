-- Streak Saver offer (owner 2026-12-08): a centred "SAVE YOUR STREAK!" window after a loss that ended a
-- streak. Colour plan: a cool dark purple body so the warm gold-to-orange CTA is the brightest thing on
-- screen; the flame and number are warm too; "No thanks" is quiet grey. No timer: the server offer has no
-- deadline. X, No thanks, the shade, B / Backspace and buying all close it. Closing keeps the offer: the
-- Results panel's SAVE STREAK button stays until the offer ends. TableClient decides when to show it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ContextActionService = game:GetService("ContextActionService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style"))

local player = Players.LocalPlayer
local Popup = {}

local W, H = 440, 360 -- logical window size; refit() scales it down on short screens
local FLAME = "rbxassetid://140383622499151" -- icons2/flame_1.png (StreakTags orange tier)
local QUIET = Color3.fromHex("9A9AB0")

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

local panel, body, close = Style.window(gui, "SAVE YOUR STREAK!", "purple", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(W, H),
	Visible = false,
	ZIndex = 5,
})
panel.Header.Title.Size = UDim2.new(1, -100, 1, -20) -- the long title gets the header's width, short of the X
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

-- Flame + big streak number, centred as one group.
local row = Instance.new("Frame")
row.BackgroundTransparency = 1
row.Size = UDim2.new(1, 0, 0, 92)
row.ZIndex = Z
row.Parent = body
local rowList = Instance.new("UIListLayout")
rowList.FillDirection = Enum.FillDirection.Horizontal
rowList.HorizontalAlignment = Enum.HorizontalAlignment.Center
rowList.VerticalAlignment = Enum.VerticalAlignment.Center
rowList.Padding = UDim.new(0, 6)
rowList.Parent = row
local flame = Instance.new("ImageLabel")
flame.BackgroundTransparency = 1
flame.Image = FLAME
flame.ScaleType = Enum.ScaleType.Fit
flame.Size = UDim2.fromOffset(88, 88)
flame.ZIndex = Z
flame.LayoutOrder = 1
flame.Parent = row
local num = Style.label(row, {
	Size = UDim2.fromOffset(0, 88),
	AutomaticSize = Enum.AutomaticSize.X,
	TextScaled = false,
	TextSize = 84,
	LayoutOrder = 2,
	ZIndex = Z,
}, { font = Enum.Font.LuckiestGuy, stroke = 4 })
local numGrad = Instance.new("UIGradient")
numGrad.Rotation = 90
numGrad.Color = ColorSequence.new(Color3.fromHex("FFE94A"), Color3.fromHex("FF8A00"))
numGrad.Parent = num

local line = Style.label(body, {
	Position = UDim2.new(0, 0, 0, 96),
	Size = UDim2.new(1, 0, 0, 26),
	TextColor3 = Style.MID,
	ZIndex = Z,
}, { stroke = 2 })

-- The CTA: the existing "pour" slab (gold top, orange bottom, dark outline). 64 px stays >= 44 on screen at
-- the 0.7 floor.
local cta = Style.slab(body, "SAVE", "pour", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 132),
	Size = UDim2.new(0.86, 0, 0, 64),
	ZIndex = Z + 1,
})

-- Quiet text button. Its hit box grows on small screens (refit) so it stays >= 44 px tall on screen.
local noThanks = Instance.new("TextButton")
noThanks.AutoButtonColor = false
noThanks.BackgroundTransparency = 1
noThanks.AnchorPoint = Vector2.new(0.5, 1)
noThanks.Position = UDim2.new(0.5, 0, 1, 10) -- may run into the window's bottom padding
noThanks.Size = UDim2.new(0.6, 0, 0, 44)
noThanks.Font = Enum.Font.BuilderSansExtraBold
noThanks.Text = "No thanks"
noThanks.TextSize = 22
noThanks.TextColor3 = QUIET
noThanks.ZIndex = Z
noThanks.Parent = body

-- Short screens (phones, 667x375 inside the safe insets) draw the window smaller.
local function refit()
	local size = gui.AbsoluteSize
	local s = math.clamp(math.min((size.Y - 16) / H, (size.X - 16) / W), 0.7, 1) -- 0.7 keeps 20 px text >= 14 px
	fit.Scale = s
	noThanks.Size = UDim2.new(0.6, 0, 0, math.max(44, math.ceil(44 / s)))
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

-- lost: the streak to restore; price: "R$29" (or the Studio-free text); buy: asks the server to prompt.
function Popup.show(lost, price, buy)
	onBuy = buy
	num.Text = tostring(lost)
	line.Text = ("Keep your %d-win streak alive"):format(lost)
	cta.Text = "SAVE · " .. price
	setOpen(true)
end

function Popup.hide()
	setOpen(false)
end

return Popup
