-- SFX test board (Studio only). Lives in StarterPlayerScripts as "SfxTestBoard"; not part of src/, never ships.
-- Play Solo, press F6 (or the SFX button, top left). Click a candidate to hear it at the game's real pitch and
-- volume; click its "pick" strip to choose it. PRINT PICKS writes the choices to Output and the copy box.
-- Candidate ids came from Creator Store searches on 2026-12-08 (docs/sfx-audit-2026-12-08.md).

local RunService = game:GetService("RunService")
if not RunService:IsStudio() then
	return
end
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local SoundService = game:GetService("SoundService")

-- { slot, note, now = current id or nil, pitch, volume, loop = seconds to audition a loop, sweep = {from,to}, c = { {id, name, creator, secs} } }
local SLOTS = {
	{ slot = "Pour", note = "hold POUR (loop, pitch rises)", now = "9117865991", pitch = 1, volume = 0.55, loop = 3, sweep = { 0.9, 1.3 }, c = {
		{ "9113555949", "Bottle Pour Water Into Glass Glass Impacts 1 (SFX)", "ProSoundEffects", "4.4" },
		{ "338816827", "pour soda in glass", "imalex4 · community", "7.1" },
		{ "9117865991", "Pour Water In Glass 1 (SFX)", "ProSoundEffects", "3.1" },
		{ "9126198262", "Water Pouring Cu From Glass Bottle Burbling (SFX)", "ProSoundEffects", "7.7" },
		{ "96001047310268", "water_pour_loop", "Mariolighyer · community", "2.1" },
	} },
	{ slot = "PourBack", note = "hold POUR BACK (loop)", now = "9117865991", pitch = 0.75, volume = 0.55, loop = 2.5, c = {
		{ "9125498766", "Drain Bubbling Liquid Gurgle Emptying Drain (SFX)", "ProSoundEffects", "1.4" },
		{ "9125498759", "Drain Bubbling Liquid Gurgle Emptying Drain (SFX)", "ProSoundEffects", "1.9" },
		{ "9117645587", "Plastic Water Jug Glugs 4 (SFX)", "ProSoundEffects", "2.2" },
		{ "9120559328", "Water Glugs Deep Bubbles Come To Surface 1 (SFX)", "ProSoundEffects", "2.5" },
		{ "9117648992", "Plastic Water Jug Glugs 6 (SFX)", "ProSoundEffects", "3.0" },
	} },
	{ slot = "Glug", note = "let go of pour", now = "86074928120719", pitch = 1.1, volume = 0.25, c = {
		{ "9120310416", "Underwater Bubbles Deeper Med Short Bursts 6 (SFX)", "ProSoundEffects", "0.6" },
		{ "9120310476", "Underwater Bubbles Deep Short Bursts 1 (SFX)", "ProSoundEffects", "1.1" },
		{ "9120309350", "Underwater Bubbles Deeper Med 2 (SFX)", "ProSoundEffects", "1.2" },
		{ "123720382277625", "snd_glug", "Elpox · community", "1.2" },
		{ "98040355312166", "glug", "adrian75556435 · community", "1.4" },
	} },
	{ slot = "Lock", note = "LOCK IN", now = "138409154614452", pitch = 1, volume = 0.7, c = {
		{ "9114026231", "Date Stamp Big Office Impact Good Squeak 4 (SFX)", "ProSoundEffects", "0.7" },
		{ "9114026242", "Date Stamp Big Office Impact Good Squeak 5 (SFX)", "ProSoundEffects", "0.7" },
		{ "9119717523", "Switch Click On Or Off Toggle Button 2 (SFX)", "ProSoundEffects", "0.2" },
		{ "9119730203", "Switch Portable Plastic Radio Tape Player 6 (SFX)", "ProSoundEffects", "0.4" },
		{ "9119717529", "Switch Click On Or Off Toggle Button 1 (SFX)", "ProSoundEffects", "0.2" },
	} },
	{ slot = "Tick", note = "last 3 s countdown", now = "138409154614452", pitch = 1.5, volume = 0.45, c = {
		{ "119133534035860", "Clock Tick 1", "CrackersTea · community", "1.1" },
		{ "90302428165264", "Clock Tick 2", "CrackersTea · community", "1.1" },
		{ "113416294133952", "timer tick", "kittiequeenee · community", "1.0" },
		{ "93076868992220", "UI_Tick", "Massive Driving Universe Group · community", "0.1" },
		{ "128707491647978", "clock tick", "sweigma · community", "1.0" },
	} },
	{ slot = "RoundStart", note = "round begins (new)", now = nil, pitch = 1, volume = 0.5, c = {
		{ "9126073064", "Synth Sparkle Tone High Pitch Bell Tone Ding (SFX)", "ProSoundEffects", "1.1" },
		{ "9125967307", "Soccer Whistle Acme Thunderer Exterior Offsi (SFX)", "ProSoundEffects", "0.9" },
		{ "9042819908", "Hall of Mirrors (sting a)", "APMOfficial", "1.8" },
		{ "9126073001", "Synth Sparkle Tone High Pitch Bell Tone Ding (SFX)", "ProSoundEffects", "1.2" },
		{ "9117263265", "Pealess Whistle Referee Police 5 (SFX)", "ProSoundEffects", "1.7" },
	} },
	{ slot = "Drum", note = "reveal drum roll", now = "1842251033", pitch = 1, volume = 0.45, loop = 3, c = {
		{ "3075836786", "Drumroll [loop]", "BeezelduD · community", "0.7" },
		{ "4718483268", "Drum Roll", "RealFlewRB · community", "2.0" },
		{ "129330560043786", "snare drumroll building suspense", "SuperUtochka · community", "1.0" },
		{ "9042819052", "Drumline (sting a)", "APMOfficial", "5.3" },
		{ "9042819203", "Drumline (sting c)", "APMOfficial", "5.0" },
	} },
	{ slot = "Crash", note = "drum roll ends", now = "9113966034", pitch = 1, volume = 0.3, c = {
		{ "9114024181", "Cymbal Various Crashing Hits Ringing 6 (SFX)", "ProSoundEffects", "3.0" },
		{ "83634029246363", "Cymbal crash", "BiblicalHeaven · community", "3.2" },
		{ "9043138254", "Best Is Yet To Come - Hit2", "APMOfficial", "3.1" },
		{ "9038921738", "Sunrise Movement - Hit", "APMOfficial", "1.8" },
		{ "130202417059728", "Cymbal hit", "NickySergal · community", "3.1" },
	} },
	{ slot = "Splash", note = "cups fill at reveal (new)", now = nil, pitch = 1, volume = 0.5, c = {
		{ "9120589933", "Water Splash Splashes Splats Light 5 (SFX)", "ProSoundEffects", "0.4" },
		{ "9125703168", "Mud Puddle Splash Shallow Water Impacts Hits (SFX)", "ProSoundEffects", "0.8" },
		{ "9125702803", "Mud Puddle Splash Shallow Water Impacts Hits (SFX)", "ProSoundEffects", "0.8" },
		{ "9125702687", "Mud Puddle Splash Shallow Water Impacts Hits (SFX)", "ProSoundEffects", "0.8" },
		{ "9125703162", "Mud Puddle Splash Shallow Water Impacts Hits (SFX)", "ProSoundEffects", "0.8" },
	} },
	{ slot = "Pop", note = "reveal numbers", now = "106984966606682", pitch = 1, volume = 0.6, c = {
		{ "9113263649", "Balloon Pop 3 (SFX)", "ProSoundEffects", "0.4" },
		{ "106984966606682", "Cartoon Pop - Daily Sounds", "DailySoundsFX · community", "0.2" },
		{ "9117020137", "Mouth Pop Thudding Airy Lip Smacks 5 (SFX)", "ProSoundEffects", "0.4" },
		{ "6586979979", "cartoon_pop", "Schnogrind · community", "0.2" },
		{ "109359226723492", "cartoon bubble pop", "ad0xsus · community", "1.5" },
	} },
	{ slot = "Whoosh", note = "cup steal", now = "80984744279155", pitch = 1, volume = 0.6, c = {
		{ "9126229255", "Whoosh By Fast Airy Swooshing Whipping Thuds (SFX)", "ProSoundEffects", "1.0" },
		{ "15674975792", "Roblox_UI_Whoosh_03", "Roblox", "1.1" },
		{ "9126283592", "Wood Swish Ruler Whoosh Fast Movement In Air (SFX)", "ProSoundEffects", "0.7" },
		{ "9120972321", "Wood Whoosh Slicing Air Quick Swings 4 (SFX)", "ProSoundEffects", "0.6" },
		{ "127438224839678", "cartoon whoosh whip away", "PapaGame1990 · community", "0.3" },
	} },
	{ slot = "Perfect", note = "perfect pour last drop", now = "138309872562566", pitch = 1, volume = 0.55, c = {
		{ "9126073001", "Synth Sparkle Bell Ding 4 (SFX)", "ProSoundEffects", "1.2" },
		{ "9126072453", "Synth Sparkle Bell Burst (SFX)", "ProSoundEffects", "1.4" },
		{ "9116394545", "Magic Glows Chiming Hits 1 (SFX)", "ProSoundEffects", "1.4" },
		{ "9126073318", "Synth Sparkle Bell Ding (SFX)", "ProSoundEffects", "1.6" },
		{ "9116394876", "Magic Glows Chiming Hits 2 (SFX)", "ProSoundEffects", "2.0" },
	} },
	{ slot = "RoundWin", note = "ROUND WIN (now Coin)", now = "130378474223829", pitch = 1, volume = 0.5, c = {
		{ "9045807588", "Some Happy for Ya (sting a)", "APMOfficial", "2.0" },
		{ "9045807759", "Some Happy for Ya (sting b)", "APMOfficial", "2.0" },
		{ "15675043410", "Roblox_UI_Tonal_Stinger", "Roblox", "1.5" },
		{ "17669541061", "game loot win", "RedCrafter0 · community", "1.3" },
		{ "84385066333655", "correct answer tone", "FSya_P · community", "2.0" },
	} },
	{ slot = "RoundLose", note = "ROUND LOST", now = "96795857757261", pitch = 1.4, volume = 0.3, c = {
		{ "102106939306617", "losing a mini game", "clooluss · community", "2.1" },
		{ "87193628501201", "sad trombone slump", "temasbo2008f · community", "2.0" },
		{ "15675081158", "Roblox_UI_Cute_Goodbye", "Roblox", "0.3" },
		{ "9119197913", "Slide Whistle 2 (SFX)", "ProSoundEffects", "1.4" },
		{ "83600603085349", "ui error pop", "AtonykillerBX · community", "1.2" },
	} },
	{ slot = "Tie", note = "TIE (now Glug)", now = "86074928120719", pitch = 0.8, volume = 0.4, c = {
		{ "9120783061", "Wobble Board 1 (SFX)", "ProSoundEffects", "0.9" },
		{ "9120783657", "Wobble Board 8 (SFX)", "ProSoundEffects", "0.5" },
		{ "9126038019", "Switch Tones Thuddy (SFX)", "ProSoundEffects", "1.0" },
		{ "15675062723", "Roblox_UI_Whistle_Low", "Roblox", "0.3" },
		{ "92281884202566", "Confused Whistle", "Server Not Responding · community", "1.6" },
	} },
	{ slot = "Win", note = "YOU WIN match", now = "9039637289", pitch = 1, volume = 0.6, c = {
		{ "1846251701", "Fortune Fun \"Win\"", "APMOfficial", "4.4" },
		{ "9045808250", "High Five Happy (sting)", "APMOfficial", "3.4" },
		{ "1839997889", "Organ Fanfare", "APMOfficial", "4.0" },
		{ "1846251729", "Fortune Fun Logo", "APMOfficial", "3.1" },
		{ "9045751375", "1812 Overture (sting b)", "APMOfficial", "4.7" },
	} },
	{ slot = "Lose", note = "YOU LOSE match", now = "96795857757261", pitch = 1, volume = 0.5, c = {
		{ "1846251702", "Fortune Fun \"Lose\"", "APMOfficial", "3.1" },
		{ "138116340", "Sad Trombone (Complete Tune)", "Quaint · community", "3.9" },
		{ "1839997989", "Wrong Answer 3", "APMOfficial", "2.7" },
		{ "1839998001", "Wrong Answer 4", "APMOfficial", "3.8" },
		{ "77067845523190", "Sad Trombone", "agoodolcanofpepsi · community", "5.0" },
	} },
	{ slot = "ChairPop", note = "loser chair bounce (new)", now = nil, pitch = 1, volume = 0.5, c = {
		{ "6075441854", "Cartoon Spring Bounce", "MysteryMilo · community", "1.3" },
		{ "2772396665", "Cartoon Jump BOING", "Dizzota · community", "0.8" },
		{ "9119198140", "Slide Whistle 4 (SFX)", "ProSoundEffects", "1.3" },
		{ "8624429033", "Spring Boing", "epicred2 · community", "0.8" },
		{ "9119197896", "Slide Whistle 1 (SFX)", "ProSoundEffects", "1.3" },
	} },
	{ slot = "Confetti", note = "win confetti (new)", now = nil, pitch = 1, volume = 0.5, c = {
		{ "137940311591228", "party popper", "blocky_53 · community", "1.0" },
		{ "7368630054", "Party Popper", "J_Pitcairn · community", "1.0" },
		{ "76586276648178", "confetti pop", "wrhjrhr · community", "1.8" },
		{ "84221933635880", "confetti shot 4", "cocsie_dagnellow · community", "0.9" },
		{ "132406485799998", "race finish confetti cannon", "Hypersilver3k · community", "1.0" },
	} },
	{ slot = "Click", note = "every button", now = "106623224876186", pitch = 1, volume = 0.35, c = {
		{ "15675059323", "Roblox_UI_Bright_Click", "Roblox", "0.4" },
		{ "15675032796", "Roblox_UI_Small_Click", "Roblox", "0.1" },
		{ "106623224876186", "Tiny Click - Daily Sounds", "DailySoundsFX · community", "0.2" },
		{ "71339152278334", "W18_Click_Bubble_02", "Iampopo1701 · community", "0.1" },
		{ "9119717523", "Switch Click On Or Off Toggle Button 2 (SFX)", "ProSoundEffects", "0.2" },
	} },
	{ slot = "Error", note = "blocked action", now = "91501650514390", pitch = 1, volume = 0.35, c = {
		{ "104705182812010", "W18_Error_Buzz_Soft", "Iampopo1701 · community", "0.2" },
		{ "91501650514390", "Error Buzz - Daily Sounds", "DailySoundsFX · community", "0.7" },
		{ "75724642891938", "W18_Locked_Clink", "Iampopo1701 · community", "0.3" },
		{ "83600603085349", "soundshelfstudio-ui-error-pop", "AtonykillerBX · community", "1.2" },
		{ "124387798635805", "ui error", "VinceRagaster · community", "1.2" },
	} },
	{ slot = "Purchase", note = "shop buy (now Coin)", now = "130378474223829", pitch = 1, volume = 0.5, c = {
		{ "108931935430607", "W18_Coin_Burst_Pile", "Iampopo1701 · community", "0.8" },
		{ "130378474223829", "Coin Pickup - Daily Sounds", "DailySoundsFX · community", "0.5" },
		{ "9113728049", "Cash Register 2 (SFX)", "ProSoundEffects", "1.7" },
		{ "134208887292061", "cash-register-kaching", "404cynx · community", "1.1" },
		{ "100813529228543", "coins / purchasing", "blocky_53 · community", "0.8" },
	} },
	{ slot = "PrizeTick", note = "prize reel spinning (new)", now = nil, pitch = 1, volume = 0.4, c = {
		{ "76648782400374", "W18_Wheel_Tick", "Iampopo1701 · community", "0.1" },
		{ "113640181426790", "W18_XP_Orb_Tick_01", "Iampopo1701 · community", "0.1" },
		{ "106623224876186", "Tiny Click - Daily Sounds", "DailySoundsFX · community", "0.2" },
		{ "106984966606682", "Cartoon Pop - Daily Sounds", "DailySoundsFX · community", "0.2" },
		{ "15675032796", "Roblox_UI_Small_Click", "Roblox", "0.1" },
	} },
	{ slot = "PrizeLand", note = "prize tier 1-3 (now Coin)", now = "130378474223829", pitch = 1, volume = 0.5, c = {
		{ "124916859255971", "W18_Egg_Burst_Common", "Iampopo1701 · community", "0.8" },
		{ "9126073064", "Synth Sparkle Bell Ding 3 (SFX)", "ProSoundEffects", "1.1" },
		{ "9126073001", "Synth Sparkle Bell Ding 4 (SFX)", "ProSoundEffects", "1.2" },
		{ "98351948301413", "W18_Coin_Pop_02", "Iampopo1701 · community", "0.2" },
		{ "117555051802326", "W18_Coin_Pop_01", "Iampopo1701 · community", "0.4" },
	} },
	{ slot = "PrizeRare", note = "prize tier 4-5 (now Perfect)", now = "138309872562566", pitch = 1, volume = 0.55, c = {
		{ "95793242817719", "W18_Egg_Burst_Legendary", "Iampopo1701 · community", "1.6" },
		{ "72486664474321", "W18_Egg_Burst_Mythic_Fanfare", "Iampopo1701 · community", "2.1" },
		{ "9120297092", "Twiddly Power Ons Glittery Metallic 1 (SFX)", "ProSoundEffects", "1.8" },
		{ "9126072698", "Synth Sparkle Bell Ding 2 (SFX)", "ProSoundEffects", "2.3" },
		{ "76947328391909", "W18_Egg_Burst_Epic", "Iampopo1701 · community", "1.4" },
	} },
	{ slot = "StreakUp", note = "streak tag pops (new)", now = nil, pitch = 1, volume = 0.5, c = {
		{ "127265169020005", "W18_Combo_Streak_Up", "Iampopo1701 · community", "0.8" },
		{ "9120297098", "Twiddly Power Ons Glittery Metallic 3 (SFX)", "ProSoundEffects", "1.2" },
		{ "72113358333237", "W18_Level_Up_Fanfare", "Iampopo1701 · community", "1.4" },
		{ "112485797063762", "UI - Level Up", "SodaBreadle · community", "1.5" },
		{ "15675043410", "Roblox_UI_Tonal_Stinger", "Roblox", "1.5" },
	} },
	{ slot = "Notify", note = "guide popup / toast (new)", now = nil, pitch = 1, volume = 0.4, c = {
		{ "15675055424", "Roblox_UI_Cute_Pop", "Roblox", "2.7" },
		{ "79679432766240", "W18_Quest_Complete_Chime", "Iampopo1701 · community", "1.1" },
		{ "15675085146", "Roblox_UI_Indicator", "Roblox", "3.4" },
		{ "81933188942245", "Chime (SFX)", "hhypeblox · community", "1.2" },
		{ "106984966606682", "Cartoon Pop - Daily Sounds", "DailySoundsFX · community", "0.2" },
	} },
}

