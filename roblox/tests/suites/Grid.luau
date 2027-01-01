--!strict
-- Suite: Grid module tests
-- Source: tests/unit/gamestate_unit.gd (spawn/merge grid logic)

local Grid = require("../ReplicatedStorage/Payback/GameLogic/Grid")

return function()
	local grid = Grid.new(5, 4)
	assert(grid.rows == 5, "rows == 5")
	assert(grid.cols == 4, "cols == 4")
	assert(grid:size() == 20, "total cells == 20")

	for i = 1, 20 do
		assert(grid:get(i) == 0, "cell " .. i .. " should be empty (0)")
	end

	local spawned = grid:spawn(1, 1)
	assert(spawned == true, "spawn into empty cell returns true")
	assert(grid:get(1) == 1, "cell 1 contains Tier-1")

	local failed = grid:spawn(1, 1)
	assert(failed == false, "spawn into occupied cell returns false")

	-- Boundary: spawn at valid indices
	assert(grid:spawn(2, 20) == true, "spawn at last cell index 20")
	assert(grid:get(20) == 2, "cell 20 contains Tier-2")
end
