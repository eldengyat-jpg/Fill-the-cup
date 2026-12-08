-- Analytics, badges and leaderboard score writes. Every call is fire-and-forget: none yields the caller.
local AnalyticsService = game:GetService("AnalyticsService")
local BadgeService = game:GetService("BadgeService")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local PlayerData = require(script.Parent.PlayerData)

local Meta = {}

-- Onboarding funnel (Creator Dashboard > Analytics > Funnels). Logged once per player, in order.
Meta.FUNNEL = { "Joined", "Sat at a table", "Match started", "Played a round", "Finished a match", "Second match" }

function Meta.step(player, n)
	local p = PlayerData.get(player)
	if not p or p.onboard ~= n - 1 then
		return
	end
	PlayerData.update(player, function(q)
		q.onboard = n
	end)
	task.spawn(pcall, AnalyticsService.LogOnboardingFunnelStepEvent, AnalyticsService, player, n, Meta.FUNNEL[n])
end

-- Custom event; fields are up to three short strings (CustomField01..03).
function Meta.event(player, name, value, fields)
	local custom = {}
	for i, f in fields or {} do
		custom[Enum.AnalyticsCustomFieldKeys["CustomField0" .. i].Name] = f
	end
	task.spawn(pcall, AnalyticsService.LogCustomEvent, AnalyticsService, player, name, value or 1, custom)
end

-- Badges: ids in Config.BADGES (0 = not created). Checked once per player per server.
local tried: { [Player]: { [string]: boolean } } = {}
function Meta.badge(player, key)
	local id = Config.BADGES[key]
	if not id or id == 0 then
		return
	end
	tried[player] = tried[player] or {}
	if tried[player][key] then
		return
	end
	tried[player][key] = true
	task.spawn(function()
		local ok, has = pcall(BadgeService.UserHasBadgeAsync, BadgeService, player.UserId, id)
		if ok and not has then
			local ok2, err = pcall(BadgeService.AwardBadge, BadgeService, player.UserId, id)
			if not ok2 then
				warn("[Meta] badge " .. key .. " failed: " .. tostring(err))
			end
		end
	end)
end

-- Leaderboard stores (read by LeaderboardService).
Meta.stores = {}
pcall(function()
	Meta.stores.wins = DataStoreService:GetOrderedDataStore("LB_Wins_v1")
	Meta.stores.streak = DataStoreService:GetOrderedDataStore("LB_BestStreak_v1")
end)

-- Post a player's wins and best streak. Only saved profiles, and never from Studio, so test data
-- stays off the live board.
function Meta.postScores(player)
	local p = PlayerData.get(player)
	if RunService:IsStudio() or not PlayerData.durable(player) or not Meta.stores.wins then
		return
	end
	local key, wins, best = tostring(player.UserId), p.wins, p.bestStreak
	task.spawn(function()
		-- UpdateAsync with max: an out-of-order or older write can never lower a score.
		local function raise(store, v)
			pcall(store.UpdateAsync, store, key, function(old)
				if typeof(old) == "number" and old >= v then
					return nil
				end
				return v
			end)
		end
		if wins > 0 then
			raise(Meta.stores.wins, wins)
		end
		if best > 0 then
			raise(Meta.stores.streak, best)
		end
	end)
end

game:GetService("Players").PlayerRemoving:Connect(function(player)
	tried[player] = nil
end)

return Meta
