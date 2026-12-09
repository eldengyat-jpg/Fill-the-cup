-- Settings: a gear at the right end of the Roblox top bar opens a small window of ON/OFF toggles.
-- Values are LocalPlayer attributes (Music, Sfx, ReducedFlashes, ReducedMotion). The server seeds them
-- from the save once; a tap sets the attribute here at once, then the whole set goes to the server to save.
-- Readers: Sfx (sound groups), Style.reduced() and Style.reducedFlashes(). Lobby only, like the shop.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local Catalog = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Catalog"))
local Style = require(ReplicatedStorage.Shared:WaitForChild("Style"))
local ShopNet = ReplicatedStorage:WaitForChild("PourNet"):WaitForChild("Shop")
require(script.Parent:WaitForChild("Sfx")) -- applies the Music / Sfx toggles to its sound groups

-- Defaults match src/server/Settings.luau; used until the server seeds the attributes.
local ROWS = {
	{ key = "Music", name = "MUSIC", default = true },
	{ key = "Sfx", name = "SOUND EFFECTS", default = true },
	{ key = "ReducedFlashes", name = "REDUCED FLASHES", default = false },
	{ key = "ReducedMotion", name = "REDUCED MOTION", default = false },
}
local function get(row)
	local v = player:GetAttribute(row.key)
	if type(v) ~= "boolean" then
		return row.default
	end
	return v
end

local pg = player:WaitForChild("PlayerGui")

-- Gear: its own edge-to-edge gui so it can sit inside the top bar strip (GuiService.TopbarInset),
-- clear of the left rail, the phone cash readout and the player list under the top bar.
local bar = Instance.new("ScreenGui")
bar.Name = "SettingsGear"
bar.DisplayOrder = 10 -- over this window and its shade, so the gear still toggles it
bar.ResetOnSpawn = false
bar.ScreenInsets = Enum.ScreenInsets.None
bar.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
bar.Parent = pg
local gear = Style.slab(bar, "", "neutral", { AnchorPoint = Vector2.new(1, 0), Size = UDim2.fromOffset(44, 44) })
local icon = Instance.new("ImageLabel")
icon.BackgroundTransparency = 1
icon.Active = false
icon.Image = Catalog.ICONS.settings
icon.ScaleType = Enum.ScaleType.Fit
icon.AnchorPoint = Vector2.new(0.5, 0.5)
icon.Position = UDim2.fromScale(0.5, 0.5)
icon.Size = UDim2.fromScale(0.8, 0.8)
icon.ZIndex = gear.ZIndex
icon.Parent = gear
local function placeGear()
	local inset = GuiService.TopbarInset
	if inset.Width >= 60 then
		local size = math.clamp(inset.Height - 14, 32, 44)
		gear.Size = UDim2.fromOffset(size, size)
		gear.Position = UDim2.fromOffset(inset.Max.X - 8, inset.Min.Y + (inset.Height - size) / 2)
	else -- no free top bar space (reads zero at startup, or the top bar is hidden): just under it
		gear.Size = UDim2.fromOffset(44, 44)
		gear.Position = UDim2.new(1, -12, 0, 64)
	end
end
placeGear()
GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(placeGear)

-- Window: same solid look as the shop, over a dim, blurred world.
local gui = Instance.new("ScreenGui")
gui.Name = "SettingsHud"
gui.DisplayOrder = 9 -- above the shop (5) and TROLL (7) windows, under the gear
gui.ResetOnSpawn = false
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = pg
local scrim = Instance.new("ScreenGui")
scrim.Name = "SettingsScrim"
scrim.DisplayOrder = gui.DisplayOrder - 1
scrim.ResetOnSpawn = false
scrim.ScreenInsets = Enum.ScreenInsets.None
scrim.Enabled = false
scrim.Parent = pg
-- The shade takes every tap (a plain Frame let taps reach the lobby rail behind it); a tap on it closes.
local shade = Instance.new("TextButton")
shade.AutoButtonColor = false
shade.Text = ""
shade.Selectable = false
shade.BackgroundColor3 = Color3.new(0, 0, 0)
shade.BackgroundTransparency = 0.45
shade.BorderSizePixel = 0
shade.Size = UDim2.fromScale(1, 1)
shade.Parent = scrim

local ROW, GAP = 66, 12 -- 60 px toggles stay >= 44 px on screen at the phone fit (~0.8)
local W, H = 480, 86 + #ROWS * ROW + (#ROWS - 1) * GAP + 18
local panel, body, close = Style.window(gui, "SETTINGS", "neutral", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(W, H),
	Visible = false,
	ZIndex = 5,
})
-- Fit small screens; 0.6 is the floor, where 20 px text still draws at 12 px.
local fit = Instance.new("UIScale")
fit.Parent = panel
local function fitScale()
	local s = gui.AbsoluteSize
	return math.clamp(math.min((s.Y - 16) / H, (s.X - 16) / W), 0.6, 1)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
	fit.Scale = fitScale()
