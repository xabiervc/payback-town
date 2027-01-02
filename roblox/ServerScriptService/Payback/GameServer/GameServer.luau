--!strict
-- Payback Town Game Server - main entry point
-- Server-authoritative: all game logic runs on server, client only sends requests.
-- All remote inputs are validated by RemoteValidators before any state mutation.
-- For the local Studio demo, players/remotes/dataStoreManager/clock can be
-- injected into GameServer.new() so handlers are testable in Lune without game
-- services. When omitted, real game services are resolved lazily.

local GameServer = {}
GameServer.__index = GameServer

local RemoteValidators = require("../../../ReplicatedStorage/Payback/GameLogic/RemoteValidators")
local EconomyConfig = require("../../../ReplicatedStorage/Payback/Config/EconomyConfig")
local DataStoreManager = require("./DataStoreManager")
local Grid = require("../../../ReplicatedStorage/Payback/GameLogic/Grid")
local Merge = require("../../../ReplicatedStorage/Payback/GameLogic/Merge")
local SellValue = require("../../../ReplicatedStorage/Payback/GameLogic/SellValue")
local VillageRating = require("../../../ReplicatedStorage/Payback/GameLogic/VillageRating")
local DecorationShop = require("../../../ReplicatedStorage/Payback/GameLogic/DecorationShop")
local WelcomeGift = require("../../../ReplicatedStorage/Payback/GameLogic/WelcomeGift")
local Harvest = require("../../../ReplicatedStorage/Payback/GameLogic/Harvest")
local Rivals = require("../../../ReplicatedStorage/Payback/GameLogic/Rivals")
local TokenBucket = require("../../../ReplicatedStorage/Payback/GameLogic/TokenBucket")

local function getPlayers()
	return game:GetService("Players")
end

local function getReplicatedStorage()
	return game:GetService("ReplicatedStorage")
end

local DefaultClock = {
	now = function(): number
		return os.time()
	end,
}

-- Token-bucket rate limits per remote action: { burst, refill tokens/sec }.
-- Defaults allow normal fast play (for example 10 merges in 3 seconds) while
-- rejecting sustained abuse (hundreds of calls per second).
local DEFAULT_RATE_LIMITS = {
	SpawnRequest = { burst = 10, refill = 1.0 },
	MergeRequest = { burst = 10, refill = 1.0 },
	CollectRequest = { burst = 10, refill = 1.0 },
	BuyDecorationRequest = { burst = 10, refill = 1.0 },
	PaybackVisitRequest = { burst = 1, refill = 0.01 }, -- one-per-day is enforced separately
	WelcomeGiftRequest = { burst = 1, refill = 0.01 },
	PrestigeRequest = { burst = 5, refill = 0.1 },
}

local REMOTE_NAMES = {
	"SpawnRequest",
	"MergeRequest",
	"CollectRequest",
	"BuyDecorationRequest",
	"PaybackVisitRequest",
	"WelcomeGiftRequest",
	"PrestigeRequest",
	"DataUpdate",
	"InboxSync",
}

function GameServer.new(
	players: any?,
	replicatedStorage: any?,
	remotes: { [string]: any }?,
	dataStoreManager: any?,
	clock: { now: () -> number }?,
	rateLimits: { [string]: { burst: number, refill: number } }?
): GameServer
	local self = setmetatable({}, GameServer)

	self._playerSessions = {}
	self._remotes = remotes or {}
	self._players = players or getPlayers()
	self._replicatedStorage = replicatedStorage or getReplicatedStorage()
	self._dataStoreManager = dataStoreManager or DataStoreManager.new()
	self._clock = clock or DefaultClock
	self._rateLimits = rateLimits or DEFAULT_RATE_LIMITS
	-- One token bucket per player per remote action.
	self._buckets = {} -- [playerId][remoteName] = TokenBucket
	-- Remotes we've already warned about (nil remote -> warn once)
	self._warnedRemotes = {} -- [remoteName] = true
	return self
end

