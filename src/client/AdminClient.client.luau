-- Owner-only admin panel: a small ADMIN button (top left, beside LEAVE) that opens a window of test actions.
-- Drawn only when the server marks this player with the Admin attribute (AdminService); for everyone
-- else this script builds nothing. The server checks the UserId again on every button press.
-- The window stays open during a match, so the bot-match buttons can be pressed mid-round.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")

local player = Players.LocalPlayer

local function build()
	local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style"))
	local AdminNet = ReplicatedStorage:WaitForChild("PourNet"):WaitForChild("Admin")

	-- Sections of { op, label }. Labels stay <= 12 characters so 20 px text fits a half-width button.
	local SECTIONS = {
		{ "COINS", "premium", { { "coins", "+$1,000" }, { "coinsZero", "COINS TO 0" } } },
		{ "CHARGES (VS PLAYERS)", "info", { -- bot matches only get the free demo Steal
			{ "perfect", "+3 PERFECT" },
			{ "steal", "+3 STEAL" },
			{ "troll", "+3 TROLL" },
			{ "chargesZero", "ALL TO 0" },
		} },
		{ "DRINK + CHAIR SKINS", "pink", { { "unlockSkins", "UNLOCK ALL" }, { "resetSkins", "RESET SKINS" } } },
		{ "BOT MATCH", "go", { { "botMatch", "PLAY BOT" }, { "winBot", "WIN MATCH" }, { "loseBot", "LOSE MATCH" } } },
		{ "TROLL ME", "purple", { { "flash", "FLASH" }, { "goofy", "BIG HEAD" }, { "scare", "BOO!" } } },
		{ "RESET", "danger", {
			{ "tutorial", "TUTORIAL" },
			{ "codes", "CODES+GIFT" },
			{ "daily", "DAILY BONUS" },
			{ "resetData", "RESET DATA" },
		} },
	}
	local CONFIRM = { resetData = true } -- needs a second tap within 3 s
	local labelOf = {}
	for _, s in SECTIONS do
		for _, b in s[3] do
			labelOf[b[1]] = b[2]
		end
	end

	local gui = Instance.new("ScreenGui")
	gui.Name = "AdminHud"
	gui.DisplayOrder = 8 -- the panel: above the TROLL window (7); the toggle has its own gui below
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = player:WaitForChild("PlayerGui")

	-- Toggle: a gear-sized square directly under the settings gear (same column, so inside the safe
	-- area). Top-left covered the lobby cash bar and the tutorial pop-up on phones.
	local bar = Instance.new("ScreenGui")
	bar.Name = "AdminBar"
	bar.DisplayOrder = 4 -- under every window (shop 5, TROLL / wheel / streak 7, settings 9)
	bar.ResetOnSpawn = false
	bar.ScreenInsets = Enum.ScreenInsets.None -- placed from TopbarInset, like the gear
	bar.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	bar.Parent = gui.Parent
	local toggle = Style.slab(bar, "ADMIN", "danger", {
		AnchorPoint = Vector2.new(1, 0),
		Size = UDim2.fromOffset(44, 44), -- the gear's size on the 58 px top bar; never under 44 (phones)
		ZIndex = 3,
	})
	local function placeToggle()
		local inset = GuiService.TopbarInset
		if inset.Width >= 60 then -- same test and maths as SettingsClient's placeGear
			local gearSize = math.clamp(inset.Height - 14, 32, 44)
			local gearBottom = inset.Min.Y + (inset.Height - gearSize) / 2 + gearSize
			toggle.Position = UDim2.fromOffset(inset.Max.X - 8, gearBottom + 8)
		else -- gear fallback is (1, -12, 0, 64), 44 tall
			toggle.Position = UDim2.new(1, -12, 0, 64 + 44 + 8)
		end
	end
	placeToggle()
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(placeToggle)
	-- Hidden exactly when the lobby rail is: seated at a table, the shop open, or any OpenWindow (wheel,
	-- TROLL, settings, Streak Saver), so it never shows in match footage or over a modal. An open admin
	-- panel stays usable; its own X closes it.
	task.spawn(function()
		local rail = gui.Parent:WaitForChild("ShopHud"):WaitForChild("Lobby"):WaitForChild("Rail")
		local function sync()
			toggle.Visible = rail.Visible
		end
		rail:GetPropertyChangedSignal("Visible"):Connect(sync)
		sync()
	end)

	local panel, body, close = Style.window(gui, "ADMIN", "danger", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -16, 0.5, 0),
		Size = UDim2.new(0, 520, 0.82, 0),
		Visible = false,
		ZIndex = 5,
	})
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(520, 600)
	limit.Parent = panel
	local fit = Instance.new("UIScale")
	fit.Parent = panel
	-- Short screens draw the window smaller; the logical size grows to match so the layout still fits.
	-- Fixed logical width (520, less on narrow screens) so 20 px button labels fit; under 440 the
	-- button grids drop to one column.
	local grids = {}
	local function refit()
		local s = math.clamp(gui.AbsoluteSize.Y / 600, 0.7, 1) -- 0.7 floor keeps 20 px text >= 14 px drawn
		fit.Scale = s
		local w = math.min(520, math.floor((gui.AbsoluteSize.X - 32) / s))
		panel.Size = UDim2.new(0, w, 0.82 / s, 0)
		for _, g in grids do
			g.CellSize = w >= 440 and UDim2.new(0.5, -8, 0, 52) or UDim2.new(1, -4, 0, 52)
		end
	end

	-- Free cursor while open (works in first person too).
	local modal = Instance.new("TextButton")
	modal.Modal = true
	modal.BackgroundTransparency = 1
	modal.Text = ""
	modal.Size = UDim2.fromOffset(0, 0)
	modal.Parent = panel

	local Z = body.ZIndex + 1
	-- Text >= 20 px; the window never draws below 0.7 scale (refit), so text stays >= 14 px on phones.
	local function text(parent, props, size, color)
		local l = Style.label(parent, props, { stroke = 2 })
		l.TextScaled = false
		l.TextSize = size or 20
		l.TextColor3 = color or Style.WHITE
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.TextWrapped = true
		l.ZIndex = Z
		return l
	end

	local summary = text(body, { Size = UDim2.new(1, 0, 0, 26), Text = "...", TextTruncate = Enum.TextTruncate.AtEnd }, 20, Style.GOLD)
	summary.TextWrapped = false
	-- Two lines tall: the RESET DATA warning and server messages can wrap.
	local status = text(body, { Position = UDim2.fromOffset(0, 28), Size = UDim2.new(1, 0, 0, 50), Text = "Every button acts on you only." }, 20, Style.MID)

	local list = Instance.new("ScrollingFrame")
	list.Position = UDim2.fromOffset(0, 84)
	list.Size = UDim2.new(1, 0, 1, -84)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 6
	list.ScrollBarImageColor3 = Style.MID
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.ZIndex = Z
	list.Parent = body
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 4)
	pad.PaddingBottom = UDim.new(0, 12)
	pad.PaddingLeft = UDim.new(0, 2)
	pad.PaddingRight = UDim.new(0, 12)
	pad.Parent = list

	local confirmAt = {}
	local function send(op, b)
		if CONFIRM[op] and os.clock() - (confirmAt[op] or 0) > 3 then
			confirmAt[op] = os.clock()
			b.Text = "TAP AGAIN"
			task.delay(3, function()
				if confirmAt[op] and os.clock() - confirmAt[op] >= 3 then
					confirmAt[op] = nil
					b.Text = labelOf[op]
				end
			end)
			status.Text = "Tap again to wipe your profile (receipts are kept)."
			return
		end
		confirmAt[op] = nil
		b.Text = labelOf[op]
		status.Text = labelOf[op] .. "..."
		AdminNet:FireServer(op)
	end

	for i, s in SECTIONS do
		text(list, { LayoutOrder = i * 2 - 1, Size = UDim2.new(1, 0, 0, 30), Text = s[1] }, 22, Style.GOLD)
		local grid = Instance.new("Frame")
		grid.BackgroundTransparency = 1
		grid.LayoutOrder = i * 2
		grid.Size = UDim2.new(1, 0, 0, 0)
		grid.AutomaticSize = Enum.AutomaticSize.Y
		grid.ZIndex = Z
		grid.Parent = list
		local g = Instance.new("UIGridLayout")
		table.insert(grids, g)
		g.CellPadding = UDim2.fromOffset(10, 12)
		g.SortOrder = Enum.SortOrder.LayoutOrder
		g.Parent = grid
		for j, def in s[3] do
			local op = def[1]
			-- Each slab sits in its own cell frame: a slab adds a shadow sibling, which the grid would lay out too.
			local cell = Instance.new("Frame")
			cell.BackgroundTransparency = 1
			cell.LayoutOrder = j
			cell.ZIndex = Z
			cell.Parent = grid
			local b = Style.slab(cell, def[2], s[2], { Size = UDim2.fromScale(1, 1), ZIndex = Z + 1 })
			-- Fixed 20 px label (not scaled), so it never shrinks below 14 px on phones.
			local lbl = b:FindFirstChild("Label")
			if lbl then
				lbl.TextScaled = false
				lbl.TextSize = 20
			end
			b.Activated:Connect(function()
				send(op, b)
			end)
		end
	end

	refit()
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(refit)

	AdminNet.OnClientEvent:Connect(function(kind, op, msg, line)
		if kind ~= "result" then
			return
		end
		if op ~= "status" then
			status.Text = (labelOf[op] or tostring(op)) .. ": " .. tostring(msg)
		end
		summary.Text = tostring(line)
	end)

	local function setOpen(open)
		if open == panel.Visible then
			return
		end
		panel.Visible = open
		if open then
			Style.popIn(panel, fit.Scale)
			AdminNet:FireServer("status")
		end
	end
	toggle.Activated:Connect(function()
		setOpen(not panel.Visible)
	end)
	close.Activated:Connect(function()
		setOpen(false)
	end)
end

if player:GetAttribute("Admin") == true then
	build()
else
	local conn
	conn = player:GetAttributeChangedSignal("Admin"):Connect(function()
		if player:GetAttribute("Admin") == true then
			conn:Disconnect()
			build()
		end
	end)
end
