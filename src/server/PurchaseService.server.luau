-- One receipt path for every Developer Product. Grant and PurchaseId are saved together
-- before Roblox is told the purchase is granted, so a retried receipt never grants twice.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local PlayerData = require(ServerScriptService.Server.PlayerData)
local Meta = require(ServerScriptService.Server.Meta)
local Troll = require(ServerScriptService.Server.Troll)

local MAX_RECEIPTS = 100
local pending = {} -- PurchaseIds being granted right now; a concurrent retry must not grant again

local kindOf = {}
do -- Two products pasted with the same id would grant the wrong item: refuse to start that way.
	local seen = {}
	for _, id in Config.PRODUCTS do
		assert(id == 0 or not seen[id], "[PurchaseService] Config.PRODUCTS has a duplicate product id")
		seen[id] = true
	end
end
if Config.PRODUCTS.perfectPour ~= 0 then
	kindOf[Config.PRODUCTS.perfectPour] = "perfect"
end
if Config.PRODUCTS.juiceSteal ~= 0 then
	kindOf[Config.PRODUCTS.juiceSteal] = "steal"
end
if Config.PRODUCTS.streakSaver ~= 0 then
	kindOf[Config.PRODUCTS.streakSaver] = "streak"
end
if Config.PRODUCTS.troll ~= 0 then
	kindOf[Config.PRODUCTS.troll] = "troll" -- saved as charges.troll, then fired by Troll.afterReceipt
end

local function trim(receipts)
	local n, oldestId, oldestT = 0, nil, math.huge
	for id, t in receipts do
		n += 1
		if t < oldestT then
			oldestId, oldestT = id, t
		end
	end
	if n > MAX_RECEIPTS and oldestId then
		receipts[oldestId] = nil
	end
end

MarketplaceService.ProcessReceipt = function(info)
	local kind = kindOf[info.ProductId]
	if not kind then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local player = Players:GetPlayerByUserId(info.PlayerId)
	-- A receipt retried on join lands while the profile still loads: wait for it (ProcessReceipt may yield),
	-- or every rejoin would refuse it again.
	local t0 = os.clock()
	while player and player.Parent and PlayerData.get(player) == nil and os.clock() - t0 < 30 do
		task.wait(0.5)
	end
	-- No player or no durable profile: Roblox retries later (including next join).
	if not player or not PlayerData.durable(player) then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local p = PlayerData.get(player)
	if p.receipts[info.PurchaseId] then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	if pending[info.PurchaseId] then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	pending[info.PurchaseId] = true

	-- Save first (grant + PurchaseId together), then apply in memory. Failure changes nothing.
	local okc, ok = pcall(PlayerData.commit, player, function(q)
		if kind == "streak" and (q.lostStreak or 0) <= 0 then
			-- Nothing left to restore (double buy, or already restored): never leave a paid receipt empty.
			q.charges.perfect += 1
		elseif kind == "streak" then
			-- Restore the streak the last loss ended (also when bought after the offer closed).
			q.streak += q.lostStreak or 0
			q.bestStreak = math.max(q.bestStreak, q.streak)
			q.lostStreak = 0
		else
			q.charges[kind] += 1
		end
		q.receipts[info.PurchaseId] = os.time()
		trim(q.receipts)
	end)
	pending[info.PurchaseId] = nil
	if not okc or not ok then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	Meta.event(player, "Purchase", 1, { kind, tostring(info.PurchaseId) }) -- traces "paid and got nothing" reports
	if kind == "troll" then
		task.spawn(Troll.afterReceipt, player) -- the charge is saved; a failed fire keeps it
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end
