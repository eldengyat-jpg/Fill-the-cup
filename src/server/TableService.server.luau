-- Pour or Lose! table and match server. Owns seats, pours, settlement, payouts.
-- Drafts and pending pours never leave this script until the reveal.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")
local MarketplaceService = game:GetService("MarketplaceService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Rules = require(Shared:WaitForChild("Rules"))
local Catalog = require(Shared:WaitForChild("Catalog"))
local PlayerData = require(ServerScriptService.Server.PlayerData)
local Meta = require(ServerScriptService.Server.Meta)

if not workspace:FindFirstChild("PourWorld") then
	require(ServerScriptService.Server.WorldBuilder)()
end

local net = ReplicatedStorage:FindFirstChild("PourNet") or Instance.new("Folder")
net.Name = "PourNet"
net.Parent = ReplicatedStorage
local function remote(name)
	local r = net:FindFirstChild(name) or Instance.new("RemoteEvent")
	r.Name = name
	r.Parent = net
	return r
end
local ToServer = remote("ToServer")
local ToClient = remote("ToClient")

-- lihfolk-ignore: paid-random-no-policy (rng drives the free bot and prize roll; the only purchase here, Streak Saver, is not random)
local rng = Random.new()
local function now()
	return workspace:GetServerTimeNow()
end

----------------------------------------------------------------- economy (saved by PlayerData)
local function addCoins(player, n)
	PlayerData.update(player, function(p)
		p.coins += n
	end)
end

-- Human-match streaks: wins add, losses reset. Bot practice never touches these.
-- A lost streak is kept in lostStreak so the Streak Saver can restore it.
local function loseStreak(p)
	if p.streak > 0 then
		p.lostStreak = p.streak -- a loss at streak 0 must not wipe a pending Streak Saver offer
	end
	p.streak = 0
end
-- Anti-farming: the same two players get full credit for at most PAIR_LIMIT matches per hour; after that the match is
-- just for fun (no prize, wins, streak or leaderboard). Stops two accounts trading wins on rematch.
local PAIR_LIMIT, PAIR_WINDOW = 3, 3600
local pairLog: { [string]: { n: number, t0: number } } = {}
local function pairCredited(a, b)
	local k = math.min(a.UserId, b.UserId) .. ":" .. math.max(a.UserId, b.UserId)
	local e = pairLog[k]
	if not e or os.clock() - e.t0 > PAIR_WINDOW then
		e = { n = 0, t0 = os.clock() }
		pairLog[k] = e
	end
	e.n += 1
	return e.n <= PAIR_LIMIT
end

local function recordHumanResult(winner, loser)
	PlayerData.update(winner, function(p)
		p.wins += 1
		p.streak += 1
		p.bestStreak = math.max(p.bestStreak, p.streak)
	end)
	PlayerData.update(loser, loseStreak)
	local p = PlayerData.get(winner)
	if p then
		Meta.badge(winner, "firstWin")
		for _, n in { 3, 5, 10 } do
			if p.streak >= n then
				Meta.badge(winner, "streak" .. n)
			end
		end
	end
	Meta.postScores(winner)
	Meta.postScores(loser)
end

-- What the results screen shows about a player's streak (sent privately).
local function streakInfo(player)
	local p = PlayerData.get(player)
	if not p then
		return nil
	end
	return {
		op = "streak",
		streak = p.streak,
		lost = p.lostStreak or 0,
		-- Only offer the Streak Saver when the profile can actually save the restore.
		canSave = (p.lostStreak or 0) >= Config.STREAK_SAVER_MIN and p.streak == 0 and PlayerData.ready(player),
	}
end

-- Bot wins pay a little, capped per UTC day.
local function botPrize(player)
	local prize = 0
	PlayerData.update(player, function(p)
		local day = PlayerData.utcDay()
		if p.botDay ~= day then
			p.botDay, p.botEarned = day, 0
		end
		prize = math.max(0, math.min(Config.BOT_WIN_COINS, Config.BOT_DAILY_CAP - p.botEarned))
		p.botEarned += prize
	end)
	return prize
end

local function drinkOf(o)
	local p = typeof(o) == "Instance" and PlayerData.get(o)
	return p and p.equipped.drink or "water"
end

----------------------------------------------------------------- tables
type Occ = Player | string | nil -- Player, "BOT" or nil

local tables = {}
local seatOf: { [Player]: { t: any, idx: number } } = {}
local invitedAt: { [Player]: number } = {} -- last real invite, so a LaunchData join can be checked
local matchCounter = 0

local function occName(o)
	if o == "BOT" then
		return "Practice Bot"
	elseif o then
		return (o :: Player).DisplayName
	end
	return nil
end

local function humans(t)
	local n = 0
	for i = 1, 2 do
		if typeof(t.occ[i]) == "Instance" then
			n += 1
		end
	end
	return n
end

local function snapshot(t, extra)
	local m = t.match
	local s = {
		id = t.id,
		phase = t.phase,
		matchId = t.matchId,
		practice = t.practice,
		names = { occName(t.occ[1]) or false, occName(t.occ[2]) or false },
		userIds = {
			typeof(t.occ[1]) == "Instance" and t.occ[1].UserId or false,
			typeof(t.occ[2]) == "Instance" and t.occ[2].UserId or false,
		},
		round = m and m.round or 0,
		-- Last round played: Rules.settle advances m.round after a reveal unless that reveal ended the match.
		played = m and (m.ended and m.round or m.round - 1) or 0,
		token = t.roundToken or 0, -- clients echo this with draft/lock
		score = m and { m.score[1], m.score[2] } or { 0, 0 },
		bottle = t.publicBottle or { Config.BOTTLE, Config.BOTTLE },
		locks = { t.locks[1], t.locks[2] },
		deadline = t.deadline,
		lastCall = t.lastCall,
		rematch = { t.rematch[1], t.rematch[2] },
		prizeTier = t.prizeTier or false, -- credited human matches: rolled at start, paid to the winner
		readyAt = t.phase == "Ready" and t.readyAt or false,
		forFun = m ~= nil and not t.practice and not t.credited, -- same pair too often this hour: no prize
		drinks = { drinkOf(t.occ[1]), drinkOf(t.occ[2]) },
	}
	if extra then
		for k, v in extra do
			s[k] = v
		end
	end
	return s
end

-- Chair skins: each seated human's chair shows their equipped skin; empty seats and bots show the
-- table's own default chair. Idempotent (Skin attribute), so it runs on every broadcast.
local Models = ReplicatedStorage:WaitForChild("PoLModels")
local function syncSkins(t)
	for i = 1, 2 do
		local chair = t.seats[i].Parent
		local o = t.occ[i]
		local p = typeof(o) == "Instance" and PlayerData.get(o)
		local id = p and p.equipped.chair or "default"
		local c = Catalog.chairById[id]
		if not (c and p and p.chairs[id]) then
			c = Catalog.chairById.default
		end
		if chair:GetAttribute("Skin") ~= c.id then
			chair:SetAttribute("Skin", c.id)
			local old = chair:FindFirstChild("Skin")
			if old then
				old:Destroy()
			end
			local base = chair:FindFirstChild("Chair_Default")
			local src = Models:FindFirstChild(c.model)
			local show = c.id ~= "default" and base and src
			if base then
				base.Transparency = show and 1 or 0
			end
			if show then
				-- Base part sits where PoLModels.Chair_Default's part sits relative to the model origin.
				local origin = base.CFrame * Models.Chair_Default.Chair_Default.CFrame:Inverse()
				local skin = src:Clone()
				skin.Name = "Skin"
				skin:PivotTo(origin)
				skin.Parent = chair
			end
		end
	end
end

local function broadcast(t, extra)
	-- A chair skin error (e.g. a missing model) must never stop the snapshot, or the table freezes.
	local ok, err = pcall(syncSkins, t)
	if not ok then
		warn("[TableService] chair skins at table " .. tostring(t.id) .. ": " .. tostring(err))
	end
	t.lastSnap = snapshot(t, extra)
	ToClient:FireAllClients("table", t.lastSnap)
end

local function private(player, data)
	if typeof(player) == "Instance" and player.Parent then
		ToClient:FireClient(player, "private", data)
	end
end

local function setPrompts(t)
	local open = t.phase == "Idle" or t.phase == "Waiting"
	for i = 1, 2 do
		t.seats[i].SitPrompt.Enabled = open and t.occ[i] == nil
	end
end

----------------------------------------------------------------- abilities
-- What player i can arm this round. Charges come from purchases; practice gives one demo
-- Juice Steal per match that never touches inventory. Feature switches gate use, not ownership.
local function abilitiesFor(t, i)
	local o = t.occ[i]
	if typeof(o) ~= "Instance" then
		return { perfect = 0, steal = 0, demo = false }
	end
	if t.practice then
		local demo = Config.FEATURES.juiceSteal and t.demoSteal ~= nil and t.demoSteal[i] == true
		return { perfect = 0, steal = demo and 1 or 0, demo = demo }
	end
	local p = PlayerData.get(o)
	local c = p and p.charges or { perfect = 0, steal = 0 }
	return {
		perfect = Config.FEATURES.perfectPour and c.perfect or 0,
		steal = Config.FEATURES.juiceSteal and c.steal or 0,
		demo = false,
	}
end

local function canArmAny(t, i)
	local a = abilitiesFor(t, i)
	return a.perfect > 0 or a.steal > 0
end

local function sendAbilities(t, i)
	local a = abilitiesFor(t, i)
	local armed = t.armed and t.armed[i] or {}
	private(t.occ[i], {
		op = "abilities",
		perfect = a.perfect,
		steal = a.steal,
		demo = a.demo,
		armedPerfect = armed.perfect == true,
		armedSteal = armed.steal == true,
		practice = t.practice == true,
		-- Buying is offered only when the charge could be used and saved: feature on, real profile, not practice.
		buyPerfect = Config.FEATURES.perfectPour and not t.practice and PlayerData.durable(t.occ[i]),
		buySteal = Config.FEATURES.juiceSteal and not t.practice and PlayerData.durable(t.occ[i]),
	})
end

----------------------------------------------------------------- bot rig
local BOT_SKIN, BOT_SHIRT, BOT_PANTS = Color3.fromHex("F2C9A0"), Color3.fromHex("5FB7E8"), Color3.fromHex("3B4A6B")

-- Old block dummy: fallback if the R15 rig cannot be built.
local function blockBot(seat)
	local m = Instance.new("Model")
	local function p(name, size, off, color)
		local b = Instance.new("Part")
		b.Name = name
		b.Anchored = true
		b.CanCollide = false
		b.Size = size
		b.Color = color
		b.CFrame = seat.CFrame * off
		b.Parent = m
		return b
	end
	p("Torso", Vector3.new(2, 2, 1), CFrame.new(0, 1.5, 0.3), BOT_SHIRT)
	local head = p("Head", Vector3.new(1.2, 1.2, 1.2), CFrame.new(0, 3.1, 0.3), BOT_SKIN)
	p("LArm", Vector3.new(1, 2, 1), CFrame.new(-1.5, 1.5, 0.3), BOT_SKIN)
	p("RArm", Vector3.new(1, 2, 1), CFrame.new(1.5, 1.5, 0.3), BOT_SKIN)
	p("LLeg", Vector3.new(1, 1, 2), CFrame.new(-0.5, 0.5, -0.7), BOT_PANTS)
	p("RLeg", Vector3.new(1, 1, 2), CFrame.new(0.5, 0.5, -0.7), BOT_PANTS)
	local face = Instance.new("Decal")
	face.Texture = "rbxasset://textures/face.png"
	face.Face = Enum.NormalId.Front
	face.Parent = head
	return m
end

-- Red "practice" cap built from Parts (no catalog ids). Brim is welded after AddAccessory places the handle.
local function addCap(hum)
	local function part(name, size)
		local b = Instance.new("Part")
		b.Name = name
		b.Size = size
		b.Color = Color3.fromHex("F2353D")
		b.CanCollide, b.CanQuery, b.CanTouch, b.Massless = false, false, false, true
		return b
	end
	local cap = Instance.new("Accessory")
	cap.Name = "BotCap"
	local h = part("Handle", Vector3.new(1.25, 0.5, 1.25))
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Scale = Vector3.new(1, 1.1, 1)
	mesh.Parent = h
	local at = Instance.new("Attachment")
	at.Name = "HatAttachment"
	at.Position = Vector3.new(0, -0.12, 0)
	at.Parent = h
	h.Parent = cap
	hum:AddAccessory(cap)
	local brim = part("Brim", Vector3.new(1.1, 0.12, 0.7))
	brim.CFrame = h.CFrame * CFrame.new(0, -0.18, -0.7)
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = h, brim
	w.Parent = brim
	brim.Parent = cap
end

local function removeBot(t)
	if t.botModel then
		for _, seat in t.seats do
			local w = seat:FindFirstChild("SeatWeld")
			if w and w.Part1 and w.Part1:IsDescendantOf(t.botModel) then
				w:Destroy()
			end
		end
		t.botModel:Destroy()
		t.botModel = nil
	end
end

local function spawnBot(t, idx)
	local seat = t.seats[idx]
	local desc = Instance.new("HumanoidDescription")
	desc.HeadColor, desc.LeftArmColor, desc.RightArmColor = BOT_SKIN, BOT_SKIN, BOT_SKIN
	desc.TorsoColor, desc.LeftLegColor, desc.RightLegColor = BOT_SHIRT, BOT_PANTS, BOT_PANTS
	local ok, m = pcall(Players.CreateHumanoidModelFromDescription, Players, desc, Enum.HumanoidRigType.R15)
	if t.occ[idx] ~= "BOT" then -- the player left while the rig was loading
		if ok then
			m:Destroy()
		end
		return false
	end
	if not ok then
		warn("PracticeBot R15 rig failed, using block dummy:", m)
		removeBot(t)
		m = blockBot(seat)
		m.Name = "PracticeBot"
		m.Parent = seat.Parent
		t.botModel = m
		return true
	end
	m.Name = "PracticeBot"
	local hum = m:FindFirstChildOfClass("Humanoid")
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	addCap(hum)
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, true
		end
	end
	removeBot(t)
	m:PivotTo(seat.CFrame * CFrame.new(0, 3, 0))
	m.Parent = seat.Parent
	seat:Sit(hum)
	local anim = Instance.new("Animation")
	anim.AnimationId = "rbxassetid://2506281703" -- default R15 sit pose
	t.botModel = m
	pcall(function()
		local track = hum:WaitForChild("Animator", 3):LoadAnimation(anim)
		track.Looped = true
		track:Play(0)
	end)
	return true
end

----------------------------------------------------------------- lifecycle
local startRound, settleRound, finishMatch, resetTable, toWaiting

-- Timer callbacks run outside any caller: an error there would freeze the table with its seats taken.
-- On an error, warn and put the table back to Waiting.
local function guard(t, fn)
	return function()
		local ok, err = pcall(fn)
		if not ok then
			warn("[TableService] timer error at table " .. tostring(t.id) .. ": " .. tostring(err))
			pcall(toWaiting, t)
		end
	end
end

local function unseat(player)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.Sit = false
	end
	local s = seatOf[player]
	if s then
		local w = s.t.seats[s.idx]:FindFirstChild("SeatWeld")
		if w then
			w:Destroy()
		end
	end
end

local function startMatch(t, practice)
	matchCounter += 1
	t.matchId = matchCounter
	t.practice = practice
	t.match = Rules.newMatch(Config)
	t.publicBottle = { Config.BOTTLE, Config.BOTTLE }
	t.locks = { false, false }
	t.rematch = { false, false }
	t.deadline = nil
	t.lastCall = false
	t.demoSteal = { practice, practice }
	-- The pair's hourly credit is used here, not at the end: leaving during Ready to re-roll the prize still costs it.
	local a, b = t.occ[1], t.occ[2]
	t.credited = not practice and typeof(a) == "Instance" and typeof(b) == "Instance" and pairCredited(a, b)
	-- Credited human matches roll the winner's prize up front; the client plays the roll during Ready.
	-- A capped pair plays for fun: no roll, no prize.
	t.prizeTier = t.credited and Rules.rollPrizeTier(Config, function()
		return rng:NextNumber()
	end) or nil
	t.phase = "Ready"
	setPrompts(t)
	for i = 1, 2 do
		local o = t.occ[i]
		local p = typeof(o) == "Instance" and PlayerData.get(o)
		if p then
			private(o, { op = "guide", on = not p.tutorialDone or Config.FORCE_TUTORIAL }) -- before the Ready snapshot
			Meta.step(o, 3)
			Meta.step(o, 6)
			Meta.event(o, "MatchStart", 1, { practice and "bot" or "human" })
		end
	end
	t.readyAt = now() -- stamped as the Ready snapshot goes out: clients skip the reel only if they see it late
	broadcast(t)
	local id = t.matchId
	task.delay(practice and Config.READY_TIME or Config.PRIZE_ROLL_TIME, guard(t, function()
		if t.matchId == id and t.phase == "Ready" then
			startRound(t)
		end
	end))
end

function startRound(t)
	local m = t.match
	local lc = Rules.lastCallWinner(m, { canArmAny(t, 1), canArmAny(t, 2) })
	if lc then
		Rules.endByLastCall(m, lc)
		finishMatch(t, lc, "lastcall")
		return
	end
	t.roundToken = (t.roundToken or 0) + 1
	t.drafts = { 0, 0 }
	t.touched = { false, false }
	t.locks = { false, false }
	t.armed = { {}, {} }
	t.lastCall = m.bottle[1] == 0 or m.bottle[2] == 0
	local dur = t.lastCall and Config.LAST_CALL_TIME or Config.CHOOSE_TIME
	t.deadline = now() + dur
	t.phase = "Choosing"

	-- Empty bottle: auto-lock 0 at once, unless they hold a charge they could arm and lock.
	for i = 1, 2 do
		if m.bottle[i] == 0 and not canArmAny(t, i) then
			t.locks[i] = true
			t.touched[i] = true -- not idle: they had no choice
			private(t.occ[i], { op = "locked", amount = 0, auto = true })
		end
	end

	broadcast(t)
	for i = 1, 2 do
		if typeof(t.occ[i]) == "Instance" then
			sendAbilities(t, i)
		end
	end

	local token = t.roundToken
	-- Bot decides now from public info, then locks after a short varied delay.
	for i = 1, 2 do
		if t.occ[i] == "BOT" and not t.locks[i] then
			local amt = Rules.botPour(m, i, function()
				return rng:NextNumber()
			end)
			t.drafts[i] = amt
			t.touched[i] = true
			local delay = math.min(rng:NextNumber(0.8, 3.6), dur - 0.4)
			task.delay(delay, guard(t, function()
				if t.roundToken == token and t.phase == "Choosing" and not t.locks[i] then
					t.locks[i] = true
					broadcast(t)
					if t.locks[1] and t.locks[2] then
						settleRound(t)
					end
				end
			end))
		end
	end

	if t.locks[1] and t.locks[2] then
		settleRound(t)
		return
	end
	task.delay(dur + Config.LOCK_GRACE, guard(t, function()
		if t.roundToken == token and t.phase == "Choosing" then
			for i = 1, 2 do
				if not t.locks[i] then
					t.locks[i] = true
					private(t.occ[i], { op = "locked", amount = t.drafts[i], auto = true })
				end
			end
			settleRound(t)
		end
	end))
end

function settleRound(t)
	if t.phase ~= "Choosing" then
		return
	end
	local m = t.match
	local armed = t.armed or { {}, {} }
	local res = Rules.settle(m, {
		pour = t.drafts,
		idle = { not t.touched[1], not t.touched[2] },
		perfect = { armed[1].perfect == true, armed[2].perfect == true },
		steal = { armed[1].steal == true, armed[2].steal == true },
	})
	-- Spend only the charges that actually activated (canceled or failed ones stay).
	for i = 1, 2 do
		local o = t.occ[i]
		if typeof(o) == "Instance" then
			if t.practice then
				if res.stealUsed[i] then
					t.demoSteal[i] = false
				end
			elseif res.perfectUsed[i] or res.stealUsed[i] then
				PlayerData.update(o, function(p)
					if res.perfectUsed[i] then
						p.charges.perfect = math.max(0, p.charges.perfect - 1)
					end
					if res.stealUsed[i] then
						p.charges.steal = math.max(0, p.charges.steal - 1)
					end
				end)
			end
		end
	end
	for i = 1, 2 do
		if typeof(t.occ[i]) == "Instance" then
			Meta.step(t.occ[i], 4)
		end
	end
	t.phase = "Reveal"
	t.deadline = nil
	t.publicBottle = { res.bottle[1], res.bottle[2] }
	broadcast(t, { reveal = res, revealAt = now() })

	local id, token = t.matchId, t.roundToken
	-- Client beats: cup steal (drain + sky pour) 1.7 s; perfect pour (match, then last drop) 1.1 s, skipped when a steal plays.
	local stole = res.steal[1] + res.steal[2] > 0
	local perfect = res.perfectUsed[1] or res.perfectUsed[2]
	-- Later rounds skip most of the drum roll (the client does the same from the snapshot's round).
	-- (settle already advanced m.round unless the match ended, so the round just played is m.round - 1.)
	local suspense = (not m.ended and m.round > Config.QUICK_REVEAL_FROM) and Config.QUICK_SUSPENSE or Config.SUSPENSE_TIME
	local wait = Config.REVEAL_TIME - (Config.SUSPENSE_TIME - suspense) + (res.refilled and Config.REFILL_TIME or 0) + (stole and 1.7 or (perfect and 1.1 or 0))
	task.delay(wait, guard(t, function()
		if t.matchId ~= id or t.roundToken ~= token or t.phase ~= "Reveal" then
			return
		end
		if m.ended then
			finishMatch(t, m.winner, m.endReason)
		else
			startRound(t)
		end
	end))
end

function finishMatch(t, winnerIdx, reason)
	t.phase = "Results"
	t.deadline = nil
	t.rematch = { false, false }
	local prize, bonus = 0, 0
	local capped = false
	local winner = winnerIdx and t.occ[winnerIdx]
	if winner and typeof(winner) == "Instance" then
		if t.practice then
			prize = botPrize(winner)
		else
			prize = Config.PRIZES[t.prizeTier or 1].coins
			local loser = t.occ[3 - winnerIdx]
			if typeof(loser) == "Instance" then
				if t.credited then
					recordHumanResult(winner, loser)
				else
					prize = 0
					capped = true
					Meta.event(winner, "PairCapped")
				end
			end
		end
		-- First win of the UTC day pays a bonus on top (once per day; not for farmed pair matches).
		local p = PlayerData.get(winner)
		local today = PlayerData.utcDay()
		if p and not capped and p.winDay ~= today then
			bonus = Config.DAILY_WIN_BONUS
			PlayerData.update(winner, function(q)
				q.winDay = today
			end)
			Meta.event(winner, "DailyFirstWin", bonus)
		end
		addCoins(winner, prize + bonus)
	end
	broadcast(t, { result = { winner = winnerIdx or false, prize = prize, bonus = bonus, prizeTier = (not t.practice) and t.prizeTier or false, reason = reason or "win" } })
	local m = t.match
	if winner and typeof(winner) == "Instance" and not t.practice and typeof(t.occ[3 - winnerIdx]) == "Instance" then
		if m.score[3 - winnerIdx] == 0 and m.score[winnerIdx] >= Config.WIN_TARGET then
			Meta.badge(winner, "flawless")
		end
		if t.prizeTier == #Config.PRIZES then
			Meta.badge(winner, "legendary")
		end
	end
	for i = 1, 2 do
		local o = t.occ[i]
		if typeof(o) == "Instance" then
			Meta.step(o, 5)
			Meta.event(o, "MatchEnd", m.round, { t.practice and "bot" or "human", i == winnerIdx and "win" or "lose", reason or "win" })
			local p = PlayerData.get(o)
			if p and not p.tutorialDone then
				PlayerData.update(o, function(q)
					q.tutorialDone = true
				end)
			end
		end
	end
	if not t.practice then
		for i = 1, 2 do
			if typeof(t.occ[i]) == "Instance" then
				local info = streakInfo(t.occ[i])
				if info then
					private(t.occ[i], info)
				end
			end
		end
	end

	local id = t.matchId
	task.delay(Config.RESULTS_TIME, guard(t, function()
		if t.matchId == id and t.phase == "Results" then
			-- Rematch window closed. Whoever pressed REMATCH keeps the seat and waits; the rest stand up.
			local keep = false
			for i = 1, 2 do
				if typeof(t.occ[i]) == "Instance" and t.rematch[i] then
					keep = true
				end
			end
			if not keep then
				for i = 1, 2 do
					local o = t.occ[i]
					if typeof(o) == "Instance" then
						unseat(o)
					end
				end
				resetTable(t)
				return
			end
			for i = 1, 2 do
				local o = t.occ[i]
				if typeof(o) == "Instance" and not t.rematch[i] then
					unseat(o)
					seatOf[o] = nil
					t.occ[i] = nil
				end
			end
			toWaiting(t)
		end
	end))
end

function resetTable(t)
	for i = 1, 2 do
		local o = t.occ[i]
		if typeof(o) == "Instance" then
			seatOf[o] = nil
		end
	end
	removeBot(t)
	t.occ = { nil, nil }
	t.match = nil
	t.matchId = nil
	t.roundToken = (t.roundToken or 0) + 1
	t.phase = "Idle"
	t.deadline = nil
	t.locks = { false, false }
	t.rematch = { false, false }
	t.publicBottle = nil
	t.practice, t.lastCall, t.prizeTier, t.heldUntil, t.invites, t.autoBot = false, false, nil, nil, 0, nil
	setPrompts(t)
	broadcast(t)
end

function toWaiting(t)
	removeBot(t)
	for i = 1, 2 do
		if t.occ[i] == "BOT" then
			t.occ[i] = nil
		end
	end
	t.match = nil
	t.matchId = nil
	t.roundToken = (t.roundToken or 0) + 1
	t.locks = { false, false }
	t.rematch = { false, false }
	t.deadline = nil
	t.publicBottle = nil
	t.practice, t.lastCall, t.prizeTier, t.heldUntil, t.invites, t.autoBot = false, false, nil, nil, 0, nil
	t.phase = humans(t) > 0 and "Waiting" or "Idle"
	t.waitSince = os.clock()
	setPrompts(t)
	broadcast(t)
end

-- A seated human left the chair (jump, leave button, death, disconnect).
local function depart(player)
	local s = seatOf[player]
	if not s then
		return
	end
	seatOf[player] = nil
	local t, idx = s.t, s.idx
	if t.occ[idx] ~= player then
		return
	end
	-- Left during the final reveal: the match is already decided, so settle it now (prize, streaks)
	-- instead of letting the leave cancel it.
	if t.phase == "Reveal" and t.match and t.match.ended then
		finishMatch(t, t.match.winner, t.match.endReason)
	end
	t.occ[idx] = nil
	local other = t.occ[3 - idx]
	if t.phase == "Results" then
		-- Match already settled: keep the stayer's results screen and rematch timer (it handles the empty seat).
		setPrompts(t)
		broadcast(t, { result = t.lastSnap and t.lastSnap.result })
		return
	end

	if t.phase == "Ready" or t.phase == "Choosing" or t.phase == "Reveal" then
		local m = t.match
		if not t.practice and typeof(other) == "Instance" and m and not m.ended then
			-- Opponent left: no prize. Small payout if the stayer was leading after enough settled rounds.
			local coins = 0
			local o = 3 - idx
			-- Only a credited pair: two accounts must not farm quit coins past the hourly pair limit.
			if t.credited and m.round - 1 >= Config.QUIT_MIN_ROUNDS and m.score[o] > m.score[idx] then
				coins = Config.QUIT_COINS
				addCoins(other, coins)
			end
			private(other, { op = "opponentLeft", coins = coins })
			-- Leaving after round 1 began resets only the leaver's streak.
			if t.phase ~= "Ready" then
				PlayerData.update(player, loseStreak)
			end
		end
	end
	toWaiting(t)
end

local function claim(player, t, idx, walkUp)
	if seatOf[player] or t.occ[idx] ~= nil then
		return false
	end
	if not PlayerData.get(player) then
		return false -- profile still loading: prizes would have nowhere to go
	end
	if not (t.phase == "Idle" or t.phase == "Waiting") then
		return false
	end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not hum or hum.Health <= 0 or not root then
		return false
	end
	if walkUp and (root.Position - t.seats[idx].Position).Magnitude > 14 then
		return false
	end
	t.occ[idx] = player
	seatOf[player] = { t = t, idx = idx }
	t.seats[idx]:Sit(hum)
	Meta.step(player, 2)
	if humans(t) == 2 then
		startMatch(t, false)
	else
		t.phase = "Waiting"
		t.waitSince = os.clock()
		setPrompts(t)
		broadcast(t)
	end
	return true
end

----------------------------------------------------------------- setup tables
for _, model in workspace.PourWorld.Tables:GetChildren() do
	local t = {
		id = model:GetAttribute("TableId"),
		model = model,
		seats = { model.Lane1.Chair.Seat, model.Lane2.Chair.Seat },
		occ = { nil, nil },
		phase = "Idle",
		locks = { false, false },
		rematch = { false, false },
	}
	tables[t.id] = t
	for i = 1, 2 do
		local seat = t.seats[i]
		seat.SitPrompt.Triggered:Connect(function(player)
			if not PlayerData.get(player) then
				private(player, { op = "loading" })
				return
			end
			claim(player, t, i, true)
		end)
		seat:GetPropertyChangedSignal("Occupant"):Connect(function()
			local o = t.occ[i]
			if typeof(o) ~= "Instance" then
				return
			end
			local hum = seat.Occupant
			if hum == nil or Players:GetPlayerFromCharacter(hum.Parent) ~= o then
				-- Give Sit() a frame to land before treating an empty seat as a departure.
				task.defer(function()
					local h = seat.Occupant
					if t.occ[i] == o and (h == nil or Players:GetPlayerFromCharacter(h.Parent) ~= o) then
						depart(o)
					end
				end)
			end
		end)
	end
	setPrompts(t)
end

local function quickPlay(player)
	if seatOf[player] then
		return
	end
	if not PlayerData.get(player) then
		private(player, { op = "loading" })
		return
	end
	-- 1) a table where a human is waiting
	for _, t in tables do
		if t.phase == "Waiting" and humans(t) == 1 and not (t.heldUntil and os.clock() < t.heldUntil) then
			for i = 1, 2 do
				if t.occ[i] == nil and claim(player, t, i, false) then
					return
				end
			end
		end
	end
	-- 2) an empty table
	for _, t in tables do
		if t.phase == "Idle" and claim(player, t, 1, false) then
			return
		end
	end
	private(player, { op = "busy" })
