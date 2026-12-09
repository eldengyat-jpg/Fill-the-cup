-- Builds the island and the eight tables. Run once in Edit mode:
--   require(game.ServerScriptService.Server.WorldBuilder)()
-- TableService also calls it at runtime if workspace.PourWorld is missing.

local C = {
	sky = Color3.fromHex("79CFFF"),
	grass = Color3.fromRGB(74, 202, 70),
	cream = Color3.fromHex("FFF3D6"),
	ink = Color3.fromHex("160F2B"),
	dusk = Color3.fromHex("2D2852"),
	gold = Color3.fromHex("FFD23A"),
	oak = Color3.fromHex("D9A25B"),
	oakDark = Color3.fromHex("8A5A2B"),
	stone = Color3.fromHex("EFE2C4"),
	stoneEdge = Color3.fromHex("D9C49A"),
	stoneDark = Color3.fromHex("B9B2A6"),
	grape = Color3.fromHex("8A2BE2"),
	pink = Color3.fromHex("F7A8CF"),
	white = Color3.fromHex("F4F1EA"),
	orange = Color3.fromHex("FF8A2B"),
	berry = Color3.fromHex("9B4DCA"),
	water = Color3.fromHex("2FA8FF"),
	-- Ground tones (polish plan 2026-12-08): about 20 % less saturated than the old neon grass, in three shades.
	turf = Color3.fromRGB(104, 190, 78),
	turfDark = Color3.fromRGB(80, 160, 62),
	turfLight = Color3.fromRGB(134, 206, 96),
	bush = Color3.fromRGB(58, 142, 64),
	dirt = Color3.fromHex("8A5A35"),
	rock = Color3.fromHex("5E3B24"), -- lower earth layer of the island edge
	rockTint = Color3.fromRGB(255, 228, 198), -- multiplies the kit rocks' grey vertex colours toward warm sandstone
	soil = Color3.fromHex("6B4429"),
}

local function part(props): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for k, v in props do
		(p :: any)[k] = v
	end
	return p
end

-- textSize: fixed pixel text in a pixel-sized billboard (no per-frame TextScaled refit while the camera moves).
local function label(parent, name, offset, size, text, textSize)
	local bb = Instance.new("BillboardGui")
	bb.Name = name
	bb.Size = size
	bb.StudsOffsetWorldSpace = offset
	-- Only the cup and bottle numbers must show through the glass; names and table signs draw normally (no overdraw).
	bb.AlwaysOnTop = name == "Amount" or name == "Left"
	bb.MaxDistance = 45 -- 8 tables x 4 labels: only nearby tables draw theirs
	bb.Parent = parent
	local t = Instance.new("TextLabel")
	t.Name = "Text"
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = textSize == nil
	t.TextSize = textSize or 14
	t.TextTruncate = Enum.TextTruncate.AtEnd
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextStrokeTransparency = 1
	t.Text = text or ""
	local s = Instance.new("UIStroke")
	s.Color = C.ink
	s.Thickness = 3
	s.LineJoinMode = Enum.LineJoinMode.Round
	s.Parent = t
	t.Parent = bb
	return bb
end

-- Lane geometry, relative to the table origin (cf = old tabletop centre; the plank surface is cf * (0, 0.5, 0)).
-- Chairs sit on the +Z long edge facing -Z. Camera looks from the -Z side at players and cups.
-- Art comes from ReplicatedStorage.PoLModels (Blender kit, assets/models). Cup/Bottle/Fill names stay as the client expects.
local Models = game:GetService("ReplicatedStorage"):WaitForChild("PoLModels", 10)
assert(Models, "ReplicatedStorage.PoLModels missing: import assets/models/PoL_Kit.fbx (see assets/models/README.md)")
local SURFACE = 0.5

-- Clone a kit model so the bottom-centre of part `partName` lands on `cf`.
local function placeBy(name, partName, cf, parent)
	local m = Models[name]:Clone()
	local p = m[partName]
	local rel = m:GetPivot():ToObjectSpace(p.CFrame * CFrame.new(0, -p.Size.Y / 2, 0))
	m:PivotTo(cf * rel:Inverse())
	m.Parent = parent
	return m
end

-- Move a model's parts into `parent` (renamed), then drop the model.
local function unpack(m, parent, rename)
	for _, p in m:GetChildren() do
		p.Name = rename[p.Name] or p.Name
		p.Parent = parent
	end
	m:Destroy()
end

local function buildLane(model, origin, idx, accent)
	local x = idx == 1 and -2.5 or 2.5
	local side = idx == 1 and -1 or 1
	local lane = Instance.new("Folder")
	lane.Name = "Lane" .. idx
	lane.Parent = model
	local top = origin * CFrame.new(0, SURFACE, 0)

	-- Cup: kit glass. Liquid is painted white so the drink colour tints it; the client scales it on Y.
	local glass = placeBy("Glass", "Glass", top * CFrame.new(x, 0, 0.2), lane)
	local fill = glass.Liquid
	fill:SetAttribute("MaxH", fill.Size.Y)
	fill.Transparency = 1
	unpack(glass, lane, { Glass = "Cup", Liquid = "CupFill" })
	local cup = lane.Cup
	-- Scale marks at 25 / 50 / 75 / 100 % on the camera side of the glass.
	local base = fill.Position.Y - fill.Size.Y / 2
	for i = 1, 4 do
		local y = base + fill.Size.Y * i / 4
		part({
			Name = "Tick",
			Size = Vector3.new(0.3, 0.05, 0.05),
			CFrame = top * CFrame.new(x, y - top.Position.Y, 0.2 - cup.Size.Z / 2 + 0.03),
			Color = C.ink,
			CanCollide = false,
			CanQuery = false,
			Parent = lane,
		})
	end
	label(cup, "Amount", Vector3.new(0, cup.Size.Y / 2 + 1, 0), UDim2.fromScale(3.2, 1.4), "")

	-- Bottle: kit soda bottle on the outer side of the lane; its liquid shows what is left.
	local bottle = placeBy("Bottle", "Bottle", top * CFrame.new(x + 1.5 * side, 0, 0.8), lane)
	bottle.Liquid:SetAttribute("MaxH", bottle.Liquid.Size.Y)
	unpack(bottle, lane, { Liquid = "BottleFill", Label = "BottleLabel" })
	label(lane.Bottle, "Left", Vector3.new(0, lane.Bottle.Size.Y / 2 + 1.2, 0), UDim2.fromOffset(110, 40), "100", 32)

	part({
		Name = "LaneStrip",
		Size = Vector3.new(4.2, 0.06, 0.3),
		CFrame = top * CFrame.new(x, 0.03, -2.3),
		Color = C.water,
		Material = Enum.Material.Neon,
		CanCollide = false,
		CanQuery = false,
		Parent = lane,
	})

	-- Chair: kit Corner Diner chair (cushion top 2.13 above the floor). An invisible Seat is what players sit in.
	local floor = top * CFrame.new(0, -3.6, 0)
	local chair = placeBy("Chair_Default", "Chair_Default", floor * CFrame.new(x, 0, 3.9), lane)
	chair.Name = "Chair"
	local seat = Instance.new("Seat")
	seat.Name = "Seat"
	seat.Anchored = true
	seat.Size = Vector3.new(2.2, 0.4, 2.2)
	seat.CFrame = floor * CFrame.new(x, 2.13 - 0.2, 3.65)
	seat.Transparency = 1
	seat.CanTouch = false -- only the server seats people
	seat.Parent = chair
	chair.PrimaryPart = seat

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "SitPrompt"
	prompt.ActionText = "Sit"
	prompt.ObjectText = "Seat " .. idx
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = seat

	label(seat, "Name", Vector3.new(0, 5.5, 0), UDim2.fromOffset(260, 40), "", 28)
end

