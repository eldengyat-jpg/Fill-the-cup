-- Owner-only admin panel, server side (see Admin.luau). Admin.handle checks the caller's UserId
-- against Config.ADMIN_IDS on every call; anyone in a Studio play-test is admin. Every op acts on the
-- caller only. Admins get the Player attribute Admin = true, which is what makes AdminClient draw.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Catalog = require(Shared:WaitForChild("Catalog"))
local PlayerData = require(ServerScriptService.Server.PlayerData)
local Admin = require(ServerScriptService.Server.Admin)

local isStudio = RunService:IsStudio()
if not isStudio and #Config.ADMIN_IDS == 0 then
	return -- no one can be admin on this server: no remote, no handler
end

local net = ReplicatedStorage:WaitForChild("PourNet")
local ShopNet = net:WaitForChild("Shop")
local AdminNet = Instance.new("RemoteEvent")
AdminNet.Name = "Admin"
AdminNet.Parent = net

local function hook(name, ...)
	local h = Admin.hooks[name]
	if not h then
		return "Not available yet"
	end
	return h(...)
end

Admin.bind({
	ids = Config.ADMIN_IDS,
	isStudio = isStudio,
	ctx = { catalog = Catalog, defaults = PlayerData.defaults },
	edit = PlayerData.update,
	actions = {
		status = function() -- the panel opened: reply with the summary line only
			return "Ready"
		end,
		-- Trolls on yourself: straight to the effect, so no charge, cooldown or analytics event.
		flash = function(player)
			ShopNet:FireClient(player, "trolled", "flash")
		end,
		scare = function(player)
			ShopNet:FireClient(player, "trolled", "scare")
			return Config.FEATURES.trollScare and "Done" or "BOO is off (Config.FEATURES.trollScare)"
		end,
		goofy = function(player)
			return hook("goofy", player)
		end,
		botMatch = function(player)
			return hook("botMatch", player)
		end,
		winBot = function(player)
			return hook("endBot", player, true)
		end,
		loseBot = function(player)
			return hook("endBot", player, false)
		end,
	},
})

local function summary(player)
	local p = PlayerData.get(player)
	if not p then
		return "Profile loading..."
	end
	-- Short enough for one 20 px line in the panel.
	return ("$%d  P%d S%d T%d  %s"):format(
		p.coins,
		p.charges.perfect,
		p.charges.steal,
		p.charges.troll,
		PlayerData.durable(player) and "SAVED" or "TEST (not saved)"
	)
end

AdminNet.OnServerEvent:Connect(function(player, op)
	if typeof(op) ~= "string" then
		return
	end
	local ok, msg = pcall(Admin.handle, player, op)
	if not ok then
		-- Admin.handle checks the caller before it runs anything, so only an admin can reach an error.
		warn("[Admin] " .. tostring(op) .. ": " .. tostring(msg))
		msg = "Error: " .. tostring(msg)
	elseif msg == nil then
		return -- not an admin, or not an op: no reply
	end
	AdminNet:FireClient(player, "result", op, msg, summary(player))
end)

local function mark(player)
	if Admin.isAdmin(player.UserId, Config.ADMIN_IDS, isStudio) then
		player:SetAttribute("Admin", true)
	end
end
Players.PlayerAdded:Connect(mark)
for _, player in Players:GetPlayers() do
	mark(player)
end
