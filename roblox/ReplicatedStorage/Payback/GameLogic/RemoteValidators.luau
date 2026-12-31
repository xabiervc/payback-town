--!strict
-- Pure server-side input validation for every Payback Town remote handler.
-- Returns (ok: boolean, message: string?). Handlers must reject the request
-- when ok is false; no state mutation happens before validation passes.
-- Covers: nil, wrong types, NaN, +/-huge, negative, fractional, tables,
-- functions, extra arguments, oversized strings, unknown rival ids,
-- occupied/empty cells, same-cell merges, max-tier merges.
-- No Roblox services: fully testable in Lune.

local RemoteValidators = {}

local MAX_CELLS: number = 20
local MAX_TIER: number = 6
local MAX_RIVAL_ID_LENGTH: number = 64

local function isFiniteNumber(value: any): boolean
	-- NaN is the only value that is not equal to itself; +/-huge are rejected too.
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

-- Rejects extra arguments beyond the expected count (prevents argument spoofing).
function RemoteValidators.validateArgCount(actual: number, expected: number): (boolean, string?)
	if actual ~= expected then
		return false, string.format("Expected %d argument(s), got %d", expected, actual)
	end
	return true, nil
end

function RemoteValidators.validateCellIndex(cellIndex: any): (boolean, string?)
	if type(cellIndex) ~= "number" or not isFiniteNumber(cellIndex) then
		return false, "Invalid cell index"
	end
	if cellIndex < 1 or cellIndex > MAX_CELLS or cellIndex % 1 ~= 0 then
		return false, "Cell index out of range"
	end
	return true, nil
end

-- Spawn: cell index must be valid and the cell must be empty.
function RemoteValidators.validateSpawn(cellIndex: any, grid: { number }): (boolean, string?)
	local ok, err = RemoteValidators.validateCellIndex(cellIndex)
	if not ok then
		return false, err
	end
	if grid[cellIndex] ~= 0 then
		return false, "Cell occupied"
	end
	return true, nil
end

-- Merge: two distinct, valid, occupied cells with matching tiers below MAX_TIER.
function RemoteValidators.mergeable(cellA: any, cellB: any, grid: { number }): (boolean, string?)
	if type(cellA) ~= "number" or type(cellB) ~= "number" then
		return false, "Invalid cell indices"
	end
	local ok, err = RemoteValidators.validateCellIndex(cellA)
	if not ok then
		return false, err
	end
	ok, err = RemoteValidators.validateCellIndex(cellB)
	if not ok then
		return false, err
	end
	if cellA == cellB then
		return false, "Same cell"
	end
	local tierA: number = grid[cellA]
	local tierB: number = grid[cellB]
	if tierA <= 0 or tierB <= 0 then
		return false, "Both cells need items"
	end
	if tierA ~= tierB then
		return false, "Items do not match"
	end
	if tierA >= MAX_TIER then
		return false, "Golden Acorn cannot merge"
	end
	return true, nil
end

-- Collect: cell index must be valid. Harvest.collectCell decides tier-6 only.
function RemoteValidators.validateCollect(cellIndex: any, grid: { number }): (boolean, string?)
	return RemoteValidators.validateCellIndex(cellIndex)
end

-- Buy decoration: defIndex must be a valid index into the decoration definitions.
function RemoteValidators.validateBuyDecoration(
	defIndex: any,
	decorationCount: number
): (boolean, string?)
	if type(defIndex) ~= "number" or not isFiniteNumber(defIndex) then
		return false, "Invalid decoration index"
	end
	if defIndex < 1 or defIndex > decorationCount or defIndex % 1 ~= 0 then
		return false, "Decoration index out of range"
	end
	return true, nil
end

-- Rival id: non-empty string, bounded length, and present in the rival list.
function RemoteValidators.validateRivalId(
	rivalId: any,
	rivals: { { id: string } }
): (boolean, string?)
	if type(rivalId) ~= "string" then
		return false, "Invalid rival id"
	end
	if #rivalId == 0 or #rivalId > MAX_RIVAL_ID_LENGTH then
		return false, "Rival id out of range"
	end
	for _, rival in ipairs(rivals) do
		if rival.id == rivalId then
			return true, nil
		end
	end
	return false, "Unknown rival id"
end

-- Payback visit: rival id must be a known rival.
function RemoteValidators.validatePaybackVisit(
	rivalId: any,
	rivals: { { id: string } }
): (boolean, string?)
	return RemoteValidators.validateRivalId(rivalId, rivals)
end

-- Welcome gift: takes no arguments; always valid (idempotency handled by caller).
function RemoteValidators.validateWelcomeGift(): (boolean, string?)
	return true, nil
end

return RemoteValidators