function GameServer:_resolveRemotes()
	if self._remotes.SpawnRequest ~= nil then
		return -- injected for testing
	end
	local PaybackFolder = self._replicatedStorage:WaitForChild("Payback")
	local NetworkFolder = PaybackFolder:WaitForChild("Network")
	for _, name in ipairs(REMOTE_NAMES) do
		self._remotes[name] = NetworkFolder:WaitForChild(name)
	end
end

function GameServer:_fireClient(remoteName: string, player: Player, update: any)
	local remote = self._remotes[remoteName]
	if remote == nil then
		if not self._warnedRemotes[remoteName] then
			self._warnedRemotes[remoteName] = true
			warn(string.format("GameServer: remote '%s' is nil; cannot FireClient", remoteName))
		end
		return
	end
	remote:FireClient(player, update)
end

function GameServer:_ensureBucket(playerId: string, remoteName: string): TokenBucket
	local bucketByPlayer = self._buckets[playerId]
	if not bucketByPlayer then
		bucketByPlayer = {}
		self._buckets[playerId] = bucketByPlayer
	end
	local bucket = bucketByPlayer[remoteName]
	if not bucket then
		local cfg = self._rateLimits[remoteName]
		if cfg then
			bucket = TokenBucket.new(cfg.burst, cfg.refill, self._clock)
		else
			-- No rate limit configured for this remote.
			bucket = TokenBucket.new(0, 0, self._clock)
		end
		bucketByPlayer[remoteName] = bucket
	end
	return bucket
end

function GameServer:_consumeToken(player: Player, remoteName: string): boolean
	local playerId = tostring(player.UserId)
	local bucket = self:_ensureBucket(playerId, remoteName)
	return bucket:consume(1)
end

function GameServer:_connectRemotes()
	self:_resolveRemotes()

	local remotes = self._remotes
	remotes.SpawnRequest.OnServerInvoke = function(player, cellIndex)
		return self:handleSpawn(player, cellIndex)
	end
	remotes.MergeRequest.OnServerInvoke = function(player, cellA, cellB)
		return self:handleMerge(player, cellA, cellB)
	end
	remotes.CollectRequest.OnServerInvoke = function(player, cellIndex)
		return self:handleCollect(player, cellIndex)
	end
	remotes.BuyDecorationRequest.OnServerInvoke = function(player, defIndex)
		return self:handleBuyDecoration(player, defIndex)
	end
	remotes.PaybackVisitRequest.OnServerInvoke = function(player, rivalId)
		return self:handlePaybackVisit(player, rivalId)
	end
	remotes.WelcomeGiftRequest.OnServerInvoke = function(player)
		return self:handleWelcomeGift(player)
	end
	remotes.PrestigeRequest.OnServerInvoke = function(player)
		return self:handlePrestige(player)
	end
end

function GameServer:start()
	self:_connectRemotes()

	self._players.PlayerAdded:Connect(function(player)
		self:onPlayerAdded(player)
	end)

	self._players.PlayerRemoving:Connect(function(player)
		self:onPlayerRemoving(player)
	end)

	-- BindToClose: flush all pending saves
	game:BindToClose(function()
		self._dataStoreManager:flushAll()
	end)

	-- Autosave loop
	task.spawn(function()
		while true do
			task.wait(60) -- autosave every 60 seconds
			self._dataStoreManager:autosave()
		end
	end)
end

function GameServer:onPlayerAdded(player: Player)
	local profile = self._dataStoreManager:loadProfile(player)
	if not profile then
		-- Kick player if profile can't be loaded
		player:Kick("Failed to load your village. Please try again.")
		return
	end

	-- Store session reference
	self._playerSessions[tostring(player.UserId)] = {
		profile = profile,
		joinedAt = self._clock.now(),
	}

	-- Process pending inbox actions (payback visits received while offline)
	local processed = self._dataStoreManager:processInbox(tostring(player.UserId))
	if processed > 0 then
		self._dataStoreManager:markDirty(player)
		self:_fireClient("DataUpdate", player, {
			type = "inbox_processed",
			processed = processed,
			profile = profile,
		})
	end

	-- Welcome gift: grant +50 acorns once on first join (idempotent).
	local welcomeResult = WelcomeGift.grant(profile :: any)
	if welcomeResult.coinsGranted > 0 then
		self._dataStoreManager:markDirty(player)
		self:_fireClient("DataUpdate", player, {
			type = "welcome_gift",
			coinsGranted = welcomeResult.coinsGranted,
			profile = profile,
		})
	end

	-- Replicate initial state to client via DataUpdate remote
	self:_fireClient("DataUpdate", player, {
		type = "initial",
		profile = profile,
	})
