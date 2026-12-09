-- Saved player profiles: coins, wins, streaks, drinks, group gift, bot daily cap.
-- One server owns a profile at a time (session lock in the record). Saves use UpdateAsync with retries.
-- If DataStores are unavailable (Studio without API access), profiles run in memory and the shop stays locked.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Settings = require(script.Parent.Settings)

-- Studio uses its own store so test data never mixes with live players.
local STORE_NAME = "PourOrLose_v1" .. (RunService:IsStudio() and "_studio" or "")
local STUDIO_TEST_CHARGES = 3
local LOCK_STALE = 120 -- seconds: a lock older than this is from a dead server
local SCHEMA = 1 -- profile shape version (defaults().v); a server never loads or overwrites a newer one
local AUTOSAVE = 40 -- at most LOCK_STALE / 3, so a live lock never looks stale
local STUDIO_TEST_COINS = 1000

local PlayerData = {}
PlayerData.changed = Instance.new("BindableEvent") -- fires (player, profile)

local store
do
	local ok = pcall(function()
		store = DataStoreService:GetDataStore(STORE_NAME)
	end)
	if not ok then
		store = nil
	end
end

local profiles: { [Player]: any } = {}
local loading: { [Player]: boolean } = {}
local jobId = game.JobId ~= "" and game.JobId or ("studio-" .. tostring(math.random(1, 1e9)))
-- One token per load, so a quick rejoin to this same server never mistakes the old session's lock for its own.
local sessions: { [Player]: string } = {}

local function defaults()
	return {
		v = SCHEMA,
		coins = 0,
		wins = 0,
		streak = 0,
		bestStreak = 0,
		lostStreak = 0, -- last streak a loss ended; the Streak Saver restores it
		drinks = { water = true },
		chairs = { default = true },
		equipped = { drink = "water", chair = "default" },
		groupClaimed = false,
		codes = {}, -- redeemed code -> os.time()
		charges = { perfect = 0, steal = 0, troll = 0 }, -- troll: bought TROLLs not fired yet
		receipts = {}, -- PurchaseId -> os.time(), so a retried receipt never grants twice
		botDay = "",
		botEarned = 0,
		tutorialDone = false, -- first-match guide finished
		winDay = "", -- UTC day of the last daily first-win bonus
		wheelDay = "", -- UTC day of the last free daily wheel spin
		lastDay = "", -- UTC day of the last visit (return analytics)
		days = 0, -- distinct UTC days played
		onboard = 0, -- highest analytics onboarding-funnel step logged
		settings = Settings.defaults(), -- Music / Sfx / ReducedFlashes / ReducedMotion
	}
end

PlayerData.defaults = defaults -- Admin panel: "reset my data"

local function reconcile(data)
	if data.onboard == nil then
		-- Profile from before these fields: a returning player, not a new one.
		data.onboard = 99
		data.tutorialDone = (data.wins or 0) > 0
	end
	local d = defaults()
	for k, v in d do
		if data[k] == nil then
			data[k] = v
		end
	end
	for _, k in { "drinks", "chairs", "equipped", "charges", "settings" } do
		for kk, v in d[k] do
			if data[k][kk] == nil then
				data[k][kk] = v -- nested fields added after the record was written
			end
		end
	end
	data.blockTrolls = nil -- old "Block trolls on me" switch, removed 2026-12-08 (owner)
	data.drinks.water = true
	data.chairs.default = true -- the free chair (older saves called it "diner")
	if RunService:IsStudio() and data.charges.perfect + data.charges.steal == 0 then
		-- shortcut: Studio-only test charges (separate _studio store) so abilities can be tested
		data.charges.perfect, data.charges.steal = STUDIO_TEST_CHARGES, STUDIO_TEST_CHARGES
	end
	return data
end

