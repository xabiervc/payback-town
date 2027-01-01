--!strict
-- Suite: Achievements module tests
-- Source: achievements.json (15 achievement definitions)

local Achievements = require("../ReplicatedStorage/Payback/GameLogic/Achievements")

local defs = {
	{ id = "first_merge", name = "First Steps", tier = 1, target = 1, stat = "merges_total" },
	{
		id = "merge_master_10",
		name = "Merge Apprentice",
		tier = 2,
		target = 10,
		stat = "merges_total",
	},
	{ id = "streak_7", name = "Weekly Wanderer", tier = 2, target = 7, stat = "streak_count" },
	{ id = "combo_5", name = "Combo Initiate", tier = 2, target = 5, stat = "best_combo" },
}

return function()
	local state = Achievements.new(defs)

	-- Initially nothing unlocked
	assert(Achievements.isUnlocked(state, "first_merge") == false, "not unlocked initially")
	assert(#state.unlocked == 0, "no achievements unlocked initially")

	-- Update progress below target
	Achievements.updateProgress(state, "merges_total", 1)
	assert(Achievements.isUnlocked(state, "first_merge") == true, "first_merge unlocked at count=1")

	-- Double reward not given
	local secondUnlock = Achievements.checkUnlock(state, defs[1])
	assert(secondUnlock.message == "Already unlocked.", "no double unlock")

	-- Progress below target stays locked
	Achievements.updateProgress(state, "streak_count", 5)
	assert(Achievements.isUnlocked(state, "streak_7") == false, "streak_7 not unlocked at 5")

	-- At target unlocks
	Achievements.updateProgress(state, "streak_count", 7)
	assert(Achievements.isUnlocked(state, "streak_7") == true, "streak_7 unlocked at count=7")

	-- Verify unlock list grows
	local unlockCount = #state.unlocked
	assert(unlockCount == 2, "two achievements unlocked")

	-- Unknown achievement
	local unknown = Achievements.checkUnlock(state, { id = "nonexistent", target = 1 })
	assert(#unknown.unlocked == unlockCount, "unknown achievement doesn't add to unlocked list")
end
