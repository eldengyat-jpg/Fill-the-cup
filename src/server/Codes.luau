-- Redeem codes. Server only: Shared replicates to every client, so the list must never live there.
-- Rewards are cash only. Each code works once per player (PlayerData p.codes).

local Codes = {}

-- code (uppercase, no spaces) -> { cash, expires (unix seconds, UTC) }
Codes.list = {
	POUR250 = { cash = 250, expires = 1814400000 }, -- 2027-07-01 00:00 UTC
}

-- Trim, drop spaces, uppercase, cap at 20 characters.
function Codes.clean(raw: string): string
	return string.sub(string.upper((string.gsub(string.sub(raw, 1, 64), "%s", ""))), 1, 20)
end

-- Returns the code entry, or nil and "unknown" / "expired".
function Codes.find(code: string, now: number)
	local c = Codes.list[code]
	if not c then
		return nil, "unknown"
	end
	if now >= c.expires then
		return nil, "expired"
	end
	return c
end

return Codes
