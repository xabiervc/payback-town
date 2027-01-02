--!strict
-- Mutation Proof M2: Merge tier rule — only matching tiers < MAX_TIER can merge
local Merge = require("../../ReplicatedStorage/Payback/GameLogic/Merge")

return function()
	-- Matching tiers merge upward
	assert(Merge.merge(1, 1) == 2, "tier 1+1→2")
	assert(Merge.merge(2, 2) == 3, "tier 2+2→3")
	assert(Merge.merge(3, 3) == 4, "tier 3+3→4")
	assert(Merge.merge(4, 4) == 5, "tier 4+4→5")
	assert(Merge.merge(5, 5) == 6, "tier 5+5→6 (max)")
	-- Max tier cannot merge
	assert(Merge.merge(6, 6) == nil, "tier 6+6 cannot merge (MAX_TIER)")
	-- Non-matching tiers cannot merge
	assert(Merge.merge(1, 2) == nil, "tier 1+2 cannot merge")
	assert(Merge.merge(2, 3) == nil, "tier 2+3 cannot merge")
	assert(Merge.merge(3, 5) == nil, "tier 3+5 cannot merge")
	-- Empty tiles cannot merge
	assert(Merge.merge(0, 0) == nil, "tier 0+0 cannot merge")
	assert(Merge.merge(0, 1) == nil, "tier 0+1 cannot merge")
	assert(Merge.merge(1, 0) == nil, "tier 1+0 cannot merge")
end
