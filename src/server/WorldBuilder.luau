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

local function label(parent, name, offset, size, text)
	local bb = Instance.new("BillboardGui")
	bb.Name = name
	bb.Size = size
	bb.StudsOffsetWorldSpace = offset
	-- Only the cup and bottle numbers must show through the glass; names and table signs draw normally (no overdraw).
	bb.AlwaysOnTop = name == "Amount" or name == "Left"
	bb.MaxDistance = 55 -- 8 tables x 7 labels: only nearby tables draw theirs
	bb.Parent = parent
	local t = Instance.new("TextLabel")
	t.Name = "Text"
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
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
	local bottle = placeBy("Bottle", "Bottle", top * CFrame.new(x + 1.2 * side, 0, 0.8), lane)
	bottle.Liquid:SetAttribute("MaxH", bottle.Liquid.Size.Y)
	unpack(bottle, lane, { Liquid = "BottleFill", Label = "BottleLabel" })
	label(lane.Bottle, "Left", Vector3.new(0, lane.Bottle.Size.Y / 2 + 1.2, 0), UDim2.fromScale(3.4, 1), "100")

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

	label(seat, "Name", Vector3.new(0, 5.5, 0), UDim2.fromScale(5, 0.9), "")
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

	buildLane(model, cf, 1, C.orange)
	buildLane(model, cf, 2, C.berry)

	-- Overhead seat indicator, hidden when both seats are full.
	local ind = part({ Name = "Indicator", Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1, CanCollide = false, CFrame = cf * CFrame.new(0, 8.5, 0), Parent = model })
	label(ind, "Gui", Vector3.zero, UDim2.fromScale(7, 1.8), "OPEN · SIT")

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
	-- Bands (x0, x1, y0, y1); the first, biggest one keeps the old name "Island".
	for i, b in { { -92, 92, -26, 20 }, { 10, 38, -96, -92 }, { -84, 84, -92, -88 }, { -88, 88, -88, -84 }, { -92, 92, -84, -50 },
		{ -96, 92, -50, -26 }, { -92, 96, 20, 44 }, { -92, 92, 44, 84 }, { -88, 88, 84, 88 }, { -84, 84, 88, 92 }, { -40, -12, 92, 96 } } do
		part({ Name = i == 1 and "Island" or "IslandFloor", Size = Vector3.new(b[2] - b[1], 2, b[4] - b[3]), CFrame = CFrame.new(-(b[1] + b[2]) / 2, -1, (b[3] + b[4]) / 2), Transparency = 1, Parent = world })
	end
	-- Raised edge blocks (x, y, w, d), z -0.7 to 1.9.
	for _, b in { { 81, 81, 16, 16 }, { -81, 81, 16, 16 }, { 81, -81, 16, 16 }, { -81, -81, 16, 16 }, { 87.6, -32, 9, 22 }, { -87.6, 30, 9, 22 }, { 52, 87.6, 22, 9 }, { -56, -87.6, 22, 9 } } do
		part({ Name = "IslandBlockCollider", Size = Vector3.new(b[3], 2.6, b[4]), CFrame = CFrame.new(-b[1], 0.6, b[2]), Transparency = 1, Parent = world })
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
	local palms = { { 81, 1.9, 81 }, { -81, 1.9, 81 }, { 81, 1.9, -81 }, { -81, 1.9, -81 }, { 87.6, 1.9, 30 }, { -87.6, 1.9, -32 }, { -52, 1.9, 87.6 }, { 56, 1.9, -87.6 },
		{ 84, 0, -36 }, { -84, 0, 36 }, { 30, 0, 84 }, { -30, 0, 84 }, { -28, 0, -85 } }
	for _, c in palms do
		deco(prop("PalmTree", CFrame.new(c[1], c[2], c[3]) * CFrame.Angles(0, rnd:NextNumber(0, math.pi * 2), 0)))
	end
	for i, c in { { 86, 4 }, { -86, -12 }, { 86, 62 }, { -86, 60 }, { 86, -58 }, { -86, -72 } } do
		prop(({ "Rock_A", "Rock_B", "Rock_C" })[(i - 1) % 3 + 1], CFrame.new(c[1], -0.3, c[2]) * CFrame.Angles(0, rnd:NextNumber(0, math.pi * 2), 0))
	end
	local sky = Instance.new("Folder")
	sky.Name = "SkyIslands"
	sky.Parent = world
	for _, c in skySpots do
		local kind = c[4] >= 34 and "IslandBlockL" or c[4] >= 28 and "IslandBlockM" or "IslandBlockS"
		prop(kind, CFrame.new(c[1], c[2], c[3]) * CFrame.Angles(0, rnd:NextNumber(0, math.pi * 2), 0)).Parent = sky
	end
	-- Lobby zones from the owner's blueprint (sheet w1, 2026-12-07). North (-Z) = info stage, centre = duel
	-- tables, south (+Z) = spawn plaza with the juice statue, then the chair showcase at the south edge.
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
	-- Juice statue: the landmark, east of the spawn. The meshes are decoration; one cylinder collider for the plinth.
	local STATUE = Vector3.new(11, 0.3, 42)
	deco(prop("JuiceStatue", CFrame.new(STATUE) * CFrame.Angles(0, math.rad(-30), 0)))
	part({ Name = "StatueCollider", Shape = Enum.PartType.Cylinder, Size = Vector3.new(14, 9, 9), CFrame = CFrame.new(STATUE + Vector3.new(0, 7, 0)) * CFrame.Angles(0, 0, math.pi / 2), Transparency = 1, CanQuery = false, Parent = props })
	part({ Name = "StatuePlinthCollider", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.8, 12.4, 12.4), CFrame = CFrame.new(STATUE + Vector3.new(0, 0.9, 0)) * CFrame.Angles(0, 0, math.pi / 2), Transparency = 1, CanQuery = false, Parent = props })
	-- South flanks (x 40..86, z 40..86) were bare grass: a hedge run, a palm and rock clusters on each side.
	for _, s in { -1, 1 } do
		for x = 46, 70, 8 do
			deco(prop("Hedge", CFrame.new(s * x, 0, 62)))
		end
		deco(prop("PalmTree", CFrame.new(s * 64, 0, 74) * CFrame.Angles(0, rnd:NextNumber(0, math.pi * 2), 0)))
		prop("Rock_A", CFrame.new(s * 52, -0.3, 47) * CFrame.Angles(0, rnd:NextNumber(0, math.pi * 2), 0))
		prop("Rock_C", CFrame.new(s * 56, -0.3, 50) * CFrame.Angles(0, rnd:NextNumber(0, math.pi * 2), 0))
		prop("Rock_B", CFrame.new(s * 76, -0.3, 74) * CFrame.Angles(0, rnd:NextNumber(0, math.pi * 2), 0))
	end
	for _, c in { { -24, 47, "Rock_B" }, { 26, 52, "Rock_A" }, { -30, 40, "Rock_C" } } do
		prop(c[3], CFrame.new(c[1], -0.3, c[2]) * CFrame.Angles(0, rnd:NextNumber(0, math.pi * 2), 0))
	end

	-- Low hedges frame the duel zone: north of the back row and south of the front row, clear of the path and plaza.
	for _, z in { -44, 32 } do
		local x0 = z < 0 and 14 or 26
		for x = x0, 78, 8 do
			for _, s in { -1, 1 } do
				deco(prop("Hedge", CFrame.new(s * x, 0, z)))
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
	-- Warm light in the two hanging lanterns.
	for _, s in { -1, 1 } do
		local lp = part({ Name = "LanternLight", Size = Vector3.new(0.2, 0.2, 0.2), CFrame = CFrame.new(arc(17, s * 65.2, 7.4)), Transparency = 1, CanCollide = false, CanQuery = false, Parent = show })
		local pl = Instance.new("PointLight")
		pl.Range = 12
		pl.Brightness = 1
		pl.Color = Color3.fromRGB(255, 214, 150)
		pl.Parent = lp
		deco(prop("Planter", CFrame.new(arc(13.5, s * 72, 0)))).Parent = show
	end
	local chairs = {
		{ "Chair_Throne", "THRONE", "FFC93C", 4, 1 },
		{ "Chair_Gamer", "GAMER", "3FA9F5", 4.5, 1.5 },
		{ "Chair_Candy", "CANDY", "FF7EB6", 5, 2 },
		{ "Chair_Lava", "LAVA", "FF9A1F", 4.5, 1.5 },
		{ "Chair_Cloud", "CLOUD", "8FD3FF", 4, 1 },
	}
	for i, c in chairs do
		local col = Color3.fromHex(c[3])
		local dia, h = c[4], c[5]
		local pos = arc(14, (3 - i) * 24, 1) -- on the stage top; first chair on the viewer's left
		local top = pos + Vector3.new(0, h, 0)
		local face = Vector3.new(C0.X, top.Y, C0.Z)
		part({ Name = "Pedestal", Shape = Enum.PartType.Cylinder, Size = Vector3.new(h, dia, dia), CFrame = CFrame.new(pos + Vector3.new(0, h / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = col, Parent = show })
		local rim = part({ Name = "PedestalRim", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.14, dia + 0.25, dia + 0.25), CFrame = CFrame.new(top - Vector3.new(0, 0.07, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = col:Lerp(Color3.new(1, 1, 1), 0.45), Material = Enum.Material.Neon, CanCollide = false, CanQuery = false, Parent = show })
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

	-- Info stage at the north end of the path (z -74, pushed out to the fence): raised stone (top 1 stud), a step, pink carpet, banners and planters.
	-- Centre block holds the how-to board; the east wing is kept free for the runtime leaderboard board.
	local ST = 1
	part({ Name = "Stage", Size = Vector3.new(40, ST, 20), CFrame = CFrame.new(0, ST / 2, -74), Color = C.stoneDark, Parent = world })
	for _, s in { -1, 1 } do
		part({ Name = "StageWing", Size = Vector3.new(30, ST, 14), CFrame = CFrame.new(s * 35, ST / 2, -71), Color = C.stoneDark, Parent = world })
	end
	part({ Name = "StageTrim", Size = Vector3.new(100.4, 0.2, 0.6), CFrame = CFrame.new(0, ST - 0.08, -63.9), Color = C.stoneEdge, CanCollide = false, CanQuery = false, Parent = world })
	part({ Name = "StageStep", Size = Vector3.new(12, 0.5, 2), CFrame = CFrame.new(0, 0.25, -63), Color = C.stoneEdge, Parent = world })
	part({ Name = "StageCarpet", Size = Vector3.new(9, 0.06, 8), CFrame = CFrame.new(0, ST + 0.03, -68), Color = C.pink, CanQuery = false, Parent = world })
	for _, s in { -1, 1 } do
		deco(prop("Banner", CFrame.new(s * 17, ST, -74)))
		deco(prop("Planter", CFrame.new(s * 17, ST, -66.5)))
	end
	-- West wing: planters and a banner, mirroring the leaderboard's weight on the east.
	for _, x in { -27, -43 } do
		deco(prop("Planter", CFrame.new(x, ST, -68)))
	end
	deco(prop("Planter", CFrame.new(44, ST, -68))) -- east wing end, past the leaderboard
	deco(prop("Banner", CFrame.new(-35, ST, -74)))
	-- Free spot for the leaderboard board (LeaderboardService builds an 18 x 13 board centred on this part's CFrame,
	-- front face = LookVector, toward the spawn side). Two wooden posts behind it carry it; its bottom edge clears the stage by 1.5.
	local LB = CFrame.lookAt(Vector3.new(30, ST + 8, -71), Vector3.new(30, ST + 8, 40))
	part({ Name = "LeaderboardSpot", Size = Vector3.new(18, 13, 0.6), CFrame = LB, Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, Parent = world })
	for _, s in { -1, 1 } do
		part({ Name = "LeaderboardPost", Size = Vector3.new(0.9, 14.5, 0.9), CFrame = CFrame.new(30 + s * 8.4, ST + 7.25, -71.8), Color = C.oakDark, Parent = world })
	end

	-- How-to board on the stage, straight ahead of the spawn.
	local board = prop("Leaderboard", CFrame.lookAt(Vector3.new(0, ST, -72), Vector3.new(0, ST, 40)))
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
	local frame = Instance.new("Frame")
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Size = UDim2.fromScale(1, 1)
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
	-- Header plate: dark text straight on the gold, no heavy stroke (the old stroke made it look squished).
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.PixelsPerStud = 50
	g.LightInfluence = 0
	g.Parent = board.Header
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = Enum.Font.LuckiestGuy
	t.TextScaled = true
	t.Text = "HOW TO PLAY"
	t.TextColor3 = C.ink
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0.2, 0)
	pad.PaddingBottom = UDim.new(0.12, 0)
	pad.PaddingLeft = UDim.new(0.1, 0)
	pad.PaddingRight = UDim.new(0.1, 0)
	pad.Parent = t
	t.Parent = g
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
	spawn.Duration = 0
	spawn.Neutral = true
	spawn.Parent = world
	local decal = spawn:FindFirstChildOfClass("Decal")
	if decal then
		decal:Destroy()
	end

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
	fx("ColorCorrectionEffect", "PourGrade", { Brightness = 0.03, Contrast = 0.1, Saturation = 0.18, TintColor = Color3.fromRGB(255, 251, 244) })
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
