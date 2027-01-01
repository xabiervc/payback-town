--!strict
-- Suite: Missions module tests
-- Source: missions.json / MISSION_DEFS

local Missions = require("../ReplicatedStorage/Payback/GameLogic/Missions")

return function()
	local defs = {
		{ id = "merge", name = "Make your first merge", target = 1, reward = 20 },
		{ id = "decorate", name = "Place decoration", target = 1, reward = 30 },
		{ id = "payback", name = "Visit rival", target = 1, reward = 40 },
	}

	local state = Missions.new(defs)

	-- Progress tracking
	Missions.incrementProgress(state, "merge")
	assert(Missions.getProgress(state, "merge") == 1, "merge progress = 1")

	Missions.incrementProgress(state, "merge")
	assert(Missions.getProgress(state, "merge") == 2, "merge progress = 2")

	-- Claim reward
	local claimed = Missions.claimReward(state, "merge")
	assert(claimed.success == true, "claim reward succeeds")
	assert(claimed.message == "Claimed reward.", "claim message correct")

	-- Cannot claim twice
	local claimedAgain = Missions.claimReward(state, "merge")
	assert(claimedAgain.success == false, "claiming twice fails")
	assert(claimedAgain.message == "Already claimed.", "already claimed message")

	-- Unknown mission
	local unknown = Missions.claimReward(state, "nonexistent")
	assert(unknown.success == false, "unknown mission fails")
	assert(unknown.message == "Mission not found.", "not found message")
end
