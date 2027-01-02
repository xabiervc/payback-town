--!strict
-- Suite: TutorialController module tests
local TutorialController = require("../../ReplicatedStorage/Payback/GameLogic/TutorialController")

return function()
	-- New tutorial: starts at step 1
	local controller = TutorialController.new({ tutorialCompleted = false })
	assert(controller.step == 1, "starts at step 1")
	assert(controller:isCompleted() == false, "not completed")
	assert(controller:getCurrentStep() == "forage", "step 1 is forage")

	-- Advance through steps
	assert(controller:advance() == true, "advanced to step 2")
	assert(controller.step == 2, "step 2")
	assert(controller:getCurrentStep() == "merge", "step 2 is merge")

	assert(controller:advance() == true, "advanced to step 3")
	assert(controller.step == 3, "step 3")
	assert(controller:getCurrentStep() == "decorate", "step 3 is decorate")

	assert(controller:advance() == true, "advanced to step 4")
	assert(controller.step == 4, "step 4")
	assert(controller:getCurrentStep() == "payback", "step 4 is payback")

	assert(controller:advance() == true, "advanced to step 5 (complete)")
	assert(controller.step == 5, "step 5")
	assert(controller:isCompleted() == true, "completed")
	assert(controller:getCurrentStep() == nil, "no current step when complete")

	-- Cannot advance past completion
	assert(controller:advance() == false, "cannot advance past complete")

	-- Hint keys
	local c2 = TutorialController.new({ tutorialCompleted = false })
	assert(c2:getHintKey() == "goal.first_merge", "step 1 hint key")
	c2:advance()
	assert(c2:getHintKey() == "goal.buy_decoration", "step 2 hint key")
	c2:advance()
	assert(c2:getHintKey() == "goal.visit_rivals", "step 3 hint key")
	c2:advance()
	assert(c2:getHintKey() == nil, "no hint key when complete")

	-- Skip tutorial
	local c3 = TutorialController.new({ tutorialCompleted = false })
	c3:skip()
	assert(c3.step == 5, "skipped to step 5")
	assert(c3:isCompleted() == true, "skip marks completed")

	-- Completed profile starts at step 5
	local c4 = TutorialController.new({ tutorialCompleted = true })
	assert(c4.step == 5, "completed profile starts at step 5")
	assert(c4:isCompleted() == true, "completed profile is completed")

	-- Apply to profile (only when completed)
	local c5 = TutorialController.new({ tutorialCompleted = false })
	for _ = 1, 4 do
		c5:advance()
	end
	assert(c5:isCompleted() == true, "completed after 4 advances")
	local profile = { tutorialCompleted = false }
	c5:applyToProfile(profile)
	assert(profile.tutorialCompleted == true, "profile updated with completed status")
end
