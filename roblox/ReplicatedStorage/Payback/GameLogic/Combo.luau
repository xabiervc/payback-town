--!strict
-- Pure Luau: combo tracking
-- No Roblox services

local Combo = {}
Combo.__index = Combo

function Combo.new(windowSeconds: number): Combo
	local self = setmetatable({}, Combo)
	self.windowSeconds = windowSeconds
	self.currentStreak = 0
	self.lastMergeTime = 0
	return self
end

function Combo:record(currentTime: number?)
	if currentTime == nil then
		currentTime = 0
	end
	if self.lastMergeTime > 0 and currentTime - self.lastMergeTime > self.windowSeconds then
		self.currentStreak = 1
	else
		self.currentStreak = self.currentStreak + 1
	end
	self.lastMergeTime = currentTime
end

function Combo:current(): number
	return self.currentStreak
end

function Combo.bonus(streak: number): number
	return math.max(0, streak - 1) * 3
end

return Combo
