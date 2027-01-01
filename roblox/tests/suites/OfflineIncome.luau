--!strict
-- Suite: OfflineIncome module tests (24h cap)
-- Source: scripts/data/economy.json (offline hours)

local Offline = require("../ReplicatedStorage/Payback/GameLogic/OfflineIncome")

return function()
	local state = Offline.new(24)

	-- No income while ticks are 0
	local result = Offline.computeGained(state, 0, 100)
	assert(result.coinsGained == 0, "no income at 0 ticks")
	assert(result.newState.lastSaveTick == 0, "lastSaveTick unchanged")

	-- Accumulate over time (24h = 1440 min at 100 coins/h)
	local result2 = Offline.computeGained(state, 1440, 100)
	assert(result2.coinsGained == 2400, "24h * 100 coins/h = 2400 coins")

	-- Cap enforcement: cannot exceed 24h cap
	local result4 = Offline.computeGained(state, 9999, 100)
	assert(
		result4.coinsGained <= 2400,
		"cannot exceed 24h cap: got " .. tostring(result4.coinsGained)
	)
	assert(result4.newState.offlineAccumulated <= 2400, "accumulated cannot exceed cap")

	-- Reset function
	local resetState = Offline.reset(state)
	assert(resetState.lastSaveTick == 0, "reset clears lastSaveTick")
	assert(resetState.offlineAccumulated == 0, "reset clears accumulated")
end
