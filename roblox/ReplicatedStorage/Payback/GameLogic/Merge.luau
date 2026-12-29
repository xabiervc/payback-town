--!strict
-- Pure Luau: merge rules
-- No Roblox services

local Merge = {}

function Merge.merge(tierA: number, tierB: number): number?
	if tierA == 0 or tierB == 0 then
		return nil
	end
	if tierA ~= tierB then
		return nil
	end
	if tierA >= 6 then
		return nil -- Tier-6 Golden Acorn cannot merge
	end
	return tierA + 1
end

return Merge
