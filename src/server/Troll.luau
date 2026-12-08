-- TROLL: a paid mild prank on another player in the lobby (one short flash, or a goofy head for a few
-- seconds). Shared by ShopService (intents, stored charges) and PurchaseService (receipts).
-- Every purchase becomes a stored charge first; a charge is only spent when the troll really fires,
-- so a target who left, sat down or opted out never costs the buyer anything.
-- No game access at the top level and no requires: ShopService wires the world in with Troll.bind,
-- and tests wire fakes.

local Troll = {}

Troll.KINDS = { flash = true, goofy = true } -- "scare" only while Config.FEATURES.trollScare is on
Troll.BUYER_CD = 30 -- seconds between trolls sent by one buyer
Troll.TARGET_CD = 60 -- seconds before the same player can be trolled again
Troll.INTENT_TTL = 180 -- an older intent (prompt left open, rejoin) is dropped; the charge stays
Troll.GOOFY_TIME = 5

Troll.MSG = {
	kind = "Pick a troll first",
	self = "You can't troll yourself",
	gone = "That player left",
	blocked = "That player blocks trolls",
	seated = "They're in a match. Try when they're back in the lobby",
	buyerCooldown = "Wait a moment before your next troll",
	targetCooldown = "They were just trolled. Try again soon",
	noIntent = "Troll saved. Pick a player in the TROLL menu to use it",
	noCharge = "No troll left",
}

Troll.intents = {} -- buyer userId -> { target = userId, kind = string, t = clock }
Troll.buyerAt = {} -- buyer userId -> clock of their last troll
Troll.targetAt = {} -- target userId -> clock of the last troll on them

-- Pure check. s = { buyer, target, kind, now, present, blocked, seated, scareOn }.
-- Returns true, or false and a Troll.MSG key.
function Troll.check(s)
	if s.kind == "scare" then
		if not s.scareOn then
			return false, "kind"
		end
	elseif not Troll.KINDS[s.kind] then
		return false, "kind"
	end
	if s.target == s.buyer then
		return false, "self"
	end
	if not s.present then
		return false, "gone"
	end
	if s.blocked then
		return false, "blocked"
	end
	if s.seated then
		return false, "seated"
	end
	if Troll.buyerAt[s.buyer] and s.now - Troll.buyerAt[s.buyer] < Troll.BUYER_CD then
		return false, "buyerCooldown"
	end
	if Troll.targetAt[s.target] and s.now - Troll.targetAt[s.target] < Troll.TARGET_CD then
		return false, "targetCooldown"
	end
	return true
end

-- The buyer's live intent, or nil (missing or expired; an expired one is dropped).
function Troll.intent(buyerId, now)
	local it = Troll.intents[buyerId]
	if it and now - it.t > Troll.INTENT_TTL then
		Troll.intents[buyerId] = nil
		return nil
	end
	return it
end

-- env = { now(), find(userId) -> Player?, blocked(Player), seated(Player), scareOn,
--         data = PlayerData-like { get, update }, fire(buyer, target, kind), toast(player, msg) }
local env
function Troll.bind(e)
	env = e
end

-- Checks a (buyer, targetId, kind) against the live world.
function Troll.validate(buyer, targetId, kind)
	local target = env.find(targetId)
	return Troll.check({
		buyer = buyer.UserId,
		target = targetId,
		kind = kind,
		now = env.now(),
		present = target ~= nil,
		blocked = target ~= nil and env.blocked(target),
		seated = target ~= nil and env.seated(target),
		scareOn = env.scareOn,
	})
end

-- Spend one stored charge on the buyer's intent. Every check runs again right here, with no yield
-- between the check and the spend. Returns true if the troll fired, else false and a Troll.MSG key.
function Troll.tryFire(buyer)
	if not env then
		return false, "noIntent"
	end
	local p = env.data.get(buyer)
	if not p or (p.charges.troll or 0) <= 0 then
		return false, "noCharge"
	end
	local now = env.now()
	local it = Troll.intent(buyer.UserId, now)
	if not it then
		return false, "noIntent"
	end
	local ok, why = Troll.validate(buyer, it.target, it.kind)
	if not ok then
		return false, why
	end
	Troll.intents[buyer.UserId] = nil
	-- shortcut: the spend saves on the next autosave or leave, so a server crash in between hands the
	-- charge back (buyer's favour, never a lost purchase); save here first if that ever matters.
	env.data.update(buyer, function(q)
		q.charges.troll -= 1
	end)
	Troll.buyerAt[buyer.UserId] = now
	Troll.targetAt[it.target] = now
	env.fire(buyer, env.find(it.target), it.kind)
	return true
end

-- After a troll receipt is saved as a charge: fire it now, or tell the buyer it is kept.
function Troll.afterReceipt(buyer)
	local fired, why = Troll.tryFire(buyer)
	if not fired and env then
		env.toast(buyer, why == "noIntent" and Troll.MSG.noIntent or (Troll.MSG[why] or "") .. ". Your troll is saved")
	end
end

-- A player left: drop their intent and any cooldown that has run out (keeps the tables small).
-- Live cooldowns stay, so leaving and rejoining never skips one.
function Troll.forget(userId, now)
	Troll.intents[userId] = nil
	for id, t in Troll.buyerAt do
		if now - t >= Troll.BUYER_CD then
			Troll.buyerAt[id] = nil
		end
	end
	for id, t in Troll.targetAt do
		if now - t >= Troll.TARGET_CD then
			Troll.targetAt[id] = nil
		end
	end
end

return Troll
