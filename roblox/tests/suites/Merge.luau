--!strict
-- Suite: Merge module tests
local Merge = require("../../ReplicatedStorage/Payback/GameLogic/Merge")

return function()
	assert(Merge.merge(1, 1) == 2, "Acorn + Acorn = Pinecone")
	assert(Merge.merge(2, 2) == 3, "Pinecone + Pinecone = Berry Basket")
	assert(Merge.merge(1, 2) == nil, "Acorn + Pinecone cannot merge")
	assert(Merge.merge(6, 6) == nil, "Golden Acorn cannot merge")
	assert(Merge.merge(0, 0) == nil, "Empty tiles cannot merge")
end
