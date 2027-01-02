--!strict
-- Suite: Missions module tests
local Missions = require("../../ReplicatedStorage/Payback/GameLogic/Missions")

return function()
	local defs = {
		{ id = "merge", target = 1, reward = 20 },
		{ id = "decorate", target = 1, reward = 30 },
	}
	local state = Missions.new(defs)

	assert(Missions.getProgress(state, "merge") == 0, "merge starts at 0")

	local state2 = Missions.incrementProgress(state, "merge")
	assert(Missions.getProgress(state2, "merge") == 1, "merge at 1 after increment")

	local result = Missions.claimReward(state2, "merge")
	assert(result.success == true, "claim reward succeeds")
	assert(state2.progress[1].claimed == true, "marked as claimed")

	local result2 = Missions.claimReward(state2, "merge")
	assert(result2.success == false, "cannot claim twice")
end
