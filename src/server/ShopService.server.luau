-- Coin shop (drinks), group gift, leaderstats, and the private profile feed to each client.
-- Every grant happens here on the server; clients only ask.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Catalog = require(Shared:WaitForChild("Catalog"))
local PlayerData = require(ServerScriptService.Server.PlayerData)
local Meta = require(ServerScriptService.Server.Meta)
local Codes = require(ServerScriptService.Server.Codes)
local Settings = require(ServerScriptService.Server.Settings)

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
	})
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
				q.chairs = q.chairs or {}
				q.chairs.bottlecap = true -- Club Bottlecap chair, shown once chairs ship
			end
		end)
		ShopNet:FireClient(player, "toast", "Group gift claimed: +$" .. Config.GROUP_COINS .. "!")
	end
end)

Players.PlayerRemoving:Connect(function(player)
	lastAction[player] = nil
	seeded[player] = nil
end)