local folder = Instance.new("Folder")
folder.Name = "SfxBoardSounds"
folder.Parent = SoundService

local playing = {}
local function stopAll()
	for _, s in playing do
		s:Destroy()
	end
	table.clear(playing)
end

local function audition(slot, id)
	stopAll()
	local s = Instance.new("Sound")
	s.SoundId = "rbxassetid://" .. id
	s.Volume = slot.volume or 0.5
	s.PlaybackSpeed = slot.pitch or 1
	s.Looped = slot.loop ~= nil
	s.Parent = folder
	table.insert(playing, s)
	s:Play()
	if slot.loop then
		local t0 = os.clock()
		task.spawn(function()
			while s.Parent and os.clock() - t0 < slot.loop do
				if slot.sweep then -- pour pitch climbs as the glass fills
					local a = (os.clock() - t0) / slot.loop
					s.PlaybackSpeed = slot.sweep[1] + (slot.sweep[2] - slot.sweep[1]) * a
				end
				task.wait()
			end
			s:Destroy()
		end)
	else
		task.delay(10, function()
			s:Destroy()
		end)
	end
end

----------------------------------------------------------------- UI
local gui = Instance.new("ScreenGui")
gui.Name = "SfxTestBoard"
gui.ResetOnSpawn = false
gui.DisplayOrder = 1000
gui.IgnoreGuiInset = true
gui.Enabled = false

