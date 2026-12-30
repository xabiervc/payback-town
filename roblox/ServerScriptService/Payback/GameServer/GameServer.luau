--!strict
-- Payback Town Game Server - main entry point
-- Server-authoritative: all game logic runs on server, client only sends requests.
-- For the local demo, DataStoreManager uses injectable mock store; no live
-- DataStore required for local Studio playtest.

local function getPlayers()
	return game:GetService("Players")
end

local function getReplicatedStorage()
	return game:GetService("ReplicatedStorage")
end

local DataStoreManager = require(script.Parent.DataStoreManager)
local Grid = require(
	getReplicatedStorage():WaitForChild("Payback"):WaitForChild("GameLogic"):WaitForChild("Grid")
)
local Merge = require(
	getReplicatedStorage():WaitForChild("Payback"):WaitForChild("GameLogic"):WaitForChild("Merge")
)
local SellValue = require(
	getReplicatedStorage():WaitForChild("Payback"):WaitForChild("GameLogic"):WaitForChild("SellValue")
)
local VillageRating = require(
	getReplicatedStorage()
		:WaitForChild("Payback")
		:WaitForChild("GameLogic")
		:WaitForChild("VillageRating")
)
local DecorationShop = require(
	getReplicatedStorage()
		:WaitForChild("Payback")
		:WaitForChild("GameLogic")
		:WaitForChild("DecorationShop")
)
local WelcomeGift = require(
	getReplicatedStorage()
		:WaitForChild("Payback")
		:WaitForChild("GameLogic")
		:WaitForChild("WelcomeGift")
)
local Harvest = require(
	getReplicatedStorage():WaitForChild("Payback"):WaitForChild("GameLogic"):WaitForChild("Harvest")
)

local GameServer = {}
GameServer.__index = GameServer

local dataStoreManager: DataStoreManager.DataStoreManager = DataStoreManager.new()

function GameServer.new(players, replicatedStorage): GameServer
	local self = setmetatable({}, GameServer)
	self._playerSessions = {}
	self._remotes = {}
	self._players = players or getPlayers()
	self._replicatedStorage = replicatedStorage or getReplicatedStorage()
	return self
end

function GameServer:_connectRemotes()
	local PaybackFolder = self._replicatedStorage:WaitForChild("Payback")
	local NetworkFolder = PaybackFolder:WaitForChild("Network")

	-- Resolve remote references
	self._remotes.SpawnRequest = NetworkFolder:WaitForChild("SpawnRequest")
	self._remotes.MergeRequest = NetworkFolder:WaitForChild("MergeRequest")
	self._remotes.CollectRequest = NetworkFolder:WaitForChild("CollectRequest")
	self._remotes.BuyDecorationRequest = NetworkFolder:WaitForChild("BuyDecorationRequest")
	self._remotes.PaybackVisitRequest = NetworkFolder:WaitForChild("PaybackVisitRequest")
	self._remotes.WelcomeGiftRequest = NetworkFolder:WaitForChild("WelcomeGiftRequest")

	-- Connect server-side handlers
	self._remotes.SpawnRequest.OnServerInvoke = function(player, cellIndex)
		return self:handleSpawn(player, cellIndex)
	end

	self._remotes.MergeRequest.OnServerInvoke = function(player, cellA, cellB)
		return self:handleMerge(player, cellA, cellB)
	end

	self._remotes.CollectRequest.OnServerInvoke = function(player, cellIndex)
		return self:handleCollect(player, cellIndex)
	end

	self._remotes.BuyDecorationRequest.OnServerInvoke = function(player, defIndex)
		return self:handleBuyDecoration(player, defIndex)
	end

	self._remotes.PaybackVisitRequest.OnServerInvoke = function(player, rivalId)
		return self:handlePaybackVisit(player, rivalId)
	end

	self._remotes.WelcomeGiftRequest.OnServerInvoke = function(player)
		return self:handleWelcomeGift(player)
	end
end

