-- Run: lune run tests/run.luau
local Config = require("../src/shared/Config")
local Rules = require("../src/shared/Rules")

local passed, failed = 0, 0
local function check(name, cond)
	if cond then
		passed += 1
	else
		failed += 1
		print("FAIL: " .. name)
	end
end
local function eq(a, b)
	return a[1] == b[1] and a[2] == b[2]
end

-- Worked example from the plan: Alex (1) vs Sam (2), Sam wins 5-2.
do
	local m = Rules.newMatch(Config)
	local rows = {
		{ 38, 4, 1, { 1, 0 }, { 62, 96 } },
		{ 8, 16, 2, { 1, 1 }, { 54, 80 } },
		{ 25, 24, 1, { 2, 1 }, { 29, 56 } },
		{ 10, 20, 2, { 2, 2 }, { 19, 36 } },
		{ 19, 36, 2, { 2, 3 }, { 100, 100 } }, -- both empty: refill
		{ 30, 31, 2, { 2, 4 }, { 70, 69 } },
		{ 10, 20, 2, { 2, 5 }, { 60, 49 } },
	}
	for i, r in rows do
		local res = Rules.settle(m, { pour = { r[1], r[2] } })
		check("example r" .. i .. " winner", res.roundWinner == r[3])
		check("example r" .. i .. " score", eq(res.score, r[4]))
		check("example r" .. i .. " bottle", eq(res.bottle, r[5]))
	end
	check("example refill flagged", m.round == 7)
	check("example ended", m.ended and m.winner == 2 and m.endReason == "win")
end

-- Tie: no point, both pay.
do
	local m = Rules.newMatch(Config)
	local res = Rules.settle(m, { pour = { 30, 30 } })
	check("tie no winner", res.roundWinner == nil and eq(m.score, { 0, 0 }))
	check("tie both pay", eq(m.bottle, { 70, 70 }))
end

-- Pours clamp to the bottle and to whole units.
do
	local m = Rules.newMatch(Config)
	Rules.settle(m, { pour = { 100, 0 } })
	local res = Rules.settle(m, { pour = { 50, 12.9 } })
	check("clamp to empty bottle", res.pour[1] == 0 and res.pour[2] == 12)
	check("all-in leaves 0", m.bottle[1] == 0 and m.bottle[2] == 88)
	check("one empty no refill", not res.refilled)
end

-- Three 0-0 rounds end with no contest; a positive pour resets.
do
	local m = Rules.newMatch(Config)
	Rules.settle(m, { pour = { 0, 0 } })
	Rules.settle(m, { pour = { 0, 0 } })
	Rules.settle(m, { pour = { 0, 1 } })
	check("zero streak reset", m.zeroStreak == 0 and not m.ended)
	Rules.settle(m, { pour = { 0, 0 } })
	Rules.settle(m, { pour = { 0, 0 } })
	Rules.settle(m, { pour = { 0, 0 } })
	check("three zeros end", m.ended and m.endReason == "zeros" and m.winner == nil)
end

-- Griefer who touches Pour but locks 0 every round cannot stall: vs an AFK rival the 0-0 rule ends it
-- in 3 rounds; vs a rival pouring 1 a round the rival wins in WIN_TARGET rounds.
do
	local m = Rules.newMatch(Config)
	while not m.ended do
		Rules.settle(m, { pour = { 0, 0 }, idle = { true, false } })
	end
	check("0-griefer vs AFK ends at ZERO_LIMIT", m.endReason == "zeros" and m.round == Config.ZERO_LIMIT)
	m = Rules.newMatch(Config)
	while not m.ended do
		Rules.settle(m, { pour = { 1, 0 } })
	end
	check("0-griefer loses in WIN_TARGET rounds", m.winner == 1 and m.round == Config.WIN_TARGET)
end

-- Two mutual idle rounds end with no contest.
do
	local m = Rules.newMatch(Config)
	Rules.settle(m, { pour = { 0, 0 }, idle = { true, true } })
	Rules.settle(m, { pour = { 0, 0 }, idle = { true, true } })
	check("idle end", m.ended and m.endReason == "idle")
end

