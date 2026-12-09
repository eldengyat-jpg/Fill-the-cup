-- Win-streak tag over every player's head (owner 2026-12-07): a dark pill with a cartoon flame and the
-- streak number. The flame flickers, grows with the streak and changes colour by tier. Shown from a
-- 2-win streak. Reads leaderstats.Streak (server-owned), so nothing here can be faked by a client.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style"))
local Sfx = require(script.Parent:WaitForChild("Sfx"))

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local MIN_SHOWN = 2

-- { from streak, rim colour, number colour, flame art } — orange, red, blue, purple, then rainbow gold.
-- Flame art: assets/ui/icons2/flame_1..5.png (from sheets/sheet4_flames.webp).
local TIERS = {
	{ 2, Color3.fromHex("FF8A1E"), Color3.fromHex("FFD23A"), "rbxassetid://140383622499151" },
	{ 5, Color3.fromHex("FF3B2E"), Color3.fromHex("FF9A3C"), "rbxassetid://127398284872844" },
	{ 10, Color3.fromHex("2F8BFF"), Color3.fromHex("9AD8FF"), "rbxassetid://91120086879684" },
	{ 15, Color3.fromHex("A24BFF"), Color3.fromHex("F08BFF"), "rbxassetid://131496125475919" },
	{ 25, Color3.fromHex("FFC83D"), Color3.fromHex("FFFFFF"), "rbxassetid://76531482326842" },
}
local function tierOf(n)
	local t = TIERS[1]
	for _, row in TIERS do
		if n >= row[1] then
			t = row
		end
	end
	return t
end

local holder = Instance.new("ScreenGui")
holder.Name = "StreakTags"
holder.ResetOnSpawn = false
holder.Parent = player:WaitForChild("PlayerGui")


local tags = {} -- [Player] = { gui, ... }

local function build(p, head)
	local bb = Instance.new("BillboardGui")
	bb.Name = "Streak_" .. p.UserId
	bb.Adornee = head
	bb.Size = UDim2.fromOffset(120, 56)
	bb.StudsOffsetWorldSpace = Vector3.new(0, 2.7, 0)
	bb.MaxDistance = 90
	bb.LightInfluence = 0
	bb.Enabled = false
	bb.Parent = holder
	local pill = Instance.new("Frame")
	pill.AnchorPoint = Vector2.new(0.5, 0.5)
	pill.Position = UDim2.fromScale(0.5, 0.58)
	pill.Size = UDim2.fromOffset(0, 40)
	pill.AutomaticSize = Enum.AutomaticSize.X
	pill.BackgroundColor3 = Style.DUSK
	pill.BackgroundTransparency = 0.15
	pill.BorderSizePixel = 0
	Style.corner(pill, 20)
	local rim = Style.stroke(pill, 3)
	pill.Parent = bb
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 40)
	pad.PaddingRight = UDim.new(0, 14)
	pad.Parent = pill
	local num = Style.label(pill, {
		Size = UDim2.fromOffset(0, 40),
		AutomaticSize = Enum.AutomaticSize.X,
		TextScaled = false,
		TextWrapped = false, -- wrapped text with AutomaticSize clips "12" to "1"
		TextSize = 28,
		ZIndex = 5,
	}, { stroke = 3 })
	-- Flame sits on the pill's left edge and pokes above it (child of the pill so the whole tag stays centred).
	local flame = Instance.new("Frame")
	flame.BackgroundTransparency = 1
	flame.AnchorPoint = Vector2.new(0.5, 1)
	flame.Position = UDim2.new(0, -20, 1, 4) -- x is inside the 40 px left padding
	flame.Size = UDim2.fromOffset(48, 48)
	flame.ZIndex = 3
	flame.Parent = pill
	local art = Instance.new("ImageLabel")
	art.BackgroundTransparency = 1
	art.Size = UDim2.fromScale(1, 1)
	art.ZIndex = 3
	art.Parent = flame
	local fs = Instance.new("UIScale")
	fs.Parent = flame
	Style.flameLife(flame, 3) -- embers drift up off the flame (the loop below does the flicker)
	local ps = Instance.new("UIScale")
	ps.Parent = bb:FindFirstChildOfClass("Frame")
	return {
		bb = bb,
		num = num,
		rim = rim,
		flame = flame,
		art = art,
		fs = fs,
		ps = ps,
		shown = -1,
		seed = math.random() * 10,
	}
