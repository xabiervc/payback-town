--!strict
-- Payback Town Save Schema v2
-- Defines save data structure, versioning, migration (v1→v2), and validation.
-- Pure Luau: no Roblox services. Used by DataStoreManager for save/load.
--
-- Schema v2 fields:
--   version: number (=2)
--   playerId: string
--   coins: number
--   grid: {number}          -- 20 cells, tiers 0-6
--   spawnEnergy: number     -- 0-5
--   decorationsOwned: {number}  -- decoration indices owned
--   discoveredTiers: {boolean}  -- tier discovery flags
--   petsOwned: {string}     -- pet IDs owned
--   activePetId: string
--   prestigeLevel: number   -- 0-10
--   feudScore: number
--   streakCount: number
--   lastLoginDate: string
--   actionQueue: {{id: string, type: string, payload: any, ts: number}}
--   processedActionIds: {string}
--   villageName: string

local SaveSchema = {}

SaveSchema.SCHEMA_VERSION = 2

type ProfileData = {
	version: number,
	playerId: string,
	coins: number,
	grid: { number },
	spawnEnergy: number,
	decorationsOwned: { number },
	discoveredTiers: { boolean },
	petsOwned: { string },
	activePetId: string,
	prestigeLevel: number,
	feudScore: number,
	streakCount: number,
	lastLoginDate: string,
	actionQueue: { { id: string, type: string, payload: any, ts: number } },
	processedActionIds: { string },
	villageName: string,
	welcomeGiftClaimed: boolean,
	inbox: { { id: string, type: string, payload: any, ts: number } },
	inboxProcessedIds: { string },
	rivalRating: number,
	tutorialCompleted: boolean,
	language: string,
}

-- Create a default profile for a new player (v2)
function SaveSchema.defaultProfile(playerId: string): ProfileData
	return {
		version = 2,
		playerId = playerId,
		coins = 20,
		grid = table.create(20, 0),
		spawnEnergy = 5,
		decorationsOwned = {},
		discoveredTiers = {},
		petsOwned = {},
		activePetId = "",
		prestigeLevel = 0,
		feudScore = 0,
		streakCount = 0,
		lastLoginDate = "",
		actionQueue = {},
		processedActionIds = {},
		villageName = "Your Hollow",
		welcomeGiftClaimed = false,
		inbox = {},
		inboxProcessedIds = {},
		rivalRating = 0,
		tutorialCompleted = false,
		language = "EN",
	}
end

-- Validate that data conforms to the v2 schema. Returns true if valid, error string if not.
function SaveSchema.validate(data: any): (boolean, string?)
	if type(data) ~= "table" then
		return false, "save data is not a table"
	end

	if type(data.version) ~= "number" then
		return false, "missing or invalid 'version' field"
	end

	if data.version ~= 2 then
		return false, string.format("unsupported schema version: %d (expected 2)", data.version)
	end

	if type(data.playerId) ~= "string" then
		return false, "missing or invalid 'playerId' field"
	end

	if type(data.coins) ~= "number" then
		return false, "missing or invalid 'coins' field"
	end

	if type(data.grid) ~= "table" then
		return false, "missing or invalid 'grid' field"
	end
	for _, v in ipairs(data.grid) do
		if type(v) ~= "number" or v < 0 or v > 6 then
			return false, "grid cell contains invalid tier value"
		end
	end

	if type(data.spawnEnergy) ~= "number" then
		return false, "missing or invalid 'spawnEnergy' field"
	end

	if type(data.decorationsOwned) ~= "table" then
		return false, "missing or invalid 'decorationsOwned' field"
	end

	if type(data.discoveredTiers) ~= "table" then
		return false, "missing or invalid 'discoveredTiers' field"
	end

	if type(data.petsOwned) ~= "table" then
		return false, "missing or invalid 'petsOwned' field"
	end

	if type(data.activePetId) ~= "string" then
		return false, "missing or invalid 'activePetId' field"
	end

	if type(data.prestigeLevel) ~= "number" then
		return false, "missing or invalid 'prestigeLevel' field"
	end

	if type(data.feudScore) ~= "number" then
		return false, "missing or invalid 'feudScore' field"
	end

	if type(data.streakCount) ~= "number" then
		return false, "missing or invalid 'streakCount' field"
	end

	if type(data.lastLoginDate) ~= "string" then
		return false, "missing or invalid 'lastLoginDate' field"
	end

	if type(data.actionQueue) ~= "table" then
		return false, "missing or invalid 'actionQueue' field"
	end

	if type(data.processedActionIds) ~= "table" then
		return false, "missing or invalid 'processedActionIds' field"
	end

	if type(data.villageName) ~= "string" then
		return false, "missing or invalid 'villageName' field"
	end

	if type(data.welcomeGiftClaimed) ~= "boolean" then
		return false, "missing or invalid 'welcomeGiftClaimed' field"
	end

	if type(data.inbox) ~= "table" then
		return false, "missing or invalid 'inbox' field"
	end

	if type(data.inboxProcessedIds) ~= "table" then
		return false, "missing or invalid 'inboxProcessedIds' field"
	end

	if type(data.rivalRating) ~= "number" then
		return false, "missing or invalid 'rivalRating' field"
	end

	if type(data.tutorialCompleted) ~= "boolean" then
		return false, "missing or invalid 'tutorialCompleted' field"
	end

	if type(data.language) ~= "string" then
		return false, "missing or invalid 'language' field"
	end

	return true, nil
