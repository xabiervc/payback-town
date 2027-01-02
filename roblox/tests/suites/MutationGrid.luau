--!strict
-- Mutation Proof M5: Grid boundary — spawn only into empty cells
local Grid = require("../../ReplicatedStorage/Payback/GameLogic/Grid")

return function()
	local grid = Grid.new(5, 4)
	-- Fill all cells
	for i = 1, 20 do
		assert(grid:spawn(1, i) == true, "spawn into cell " .. i)
	end
	-- Board full: every cell occupied
	for i = 1, 20 do
		assert(grid:get(i) == 1, "cell " .. i .. " occupied")
	end
	-- No more spawns possible
	for i = 1, 20 do
		assert(grid:spawn(1, i) == false, "cannot spawn into occupied cell " .. i)
	end
end
