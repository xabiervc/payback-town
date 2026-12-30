--!strict
-- Pure logic: rival matchmaking and steal computation.
-- Deterministic rival selection by rating bucket, bounded catch-up.
-- No Roblox services: testable in Lune.
-- Source: spec/rivals.json (Hazel, Pip, Mossy, Juniper).

local Steal = require("./Steal")

local Rivals = {}

type Rival = {
	id: string,
	name: string,
	rating: number,
	score: number,
	trait: string,
	retaliation: number,
}

-- Select rivals whose rating is within +/- bucketSize of the player's rating.
-- Returns up to maxResults rivals, sorted by rating distance (closest first).
-- If fewer than maxResults are in range, fills with the closest available rivals.
function Rivals.selectRivals(
	allRivals: { Rival },
	playerRating: number,
	bucketSize: number,
	maxResults: number
): { Rival }
	local inRange: { Rival } = {}
	local outOfRange: { Rival } = {}

	for _, rival in ipairs(allRivals) do
		local distance = math.abs(rival.rating - playerRating)
		if distance <= bucketSize then
			table.insert(inRange, rival)
		else
			table.insert(outOfRange, rival)
		end
	end

	-- Sort in-range by distance (closest first)
	table.sort(inRange, function(a, b)
		return math.abs(a.rating - playerRating) < math.abs(b.rating - playerRating)
	end)

	-- Sort out-of-range by distance (closest first) for fill-in
	table.sort(outOfRange, function(a, b)
		return math.abs(a.rating - playerRating) < math.abs(b.rating - playerRating)
	end)

	-- Take up to maxResults from in-range first
	local selected: { Rival } = {}
	for i = 1, math.min(maxResults, #inRange) do
		table.insert(selected, inRange[i])
	end

	-- Fill remaining slots from out-of-range
	local remaining = maxResults - #selected
	for i = 1, math.min(remaining, #outOfRange) do
		table.insert(selected, outOfRange[i])
	end

	return selected
end

-- Get a rival by ID from the rival list.
function Rivals.getRivalById(allRivals: { Rival }, rivalId: string): Rival?
	for _, rival in ipairs(allRivals) do
		if rival.id == rivalId then
			return rival
		end
	end
	return nil
end

-- Compute the steal amount for a payback visit against a rival.
-- Uses Steal.compute with the rival's rating, clamped to 1-20.
-- petBonus is +1 if the player has the squirrel pet (payback_bonus).
function Rivals.computeSteal(rivalRating: number, playerRating: number, petBonus: number): number
	-- Roll 3-8 based on rival rating (higher rating = harder to steal from)
	local roll = math.random(3, 8)
	local stolen = Steal.compute(roll, rivalRating, petBonus)
	return stolen
end

-- Compute the retaliation amount: a fraction of the stolen amount, clamped 1-20.
function Rivals.computeRetaliation(stolen: number, retaliationRate: number): number
	local raw = math.floor(stolen * retaliationRate)
	return Steal.compute(0, raw, 0) -- clamp to 1-20 via Steal.compute
end

return Rivals
