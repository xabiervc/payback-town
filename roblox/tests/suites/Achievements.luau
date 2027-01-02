--!strict
-- Suite: Achievements module tests
local Achievements = require("../../ReplicatedStorage/Payback/GameLogic/Achievements")

return function()
	local defs = {
		{
			id = "first_merge",
			target = 1,
			tier = 1,
			reward = { type = "coins", amount = 50 },
			stat = "merges_total",
			name = "First Steps",
			description = "Complete your first merge",
		},
	}
	local state = Achievements.new(defs)

	-- updateProgress matches prog.id == stat; progress id is def.id = "first_merge"
	local result = Achievements.updateProgress(state, "first_merge", 1)
	assert(result.progress[1].current == 1, "progress updated to 1")

	local unlockResult = Achievements.checkUnlock(state, defs[1])
	assert(#unlockResult.unlocked == 1, "achievement unlocked")
	assert(Achievements.isUnlocked(state, "first_merge") == true, "marked as unlocked")
end