local function corner(o, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r or 6)
	c.Parent = o
end
local function label(parent, text, size, pos, font, color, xa)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = size
	t.Position = pos or UDim2.new()
	t.Font = font or Enum.Font.GothamMedium
	t.TextSize = 13
	t.TextColor3 = color or Color3.new(1, 1, 1)
	t.TextXAlignment = xa or Enum.TextXAlignment.Left
	t.TextWrapped = true
	t.TextTruncate = Enum.TextTruncate.AtEnd
	t.Text = text
	t.Parent = parent
	return t
end
local function btn(parent, text, size, pos, color)
	local b = Instance.new("TextButton")
	b:SetAttribute("NoClick", true) -- keep Sfx.luau's global click off the audition
	b.AutoButtonColor = true
	b.Size = size
	b.Position = pos or UDim2.new()
	b.BackgroundColor3 = color or Color3.fromRGB(60, 64, 80)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 12
	b.TextColor3 = Color3.new(1, 1, 1)
	b.TextWrapped = true
	b.TextTruncate = Enum.TextTruncate.AtEnd
	b.Text = text
	corner(b)
	b.Parent = parent
	return b
end

local panel = Instance.new("Frame")
panel.Size = UDim2.new(1, -40, 1, -40)
panel.Position = UDim2.fromOffset(20, 20)
panel.BackgroundColor3 = Color3.fromRGB(22, 24, 32)
panel.BackgroundTransparency = 0.05
corner(panel, 10)
panel.Parent = gui

