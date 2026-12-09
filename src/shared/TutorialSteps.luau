-- New-player tutorial: which of the 4 step cards to show, derived from game state (never a stored
-- counter, so auto-lock, leaving mid-match and repeated "guide" ops can't desync it).
-- Same four titles as the HOW TO PLAY board, so the board and the tutorial teach one thing.
local TutorialSteps = {}

TutorialSteps.COUNT = 4
TutorialSteps.POUR_GOAL = 15 -- round-1 pour (units) that moves step 2 on to step 3

-- state: { on, seated, phase, round, poured, locked }
--   round: the snapshot's round. In Reveal it already counts the NEXT round (Guide.luau notes this).
-- Returns 1-4, "done" (show the finish card), or nil (show no card).
function TutorialSteps.stepFor(st)
	if not st.on then
		return nil
	end
	if not st.seated then
		return 1
	end
	local phase, round = st.phase, st.round or 0
	if phase == "Ready" then
		return 2
	elseif phase == "Choosing" then
		if round == 1 then
			if st.locked then
				return nil -- the coach line says "wait for your rival"
			end
			return (st.poured or 0) >= TutorialSteps.POUR_GOAL and 3 or 2
		elseif round == 2 then
			return "done"
		end
	elseif phase == "Reveal" and round - 1 == 1 then
		return 4 -- also reached after an auto-lock with no pour
	end
	return nil -- Waiting (solo panel owns the space), later rounds, Results
end

return TutorialSteps
