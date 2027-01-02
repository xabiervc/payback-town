--!strict
-- Suite: SnapshotDiff module tests
local SnapshotDiff = require("../../ReplicatedStorage/Payback/GameLogic/SnapshotDiff")

return function()
	local old = {
		version = 1,
		playerId = "p1",
		coins = 100,
		grid = { 1, 0, 2, 0, 0 },
		spawnEnergy = 3,
		decorationsOwned = { 1 },
		discoveredTiers = { [1] = true },
		petsOwned = {},
		activePetId = "",
		prestigeLevel = 0,
		feudScore = 0,
		streakCount = 0,
		lastLoginDate = "",
		actionQueue = {},
		processedActionIds = {},
		villageName = "Hollow",
		welcomeGiftClaimed = false,
	}
	-- Pad grid to 20 cells
	for i = #old.grid + 1, 20 do
		old.grid[i] = 0
	end

	local new = {}
	for k, v in pairs(old) do
		if k == "grid" then
			new[k] = {}
			for i = 1, #v do
				new[k][i] = v[i]
			end
		else
			new[k] = v
		end
	end
	new.coins = 150
	new.grid[3] = 3
	new.grid[5] = 1
	new.version = 2

	-- Compute diff
	local diff = SnapshotDiff.diff(old, new)
	assert(diff.version == 2, "diff version matches new")
	assert(diff.changedFields.coins == 150, "coins changed to 150")
	assert(diff.gridDiffs[3] == 3, "cell 3 changed to tier 3")
	assert(diff.gridDiffs[5] == 1, "cell 5 changed to tier 1")
	assert(diff.changedFields.version == nil, "version not in changedFields (handled separately)")
	assert(SnapshotDiff.isEmpty(diff) == false, "diff is not empty")

	-- Apply diff to old
	local result = SnapshotDiff.apply(old, diff)
	assert(result.coins == 150, "applied: coins = 150")
	assert(result.grid[3] == 3, "applied: cell 3 = tier 3")
	assert(result.grid[5] == 1, "applied: cell 5 = tier 1")
	assert(result.version == 2, "applied: version = 2")
	assert(result.grid[1] == 1, "applied: unchanged cell 1 preserved")
	assert(result.grid[2] == 0, "applied: unchanged cell 2 preserved")

	-- No-op diff: identical states
	local emptyDiff = SnapshotDiff.diff(old, old)
	assert(SnapshotDiff.isEmpty(emptyDiff), "identical states produce empty diff")

	-- Apply empty diff returns same state
	local same = SnapshotDiff.apply(old, emptyDiff)
	assert(same.coins == 100, "empty diff preserves original coins")
	assert(same.grid[3] == 2, "empty diff preserves original grid")
end
