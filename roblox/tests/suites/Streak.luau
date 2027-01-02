--!strict
-- Suite: Streak module tests
local Streak = require("../../ReplicatedStorage/Payback/GameLogic/Streak")

return function()
	local streak = Streak.new()
	local result = Streak.updateDay(streak, 1)
	assert(result.streakExtended == true, "first day extends streak")
	assert(streak.count == 1, "count is 1 after first day")

	local result2 = Streak.updateDay(streak, 2)
	assert(result2.streakExtended == true, "consecutive day extends")
	assert(streak.count == 2, "count is 2 after two days")

	-- Gap of 1 day with freeze available
	local streak2 = Streak.new()
	streak2.count = 7
	streak2.freezeAvailable = true
	local result3 = Streak.updateDay(streak2, 10)
	assert(result3.streakBroken == false, "freeze prevents break")
	assert(streak2.freezeUsed == true, "freeze consumed")
end
