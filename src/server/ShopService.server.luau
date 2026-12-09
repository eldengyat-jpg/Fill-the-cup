-- Coin shop (drinks), group gift, leaderstats, and the private profile feed to each client.
-- Every grant happens here on the server; clients only ask.

local Debris = game:GetService("Debris")
local SoundService = game:GetService("SoundService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Catalog = require(Shared:WaitForChild("Catalog"))
local PlayerData = require(ServerScriptService.Server.PlayerData)
local Meta = require(ServerScriptService.Server.Meta)
local Codes = require(ServerScriptService.Server.Codes)
local Settings = require(ServerScriptService.Server.Settings)
local Troll = require(ServerScriptService.Server.Troll)

local net = ReplicatedStorage:WaitForChild("PourNet")
local function remote(name)
	local r = net:FindFirstChild(name) or Instance.new("RemoteEvent")
	r.Name = name
	r.Parent = net
	return r
end
local ShopNet = remote("Shop")

local function stat(ls, name)
	local v = ls:FindFirstChild(name)
	if not v then
		v = Instance.new("IntValue")
		v.Name = name
		v.Parent = ls
	end
	return v
end

-- Daily wheel odds: the shown % must be the real %, so the weights must add up to exactly 100.
-- A bad Config.WHEEL turns off only the wheel (with a warning), never the shop, codes or TROLL.
-- tests/run.luau catches the same mistakes before release.
local wheelOn = typeof(Config.WHEEL) == "table" and #Config.WHEEL > 0
do
	local total = 0
	for _, s in (wheelOn and Config.WHEEL or {}) do
		local valid = typeof(s) == "table" and typeof(s.weight) == "number" and s.weight > 0
			and ((typeof(s.coins) == "number" and s.coins > 0)
				or (Catalog.chairById[s.chair] ~= nil and typeof(s.dupeCoins) == "number" and s.dupeCoins > 0))
		if not valid then
			wheelOn = false
			break
		end
		total += s.weight
	end
	if wheelOn and math.abs(total - 100) > 1e-6 then
		wheelOn = false
	end
	if not wheelOn then
		warn("[ShopService] Config.WHEEL is invalid (bad slice, or weights do not add up to 100): daily wheel is off")
	end
end

local function push(player, p)
	if not player.Parent then
		return
	end
	local ls = player:FindFirstChild("leaderstats")
	if not ls then
		ls = Instance.new("Folder")
		ls.Name = "leaderstats"
		ls.Parent = player
	end
	stat(ls, "Cash").Value = p.coins
	stat(ls, "Wins").Value = p.wins
	stat(ls, "Streak").Value = p.streak
	ShopNet:FireClient(player, "profile", {
		coins = p.coins,
		drinks = p.drinks,
		chairs = p.chairs,
		equipped = p.equipped,
		groupClaimed = p.groupClaimed,
		bestStreak = p.bestStreak,
		ready = PlayerData.ready(player),
		groupId = Config.GROUP_ID,
		trollCharges = p.charges.troll,
		wheelReady = wheelOn and p.wheelDay ~= PlayerData.utcDay(),
	})
end

-- lihfolk-ignore: paid-random-no-policy (the wheel is free; Marketplace here only sells TROLL)
local wheelRng = Random.new()
local function rollWheel()
	local r = wheelRng:NextNumber() * 100
	for i, s in Config.WHEEL do
		r -= s.weight
		if r < 0 then
			return i
		end
	end
	return #Config.WHEEL
end

-- Settings reach the client as Player attributes, set once when the profile first arrives.
-- After that the client owns them (it sets them locally on tap), so later pushes never undo a tap.
local seeded: { [Player]: boolean } = {}
local function seedSettings(player, p)
	if seeded[player] or not player.Parent then
		return
	end
	seeded[player] = true
	for k, v in p.settings do
		player:SetAttribute(k, v)
	end
end

PlayerData.changed.Event:Connect(function(player, p)
	seedSettings(player, p)
	push(player, p)
end)

-- TROLL effects. Trolls are anonymous: the target never learns who sent one (so friends keep
-- guessing), but always learns how to block them. The flash is one flash on the target's screen
-- (TrollClient), never repeated. The giant head is server-side so everyone sees it, and undoes itself.
local TROLL = Config.TROLL
local goofy: { [Model]: boolean } = {}
-- The pop plays in the Sfx group, which each client mutes with its SOUND EFFECTS setting (client Sfx module).
local sfxGroup = SoundService:FindFirstChild("Sfx")
if not (sfxGroup and sfxGroup:IsA("SoundGroup")) then
	sfxGroup = Instance.new("SoundGroup")
	sfxGroup.Name = "Sfx"
	sfxGroup.Parent = SoundService
end
local function headPop(head, pitch)
	if TROLL.popSound == 0 then
		return
	end
	local s = Instance.new("Sound")
	s.SoundId = "rbxassetid://" .. TROLL.popSound
	s.PlaybackSpeed = pitch
	s.Volume = 0.8
	s.RollOffMaxDistance = 80
	s.SoundGroup = sfxGroup
	s.Parent = head
	s:Play()
	Debris:AddItem(s, 4)
end
local function goofyHead(target)
	local char = target.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local head = char and char:FindFirstChild("Head")
	if not hum or not head or goofy[char] then
		return
	end
	local hs = hum:FindFirstChild("HeadScale") -- R15
	local mesh = not hs and head:FindFirstChildOfClass("SpecialMesh") -- R6
	if not hs and not mesh then
		return
	end
	goofy[char] = true
	local obj, prop = hs or mesh, hs and "Value" or "Scale"
	local old = obj[prop]
	TweenService:Create(obj, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { [prop] = old * TROLL.headScale }):Play()
	headPop(head, 0.6)
	local done = false
	local seatConn
	local function undo()
		if done then
			return
		end
		done = true
		goofy[char] = nil
		if seatConn then
			seatConn:Disconnect()
		end
		if obj.Parent then
			TweenService:Create(obj, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { [prop] = old }):Play()
			headPop(head, 1.5)
		end
	end
	seatConn = hum.Seated:Connect(function(active)
		if active then
			undo() -- sat down at a table: the match starts with a normal head
		end
	end)
	task.delay(TROLL.goofyTime, undo)
end

Troll.bind({
	now = os.clock,
	find = function(userId)
		local target = Players:GetPlayerByUserId(userId)
		return target and PlayerData.get(target) and target or nil -- profile not loaded yet: not trollable
	end,
	seated = function(target)
		local hum = target.Character and target.Character:FindFirstChildOfClass("Humanoid")
		return hum ~= nil and hum.SeatPart ~= nil
	end,
	scareOn = Config.FEATURES.trollScare,
	data = PlayerData,
	fire = function(buyer, target, kind)
		if kind == "goofy" then
			goofyHead(target)
		end
		ShopNet:FireClient(target, "trolled", kind)
		ShopNet:FireClient(target, "toast", "You got trolled!") -- never says who
		ShopNet:FireClient(buyer, "toast", "Trolled " .. target.DisplayName .. "!")
		Meta.event(buyer, "Troll", 1, { kind })
	end,
	toast = function(player, msg)
		ShopNet:FireClient(player, "toast", msg)
	end,
})

local lastAction: { [Player]: number } = {}
local CODE_TRIES, CODE_LOCK = 5, 60 -- 5 wrong codes lock redeeming for 60 s
local codeFails: { [Player]: { n: number, lockedUntil: number } } = {}

ShopNet.OnServerEvent:Connect(function(player, op, id)
	if typeof(op) ~= "string" then
		return
	end
	-- Light rate limit: shop actions are clicks, not streams.
	local t = os.clock()
	if lastAction[player] and t - lastAction[player] < 0.25 then
		return
	end
	lastAction[player] = t

	if op == "hello" then
		local p = PlayerData.get(player)
		if p then
			seedSettings(player, p)
			push(player, p)
		end
		return
	end
	if op == "settings" then
		-- Before the ready gate: a temporary profile still applies settings for this session.
		local s = Settings.sanitize(id)
		if s then
			PlayerData.update(player, function(p)
				for k, v in s do
					p.settings[k] = v
				end
			end)
		end
		return
	end
	if not PlayerData.ready(player) then
		ShopNet:FireClient(player, "toast", "Saving is unavailable right now. Try again soon.")
		return
	end

	if op == "buy" then
		local d = typeof(id) == "string" and Catalog.byId[id]
		if not d then
			return
		end
		local msg
		PlayerData.update(player, function(p)
			if p.drinks[d.id] then
				msg = "You already own " .. d.name
			elseif p.coins < d.price then
				msg = "Need $" .. (d.price - p.coins) .. " more"
			else
				p.coins -= d.price
				p.drinks[d.id] = true
				p.equipped.drink = d.id
				msg = "Bought " .. d.name .. "!"
			end
		end)
		if msg == "Bought " .. d.name .. "!" then
			Meta.event(player, "ShopBuy", d.price, { d.id })
		end
		ShopNet:FireClient(player, "toast", msg)
	elseif op == "equip" then
		local d = typeof(id) == "string" and Catalog.byId[id]
		if not d then
			return
		end
		PlayerData.update(player, function(p)
			if p.drinks[d.id] then
				p.equipped.drink = d.id
			end
		end)
	elseif op == "buyChair" then
		local c = typeof(id) == "string" and Catalog.chairById[id]
		if not c then
			return
		end
		local msg
		PlayerData.update(player, function(p)
			if p.chairs[c.id] then
				msg = "You already own " .. c.name
			elseif p.coins < c.price then
				msg = "Need $" .. (c.price - p.coins) .. " more"
			else
				p.coins -= c.price
				p.chairs[c.id] = true
				p.equipped.chair = c.id
				msg = "Bought the " .. c.name .. " chair!"
			end
		end)
		ShopNet:FireClient(player, "toast", msg)
	elseif op == "equipChair" then
		local c = typeof(id) == "string" and Catalog.chairById[id]
		if not c then
			return
		end
		PlayerData.update(player, function(p)
			if p.chairs[c.id] then
				p.equipped.chair = c.id
			end
		end)
	elseif op == "redeem" then
		if typeof(id) ~= "string" then
			return
		end
		local f = codeFails[player] or { n = 0, lockedUntil = 0 }
		codeFails[player] = f
		if os.clock() < f.lockedUntil then
			ShopNet:FireClient(player, "toast", "Too many tries. Wait a minute.")
			return
		end
		local code = Codes.clean(id)
		local c, why = Codes.find(code, os.time())
		local msg
		if not c then
			f.n += 1
			if f.n >= CODE_TRIES then
				f.n = 0
				f.lockedUntil = os.clock() + CODE_LOCK
			end
			msg = why == "expired" and "That code has expired" or "That code doesn't exist"
		else
			PlayerData.update(player, function(p)
				if p.codes[code] then
					msg = "You already used " .. code
				else
					p.codes[code] = os.time()
					p.coins += c.cash
					msg = "Code redeemed: +$" .. c.cash .. "!"
				end
			end)
			if msg == "Code redeemed: +$" .. c.cash .. "!" then
				Meta.event(player, "CodeRedeem", c.cash, { code })
			end
		end
		ShopNet:FireClient(player, "toast", msg)
	elseif op == "troll" then
		-- id = { target = userId, kind = "flash" | "goofy" }. Off while the product id is 0: no prompt.
		if Config.PRODUCTS.troll == 0 then
			ShopNet:FireClient(player, "toast", "Trolls are coming soon!")
			return
		end
		local target = typeof(id) == "table" and id.target
		local kind = typeof(id) == "table" and id.kind
		if typeof(target) ~= "number" or target ~= math.floor(target) or math.abs(target) > 2 ^ 53 or typeof(kind) ~= "string" then
			return
		end
		local ok, why = Troll.validate(player, target, kind)
		if not ok then
			ShopNet:FireClient(player, "toast", Troll.MSG[why])
			return
		end
		Troll.intents[player.UserId] = { target = target, kind = kind, t = os.clock() }
		local p = PlayerData.get(player)
		if p.charges.troll > 0 then
			local fired, why2 = Troll.tryFire(player)
			if not fired then
				ShopNet:FireClient(player, "toast", Troll.MSG[why2])
			end
		elseif PlayerData.durable(player) then
			MarketplaceService:PromptProductPurchase(player, Config.PRODUCTS.troll)
		else
			ShopNet:FireClient(player, "toast", "Saving is unavailable right now. Try again soon.")
		end
	elseif op == "spinWheel" then
		if not wheelOn then
			ShopNet:FireClient(player, "toast", "The daily wheel is resting. Try again later!")
			return
		end
		-- Check, mark and grant in one update: a double tap can never spin twice. Granted now, not
		-- after the client animation, so leaving mid-spin never loses (or rerolls) the prize.
		local slice, dupe
		PlayerData.update(player, function(p)
			local today = PlayerData.utcDay()
			if p.wheelDay == today then
				return
			end
			p.wheelDay = today
			slice = rollWheel()
			local s = Config.WHEEL[slice]
			if s.chair and not p.chairs[s.chair] then
				p.chairs[s.chair] = true
				p.equipped.chair = s.chair
			else
				dupe = s.chair ~= nil
				p.coins += s.coins or s.dupeCoins
			end
		end)
		if slice then
			local s = Config.WHEEL[slice]
			ShopNet:FireClient(player, "wheel", { slice = slice, dupe = dupe == true })
			Meta.event(player, "DailyWheel", s.coins or (dupe and s.dupeCoins) or 0, { s.chair or tostring(s.coins) })
		else
			ShopNet:FireClient(player, "toast", "Already spun today. Come back tomorrow!")
		end
	elseif op == "claimGroup" then
		if Config.GROUP_ID == 0 then
			return
		end
		local p = PlayerData.get(player)
		if not p or p.groupClaimed then
			return
		end
		local ok, inGroup = pcall(function()
			return player:IsInGroupAsync(Config.GROUP_ID)
		end)
		if not ok then
			ShopNet:FireClient(player, "toast", "Checking membership… try again in a moment")
			return
		end
		if not inGroup then
			ShopNet:FireClient(player, "toast", "Join the group first, then claim")
			return
		end
		PlayerData.update(player, function(q)
			if not q.groupClaimed then
				q.groupClaimed = true
				q.coins += Config.GROUP_COINS
			end
		end)
		ShopNet:FireClient(player, "toast", "Group gift claimed: +$" .. Config.GROUP_COINS .. "!")
	end
end)

Players.PlayerRemoving:Connect(function(player)
	lastAction[player] = nil
	seeded[player] = nil
	Troll.forget(player.UserId, os.clock())
end)

-- Admin panel (AdminService): the giant-head troll on the owner themself, with no charge or cooldown.
require(ServerScriptService.Server.Admin).hooks.goofy = goofyHead
