--!strict
-- Suite: Spec vs Config zero divergence
local EconomyConfig = require("../../ReplicatedStorage/Payback/Config/EconomyConfig")

return function()
	-- Grid config matches spec
	assert(EconomyConfig.grid.rows == 5, "grid rows match spec")
	assert(EconomyConfig.grid.cols == 4, "grid cols match spec")
	assert(EconomyConfig.grid.maxTier == 6, "maxTier match spec")

	-- Tier sell values: tier² × 4 per spec (Lua tables 1-indexed, tier 0 at index 1)
	-- tiers table: index 1=tier 0, index 2=tier 1, …, index 7=tier 6
	for tier_idx = 2, 7 do
		local tier_num = tier_idx - 1 -- Lua 1-based → spec 0-based
		local expected = tier_num ^ 2 * 4
		local actual = EconomyConfig.tiers[tier_idx].sellValue
		assert(
			actual == expected,
			"tier " .. tier_num .. " sellValue matches spec (tier^2×4, Lua index " .. tier_idx .. ")"
		)
	end

	-- Cap values match spec
	assert(EconomyConfig.caps.stealMax == 20, "stealMax matches spec")
	assert(EconomyConfig.caps.stealMin == 1, "stealMin matches spec")
	assert(EconomyConfig.spawn.energyMax == 5, "energyMax matches spec")

	-- Decorations count matches spec
	assert(#EconomyConfig.decorations == 6, "decorations count matches spec (6)")

	-- Pets count matches spec
	assert(#EconomyConfig.pets == 5, "pets count matches spec (5)")

	assert(EconomyConfig.version == 1, "config version is 1")
end
