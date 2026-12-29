--!strict
-- Pure Luau: sell values
-- sell_value(tier) = tier^2 * 4
-- No Roblox services

local SellValue = {}

function SellValue.value(tier: number): number
	return tier * tier * 4
end

return SellValue
