--!strict
-- Pure Luau: achievement tracking
-- No Roblox services.

local Achievements = {}

type AchievementDef = {
	id: string,
	name: string,
	description: string,
	tier: number,
	reward: { type: string, amount: number },
	target: number,
	stat: string,
}

type AchievementProgress = {
	id: string,
	current: number,
	claimed: boolean,
}

type AchievementsState = {
	progress: { AchievementProgress },
	unlocked: { string },
}

local function isUnlocked(unlocked: { string }, id: string): boolean
	for _, unlockedId in ipairs(unlocked) do
		if unlockedId == id then
			return true
		end
	end
	return false
end

Achievements = {
	new = function(definitions: { AchievementDef }): AchievementsState
		local progress = {}
		for _, def in ipairs(definitions) do
			table.insert(progress, { id = def.id, current = 0, claimed = false })
		end
		return { progress = progress, unlocked = {} }
	end,

	updateProgress = function(
		state: AchievementsState,
		stat: string,
		value: number
	): AchievementsState
		for _, prog in ipairs(state.progress) do
			if prog.id == stat then
				prog.current = value
			end
		end
		return state
	end,

	checkUnlock = function(
		state: AchievementsState,
		def: AchievementDef
	): { unlocked: { string }, message: string }
		for _, prog in ipairs(state.progress) do
			if prog.id == def.id then
				if prog.current >= def.target then
					if not isUnlocked(state.unlocked, def.id) then
						table.insert(state.unlocked, def.id)
						return { unlocked = state.unlocked, message = string.format("Unlocked: %s", def.name) }
					end
				end
				return { unlocked = state.unlocked, message = "Already unlocked." }
			end
		end
		return { unlocked = state.unlocked, message = "Achievement not found." }
	end,

	isUnlocked = function(state: AchievementsState, id: string): boolean
		return isUnlocked(state.unlocked, id)
	end,

	getProgress = function(state: AchievementsState, id: string): number?
		for _, prog in ipairs(state.progress) do
			if prog.id == id then
				return prog.current
			end
		end
		return nil
	end,
}

return Achievements
