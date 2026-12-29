--!strict
-- Pure Luau: steal computation (clamped 1-20)
-- No Roblox services

local Steal = {}

function Steal.compute(roll: number, rivalRating: number, petBonus: number): number
	local raw = roll + math.floor(rivalRating / 20.0) + petBonus
	if raw < 1 then
		return 1
	end
	if raw > 20 then
		return 20
	end
	return raw
end

return Steal
