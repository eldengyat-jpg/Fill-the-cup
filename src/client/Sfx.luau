-- Sound effects. Free public Creator Store audio only (no uploads). Picked by the owner on the SFX test board
-- 2026-12-08 (docs/sfx-audit-2026-12-08.md). ProSoundEffects, APMOfficial and Roblox are Roblox-licensed;
-- "community" ids are public uploads whose rights chain cannot be checked.
-- Every button click is wired here once; scripts call Sfx.play for game events and Sfx.pour each frame.

local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")

local IDS = {
	Pour = 9126198262, -- Water Pouring Cu From Glass Bottle Burbling (ProSoundEffects), looped while pouring
	PourBack = 9125498766, -- Drain Bubbling Liquid Gurgle (ProSoundEffects), looped while pouring back
	Glug = 9120310416, -- Underwater Bubbles Short Bursts 6 (ProSoundEffects), on letting go
	Lock = 9114026242, -- Date Stamp Big Office Impact 5 (ProSoundEffects)
	Tick = 128707491647978, -- clock tick (community, sweigma), last-3-seconds countdown
	RoundStart = 9125967307, -- Soccer Whistle (ProSoundEffects), round begins
	Drum = 3075836786, -- Drumroll [loop] (community, BeezelduD), looped until the reveal
	Crash = 9114024181, -- Cymbal Crashing Hits 6 (ProSoundEffects), ends the drum roll
	Splash = 9125702687, -- Shallow Water Splash (ProSoundEffects), cups fill at the reveal
	Pop = 109359226723492, -- cartoon bubble pop (community, ad0xsus), reveal numbers
	Whoosh = 15674975792, -- Roblox_UI_Whoosh_03 (Roblox), cup steal
	Perfect = 9116394876, -- Magic Glows Chiming Hits 2 (ProSoundEffects), perfect pour
	RoundWin = 84385066333655, -- correct answer tone (community, FSya_P; mixkit re-upload)
	RoundLose = 83600603085349, -- ui error pop (community, AtonykillerBX)
	Tie = 92281884202566, -- Confused Whistle (community)
	Win = 1846251701, -- Fortune Fun "Win" (APMOfficial), match win
	Lose = 1846251702, -- Fortune Fun "Lose" (APMOfficial), match lose
	ChairPop = 6075441854, -- Cartoon Spring Bounce (community, MysteryMilo), loser's chair
	Confetti = 7368630054, -- Party Popper (community, J_Pitcairn), match-win confetti
	Click = 15675059323, -- Roblox_UI_Bright_Click (Roblox), every button
	Error = 75724642891938, -- W18_Locked_Clink (community, Iampopo1701)
	Purchase = 134208887292061, -- cash-register-kaching (community, 404cynx; Pixabay-style re-upload)
	PrizeTick = 15675032796, -- Roblox_UI_Small_Click (Roblox), each card passing on the prize reel
	PrizeLand = 9126073001, -- Synth Sparkle Bell Ding 4 (ProSoundEffects), prize tier 1-3
	PrizeRare = 9126072698, -- Synth Sparkle Bell Ding 2 (ProSoundEffects), prize tier 4-5
	Notify = 106984966606682, -- Cartoon Pop (community, DailySoundsFX), guide hint / shop toast
	StreakUp = 9125524339, -- Electro Bubbles Synthy Spins Ascending Tones 19 (ProSoundEffects), own streak tag grows
}
local VOLUME = {
	Pour = 0.55,
	PourBack = 0.55,
	Glug = 0.25,
	Lock = 0.7,
	Tick = 0.45,
	RoundStart = 0.5,
	Drum = 0.45,
	Crash = 0.3,
	Splash = 0.5,
	Pop = 0.6,
	Whoosh = 0.6,
	Perfect = 0.55,
	RoundWin = 0.5,
	RoundLose = 0.3,
	Tie = 0.4,
	Win = 0.6,
	Lose = 0.5,
	ChairPop = 0.5,
	Confetti = 0.5,
	Click = 0.35,
	Error = 0.35,
	Purchase = 0.5,
	PrizeTick = 0.4,
	PrizeLand = 0.5,
	PrizeRare = 0.55,
	Notify = 0.4,
	StreakUp = 0.4,
}
local LOOPED = { Drum = true } -- a 0.7 s roll, looped until fadeOut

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
	-- Every group of this name: the server makes its own "Sfx" group too (TROLL head pop), which may arrive later.
	local function sync()
		for _, c in SoundService:GetChildren() do
			if c.Name == name and c:IsA("SoundGroup") then
				c.Volume = lp:GetAttribute(attr) == false and 0 or 1
			end
		end
	end
	lp:GetAttributeChangedSignal(attr):Connect(sync)
	SoundService.ChildAdded:Connect(sync)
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
	s.Looped = LOOPED[name] == true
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

-- Pour loops: the stream's pitch climbs as the glass fills; pour-back is its own gurgle loop (played at 0.75,
-- as auditioned). mode = "pour" | "back" | "idle". Letting go fades the loop out (0.08 s) and glugs once;
-- quick taps and a lock skip the glug.
local loops = {}
for mode, name in { pour = "Pour", back = "PourBack" } do
	local l = base[name]:Clone()
	l.Looped = true
	l.Parent = folder
	loops[mode] = l
end
local lastMode = "idle"
local startedAt, lastGlug, skipGlug = 0, 0, false
function Sfx.noGlug()
	skipGlug = true
end
function Sfx.pour(mode, fill)
	if mode ~= lastMode and lastMode ~= "idle" then
		Sfx.fadeOut(loops[lastMode], 0.08)
	end
	if mode == "idle" then
		if lastMode ~= "idle" then
			local held = os.clock() - startedAt
			if not skipGlug and held > 0.25 and os.clock() - lastGlug > 0.4 then
				lastGlug = os.clock()
				Sfx.play("Glug", 1.1)
			end
			skipGlug = false
		end
	else
		local loop = loops[mode]
		loop.PlaybackSpeed = mode == "back" and 0.75 or 0.9 + 0.4 * math.clamp(fill or 0, 0, 1)
		if mode ~= lastMode then
			if lastMode == "idle" then
				startedAt = os.clock()
			end
			loop:SetAttribute("Fade", (loop:GetAttribute("Fade") or 0) + 1) -- cancel a fade still running
			loop.Volume = VOLUME[mode == "back" and "PourBack" or "Pour"]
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
