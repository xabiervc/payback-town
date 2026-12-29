--!strict
-- Pure Luau: offline income with 24h cap
-- No Roblox services. Time offsets passed in; no os.time/os.clock/Random.

local OfflineState = {}

type OfflineState = {
	lastSaveTick: number,
	offlineAccumulated: number,
	capHours: number,
}

type OfflineResult = {
	newState: OfflineState,
	coinsGained: number,
}

function OfflineState.new(capHours: number): OfflineState
	local self: OfflineState = {
		lastSaveTick = 0,
		offlineAccumulated = 0,
		capHours = capHours,
	}
	return self
end

function OfflineState.computeGained(
	state: OfflineState,
	timePassedTicks: number,
	incomeRatePerHour: number
): OfflineResult
	local maxAccumulated = state.capHours * incomeRatePerHour
	local potentialGained = timePassedTicks * incomeRatePerHour / 60 -- assuming ticks are in minutes
	local actualGained = math.min(potentialGained, maxAccumulated - state.offlineAccumulated)
	if actualGained < 0 then
		actualGained = 0
	end
	local newAccumulated = state.offlineAccumulated + actualGained

	return {
		newState = {
			lastSaveTick = timePassedTicks,
			offlineAccumulated = newAccumulated,
		},
		coinsGained = math.floor(actualGained),
	}
end

function OfflineState.reset(state: OfflineState): OfflineState
	return {
		lastSaveTick = 0,
		offlineAccumulated = 0,
		capHours = state.capHours,
	}
end

return OfflineState
