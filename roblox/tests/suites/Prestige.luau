--!strict
-- Suite: Prestige module tests (levels 1-10)
-- Source: tests/unit/gamestate_unit.gd (prestige system)

local Prestige = require("../ReplicatedStorage/Payback/GameLogic/Prestige")

return function()
	local prestige = Prestige.new(1000, 0.15, 10)

	assert(prestige.currentLevel == 0, "starts at level 0")
	assert(prestige:currentMultiplier() == 1.0, "multiplier starts at 1.0x")

	for level = 1, 10 do
		assert(
			prestige:cost(level) == 1000 * level,
			"cost(level " .. level .. ") == " .. tostring(1000 * level)
		)
		assert(
			prestige:multiplier(level) == 1.0 + 0.15 * level,
			"multiplier(level " .. level .. ") == 1 + 0.15*" .. level
		)
	end

	assert(prestige:currentMultiplier() == 1.0, "currentMultiplier at level 0 == 1.0x")
	assert(prestige:cost(1) == 1000, "level 1 cost = 1000")
	assert(prestige:cost(10) == 10000, "level 10 cost = 10000")
end