-- Both empty at 4-4: refill, score kept.
do
	local m = Rules.newMatch(Config)
	m.score = { 4, 4 }
	m.bottle = { 10, 10 }
	local res = Rules.settle(m, { pour = { 10, 10 } })
	check("4-4 tie refill", res.refilled and eq(m.bottle, { 100, 100 }) and eq(m.score, { 4, 4 }))
	check("match point stays open", not m.ended)
end

-- Fifth win ends at once, no refill.
do
	local m = Rules.newMatch(Config)
	m.score = { 4, 3 }
	m.bottle = { 5, 5 }
	local res = Rules.settle(m, { pour = { 5, 5 } })
	check("tie at 4-3 no win", not m.ended)
	m.bottle = { 5, 0 }
	res = Rules.settle(m, { pour = { 1, 0 } })
	check("fifth win ends", m.ended and m.winner == 1 and not res.refilled)
end

-- Round cap.
do
	local m = Rules.newMatch(Config)
	m.round = Config.ROUND_CAP
	Rules.settle(m, { pour = { 1, 1 } })
	check("round cap", m.ended and m.endReason == "cap")
end

-- Perfect Pour: opponent + 1, spend capped by bottle, both armed cancel.
do
	local m = Rules.newMatch(Config)
	m.bottle = { 8, 60 }
	local res = Rules.settle(m, { pour = { 0, 42 }, perfect = { true, false } })
	check("perfect scores 43", res.scored[1] == 43 and res.roundWinner == 1)
	check("perfect spends bottle only", m.bottle[1] == 0 and m.bottle[2] == 18)

	m = Rules.newMatch(Config)
	res = Rules.settle(m, { pour = { 0, 100 }, perfect = { true, false } })
	check("perfect 100+1", res.scored[1] == 101 and res.roundWinner == 1)

	m = Rules.newMatch(Config)
	res = Rules.settle(m, { pour = { 20, 30 }, perfect = { true, true } })
	check("perfect cancel", res.perfectCanceled and res.roundWinner == 2 and not res.perfectUsed[1])
end

-- Cup Steal: take the rival's whole cup; both armed cancel; empty cup keeps the charge.
do
	local m = Rules.newMatch(Config)
	local res = Rules.settle(m, { pour = { 10, 40 }, steal = { true, false } })
	check("steal takes cup", res.steal[1] == 40 and eq(res.scored, { 50, 0 }) and res.roundWinner == 1)
	check("steal bottles unchanged", eq(m.bottle, { 90, 60 }) and res.stealUsed[1])

	m = Rules.newMatch(Config)
	res = Rules.settle(m, { pour = { 10, 0 }, steal = { true, false } })
	check("steal empty cup kept", res.stealFail[1] == "empty" and not res.stealUsed[1] and res.roundWinner == 1)

	m = Rules.newMatch(Config)
	res = Rules.settle(m, { pour = { 20, 30 }, steal = { true, true } })
	check("both steal cancel", res.stealCanceled and not res.stealUsed[1] and not res.stealUsed[2] and res.roundWinner == 2)

	m = Rules.newMatch(Config)
	res = Rules.settle(m, { pour = { 0, 30 }, steal = { true, false }, perfect = { false, true } })
	check("steal beats perfect", eq(res.scored, { 1, 0 }) and res.roundWinner == 1 and res.perfectUsed[2])

	m = Rules.newMatch(Config)
	m.score = { 4, 0 }
	res = Rules.settle(m, { pour = { 0, 30 }, steal = { true, false } })
	check("steal wins match", m.ended and m.winner == 1 and res.stealUsed[1])
end

-- Last Call.
do
	local m = Rules.newMatch(Config)
	m.bottle = { 0, 2 }
	m.score = { 2, 2 }
	check("last call not decided", Rules.lastCallWinner(m) == nil)
	m.bottle = { 0, 3 }
	m.score = { 2, 3 }
	check("last call decided", Rules.lastCallWinner(m) == 2)
	check("last call blocked by charge", Rules.lastCallWinner(m, { true, false }) == nil)
end

