-- Top 10 boards for total wins and best win streak (human matches only), from Meta's OrderedDataStores.
-- The board sits on PourWorld.LeaderboardSpot if the map has one, otherwise beside the how-to board.
local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")

local Meta = require(ServerScriptService.Server.Meta)
local Catalog = require(game:GetService("ReplicatedStorage").Shared.Catalog)

local REFRESH = 90 -- seconds; GetSortedAsync has its own per-server budget
local ROWS = 10

local INK = Color3.fromHex("1B1B2F")
local CREAM = Color3.fromHex("FFF6DC")
local WOOD = Color3.fromHex("A0582A")
local FONT = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.ExtraBold)
local CARTOON = Font.fromEnum(Enum.Font.LuckiestGuy)
-- Art direction: assets/ui/sheets/sheet5a_leaderboard_mockup.webp (wood frame, orange banner,
-- purple board, gold / silver / bronze top three, white score pills).
local MEDALS = {
	{ Color3.fromHex("FFE680"), Color3.fromHex("FFB300"), Color3.fromHex("FFD23A") },
	{ Color3.fromHex("F1F3FA"), Color3.fromHex("A7AEC8"), Color3.fromHex("D9DDEA") },
	{ Color3.fromHex("FFC48A"), Color3.fromHex("E0782E"), Color3.fromHex("F29A52") },
}

local world = workspace:WaitForChild("PourWorld")
local spot = world:FindFirstChild("LeaderboardSpot")
local pos = Vector3.new(30, 9, -71)
local cf = spot and spot.CFrame or CFrame.lookAt(pos, Vector3.new(0, pos.Y, 40))

local board = Instance.new("Part")
board.Name = "TopBoard"
board.Anchored = true
board.Size = Vector3.new(18, 13, 0.6)
board.CFrame = cf
board.Color = WOOD
board.Material = Enum.Material.Wood
board.CanTouch, board.CanQuery = false, false
board.Parent = world

local gui = Instance.new("SurfaceGui")
gui.Face = Enum.NormalId.Front
gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
gui.PixelsPerStud = 40 -- 720 x 520 px
gui.LightInfluence = 0
gui.Parent = board

local function frame(parent, props, radius, strokeTh, strokeColor)
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	for k, v in props do
		(f :: any)[k] = v
	end
	if radius then
		local c = Instance.new("UICorner")
		c.CornerRadius = radius
		c.Parent = f
	end
	if strokeTh then
		local s = Instance.new("UIStroke")
		s.Thickness = strokeTh
		s.Color = strokeColor or INK
		s.Parent = f
	end
	f.Parent = parent
	return f
end
local function gradient(parent, top, bottom)
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(top, bottom)
	g.Parent = parent
	return g
end
local PILL = UDim.new(0.5, 0)

local function label(parent, props, stroke)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.FontFace = FONT
	l.TextColor3 = Color3.new(1, 1, 1)
	l.TextScaled = true
	for k, v in props do
		(l :: any)[k] = v
	end
	if stroke ~= 0 then
		local s = Instance.new("UIStroke")
		s.Thickness = stroke or 3
		s.Color = INK
		s.Parent = l
	end
	l.Parent = parent
	return l
end
local function icon(parent, id, props)
	local i = Instance.new("ImageLabel")
	i.BackgroundTransparency = 1
	i.Image = id
	i.ScaleType = Enum.ScaleType.Fit
	for k, v in props do
		(i :: any)[k] = v
	end
	i.Parent = parent
	return i
end

-- Wood frame and the purple board inside it.
local bg = frame(gui, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1) })
gradient(bg, Color3.fromHex("C87A3C"), Color3.fromHex("8A4A1E"))
local panel = frame(bg, {
	Position = UDim2.fromOffset(20, 76), -- starts below the banner (4..68) so the column headers never sit under it
	Size = UDim2.new(1, -40, 1, -92),
	BackgroundColor3 = Color3.new(1, 1, 1),
}, UDim.new(0, 18), 5, Color3.fromHex("3A1A08"))
gradient(panel, Color3.fromHex("5E2BA8"), Color3.fromHex("38156E"))
frame(panel, { -- divider
	Position = UDim2.new(0.5, -2, 0, 14),
	Size = UDim2.new(0, 4, 1, -28),
	BackgroundColor3 = Color3.fromHex("2A0E52"),
}, UDim.new(0, 2))

-- Orange splash banner across the top edge, flanked by juice glasses.
local banner = frame(bg, {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 4),
	Size = UDim2.fromOffset(420, 64),
	BackgroundColor3 = Color3.new(1, 1, 1),
}, PILL, 5, Color3.fromHex("5A2600"))
gradient(banner, Color3.fromHex("FFB43A"), Color3.fromHex("FF7400"))
frame(banner, { -- gloss
	Position = UDim2.new(0, 22, 0, 7),
	Size = UDim2.new(1, -44, 0.32, 0),
	BackgroundColor3 = Color3.new(1, 1, 1),
	BackgroundTransparency = 0.72,
}, PILL)
label(banner, {
	Text = "TOP PLAYERS",
	FontFace = CARTOON,
	TextColor3 = CREAM,
	Position = UDim2.new(0, 26, 0, 10),
	Size = UDim2.new(1, -52, 1, -16),
}, 4.5)
local juice = Catalog.byId.tangerine and Catalog.byId.tangerine.icon or ""
icon(bg, juice, { Position = UDim2.fromOffset(84, 2), Size = UDim2.fromOffset(72, 72), Rotation = -12 })
icon(bg, juice, { Position = UDim2.new(1, -156, 0, 2), Size = UDim2.fromOffset(72, 72), Rotation = 12 })