label(panel, "SFX TEST BOARD  ·  click = play  ·  gold strip = your pick  ·  NOW = what the game plays today  ·  F6 hides",
	UDim2.new(1, -460, 0, 30), UDim2.fromOffset(14, 8), Enum.Font.GothamBold, Color3.fromRGB(255, 210, 60))
local printBtn = btn(panel, "PRINT PICKS", UDim2.fromOffset(120, 28), UDim2.new(1, -440, 0, 8), Color3.fromRGB(40, 150, 80))
local stopBtn = btn(panel, "STOP", UDim2.fromOffset(70, 28), UDim2.new(1, -310, 0, 8), Color3.fromRGB(170, 50, 50))
local copy = Instance.new("TextBox")
copy.Size = UDim2.fromOffset(220, 28)
copy.Position = UDim2.new(1, -230, 0, 8)
copy.BackgroundColor3 = Color3.fromRGB(40, 42, 54)
copy.TextColor3 = Color3.new(1, 1, 1)
copy.Font = Enum.Font.Code
copy.TextSize = 11
copy.ClearTextOnFocus = false
copy.TextEditable = false
copy.Text = "picks appear here"
copy.TextTruncate = Enum.TextTruncate.AtEnd
corner(copy)
copy.Parent = panel

local list = Instance.new("ScrollingFrame")
list.Size = UDim2.new(1, -20, 1, -50)
list.Position = UDim2.fromOffset(10, 44)
list.BackgroundTransparency = 1
list.ScrollBarThickness = 8
list.AutomaticCanvasSize = Enum.AutomaticSize.XY
list.CanvasSize = UDim2.new()
list.Parent = panel
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 6)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = list

