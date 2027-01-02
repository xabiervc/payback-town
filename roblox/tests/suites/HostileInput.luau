--!strict
-- Suite: Hostile remote input validation (R3.3)
-- Exercises the REAL production validation module:
-- roblox/ReplicatedStorage/Payback/GameLogic/RemoteValidators.luau
-- No local copies: validate*, acquireLock and releaseLock are not defined here.
local RemoteValidators = require("../../ReplicatedStorage/Payback/GameLogic/RemoteValidators")
local EconomyConfig = require("../../ReplicatedStorage/Payback/Config/EconomyConfig")
local Steal = require("../../ReplicatedStorage/Payback/GameLogic/Steal")

return function()
	local grid = table.create(20, 0)
	local rivals = EconomyConfig.rivals

	-- --- Spawn validation (handleSpawn) ---
	assert(RemoteValidators.validateSpawn(nil, grid) == false, "nil cell index rejected")
	assert(RemoteValidators.validateSpawn("5", grid) == false, "string cell index rejected")
	assert(RemoteValidators.validateSpawn(true, grid) == false, "boolean cell index rejected")
	assert(RemoteValidators.validateSpawn({}, grid) == false, "table cell index rejected")
	assert(
		RemoteValidators.validateSpawn(function() end, grid) == false,
		"function cell index rejected"
	)
	assert(RemoteValidators.validateSpawn(0, grid) == false, "cell index 0 rejected")
	assert(RemoteValidators.validateSpawn(21, grid) == false, "cell index 21 rejected")
	assert(RemoteValidators.validateSpawn(-1, grid) == false, "negative cell index rejected")
	assert(RemoteValidators.validateSpawn(1.5, grid) == false, "fractional cell index rejected")
	assert(RemoteValidators.validateSpawn(math.huge, grid) == false, "huge cell index rejected")
	assert(
		RemoteValidators.validateSpawn(-math.huge, grid) == false,
		"negative huge cell index rejected"
	)
	assert(RemoteValidators.validateSpawn(0 / 0, grid) == false, "NaN cell index rejected")
	assert(RemoteValidators.validateSpawn(1, grid) == true, "valid cell index accepted")
	assert(RemoteValidators.validateSpawn(20, grid) == true, "max cell index accepted")
	grid[1] = 1
	assert(RemoteValidators.validateSpawn(1, grid) == false, "occupied cell rejected")

	-- --- Extra arguments ---
	assert(RemoteValidators.validateArgCount(3, 2) == false, "extra arguments rejected")
	assert(RemoteValidators.validateArgCount(2, 2) == true, "exact argument count accepted")

	-- --- Merge validation (handleMerge) ---
	assert(RemoteValidators.mergeable(nil, 1, grid) == false, "nil cellA rejected")
	assert(RemoteValidators.mergeable(1, nil, grid) == false, "nil cellB rejected")
	assert(RemoteValidators.mergeable("1", "2", grid) == false, "string cells rejected")
	assert(RemoteValidators.mergeable({}, {}, grid) == false, "table cells rejected")
	assert(RemoteValidators.mergeable(1, 1, grid) == false, "same cell rejected")
	assert(RemoteValidators.mergeable(1, 2, grid) == false, "cell 2 empty cannot merge")
	assert(RemoteValidators.mergeable(0, 5, grid) == false, "cellA 0 rejected")
	assert(RemoteValidators.mergeable(5, 21, grid) == false, "cellB 21 rejected")
	assert(RemoteValidators.mergeable(0 / 0, 5, grid) == false, "NaN cellA rejected")
	assert(RemoteValidators.mergeable(5, math.huge, grid) == false, "huge cellB rejected")
	grid[2] = 1
	assert(RemoteValidators.mergeable(1, 2, grid) == true, "matching tier-1 cells accepted")
	grid[3] = 6
	grid[4] = 6
	assert(RemoteValidators.mergeable(3, 4, grid) == false, "max-tier cells cannot merge")
	assert(RemoteValidators.mergeable(1, 3, grid) == false, "non-matching tiers rejected")

	-- --- Collect validation (handleCollect) ---
	assert(RemoteValidators.validateCollect(nil, grid) == false, "nil collect cell rejected")
	assert(RemoteValidators.validateCollect("abc", grid) == false, "string collect cell rejected")
	assert(RemoteValidators.validateCollect(0, grid) == false, "collect cell 0 rejected")
	assert(RemoteValidators.validateCollect(21, grid) == false, "collect cell 21 rejected")
	assert(RemoteValidators.validateCollect(math.huge, grid) == false, "huge collect cell rejected")
	assert(RemoteValidators.validateCollect(0 / 0, grid) == false, "NaN collect cell rejected")
	assert(RemoteValidators.validateCollect(7, grid) == true, "valid collect cell accepted")

	-- --- Buy decoration validation (handleBuyDecoration) ---
	assert(RemoteValidators.validateBuyDecoration(nil, 6) == false, "nil defIndex rejected")
	assert(RemoteValidators.validateBuyDecoration("1", 6) == false, "string defIndex rejected")
	assert(RemoteValidators.validateBuyDecoration(0, 6) == false, "defIndex 0 rejected")
	assert(RemoteValidators.validateBuyDecoration(-1, 6) == false, "negative defIndex rejected")
	assert(RemoteValidators.validateBuyDecoration(7, 6) == false, "defIndex above count rejected")
	assert(RemoteValidators.validateBuyDecoration(6.5, 6) == false, "fractional defIndex rejected")
	assert(RemoteValidators.validateBuyDecoration(math.huge, 6) == false, "huge defIndex rejected")
	assert(RemoteValidators.validateBuyDecoration(0 / 0, 6) == false, "NaN defIndex rejected")
	assert(RemoteValidators.validateBuyDecoration(1, 6) == true, "valid defIndex accepted")
	assert(RemoteValidators.validateBuyDecoration(6, 6) == true, "max defIndex accepted")

	-- --- Payback visit validation (handlePaybackVisit) ---
	assert(RemoteValidators.validatePaybackVisit(nil, rivals) == false, "nil rivalId rejected")
	assert(RemoteValidators.validatePaybackVisit(123, rivals) == false, "number rivalId rejected")
	assert(RemoteValidators.validatePaybackVisit({}, rivals) == false, "table rivalId rejected")
	assert(RemoteValidators.validatePaybackVisit(true, rivals) == false, "boolean rivalId rejected")
	assert(
		RemoteValidators.validatePaybackVisit(function() end, rivals) == false,
		"function rivalId rejected"
	)
	assert(RemoteValidators.validatePaybackVisit("", rivals) == false, "empty rivalId rejected")
	assert(
		RemoteValidators.validatePaybackVisit(string.rep("a", 65), rivals) == false,
		"oversized rivalId rejected"
	)
	assert(
		RemoteValidators.validatePaybackVisit("nope", rivals) == false,
		"unknown rival id rejected"
	)
	assert(RemoteValidators.validatePaybackVisit("hazel", rivals) == true, "valid rivalId accepted")
	assert(RemoteValidators.validatePaybackVisit("pip", rivals) == true, "valid rivalId accepted")
	assert(RemoteValidators.validatePaybackVisit("mossy", rivals) == true, "valid rivalId accepted")
	assert(RemoteValidators.validatePaybackVisit("juniper", rivals) == true, "valid rivalId accepted")

	-- --- Welcome gift validation ---
	assert(RemoteValidators.validateWelcomeGift() == true, "welcome gift always valid")

	-- --- Steal clamp under hostile inputs (production Steal module) ---
	assert(
		Steal.compute(0 / 0, 100, 1) >= 1 and Steal.compute(0 / 0, 100, 1) <= 20,
		"NaN roll clamped"
	)
	assert(
		Steal.compute(math.huge, 100, 1) >= 1 and Steal.compute(math.huge, 100, 1) <= 20,
		"huge roll clamped"
	)
	assert(
		Steal.compute(-999, 100, 1) >= 1 and Steal.compute(-999, 100, 1) <= 20,
		"negative roll clamped"
	)
	assert(
		Steal.compute(30, 0 / 0, 1) >= 1 and Steal.compute(30, 0 / 0, 1) <= 20,
		"NaN rating clamped"
	)
	assert(
		Steal.compute(30, math.huge, 1) >= 1 and Steal.compute(30, math.huge, 1) <= 20,
		"huge rating clamped"
	)
end
