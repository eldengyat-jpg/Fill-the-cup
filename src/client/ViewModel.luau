-- First-person pour view (docs/core-loop-plan.md v3): camera in your head, glass in the left hand,
-- bottle in the right. Hold Pour: the bottle tips and a stream fills the glass. Hold Pour Back: the
-- glass tips and juice runs back into the bottle.
-- Client-only. Parts live in a local folder and nothing replicates, so the player beside you never
-- sees your draft. The kit glass and bottle come from ReplicatedStorage.PoLModels.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")

local Models = ReplicatedStorage:WaitForChild("PoLModels")
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style"))
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local VM = {}

local FOV = 62
local ENTER_TIME, EXIT_TIME = 0.45, 0.35
local FOLLOW = 16 -- pose smoothing (1/s)

-- Held props and arms are drawn at K scale: the kit bottle stands near eye height at the table.
local K = 0.72
local function S(x, y, z)
	return CFrame.new(x * K, y * K, z * K)
end
-- Everything is posed in a level hold frame resting on the table at your lane (set in VM.enter).
-- Glass poses are the glass's bottom centre; bottle poses are its grip (README: grip = Bottle.Position - 0.475).
-- The v6 kit glass (2.0 tall) and bottle (2.55 to the spout) are bigger on the table; in hand they are drawn at the
-- old kit size (glass 1.48, bottle 2.0) so the tuned poses below still line up.
local GK, BK = K * 1.48 / 2.0, K * 2.0 / 2.55
local GLASS_R, GLASS_H = 0.70 * GK, 2.0 * GK -- rim radius and height of the kit glass, as drawn
local SPOUT = 1.75 * BK -- grip to spout along the bottle's up axis, as drawn
local GLASS_IDLE = S(-0.45, 0, 0)
local BOTTLE_IDLE = S(0.95, 0.75, 0.15)
-- Tipped 110 degrees toward the glass, spout just above the rim.
local BOTTLE_POUR = S(0.95, 2.3, 0) * CFrame.Angles(0, 0, math.rad(110))
-- Pour back: bottle stands on the tabletop (grip 0.62 above its base, hold frame LIFT above the table)
-- under the glass's right rim; the glass lifts and rolls 100 degrees about that rim, above the spout.
local BOTTLE_BACK = S(0.32, 0.2, 0.05)
local GLASS_BACK = S(0.2, 1.8, 0) * CFrame.Angles(0, 0, math.rad(-100)) * CFrame.new(-GLASS_R, -GLASS_H, 0)
local AWAY = CFrame.new(0, -1.2, 1.8) -- props slide in from (and out to) here: below the table edge, toward you
local LIFT = 0.3 -- held just above the tabletop

local st = nil -- live state while the view is up

local function noCollide(p)
	if p.Material == Enum.Material.Glass then
		p.Material = Enum.Material.SmoothPlastic -- Glass refraction reads as warped this close to the camera
	end
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
end

-- Clone a kit model and keep each part's offset from `frameOf(model)`.
local function rig(name, frameOf, folder, k)
	local m = Models[name]:Clone()
	local base = frameOf(m)
	local parts = {}
	for _, p in m:GetChildren() do
		if p:IsA("BasePart") then
			noCollide(p)
			local rel = base:ToObjectSpace(p.CFrame)
			p.Size *= k
			parts[p.Name] = { part = p, rel = rel.Rotation + rel.Position * k, size = p.Size }
		end
	end
	m.Parent = folder
	return parts
end

local function cylinder(color, folder, width)
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Cylinder
	p.Size = Vector3.new(1, width, width)
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	noCollide(p)
	p.Parent = folder
	return p
end

-- Stretch a cylinder (its length runs along X) between two world points.
local function span(p, a, b, width)
	local d = b - a
	local len = d.Magnitude
	if len < 1e-3 then
		p.Transparency = 1
		return
	end
	p.Size = Vector3.new(len, width, width)
	p.CFrame = CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.rad(90), 0)