end

----------------------------------------------------------------- input
local function seatedIn(player, phase)
	local s = seatOf[player]
	if not s then
		return nil
	end
	if phase and s.t.phase ~= phase then
		return nil
	end
	return s.t, s.idx
end

-- PLAY BOT: also started automatically for a first-time player left alone (solo loop below).
local function startBot(player)
	local t, idx = seatedIn(player, "Waiting")
	if t and humans(t) == 1 and t.occ[3 - idx] == nil then
		t.occ[3 - idx] = "BOT"
		Meta.event(player, "BotPicked")
		-- spawnBot yields on the rig load: only start if the player is still seated here and the bot seat held.
		t.botTok = (t.botTok or 0) + 1
		local tok = t.botTok
		local ok = spawnBot(t, 3 - idx)
		local s = seatOf[player] -- re-read after the yield
		if t.botTok ~= tok then
			-- A newer BOT press owns the seat now; leave it alone.
		elseif ok and s and s.t == t and s.idx == idx and t.phase == "Waiting" and t.occ[3 - idx] == "BOT" then
			startMatch(t, true)
		elseif t.occ[3 - idx] == "BOT" then
			t.occ[3 - idx] = nil
			removeBot(t)
			setPrompts(t)
			broadcast(t)
		end
	end
end

local lastOp: { [Player]: number } = {}
local opBudget: { [Player]: { n: number, t: number } } = {} -- draft/lock/arm: about 30 per second
ToServer.OnServerEvent:Connect(function(player, op, a, b)
	if typeof(op) ~= "string" then
		return
	end
	-- Throttle everything except pour drafts, lock and arm (those are guarded per round by token and
	-- t.locks; throttling them dropped a LOCK IN pressed right after an ability tap).
	if op ~= "draft" and op ~= "lock" and op ~= "arm" then
		local t0 = os.clock()
		if lastOp[player] and t0 - lastOp[player] < 0.2 then
			return
		end
		lastOp[player] = t0
	else
		local b = opBudget[player]
		local t0 = os.clock()
		if not b or t0 - b.t >= 1 then
			b = { n = 0, t = t0 }
			opBudget[player] = b
		end
		b.n += 1
		if b.n > 30 then
			return
		end
	end
	if op == "hello" then
		-- Client listener is ready: send every table's current state.
		for _, t in tables do
			ToClient:FireClient(player, "table", t.lastSnap or snapshot(t))
		end
		-- New player: the tutorial's SIT DOWN card (onJoin sends it too; either may beat the listener).
		local p = PlayerData.get(player)
		if p and (not p.tutorialDone or Config.FORCE_TUTORIAL) then
			private(player, { op = "guide", on = true })
		end
	elseif op == "skipGuide" then
		local p = PlayerData.get(player)
		if p and not p.tutorialDone then
			PlayerData.update(player, function(q)
				q.tutorialDone = true
			end)
			Meta.event(player, "TutorialSkipped", 1, { seatedIn(player) and "table" or "lobby" })
		end
	elseif op == "quickplay" then
		Meta.event(player, "QuickPlayPressed")
		quickPlay(player)
	elseif op == "bot" then
		startBot(player)
	elseif op == "invited" then
		-- The client opened the invite prompt: hold the empty seat for the friend.
		-- Capped: at most 3 holds per waiting stint, and no refresh in the first 50 s of a hold.
		local t = seatedIn(player, "Waiting")
		if t and (t.invites or 0) < 3 and not (t.heldUntil and os.clock() < t.heldUntil - 10) then
			t.invites = (t.invites or 0) + 1
			invitedAt[player] = os.clock()
			t.heldUntil = os.clock() + Config.INVITE_HOLD
			t.waitSince = os.clock()
			Meta.event(player, "InviteSent")
		end
	elseif op == "leave" then
		if seatOf[player] then
			unseat(player)
			depart(player)
		end
	elseif op == "arm" then
		-- Toggle an ability for this round. Only before your own lock.
		local t, idx = seatedIn(player, "Choosing")
		if not t or (a ~= "perfect" and a ~= "steal") or b ~= t.roundToken or t.locks[idx] then
			return
		end
		if abilitiesFor(t, idx)[a] <= 0 then
			return
		end
		t.armed[idx][a] = not t.armed[idx][a]
		sendAbilities(t, idx)
	elseif op == "draft" or op == "lock" then
		local t, idx = seatedIn(player, "Choosing")
		if not t or typeof(a) ~= "number" or a ~= a or typeof(b) ~= "number" then
			return
		end
		if b ~= t.roundToken or t.locks[idx] then
			return
		end
		if now() > t.deadline + Config.LOCK_GRACE then
			return
		end
		t.drafts[idx] = Rules.clampPour(a, t.match.bottle[idx])
		t.touched[idx] = true
		if op == "lock" then
			t.locks[idx] = true
			private(player, { op = "locked", amount = t.drafts[idx], auto = false })
			broadcast(t)
			if t.locks[1] and t.locks[2] then
				settleRound(t)
			end
		end
	elseif op == "savestreak" then
		-- The server decides: only a live offer (same check as the results screen) may prompt. Live servers
		-- restore in PurchaseService when the receipt arrives; Studio with no product id restores free.
		local info = streakInfo(player)
		if not (info and info.canSave) then
			return
		end
		if Config.PRODUCTS.streakSaver ~= 0 then
			if PlayerData.durable(player) then
				MarketplaceService:PromptProductPurchase(player, Config.PRODUCTS.streakSaver)
			end
		elseif RunService:IsStudio() then
			PlayerData.update(player, function(p)
				p.streak += p.lostStreak or 0
				p.bestStreak = math.max(p.bestStreak, p.streak)
				p.lostStreak = 0
			end)
			local info = streakInfo(player)
			if info then
				private(player, info)
			end
		end
	elseif op == "rematch" then
		local t, idx = seatedIn(player, "Results")
		if not t then
			return
		end
		t.rematch[idx] = true
		Meta.event(player, "Rematch", 1, { t.practice and "bot" or "human" })
		local otherOk = t.occ[3 - idx] == "BOT" or t.rematch[3 - idx]
		if otherOk and t.occ[3 - idx] ~= nil then
			startMatch(t, t.occ[3 - idx] == "BOT")
		else
			broadcast(t, { result = t.lastSnap and t.lastSnap.result })
		end
	end
end)