local GOLD, DARK = Color3.fromRGB(255, 196, 40), Color3.fromRGB(45, 48, 60)
local picks = {} -- slot name -> { id, label }
for n, slot in SLOTS do
	local row = Instance.new("Frame")
	row.LayoutOrder = n
	row.Size = UDim2.fromOffset(170 + 6 * 176, 62)
	row.BackgroundColor3 = Color3.fromRGB(32, 35, 46)
	corner(row, 8)
	row.Parent = list
	label(row, slot.slot, UDim2.fromOffset(150, 22), UDim2.fromOffset(10, 4), Enum.Font.GothamBold, Color3.new(1, 1, 1))
	label(row, slot.note, UDim2.fromOffset(150, 34), UDim2.fromOffset(10, 24), Enum.Font.Gotham, Color3.fromRGB(170, 175, 190)).TextSize = 11

	local cells = {}
	local entries = {}
	if slot.now then
		table.insert(entries, { id = slot.now, tag = "NOW", name = "current in game" })
	end
	for k, c in slot.c do
		table.insert(entries, { id = c[1], tag = slot.slot .. "-" .. k, name = c[2] .. " · " .. c[3] .. " · " .. c[4] .. "s" })
	end
	for k, e in entries do
		local x = 170 + (k - 1) * 176
		local play = btn(row, e.tag .. "\n" .. e.name, UDim2.fromOffset(170, 38), UDim2.fromOffset(x, 4),
			e.tag == "NOW" and Color3.fromRGB(80, 70, 120) or Color3.fromRGB(60, 64, 80))
		play.TextSize = 11
		play.Activated:Connect(function()
			audition(slot, e.id)
		end)
		local pick = btn(row, "pick", UDim2.fromOffset(170, 14), UDim2.fromOffset(x, 45), DARK)
		pick.TextSize = 10
		cells[k] = pick
		pick.Activated:Connect(function()
			for _, c in cells do
				c.BackgroundColor3 = DARK
				c.Text = "pick"
				c.TextColor3 = Color3.new(1, 1, 1)
			end
			pick.BackgroundColor3 = GOLD
			pick.TextColor3 = Color3.new(0, 0, 0)
			pick.Text = "★ PICKED"
			picks[slot.slot] = { id = e.id, tag = e.tag }
		end)
	end