function GameServer:start()
	self:_connectRemotes()

	-- Connect player join/leave events
	self._players.PlayerAdded:Connect(function(player)
		self:onPlayerAdded(player)
	end)

	self._players.PlayerRemoving:Connect(function(player)
		self:onPlayerRemoving(player)
	end)

	-- BindToClose: flush all pending saves
	game:BindToClose(function()
		dataStoreManager:flushAll()
	end)

	-- Autosave loop
	task.spawn(function()
		while true do
			task.wait(60) -- autosave every 60 seconds
			dataStoreManager:autosave()
		end
	end)
end

function GameServer:onPlayerAdded(player: Player)
	local profile = dataStoreManager:loadProfile(player)
	if not profile then
		-- Kick player if profile can't be loaded
		player:Kick("Failed to load your village. Please try again.")
		return
	end

	-- Store session reference
	self._playerSessions[player.UserId] = {
		profile = profile,
		joinedAt = os.time(),
	}

	-- Process pending inbox actions (payback visits received while offline)
	local processed = dataStoreManager:processInbox(tostring(player.UserId))
	if processed > 0 then
		dataStoreManager:markDirty(player)
		NetworkFolder.DataUpdate:FireClient(player, {
			type = "inbox_processed",
			processed = processed,
			profile = profile,
		})
	end

	-- Welcome gift: grant +50 acorns once on first join (idempotent).
	local welcomeResult = WelcomeGift.grant(profile :: any)
	if welcomeResult.coinsGranted > 0 then
		dataStoreManager:markDirty(player)
		NetworkFolder.DataUpdate:FireClient(player, {
			type = "welcome_gift",
			coinsGranted = welcomeResult.coinsGranted,
			profile = profile,
		})
	end

	-- Replicate initial state to client via DataUpdate remote
	NetworkFolder.DataUpdate:FireClient(player, {
		type = "initial",
		profile = profile,
	})
end

function GameServer:onPlayerRemoving(player: Player)
	dataStoreManager:releasePlayer(player)
	self._playerSessions[player.UserId] = nil
end

-- Server-authoritative action handlers (called by remotes)
function GameServer:handleSpawn(player: Player, cellIndex: number)
	-- Validate input
	if type(cellIndex) ~= "number" or cellIndex < 1 or cellIndex > 20 then
		warn(string.format("Invalid cell index from %s: %s", player.Name, tostring(cellIndex)))
		return { success = false, message = "Invalid cell index" }
	end

	local profile = dataStoreManager:getProfile(tostring(player.UserId))
	if not profile then
		return { success = false, message = "Profile not loaded" }
	end

	-- Validate: cell must be empty
	if profile.grid[cellIndex] ~= 0 then
		return { success = false, message = "Cell occupied" }
	end

	-- Validate: energy available
	if profile.spawnEnergy <= 0 then
		return { success = false, message = "No energy" }
	end

	-- Execute spawn
	profile.grid[cellIndex] = 1
	profile.spawnEnergy -= 1
	dataStoreManager:markDirty(player)

	-- Replicate update
	NetworkFolder.DataUpdate:FireClient(player, {
		type = "spawn",
		cellIndex = cellIndex,
		tier = 1,
		profile = profile,
	})

	return { success = true, message = "Spawned acorn" }
end

function GameServer:handleMerge(player: Player, cellA: number, cellB: number)
	if type(cellA) ~= "number" or type(cellB) ~= "number" then
		return { success = false, message = "Invalid cell indices" }
	end
	if cellA < 1 or cellA > 20 or cellB < 1 or cellB > 20 then
		return { success = false, message = "Cell indices out of range" }
	end
	if cellA == cellB then
		return { success = false, message = "Same cell" }
	end

	local profile = dataStoreManager:getProfile(tostring(player.UserId))
	if not profile then
		return { success = false, message = "Profile not loaded" }
	end

	local tierA = profile.grid[cellA]
	local tierB = profile.grid[cellB]

	if tierA <= 0 or tierB <= 0 then
		return { success = false, message = "Both cells need items" }
	end
	if tierA ~= tierB then
		return { success = false, message = "Items do not match" }
	end
	if tierA >= 6 then
		return { success = false, message = "Golden Acorn cannot merge" }
	end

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

	dataStoreManager:markDirty(player)

	-- Replicate update
	NetworkFolder.DataUpdate:FireClient(player, {
		type = "merge",
		cellA = cellA,
		cellB = cellB,
		newTier = newTier,
		reward = reward,
		profile = profile,
	})

	return { success = true, message = string.format("Merged to tier %d, +%d coins", newTier, reward) }
