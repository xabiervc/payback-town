--!strict
-- Payback Town BoardController - selection and tap-to-merge state machine
-- Pure Luau: no Roblox services. Testable in Lune.
--
-- Manages board state for the client: tracks selected cell, handles tap-to-spawn
-- and tap-to-merge gestures, and validates moves against the server-authoritative
-- profile. All state mutations are optimistic and reconciled via DataUpdate from
-- the server.

local BoardController = {}
BoardController.__index = BoardController

type CellSelection = {
	cellIndex: number,
	tier: number,
}

export type BoardController = {
	selectedCell: number?,
	grid: { number },
	spawnEnergy: number,
}

-- Create a new BoardController from a server profile.
function BoardController.new(profile: { grid: { number }, spawnEnergy: number }): BoardController
	local self = setmetatable({}, BoardController)
	self.selectedCell = nil
	self.grid = profile.grid
	self.spawnEnergy = profile.spawnEnergy
	return self
end

-- Select a cell for interaction. Returns the selection result.
function BoardController:selectCell(cellIndex: number): { selected: boolean, reason: string? }
	if cellIndex < 1 or cellIndex > #self.grid then
		return { selected = false, reason = "cell out of range" }
	end

	local tier = self.grid[cellIndex]

	if self.selectedCell == nil then
		-- No cell selected yet
		if tier > 0 then
			-- Select a cell with content for potential merge
			self.selectedCell = cellIndex
			return { selected = true, reason = "selected tier-" .. tier .. " cell" }
		elseif self.spawnEnergy > 0 then
			-- Spawn into empty cell immediately
			self.grid[cellIndex] = 1
			self.spawnEnergy -= 1
			return { selected = false, reason = "spawned tier-1 into cell " .. cellIndex }
		else
			return { selected = false, reason = "no energy to spawn" }
		end
	else
		-- A cell is already selected: try to merge
		local selectedTier = self.grid[self.selectedCell]

		if self.selectedCell == cellIndex then
			-- Deselect same cell
			self.selectedCell = nil
			return { selected = false, reason = "deselected" }
		end

		if tier == 0 then
			-- Target is empty: cannot spawn into it from selection (spawn is immediate)
			return { selected = false, reason = "cannot spawn into empty from selection" }
		elseif selectedTier == tier and selectedTier < 6 then
			-- Same tier, mergeable: merge
			self.grid[cellIndex] = selectedTier + 1
			self.grid[self.selectedCell] = 0
			local movedFrom = self.selectedCell
			self.selectedCell = nil
			return {
				selected = false,
				reason = "merged cell "
					.. movedFrom
					.. " into cell "
					.. cellIndex
					.. " (tier-"
					.. (selectedTier + 1)
					.. ")",
			}
		else
			-- Different tier or max tier: select new cell instead
			self.selectedCell = cellIndex
			return { selected = true, reason = "selected tier-" .. tier .. " cell" }
		end
	end
end

-- Clear selection.
function BoardController:deselect()
	self.selectedCell = nil
end

-- Check if a cell can be spawned into (empty, have energy).
function BoardController:canSpawn(cellIndex: number): boolean
	if cellIndex < 1 or cellIndex > #self.grid then
		return false
	end
	return self.grid[cellIndex] == 0 and self.spawnEnergy > 0
end

-- Check if two cells can merge (same tier, non-zero, below max).
function BoardController:canMerge(cellA: number, cellB: number): boolean
	if cellA < 1 or cellA > #self.grid or cellB < 1 or cellB > #self.grid then
		return false
	end
	if cellA == cellB then
		return false
	end
	local tierA = self.grid[cellA]
	local tierB = self.grid[cellB]
	return tierA > 0 and tierA == tierB and tierA < 6
end

-- Get the currently selected cell index, or nil.
function BoardController:getSelectedCell(): number?
	return self.selectedCell
end

-- Update grid and energy from server DataUpdate.
function BoardController:syncFromProfile(profile: { grid: { number }, spawnEnergy: number })
	self.grid = profile.grid
	self.spawnEnergy = profile.spawnEnergy
	-- Deselect if selected cell no longer has content
	if self.selectedCell ~= nil then
		if self.grid[self.selectedCell] == 0 then
			self.selectedCell = nil
		end
	end
end

return BoardController
