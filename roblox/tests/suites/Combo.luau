--!strict
-- Suite: Combo module tests
local Combo = require("../../ReplicatedStorage/Payback/GameLogic/Combo")

return function()
	local combo = Combo.new(8)
	assert(combo:current() == 0, "combo starts at 0")

	combo:record()
	assert(combo:current() == 1, "combo starts at 1")

	combo:record()
	assert(combo:current() == 2, "combo continues to 2")

	assert(Combo.bonus(3) == 6, "combo 3 gives bonus 6")
	assert(Combo.bonus(1) == 0, "combo 1 gives bonus 0")
end