end

-- Your own avatar's arms (R15, or R6 as one part). The clone keeps the Humanoid, Shirt and BodyColors
-- so classic clothing and skin tone still apply; everything else is dropped.
local KEEP = {
	RightHand = { "Right", "hand" }, RightLowerArm = { "Right", "lower" }, RightUpperArm = { "Right", "upper" },
	LeftHand = { "Left", "hand" }, LeftLowerArm = { "Left", "lower" }, LeftUpperArm = { "Left", "upper" },
	["Right Arm"] = { "Right", "whole" }, ["Left Arm"] = { "Left", "whole" },
}
local function makeArms(char, folder)
	local arms = { Right = {}, Left = {} }
	if not char then
		return arms
	end
	local was = char.Archivable
	char.Archivable = true
	local ok, rig = pcall(char.Clone, char)
	char.Archivable = was
	if not ok or not rig then
		return arms
	end
	for _, d in rig:GetChildren() do
		local k = d:IsA("BasePart") and KEEP[d.Name]
		if k then
			for _, j in d:GetDescendants() do
				if j:IsA("JointInstance") or j:IsA("WeldConstraint") then
					j:Destroy()
				end
			end
			noCollide(d)
			d.Size *= K
			d.Massless = true
			d.LocalTransparencyModifier = 0
			arms[k[1]][k[2]] = d
		elseif d:IsA("Humanoid") then
			d.EvaluateStateMachine = false
			d.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		elseif not (d:IsA("Shirt") or d:IsA("BodyColors")) then
			d:Destroy()
		end
	end
	rig.Name = "Arms"
	rig.Parent = folder
	return arms
end

-- Arms are posed from the final eye frame, not the live camera: the camera flies in from the table
-- view during the entrance, and shoulders tied to it whipped the arms across the screen.
local armRef = CFrame.new()

-- Lay a limb along `dir` from `from` (its +Y toward the shoulder) at its own length; returns the far end.
local function limb(p, from, dir)
	local x = dir:Cross(armRef.LookVector)
	x = x.Magnitude > 1e-3 and x.Unit or armRef.RightVector
	p.CFrame = CFrame.fromMatrix(from + dir * (p.Size.Y / 2), x, dir, x:Cross(dir))
	return from + dir * p.Size.Y
end

local function poseArm(arm, grip, elbow, shoulder)
	if arm.hand and arm.lower and arm.upper then
		local d = (elbow - grip).Unit
		local wrist = limb(arm.hand, grip - d * arm.hand.Size.Y * 0.3, d)
		local el = limb(arm.lower, wrist, (elbow - wrist).Unit)
		limb(arm.upper, el, (shoulder - el).Unit)
	elseif arm.whole then
		limb(arm.whole, grip - (shoulder - grip).Unit * 0.3, (shoulder - grip).Unit)
	end
end

local function setLocalHidden(model, hidden, except)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and not (except and except(d)) then
			d.LocalTransparencyModifier = hidden and 1 or 0
		end
	end
end

-- Eye just above your head, looking past the held props so they sit in the lower half of the screen.
local function eyeFrame(base)
	local char = player.Character
	local head = char and char:FindFirstChild("Head")
	local eye = (head and head.Position or base.Position + Vector3.new(0, 2, 3)) + Vector3.new(0, 0.6, 0)
	return CFrame.lookAt(eye, base.Position + base.LookVector * 2.2)
end

