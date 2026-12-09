-- Owner-only admin panel: the access check and the profile edits. AdminService wires it to the
-- "Admin" remote; AdminClient draws the panel. Pure (no game access), so Lune tests can require it.
-- Every remote call goes through Admin.handle, which checks the caller's UserId first.
-- No op takes an argument from the client: each one only touches the caller (their own profile,
-- their own table, their own screen), with amounts fixed here on the server.

local Admin = {}

-- Server-side functions other scripts register (their locals): goofy(player), botMatch(player),
-- endBot(player, win). Empty in tests unless faked.
Admin.hooks = {}

-- ids: Config.ADMIN_IDS (UserIds, never usernames: names can change). Any Studio play-test counts as
-- admin: its test players get odd or negative ids, and only the place's editors can run Studio.
function Admin.isAdmin(userId, ids, isStudio)
	if isStudio == true then
		return true
	end
	if type(userId) ~= "number" or userId <= 0 or type(ids) ~= "table" then
		return false
	end
	return table.find(ids, userId) ~= nil
end

-- Profile edits: op -> fn(profile, ctx). ctx = { catalog = Catalog, defaults = fn() -> fresh profile }.
-- Never touches wins, streak or bestStreak except in resetData: leaderboard scores never go back down.
Admin.EDITS = {
	coins = function(p)
		p.coins += 1000
	end,
	coinsZero = function(p)
		p.coins = 0
	end,
	perfect = function(p)
		p.charges.perfect += 3
	end,
	steal = function(p)
		p.charges.steal += 3
	end,
	troll = function(p)
		p.charges.troll += 3
	end,
	chargesZero = function(p)
		p.charges.perfect, p.charges.steal, p.charges.troll = 0, 0, 0
	end,
	unlockSkins = function(p, ctx)
		for _, d in ctx.catalog.drinks do
			p.drinks[d.id] = true
		end
		for _, c in ctx.catalog.chairs do
			p.chairs[c.id] = true
		end
	end,
	resetSkins = function(p)
		p.drinks = { water = true }
		p.chairs = { default = true }
		p.equipped = { drink = "water", chair = "default" }
	end,
	tutorial = function(p)
		p.tutorialDone = false
	end,
	codes = function(p)
		p.codes = {}
		p.groupClaimed = false
	end,
	daily = function(p)
		p.winDay, p.botDay, p.botEarned = "", "", 0
	end,
	-- Back to a new player's profile. Keeps receipts (ProcessReceipt's dedupe: wiping it would let a
	-- retried receipt grant twice) and the _ keys PlayerData keeps for itself.
	resetData = function(p, ctx)
		local fresh = ctx.defaults()
		fresh.receipts = p.receipts
		for k in p do
			if string.sub(k, 1, 1) ~= "_" then
				p[k] = nil
			end
		end
		for k, v in fresh do
			p[k] = v
		end
	end,
}

-- env = { ids, isStudio, ctx, edit(player, fn) -> bool (PlayerData.update), actions = { op -> fn(player) -> msg? } }
local env
function Admin.bind(e)
	env = e
end

-- Runs one admin op for the caller. Returns nil (no reply at all) for a non-admin, a non-string or an
-- unknown op; otherwise a short status message for the panel.
function Admin.handle(player, op)
	if not env or not Admin.isAdmin(player.UserId, env.ids, env.isStudio) then
		return nil
	end
	if type(op) ~= "string" then
		return nil
	end
	local e = Admin.EDITS[op]
	if e then
		return env.edit(player, function(p)
			e(p, env.ctx)
		end) and "Done" or "Profile not loaded yet"
	end
	local a = env.actions[op]
	if a then
		return a(player) or "Done"
	end
	return nil
end

return Admin