local function buildTable(parent, id, cf)
	local model = Instance.new("Model")
	model.Name = "Table" .. id
	model:SetAttribute("TableId", id)

	-- Invisible anchor where the old slab was; the kit table carries the look and collision.
	local top = part({
		Name = "Top",
		Size = Vector3.new(10, 1, 5),
		CFrame = cf,
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		Parent = model,
	})
	model.PrimaryPart = top
	-- Kit duel table (top surface 3.6 above the floor) with its divider between the lanes.
	unpack(placeBy("DuelTable", "DuelTable", cf * CFrame.new(0, SURFACE - 3.6, 0), model), model, { DuelTable = "Body" })
	-- Lobby players can't stand on the table and block the seated players' camera: an invisible box over the top,
	-- higher than any jump. CanQuery off, so clicks, prompts and cameras ignore it.
	part({ Name = "NoStand", Size = Vector3.new(10.5, 11.8, 5.5), CFrame = cf * CFrame.new(0, 7, 0), Transparency = 1, CanQuery = false, CanTouch = false, Parent = model })

	buildLane(model, cf, 1, C.orange)
	buildLane(model, cf, 2, C.berry)

	-- Overhead seat indicator, hidden when both seats are full.
	local ind = part({ Name = "Indicator", Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1, CanCollide = false, CFrame = cf * CFrame.new(0, 8.5, 0), Parent = model })
	-- Sized in studs, not pixels: a fixed 260 px sign filled a third of a phone screen up close.
	label(ind, "Gui", Vector3.zero, UDim2.fromScale(7, 1.6), "OPEN · SIT")

	-- Fixed table camera: front side, looking at both players and cups.
	part({
		Name = "CamAnchor",
		Size = Vector3.new(0.2, 0.2, 0.2),
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		CFrame = CFrame.lookAt((cf * CFrame.new(0, 8.5, -9.5)).Position, (cf * CFrame.new(0, 1.2, 2)).Position),
		Parent = model,
	})

	model.Parent = parent
	return model
end

