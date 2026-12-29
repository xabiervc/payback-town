--!strict
-- Pure Luau: village rating computation
-- No Roblox services

local VillageRating = {}
VillageRating.__index = VillageRating

function VillageRating.new(): VillageRating
	local self = setmetatable({}, VillageRating)
	self._rating = 0
	return self
end

function VillageRating:current(): number
	return self._rating
end

function VillageRating:addDecoration(rating: number)
	self._rating += rating
end

return VillageRating
