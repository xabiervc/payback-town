--!strict
-- Suite: VillageRating module tests
local VillageRating = require("../../ReplicatedStorage/Payback/GameLogic/VillageRating")

return function()
	local rating = VillageRating.new()
	assert(rating:current() == 0, "rating starts at 0")

	rating:addDecoration(10)
	assert(rating:current() == 10, "rating after decoration")

	rating:addDecoration(26)
	assert(rating:current() == 36, "rating after two decorations")
end
