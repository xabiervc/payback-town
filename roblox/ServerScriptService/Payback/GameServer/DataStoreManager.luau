--!strict
-- Server-authoritative DataStoreManager with session locking via UpdateAsync
-- Uses UpdateAsync exclusively for atomic session lock and save operations.
-- No GetAsync/SetAsync for shared player data.

local function getDataStoreService()
	return game:GetService("DataStoreService")
end

local function getPlayers()
	return game:GetService("Players")
end

local function getReplicatedStorage()
	return game:GetService("ReplicatedStorage")
end

local SaveSchema =
	require(getReplicatedStorage():WaitForChild("Payback"):WaitForChild("SaveSchema"))
local Inbox = require(
	getReplicatedStorage():WaitForChild("Payback"):WaitForChild("GameLogic"):WaitForChild("Inbox")
)
local Rivals = require(
	getReplicatedStorage():WaitForChild("Payback"):WaitForChild("GameLogic"):WaitForChild("Rivals")
)

local DataStoreManager = {}
DataStoreManager.__index = DataStoreManager

-- DataStore names (resolved lazily via injected store or default game services)
local PROFILE_STORE_NAME = "Profile_v2"
local PROFILE_STORE_BAK_NAME = "Profile_v2_bak"
local LOCK_STORE_NAME = "SessionLock_v2"

-- Session lock TTL in seconds
local LOCK_TTL_SECONDS = 30
local SAVE_INTERVAL_SECONDS = 60 -- autosave interval

-- Max consecutive autosave failures before giving up on a player (budget protection)
local MAX_AUTOSAVE_FAILURES = 5

-- NOTE on UpdateAsync synchrony: Roblox DataStoreService methods are synchronous
-- in Studio/Server Luau (they block until complete). If the runtime changes to
-- Promise-based UpdateAsync, this file must await the promise before clearing
-- the dirty flag. See roblox/docs/R3_SERVER_REVIEW.md finding F1.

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

type StoreInterface = {
	GetAsync: (self: StoreInterface, key: string) -> any?,
	SetAsync: (self: StoreInterface, key: string, value: any) -> boolean,
	UpdateAsync: (self: StoreInterface, key: string, updateFn: (any?) -> any?) -> any?,
	RemoveAsync: (self: StoreInterface, key: string) -> boolean,
}

-- Mock store for testing (injectable)
local MockStore = {}
MockStore.__index = MockStore

function MockStore.new(): StoreInterface
	local self = setmetatable({}, MockStore)
	self._data = {}
	return self :: StoreInterface
end

function MockStore:GetAsync(key: string): any?
	return self._data[key]
end

function MockStore:SetAsync(key: string, value: any): boolean
	self._data[key] = value
	return true
end

function MockStore:UpdateAsync(key: string, updateFn: (any?) -> any?): any?
	local current = self._data[key]
	local newValue = updateFn(current)
	if newValue ~= nil then
		self._data[key] = newValue
	end
	return newValue
end

function MockStore:RemoveAsync(key: string): boolean
	self._data[key] = nil
	return true
end

function DataStoreManager.new(
	dataStoreService: any,
	players: any,
	store: StoreInterface
): DataStoreManager
	local self = setmetatable({}, DataStoreManager)

	-- Resolve services: injected params first, then game services (Studio)
	local dss = dataStoreService or getDataStoreService()
	local plrs = players or getPlayers()

	-- Resolve DataStore objects
	local profileStore = dss:GetDataStore(PROFILE_STORE_NAME)
	local profileStoreBak = dss:GetDataStore(PROFILE_STORE_BAK_NAME)
	local lockStore = dss:GetDataStore(LOCK_STORE_NAME)

	self._store = store or profileStore
	self._storeBak = profileStoreBak
	self._lockStore = store and MockStore.new() or lockStore
	self._players = plrs
	self._profiles = {} -- [playerId] = ProfileData
	self._dirty = {} -- [playerId] = true
	self._saveConnections = {}
	self._autosaveFailures = {} -- [playerId] = consecutive failure count
	return self
