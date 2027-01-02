--!strict
-- Suite: BoardController module tests
local BoardController = require("../../ReplicatedStorage/Payback/GameLogic/BoardController")

return function()
	-- Initial state: empty grid, full energy
	local profile = { grid = table.create(20, 0), spawnEnergy = 5 }
	local controller = BoardController.new(profile)

	assert(controller:getSelectedCell() == nil, "no cell selected initially")
	assert(controller:canSpawn(1) == true, "can spawn into empty cell with energy")
	assert(controller:canMerge(1, 2) == false, "cannot merge empty cells")

	-- Select an empty cell for spawn: spawns immediately
	local result = controller:selectCell(1)
	assert(result.selected == false, "spawned immediately, no selection")
	assert(controller:getSelectedCell() == nil, "no cell selected after spawn")
	assert(controller.grid[1] == 1, "cell 1 has tier 1 after spawn")
	assert(controller.spawnEnergy == 4, "energy decremented after spawn")

	-- Select another empty cell: spawns immediately
	result = controller:selectCell(2)
	assert(result.selected == false, "spawned immediately into cell 2")
	assert(controller.grid[2] == 1, "cell 2 has tier 1 after spawn")
	assert(controller.spawnEnergy == 3, "energy decremented again")

	-- Select cell 1 (tier 1) for merge
	result = controller:selectCell(1)
	assert(result.selected == true, "selected cell 1 for merge")
	assert(controller:getSelectedCell() == 1, "cell 1 selected")

	-- Select cell 2 (tier 1): merge into tier 2
	result = controller:selectCell(2)
	assert(result.selected == false, "merge completed, no selection")
	assert(controller:getSelectedCell() == nil, "deselected after merge")
	assert(controller.grid[2] == 2, "cell 2 has tier 2 after merge")
	assert(controller.grid[1] == 0, "cell 1 cleared after merge")

	-- No energy: cannot spawn
	controller.spawnEnergy = 0
	result = controller:selectCell(3)
	assert(result.selected == false, "cannot select without energy")
	assert(result.reason == "no energy to spawn", "no energy reason")

	-- Merge: set up two matching cells
	controller.spawnEnergy = 5
	controller.grid[1] = 1
	controller.grid[2] = 1
	result = controller:selectCell(1)
	assert(result.selected == true, "selected cell 1")
	result = controller:selectCell(2)
	assert(result.selected == false, "merge completed")
	assert(controller.grid[2] == 2, "cell 2 has tier 2 after merge")
	assert(controller.grid[1] == 0, "cell 1 cleared after merge")

	-- Max tier cannot merge
	controller.grid[3] = 6
	controller.grid[4] = 6
	assert(controller:canMerge(3, 4) == false, "cannot merge max tier")

	-- Same cell cannot merge
	assert(controller:canMerge(1, 1) == false, "cannot merge same cell")

	-- Out of range
	assert(controller:canSpawn(0) == false, "cell 0 out of range")
	assert(controller:canSpawn(21) == false, "cell 21 out of range")

	-- Deselect
	controller.selectedCell = 5
	controller:deselect()
	assert(controller:getSelectedCell() == nil, "deselected")

	-- Sync from profile
	controller.grid[5] = 3
	controller:selectCell(5) -- select tier-3 cell
	controller:syncFromProfile({ grid = table.create(20, 0), spawnEnergy = 5 })
	assert(controller:getSelectedCell() == nil, "deselected after sync clears content")
	assert(controller.grid[5] == 0, "grid synced from profile")
	assert(controller.spawnEnergy == 5, "energy synced from profile")
end
