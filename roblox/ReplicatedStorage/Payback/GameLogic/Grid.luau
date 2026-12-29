--!strict
-- Pure Luau: grid for merge board
-- No Roblox services

export type Grid = {
	rows: number,
	cols: number,
	get: (self: Grid, index: number) -> number,
	spawn: (self: Grid, tier: number, index: number) -> boolean,
	size: (self: Grid) -> number,
}

local Grid = {}
Grid.__index = Grid

function Grid.new(rows: number, cols: number): Grid
	local self = setmetatable({}, Grid)
	self.rows = rows
	self.cols = cols
	self._cells = table.create(rows * cols, 0)
	return self
end

function Grid:get(index: number): number
	return self._cells[index]
end

function Grid:spawn(tier: number, index: number): boolean
	if self._cells[index] ~= 0 then
		return false
	end
	self._cells[index] = tier
	return true
end

function Grid:size(): number
	return self.rows * self.cols
end

return Grid
