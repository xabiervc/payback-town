--!strict
-- Suite: Prestige module tests
local Prestige = require("../../ReplicatedStorage/Payback/GameLogic/Prestige")

return function()
	local prestige = Prestige.new(1000, 0.15, 10)
	assert(prestige.currentLevel == 0, "starts at level 0")
	assert(prestige:currentMultiplier() == 1.0, "multiplier starts at 1.0x")
	assert(prestige:cost(1) == 1000, "level 1 cost")
	assert(prestige:multiplier(1) == 1.15, "level 1 multiplier")
end