-- Readout drawn on a held prop: a big number with a small caption under it. Always on top, so the
-- glass and stream never hide it. Fades with `vis` (0..1).
local SUB_FONT = Enum.Font.BuilderSansExtraBold
local function readout(folder, numColor, caption)
	local anchor = Instance.new("Part")
	anchor.Transparency = 1
	anchor.Size = Vector3.one * 0.1
	noCollide(anchor)
	anchor.Parent = folder
	local bb = Instance.new("BillboardGui")
	bb.Adornee = anchor
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.Size = UDim2.fromOffset(170, 78)
	bb.Parent = folder
	local num = Style.label(bb, {
		Size = UDim2.new(1, 0, 0, 52),
		TextScaled = false,
		TextSize = 46,
		TextColor3 = numColor,
	}, { font = Enum.Font.LuckiestGuy, stroke = 4 })
	local cap = Style.label(bb, {
		Position = UDim2.new(0, 0, 0, 50),
		Size = UDim2.new(1, 0, 0, 22),
		TextScaled = false,
		TextSize = 18,
		Text = caption,
		TextColor3 = Style.MID,
	}, { font = SUB_FONT, stroke = 2.5 })
	local strokes = { num:FindFirstChildOfClass("UIStroke"), cap:FindFirstChildOfClass("UIStroke") }
	return { anchor = anchor, num = num, cap = cap, strokes = strokes, vis = 0, shown = nil }
end
local function setReadout(r, pos, text, target, dt)
	r.anchor.Position = pos
	if r.shown ~= text then
		r.shown = text
		r.num.Text = text
	end
	if r.vis == target and r.applied then
		return -- settled: no per-frame billboard text writes
	end
	r.applied = true
	r.vis += (target - r.vis) * (1 - math.exp(-14 * dt))
	if math.abs(target - r.vis) < 0.01 then
		r.vis = target
	end
	local tr = 1 - r.vis
	r.num.TextTransparency = tr
	r.cap.TextTransparency = tr
	for _, k in r.strokes do
		k.Transparency = tr
	end
end

local function liquidFrame(base, l, frac)
	local h = math.max(0.02, l.full * math.clamp(frac, 0, 1))
	return base * l.rel * CFrame.new(0, h / 2, 0), h
end

