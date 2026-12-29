--!strict
-- Pure Luau: prestige system
-- No Roblox services

local Prestige = {}
Prestige.__index = Prestige

function Prestige.new(baseCost: number, multiplierPerLevel: number, maxLevel: number): Prestige
	local self = setmetatable({}, Prestige)
	self.baseCost = baseCost
	self.multiplierPerLevel = multiplierPerLevel
	self.maxLevel = maxLevel
	self.currentLevel = 0
	return self
end

function Prestige:cost(level: number): number
	return self.baseCost * level
end

function Prestige:multiplier(level: number): number
	return 1.0 + self.multiplierPerLevel * level
end

function Prestige:currentMultiplier(): number
	return self:multiplier(self.currentLevel)
end

return Prestige
