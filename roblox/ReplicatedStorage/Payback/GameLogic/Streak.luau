--!strict
-- Pure Luau: login streak with weekly forgiveness freeze
-- No Roblox services. Day offsets passed in; no os.time/os.clock/Random.

type StreakState = {
	count: number,
	freezeAvailable: boolean,
	freezeUsed: boolean,
	lastDay: number,
}

type StreakResult = {
	newState: StreakState,
	streakBroken: boolean,
	streakExtended: boolean,
}

local Streak = {}

function Streak.new(): StreakState
	local self: StreakState = {
		count = 0,
		freezeAvailable = false,
		freezeUsed = false,
		lastDay = 0,
	}
	return self
end

function Streak.updateDay(state: StreakState, dayIndex: number): StreakResult
	if dayIndex <= state.lastDay then
		return {
			newState = state,
			streakBroken = false,
			streakExtended = false,
		}
	end

	local gap = dayIndex - state.lastDay - 1

	if gap == 0 then
		state.count += 1
		state.lastDay = dayIndex
		if state.count % 7 == 0 then
			state.freezeAvailable = true
		end
		return {
			newState = state,
			streakBroken = false,
			streakExtended = true,
		}
	end

	if gap > 0 then
		if not state.freezeUsed and state.freezeAvailable then
			state.freezeUsed = true
			state.freezeAvailable = false
			state.lastDay = dayIndex
			return {
				newState = state,
				streakBroken = false,
				streakExtended = false,
			}
		end

		state.count = 0
		state.freezeAvailable = false
		state.freezeUsed = false
		state.lastDay = dayIndex
		return {
			newState = state,
			streakBroken = true,
			streakExtended = false,
		}
	end

	return {
		newState = state,
		streakBroken = false,
		streakExtended = false,
	}
end

function Streak.claimFreeze(state: StreakState): StreakState
	if state.freezeAvailable then
		state.freezeAvailable = false
		state.freezeUsed = true
	end
	return state
end

return Streak
