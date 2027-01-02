--!strict
-- Mutation Proof M4: Prestige multiplier — linear 1 + level * rate per level
local Prestige = require("../../ReplicatedStorage/Payback/GameLogic/Prestige")

return function()
	local prestige = Prestige.new(1000, 0.15, 10)

	-- Level 0: multiplier = 1.0
	assert(prestige:currentMultiplier() == 1.0, "level 0 multiplier = 1.0x")
	assert(prestige:multiplier(0) == 1.0, "multiplier(0) = 1.0x")

	-- Level 1: multiplier = 1.15
	assert(prestige:multiplier(1) == 1.15, "level 1 multiplier = 1.15x")

	-- Level 2: multiplier = 1.30
	assert(prestige:multiplier(2) == 1.30, "level 2 multiplier = 1.30x")

	-- Level 10 (max): multiplier = 1 + 10*0.15 = 2.5
	assert(prestige:multiplier(10) == 2.50, "level 10 multiplier = 2.50x")

	-- Cost scales linearly: base_cost * level
	assert(prestige:cost(1) == 1000, "level 1 cost = 1000")
	assert(prestige:cost(2) == 2000, "level 2 cost = 2000")
	assert(prestige:cost(10) == 10000, "level 10 cost = 10000")
end
