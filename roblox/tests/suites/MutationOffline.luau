--!strict
-- Mutation Proof M3: Offline cap — income caps at exactly capHours * rate
local OfflineState = require("../../ReplicatedStorage/Payback/GameLogic/OfflineIncome")

return function()
	local state = OfflineState.new(24) -- 24h cap
	local rate = 5 * 0.05 -- 0.25 coins/hour

	-- Below cap: income accumulates normally
	local r1 = OfflineState.computeGained(state, 600, rate) -- 10h
	assert(math.floor(r1.coinsGained) == 2, "10h income = floor(2.5) = 2")

	-- At cap: income capped at 24h * rate = 6 coins
	local r2 = OfflineState.computeGained(state, 1440, rate) -- 24h
	assert(math.floor(r2.coinsGained) == 6, "24h income = floor(6) = 6 (at cap)")

	-- Above cap: income still capped at 6 coins
	local r3 = OfflineState.computeGained(state, 10000, rate) -- ~167h
	assert(math.floor(r3.coinsGained) == 6, "167h income still capped at 6")
	assert(math.floor(r3.coinsGained) <= math.floor(24 * rate), "cap never exceeded")

	-- Zero hours = zero income
	local r4 = OfflineState.computeGained(state, 0, rate)
	assert(r4.coinsGained == 0, "0h income = 0")
end
