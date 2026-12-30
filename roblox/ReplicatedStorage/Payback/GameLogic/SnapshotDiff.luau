--!strict
-- Pure logic: versioned state snapshot and incremental diffs for client sync.
-- Computes minimal field-level diffs between two profile states so the server
-- can send incremental updates instead of the full profile on every change.
-- No Roblox services: deterministic and testable in Lune.

local SnapshotDiff = {}

type ProfileData = {
	version: number,
	playerId: string,
	coins: number,
	grid: { number },
	spawnEnergy: number,
	decorationsOwned: { number },
	discoveredTiers: { boolean },
	petsOwned: { string },
	activePetId: string,
	prestigeLevel: number,
	feudScore: number,
	streakCount: number,
	lastLoginDate: string,
	actionQueue: { { id: string, type: string, payload: any, ts: number } },
	processedActionIds: { string },
	villageName: string,
	welcomeGiftClaimed: boolean,
}

type Diff = {
	version: number,
	changedFields: { [string]: any },
	gridDiffs: { [number]: number }, -- cellIndex -> newTier (only changed cells)
}

-- Computes the diff between old and new profile states.
-- Returns a Diff containing only changed scalar fields and changed grid cells.
function SnapshotDiff.diff(old: ProfileData, new: ProfileData): Diff
	local changedFields: { [string]: any } = {}
	local gridDiffs: { [number]: number } = {}

	-- Scalar fields to compare
	local scalarFields = {
		"coins",
		"spawnEnergy",
		"prestigeLevel",
		"feudScore",
		"streakCount",
		"activePetId",
		"lastLoginDate",
		"villageName",
		"welcomeGiftClaimed",
	}

	for _, field in ipairs(scalarFields) do
		if old[field] ~= new[field] then
			changedFields[field] = new[field]
		end
	end

	-- Compare grid cells individually
	for i = 1, #new.grid do
		if old.grid[i] ~= new.grid[i] then
			gridDiffs[i] = new.grid[i]
		end
	end

	-- Compare decorationsOwned (set comparison)
	local oldDecorations = {}
	for _, d in ipairs(old.decorationsOwned) do
		oldDecorations[d] = true
	end
	local newDecorations = {}
	for _, d in ipairs(new.decorationsOwned) do
		newDecorations[d] = true
	end
	local decorationsChanged = false
	for d in pairs(oldDecorations) do
		if not newDecorations[d] then
			decorationsChanged = true
			break
		end
	end
	if not decorationsChanged then
		for d in pairs(newDecorations) do
			if not oldDecorations[d] then
				decorationsChanged = true
				break
			end
		end
	end
	if decorationsChanged then
		changedFields.decorationsOwned = new.decorationsOwned
	end

	-- Compare petsOwned
	local oldPets = {}
	for _, p in ipairs(old.petsOwned) do
		oldPets[p] = true
	end
	local newPets = {}
	for _, p in ipairs(new.petsOwned) do
		newPets[p] = true
	end
	local petsChanged = false
	for p in pairs(oldPets) do
		if not newPets[p] then
			petsChanged = true
			break
		end
	end
	if not petsChanged then
		for p in pairs(newPets) do
			if not oldPets[p] then
				petsChanged = true
				break
			end
		end
	end
	if petsChanged then
		changedFields.petsOwned = new.petsOwned
	end

	-- Compare processedActionIds
	local oldProcessed = {}
	for _, id in ipairs(old.processedActionIds) do
		oldProcessed[id] = true
	end
	local newProcessed = {}
	for _, id in ipairs(new.processedActionIds) do
		newProcessed[id] = true
	end
	local processedChanged = false
	for id in pairs(oldProcessed) do
		if not newProcessed[id] then
			processedChanged = true
			break
		end
	end
	if not processedChanged then
		for id in pairs(newProcessed) do
			if not oldProcessed[id] then
				processedChanged = true
				break
			end
		end
	end
	if processedChanged then
		changedFields.processedActionIds = new.processedActionIds
	end

	return {
		version = new.version,
		changedFields = changedFields,
		gridDiffs = gridDiffs,
	}
end

-- Applies a diff to a profile state, returning the new state.
-- Does not mutate the input profile; returns a new table.
function SnapshotDiff.apply(profile: ProfileData, diff: Diff): ProfileData
	local result = {}
	for k, v in pairs(profile) do
		if type(v) == "table" then
			-- Deep-copy arrays so mutating result doesn't mutate profile
			local copy = {}
			for i = 1, #v do
				copy[i] = v[i]
			end
			result[k] = copy
		else
			result[k] = v
		end
	end

	-- Apply scalar field changes
	for field, value in pairs(diff.changedFields) do
		result[field] = value
	end

	-- Apply grid cell changes
	for cellIndex, newTier in pairs(diff.gridDiffs) do
		result.grid[cellIndex] = newTier
	end

	result.version = diff.version
	return result
end

-- Checks whether a diff is empty (no changes).
function SnapshotDiff.isEmpty(diff: Diff): boolean
	local fieldCount = 0
	for _ in pairs(diff.changedFields) do
		fieldCount += 1
	end
	local gridCount = 0
	for _ in pairs(diff.gridDiffs) do
		gridCount += 1
	end
	return fieldCount == 0 and gridCount == 0
end

return SnapshotDiff