end

function GameServer:handleBuyDecoration(player: Player, defIndex: number)
	if type(defIndex) ~= "number" or defIndex < 1 then
		return { success = false, message = "Invalid decoration index" }
	end

	local profile = dataStoreManager:getProfile(tostring(player.UserId))
	if not profile then
		return { success = false, message = "Profile not loaded" }
	end

	-- Get decoration definitions from EconomyConfig
	local EconomyConfig = require(
		ReplicatedStorage:WaitForChild("Payback"):WaitForChild("Config"):WaitForChild("EconomyConfig")
	)
	local defs = EconomyConfig.decorations

	local def = defs[defIndex]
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

	-- Validate: affordability
	if profile.coins < def.cost then
		return { success = false, message = "Not enough coins" }
	end

	-- Execute purchase via pure logic
	local shopState = {
		owned = profile.decorationsOwned or {},
		totalRating = profile.villageRating,
	}
	local result = DecorationShop.buy(defIndex, defs, shopState)

	if not result.success then
		return { success = false, message = result.message }
	end

	-- Apply purchase
	profile.coins = profile.coins - def.cost
	profile.villageRating = result.newState.totalRating
	table.insert(profile.decorationsOwned, defIndex)
	dataStoreManager:markDirty(player)

	-- Replicate update
	NetworkFolder.DataUpdate:FireClient(player, {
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

function GameServer:handlePaybackVisit(player: Player, rivalId: string)
	if type(rivalId) ~= "string" then
		return { success = false, message = "Invalid rival id" }
	end

	local thiefId = tostring(player.UserId)
	local profile = dataStoreManager:getProfile(thiefId)
	if not profile then
		return { success = false, message = "Profile not loaded" }
	end

	-- Rival data from EconomyConfig
	local EconomyConfig = require(
		ReplicatedStorage:WaitForChild("Payback"):WaitForChild("Config"):WaitForChild("EconomyConfig")
	)
	local rivals = EconomyConfig.rivals

	local rival = Rivals.getRivalById(rivals :: any, rivalId)
	if not rival then
		return { success = false, message = "Rival not found" }
	end

	-- Steal: server-computed, clamped 1-20 (pet bonus from squirrel = +1)
	local petBonus = 0
	-- TODO: check active pet for payback_bonus
	local stolen = Rivals.computeSteal(rival.rating, profile.rivalRating or 0, petBonus)
	profile.coins += stolen
	dataStoreManager:markDirty(player)

	-- Create idempotent payback action for the rival's inbox (async, applied when rival joins/saves)
	local actionId = "payback_"
		.. thiefId
		.. "_"
		.. tostring(os.time())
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
		ts = os.time(),
	}

	-- Append to rival's inbox via UpdateAsync (works even if rival is offline)
	local inboxOk = dataStoreManager:addInboxAction(rival.id, paybackAction)

	-- Replicate update to thief
	NetworkFolder.DataUpdate:FireClient(player, {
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
function GameServer:handleCollect(player: Player, cellIndex: number)
	if type(cellIndex) ~= "number" or cellIndex < 1 or cellIndex > 20 then
		return { success = false, message = "Invalid cell index" }
	end

	local profile = dataStoreManager:getProfile(tostring(player.UserId))
	if not profile then
		return { success = false, message = "Profile not loaded" }
	end

	local result = Harvest.collectCell(profile :: any, cellIndex, SellValue.value)
	if not result.harvested then
		return { success = false, message = "Nothing to harvest here" }
	end

	dataStoreManager:markDirty(player)

	NetworkFolder.DataUpdate:FireClient(player, {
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
function GameServer:handleWelcomeGift(player: Player)
	local profile = dataStoreManager:getProfile(tostring(player.UserId))
	if not profile then
		return { success = false, message = "Profile not loaded" }
	end

	local result = WelcomeGift.grant(profile :: any)
	if result.coinsGranted == 0 then
		return { success = false, message = "Welcome gift already claimed" }
	end

	dataStoreManager:markDirty(player)

	NetworkFolder.DataUpdate:FireClient(player, {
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

return GameServer