local function retry(fn)
	for attempt = 1, 4 do
		local ok, res = pcall(fn)
		if ok then
			return true, res
		end
		warn("[PlayerData] attempt " .. attempt .. " failed: " .. tostring(res))
		if string.find(tostring(res), "403", 1, true) then
			break -- no access (e.g. Studio API access off): retrying won't help
		end
		task.wait(attempt * 1.5)
	end
	return false
end

local function key(player)
	return "u_" .. player.UserId
end

function PlayerData.get(player)
	return profiles[player]
end

-- True once the profile is loaded and saving works. Economy actions wait for this.
-- In Studio a temporary profile also counts, so the shop can be tested without API access.
function PlayerData.ready(player)
	local p = profiles[player]
	return p ~= nil and (p._saved == true or RunService:IsStudio())
end

local function load(player)
	if not store then
		local p = defaults()
		p._saved = false
		return p
	end
	local function temp()
		local p = defaults()
		p._saved = false
		if RunService:IsStudio() then
			p.coins = STUDIO_TEST_COINS -- shortcut: Studio-only test balance; never reaches a live server
		end
		return p
	end
	-- Keep trying until a dead server's lock goes stale (26 x 5 s > LOCK_STALE), so a quick rejoin
	-- after a crash still loads the real profile instead of a temporary one that never saves.
	local token = jobId .. ":" .. tostring(os.clock()) .. ":" .. tostring(math.random(1, 1e9))
	sessions[player] = token
	for _ = 1, 26 do
		local stolen, newer = false, false
		local ok, data = retry(function()
			return store:UpdateAsync(key(player), function(old)
				old = old or defaults()
				if (tonumber(old.v) or 1) > SCHEMA then
					newer = true
					return nil -- written by a newer release (rollback?): don't touch it
				end
				local lock = old._lock
				if lock and lock.s ~= token and os.time() - lock.t < LOCK_STALE then
					stolen = true
					return nil -- another session (any server, this one included) still owns it; don't write
				end
				old._lock = { job = jobId, s = token, t = os.time() }
				return old
			end)
		end)
		if not ok then
			break
		end
		if newer then
			warn("[PlayerData] " .. player.Name .. " has a newer profile version; using a temporary profile")
			break
		end
		if not stolen and data then
			local p = reconcile(data)
			p._lock = nil
			p._saved = true
			return p
		end
		task.wait(5) -- wait for the other server to release
	end
	warn("[PlayerData] could not load " .. player.Name .. "; using a temporary profile")
	return temp()
end

local function deepCopy(t)
	local c = {}
	for k, v in t do
		c[k] = type(v) == "table" and deepCopy(v) or v
	end
	return c
end

-- Players whose final (lock-releasing) save has started. Later autosaves and commits must not
-- write again, or they would re-take the lock and block the player's next server.
local releasing = {}
-- Players with a real-money commit in flight; the leave save waits for it so it never writes a pre-grant snapshot.
local committing: { [Player]: number } = {}
local commitBusy: { [Player]: boolean } = {} -- one commit at a time per player (see PlayerData.commit)
local closing = false -- BindToClose started: the leave save's wait for a commit is capped

local function save(player, release, data)
	local p = profiles[player]
	if not p or not p._saved or not store then
		return
	end
	if release then
		releasing[player] = true
		local t0 = os.clock()
		-- A normal leave waits for the commit to finish (its retries included), so the release save never
		-- overwrites a grant already reported as granted. Shutdown caps it to fit inside BindToClose's 30 s.
		while committing[player] and (not closing or os.clock() - t0 < 8) do
			task.wait(0.1)
		end
	elseif releasing[player] then
		return false
	end
	local wrote = false
	local ok = retry(function()
		store:UpdateAsync(key(player), function(old)
			-- Snapshot at write time, deep, so no later in-memory change is half-captured.
			local copy = data or deepCopy(p)
			copy._saved = nil
			local token = sessions[player]
			if not old or not old._lock or old._lock.s ~= token then
				wrote = false
				return nil -- lost the lock (stolen, or released by a newer session); never overwrite
			end
			if not release and releasing[player] then
				wrote = false
				return nil -- the leave save started while this one waited
			end
			if not release and not data and committing[player] then
				wrote = false
				return nil -- autosave of a pre-grant snapshot during a real-money commit
			end
			copy._lock = (not release) and { job = jobId, s = token, t = os.time() } or nil
			wrote = true
			return copy
		end)
	end)
	return ok and wrote
