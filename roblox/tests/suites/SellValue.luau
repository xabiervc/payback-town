--!strict
-- Suite: SellValue module tests
local SellValue = require("../../ReplicatedStorage/Payback/GameLogic/SellValue")

return function()
	assert(SellValue.value(1) == 4, "Acorn sell value")
	assert(SellValue.value(2) == 16, "Pinecone sell value")
	assert(SellValue.value(3) == 36, "Berry Basket sell value")
	assert(SellValue.value(4) == 64, "Honeycomb sell value")
	assert(SellValue.value(5) == 100, "Treasure Chest sell value")
	assert(SellValue.value(6) == 144, "Golden Acorn sell value")
	assert(SellValue.value(0) == 0, "Empty tier sell value")
end