local HEADERS = {
	{ "MOST WINS", Catalog.ICONS.trophy },
	{ "BEST STREAK", "rbxassetid://127398284872844" }, -- StreakTags 5-streak flame
}
local COL_W, ROW_TOP, TOP_H, ROW_H, GAP = 316, 66, 36, 28, 4 -- 10 rows end at y 410, inside the 424 px panel
local columns = {}
for i, h in HEADERS do
	local col = Instance.new("Frame")
	col.BackgroundTransparency = 1
	col.Position = UDim2.fromOffset(i == 1 and 14 or 350, 10)
	col.Size = UDim2.fromOffset(COL_W, 420)
	col.Parent = panel
	local head = frame(col, { Size = UDim2.fromOffset(COL_W, 48), BackgroundColor3 = Color3.new(1, 1, 1) }, UDim.new(0, 14), 3)
	gradient(head, Color3.fromHex("A05CF0"), Color3.fromHex("7330C8"))
	icon(head, h[2], { Position = UDim2.fromOffset(10, -4), Size = UDim2.fromOffset(52, 52) })
	label(head, {
		Text = h[1],
		FontFace = CARTOON,
		TextColor3 = CREAM,
		Position = UDim2.fromOffset(70, 7),
		Size = UDim2.new(1, -84, 1, -12),
	}, 3)
	local rows = {}
	local y = ROW_TOP
	for r = 1, ROWS do
		local top = r <= 3
		local hgt = top and TOP_H or ROW_H
		local row = frame(col, {
			Position = UDim2.fromOffset(top and 4 or 0, y),
			Size = UDim2.fromOffset(COL_W - (top and 4 or 0), hgt),
			BackgroundColor3 = top and Color3.new(1, 1, 1) or Color3.fromHex("26104A"),
		}, PILL, top and 3 or 0)
		if top then
			gradient(row, MEDALS[r][1], MEDALS[r][2])
			-- Medal: a round badge with the rank, overlapping the plate's left end.
			local medal = frame(row, {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0, 14, 0.5, 0),
				Size = UDim2.fromOffset(hgt + 8, hgt + 8),
				BackgroundColor3 = MEDALS[r][3],
			}, PILL, 3)
			gradient(medal, MEDALS[r][1], MEDALS[r][2])
			label(medal, { Text = tostring(r), FontFace = CARTOON, Position = UDim2.fromScale(0.2, 0.18), Size = UDim2.fromScale(0.6, 0.66) }, 2.5)
		else
			label(row, { Text = tostring(r), FontFace = CARTOON, Position = UDim2.fromOffset(8, 4), Size = UDim2.fromOffset(30, hgt - 7) }, 2)
		end
		local name = label(row, {
			Text = "",
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			TextColor3 = top and Color3.fromHex("3A1A00") or Color3.new(1, 1, 1),
			Position = UDim2.fromOffset(top and 42 or 46, top and 5 or 4),
			Size = UDim2.new(1, -(top and 42 or 46) - 112, 1, top and -10 or -8),
		}, top and 0 or 2)
		local pill = frame(row, {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -5, 0.5, 0),
			Size = UDim2.new(0, 96, 1, -6),
			BackgroundColor3 = Color3.new(1, 1, 1),
			Visible = false,
		}, PILL, 2)
		local score = label(pill, {
			Text = "",
			TextColor3 = INK,
			Position = UDim2.new(0, 6, 0, 2),
			Size = UDim2.new(1, -12, 1, -4),
		}, 0)
		rows[r] = { name = name, pill = pill, score = score }
		y += hgt + GAP
	end
	columns[i] = rows
end

local names: { [number]: string } = {}
local failedAt: { [number]: number } = {}
local function nameOf(userId)
	if not userId then
		return "Player"
	end
	if not names[userId] then
		if failedAt[userId] and os.clock() - failedAt[userId] < 300 then
			return "Player" -- failed recently (deleted account?): retry in 5 min, not every refresh
		end
		local ok, n = pcall(Players.GetNameFromUserIdAsync, Players, userId)
		if not ok then
			failedAt[userId] = os.clock()
			return "Player"
		end
		names[userId] = n
	end
	return names[userId]
end

local function fill(rows, store)
	local ok, page = pcall(function()
		return store:GetSortedAsync(false, ROWS):GetCurrentPage()
	end)
	if not ok then
		return
	end
	for r = 1, ROWS do
		local e = page[r]
		local row = rows[r]
		row.name.Text = e and nameOf(tonumber(e.key)) or (r == 1 and "Be the first!" or "")
		row.pill.Visible = e ~= nil
		-- 2418 -> "2,418"
		row.score.Text = e and tostring(e.value):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "") or ""
	end
end

if not Meta.stores.wins then
	columns[1][1].name.Text = "Unavailable"
	return
end
while true do
	fill(columns[1], Meta.stores.wins)
	fill(columns[2], Meta.stores.streak)
	task.wait(REFRESH)
end
