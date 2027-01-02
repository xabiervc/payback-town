--!strict
-- Payback Town TutorialController - tutorial state machine
-- Pure Luau: no Roblox services. Testable in Lune.
--
-- Manages the tutorial flow: forage -> merge -> decorate -> payback.
-- Steps can be skipped; completion is persisted via profile.

local TutorialController = {}
TutorialController.__index = TutorialController

export type TutorialController = {
	step: number, -- 0 = not started, 1-4 = steps, 5 = completed
	completed: boolean,
}

local TUTORIAL_STEPS = {
	[1] = "forage",
	[2] = "merge",
	[3] = "decorate",
	[4] = "payback",
}

-- Create a new TutorialController.
-- If profile.tutorialCompleted is true, starts at step 5 (completed).
function TutorialController.new(profile: { tutorialCompleted: boolean }?): TutorialController
	local self = setmetatable({}, TutorialController)
	if profile and profile.tutorialCompleted then
		self.step = 5
		self.completed = true
	else
		self.step = 1
		self.completed = false
	end
	return self
end

-- Get the current step name, or nil if completed.
function TutorialController:getCurrentStep(): string?
	if self.step >= 5 then
		return nil
	end
	return TUTORIAL_STEPS[self.step]
end

-- Check if the tutorial is complete.
function TutorialController:isCompleted(): boolean
	return self.completed
end

-- Advance to the next step. Returns true if advanced, false if already complete.
function TutorialController:advance(): boolean
	if self.step >= 5 then
		return false
	end
	self.step += 1
	if self.step >= 5 then
		self.completed = true
	end
	return true
end

-- Skip the tutorial entirely.
function TutorialController:skip()
	self.step = 5
	self.completed = true
end

-- Get the hint text key for the current step.
function TutorialController:getHintKey(): string?
	local hints = {
		[1] = "goal.first_merge",
		[2] = "goal.buy_decoration",
		[3] = "goal.visit_rivals",
	}
	if self.step >= 1 and self.step <= 3 then
		return hints[self.step]
	end
	return nil
end

-- Apply tutorial state to a profile (for persistence).
function TutorialController:applyToProfile(profile: { tutorialCompleted: boolean })
	profile.tutorialCompleted = self.completed
end

return TutorialController