end

-- Real-money grants: apply fn to a copy, save the copy, and only on success apply fn to the
-- live profile. A failed save leaves memory and the store untouched. Returns true on success.
function PlayerData.commit(player, fn)
	-- One at a time: each commit saves a whole copy, so two at once would each write a copy missing the other's grant.
	while commitBusy[player] do
		task.wait(0.05)
	end
	local p = profiles[player]
	if not p or not p._saved then
		return false
	end
	local copy = deepCopy(p)
	copy._saved = nil
	if not pcall(fn, copy) then
		return false
	end
	commitBusy[player] = true
	committing[player] = (committing[player] or 0) + 1
	local okSave, saved = pcall(save, player, false, copy)
	local ok = okSave and saved == true
	if ok then
		pcall(fn, p) -- already ran cleanly on the copy; pcall so the counters below always clear (the leave save waits on them)
	end
	committing[player] = committing[player] > 1 and committing[player] - 1 or nil
	commitBusy[player] = nil
	if not ok then
		return false
	end
	PlayerData.changed:Fire(player, p)
	return true
end

-- Strict check for real-money grants: the profile must be loaded from the DataStore.
function PlayerData.durable(player)
	local p = profiles[player]
	return p ~= nil and p._saved == true
end

-- Change a profile through this, so saves and listeners stay in step.
function PlayerData.update(player, fn)
	local p = profiles[player]
	if not p then
		return false
	end
	fn(p)
	PlayerData.changed:Fire(player, p)
	return true
end

function PlayerData.utcDay()
	return os.date("!%Y-%m-%d")
end

local function onAdded(player)
	if loading[player] or profiles[player] then
		return -- PlayerAdded and the startup loop can both fire for one player
	end
	loading[player] = true
	local okLoad, p = pcall(load, player)
	loading[player] = nil
	if not okLoad then
		warn("[PlayerData] load error for " .. player.Name .. ": " .. tostring(p))
		p = defaults()
		p._saved = false
	end
	if not player.Parent then
		-- Left while loading: release the lock we took.
		if p._saved then
			profiles[player] = p
			save(player, true)
			profiles[player] = nil
			releasing[player] = nil
		end
		sessions[player] = nil
		return
	end
	profiles[player] = p
	PlayerData.changed:Fire(player, p)
end
Players.PlayerAdded:Connect(onAdded)
for _, player in Players:GetPlayers() do
	task.spawn(onAdded, player)
end

Players.PlayerRemoving:Connect(function(player)
	task.wait() -- let other PlayerRemoving handlers (TableService streak reset) change the profile first
	while loading[player] do
		task.wait(0.2)
	end
	save(player, true)
	profiles[player] = nil
	releasing[player] = nil
	sessions[player] = nil
end)

task.spawn(function()
	while true do
		task.wait(AUTOSAVE)
		for player in profiles do
			task.delay(math.random() * 8, save, player, false) -- staggered, not every player in the same second
		end
	end
end)

game:BindToClose(function()
	closing = true
	if RunService:IsStudio() and not store then
		return
	end
	local n = 0
	for player in profiles do
		if releasing[player] then
			continue -- PlayerRemoving is already writing the final save
		end
		n += 1
		task.spawn(function()
			save(player, true)
			n -= 1
		end)
	end
	local t0 = os.clock()
	while (n > 0 or next(profiles)) and os.clock() - t0 < 25 do -- also waits for PlayerRemoving's saves
		task.wait(0.2)
	end
end)

return PlayerData