local function render(dt)
	local s = st
	if not s then
		return
	end
	local frac, bottleFrac, mode, color = s.get()
	local t = os.clock() - s.t0
	-- Entrance / exit progress (0 = away, 1 = in hand).
	local a
	if s.exiting then
		a = 1 - math.clamp((os.clock() - s.exitT0) / EXIT_TIME, 0, 1)
		a = a * a
	else
		a = math.clamp(t / ENTER_TIME, 0, 1)
		a = 1 - (1 - a) * (1 - a)
	end

	-- Camera: ease from where it was into the eyes; tiny breathing sway.
	local eye = s.eye
	if not GuiService.ReducedMotionEnabled then
		eye *= CFrame.Angles(math.sin(t * 1.6) * 0.004, math.sin(t * 1.1) * 0.004, 0)
	end
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = s.fov0 + (FOV - s.fov0) * a
	camera.CFrame = s.from:Lerp(eye, a)
	local hold = s.base * AWAY:Lerp(CFrame.new(), a)

	-- Pose targets. Pour Back wins when both are held (same as Rules.stepDraft).
	local gT, bT = GLASS_IDLE, BOTTLE_IDLE
	if mode == "back" then
		gT, bT = GLASS_BACK, BOTTLE_BACK
	elseif mode == "pour" then
		bT = BOTTLE_POUR
	end
	local k = 1 - math.exp(-FOLLOW * dt)
	s.glass = s.glass:Lerp(gT, k)
	s.bottle = s.bottle:Lerp(bT, k)
	local g = hold * s.glass
	local b = hold * s.bottle

	-- Glass and its liquid (scaled on Y from a fixed base, like the world cup).
	for _, e in s.glassParts do
		if e.part.Name ~= "Liquid" then
			e.part.CFrame = g * e.rel
		end
	end
	local gl = s.glassLiquid
	local lcf, lh = liquidFrame(g, gl, frac)
	gl.part.Size = Vector3.new(gl.size.X, lh, gl.size.Z)
	gl.part.CFrame = lcf
	gl.part.Color = color
	gl.part.Transparency = frac <= 0.001 and 1 or 0

	for _, e in s.bottleParts do
		if e.part.Name ~= "Liquid" then
			e.part.CFrame = b * e.rel
		end
	end
	local bl = s.bottleLiquid
	local bcf, bh = liquidFrame(b, bl, bottleFrac)
	bl.part.Size = Vector3.new(bl.size.X, bh, bl.size.Z)
	bl.part.CFrame = bcf
	bl.part.Color = color
	bl.part.Transparency = bottleFrac <= 0.001 and 1 or 0

	-- Arms: right hand grips the bottle, left the glass; elbows and shoulders sit below and outside the screen.
	-- They stay hidden until the camera has nearly reached the eyes (and hide again early on exit).
	local cam = s.eye
	armRef = cam
	local armsOn = a > 0.7
	if armsOn ~= s.armsOn then
		s.armsOn = armsOn
		for _, side in s.arms do
			for _, p in side do
				p.LocalTransparencyModifier = armsOn and 0 or 1
			end
		end
	end
	poseArm(s.arms.Right, (b * S(0.62, 0.05, 0)).Position, (cam * CFrame.new(1.8, -2.2, -1.8)).Position, (cam * CFrame.new(2.4, -2.8, 0.5)).Position)
	poseArm(s.arms.Left, (g * S(-0.6, 0.6, 0)).Position, (cam * CFrame.new(-1.8, -2.2, -1.8)).Position, (cam * CFrame.new(-2.4, -2.8, 0.5)).Position)

	-- Stream: bottle spout down into the glass, or glass rim down into the bottle.
	local up = Vector3.yAxis
	local from, to
	if mode == "pour" and bottleFrac > 0.001 and b.UpVector:Dot(up) < -0.2 then
		from = (b * CFrame.new(0, SPOUT, 0)).Position
		to = lcf.Position + lcf.UpVector * (lh / 2)
	elseif mode == "back" and frac > 0.001 and g.UpVector:Dot(up) < 0.1 then
		from = (g * CFrame.new(GLASS_R, GLASS_H, 0)).Position
		to = (b * CFrame.new(0, SPOUT, 0)).Position
	end
	if from and a > 0.95 then
		span(s.stream, from, to, 0.13 * K)
		s.stream.Color = color
		s.stream.Transparency = 0
		s.splashAt.WorldPosition = to
		s.splash.Color = ColorSequence.new(color)
		s.splash.Enabled = true
	else
		s.stream.Transparency = 1
		s.splash.Enabled = false
	end

	-- Readouts (Config.BOTTLE is 100, so units are percent): the cup's % while a pour is held,
	-- then what is left in the bottle once you let go.
	local live = a > 0.9 and not s.exiting
	local holding = live and mode ~= "idle"
	-- The cup number stays where the cup rests, so it doesn't ride up the screen while the glass tips back.
	setReadout(s.cupTag, (hold * GLASS_IDLE * CFrame.new(0, GLASS_H * 0.5, 0)).Position, math.floor(frac * 100 + 1e-6) .. "%", holding and 1 or 0, dt)
	setReadout(s.bottleTag, (b * CFrame.new(0, 0.2 * K, 0)).Position, math.floor(bottleFrac * 100 + 0.5) .. "%", (live and not holding) and 1 or 0, dt)

	if s.exiting and a <= 0 then
		VM.stop()
		if s.onDone then
			s.onDone()
		end
	end
end

