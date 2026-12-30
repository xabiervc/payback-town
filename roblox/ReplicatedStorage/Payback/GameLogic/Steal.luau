--!strict
-- Pure Luau: steal computation (clamped 1-20)
-- No Roblox services

local Steal = {}

function Steal.compute(roll: number, rivalRating: number, petBonus: number): number
	local raw = roll + math.floor(rivalRating / 20.0) + petBonus
	-- NaN propagates through arithmetic; catch it so the clamp invariant holds
	if raw ~= raw then
		raw = 1
	end
	if raw < 1 then
		return 1
	end
	if raw > 20 then
		return 20
	end
	return raw
end

return Steal