end

function GameServer:onPlayerRemoving(player: Player)
	self._dataStoreManager:releasePlayer(player)
	self._playerSessions[tostring(player.UserId)] = nil
end

-- Server-authoritative action handlers (called by remotes)

function GameServer:handleSpawn(player: Player, ...)
	local cellIndex = select(1, ...)
	if select("#", ...) > 1 then
		return { success = false, message = "Extra arguments" }
	end
	if not self:_consumeToken(player, "SpawnRequest") then
		return { success = false, message = "Too many requests" }
	end

	local profile = self._dataStoreManager:getProfile(tostring(player.UserId))
	if not profile then
		return { success = false, message = "Profile not loaded" }
	end

	local ok, err = RemoteValidators.validateSpawn(cellIndex, profile.grid :: any)
	if not ok then
		return { success = false, message = err }
	end

	if profile.spawnEnergy <= 0 then
		return { success = false, message = "No energy" }
	end

	-- Execute spawn
	profile.grid[cellIndex] = 1
	profile.spawnEnergy -= 1
	self._dataStoreManager:markDirty(player)

	-- Replicate update
	self:_fireClient("DataUpdate", player, {
		type = "spawn",
		cellIndex = cellIndex,
		tier = 1,
		profile = profile,
	})

	return { success = true, message = "Spawned acorn" }
end

function GameServer:handleMerge(player: Player, ...)
	local cellA = select(1, ...)
	local cellB = select(2, ...)
	if select("#", ...) > 2 then
		return { success = false, message = "Extra arguments" }
	end
	if not self:_consumeToken(player, "MergeRequest") then
		return { success = false, message = "Too many requests" }
	end

	local profile = self._dataStoreManager:getProfile(tostring(player.UserId))
	if not profile then
		return { success = false, message = "Profile not loaded" }
	end

	local ok, err = RemoteValidators.mergeable(cellA, cellB, profile.grid :: any)
	if not ok then
		return { success = false, message = err }
	end

	local tierA: number = profile.grid[cellA]
	local tierB: number = profile.grid[cellB]

	-- Execute merge via pure logic
	local newTier = Merge.merge(tierA, tierB)
	if not newTier then
		return { success = false, message = "Cannot merge these items" }
	end

	profile.grid[cellB] = newTier
	profile.grid[cellA] = 0

	-- Calculate reward
	local reward = SellValue.value(newTier)
	profile.coins += reward

	self._dataStoreManager:markDirty(player)

	-- Replicate update
	self:_fireClient("DataUpdate", player, {
		type = "merge",
		cellA = cellA,
		cellB = cellB,
		newTier = newTier,
		reward = reward,
		profile = profile,
	})

	return { success = true, message = string.format("Merged to tier %d, +%d coins", newTier, reward) }
end

