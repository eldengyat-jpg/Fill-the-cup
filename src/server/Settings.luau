-- Player settings: the saved keys, their defaults and the check on what a client sends.
-- Keys double as the Player attribute names the client reads (Music, Sfx, ReducedFlashes, ReducedMotion).
-- Pure module (no game access) so Lune tests can require it.

local Settings = {}

Settings.DEFAULTS = {
	Music = true,
	Sfx = true,
	ReducedFlashes = false,
	ReducedMotion = false,
}

function Settings.defaults()
	return table.clone(Settings.DEFAULTS)
end

-- Client input -> table of known keys with boolean values only, or nil if it isn't a table.
-- Reads known keys only; never walks the client's table.
function Settings.sanitize(raw)
	if type(raw) ~= "table" then
		return nil
	end
	local out = {}
	for k in Settings.DEFAULTS do
		local v = raw[k]
		if type(v) == "boolean" then
			out[k] = v
		end
	end
	return out
end

return Settings
