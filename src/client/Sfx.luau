-- Sound effects. Free public Creator Store audio only (no uploads): DailySoundsFX (synthesized originals),
-- APMOfficial and ProSoundEffects (Roblox-licensed libraries). Checked loading in Studio 2026-12-07.
-- Every button click is wired here once; scripts call Sfx.play for game events and Sfx.pour each frame.

local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")

local IDS = {
	Pour = 9117865991, -- Pour Water In Glass 1 (ProSoundEffects), looped while pouring
	Glug = 86074928120719, -- Bubble Pops (DailySoundsFX), on letting go
	Lock = 138409154614452, -- Toggle Click (DailySoundsFX)
	Drum = 1842251033, -- Snare Drum Roll (APMOfficial)
	Pop = 106984966606682, -- Cartoon Pop (DailySoundsFX), reveal numbers
	Win = 9039637289, -- Heavy Seven sting (APMOfficial), match win
	Lose = 96795857757261, -- Power Down (DailySoundsFX)
	Click = 106623224876186, -- Tiny Click (DailySoundsFX), every button + countdown tick
	Coin = 130378474223829, -- Coin Pickup (DailySoundsFX), round win + purchases
	Perfect = 138309872562566, -- Retro Coin Collect (DailySoundsFX)
	Whoosh = 80984744279155, -- Fast Whoosh (DailySoundsFX), cup steal
	Error = 91501650514390, -- Error Buzz (DailySoundsFX)
	Crash = 9113966034, -- Crash Cymbal Metal Hit (ProSoundEffects), ends the drum roll
	Tick = 138409154614452, -- Toggle Click (DailySoundsFX) pitched up: last-3-seconds countdown
}
local VOLUME = {
	Pour = 0.55,
	Glug = 0.25,
	Lock = 0.7,
	Drum = 0.45,
	Pop = 0.6,
	Win = 0.6,
	Lose = 0.5,
	Click = 0.35,
	Coin = 0.5,
	Perfect = 0.55,
	Whoosh = 0.6,
	Error = 0.35,
	Crash = 0.3,
	Tick = 0.45,
}

-- Settings mute whole SoundGroups (Player attributes Sfx / Music, set by the server and on tap).
-- Background music, when added, must set Sound.SoundGroup = SoundService.Music to follow the Music toggle.
local function group(name, attr)
	local g = SoundService:FindFirstChild(name)
	if not (g and g:IsA("SoundGroup")) then
		g = Instance.new("SoundGroup")
		g.Name = name
		g.Parent = SoundService
	end
	local lp = Players.LocalPlayer
	local function sync()
		g.Volume = lp:GetAttribute(attr) == false and 0 or 1
	end
	lp:GetAttributeChangedSignal(attr):Connect(sync)
	sync()
	return g
end
local sfxGroup = group("Sfx", "Sfx")
group("Music", "Music")

local folder = Instance.new("Folder")
folder.Name = "PourSfx"
folder.Parent = SoundService
local base = {}
for name, id in IDS do
	local s = Instance.new("Sound")
	s.Name = name
	s.SoundId = "rbxassetid://" .. id
	s.Volume = VOLUME[name] or 0.5
	s.SoundGroup = sfxGroup -- clones (one-shots, the pour loop) keep it
	s.Parent = folder
	base[name] = s
end

local Sfx = {}

-- One-shot copy so overlapping plays never cut each other off. Returns the Sound (e.g. to stop the drum).
function Sfx.play(name, pitch, volume)
	local b = base[name]
	if not b then
		return nil
	end
	local s = b:Clone()
	s.PlaybackSpeed = pitch or 1
	if volume then
		s.Volume = volume
	end
	s.Parent = folder
	s:Play()
	Debris:AddItem(s, 12) -- Ended may never fire if the asset fails to load
	return s
end

-- Fade a playing sound out instead of cutting it mid-note.
-- A newer fade or play on the same sound cancels this one (attribute token).
function Sfx.fadeOut(s, secs)
	local token = (s:GetAttribute("Fade") or 0) + 1
	s:SetAttribute("Fade", token)
	local v0 = s.Volume
	local t0 = os.clock()
	task.spawn(function()
		while s.Parent and os.clock() - t0 < secs do
			if s:GetAttribute("Fade") ~= token then
				return
			end
			s.Volume = v0 * (1 - (os.clock() - t0) / secs)
			task.wait()
		end
		if s:GetAttribute("Fade") == token then
			s:Stop()
		end
	end)
end

-- Pour loop: pitch climbs as the glass fills; pour-back plays it lower. mode = "pour" | "back" | "idle".
-- Letting go fades the stream out (0.08 s) and glugs once; quick taps and a lock skip the glug.
local loop = base.Pour:Clone()
loop.Looped = true
loop.Parent = folder
local lastMode = "idle"
local startedAt, lastGlug, skipGlug = 0, 0, false
function Sfx.noGlug()
	skipGlug = true
end
function Sfx.pour(mode, fill)
	if mode == "idle" then
		if lastMode ~= "idle" then
			local held = os.clock() - startedAt
			Sfx.fadeOut(loop, 0.08)
			if not skipGlug and held > 0.25 and os.clock() - lastGlug > 0.4 then
				lastGlug = os.clock()
				Sfx.play("Glug", 1.1)
			end
			skipGlug = false
		end
	else
		loop.PlaybackSpeed = mode == "back" and 0.75 or 0.9 + 0.4 * math.clamp(fill or 0, 0, 1)
		if lastMode == "idle" then
			startedAt = os.clock()
			loop:SetAttribute("Fade", (loop:GetAttribute("Fade") or 0) + 1) -- cancel a fade still running
			loop.Volume = base.Pour.Volume
			loop:Play()
		end
	end
	lastMode = mode
end

-- Click on every button the player taps. Hold controls (pour / pour back) opt out with attribute NoClick.
local function hook(o)
	if o:IsA("GuiButton") then
		o.Activated:Connect(function()
			if not o:GetAttribute("NoClick") and not o:GetAttribute("Dim") then
				Sfx.play("Click")
			end
		end)
	end
end
local pg = Players.LocalPlayer:WaitForChild("PlayerGui")
for _, o in pg:GetDescendants() do
	hook(o)
end
pg.DescendantAdded:Connect(hook)

return Sfx