function GameServer:handleBuyDecoration(player: Player, ...)
	local defIndex = select(1, ...)
	if select("#", ...) > 1 then
		return { success = false, message = "Extra arguments" }
	end
	if not self:_consumeToken(player, "BuyDecorationRequest") then
		return { success = false, message = "Too many requests" }
	end

	local ok, err = RemoteValidators.validateBuyDecoration(defIndex, #EconomyConfig.decorations)
	if not ok then
		return { success = false, message = err }
	end

	local profile = self._dataStoreManager:getProfile(tostring(player.UserId))
	if not profile then
		return { success = false, message = "Profile not loaded" }
	end

	local defs = EconomyConfig.decorations
	local def = defs[defIndex :: any]
	if not def then
		return { success = false, message = "Decoration not available" }
	end

	-- Validate: rating unlock
	if profile.villageRating < def.unlockRating then
		return {
			success = false,
			message = string.format("Locked until Village Rating %d", def.unlockRating),
		}
	end

	-- Validate: affordability (keeps coins >= 0 invariant)
	if profile.coins < def.cost then
		return { success = false, message = "Not enough coins" }
	end

	-- Execute purchase via pure logic
	local shopState = {
		owned = profile.decorationsOwned or {},
		totalRating = profile.villageRating,
	}
	local result = DecorationShop.buy(defIndex :: any, defs, shopState)

	if not result.success then
		return { success = false, message = result.message }
	end

	-- Apply purchase
	profile.coins = profile.coins - def.cost
	profile.villageRating = result.newState.totalRating
	table.insert(profile.decorationsOwned, defIndex :: any)
	self._dataStoreManager:markDirty(player)

	-- Replicate update
	self:_fireClient("DataUpdate", player, {
		type = "decoration_bought",
		defIndex = defIndex,
		name = def.name,
		cost = def.cost,
		rating = def.rating,
		profile = profile,
	})

	return {
		success = true,
		message = string.format("Placed %s in your hollow (+%d rating)", def.name, def.rating),
		newRating = profile.villageRating,
	}
end

function GameServer:handlePaybackVisit(player: Player, ...)
	local rivalId = select(1, ...)
	if select("#", ...) > 1 then
		return { success = false, message = "Extra arguments" }
	end

	local ok, err = RemoteValidators.validatePaybackVisit(rivalId, EconomyConfig.rivals)
	if not ok then
		return { success = false, message = err }
	end

	local thiefId = tostring(player.UserId)
	if rivalId == thiefId then
		return { success = false, message = "Cannot visit your own village" }
	end

	local profile = self._dataStoreManager:getProfile(thiefId)
	if not profile then
		return { success = false, message = "Profile not loaded" }
	end

	-- One payback visit per day per player (server clock, injected for tests).
	-- Checked before the rate limit so the business-rule message takes priority.
	local today = os.date("%Y-%m-%d", self._clock.now())
	if profile.lastPaybackDate == today then
		return { success = false, message = "Already visited a rival today" }
	end

	if not self:_consumeToken(player, "PaybackVisitRequest") then
		return { success = false, message = "Too many requests" }
	end

	local rival = Rivals.getRivalById(EconomyConfig.rivals :: any, rivalId)
	if not rival then
		return { success = false, message = "Rival not found" }
	end

	-- Steal: server-computed, clamped 1-20 (pet bonus from squirrel = +1; pets
	-- are post-demo scope, hook kept for when the pet system lands).
	local petBonus = 0
	local stolen = Rivals.computeSteal(rival.rating, profile.rivalRating or 0, petBonus)
	profile.coins += stolen
	profile.lastPaybackDate = today
	self._dataStoreManager:markDirty(player)

	-- Create idempotent payback action for the rival's inbox (async, applied when
	-- the rival joins or saves). Dedup happens in Inbox.addAction.
	local actionId = "payback_"
		.. thiefId
		.. "_"
		.. tostring(self._clock.now())
		.. "_"
		.. tostring(math.random(1000, 9999))
	local paybackAction = {
		id = actionId,
		type = "payback",
		payload = {
			from = thiefId,
			fromName = player.Name,
			amount = stolen,
			rivalId = rivalId,
		},
		ts = self._clock.now(),
	}

	-- Append to rival's inbox via UpdateAsync (works even if rival is offline)
	local inboxOk = self._dataStoreManager:addInboxAction(rival.id, paybackAction)

	-- Replicate update to thief
	self:_fireClient("DataUpdate", player, {
		type = "payback_visit",
		rivalId = rivalId,
		rivalName = rival.name,
		stolen = stolen,
		profile = profile,
		inboxDelivered = inboxOk,
	})

	return {
		success = true,
		message = string.format("Visited %s and acquired %d acorns!", rival.name, stolen),
		stolen = stolen,
		rivalName = rival.name,
		inboxDelivered = inboxOk,
	}
