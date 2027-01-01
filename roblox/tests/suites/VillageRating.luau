--!strict
-- Suite: VillageRating module tests
-- Source: tests/unit/gamestate_unit.gd (rating calculation)

local VillageRating = require("../ReplicatedStorage/Payback/GameLogic/VillageRating")

return function()
	local rating = VillageRating.new()
	assert(rating:current() == 0, "rating starts at 0")

	rating:addDecoration(10)
	assert(rating:current() == 10, "rating after decoration (10)")

	rating:addDecoration(26)
	assert(rating:current() == 36, "rating after two decorations (36)")

	-- Pet bonus: 5% rating bonus from decorations
	assert(rating:current() == 36, "no pet bonus applied by default")
end