----------------------------------------------------------------- players
-- Invited friend: sit them at the inviter's table if it still has the free seat.
local function seatInvited(player, inviterId)
	local inviter = Players:GetPlayerByUserId(inviterId)
	-- LaunchData is client-forgeable: only honour it if that player really sent an invite recently and is a friend.
	local sent = inviter and invitedAt[inviter] and os.clock() - invitedAt[inviter] < 600
	local okF, friends = false, false
	if sent then
		okF, friends = pcall(inviter.IsFriendsWith, inviter, player.UserId)
	end
	local s = sent and okF and friends and seatOf[inviter]
	if s and s.t.phase == "Waiting" and s.t.occ[3 - s.idx] == nil then
		s.t.heldUntil = nil
		if claim(player, s.t, 3 - s.idx, false) then
			Meta.event(player, "InviteJoined")
			return true
		end
	end
	private(player, { op = "inviteMissed" })
	return false
end

local function onJoin(player)
	-- Profile and character first: claim needs both.
	local t0 = os.clock()
	while player.Parent and not (PlayerData.get(player) and player.Character and player.Character:FindFirstChild("HumanoidRootPart")) do
		if os.clock() - t0 > 60 then
			return
		end
		task.wait(0.5)
	end
	if not player.Parent then
		return
	end
	Meta.step(player, 1)
	if not PlayerData.get(player).tutorialDone or Config.FORCE_TUTORIAL then
		private(player, { op = "guide", on = true }) -- new player: the tutorial's SIT DOWN card
	end
	-- Return tracking: count distinct days played and flag next-day returns (D1 retention in custom events).
	local p = PlayerData.get(player)
	local today = PlayerData.utcDay()
	if p and p.lastDay ~= today then
		local yesterday = os.date("!%Y-%m-%d", os.time() - 86400)
		if p.lastDay == yesterday then
			Meta.event(player, "ReturnNextDay", p.days + 1)
		end
		PlayerData.update(player, function(q)
			q.lastDay = today
			q.days += 1
		end)
		Meta.event(player, "DayPlayed", p.days)
	end
	Meta.badge(player, "welcome")
	Meta.postScores(player) -- existing players reach the board without waiting for a match
	local ok, join = pcall(player.GetJoinData, player)
	local inviterId = ok and join and tonumber(join.LaunchData)
	if inviterId then
		task.wait(1) -- let the character settle before Sit
		seatInvited(player, inviterId)
	end
