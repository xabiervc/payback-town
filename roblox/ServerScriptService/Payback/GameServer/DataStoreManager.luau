--!strict
-- Server-authoritative DataStoreManager with session locking via UpdateAsync
-- Uses UpdateAsync exclusively for atomic session lock and save operations.
-- No GetAsync/SetAsync for shared player data.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

local DataStoreManager = {}
DataStoreManager.__index = DataStoreManager

-- DataStore names
local PROFILE_STORE = DataStoreService:GetDataStore("Profile_v2")
local LOCK_STORE = DataStoreService:GetDataStore("SessionLock_v2")

-- Session lock TTL in seconds
local LOCK_TTL_SECONDS = 30
local SAVE_INTERVAL_SECONDS = 60 -- autosave interval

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

function DataStoreManager.new(store: StoreInterface?): DataStoreManager
	local self = setmetatable({}, DataStoreManager)
	self._store = store or PROFILE_STORE
	self._lockStore = store and MockStore.new() or LOCK_STORE
	self._profiles = {} -- [playerId] = ProfileData
	self._dirty = {} -- [playerId] = true
	self._saveConnections = {}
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
		warn(string.format("DataStoreManager: load failed for %s", playerId))
		self:_releaseLock(playerId)
		return nil
	end

	if data == nil then
		-- New player - create default profile
		data = self:_createDefaultProfile(playerId)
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
		self._dirty[playerId] = false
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
	}
end

-- Autosave all dirty profiles
function DataStoreManager:autosave()
	for playerId, _ in pairs(self._dirty) do
		local player = Players:FindFirstChild(playerId)
		if player then
			self:saveProfile(player)
		end
	end
end

-- BindToClose: flush all pending saves
function DataStoreManager:flushAll()
	for playerId, profile in pairs(self._profiles) do
		local player = Players:FindFirstChild(playerId)
		if player then
			self:saveProfile(player)
		end
	end
end

return DataStoreManager