end

local function paint(tag, n)
	local t = tierOf(n)
	tag.art.Image = t[4]
	tag.rim.Color = t[2]:Lerp(Style.INK, 0.35)
	tag.num.TextColor3 = t[3]
	tag.num.Text = tostring(n)
	tag.rainbow = n >= TIERS[#TIERS][1]
	tag.grow = 1 + math.min(n, 25) * 0.025 -- flame grows with the streak
	if tag.shown >= 0 and n > tag.shown and not Style.reduced() then
		tag.ps.Scale = 1.35
		TweenService:Create(tag.ps, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
	tag.shown = n
end

local function track(p)
	local function attach(char)
		local old = tags[p]
		if old then
			if old.conn then
				old.conn:Disconnect()
			end
			old.bb:Destroy()
			tags[p] = nil
		end
		local head = char:WaitForChild("Head", 10)
		if not head or not p.Parent or p.Character ~= char or tags[p] then
			return -- respawned or a second attach won while this one waited
		end
		local tag = build(p, head)
		tags[p] = tag
		-- leaderstats appear once the save loads, which can take a while after a server hop.
		local ls = p:WaitForChild("leaderstats", 600)
		local streak = ls and ls:WaitForChild("Streak", 30)
		if not streak or tags[p] ~= tag then
			return
		end
		local function update()
			tag.n = streak.Value
			if p == player and streak.Value >= MIN_SHOWN and tag.shown >= 0 and streak.Value > tag.shown then
				Sfx.play("StreakUp") -- only your own tag, only when it grows (not on spawn or join)
			end
			if streak.Value >= MIN_SHOWN then
				paint(tag, streak.Value)
			else
				tag.shown = streak.Value
			end
		end
		tag.conn = streak.Changed:Connect(update)
		update()
	end
	if p.Character then
		task.spawn(attach, p.Character)
	end
	p.CharacterAdded:Connect(attach)
end

for _, p in Players:GetPlayers() do
	track(p)
end
Players.PlayerAdded:Connect(track)
Players.PlayerRemoving:Connect(function(p)
	local tag = tags[p]
	if tag then
		if tag.conn then
			tag.conn:Disconnect()
		end
		tag.bb:Destroy()
		tags[p] = nil
	end
end)

-- Flicker, sway, rainbow; hide your own tag when the camera is in your head (first-person pour view).
-- Runs at ~20 Hz and skips tags past the billboard's draw distance: GUI writes every frame were the main per-player cost.
local acc = 0
RunService.RenderStepped:Connect(function(dt)
	acc += dt
	if acc < 0.05 then
		return
	end
	acc = 0
	local t = os.clock()
	local calm = Style.reduced()
	local camPos = camera.CFrame.Position
	for p, tag in tags do
		local on = (tag.n or 0) >= MIN_SHOWN
		local head = tag.bb.Adornee
		if on then
			local d = head and (camPos - head.Position).Magnitude or math.huge
			on = d <= tag.bb.MaxDistance and (p ~= player or d > 3)
		end
		if tag.bb.Enabled ~= on then
			tag.bb.Enabled = on
		end
		if on then
			local k = t * 9 + tag.seed
			local flick = calm and 0 or (math.sin(k) * 0.05 + math.sin(k * 2.3) * 0.03)
			tag.fs.Scale = (tag.grow or 1) * (1 + flick)
			tag.flame.Rotation = calm and 0 or math.sin(k * 0.6) * 6
			if tag.rainbow then
				local c = Color3.fromHSV((t * 0.25) % 1, 0.75, 1)
				tag.rim.Color = c
			end
		end
	end
end)
