--!strict
-- Suite: Merge module tests
-- Source: tests/unit/gamestate_unit.gd (merge rules)

local Merge = require("../ReplicatedStorage/Payback/GameLogic/Merge")

return function()
	assert(Merge.merge(1, 1) == 2, "Acorn + Acorn = Pinecone")
	assert(Merge.merge(2, 2) == 3, "Pinecone + Pinecone = Berry Basket")
	assert(Merge.merge(3, 3) == 4, "Berry Basket + Berry Basket = Honeycomb")
	assert(Merge.merge(4, 4) == 5, "Honeycomb + Honeycomb = Treasure Chest")
	assert(Merge.merge(5, 5) == 6, "Treasure Chest + Treasure Chest = Golden Acorn")
	assert(Merge.merge(6, 6) == nil, "Golden Acorn cannot merge (already MAX_TIER)")
	assert(Merge.merge(1, 2) == nil, "Acorn + Pinecone cannot merge (different tiers)")
	assert(Merge.merge(0, 0) == nil, "Empty tiles cannot merge")
	assert(Merge.merge(0, 1) == nil, "Empty + Acorn cannot merge")
	assert(Merge.merge(1, 0) == nil, "Acorn + Empty cannot merge")
end
