--!strict
-- Suite: DecorationShop module tests (buy & unlock)
local DecorationShop = require("../../ReplicatedStorage/Payback/GameLogic/DecorationShop")

return function()
	local defs = {
		{ name = "Test Decor", cost = 100, rating = 4, unlockRating = 0 },
		{ name = "Locked Decor", cost = 50, rating = 10, unlockRating = 200 },
	}
	local state = { owned = {}, totalRating = 0 }

	local result = DecorationShop.buy(1, defs, state)
	assert(result.success == false, "should not afford with 0 rating")

	local affordable = { owned = {}, totalRating = 150 }
	local result2 = DecorationShop.buy(1, defs, affordable)
	assert(result2.success == true, "should buy at rating 150")
	assert(#result2.newState.owned == 1, "decoration added to owned")

	local locked = { owned = {}, totalRating = 150 }
	local result3 = DecorationShop.buy(2, defs, locked)
	assert(result3.success == false, "should not buy locked decoration")
	assert(string.find(result3.message, "Locked") ~= nil, "should mention locked")
end
