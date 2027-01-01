--!strict
-- Suite: Streak module tests (weekly forgiveness freeze)
-- Source: scripts/autoload/GameState.gd (streak rules)

local Streak = require("../ReplicatedStorage/Payback/GameLogic/Streak")

return function()
	local state = Streak.new()

	-- Consecutive days extend streak
	local r1 = Streak.updateDay(state, 1)
	assert(r1.streakExtended == true, "day 1 extends streak")
	assert(r1.newState.count == 1, "count = 1 after day 1")

	local r2 = Streak.updateDay(r1.newState, 2)
	assert(r2.streakExtended == true, "day 2 extends streak")
	assert(r2.newState.count == 2, "count = 2 after day 2")

	-- Continue to day 7 (freeze available)
	local s7 = Streak.new()
	for d = 1, 7 do
		s7 = Streak.updateDay(s7, d)
	end
	assert(s7.count == 7, "count = 7 after 7 consecutive days")
	assert(s7.freezeAvailable == true, "freeze available at day 7")

	-- One miss with freeze available -> freeze used, streak preserved
	local s8 = Streak.updateDay(s7, 9) -- gap of 1 day (day 8 missed)
	assert(s8.streakBroken == false, "freeze prevents streak break")
	assert(s8.count == 7, "count preserved at 7 after freeze")
	assert(s8.freezeUsed == true, "freeze marked as used")
	assert(s8.freezeAvailable == false, "freeze consumed")

	-- Two misses without freeze -> streak broken
	local s9 = Streak.new()
	s9 = Streak.updateDay(s9, 1)
	s9 = Streak.updateDay(s9, 2)
	local s10 = Streak.updateDay(s9, 4) -- gap of 1 day (day 3 missed)
	assert(s10.streakBroken == false, "one miss breaks streak but not extended")
	assert(s10.count == 0, "count reset to 0 after miss without freeze")

	-- Clock going backwards: dayIndex <= lastDay -> no change
	local s11 = Streak.new()
	s11 = Streak.updateDay(s11, 5)
	local s12 = Streak.updateDay(s11, 3) -- going backwards
	assert(s12.count == 5, "backwards clock doesn't change count")
	assert(s12.lastDay == 5, "lastDay unchanged on backwards clock")
end
