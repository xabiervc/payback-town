--!strict
-- RemoteEvent and RemoteFunction definitions for server-client communication
-- All remotes are created once at server startup and validated on every call.
-- No client-trusted values; all inputs validated server-side.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Payback = ReplicatedStorage:WaitForChild("Payback")
local Network = Payback:WaitForChild("Network")

local Remotes = {}

-- Create RemoteFunctions (client→server requests with response)
Remotes.SpawnRequest = Instance.new("RemoteFunction")
Remotes.SpawnRequest.Name = "SpawnRequest"
Remotes.SpawnRequest.Parent = Network

Remotes.MergeRequest = Instance.new("RemoteFunction")
Remotes.MergeRequest.Name = "MergeRequest"
Remotes.MergeRequest.Parent = Network

Remotes.CollectRequest = Instance.new("RemoteFunction")
Remotes.CollectRequest.Name = "CollectRequest"
Remotes.CollectRequest.Parent = Network

Remotes.BuyDecorationRequest = Instance.new("RemoteFunction")
Remotes.BuyDecorationRequest.Name = "BuyDecorationRequest"
Remotes.BuyDecorationRequest.Parent = Network

Remotes.PrestigeRequest = Instance.new("RemoteFunction")
Remotes.PrestigeRequest.Name = "PrestigeRequest"
Remotes.PrestigeRequest.Parent = Network

Remotes.PaybackVisitRequest = Instance.new("RemoteFunction")
Remotes.PaybackVisitRequest.Name = "PaybackVisitRequest"
Remotes.PaybackVisitRequest.Parent = Network

Remotes.WelcomeGiftRequest = Instance.new("RemoteFunction")
Remotes.WelcomeGiftRequest.Name = "WelcomeGiftRequest"
Remotes.WelcomeGiftRequest.Parent = Network

-- Create RemoteEvents (server→client notifications)
Remotes.DataUpdate = Instance.new("RemoteEvent")
Remotes.DataUpdate.Name = "DataUpdate"
Remotes.DataUpdate.Parent = Network

Remotes.InboxSync = Instance.new("RemoteEvent")
Remotes.InboxSync.Name = "InboxSync"
Remotes.InboxSync.Parent = Network

return Remotes
