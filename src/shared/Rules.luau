--!strict
-- Pure match rules for Pour or Lose! No Roblox services: Lune tests run this file directly.
-- Players are index 1 and 2. Every amount is a whole unit.

local Rules = {}

export type Match = {
	cfg: any,
	round: number,
	score: { number },
	bottle: { number },
	zeroStreak: number,
	idleStreak: number,
	ended: boolean,
	winner: number?, -- 1, 2 or nil
	endReason: string?, -- "win" | "lastcall" | "zeros" | "idle" | "cap"
}

export type RoundInput = {
	pour: { number }, -- ordinary committed pours
	idle: { boolean }?, -- true when that player never touched Pour this round
	perfect: { boolean }?, -- armed Perfect Pour
	steal: { boolean }?, -- armed Cup Steal
}

local function clampPour(n: number, max: number): number
	n = math.floor(tonumber(n) or 0)
	return math.clamp(n, 0, max)
end
Rules.clampPour = clampPour

-- One frame of the hold-to-pour draft. Pour Back wins when both are held. Float units; the client
-- sends math.floor of the result and the server clamps again.
function Rules.stepDraft(draft: number, dt: number, pour: boolean, back: boolean, cfg: any, cap: number): number
	if back then
		draft -= cfg.POUR_BACK_RATE * dt
	elseif pour then
		draft += cfg.POUR_RATE * dt
	end
	return math.clamp(draft, 0, cap)
end

function Rules.newMatch(cfg: any): Match
	return {
		cfg = cfg,
		round = 1,
		score = { 0, 0 },
		bottle = { cfg.BOTTLE, cfg.BOTTLE },
		zeroStreak = 0,
		idleStreak = 0,
		ended = false,
		winner = nil,
		endReason = nil,
	}
end

-- Settle one round. Mutates m and returns what the reveal needs.
function Rules.settle(m: Match, input: RoundInput)
	assert(not m.ended, "match already ended")
	local cfg = m.cfg
	local before = { m.bottle[1], m.bottle[2] }
	local pour = { clampPour(input.pour[1], before[1]), clampPour(input.pour[2], before[2]) }
	local perfect = input.perfect or { false, false }
	local steal = input.steal or { false, false }

	-- Perfect Pour first: exactly one armed means opponent's ordinary pour + 1.
	local scored = { pour[1], pour[2] }
	local spent = { pour[1], pour[2] }
	local perfectUsed = { false, false }
	local perfectCanceled = perfect[1] and perfect[2]
	if not perfectCanceled then
		for i = 1, 2 do
			if perfect[i] then
				local j = 3 - i
				scored[i] = pour[j] + 1
				spent[i] = math.min(scored[i], before[i])
				perfectUsed[i] = true
			end
		end
	end

	-- Cup Steal (owner 2026-12-07): take the rival's whole cup into yours, after Perfect Pour.
	-- Both armed cancel and keep charges; an empty rival cup fails and keeps the charge.
	local took = { 0, 0 }
	local stealUsed = { false, false }
	local stealFail = { false :: string | false, false :: string | false } -- false or "empty" (no nil holes: it crosses remotes)
	local stealCanceled = steal[1] and steal[2]
	if not stealCanceled then
		for i = 1, 2 do
			if steal[i] then
				local j = 3 - i
				if scored[j] <= 0 then
					stealFail[i] = "empty"
				else
					took[i] = scored[j]
					scored[i] += scored[j]
					scored[j] = 0
					stealUsed[i] = true
				end
			end
		end
	end

	m.bottle[1] = before[1] - spent[1]
	m.bottle[2] = before[2] - spent[2]

	local roundWinner: number? = nil
	if scored[1] > scored[2] then
		roundWinner = 1
	elseif scored[2] > scored[1] then
		roundWinner = 2
	end
	if roundWinner then
		m.score[roundWinner] += 1
	end

	local result = {
		round = m.round,
		pour = pour,
		scored = scored,
		perfectUsed = perfectUsed,
		perfectCanceled = perfectCanceled,
		roundWinner = roundWinner,
		bottleAfterPour = { m.bottle[1], m.bottle[2] },
		steal = took, -- units each player took from the other's cup
		stealUsed = stealUsed,
		stealFail = stealFail,
		stealCanceled = stealCanceled,
		refilled = false,
	}

	if roundWinner and m.score[roundWinner] >= cfg.WIN_TARGET then
		m.ended, m.winner, m.endReason = true, roundWinner, "win"
	end

	-- Deadlock guards. A positive pour resets the 0-0 counter.
	if not m.ended then
		if pour[1] == 0 and pour[2] == 0 and not perfectUsed[1] and not perfectUsed[2] then
			m.zeroStreak += 1
		else
			m.zeroStreak = 0
		end
		local idle = input.idle or { false, false }
		if idle[1] and idle[2] then
			m.idleStreak += 1
		else
			m.idleStreak = 0
		end
		if m.idleStreak >= cfg.IDLE_LIMIT then
			m.ended, m.endReason = true, "idle"
		elseif m.zeroStreak >= cfg.ZERO_LIMIT then
			m.ended, m.endReason = true, "zeros"
		elseif m.round >= cfg.ROUND_CAP then
			m.ended, m.endReason = true, "cap"
		end
	end

	if not m.ended and m.bottle[1] == 0 and m.bottle[2] == 0 then
		m.bottle[1], m.bottle[2] = cfg.BOTTLE, cfg.BOTTLE
		result.refilled = true
	end

	result.bottle = { m.bottle[1], m.bottle[2] }
	result.score = { m.score[1], m.score[2] }
	result.ended = m.ended
	result.winner = m.winner
	result.endReason = m.endReason
	if not m.ended then
		m.round += 1
	end
	return result
