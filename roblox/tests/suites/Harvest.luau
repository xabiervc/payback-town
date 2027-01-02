--!strict
-- Suite: Harvest module tests (Golden Acorn frees cell, pays sellValue x 2)
local Harvest = require("../../ReplicatedStorage/Payback/GameLogic/Harvest")
local SellValue = require("../../ReplicatedStorage/Payback/GameLogic/SellValue")

return function()
	local profile = { grid = table.create(20, 0), coins = 20 }

	-- Non-golden cell: nothing harvested
	local result1 = Harvest.collectCell(profile, 3, SellValue.value)
	assert(result1.harvested == false, "non-golden cell not harvested")
	assert(result1.coinsGained == 0, "no coins gained")
	assert(profile.grid[3] == 0, "cell still empty")
	assert(profile.coins == 20, "coins unchanged")

	-- Golden Acorn cell (tier 6): free cell, pay sellValue x 2 = 288
	profile.grid[3] = 6
	local result2 = Harvest.collectCell(profile, 3, SellValue.value)
	assert(result2.harvested == true, "golden acorn harvested")
	assert(result2.coinsGained == 288, "harvest pays sellValue x 2 (144*2=288)")
	assert(profile.grid[3] == 0, "cell freed after harvest")
	assert(profile.coins == 308, "profile coins increased by 288")

	-- Already-freed cell: nothing to harvest
	local result3 = Harvest.collectCell(profile, 3, SellValue.value)
	assert(result3.harvested == false, "freed cell not harvested again")
	assert(result3.coinsGained == 0, "no coins on second harvest")
end