end

local function onPlayer(player)
	local function hook(char)
		local hum = char:WaitForChild("Humanoid")
		hum.Died:Connect(function()
			depart(player)
		end)
	end
	player.CharacterAdded:Connect(hook)
	if player.Character then
		task.spawn(hook, player.Character)
	end
	task.spawn(onJoin, player)
end
Players.PlayerAdded:Connect(onPlayer)
for _, player in Players:GetPlayers() do
	onPlayer(player) -- joined while this script was still loading
end

-- Alone at a table too long: free the seat (the client already pointed at PLAY BOT and INVITE).
task.spawn(function()
	while true do
		task.wait(5)
		local ok, err = pcall(function()
		for _, t in tables do
			-- First match ever and nobody came: start the practice bot instead of leaving them staring at an empty chair.
			if t.phase == "Waiting" and not t.autoBot and t.waitSince and os.clock() - t.waitSince > Config.FIRST_BOT_AFTER
				and humans(t) == 1 and not (t.heldUntil and os.clock() < t.heldUntil) then
				for i = 1, 2 do
					local o = t.occ[i]
					local p = typeof(o) == "Instance" and PlayerData.get(o)
					if p and not p.tutorialDone and t.occ[3 - i] == nil then
						t.autoBot = true
						Meta.event(o, "AutoBot")
						task.spawn(startBot, o)
					end
				end
			end
			if t.phase == "Waiting" and t.waitSince and os.clock() - t.waitSince > Config.SOLO_TIMEOUT then
				for i = 1, 2 do
					local o = t.occ[i]
					if typeof(o) == "Instance" then
						private(o, { op = "seatTimeout" })
						Meta.event(o, "SoloTimeout")
						unseat(o)
						depart(o)
					end
				end
			end
		end
		end)
		if not ok then
			warn("[TableService] solo timeout:", err)
		end
	end
end)

