--!strict
-- Pure logic: Golden Acorn harvest.
-- Collecting a tier-6 (Golden Acorn) cell frees the cell and pays sellValue x 2.
-- No Roblox services: deterministic and testable in Lune.
-- Source: Godot golden acorn harvest rule.

local Harvest = {}

-- GOLDEN_ACORN_TIER is the tier of the collectible legendary treasure.
local GOLDEN_ACORN_TIER: number = 6

type Profile = {
	grid: { number },
	coins: number,
}

-- Collects a cell at cellIndex. If the cell holds a Golden Acorn (tier 6),
-- frees the cell (sets to 0) and pays sellValue(tier) x 2. Otherwise does nothing.
-- sellValue is injected so this module stays decoupled from any sell-value module.
-- Returns { profile, harvested: boolean, coinsGained: number }.
function Harvest.collectCell(
	profile: Profile,
	cellIndex: number,
	sellValue: (number) -> number
): { profile: Profile, harvested: boolean, coinsGained: number }
	local tier = profile.grid[cellIndex]
	if tier ~= GOLDEN_ACORN_TIER then
		return { profile = profile, harvested = false, coinsGained = 0 }
	end

	profile.grid[cellIndex] = 0
	local coinsGained = sellValue(GOLDEN_ACORN_TIER) * 2
	profile.coins += coinsGained

	return { profile = profile, harvested = true, coinsGained = coinsGained }
end

return Harvest