end)
-- Free cursor while open, even in first person.
local modal = Instance.new("TextButton")
modal.Modal = true
modal.BackgroundTransparency = 1
modal.Text = ""
modal.Size = UDim2.fromOffset(0, 0)
modal.Parent = panel

-- Save: send the whole set, debounced, so quick taps and the shop's shared rate limit don't lose a change.
-- shortcut: a send that lands within 0.25 s of another shop op is dropped; the next tap resends all.
local saveToken = 0
local function queueSave()
	saveToken += 1
	local my = saveToken
	task.delay(0.4, function()
		if my ~= saveToken then
			return
		end
		local s = {}
		for _, row in ROWS do
			s[row.key] = get(row)
		end
		ShopNet:FireServer("settings", s)
	end)
end

-- Rows: name on the left, an ON (green) / OFF (grey) slab on the right. Word and colour both change.
for i, row in ROWS do
	local f = Instance.new("Frame")
	f.BackgroundColor3 = Style.INK
	f.BackgroundTransparency = 0.6
	f.BorderSizePixel = 0
	f.Position = UDim2.fromOffset(0, (i - 1) * (ROW + GAP))
	f.Size = UDim2.new(1, 0, 0, ROW)
	f.ZIndex = body.ZIndex
	Style.corner(f, 12)
	f.Parent = body
	local name = Style.label(f, {
		Position = UDim2.fromOffset(16, 0),
		Size = UDim2.new(1, -152, 1, 0),
		Text = row.name,
		TextScaled = true, -- shrinks instead of cutting "REDUCED FLASHES" to "REDUCED" on phones
		TextWrapped = false,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = f.ZIndex + 1,
	}, { stroke = 2.5 })
	local cap = Instance.new("UITextSizeConstraint")
	cap.MaxTextSize = 24
	cap.Parent = name
	local btn = Style.slab(f, "", "go", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -8, 0.5, -2),
		Size = UDim2.fromOffset(120, 60),
		ZIndex = f.ZIndex + 2,
	})
	row.btn = btn
	local function render()
		local on = get(row)
		btn.Text = on and "ON" or "OFF"
		Style.setRole(btn, on and "go" or "done")
	end
	render()
	player:GetAttributeChangedSignal(row.key):Connect(render)
	btn.Activated:Connect(function()
		player:SetAttribute(row.key, not get(row))
		queueSave()
	end)
end

local function setOpen(open)
	if open == panel.Visible then
		return
	end
	panel.Visible = open
	scrim.Enabled = open
	Style.blur(open)
	if not open and player:GetAttribute("OpenWindow") == "settings" then
		player:SetAttribute("OpenWindow", nil) -- the lobby rail and cash show again
	end
	if open then
		player:SetAttribute("OpenWindow", "settings") -- closes the TROLL window (one window at a time)
		ContextActionService:BindActionAtPriority("SettingsNoZoom", function()
			return Enum.ContextActionResult.Sink
		end, false, 3001, Enum.UserInputType.MouseWheel)
		-- Gamepad B / Backspace close it. Above ShopClose (3000) so only this window closes when both are open.
		ContextActionService:BindActionAtPriority("SettingsClose", function(_, state)
			if state == Enum.UserInputState.Begin and not UserInputService:GetFocusedTextBox() then
				setOpen(false)
			end
			return Enum.ContextActionResult.Sink
		end, false, 3001, Enum.KeyCode.ButtonB, Enum.KeyCode.Backspace)
		if UserInputService.GamepadEnabled then
			GuiService.SelectedObject = ROWS[1].btn
		end
		Style.popIn(panel, fitScale())
	else
		if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(panel) then
			GuiService.SelectedObject = nil
		end
		ContextActionService:UnbindAction("SettingsNoZoom")
		ContextActionService:UnbindAction("SettingsClose")
	end
end

gear.Activated:Connect(function()
	setOpen(not panel.Visible)
end)
close.Activated:Connect(function()
	setOpen(false)
end)
shade.Activated:Connect(function()
	setOpen(false)
end)
player:GetAttributeChangedSignal("OpenWindow"):Connect(function()
	if player:GetAttribute("OpenWindow") ~= "settings" then
		setOpen(false)
	end
end)

-- Lobby only: hide the gear and close the window while seated at a table.
task.spawn(function()
	local matchHud = pg:WaitForChild("PourHud"):WaitForChild("Match")
	local function sync()
		gear.Visible = not matchHud.Visible
		if matchHud.Visible then
			setOpen(false)
		end
	end
	matchHud:GetPropertyChangedSignal("Visible"):Connect(sync)
	sync()
end)
