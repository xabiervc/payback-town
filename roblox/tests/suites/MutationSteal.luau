--!strict
-- Mutation Proof M1: Steal clamp — must never exceed 20 or drop below 1
local Steal = require("../../ReplicatedStorage/Payback/GameLogic/Steal")

return function()
	-- Upper boundary: even with max roll and max rating, steal = 20
	local stolen = Steal.compute(30, 99999, 1)
	assert(stolen == 20, "steal clamped exactly to 20, not above")
	-- Lower boundary: even with min roll/min rating, steal >= 1
	stolen = Steal.compute(1, 1, 0)
	assert(stolen == 1, "steal clamped exactly to 1, not below")
	-- Just below clamp threshold: rating 200 * roll 30 = huge, still capped at 20
	stolen = Steal.compute(30, 200, 1)
	assert(stolen == 20, "steal clamped to 20 even at threshold")
	-- Just above clamp: rating 1, roll 1 = tiny, still floor at 1
	stolen = Steal.compute(1, 1, 0)
	assert(stolen >= 1, "steal never below 1")
end
