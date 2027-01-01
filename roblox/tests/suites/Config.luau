--!strict
-- Suite: Config validation (EconomyConfig)
-- Source: roblox/spec/economy.json

local EconomyConfig = require("../ReplicatedStorage/Payback/Config/EconomyConfig")

return function()
	assert(EconomyConfig.version == 1, "config version = 1")
	assert(EconomyConfig.grid.rows == 5, "grid rows = 5")
	assert(EconomyConfig.grid.cols == 4, "grid cols = 4")
	assert(EconomyConfig.tiers[6].name == "Golden Acorn", "tier 6 name = Golden Acorn")
	assert(EconomyConfig.tiers[6].sellValue == 144, "tier 6 sell value = 144")
	assert(EconomyConfig.caps.stealMax == 20, "steal max = 20")
	assert(EconomyConfig.caps.stealMin == 1, "steal min = 1")
	assert(EconomyConfig.spawn.energyMax == 5, "energy max = 5")
	assert(#EconomyConfig.decorations == 6, "6 decorations")
	assert(#EconomyConfig.pets == 5, "5 pets")
end
