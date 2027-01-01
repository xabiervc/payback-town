--!strict
-- Suite: SellValue module tests
-- Source: tests/unit/gamestate_unit.gd (sell_value formula: tier^2 * 4)

local SellValue = require("../ReplicatedStorage/Payback/GameLogic/SellValue")

return function()
	assert(SellValue.value(0) == 0, "Empty tier sell value = 0")
	assert(SellValue.value(1) == 4, "Acorn sell value = 4")
	assert(SellValue.value(2) == 16, "Pinecone sell value = 16")
	assert(SellValue.value(3) == 36, "Berry Basket sell value = 36")
	assert(SellValue.value(4) == 64, "Honeycomb sell value = 64")
	assert(SellValue.value(5) == 100, "Treasure Chest sell value = 100")
	assert(SellValue.value(6) == 144, "Golden Acorn sell value = 144")

	-- Verify formula: tier^2 * 4
	for t = 0, 6 do
		assert(SellValue.value(t) == t * t * 4, "sell_value(" .. t .. ") == " .. tostring(t * t * 4))
	end
end
