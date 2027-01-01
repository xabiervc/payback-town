--!strict
-- Suite: Seeded fuzz test with invariants
-- Source: tests/fuzz/fuzz_test.gd (5000 iterations, invariant checking)
-- Seed: 1798423902 (same as Godot fuzz test)

local Steal = require("../ReplicatedStorage/Payback/GameLogic/Steal")
local Grid = require("../ReplicatedStorage/Payback/GameLogic/Grid")
local Merge = require("../ReplicatedStorage/Payback/GameLogic/Merge")

-- Simple seeded RNG (linear congruential generator)
local SEED = 1798423902
local rngState = SEED

local function rng(min, max)
	rngState = (1103515245 * rngState + 12345) % 2147483648
	return min + (rngState % (max - min + 1))
end

return function()
	local iterations = 5000
	local invariantFailures = 0

	for i = 1, iterations do
		-- Generate random game state
		local rating = rng(0, 500)
		local roll = rng(1, 30)
		local petBonus = rng(0, 1) -- 0 or 1

		-- Invariant: steal is always within 1-20
		local stolen = Steal.compute(roll, rating, petBonus)
		if stolen < 1 or stolen > 20 then
			invariantFailures = invariantFailures + 1
			warn(
				string.format(
					"FAIL iteration %d: steal=%d out of bounds (roll=%d, rating=%d, petBonus=%d)",
					i,
					stolen,
					roll,
					rating,
					petBonus
				)
			)
		end

		-- Invariant: grid always valid
		local grid = Grid.new(5, 4)
		for cell = 1, 20 do
			grid:spawn(rng(1, 6), cell)
		end
		for cell = 1, 20 do
			local tier = grid:get(cell)
			if tier < 0 or tier > 6 then
				invariantFailures = invariantFailures + 1
				warn(string.format("FAIL iteration %d: invalid tier %d at cell %d", i, tier, cell))
			end
		end

		-- Invariant: merge produces valid tier
		local tierA = rng(1, 6)
		local tierB = rng(1, 6)
		local result = Merge.merge(tierA, tierB)
		if result ~= nil then
			if result < 1 or result > 6 then
				invariantFailures = invariantFailures + 1
				warn(string.format("FAIL iteration %d: merge produced invalid tier %d", i, result))
			end
		end
	end

	assert(
		invariantFailures == 0,
		string.format(
			"Fuzz test: %d invariant failures out of %d iterations (seed %d)",
			invariantFailures,
			iterations,
			SEED
		)
	)

	print(
		string.format("Fuzz test: %d iterations, 0 invariant violations, seed %d", iterations, SEED)
	)
end
