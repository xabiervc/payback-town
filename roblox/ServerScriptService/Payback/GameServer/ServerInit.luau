--!strict
-- Payback Town Server Init
-- Entry point: creates remotes, instantiates GameServer, starts the server.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PaybackFolder = ReplicatedStorage:WaitForChild("Payback")
local NetworkFolder = PaybackFolder:WaitForChild("Network")

-- Require Remotes module to create all RemoteEvent/RemoteFunction instances
local Remotes = require(PaybackFolder:WaitForChild("Network"):WaitForChild("Remotes"))

-- Instantiate and start GameServer
local GameServer = require(script.Parent.GameServer)
local server = GameServer.new()
server:start()

print("Payback Town server started")