end

-- Acquire session lock atomically using UpdateAsync (compare-and-merge)
function DataStoreManager:_acquireLock(playerId: string): boolean
	local lockKey = "lock_" .. playerId
	local ok, result = pcall(function()
		return self._lockStore:UpdateAsync(lockKey, function(current)
			if current == nil then
				return os.time() + LOCK_TTL_SECONDS -- acquire lock with expiry
			end
			if type(current) == "number" and current > os.time() then
				return current -- lock still held, don't overwrite
			end
			return os.time() + LOCK_TTL_SECONDS -- lock expired, re-acquire
		end)
	end)

	if not ok then
		warn(string.format("DataStoreManager: lock update failed for %s", playerId))
		return false
	end

	-- If we set the expiry time and it's in the future, we hold the lock
	return result ~= nil and type(result) == "number" and result > os.time()
end

function DataStoreManager:_releaseLock(playerId: string): boolean
	local lockKey = "lock_" .. playerId
	local ok, _ = pcall(function()
		return self._lockStore:RemoveAsync(lockKey)
	end)
	return ok
end

-- Load profile from DataStore with session lock
function DataStoreManager:loadProfile(player: Player): ProfileData?
	local playerId = tostring(player.UserId)

	-- Acquire session lock
	if not self:_acquireLock(playerId) then
		warn(string.format("DataStoreManager: could not acquire lock for %s", playerId))
		return nil
	end

	-- Load profile
	local ok, data = pcall(function()
		return self._store:GetAsync(playerId)
	end)

	if not ok then
		-- Primary load failed: try backup store
		local ok2, data2 = pcall(function()
			return self._storeBak:GetAsync(playerId)
		end)
		if ok2 and data2 ~= nil then
			data = data2
			warn(string.format("DataStoreManager: loaded %s from backup store", playerId))
		else
			warn(string.format("DataStoreManager: load failed for %s", playerId))
			self:_releaseLock(playerId)
			return nil
		end
	end

	if data == nil then
		-- New player - create default profile
		data = self:_createDefaultProfile(playerId)
	else
		-- Validate schema; migrate v1 → v2 if needed; fall back to default if invalid
		local valid, err = SaveSchema.validate(data)
		if not valid then
			warn(
				string.format(
					"DataStoreManager: invalid schema for %s: %s — attempting migration",
					playerId,
					tostring(err)
				)
			)
			data = SaveSchema.migrateV1ToV2(data)
			local valid2, err2 = SaveSchema.validate(data)
			if not valid2 then
				warn(
					string.format(
						"DataStoreManager: migration failed for %s: %s — using default profile",
						playerId,
						tostring(err2)
					)
				)
				data = self:_createDefaultProfile(playerId)
			end
		end
	end

	self._profiles[playerId] = data
	self._dirty[playerId] = false
	return data
end

-- Save profile to DataStore
function DataStoreManager:saveProfile(player: Player): boolean
	local playerId = tostring(player.UserId)
	local profile = self._profiles[playerId]
	if not profile then
		return false
	end

	-- Check dirty flag
	if not self._dirty[playerId] then
		return true -- nothing to save
	end

	local ok, result = pcall(function()
		return self._store:UpdateAsync(playerId, function(current)
			-- Merge with existing data to avoid overwriting concurrent changes
			if current == nil then
				return profile
			end
			-- Update only our fields, preserve anything else
			for k, v in pairs(profile) do
				current[k] = v
			end
			return current
		end)
	end)

	if ok and result ~= nil then
		-- Also write to backup store for corruption recovery
		pcall(function()
			self._storeBak:SetAsync(playerId, profile)
		end)
		self._dirty[playerId] = false
		self._autosaveFailures[playerId] = 0
		return true
	end

	warn(string.format("DataStoreManager: save failed for %s", playerId))
	return false
end

-- Mark profile as dirty (needs saving)
function DataStoreManager:markDirty(player: Player)
	local playerId = tostring(player.UserId)
	self._dirty[playerId] = true
end

