--!strict
-- Pure Luau: mission tracking
-- No Roblox services.

type MissionDef = {
	id: string,
	name: string,
	target: number,
	reward: number,
}

type MissionProgress = {
	id: string,
	current: number,
	claimed: boolean,
}

type MissionsState = {
	progress: { MissionProgress },
}

type MissionsResult = {
	success: boolean,
	newState: MissionsState,
	message: string,
}

local Missions = {}

function Missions.new(definitions: { MissionDef }): MissionsState
	local progress: { MissionProgress } = {}
	for _, def in ipairs(definitions) do
		table.insert(progress, {
			id = def.id,
			current = 0,
			claimed = false,
		})
	end
	return {
		progress = progress,
	}
end

function Missions.incrementProgress(state: MissionsState, missionId: string): MissionsState
	for _, prog in ipairs(state.progress) do
		if prog.id == missionId then
			prog.current += 1
		end
	end
	return state
end

function Missions.claimReward(state: MissionsState, missionId: string): MissionsResult
	for _, prog in ipairs(state.progress) do
		if prog.id == missionId then
			if prog.claimed then
				return {
					success = false,
					newState = state,
					message = "Already claimed.",
				}
			end
			prog.claimed = true
			return {
				success = true,
				newState = state,
				message = "Claimed reward.",
			}
		end
	end
	return {
		success = false,
		newState = state,
		message = "Mission not found.",
	}
end

function Missions.getProgress(state: MissionsState, missionId: string): number?
	for _, prog in ipairs(state.progress) do
		if prog.id == missionId then
			return prog.current
		end
	end
	return nil
end

return Missions
