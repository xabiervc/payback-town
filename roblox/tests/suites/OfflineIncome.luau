--!strict
-- Suite: OfflineIncome module tests
local OfflineState = require("../../ReplicatedStorage/Payback/GameLogic/OfflineIncome")

return function()
	local state = OfflineState.new(24) -- 24h cap
	local incomeRatePerHour = 5 * 0.05 -- rating 5, 5% multiplier

	-- 0 minutes offline
	local result1 = OfflineState.computeGained(state, 0, incomeRatePerHour)
	assert(result1.coinsGained == 0, "no coins for 0 minutes offline")

	-- 120 minutes = 2 hours offline
	local result2 = OfflineState.computeGained(state, 120, incomeRatePerHour)
	assert(math.floor(result2.coinsGained) == 0, "2 hours offline income at rating 5/5%")

	-- 10000 minutes = ~167 hours, capped at 24h = 6 coins max
	local result3 = OfflineState.computeGained(state, 10000, incomeRatePerHour)
	assert(result3.coinsGained >= 5, "capped at 24h max income")
	assert(result3.coinsGained <= 6, "within 24h cap")
end