end

printBtn.Activated:Connect(function()
	local parts = {}
	for _, slot in SLOTS do
		local p = picks[slot.slot]
		if p then
			table.insert(parts, (p.tag == "NOW" and slot.slot .. "-NOW" or p.tag) .. "=" .. p.id)
		end
	end
	local line = table.concat(parts, ", ")
	print("SFXPICKS " .. line)
	copy.Text = line
end)
stopBtn.Activated:Connect(stopAll)

local toggle = btn(gui, "SFX", UDim2.fromOffset(48, 28), UDim2.fromOffset(8, 60), Color3.fromRGB(255, 160, 30))
toggle.Parent = nil
local holder = Instance.new("ScreenGui")
holder.Name = "SfxBoardToggle"
holder.ResetOnSpawn = false
holder.DisplayOrder = 1001
toggle.Parent = holder
local function flip()
	gui.Enabled = not gui.Enabled
	if not gui.Enabled then
		stopAll()
	end
end
toggle.Activated:Connect(flip)
UserInputService.InputBegan:Connect(function(input, gp)
	if not gp and input.KeyCode == Enum.KeyCode.F6 then
		flip()
	end
end)

local pg = Players.LocalPlayer:WaitForChild("PlayerGui")
gui.Parent = pg
holder.Parent = pg