end

-- Last Call: one bottle empty and that player cannot arm anything.
-- If the other player can pour 1 per round until they reach the target, the match is decided.
-- canArm[i] says whether player i holds a usable ability charge.
function Rules.lastCallWinner(m: Match, canArm: { boolean }?): number?
	local arm = canArm or { false, false }
	for i = 1, 2 do
		local j = 3 - i
		if m.bottle[i] == 0 and m.bottle[j] > 0 and not arm[i] then
			local needed = m.cfg.WIN_TARGET - m.score[j]
			if m.bottle[j] >= needed then
				return j
			end
		end
	end
	return nil
end

function Rules.endByLastCall(m: Match, winner: number)
	m.score[winner] = m.cfg.WIN_TARGET
	m.ended, m.winner, m.endReason = true, winner, "lastcall"
end

-- rand(): number in [0,1). Returns the index into cfg.PRIZES (1 = most common).
function Rules.rollPrizeTier(cfg: any, rand: () -> number): number
	local total = 0
	for _, p in cfg.PRIZES do
		total += p.weight
	end
	local r = rand() * total
	for i, p in cfg.PRIZES do
		r -= p.weight
		if r < 0 then
			return i
		end
	end
	return 1
end

function Rules.rollPrize(cfg: any, rand: () -> number): number
	return cfg.PRIZES[Rules.rollPrizeTier(cfg, rand)].coins
end

-- Practice Bot pour. Uses only its own bottle, the public score and the round. Never the player's draft.
function Rules.botPour(m: Match, botIdx: number, rand: () -> number): number
	local cfg = m.cfg
	local mine = m.bottle[botIdx]
	if mine <= 0 then
		return 0
	end
	local need = cfg.WIN_TARGET - m.score[botIdx]
	local theirNeed = cfg.WIN_TARGET - m.score[3 - botIdx]
	local share = mine / math.max(need, 1)
	local amt
	if need == 1 then
		amt = (rand() < 0.55) and mine or share * (0.8 + rand() * 0.9)
	elseif theirNeed == 1 then
		-- Defend match point hard, but keep juice: emptying the bottle would hand over a Last Call win.
		amt = share * (1 + rand() * 0.8)
	elseif rand() < 0.2 then
		amt = rand() * share * 0.4 -- bait round
	else
		amt = share * (0.6 + rand() * 0.9)
	end
	return clampPour(math.floor(amt + 0.5), mine)
end

return Rules