-- Prize roll weights and bot legality.
do
	check("prize low", Rules.rollPrize(Config, function() return 0 end) == 100)
	check("prize mid", Rules.rollPrize(Config, function() return 0.6 end) == 200)
	check("prize top", Rules.rollPrize(Config, function() return 0.99 end) == 1000)
	check("prize tier top", Rules.rollPrizeTier(Config, function() return 0.99 end) == #Config.PRIZES)
	local m = Rules.newMatch(Config)
	local ok = true
	for _ = 1, 2000 do
		m.bottle[2] = math.random(0, 100)
		m.score = { math.random(0, 4), math.random(0, 4) }
		local p = Rules.botPour(m, 2, math.random)
		if p < 0 or p > m.bottle[2] or p ~= math.floor(p) then
			ok = false
		end
	end
	check("bot pour legal", ok)
end

-- Hold-to-pour draft with Pour Back (owner: back at half speed, back wins when both are held).
do
	local d = Rules.stepDraft(0, 1, true, false, Config, 100)
	check("pour 1 s = POUR_RATE", d == Config.POUR_RATE)
	d = Rules.stepDraft(d, 1, false, true, Config, 100)
	check("back 1 s = POUR_BACK_RATE off", d == Config.POUR_RATE - Config.POUR_BACK_RATE)
	check("back is half speed", Config.POUR_BACK_RATE * 2 == Config.POUR_RATE)
	check("both held: back wins", Rules.stepDraft(10, 0.5, true, true, Config, 100) == 10 - Config.POUR_BACK_RATE * 0.5)
	check("back clamps at 0", Rules.stepDraft(3, 1, false, true, Config, 100) == 0)
	check("pour clamps at bottle left", Rules.stepDraft(40, 1, true, false, Config, 45) == 45)
	check("idle keeps draft", Rules.stepDraft(12.5, 1, false, false, Config, 100) == 12.5)
	check("reveal time covers suspense", Config.REVEAL_TIME + 1e-9 >= Config.SUSPENSE_TIME + 2.2)
end

-- Redeem codes: input cleaning, unknown and expired codes.
do
	local Codes = require("../src/server/Codes")
	check("code clean", Codes.clean("  pour 250\n") == "POUR250")
	check("code cap 20", #Codes.clean(string.rep("a", 500)) == 20)
	local c = Codes.find("POUR250", 1796000000) -- 2026-12
	check("code found", c ~= nil and c.cash == 250)
	check("code unknown", select(2, Codes.find("NOPE", 0)) == "unknown")
	check("code expired", select(2, Codes.find("POUR250", c and c.expires or 0)) == "expired")
end

-- New-player tutorial: step derived from game state.
do
	local T = require("../src/shared/TutorialSteps")
	local function at(t)
		t.on = t.on ~= false
		return T.stepFor(t)
	end
	check("tut off shows nothing", at({ on = false }) == nil)
	check("tut lobby = sit down", at({ seated = false }) == 1)
	check("tut waiting hides", at({ seated = true, phase = "Waiting" }) == nil)
	check("tut ready = pour", at({ seated = true, phase = "Ready", round = 0 }) == 2)
	check("tut pour below goal", at({ seated = true, phase = "Choosing", round = 1, poured = 10 }) == 2)
	check("tut pour at goal = lock", at({ seated = true, phase = "Choosing", round = 1, poured = T.POUR_GOAL }) == 3)
	check("tut locked hides", at({ seated = true, phase = "Choosing", round = 1, poured = 30, locked = true }) == nil)
	-- Reveal snapshots already count the next round.
	check("tut first reveal = bigger cup", at({ seated = true, phase = "Reveal", round = 2 }) == 4)
	check("tut auto-lock no pour still reaches 4", at({ seated = true, phase = "Reveal", round = 2, poured = 0 }) == 4)
	check("tut second reveal hides", at({ seated = true, phase = "Reveal", round = 3 }) == nil)
	check("tut round 2 = done", at({ seated = true, phase = "Choosing", round = 2 }) == "done")
	check("tut later rounds hide", at({ seated = true, phase = "Choosing", round = 3 }) == nil)
	check("tut left mid-match = sit down", at({ seated = false, phase = "Choosing", round = 1 }) == 1)
	check("tut results hide", at({ seated = true, phase = "Results", round = 4 }) == nil)
	check("tutorial preview flag is off for release", Config.FORCE_TUTORIAL == false)
end

-- Settings: only known keys with boolean values get through; defaults are a fresh copy.
do
	local Settings = require("../src/server/Settings")
	check("settings non-table", Settings.sanitize("Music") == nil and Settings.sanitize(nil) == nil)
	local s = Settings.sanitize({ Music = false, Sfx = "true", ReducedFlashes = 1, ReducedMotion = true, Admin = true })
	check("settings keeps booleans", s.Music == false and s.ReducedMotion == true)
	check("settings drops non-booleans", s.Sfx == nil and s.ReducedFlashes == nil)
	check("settings drops unknown keys", s.Admin == nil)
	check("settings empty table", next(Settings.sanitize({})) == nil)
	local d = Settings.defaults()
	d.Music = false
	check("settings defaults copy", Settings.DEFAULTS.Music == true and Settings.defaults().Sfx == true)
	check("settings defaults off", Settings.DEFAULTS.ReducedFlashes == false and Settings.DEFAULTS.ReducedMotion == false)
end

-- TROLL: server checks, cooldowns, and stored charges (a purchase is never lost).
do
	local Troll = require("../src/server/Troll")
	local function s(over)
		local t = { buyer = 1, target = 2, kind = "flash", now = 1000, present = true, seated = false, scareOn = false }
		for k, v in over or {} do
			t[k] = v
		end
		return t
	end
	local function why(over)
		return select(2, Troll.check(s(over)))
	end
	check("troll valid", Troll.check(s()) == true)
	check("troll head ends before the target can be trolled again", Config.TROLL.goofyTime < Troll.TARGET_CD)
	check("troll scare on (owner 2026-12-08)", Config.FEATURES.trollScare == true and typeof(Config.TROLL.scareSound) == "number" and Config.TROLL.scareSpeed > 0)
	check("troll goofy valid", Troll.check(s({ kind = "goofy" })) == true)
	check("troll self", why({ target = 1 }) == "self")
	check("troll gone", why({ present = false }) == "gone")
	check("troll has no block switch", Troll.MSG.blocked == nil and Troll.check(s({ blocked = true })) == true)
	check("troll seated", why({ seated = true }) == "seated")
	check("troll unknown kind", why({ kind = "nuke" }) == "kind")
	check("troll non-string kind", why({ kind = 5 }) == "kind")
	check("troll scare off", why({ kind = "scare" }) == "kind")
	check("troll scare on", Troll.check(s({ kind = "scare", scareOn = true })) == true)
	Troll.buyerAt[1] = 1000 - Troll.BUYER_CD + 1
	check("troll buyer cooldown", why() == "buyerCooldown")
	Troll.buyerAt[1] = 1000 - Troll.BUYER_CD
	check("troll buyer cooldown over", Troll.check(s()) == true)
	Troll.targetAt[2] = 1000 - 1
	check("troll target cooldown", why() == "targetCooldown")
	check("troll other buyer same target", why({ buyer = 3 }) == "targetCooldown")
	Troll.buyerAt[1], Troll.targetAt[2] = nil, nil

	-- Fake world: buyer 1, target 2 in the server.
	local now = 5000
	local buyer, target = { UserId = 1 }, { UserId = 2 }
	local profiles = { [buyer] = { charges = { troll = 1 } }, [target] = {} }
	local present = { [2] = target }
	local fired, toasts = {}, {}
	Troll.bind({
		now = function()
			return now
		end,
		find = function(id)
			return present[id]
		end,
		seated = function()
			return false
		end,
		scareOn = false,
		data = {
			get = function(pl)
				return profiles[pl]
			end,
			update = function(pl, fn)
				fn(profiles[pl])
			end,
		},
		fire = function(b, t, kind)
			table.insert(fired, { b, t, kind })
		end,
		toast = function(_, msg)
			table.insert(toasts, msg)
		end,
	})
	local p = profiles[buyer]

	Troll.afterReceipt(buyer) -- paid with no intent (prompt opened some other way)
	check("troll no intent keeps charge", p.charges.troll == 1 and #fired == 0 and #toasts == 1)

	Troll.intents[1] = { target = 2, kind = "flash", t = now - Troll.INTENT_TTL - 1 }
	check("troll expired intent", select(2, Troll.tryFire(buyer)) == "noIntent" and Troll.intents[1] == nil)

	present[2] = nil -- target left before the receipt landed
	Troll.intents[1] = { target = 2, kind = "flash", t = now }
	Troll.afterReceipt(buyer)
	check("troll target gone keeps charge", p.charges.troll == 1 and #fired == 0)
	check("troll target gone tells buyer", toasts[#toasts] == "That player left. Your troll is saved")

	present[2] = target
	check("troll fires", Troll.tryFire(buyer) == true and p.charges.troll == 0 and #fired == 1 and fired[1][3] == "flash")
	check("troll intent spent", Troll.intents[1] == nil)
	check("troll cooldowns stamped", Troll.buyerAt[1] == now and Troll.targetAt[2] == now)
	Troll.intents[1] = { target = 2, kind = "goofy", t = now }
	check("troll no charge left", select(2, Troll.tryFire(buyer)) == "noCharge" and #fired == 1)

	Troll.buyerAt[9], Troll.targetAt[9] = now - Troll.TARGET_CD, now - Troll.TARGET_CD
	Troll.forget(1, now)
	check("troll forget drops intent", Troll.intents[1] == nil)
	check("troll forget keeps live cooldowns", Troll.buyerAt[1] == now and Troll.targetAt[2] == now)
	check("troll forget drops old cooldowns", Troll.buyerAt[9] == nil and Troll.targetAt[9] == nil)
	check("troll cooldown blocks rejoin", select(2, Troll.validate(buyer, 2, "flash")) == "buyerCooldown")
	now += Troll.TARGET_CD
	p.charges.troll = 1
	Troll.intents[1] = { target = 2, kind = "goofy", t = now }
	check("troll fires again after cooldowns", Troll.tryFire(buyer) == true and fired[2][3] == "goofy")
end

-- Dev products: a 0 id turns the product off in game (TROLL reads SOON), so a release build must have all four.
do
	local n = 0
	for key, id in Config.PRODUCTS do
		n += 1
		check("product id set: " .. key, type(id) == "number" and id > 0)
	end
	check("all four products listed", n == 4)
end

-- Daily wheel: shown odds are real (sum 100), and the pointer always stops on the slice the server paid.
-- Same slice-size and landing math as src/client/DailyWheel.client.luau (keep in step).
do
	local W = Config.WHEEL
	local total = 0
	for _, s in W do
		total += s.weight
		check("wheel slice is coins or a chair with dupeCoins", (s.coins or 0) > 0 or (type(s.chair) == "string" and (s.dupeCoins or 0) > 0))
	end
	check("wheel weights add up to 100", math.abs(total - 100) < 1e-6)
	local starts, sizes, sum = {}, {}, 0
	for i, s in W do
		sizes[i] = math.max(math.sqrt(s.weight), 2.4)
		sum += sizes[i]
	end
	local acc = 0
	for i in W do
		sizes[i] = sizes[i] / sum * 360
		starts[i] = acc
		acc += sizes[i]
	end
	local function sliceAt(rot)
		local theta = (-rot) % 360
		for i = #W, 1, -1 do
			if theta >= starts[i] then
				return i
			end
		end
		return 1
	end
	local ok = true
	for slice in W do
		for _, start in { 0, 37.5, -123.4, 359.9, 7200.25 } do
			for _, f in { 0.2, 0.5, 0.8 } do
				local theta = starts[slice] + sizes[slice] * f
				local goal = start + 6 * 360
				goal += (-theta - goal) % 360
				ok = ok and sliceAt(goal) == slice and sliceAt(goal % 360) == slice and goal > start
			end
		end
	end
	check("wheel lands on the granted slice", ok)
end

-- Admin panel: only listed UserIds (or a Studio play-test) get through, on every call.
do
	local Admin = require("../src/server/Admin")
	local OWNER, OTHER = 111, 222
	local ids = { OWNER }
	check("admin listed id", Admin.isAdmin(OWNER, ids, false))
	check("admin other id refused", not Admin.isAdmin(OTHER, ids, false))
	check("admin empty list refused", not Admin.isAdmin(OWNER, {}, false))
	check("admin negative id refused live", not Admin.isAdmin(-1, { -1 }, false))
	check("admin non-number refused", not Admin.isAdmin(tostring(OWNER), ids, false) and not Admin.isAdmin(nil, ids, false))
	check("admin studio test player", Admin.isAdmin(-1, {}, true))
	check("admin config ids is a list", type(Config.ADMIN_IDS) == "table" and #Config.ADMIN_IDS == (function()
		local n = 0
		for _ in Config.ADMIN_IDS do
			n += 1
		end
		return n
	end)())
	for _, id in Config.ADMIN_IDS do
		check("admin config id is a positive integer", type(id) == "number" and id > 0 and id == math.floor(id))
	end

	local profiles = {
		[OWNER] = { coins = 5, charges = { perfect = 0, steal = 0, troll = 0 }, receipts = { r1 = 1 }, wins = 9, _saved = true },
		[OTHER] = { coins = 5, charges = { perfect = 0, steal = 0, troll = 0 }, receipts = {}, wins = 9 },
	}
	local calls = {}
	local edits = 0
	Admin.bind({
		ids = ids,
		isStudio = false,
		ctx = {
			catalog = { drinks = { { id = "water" }, { id = "grape" } }, chairs = { { id = "default" }, { id = "lava" } } },
			defaults = function()
				return { coins = 0, charges = { perfect = 0, steal = 0, troll = 0 }, receipts = {}, wins = 0, tutorialDone = false }
			end,
		},
		edit = function(player, fn)
			edits += 1
			fn(profiles[player.UserId])
			return true
		end,
		actions = {
			flash = function(player)
				table.insert(calls, player.UserId)
				return "flashed"
			end,
		},
	})
	local owner, other = { UserId = OWNER }, { UserId = OTHER }

	check("admin non-admin edit refused", Admin.handle(other, "coins") == nil and profiles[OTHER].coins == 5 and edits == 0)
	check("admin non-admin action refused", Admin.handle(other, "flash") == nil and #calls == 0)
	check("admin non-admin reset refused", Admin.handle(other, "resetData") == nil and profiles[OTHER].wins == 9)
	check("admin unknown op ignored", Admin.handle(owner, "nope") == nil and Admin.handle(owner, "__index") == nil)
	check("admin non-string op ignored", Admin.handle(owner, 5) == nil and Admin.handle(owner, nil) == nil and edits == 0)
	check("admin coins", Admin.handle(owner, "coins") == "Done" and profiles[OWNER].coins == 1005)
	check("admin edits only the caller", profiles[OTHER].coins == 5)
	check("admin action runs for caller", Admin.handle(owner, "flash") == "flashed" and calls[1] == OWNER and #calls == 1)
	Admin.handle(owner, "perfect")
	Admin.handle(owner, "troll")
	check("admin charges", profiles[OWNER].charges.perfect == 3 and profiles[OWNER].charges.troll == 3)
	profiles[OWNER].drinks, profiles[OWNER].chairs = { water = true }, { default = true }
	Admin.handle(owner, "unlockSkins")
	check("admin unlock skins all", profiles[OWNER].drinks.grape and profiles[OWNER].chairs.lava)
	Admin.handle(owner, "resetSkins")
	check("admin reset skins", profiles[OWNER].drinks.grape == nil and profiles[OWNER].equipped.chair == "default")
	Admin.handle(owner, "resetData")
	local r = profiles[OWNER]
	check("admin reset data", r.coins == 0 and r.wins == 0 and r.charges.perfect == 0 and r.drinks == nil and r.tutorialDone == false)
	check("admin reset keeps receipts", r.receipts.r1 == 1)
	check("admin reset keeps private keys", r._saved == true)

	local studio = { UserId = -1 }
	Admin.bind({ ids = {}, isStudio = true, ctx = {}, edit = function()
		return false
	end, actions = {} })
	check("admin studio no profile yet", Admin.handle(studio, "coins") == "Profile not loaded yet")
	Admin.bind({ ids = {}, isStudio = false, ctx = {}, edit = function()
		error("must not run")
	end, actions = {} })
	check("admin live empty list refuses all", Admin.handle(owner, "coins") == nil and Admin.handle(studio, "coins") == nil)
end

print(("%d passed, %d failed"):format(passed, failed))
if failed > 0 then
	error("tests failed")
end