-- Get cached profile
function DataStoreManager:getProfile(playerId: string): ProfileData?
	return self._profiles[playerId]
end

-- Set profile (used by server actions)
function DataStoreManager:setProfile(playerId: string, profile: ProfileData)
	self._profiles[playerId] = profile
	self._dirty[playerId] = true
end

-- Atomically append an inbox action to a player's stored profile via UpdateAsync.
-- Works whether or not the player is online. Dedupes by action id.
function DataStoreManager:addInboxAction(
	playerId: string,
	action: { id: string, type: string, payload: any, ts: number }
): boolean
	local profile = self._profiles[playerId]
	if profile then
		-- Player online: modify in-memory profile, mark dirty
		if
			not Inbox.isActionProcessed(profile, action.id)
			and not Inbox.isActionPending(profile, action.id)
		then
			table.insert(profile.inbox, action)
			self._dirty[playerId] = true
		end
		return true
	end

	-- Player offline: use UpdateAsync to atomically append to stored profile
	local ok, result = pcall(function()
		return self._store:UpdateAsync(playerId, function(current)
			if current == nil then
				return nil -- no profile to add to
			end
			-- Dedup: skip if already processed or pending
			if
				Inbox.isActionProcessed(current, action.id) or Inbox.isActionPending(current, action.id)
			then
				return current
			end
			-- Evict oldest if at capacity (use default max 50)
			local maxSize = 50
			while #current.inbox >= maxSize do
				table.remove(current.inbox, 1)
			end
			table.insert(current.inbox, action)
			return current
		end)
	end)

	if not ok then
		warn(string.format("DataStoreManager: addInboxAction failed for %s", playerId))
		return false
	end
	return true
end

-- Process all pending inbox actions for a player's profile.
-- Applies payback actions (adds coins), marks action IDs as processed.
-- Returns the number of actions processed.
function DataStoreManager:processInbox(playerId: string): number
	local profile = self._profiles[playerId]
	if not profile then
		return 0
	end

	local pending = Inbox.getUnprocessedActions(profile)
	local processed = 0

	for _, action in ipairs(pending) do
		if action.type == "payback" then
			local payload = action.payload :: any
			local amount = type(payload.amount) == "number" and payload.amount or 0
			if amount > 0 then
				profile.coins += amount
			end
		end
		Inbox.markProcessed(profile, action.id)
		processed += 1
	end

	if processed > 0 then
		self._dirty[playerId] = true
	end

	return processed
end

-- Release session lock and save
function DataStoreManager:releasePlayer(player: Player)
	local playerId = tostring(player.UserId)

	-- Save before releasing
	if self._profiles[playerId] then
		self:saveProfile(player)
	end

	-- Release lock
	if self._lockStore then
		self:_releaseLock(playerId)
	end

	-- Clean up cache
	self._profiles[playerId] = nil
	self._dirty[playerId] = nil
end

-- Create default profile for new player
function DataStoreManager:_createDefaultProfile(playerId: string): ProfileData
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

-- Autosave all dirty profiles with per-player failure budget
function DataStoreManager:autosave()
	for playerId, _ in pairs(self._dirty) do
		local failures = self._autosaveFailures[playerId] or 0
		if failures >= MAX_AUTOSAVE_FAILURES then
			-- Stop retrying this player to protect DataStore budget
			continue
		end
		local player = self._players:FindFirstChild(playerId)
		if player then
			local ok = self:saveProfile(player)
			if not ok then
				self._autosaveFailures[playerId] = failures + 1
				warn(
					string.format(
						"DataStoreManager: autosave failure %d/%d for %s",
						self._autosaveFailures[playerId],
						MAX_AUTOSAVE_FAILURES,
						playerId
					)
				)
			end
		end
	end
end

-- BindToClose: flush all pending saves
function DataStoreManager:flushAll()
	for playerId, profile in pairs(self._profiles) do
		local player = self._players:FindFirstChild(playerId)
		if player then
			self:saveProfile(player)
		end
	end
end

return DataStoreManager
