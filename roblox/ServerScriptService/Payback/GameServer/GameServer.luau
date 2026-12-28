--!strict
-- Payback Town Game Server - main entry point
-- Server-authoritative: all game logic runs on server, client only sends requests.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DataStoreManager = require(script.Parent.DataStoreManager)

local GameServer = {}
GameServer.__index = GameServer

local dataStoreManager: DataStoreManager.DataStoreManager = DataStoreManager.new()

function GameServer.new(): GameServer
	local self = setmetatable({}, GameServer)
	self._playerSessions = {}
	return self
end

function GameServer:start()
	-- Connect player join/leave events
	Players.PlayerAdded:Connect(function(player)
		self:onPlayerAdded(player)
	end)

	Players.PlayerRemoving:Connect(function(player)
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

	-- Replicate initial state to client via DataUpdate remote
	local remotes = ReplicatedStorage:WaitForChild("Payback"):WaitForChild("Network")
	remotes.DataUpdate:FireClient(player, {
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
	local remotes = ReplicatedStorage:WaitForChild("Payback"):WaitForChild("Network")
	remotes.DataUpdate:FireClient(player, {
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

	-- Execute merge
	local newTier = tierA + 1
	profile.grid[cellB] = newTier
	profile.grid[cellA] = 0

	-- Calculate reward
	local reward = newTier * newTier * 4 -- tier² × 4
	profile.coins += reward

	dataStoreManager:markDirty(player)

	local remotes = ReplicatedStorage:WaitForChild("Payback"):WaitForChild("Network")
	remotes.DataUpdate:FireClient(player, {
		type = "merge",
		cellA = cellA,
		cellB = cellB,
		newTier = newTier,
		reward = reward,
		profile = profile,
	})

	return { success = true, message = string.format("Merged to tier %d, +%d coins", newTier, reward) }
end

return GameServer