return function()
	local old = workspace:FindFirstChild("PourWorld")
	if old then
		old:Destroy()
	end
	local base = workspace:FindFirstChild("Baseplate")
	if base then
		base:Destroy()
	end
	for _, s in workspace:GetChildren() do
		if s:IsA("SpawnLocation") then
			s:Destroy()
		end
	end

	local world = Instance.new("Folder")
	world.Name = "PourWorld"

	-- Main island: kit mesh MainIsland (assets/models/main_island.fbx, owner-approved sheet w10 variant A, 2026-12-08),
	-- pivot = centre of the grass top (y 0). The mesh does not collide: invisible boxes per outline band (top y 0)
	-- and per raised edge block (top 1.9) do. Sizes come from assets/models/README.md (main_island), in Blender
	-- coordinates: Roblox X = -x, Roblox Z = y.
	workspace.Terrain:Clear()
	local island = Models.MainIsland:Clone()
	island:PivotTo(CFrame.new())
	island.Parent = world
	-- Bands (x0, x1, y0, y1); the first, biggest one keeps the old name "Island". They are visible turf now (top TURF,
	-- just over the mesh's flat pale patches at 0.12), so the ground is one calmer green the props can sit on.
	local TURF = 0.15
	local bands = { { -92, 92, -26, 20 }, { 10, 38, -96, -92 }, { -84, 84, -92, -88 }, { -88, 88, -88, -84 }, { -92, 92, -84, -50 },
		{ -96, 92, -50, -26 }, { -92, 96, 20, 44 }, { -92, 92, 44, 84 }, { -88, 88, 84, 88 }, { -84, 84, 88, 92 }, { -40, -12, 92, 96 } }
	for i, b in bands do
		part({ Name = i == 1 and "Island" or "IslandFloor", Size = Vector3.new(b[2] - b[1], 2, b[4] - b[3]), CFrame = CFrame.new(-(b[1] + b[2]) / 2, TURF - 1, (b[3] + b[4]) / 2), Color = C.turf, CastShadow = false, Parent = world })
	end
	-- Island edge: a dirt band under a thin grass lip, then a darker earth layer under it, so the island reads thick
	-- instead of like a sheet (an outward rock shelf looked like a grey plank, so the layers stay flush). Every band edge that no neighbour band covers gets a strip (Blender x/y; Roblox X = -x, Z = y).
	local edge = Instance.new("Folder")
	edge.Name = "IslandEdge"
	edge.Parent = world
	local function strip(ax, a0, a1, at, out, inset, w, y0, y1, color)
		-- ax "x": a run along Blender x at y = at; ax "y": along Blender y at x = at. Ends grow by inset + w to close corners.
		local len = a1 - a0 + 2 * (inset + w)
		local off = at + out * (inset + w / 2)
		local mid = (a0 + a1) / 2
		local size = ax == "x" and Vector3.new(len, y1 - y0, w) or Vector3.new(w, y1 - y0, len)
		local pos = ax == "x" and Vector3.new(-mid, (y0 + y1) / 2, off) or Vector3.new(-off, (y0 + y1) / 2, mid)
		part({ Name = "IslandEdge", Size = size, CFrame = CFrame.new(pos), Color = color, CanQuery = false, CanTouch = false, Parent = edge })
	end
	local function runs(ax, a0, a1, at, out)
		strip(ax, a0, a1, at, out, 0.2, 1, -4.5, 0, C.dirt)
		strip(ax, a0, a1, at, out, 0.2, 1, -9, -4.5, C.rock)
	end
	for _, b in bands do
		runs("y", b[3], b[4], b[1], -1)
		runs("y", b[3], b[4], b[2], 1)
		for _, e in { { b[3], -1, 4 }, { b[4], 1, 3 } } do -- bottom edge (neighbour's top is y0), top edge (neighbour's bottom is y1)
			local n
			for _, o in bands do
				if o[e[3]] == e[1] then
					n = o
				end
			end
			if not n then
				runs("x", b[1], b[2], e[1], e[2])
			else
				if b[1] < n[1] then
					runs("x", b[1], math.min(b[2], n[1]), e[1], e[2])
				end
				if n[2] < b[2] then
					runs("x", math.max(b[1], n[2]), b[2], e[1], e[2])
				end
			end
		end
	end
	-- Raised edge blocks (x, y, w, d), mesh top 1.9: now raised planters, a stone box with a turf bed and flowers on top
	-- (they used to read as leftover pale-green zone parts). The stone box is the collider.
	local flowerColors = { Color3.fromHex("FF8AC8"), Color3.fromHex("FFE066"), Color3.fromHex("FFFFFF"), Color3.fromHex("C99BFF") }
	local blockRnd = Random.new(11)
	for _, b in { { 81, 81, 16, 16 }, { -81, 81, 16, 16 }, { 81, -81, 16, 16 }, { -81, -81, 16, 16 }, { 87.6, -32, 9, 22 }, { -87.6, 30, 9, 22 }, { 52, 87.6, 22, 9 }, { -56, -87.6, 22, 9 } } do
		local pos = Vector3.new(-b[1], 0, b[2])
		part({ Name = "IslandBlockCollider", Size = Vector3.new(b[3] + 0.8, 2.65, b[4] + 0.8), CFrame = CFrame.new(pos + Vector3.new(0, 0.625, 0)), Color = C.stoneEdge, Parent = world })
		part({ Name = "PlanterTurf", Size = Vector3.new(b[3] - 0.6, 0.35, b[4] - 0.6), CFrame = CFrame.new(pos + Vector3.new(0, 1.975, 0)), Color = C.turfDark, CanQuery = false, Parent = world })
		for _ = 1, math.floor(b[3] * b[4] / 14) do
			local fx, fz = blockRnd:NextNumber(-0.5, 0.5) * (b[3] - 1.6), blockRnd:NextNumber(-0.5, 0.5) * (b[4] - 1.6)
			part({ Name = "Flower", Shape = Enum.PartType.Ball, Size = Vector3.one * 0.55, CFrame = CFrame.new(pos + Vector3.new(fx, 2.2, fz)), Color = flowerColors[blockRnd:NextInteger(1, #flowerColors)], CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Parent = world })
		end
	end
	-- Sea far below: depth for the floating islands. Not solid; a fall still respawns.
	part({ Name = "Sea", Size = Vector3.new(2048, 2, 2048), CFrame = CFrame.new(0, -75, 0), Color = Color3.fromHex("2E9BE6"), Reflectance = 0, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Parent = world })
	-- Sky islands around the main one (x, y, z, size): blocky kit islands with their own trees.
	local skySpots = { { 150, 8, 60, 34 }, { -160, -6, -40, 40 }, { 40, 16, -165, 30 }, { -70, 12, 160, 28 }, { 170, -14, -100, 24 }, { -140, 22, 120, 22 } }

	local props = Instance.new("Folder")
	props.Name = "Props"
	props.Parent = world
	local function prop(name, cf)
		local m = Models[name]:Clone()
		m:PivotTo(cf)
		m.Parent = props
		return m
	end
	-- Decoration: no collision, queries or touches (cheaper physics; walls and colliders do the blocking).
	local function deco(m)
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				p.CanCollide = false
				p.CanQuery = false
				p.CanTouch = false
			end
		end
		return m
	end
	-- Garden / stage kit (build_garden_v1.py): templates pivot at bottom centre, front -Z. Decoration unless solid.
	local function kit(name, cf, scale, solid)
		local m = Models[name]:Clone()
		if scale and scale ~= 1 then
			m:ScaleTo(scale)
		end
		m:PivotTo(cf)
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				p.CanCollide = solid == true
				p.CanQuery = false
				p.CanTouch = false
			end
		end
		m.Parent = props
		return m
	end
	local function polar(deg, r, y)
		local a = math.rad(deg)
		return Vector3.new(r * math.cos(a), y or 0, r * math.sin(a))
	end
	-- Square picket fence on the island's edge (grass ends at +-92; the notched corners pull in to +-84), unbroken all
	-- the way round. Each side runs -84..84; over its raised mid block (top 1.9) the fence steps up onto the block, and a
	-- diagonal segment on each corner block closes the notch. Runs are split into equal segments of at most 8 (the kit
	-- segment's post spacing) so neighbours meet post to post. X axis = side tangent from the outward normal, so pickets
	-- face the same way on every side.
	local FENCE, BLOCK_TOP = 91, 1.9
	for _, side in {
		{ out = Vector3.xAxis, cut = { 19, 41 } },
		{ out = -Vector3.xAxis, cut = { -43, -21 } },
		{ out = Vector3.zAxis, cut = { -63, -41 } },
		{ out = -Vector3.zAxis, cut = { 45, 67 } },
	} do
		local out = side.out
		local right = Vector3.new(-out.Z, 0, out.X)
		local along = Vector3.new(math.abs(right.X), 0, math.abs(right.Z))
		for _, r in { { -84, side.cut[1], 0 }, { side.cut[1], side.cut[2], BLOCK_TOP }, { side.cut[2], 84, 0 } } do
			local n = math.ceil((r[2] - r[1]) / 8)
			local step = (r[2] - r[1]) / n
			for k = 0, n - 1 do
				deco(prop("FenceSegment", CFrame.fromMatrix(out * FENCE + along * (r[1] + step * (k + 0.5)) + Vector3.new(0, r[3], 0), right, Vector3.yAxis)))
			end
		end
	end
	for _, c in { Vector3.new(1, 0, 1), Vector3.new(-1, 0, 1), Vector3.new(1, 0, -1), Vector3.new(-1, 0, -1) } do
		local out = c.Unit
		deco(prop("FenceSegment", CFrame.fromMatrix(c * 87.5 + Vector3.new(0, BLOCK_TOP, 0), Vector3.new(-out.Z, 0, out.X), Vector3.yAxis)))
	end
	-- Invisible walls just inside the fence (it is decoration, no collision), so nobody walks through it or jumps off. CanQuery off so cameras and
	-- raycasts ignore them.
	for _, out in { Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis } do
		part({ Name = "EdgeBarrier", Size = Vector3.new(math.abs(out.X) + math.abs(out.Z) * 188, 80, math.abs(out.Z) + math.abs(out.X) * 188), CFrame = CFrame.new(out * 90.2 + Vector3.new(0, 39, 0)), Transparency = 1, CanQuery = false, CanTouch = false, CastShadow = false, Parent = world })
	end
	-- Corners: a diagonal wall on the corner fence line keeps players out of the notch, and an invisible floor at
	-- grass height fills the slivers between the corner blocks (end at 89) and the side bands (run to 92).
	for _, c in { Vector3.new(1, 0, 1), Vector3.new(-1, 0, 1), Vector3.new(1, 0, -1), Vector3.new(-1, 0, -1) } do
		local out = c.Unit
		part({ Name = "EdgeBarrier", Size = Vector3.new(16, 80, 1), CFrame = CFrame.fromMatrix(c * 87 + Vector3.new(0, 39, 0), Vector3.new(-out.Z, 0, out.X), Vector3.yAxis), Transparency = 1, CanQuery = false, CanTouch = false, CastShadow = false, Parent = world })
	end
	part({ Name = "EdgeFloor", Size = Vector3.new(185, 1, 185), CFrame = CFrame.new(0, -0.5, 0), Transparency = 1, CanQuery = false, CanTouch = false, CastShadow = false, Parent = world })
	-- Lanterns just inside the fence, clear of the cross path (z -6), the edge blocks, the stage and the showroom.
	for _, z in { -64, -16, 12, 56 } do
		for _, s in { -1, 1 } do
			prop("LanternPost", CFrame.new(s * 87, 0, z))
		end
	end
	for _, s in { -1, 1 } do
		prop("LanternPost", CFrame.new(s * 36, 0, -87))
		prop("LanternPost", CFrame.new(s * 36, 0, 87))
	end
	for _, c in { { 6.5, 8 }, { -6.5, 8 }, { 6.5, -20 }, { -6.5, -20 }, { 6.5, -54 }, { -6.5, -54 } } do
		prop("LanternPost", CFrame.new(c[1], 0, c[2]))
	end
	-- Palms on every raised edge block (top 1.9) and along the fence; rocks in the gaps between them.
	local rnd = Random.new(7)
	local palms = { { 81, 2.1, 81 }, { -81, 2.1, 81 }, { 81, 2.1, -81 }, { -81, 2.1, -81 }, { 87.6, 2.1, 30 }, { -87.6, 2.1, -32 }, { -52, 2.1, 87.6 }, { 56, 2.1, -87.6 },
		{ 84, 0, -36 }, { -84, 0, 36 }, { 30, 0, 84 }, { -30, 0, 84 }, { -28, 0, -85 } }
	for _, c in palms do
		deco(prop("PalmTree", CFrame.new(c[1], c[2], c[3]) * CFrame.Angles(0, rnd:NextNumber(0, math.pi * 2), 0)))
	end
	-- Rocks: one modelled cluster (GardenRockM or L, own warm colours) plus a small one beside it, slightly sunk.
	local function rocks(x, z, kind)
		local yaw = rnd:NextNumber(0, math.pi * 2)
		kit(kind or (rnd:NextNumber() < 0.5 and "GardenRockM" or "GardenRockL"), CFrame.new(x, TURF - 0.12, z) * CFrame.Angles(0, yaw, 0), rnd:NextNumber(0.95, 1.2), true)
		kit("GardenRockS", CFrame.new(x, TURF - 0.08, z) * CFrame.Angles(0, yaw, 0) * CFrame.new(3.6, 0, 1.2) * CFrame.Angles(0, rnd:NextNumber(0, 6), 0), rnd:NextNumber(0.8, 1.1))
	end
	for _, c in { { 86, 4 }, { -86, -12 }, { 86, 62 }, { -86, 60 }, { 86, -58 }, { -86, -72 } } do
		rocks(c[1], c[2])
	end
	-- Bushes: modelled faceted leaf clumps (GardenBushS small, W wide, F flowering) instead of plain balls.
	local function bush(x, z, r)
		r = r or 3.6
		local small = r < 3
		kit(small and "GardenBushS" or "GardenBushW", CFrame.new(x, TURF - 0.05, z) * CFrame.Angles(0, rnd:NextNumber(0, math.pi * 2), 0), small and r / 2.6 or r / 3.6)
	end
	local runs = 0
	local function bushRun(x, z)
		runs += 1
		kit(runs % 3 == 0 and "GardenBushF" or "GardenBushW", CFrame.new(x + 1.2, TURF - 0.05, z) * CFrame.Angles(0, rnd:NextNumber(-0.35, 0.35) + (runs % 2) * math.pi, 0), rnd:NextNumber(0.95, 1.1))
	end
	local sky = Instance.new("Folder")
	sky.Name = "SkyIslands"
	sky.Parent = world
	for _, c in skySpots do
		local kind = c[4] >= 34 and "IslandBlockL" or c[4] >= 28 and "IslandBlockM" or "IslandBlockS"
		prop(kind, CFrame.new(c[1], c[2], c[3]) * CFrame.Angles(0, rnd:NextNumber(0, math.pi * 2), 0)).Parent = sky
	end
	-- Lobby zones from the owner's blueprint (sheet w1, 2026-12-07). North (-Z) = info stage, centre = duel
	-- tables, south (+Z) = spawn plaza, then the chair showcase at the south edge.
	-- Spawn plaza: round stone floor with a paving ring and a low wall, open to the north (path) and south (showcase).
	local PLAZA, PR = Vector3.new(0, 0, 40), 18
	local function disc(name, r, h, y, color)
		part({ Name = name, Shape = Enum.PartType.Cylinder, Size = Vector3.new(h, r * 2, r * 2), CFrame = CFrame.new(PLAZA.X, y, PLAZA.Z) * CFrame.Angles(0, 0, math.pi / 2), Color = color, CanQuery = false, Parent = world })
	end
	disc("PlazaEdge", PR + 1, 0.24, 0.12, C.stoneEdge)
	disc("Plaza", PR, 0.3, 0.15, C.stone)
	disc("PlazaRing", 7.5, 0.32, 0.16, C.stoneEdge)
	disc("PlazaInner", 6.5, 0.34, 0.17, C.stone)
	local WALL_N = 28
	for k = 0, WALL_N - 1 do
		local deg = (k + 0.5) / WALL_N * 360
		local off = math.abs(((deg + 90) + 180) % 360 - 180) -- degrees away from north (-Z)
		if off > 28 and off < 152 then
			local a = math.rad(deg)
			local pos = PLAZA + Vector3.new((PR + 0.6) * math.cos(a), 0.6, (PR + 0.6) * math.sin(a))
			part({ Name = "PlazaWall", Size = Vector3.new(1, 1.2, 2 * math.pi * (PR + 0.6) / WALL_N + 0.1), CFrame = CFrame.lookAt(pos, Vector3.new(PLAZA.X, 0.6, PLAZA.Z)) * CFrame.Angles(0, math.pi / 2, 0), Color = C.stoneEdge, Parent = world })
		end
	end
	for _, deg in { -62, -118, 62, 118 } do
		prop("LanternPost", CFrame.new(PLAZA + polar(deg, PR - 1.3, 0.3)))
	end
	-- The juice statue east of the spawn was removed 2026-12-09 (owner): it read as an unexplained prop.
	-- South flanks (x 40..86, z 40..86) were bare grass: a hedge run, a palm and rock clusters on each side.
	for _, s in { -1, 1 } do
		for x = 46, 70, 8 do
			bushRun(s * x, 62)
		end
		deco(prop("PalmTree", CFrame.new(s * 64, 0, 74) * CFrame.Angles(0, rnd:NextNumber(0, math.pi * 2), 0)))
		rocks(s * 54, 48)
		rocks(s * 76, 74)
	end
	for _, c in { { -26, 46 }, { 27, 52 } } do
		rocks(c[1], c[2])
	end

	-- Low hedges frame the duel zone: north of the back row and south of the front row, clear of the path and plaza.
	for _, z in { -44, 32 } do
		local x0 = z < 0 and 14 or 26
		for x = x0, 78, 8 do
			for _, s in { -1, 1 } do
				bushRun(s * x, z)
			end
		end
	end

	-- Chair showroom at the south edge (owner sheet w9, 2026-12-08): a curved cream-stone stage with a pink and cream
	-- scalloped backdrop (kit mesh ChairShowroom), five round pedestals tinted to their chair on a soft arc (tallest in
	-- the middle), a nameplate on each, warm lantern light and a soft glow under every chair. Chairs face the arc centre.
	local SZ0 = 72 -- showroom origin: front centre on the ground
	local C0 = Vector3.new(0, 0, SZ0 - 6) -- arc centre, toward the plaza
	local function arc(r, deg, y)
		local a = math.rad(deg)
		return C0 + Vector3.new(r * math.sin(a), y, r * math.cos(a))
	end
	local show = Instance.new("Folder")
	show.Name = "ChairShowcase"
	show.Parent = world
	prop("ChairShowroom", CFrame.new(0, 0, SZ0)).Parent = show
	-- Invisible walkable colliders for the curved stage (top 1) and its two steps; the mesh itself does not collide.
	local function sector(name, r1, r2, top, a1, a2, n)
		local da = (a2 - a1) / n
		for k = 0, n - 1 do
			local pos = arc((r1 + r2) / 2, a1 + da * (k + 0.5), top / 2)
			part({ Name = name, Size = Vector3.new(2 * r2 * math.sin(math.rad(da / 2)) + 0.2, top, r2 - r1), CFrame = CFrame.lookAt(pos, Vector3.new(C0.X, pos.Y, C0.Z)), Transparency = 1, CanQuery = false, Parent = show })
		end
	end
	sector("StageCollider", 9.5, 18.4, 1, -64, 64, 16)
	sector("StepCollider", 8.5, 9.5, 0.67, -34, 34, 6)
	sector("StepCollider", 7.6, 8.5, 0.34, -30, 30, 6)
	-- Signage in the simulator-game style: chunky white-to-colour gradient lettering with a thick dark rounded outline.
	local function fancyText(parent, text, top, bottom, stroke, px)
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromScale(1, 1)
		t.Font = Enum.Font.FredokaOne
		t.TextScaled = true
		t.Text = text
		t.TextColor3 = Color3.new(1, 1, 1)
		local gr = Instance.new("UIGradient")
		gr.Color = ColorSequence.new(top, bottom)
		gr.Rotation = 90
		gr.Parent = t
		local st = Instance.new("UIStroke")
		st.Color = stroke
		st.Thickness = px
		st.LineJoinMode = Enum.LineJoinMode.Round
		st.Parent = t
		t.Parent = parent
		return t
	end
	-- Header: "CHAIR SKINS" on the mesh's blank arched plate, gold gradient, dark-brown outline.
	local header = part({ Name = "ShowHeader", Size = Vector3.new(7.4, 2, 0.05), CFrame = CFrame.new(0, 8.6, SZ0 + 11.84), Transparency = 1, CanCollide = false, CanQuery = false, Parent = show })
	local hg = Instance.new("SurfaceGui")
	hg.Face = Enum.NormalId.Front
	hg.PixelsPerStud = 60
	hg.LightInfluence = 0
	hg.Parent = header
	local hbox = Instance.new("Frame")
	hbox.BackgroundTransparency = 1
	hbox.Size = UDim2.fromScale(1, 1)
	hbox.Parent = hg
	local hpad = Instance.new("UIPadding")
	hpad.PaddingTop = UDim.new(0.12, 0)
	hpad.PaddingBottom = UDim.new(0.12, 0)
	hpad.PaddingLeft = UDim.new(0.05, 0)
	hpad.PaddingRight = UDim.new(0.05, 0)
	hpad.Parent = hbox
	fancyText(hbox, "CHAIR SKINS", Color3.fromHex("FFF4B0"), Color3.fromHex("FFB52E"), Color3.fromHex("5A2E0E"), 7)
	-- Planters under the two hanging lanterns (the lanterns glow with Neon only: no PointLights, for phones).
	for _, s in { -1, 1 } do
		deco(prop("Planter", CFrame.new(arc(13.5, s * 72, 0)))).Parent = show
	end
	local chairs = {
		{ "Chair_Throne", "THRONE", "FFC93C", 4, 1 },
		{ "Chair_Gamer", "GAMER", "3FA9F5", 4.5, 1.5 },
		{ "Chair_Candy", "CANDY", "FF7EB6", 5, 2 },
		{ "Chair_Lava", "LAVA", "FF4A1C", 4.5, 1.5 }, -- red-hot, so the chair's yellow cracks stand out
		{ "Chair_Cloud", "CLOUD", "8FD3FF", 4, 1 },
	}
	for i, c in chairs do
		local col = Color3.fromHex(c[3])
		local dia, h = c[4], c[5]
		local pos = arc(14, (3 - i) * 24, 1) -- on the stage top; first chair on the viewer's left
		local top = pos + Vector3.new(0, h, 0)
		local face = Vector3.new(C0.X, top.Y, C0.Z)
		part({ Name = "Pedestal", Shape = Enum.PartType.Cylinder, Size = Vector3.new(h, dia, dia), CFrame = CFrame.new(pos + Vector3.new(0, h / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = col, Parent = show })
		-- Rim top 0.18 under the pedestal top (it was flush and z-fought): only its outer 0.125 lip glows.
		local rim = part({ Name = "PedestalRim", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.14, dia + 0.25, dia + 0.25), CFrame = CFrame.new(top - Vector3.new(0, 0.25, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = col:Lerp(Color3.new(1, 1, 1), 0.45), Material = Enum.Material.Neon, CanCollide = false, CanQuery = false, Parent = show })
		local glow = Instance.new("PointLight")
		glow.Range = 6
		glow.Brightness = 0.6
		glow.Color = col:Lerp(Color3.new(1, 1, 1), 0.5)
		glow.Parent = rim
		local chair = prop(c[1], CFrame.lookAt(top, face))
		chair.Parent = show
		-- Floating name over the chair: white-to-tint gradient, thick outline in a dark shade of the tint,
		-- and a small dark pill under it. Sized in studs so it shrinks with distance like the world around it.
		local bb = Instance.new("BillboardGui")
		bb.Name = "ChairName"
		bb.Size = UDim2.fromScale(5.2, 1.9)
		bb.LightInfluence = 0
		bb.MaxDistance = 70
		-- Unrotated invisible anchor above the chair (an offset on the turned rim cylinder drew the label low).
		local tag = part({ Name = "NameAnchor", Size = Vector3.new(0.2, 0.2, 0.2), CFrame = CFrame.new(top + Vector3.new(0, chair:GetExtentsSize().Y + 1.4, 0)), Transparency = 1, CanCollide = false, CanQuery = false, Parent = show })
		bb.Parent = tag
		local name = Instance.new("Frame")
		name.BackgroundTransparency = 1
		name.Size = UDim2.fromScale(1, 0.66)
		name.Parent = bb
		local np = Instance.new("UIPadding")
		np.PaddingLeft = UDim.new(0.04, 0)
		np.PaddingRight = UDim.new(0.04, 0)
		np.PaddingTop = UDim.new(0.04, 0)
		np.Parent = name
		fancyText(name, c[2], Color3.new(1, 1, 1), col:Lerp(Color3.new(1, 1, 1), 0.25), col:Lerp(Color3.fromHex("160F2B"), 0.72), 3)
		local pill = Instance.new("Frame")
		pill.AnchorPoint = Vector2.new(0.5, 0)
		pill.Position = UDim2.fromScale(0.5, 0.68)
		pill.Size = UDim2.fromScale(0.62, 0.3)
		pill.BackgroundColor3 = Color3.fromHex("160F2B")
		pill.BackgroundTransparency = 0.25
		pill.Parent = bb
		local pc = Instance.new("UICorner")
		pc.CornerRadius = UDim.new(1, 0)
		pc.Parent = pill
		local ps = Instance.new("UIStroke")
		ps.Color = col
		ps.Thickness = 1.5
		ps.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		ps.Parent = pill
		local sub = Instance.new("TextLabel")
		sub.BackgroundTransparency = 1
		sub.Size = UDim2.fromScale(1, 1)
		sub.Font = Enum.Font.FredokaOne
		sub.TextScaled = true
		sub.Text = "CHAIR SKIN"
		sub.TextColor3 = col:Lerp(Color3.new(1, 1, 1), 0.55)
		local sp = Instance.new("UIPadding")
		sp.PaddingTop = UDim.new(0.18, 0)
		sp.PaddingBottom = UDim.new(0.18, 0)
		sp.Parent = sub
		sub.Parent = pill
	end

	-- Info stage at the north end of the path (owner concept w11_info_stage, 2026-12-08): a cream stone apron with a
	-- wide step, a raised stage (top 3) with centre steps, the HOW TO PLAY board in a gold and purple frame between
	-- two pillars with the mascot cup and an orange fan behind it, a juice kiosk on the west wing, the leaderboard
	-- with a trophy and a 1-2-3 podium on the east wing, candy poles with bunting, potted palms, planters, bushes, rocks.
	local ST = 3
	local CREAM, CREAM_EDGE = Color3.fromHex("FFF0CF"), Color3.fromHex("E2CC9C")
	local PURPLE, PURPLE_D, GOLD2 = Color3.fromHex("8E44D9"), Color3.fromHex("5E2BA8"), Color3.fromHex("FFC93C")
	local stage = Instance.new("Folder")
	stage.Name = "InfoStage"
	stage.Parent = world
	local function sp(props)
		props.Parent = props.Parent or stage
		return part(props)
	end
	local FACE_SPAWN = CFrame.Angles(0, math.pi, 0) -- kit fronts look down -Z; the stage props face the spawn (+Z)
	sp({ Name = "StageApron", Size = Vector3.new(100, 1, 6), CFrame = CFrame.new(0, 0.5, -63), Color = CREAM })
	sp({ Name = "StageStep", Size = Vector3.new(22, 0.5, 2), CFrame = CFrame.new(0, 0.25, -59), Color = CREAM_EDGE })
	sp({ Name = "Stage", Size = Vector3.new(44, ST, 18), CFrame = CFrame.new(0, ST / 2, -75), Color = CREAM })
	for _, s in { -1, 1 } do
		sp({ Name = "StageWing", Size = Vector3.new(28, ST, 16), CFrame = CFrame.new(s * 36, ST / 2, -74), Color = CREAM })
	end
	sp({ Name = "StageStep", Size = Vector3.new(22, 2, 2), CFrame = CFrame.new(0, 1, -65), Color = CREAM_EDGE })
	sp({ Name = "StageTrim", Size = Vector3.new(100.4, 0.24, 0.5), CFrame = CFrame.new(0, 0.9, -60.1), Color = CREAM_EDGE, CanCollide = false, CanQuery = false })
	sp({ Name = "StageTrim", Size = Vector3.new(100.4, 0.24, 0.5), CFrame = CFrame.new(0, ST - 0.1, -65.9), Color = CREAM_EDGE, CanCollide = false, CanQuery = false })
	local bulbColors = { Color3.fromHex("FF5EA8"), Color3.fromHex("FFD23A"), Color3.fromHex("4FD8FF"), Color3.fromHex("A56BFF") }
	local nb = 0
	for x = -49, 49, 2.5 do
		if math.abs(x) > 11.5 then -- not over the steps
			nb += 1
			sp({ Name = "StageBulb", Shape = Enum.PartType.Ball, Size = Vector3.one * 0.6, CFrame = CFrame.new(x, ST - 0.6, -65.8), Color = bulbColors[nb % #bulbColors + 1], Material = Enum.Material.Neon, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false })
		end
	end
	-- Candy poles at the back corners of the wings, with bunting strung between them above the kiosk and the leaderboard.
	local function bunting(a: Vector3, b: Vector3)
		local m = kit("StageBunting", CFrame.new(), 1)
		local p = m:FindFirstChildWhichIsA("BasePart")
		local len = (b - a).Magnitude
		p.Size = Vector3.new(p.Size.X * len / 12.07, p.Size.Y, p.Size.Z)
		local dir = (b - a).Unit
		m:PivotTo(CFrame.fromMatrix((a + b) / 2, dir, Vector3.yAxis)) -- pivot = the string ends
		return m
	end
	for _, s in { -1, 1 } do
		for _, x in { 21, 49 } do
			kit("StagePole", CFrame.new(s * x, ST, -80.5), 1.6)
		end
		bunting(Vector3.new(s * 21, ST + 19.6, -80.5), Vector3.new(s * 49, ST + 19.6, -80.5))
		-- potted palms at the outer front corners of the wings, planters flanking the board
		sp({ Name = "PalmPot", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2.4, 3.6, 3.6), CFrame = CFrame.new(s * 47, ST + 1.2, -69) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromHex("D9773A") })
		sp({ Name = "PalmPotRim", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 4.1, 4.1), CFrame = CFrame.new(s * 47, ST + 2.35, -69) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromHex("B85E2A") })
		local palm = deco(prop("PalmTree", CFrame.new(s * 47, ST + 2.4, -69) * CFrame.Angles(0, rnd:NextNumber(0, math.pi * 2), 0)))
		palm:ScaleTo(0.55)
		palm.Parent = stage
		deco(prop("Planter", CFrame.new(s * 11.5, ST, -68.5))).Parent = stage
		-- planter boxes on the apron in front of the wings, each with a flowering bush
		for _, x in { 30, 44 } do
			sp({ Name = "ApronPlanter", Size = Vector3.new(9, 1.4, 3.2), CFrame = CFrame.new(s * x, 1.7, -63), Color = CREAM_EDGE })
			sp({ Name = "ApronSoil", Size = Vector3.new(8.4, 0.1, 2.6), CFrame = CFrame.new(s * x, 2.42, -63), Color = C.soil, CanCollide = false, CanQuery = false })
			kit("GardenBushF", CFrame.new(s * x, 2.4, -63) * CFrame.Angles(0, s > 0 and 0 or math.pi, 0), 0.7)
		end
		-- the grass around the stage base: a rock cluster and bushes at each outer corner, and bushes framing the path
		rocks(s * 56, -61, "GardenRockL")
		kit("GardenBushW", CFrame.new(s * 59, TURF, -55) * CFrame.Angles(0, rnd:NextNumber(-0.4, 0.4), 0), 1.1)
		kit("GardenBushW", CFrame.new(s * 9.5, TURF, -55.5) * CFrame.Angles(0, rnd:NextNumber(-0.3, 0.3), 0), 0.9)
		rocks(s * 16, -56, "GardenRockM")
	end
	-- How-to board, centre stage, straight ahead of the spawn.
	local board = prop("Leaderboard", CFrame.lookAt(Vector3.new(0, ST, -74), Vector3.new(0, ST, 40)))
	board.Parent = stage
	board:ScaleTo(2.2) -- read from the spawn, 112 studs away
	-- Screen: the owner-approved How to Play graphic (assets/ui/how-to-play.png, 1344x756) as two halves,
	-- because Roblox caps one image at 1024 px; side by side they keep full sharpness.
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Front
	sg.PixelsPerStud = 50 -- matches the ~1344 px source art; 80 wasted memory
	sg.LightInfluence = 0
	sg.Parent = board.Screen
	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.fromRGB(22, 22, 33) -- the graphic's own edge colour, so the thin top/bottom bars blend in
	bg.BorderSizePixel = 0
	bg.Parent = sg
	bg.ClipsDescendants = true
	local frame = Instance.new("Frame")
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Size = UDim2.fromScale(1.05, 1.05) -- crop: the art's own 1-3 % dark margin falls outside the screen, the panels stay in
	frame.BackgroundTransparency = 1
	frame.Parent = bg
	local ar = Instance.new("UIAspectRatioConstraint")
	ar.AspectRatio = 1344 / 756
	ar.Parent = frame
	for i, id in { "rbxassetid://136821019978968", "rbxassetid://81186593162842" } do
		local img = Instance.new("ImageLabel")
		img.Size = UDim2.fromScale(0.5, 1)
		img.Position = UDim2.fromScale((i - 1) * 0.5, 0)
		img.BackgroundTransparency = 1
		img.Image = id
		img.Parent = frame
	end
	-- Topper: the kit's gold header block (tiny dark text) is hidden; a chunky orange sign in the leaderboard's style
	-- stands in front of it and of the frame's star, with gradient lettering and a thick dark outline.
	board.Header.Transparency = 1
	board.Header.CanCollide = false -- invisible: nothing to bump into
	local fr = board.LeaderboardFrame
	local topY = board.Header.Position.Y + 2.3
	local sign = part({ Name = "HowToTopper", Size = Vector3.new(19, 8.4, 0.1), CFrame = CFrame.lookAt(Vector3.new(0, topY, fr.Position.Z + fr.Size.Z / 2 + 0.25), Vector3.new(0, topY, 40)), Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, Parent = world })
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud -- the default fixed canvas squashed the lettering
	g.PixelsPerStud = 16 -- TextScaled stops at 100 px, so a denser canvas would leave the lettering small
	g.LightInfluence = 0
	g.Parent = sign
	local plate = Instance.new("Frame")
	plate.Size = UDim2.fromScale(1, 1)
	plate.BackgroundColor3 = Color3.new(1, 1, 1)
	plate.BorderSizePixel = 0
	plate.Parent = g
	local pc = Instance.new("UICorner")
	pc.CornerRadius = UDim.new(0.3, 0)
	pc.Parent = plate
	local pst = Instance.new("UIStroke")
	pst.Thickness = 5
	pst.Color = Color3.fromHex("5A2600")
	pst.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	pst.Parent = plate
	local pg = Instance.new("UIGradient")
	pg.Rotation = 90
	pg.Color = ColorSequence.new(Color3.fromHex("FFB43A"), Color3.fromHex("FF7400"))
	pg.Parent = plate
	local gloss = Instance.new("Frame")
	gloss.Position = UDim2.new(0.06, 0, 0.08, 0)
	gloss.Size = UDim2.fromScale(0.88, 0.3)
	gloss.BackgroundColor3 = Color3.new(1, 1, 1)
	gloss.BackgroundTransparency = 0.72
	gloss.BorderSizePixel = 0
	gloss.Parent = plate
	local gc = Instance.new("UICorner")
	gc.CornerRadius = UDim.new(0.5, 0)
	gc.Parent = gloss
	local tbox = Instance.new("Frame")
	tbox.BackgroundTransparency = 1
	tbox.Position = UDim2.fromScale(0.07, 0.14)
	tbox.Size = UDim2.fromScale(0.86, 0.72)
	tbox.Parent = plate
	fancyText(tbox, "HOW TO PLAY", Color3.fromHex("FFFBEA"), Color3.fromHex("FFE066"), Color3.fromHex("5A2600"), 4)
	-- Frame (concept w11): the kit's wood frame is hidden. The screen sits in a gold rim on a purple border, on a cream
	-- plinth between two cream pillars with gold balls; the mascot cup and an orange fan rise behind it on hidden stands,
	-- and two purple truss towers with spotlights stand at its sides.
	fr.Transparency = 1
	fr.CanCollide = false
	local scr = board.Screen
	local W, H = scr.Size.X, scr.Size.Y
	local function behind(d)
		return scr.CFrame * CFrame.new(0, 0, scr.Size.Z / 2 + d)
	end
	sp({ Name = "HowToRim", Size = Vector3.new(W + 1.6, H + 1.6, 0.5), CFrame = behind(0.13), Color = GOLD2 })
	sp({ Name = "HowToBorder", Size = Vector3.new(W + 3.4, H + 3.4, 0.6), CFrame = behind(0.45), Color = PURPLE })
	local bz = behind(0.45).Position.Z
	local bottom, top = scr.Position.Y - H / 2 - 1.7, scr.Position.Y + H / 2 + 1.7
	sp({ Name = "HowToPlinth", Size = Vector3.new(W + 3.4, bottom - ST, 2.4), CFrame = CFrame.new(0, (bottom + ST) / 2, bz), Color = CREAM })
	sp({ Name = "HowToPlinthTrim", Size = Vector3.new(W + 3.6, 0.4, 2.6), CFrame = CFrame.new(0, bottom - 0.2, bz), Color = PURPLE_D })
	for _, s in { -1, 1 } do
		local x = s * (W / 2 + 3.3)
		sp({ Name = "HowToPillar", Size = Vector3.new(3.2, top - ST, 3.2), CFrame = CFrame.new(x, (top + ST) / 2, bz), Color = CREAM }) -- no higher than the border: the cup shows above it
		sp({ Name = "HowToPillarCap", Size = Vector3.new(3.8, 0.8, 3.8), CFrame = CFrame.new(x, top + 0.4, bz), Color = GOLD2 })
		local tr = Instance.new("Part") -- a plain part, not a TrussPart: players could climb it to ~30 studs
		tr.Name = "StageTruss"
		tr.Anchored = true
		tr.CanCollide = false
		tr.Size = Vector3.new(2, 30, 2)
		tr.CFrame = CFrame.new(s * 20.5, ST + 15, bz - 2)
		tr.Color = PURPLE_D
		tr.Parent = stage
		local head = CFrame.lookAt(Vector3.new(s * 20.5, ST + 30.8, bz - 1), Vector3.new(s * 6, ST + 12, bz + 12))
		sp({ Name = "StageSpot", Size = Vector3.new(1.8, 1.8, 2.4), CFrame = head, Color = C.ink, CanCollide = false, CanQuery = false })
		sp({ Name = "StageSpotLens", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 1.5, 1.5), CFrame = head * CFrame.new(0, 0, -1.2) * CFrame.Angles(0, math.pi / 2, 0), Color = bulbColors[s > 0 and 3 or 1], Material = Enum.Material.Neon, CanCollide = false, CanQuery = false, CanTouch = false })
	end
	-- (the cup's face and the fan sit left and right of the HOW TO PLAY sign, above the border, so the sign hides neither)
	-- The cup's base sits just above the pillar caps (top ST + 24.4), so neither the border nor a pillar hides it.
	sp({ Name = "MascotStand", Size = Vector3.new(6, 25, 5), CFrame = CFrame.new(-16, ST + 12.5, bz - 5.5), Color = CREAM_EDGE })
	kit("StageCup", CFrame.new(-16, ST + 25, bz - 5.5) * FACE_SPAWN, 1.3).Parent = stage
	sp({ Name = "OrangeStand", Size = Vector3.new(8, 18, 1.6), CFrame = CFrame.new(15, ST + 9, bz - 2.6), Color = CREAM_EDGE })
	kit("StageOrange", CFrame.new(15, ST + 18, bz - 2.6) * FACE_SPAWN, 1.5).Parent = stage
	for _, s in { -1, 1 } do
		deco(prop("Banner", CFrame.new(s * 20.5, ST, bz + 2.5))).Parent = stage
	end

	-- West wing: juice kiosk with a giant bottle on its roof.
	kit("StageKiosk", CFrame.new(-36, ST, -75) * FACE_SPAWN, 1.35, true).Parent = stage

	-- East wing: the leaderboard. LeaderboardService builds its 18 x 13 board on LeaderboardSpot at run time; the purple
	-- frame, the TOP POURERS sign, the trophy and the podium are static, so the spot reads as a leaderboard in Edit too.
	local LB = CFrame.lookAt(Vector3.new(36, ST + 10.5, -75), Vector3.new(36, ST + 10.5, 40))
	sp({ Name = "LeaderboardSpot", Size = Vector3.new(18, 13, 0.6), CFrame = LB, Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, Parent = world })
	sp({ Name = "LeaderboardScreen", Size = Vector3.new(18, 13, 0.1), CFrame = LB * CFrame.new(0, 0, 0.1), Color = Color3.fromHex("38156E") }) -- dark until the live board (front at -0.3) covers it
	sp({ Name = "LeaderboardRim", Size = Vector3.new(19.4, 14.4, 0.6), CFrame = LB * CFrame.new(0, 0, 0.45), Color = GOLD2 })
	sp({ Name = "LeaderboardBorder", Size = Vector3.new(21, 16, 0.8), CFrame = LB * CFrame.new(0, 0, 0.8), Color = PURPLE })
	sp({ Name = "LeaderboardBase", Size = Vector3.new(21, 2.5, 2), CFrame = CFrame.new(36, ST + 1.25, -74.2), Color = PURPLE_D })
	local sign = sp({ Name = "LeaderboardSign", Size = Vector3.new(16, 4.4, 1), CFrame = LB * CFrame.new(0, 10.1, 0.3), Color = PURPLE_D })
	local lg = Instance.new("SurfaceGui")
	lg.Face = Enum.NormalId.Front
	lg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	lg.PixelsPerStud = 24
	lg.LightInfluence = 0
	lg.Parent = sign
	local lp = Instance.new("Frame")
	lp.Size = UDim2.fromScale(1, 1)
	lp.BackgroundColor3 = Color3.new(1, 1, 1)
	lp.BorderSizePixel = 0
	lp.Parent = lg
	local lpc = Instance.new("UICorner")
	lpc.CornerRadius = UDim.new(0.3, 0)
	lpc.Parent = lp
	local lps = Instance.new("UIStroke")
	lps.Thickness = 6
	lps.Color = GOLD2
	lps.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	lps.Parent = lp
	local lpg = Instance.new("UIGradient")
	lpg.Rotation = 90
	lpg.Color = ColorSequence.new(Color3.fromHex("A55BF0"), Color3.fromHex("6A2BC0"))
	lpg.Parent = lp
	local lbox = Instance.new("Frame")
	lbox.BackgroundTransparency = 1
	lbox.Position = UDim2.fromScale(0.06, 0.14)
	lbox.Size = UDim2.fromScale(0.88, 0.72)
	lbox.Parent = lp
	fancyText(lbox, "TOP POURERS", Color3.fromHex("FFFBEA"), Color3.fromHex("FFE066"), Color3.fromHex("2A0E52"), 4)
	kit("StageTrophy", CFrame.new(36, ST + 10.5 + 12.3, -74.7) * FACE_SPAWN, 1.3).Parent = stage
	for i, pod in { { 0, 2.2, GOLD2, "1" }, { -4.4, 1.5, Color3.fromHex("D9DDEA"), "2" }, { 4.4, 1.0, Color3.fromHex("F29A52"), "3" } } do
		local p = sp({ Name = "Podium" .. i, Size = Vector3.new(4.2, pod[2], 3), CFrame = CFrame.new(36 + pod[1], ST + pod[2] / 2, -70), Color = pod[3] })
		local g2 = Instance.new("SurfaceGui")
		g2.Face = Enum.NormalId.Back -- +Z, toward the spawn
		g2.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		g2.PixelsPerStud = 30
		g2.LightInfluence = 0
		g2.Parent = p
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromScale(1, 0.9)
		t.Position = UDim2.fromScale(0, 0.05)
		t.Font = Enum.Font.FredokaOne
		t.TextScaled = true
		t.Text = pod[4]
		t.TextColor3 = Color3.new(1, 1, 1)
		t.Parent = g2
		local ts = Instance.new("UIStroke")
		ts.Thickness = 4
		ts.Color = C.ink
		ts.Parent = t
	end
	-- Clean flat paths with a darker border. The cross path sits 0.02 higher so the overlap never z-fights.
	local function walk(name, size, pos, lift)
		part({ Name = name .. "Edge", Size = size + Vector3.new(1, -0.04, 1), CFrame = CFrame.new(pos + Vector3.new(0, lift - 0.02, 0)), Color = Color3.fromHex("D9C49A"), CanQuery = false, Parent = world })
		part({ Name = name, Size = size, CFrame = CFrame.new(pos + Vector3.new(0, lift, 0)), Color = Color3.fromHex("F5E9CC"), Parent = world })
	end
	walk("Path", Vector3.new(7, 0.2, 110), Vector3.new(0, 0.1, -9), 0)
	walk("CrossPath", Vector3.new(176, 0.2, 6), Vector3.new(0, 0.1, -6), 0.02)

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(8, 0.4, 8)
	spawn.CFrame = CFrame.new(0, 0.2, 40)
	spawn.Color = C.gold
	spawn.Material = Enum.Material.SmoothPlastic
	spawn.Transparency = 1 -- the round pad below is the look; the box still does the spawning
	spawn.Duration = 0
	spawn.Neutral = true
	spawn.Parent = world
	local decal = spawn:FindFirstChildOfClass("Decal")
	if decal then
		decal:Destroy()
	end
	disc("SpawnRing", 5, 0.06, 0.37, C.cream)
	disc("SpawnPad", 4.3, 0.06, 0.41, C.gold)

	-- Eight tables in two rows of four, either side of the path. Rotated so chairs face away from spawn.
	local tables = Instance.new("Folder")
	tables.Name = "Tables"
	tables.Parent = world
	local spots = {}
	for _, z in { 18, -30 } do
		for _, x in { -68, -34, 34, 68 } do
			table.insert(spots, Vector3.new(x, 3.1, z))
		end
	end
	for i, pos in spots do
		buildTable(tables, i, CFrame.new(pos) * CFrame.Angles(0, math.pi, 0))
		-- Wooden deck under each table (it floated on bare grass), joined to the cross path (z -9..-3) by a boardwalk spur.
		part({ Name = "DeckEdge", Size = Vector3.new(16.8, 0.24, 12.8), CFrame = CFrame.new(pos.X, 0.12, pos.Z), Color = C.oakDark, Parent = world })
		part({ Name = "Deck", Size = Vector3.new(16, 0.26, 12), CFrame = CFrame.new(pos.X, 0.13, pos.Z), Color = C.oak, Parent = world })
		for k = -2, 2 do
			part({ Name = "DeckSeam", Size = Vector3.new(16, 0.02, 0.12), CFrame = CFrame.new(pos.X, 0.265, pos.Z + k * 2.4), Color = C.oakDark, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Parent = world })
		end
		local z0, z1 = pos.Z > 0 and -2.5 or pos.Z + 6.4, pos.Z > 0 and pos.Z - 6.4 or -9.5
		part({ Name = "DeckSpur", Size = Vector3.new(4, 0.24, z1 - z0), CFrame = CFrame.new(pos.X, 0.12, (z0 + z1) / 2), Color = C.oak, Parent = world })
	end

	-- Fill the open grass (polish plan: fill space rather than shrink it): parasol tables between the front-row decks,
	-- flower beds between the back-row decks, benches on the path, a north row of both, all on darker grass patches.
	local fill = Instance.new("Folder")
	fill.Name = "Dressing"
	fill.Parent = world
	local function dec(props)
		props.CanQuery = false
		props.CanTouch = false
		props.Parent = props.Parent or fill
		return part(props)
	end
	local function flat(name, x, z, r, h, top, color, collide)
		return dec({ Name = name, Shape = Enum.PartType.Cylinder, Size = Vector3.new(h, r * 2, r * 2), CFrame = CFrame.new(x, top - h / 2, z) * CFrame.Angles(0, 0, math.pi / 2), Color = color, CanCollide = collide == true })
	end
	local function patch(x, z, r, color)
		flat("GrassPatch", x, z, r, 0.1, TURF + 0.02, color)
	end
	local function parasol(x, z, color)
		patch(x, z, 7, C.turfDark)
		flat("ParasolPole", x, z, 0.2, 7, TURF + 7, C.white, true)
		local canopy = flat("Parasol", x, z, 4.2, 0.5, TURF + 7, color)
		canopy.CastShadow = true
		flat("ParasolTop", x, z, 1.8, 0.3, TURF + 7.3, C.white)
		flat("ParasolTable", x, z, 1.7, 0.3, TURF + 2.6, C.white, true)
		for _, s in { -1, 1 } do
			flat("Stool", x + s * 2.6, z, 0.75, 1.5, TURF + 1.5, color:Lerp(C.white, 0.4), true)
		end
	end
	local function flowerBed(x, z, r)
		patch(x, z, r + 2, C.turfDark)
		flat("BedRim", x, z, r + 0.6, 0.6, TURF + 0.45, C.stoneEdge, true)
		flat("BedSoil", x, z, r, 0.6, TURF + 0.55, C.soil)
		kit("GardenBushF", CFrame.new(x, TURF + 0.5, z) * CFrame.Angles(0, rnd:NextNumber(0, math.pi * 2), 0), r / 3.6 * 0.9)
	end
	local function bench(x, z, yaw, y) -- the sitter faces yaw (0 = -Z); iron slat bench on the paths, log bench in the corners
		kit(y and "GardenBenchLog" or "GardenBenchIron", CFrame.new(x, y or TURF, z) * CFrame.Angles(0, yaw, 0), 1, true)
	end
	local parasolColors = { Color3.fromHex("FF6FA8"), Color3.fromHex("FFB43A"), Color3.fromHex("4FC0FF"), Color3.fromHex("A56BFF") }
	for i, s in { -1, 1 } do
		parasol(s * 51, 18, parasolColors[i])
		flowerBed(s * 51, -30, 3.6)
		parasol(s * 30, -54, parasolColors[i + 2])
		flowerBed(s * 60, -54, 3.6)
		bench(s * 11, 14, s * math.pi / 2) -- faces the path
		bench(s * 11, -38, s * math.pi / 2)
		patch(s * 66, 72, 11, C.turfDark)
		patch(s * 22, -16, 6, C.turfLight)
		patch(s * 52, -6 + 12, 5, C.turfLight)
	end
	-- Corner planters get a bench each, facing the plaza.
	for _, c in { Vector3.new(1, 0, 1), Vector3.new(-1, 0, 1), Vector3.new(1, 0, -1), Vector3.new(-1, 0, -1) } do
		local at = c * 77
		bench(at.X, at.Z, math.atan2(c.X, c.Z), 2.15) -- faces the island centre
	end

	world.Parent = workspace

	-- Bright cartoon recipe (vault: Stylized Lighting Recipes), tuned against the kit's painted vertex colours:
	-- warm sun, lifted cool shadows, soft shadow edges, bloom only on Neon, puffy terrain clouds.
	local Lighting = game:GetService("Lighting")
	Lighting.ClockTime = 14.2
	Lighting.GeographicLatitude = 28
	Lighting.Brightness = 2.4
	Lighting.Ambient = Color3.fromRGB(120, 116, 140)
	Lighting.OutdoorAmbient = Color3.fromRGB(150, 150, 172)
	Lighting.ColorShift_Top = Color3.fromRGB(255, 236, 205)
	Lighting.ColorShift_Bottom = Color3.fromRGB(0, 0, 0)
	Lighting.EnvironmentDiffuseScale = 0.35
	Lighting.EnvironmentSpecularScale = 0.25 -- a little shine on the glasses and bottles
	Lighting.ShadowSoftness = 0.35
	Lighting.GlobalShadows = true
	-- Template defaults fight the recipe (two Atmospheres, an extra Bloom, depth of field blur).
	for _, n in { "Atmosphere", "Bloom", "DepthOfField", "SunRays" } do
		local e = Lighting:FindFirstChild(n)
		if e then
			e:Destroy()
		end
	end
	local function fx(class, name, props)
		local e = Lighting:FindFirstChild(name) or Instance.new(class)
		e.Name = name
		for k, v in props do
			(e :: any)[k] = v
		end
		e.Parent = Lighting
	end
	fx("Atmosphere", "PourAtmosphere", { Density = 0.28, Offset = 0.15, Color = Color3.fromRGB(205, 228, 255), Decay = Color3.fromRGB(110, 160, 230), Haze = 0.6, Glare = 0.15 })
	fx("BloomEffect", "PourBloom", { Intensity = 0.35, Size = 20, Threshold = 1.6 })
	fx("ColorCorrectionEffect", "PourGrade", { Brightness = 0.03, Contrast = 0.1, Saturation = 0.1, TintColor = Color3.fromRGB(255, 251, 244) }) -- Saturation was 0.18: it pushed the grass to neon
	fx("SunRaysEffect", "PourSunRays", { Intensity = 0.04, Spread = 0.6 })
	local sky = Lighting:FindFirstChildOfClass("Sky")
	if sky then
		sky.SunAngularSize = 14
		sky.MoonAngularSize = 8
	end
	local clouds = workspace.Terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
	clouds.Cover = 0.55
	clouds.Density = 0.7
	clouds.Color = Color3.fromRGB(255, 255, 255)
	clouds.Parent = workspace.Terrain
	workspace.FallenPartsDestroyHeight = -95
	return world
end
