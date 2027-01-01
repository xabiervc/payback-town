--!strict
-- Suite: Steal module tests (clamped 1-20)
-- Source: tests/unit/gamestate_unit.gd (steal formula clamped 1-20)

local Steal = require("../ReplicatedStorage/Payback/GameLogic/Steal")

return function()
	-- Clamp edges
	assert(Steal.compute(30, 40, 0) == 20, "steal clamped to 20 (high roll)")
	assert(Steal.compute(1, 1, 0) == 1, "steal clamped to 1 (low roll)")

	-- Within bounds
	assert(Steal.compute(5, 10, 1) >= 1 and Steal.compute(5, 10, 1) <= 20, "steal within bounds")

	-- With pet bonus
	assert(Steal.compute(20, 100, 1) == 20, "high roll + pet bonus still clamped to 20")
	assert(Steal.compute(1, 1, 0) == 1, "low roll no bonus = 1")

	-- Full table of ratings: steal = roll + rating/20 + pet_bonus, clamped [1,20]
	assert(Steal.compute(5, 20, 0) == 6, "rating 20 adds 1")
	assert(Steal.compute(5, 40, 0) == 7, "rating 40 adds 2")
	assert(Steal.compute(5, 60, 0) == 8, "rating 60 adds 3")
	assert(Steal.compute(5, 20, 0.10) == 6, "pet bonus doesn't change integer floor")
end
