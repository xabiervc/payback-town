--!strict
-- Pure Luau: spawn energy regeneration
-- No Roblox services. Energy passed in as timestamps; no os.time/os.clock/Random.

type EnergyState = {
	spawnEnergy: number,
	lastRegenTick: number,
	regenInterval: number,
}

type EnergyResult = {
	spawnEnergy: number,
	didRegenerate: boolean,
	newTick: number,
}

local Energy = {}

function Energy.new(spawnEnergyMax: number, regenSeconds: number): EnergyState
	local self: EnergyState = {
		spawnEnergy = spawnEnergyMax,
		lastRegenTick = 0,
		regenInterval = regenSeconds,
	}
	return self
end

function Energy.regenerate(state: EnergyState, currentTick: number): EnergyResult
	local elapsedTicks = currentTick - state.lastRegenTick
	local regenTicks = math.floor(elapsedTicks / state.regenInterval)
	if regenTicks > 0 then
		local newEnergy = math.min(state.spawnEnergy + regenTicks, 5)
		local regenerated = newEnergy - state.spawnEnergy
		state.spawnEnergy = newEnergy
		state.lastRegenTick = currentTick
		return {
			spawnEnergy = state.spawnEnergy,
			didRegenerate = regenerated > 0,
			newTick = currentTick,
		}
	else
		return {
			spawnEnergy = state.spawnEnergy,
			didRegenerate = false,
			newTick = currentTick,
		}
	end
end

function Energy.canSpawn(state: EnergyState): boolean
	return state.spawnEnergy > 0
end

return Energy