-- Studio test hook for the invite path (PromptGameInvite does not work in Studio).
if RunService:IsStudio() then
	script:SetAttribute("TestInvite", "")
	script:GetAttributeChangedSignal("TestInvite"):Connect(function()
		local a, b = string.match(script:GetAttribute("TestInvite"), "(%d+):(%d+)")
		local p = a and Players:GetPlayerByUserId(tonumber(a))
		if p then
			seatInvited(p, tonumber(b))
		end
	end)
end
Players.PlayerRemoving:Connect(function(player)
	depart(player)
	lastOp[player] = nil
	opBudget[player] = nil
	invitedAt[player] = nil
end)

-- A purchase or other change mid-round: refresh the ability buttons and streak so the client never
-- shows a stale price (and never prompts a second purchase).
PlayerData.changed.Event:Connect(function(player)
	local s = seatOf[player]
	if s and s.t.phase == "Choosing" then
		sendAbilities(s.t, s.idx)
	elseif s and s.t.phase == "Results" and not s.t.practice then
		local info = streakInfo(player)
		if info then
			private(player, info)
		end
	end
end)

----------------------------------------------------------------- admin panel (AdminService)
-- Bot-match shortcuts for the owner. Practice tables only, so no other player's prize, streak or
-- leaderboard score is ever touched.
local Admin = require(ServerScriptService.Server.Admin)
Admin.hooks.botMatch = function(player)
	if not seatOf[player] then
		-- An empty table only: Quick Play could seat the owner with a waiting stranger.
		for _, t in tables do
			if t.phase == "Idle" and claim(player, t, 1, false) then
				break
			end
		end
	end
	local t = seatedIn(player, "Waiting")
	if not t or humans(t) ~= 1 then
		return seatOf[player] and "Already in a match" or "No free table (or no character yet)"
	end
	startBot(player)
	local s = seatOf[player]
	return s and s.t.practice and s.t.phase ~= "Waiting" and "Bot match started" or "Could not start the bot"
end
Admin.hooks.endBot = function(player, win)
	local s = seatOf[player]
	local t = s and s.t
	local m = t and t.match
	if not (t and t.practice and m and not m.ended and (t.phase == "Ready" or t.phase == "Choosing" or t.phase == "Reveal")) then
		return "Only during a bot match"
	end
	-- End it as a normal win: the pending round timers check the phase and stop on their own.
	local w = win and s.idx or 3 - s.idx
	m.score[w] = Config.WIN_TARGET
	m.ended, m.winner, m.endReason = true, w, "win"
	finishMatch(t, w, "win")
	return win and "You won the bot match" or "You lost the bot match"
end
