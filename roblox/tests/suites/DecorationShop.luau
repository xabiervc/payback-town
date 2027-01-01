--!strict
-- Suite: DecorationShop tests
-- Source: DECOR_DEFS and buy_decoration logic

local DecorationShop = require("../ReplicatedStorage/Payback/GameLogic/DecorationShop")

return function()
	local defs = {
		{ name = "Acorn Pile", cost = 15, rating = 4, unlockRating = 0 },
		{ name = "Pinecone Fence", cost = 40, rating = 10, unlockRating = 0 },
		{ name = "Locked Decor", cost = 200, rating = 10, unlockRating = 200 },
	}

	local state = { owned = {}, totalRating = 0 }

	-- Can't afford before unlockRating is reached
	local result = DecorationShop.buy(3, defs, state)
	assert(result.success == false, "should not buy locked decoration")

	-- Simulate affordable state
	local affordable = { owned = {}, totalRating = 250 }
	local result2 = DecorationShop.buy(1, defs, affordable)
	assert(result2.success == true, "should buy at rating 250")
	assert(#result2.newState.owned == 1, "decoration added to owned list")

	-- Decoration already owned should work
	local result3 = DecorationShop.buy(1, defs, affordable)
	assert(result3.success == true, "can buy already-owned decoration")

	-- Rating too low
	local low = { owned = {}, totalRating = 5 }
	local result4 = DecorationShop.buy(3, defs, low)
	assert(result4.success == false, "should not buy with rating < unlockRating")
end