end

-- Migrate v1 save data to v2 schema.
-- v1 data: {coins, grid, spawnEnergy, decorationsOwned, discoveredTiers,
--   welcome_gift_claimed, player_id, rival_name, rival_id, rival_rating,
--   last_payback_date, times_i_got_hit, streak_count, last_login_date,
--   streak_freeze_available, tutorial_completed, merges_today,
--   decorations_today, mission_rewards_claimed, mission_date,
--   incoming_payback_pending, incoming_payback_from, incoming_payback_amount,
--   feud_score, season_key, season_reward_claimed, payback_history,
--   best_combo, rivals_data, current_seasonal_event, seasonal_event_start,
--   seasonal_event_claimed, prestige_level, prestige_points, total_merges,
--   total_golden_harvested, total_decorations_placed, total_paybacks_done,
--   village_rating_peak, discovered_tiers_count, season_wins,
--   achievements_unlocked, last_save_unix, offline_coins_accumulated,
--   save_version = 1}
--
-- v2 data adds: petsOwned={}, activePetId="", processedActionIds={},
--   villageName="Your Hollow", version=2
function SaveSchema.migrateV1ToV2(v1: any): ProfileData
	local v2 = SaveSchema.defaultProfile(v1.player_id or "")

	-- Preserve all fields that exist in v1
	if type(v1.coins) == "number" then
		v2.coins = v1.coins
	end
	if type(v1.grid) == "table" then
		v2.grid = v1.grid
	end
	if type(v1.spawnEnergy) == "number" then
		v2.spawnEnergy = v1.spawnEnergy
	end
	if type(v1.decorationsOwned) == "table" then
		v2.decorationsOwned = v1.decorationsOwned
	end
	if type(v1.discoveredTiers) == "table" then
		v2.discoveredTiers = v1.discoveredTiers
	end
	if type(v1.streakCount) == "number" then
		v2.streakCount = v1.streakCount
	end
	if type(v1.lastLoginDate) == "string" then
		v2.lastLoginDate = v1.lastLoginDate
	end
	if type(v1.feudScore) == "number" then
		v2.feudScore = v1.feudScore
	end
	if type(v1.prestigeLevel) == "number" then
		v2.prestigeLevel = v1.prestigeLevel
	end
	if type(v1.villageName) == "string" then
		v2.villageName = v1.villageName
	end

	-- v2-specific fields that v1 didn't have (use defaults from defaultProfile)
	v2.version = 2
	v2.petsOwned = {} -- v1 had no pets
	v2.activePetId = "" -- v1 had no active pet
	v2.processedActionIds = {} -- v1 had no action queue dedup
	-- v1 tracked welcome_gift_claimed; migrate it, defaulting to false
	if type(v1.welcome_gift_claimed) == "boolean" then
		v2.welcomeGiftClaimed = v1.welcome_gift_claimed
	else
		v2.welcomeGiftClaimed = false
	end

	-- v1 had incoming_payback_pending/incoming_payback_from/incoming_payback_amount;
	-- v2 uses the inbox array. Migrate any pending payback as a single inbox action.
	if type(v1.incoming_payback_pending) == "boolean" and v1.incoming_payback_pending == true then
		local action = {
			id = "migrated_" .. (v1.player_id or "unknown") .. "_" .. tostring(os.time()),
			type = "payback",
			payload = {
				from = v1.incoming_payback_from or "unknown",
				amount = v1.incoming_payback_amount or 0,
			},
			ts = v1.last_save_unix or os.time(),
		}
		table.insert(v2.inbox, action)
	end

	v2.inboxProcessedIds = {}
	v2.rivalRating = type(v1.rival_rating) == "number" and v1.rival_rating or 0

	-- v1 tracked tutorial_completed; migrate it, defaulting to false
	if type(v1.tutorial_completed) == "boolean" then
		v2.tutorialCompleted = v1.tutorial_completed
	else
		v2.tutorialCompleted = false
	end

	-- v1 had no language field; default to "EN"
	v2.language = "EN"

	return v2
end

return SaveSchema
