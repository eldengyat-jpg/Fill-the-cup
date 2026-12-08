-- First-match guide: one coach line above the controls that tells a new player what to do next.
-- The server turns it on (op "guide") for players whose profile has not finished a match yet.
-- Text only: it never pauses the timer.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Style = require(ReplicatedStorage.Shared:WaitForChild("Style"))
local Config = require(ReplicatedStorage.Shared:WaitForChild("Config"))
local Sfx = require(script.Parent:WaitForChild("Sfx"))

local Guide = { on = false }

local pill, label, pourHint
local stage = nil -- "pour" | "lock" while round 1 is being taught
local round = 0
local abilityShown = false

function Guide.mount(parent, hint)
	pourHint = hint
	pill = Style.panel(parent, {
		Name = "Coach",
		AnchorPoint = Vector2.new(0.5, 1),
		Size = UDim2.new(0.8, 0, 0, 52),
		BackgroundColor3 = Color3.fromHex("2B2350"),
		Visible = false,
		ZIndex = 40,
	}, 14)
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(760, 80)
	limit.Parent = pill
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 16), UDim.new(0, 16)
	pad.Parent = pill
	label = Style.label(pill, { Size = UDim2.fromScale(1, 1), ZIndex = 41, TextColor3 = Style.GOLD }, { stroke = 2.5 })
	local sc = Instance.new("UIScale")
	sc.Parent = pill
end

local offsetControls, offsetAbove = 182, 272 -- px from the bottom edge
local lastAbove = false

function Guide.offsets(controls, above)
	offsetControls, offsetAbove = controls, above
	if pill then
		pill.Position = UDim2.new(0.5, 0, 1, -(lastAbove and offsetAbove or offsetControls))
	end
end

local function say(msg, above)
	if not pill then
		return
	end
	label.Text = msg
	lastAbove = above == true
	-- Above the pour controls or the results panel (TableClient's applyLayout sets both).
	pill.Position = UDim2.new(0.5, 0, 1, -(above and offsetAbove or offsetControls))
	if not pill.Visible then
		pill.Visible = true
		Sfx.play("Notify")
		local sc = pill:FindFirstChildOfClass("UIScale")
		sc.Scale = 0.85
		TweenService:Create(sc, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
end

function Guide.hide()
	stage = nil
	if pill then
		pill.Visible = false
	end
end

function Guide.set(on)
	Guide.on = on
	round, abilityShown, stage = 0, false, nil
	if not on then
		Guide.hide()
	end
end

-- Every snapshot of my table. newPhase: the phase or round just changed.
function Guide.phase(s, newPhase)
	if not Guide.on or not newPhase then
		return
	end
	round = s.round
	if s.phase == "Ready" then
		say(("FIRST MATCH! Pour more than your rival to win a round · first to %d wins"):format(Config.WIN_TARGET))
	elseif s.phase == "Choosing" then
		stage = nil
		if s.round == 1 then
			stage = "pour"
			say(pourHint .. " · try about 20")
		elseif s.round == 2 then
			say(("Your %d juice must last the WHOLE match · run dry and you lose!"):format(Config.BOTTLE))
		elseif s.round == 3 then
			say("Peek at their bottle · pour just enough to beat them")
		else
			Guide.hide()
		end
	elseif s.phase == "Reveal" then
		local settled = s.round - 1 -- the snapshot already counts the next round
		if settled == 1 then
			say("Bigger cup wins the round!")
		elseif settled == 2 then
			say("Poured juice is gone for good · save some for later rounds")
		else
			Guide.hide()
		end
	elseif s.phase == "Results" then
		say("You know how to play! Tap REMATCH to go again", true)
		Guide.on = false -- the server marked the guide done when the match ended
		task.delay(6, Guide.hide)
	else
		Guide.hide()
	end
end

-- Live draft while choosing (whole units).
function Guide.draft(n)
	if Guide.on and stage == "pour" and n >= 15 then
		stage = "lock"
		say("Nice! Now tap LOCK IN")
	end
end

function Guide.locked()
	if Guide.on and round == 1 and stage then
		stage = nil
		say("Locked in! Now wait for your rival…")
	end
end

-- Ability buttons became visible this round.
function Guide.abilities(visible)
	if Guide.on and visible and round >= 3 and not abilityShown then
		abilityShown = true
		say("Got a PERFECT or STEAL? Tap it before LOCK IN to use it")
	end
end

return Guide