end

-- Collect a cell (Golden Acorn harvest frees the cell and pays sellValue x 2).
function GameServer:handleCollect(player: Player, ...)
	local cellIndex = select(1, ...)
	if select("#", ...) > 1 then
		return { success = false, message = "Extra arguments" }
	end
	if not self:_consumeToken(player, "CollectRequest") then
		return { success = false, message = "Too many requests" }
	end

	local profile = self._dataStoreManager:getProfile(tostring(player.UserId))
	if not profile then
		return { success = false, message = "Profile not loaded" }
	end

	local ok, err = RemoteValidators.validateCollect(cellIndex, profile.grid :: any)
	if not ok then
		return { success = false, message = err }
	end

	local result = Harvest.collectCell(profile :: any, cellIndex, SellValue.value)
	if not result.harvested then
		return { success = false, message = "Nothing to harvest here" }
	end

	self._dataStoreManager:markDirty(player)

	self:_fireClient("DataUpdate", player, {
		type = "harvest",
		cellIndex = cellIndex,
		coinsGained = result.coinsGained,
		profile = profile,
	})

	return {
		success = true,
		message = string.format(
			"Harvested a Golden Acorn: +%d acorns! The tile is free again.",
			result.coinsGained
		),
		coinsGained = result.coinsGained,
	}
end

-- Welcome gift: grant +50 acorns once (idempotent, client-requestable).
function GameServer:handleWelcomeGift(player: Player, ...)
	if select("#", ...) > 0 then
		return { success = false, message = "Extra arguments" }
	end

	local profile = self._dataStoreManager:getProfile(tostring(player.UserId))
	if not profile then
		return { success = false, message = "Profile not loaded" }
	end

	local ok, err = RemoteValidators.validateWelcomeGift()
	if not ok then
		return { success = false, message = err }
	end

	local result = WelcomeGift.grant(profile :: any)
	if result.coinsGranted == 0 then
		return { success = false, message = "Welcome gift already claimed" }
	end

	self._dataStoreManager:markDirty(player)

	self:_fireClient("DataUpdate", player, {
		type = "welcome_gift",
		coinsGranted = result.coinsGranted,
		profile = profile,
	})

	return {
		success = true,
		message = string.format("Welcome gift: +%d acorns, on the house!", result.coinsGranted),
		coinsGranted = result.coinsGranted,
	}
end

-- Prestige: spend coins for a permanent acorn multiplier (PrestigeRequest remote).
function GameServer:handlePrestige(player: Player, ...)
	if select("#", ...) > 0 then
		return { success = false, message = "Extra arguments" }
	end
	if not self:_consumeToken(player, "PrestigeRequest") then
		return { success = false, message = "Too many requests" }
	end

	local profile = self._dataStoreManager:getProfile(tostring(player.UserId))
	if not profile then
		return { success = false, message = "Profile not loaded" }
	end

	local prestigeCfg = EconomyConfig.prestige
	if profile.prestigeLevel >= prestigeCfg.max_level then
		return { success = false, message = "Max prestige level reached" }
	end

	local nextLevel = profile.prestigeLevel + 1
	local cost = prestigeCfg.base_cost * nextLevel
	if profile.coins < cost then
		return { success = false, message = "Not enough coins" }
	end

	profile.coins -= cost
	profile.prestigeLevel = nextLevel
	self._dataStoreManager:markDirty(player)

	self:_fireClient("DataUpdate", player, {
		type = "prestige",
		level = nextLevel,
		multiplier = 1.0 + prestigeCfg.multiplier_per_level * nextLevel,
		profile = profile,
	})

	return {
		success = true,
		message = string.format(
			"Prestige level %d reached! Multiplier: %.2fx",
			nextLevel,
			1.0 + prestigeCfg.multiplier_per_level * nextLevel
		),
		level = nextLevel,
	}
end

return GameServer