-- opts: seat (the Seat part), lane (Folder: world cup/bottle get hidden locally),
-- get() -> glassFrac, bottleFrac, mode ("idle" | "pour" | "back"), Color3
function VM.enter(opts)
	if st then
		VM.stop()
	end
	local folder = Instance.new("Folder")
	folder.Name = "PourView"
	local char = player.Character
	local glassParts = rig("Glass", function(m)
		local p = m.Glass
		return p.CFrame * CFrame.new(0, -p.Size.Y / 2, 0)
	end, folder, GK)
	local bottleParts = rig("Bottle", function(m)
		return m.Bottle.CFrame * CFrame.new(0, -0.475, 0)
	end, folder, BK)
	local function liquid(e)
		-- rel to the liquid's base, not its centre
		return { part = e.part, size = e.size, full = e.size.Y, rel = e.rel * CFrame.new(0, -e.size.Y / 2, 0) }
	end
	local stream = cylinder(Color3.new(1, 1, 1), folder, 0.13 * K)
	stream.Transparency = 1
	local holder = Instance.new("Part")
	holder.Transparency = 1
	holder.Size = Vector3.one * 0.1
	noCollide(holder)
	holder.Parent = folder
	local splashAt = Instance.new("Attachment")
	splashAt.Parent = holder
	local splash = Instance.new("ParticleEmitter")
	splash.Enabled = false
	splash.Rate = 45
	splash.Lifetime = NumberRange.new(0.2, 0.35)
	splash.Speed = NumberRange.new(2, 4)
	splash.SpreadAngle = Vector2.new(60, 60)
	splash.Acceleration = Vector3.new(0, -25, 0)
	splash.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.09), NumberSequenceKeypoint.new(1, 0.03) })
	splash.EmissionDirection = Enum.NormalId.Top
	splash.Parent = splashAt

	-- Hold frame: level, facing away from you, on the tabletop where your world cup stands.
	local look = (opts.seat.CFrame.LookVector * Vector3.new(1, 0, 1)).Unit
	local cup = opts.lane:FindFirstChild("Cup")
	local spot = cup and (cup.Position - Vector3.new(0, cup.Size.Y / 2 - LIFT, 0)) or (opts.seat.Position + look * 3.5 + Vector3.new(0, 1.7, 0))
	local base = CFrame.lookAt(spot, spot + look)
	st = {
		get = opts.get,
		onDone = nil,
		folder = folder,
		lane = opts.lane,
		t0 = os.clock(),
		from = camera.CFrame,
		fov0 = camera.FieldOfView,
		base = base,
		eye = eyeFrame(base),
		glass = GLASS_IDLE,
		bottle = BOTTLE_IDLE,
		glassParts = glassParts,
		bottleParts = bottleParts,
		glassLiquid = liquid(glassParts.Liquid),
		bottleLiquid = liquid(bottleParts.Liquid),
		arms = makeArms(char, folder),
		stream = stream,
		splashAt = splashAt,
		splash = splash,
		cupTag = readout(folder, Style.WHITE, "IN YOUR CUP"),
		bottleTag = readout(folder, Style.GOLD, "LEFT IN BOTTLE"),
	}
	folder.Parent = workspace
	if char then
		setLocalHidden(char, true)
	end
	-- The world cup and bottle in my lane are stand-ins while the hands hold the real ones.
	setLocalHidden(opts.lane, true, function(p)
		return p.Name == "LaneStrip" or p:FindFirstAncestor("Chair") ~= nil
	end)
	RunService:BindToRenderStep("PourView", Enum.RenderPriority.Camera.Value + 1, render)
end

-- Put the glass and bottle down and slide the hands away, then call onDone (camera handoff).
function VM.exit(onDone)
	if not st or st.exiting then
		return
	end
	st.exiting = true
	st.exitT0 = os.clock()
	st.onDone = onDone
end

-- Tear down at once (left the table, died).
function VM.stop()
	local s = st
	if not s then
		return
	end
	st = nil
	RunService:UnbindFromRenderStep("PourView")
	s.folder:Destroy()
	camera.FieldOfView = s.fov0
	local char = player.Character
	if char then
		setLocalHidden(char, false)
	end
	if s.lane and s.lane.Parent then
		setLocalHidden(s.lane, false)
	end
end

function VM.active()
	return st ~= nil
end

function VM.exiting()
	return st ~= nil and st.exiting == true
end

return VM
