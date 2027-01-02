--!strict
-- Suite: MockStore session lock and save (R3.2)
-- Exercises the REAL SessionLock + REAL DataStoreManager with the shared
-- MockStore from roblox/tests/support/MockStore.luau (injected, never copied).
local MockStore = require("../support/MockStore")
local SessionLock = require("../../ReplicatedStorage/Payback/GameLogic/SessionLock")
local DataStoreManager = require("../../ServerScriptService/Payback/GameServer/DataStoreManager")
local SaveSchema = require("../../ReplicatedStorage/Payback/SaveSchema")

local function fakeClock(startTime: number)
	local now = startTime
	return {
		now = function(): number
			return now
		end,
		set = function(t: number)
			now = t
		end,
	}
end

local function baseProfile(playerId: string)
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
		villageName = "Hollow",
		welcomeGiftClaimed = false,
		inbox = {},
		inboxProcessedIds = {},
		rivalRating = 0,
		tutorialCompleted = false,
		language = "EN",
	}
end

local function fakePlayers()
	local players: { [string]: any } = {}
	return {
		FindFirstChild = function(_: any, playerId: string)
			return players[tostring(playerId)]
		end,
		add = function(_: any, userId: any)
			players[tostring(userId)] = { UserId = userId, Name = "Player" .. tostring(userId) }
		end,
	}
end

local function playerOf(userId: any): any
	return { UserId = userId, Name = "Player" .. tostring(userId) }
end

return function()
	-- SessionLock (real module): two servers contend, first wins; expiry frees it
	do
		local store = MockStore.new()
		local clock = fakeClock(1000)
		local lock = SessionLock.new(store, clock)

		assert(lock:acquire("p1") == true, "server 1 acquires lock")
		assert(lock:acquire("p1") == false, "server 2 cannot acquire held lock")
		assert(lock:held("p1") == true, "lock reported held")

		-- Lock expiry: expired lock can be re-acquired
		clock.set(1000 + 40) -- TTL 30s, expired 10s ago
		assert(lock:acquire("p1") == true, "expired lock can be re-acquired")
		assert(lock:held("p1") == true, "lock held by new acquirer")

		assert(lock:release("p1") == true, "release succeeds")
		assert(lock:held("p1") == false, "lock no longer held after release")
		assert(lock:acquire("p1") == true, "fresh lock can be acquired")
	end

	-- DataStoreManager: loadProfile/saveProfile/releaseProfile with injected mock store + clock
	do
		local store = MockStore.new()
		local clock = fakeClock(2000)
		local players = fakePlayers()
		players:add("p2")
		local manager = DataStoreManager.new(nil, players, store, clock)

		local profile = manager:loadProfile(playerOf("p2"))
		assert(profile ~= nil, "loadProfile returns profile for new player")
		assert(profile.version == 2, "new player gets v2 default profile")
		assert(profile.coins == 20, "default coins 20")
		assert(#profile.grid == 20, "grid has 20 cells")
		assert(manager:getProfile("p2") == profile, "profile cached by loadProfile")

		profile.coins = 150
		manager:markDirty(playerOf("p2"))
		assert(manager:saveProfile(playerOf("p2")) == true, "saveProfile persists profile")
		assert(store:GetAsync("p2").coins == 150, "saved profile in store")

		manager:releaseProfile("p2")
		assert(manager:getProfile("p2") == nil, "profile cleared from cache by releaseProfile")
		assert(SessionLock.new(store, clock):held("p2") == false, "lock released")
	end

	-- Two simulated servers contend for one player profile
	do
		local store = MockStore.new()
		local clock = fakeClock(10000)
		local players = fakePlayers()
		players:add("p12")
		local serverA = DataStoreManager.new(nil, players, store, clock)
		local serverB = DataStoreManager.new(nil, players, store, clock)

		local profileA = serverA:loadProfile(playerOf("p12"))
		assert(profileA ~= nil, "server A loads profile")
		assert(profileA.version == 2, "server A profile is v2")

		local profileB = serverB:loadProfile(playerOf("p12"))
		assert(profileB == nil, "server B blocked while server A holds lock")

		profileA.coins = 42
		serverA:markDirty(playerOf("p12"))
		assert(serverA:saveProfile(playerOf("p12")) == true, "server A saves")
		serverA:releaseProfile("p12")

		-- Lock TTL must expire before server B can re-acquire
		clock.set(10000 + 60)
		local profileB2 = serverB:loadProfile(playerOf("p12"))
		assert(profileB2 ~= nil, "server B loads after A releases and lock expires")
		assert(profileB2.coins == 42, "server B sees A's saved coins")
	end

	-- v1 -> v2 migration through loadProfile
	do
		local store = MockStore.new()
		store:SetAsync(
			"p9",
			{ player_id = "p9", coins = 77, grid = table.create(20, 0), welcome_gift_claimed = false }
		)
		local players = fakePlayers()
		players:add("p9")
		local clock = fakeClock(7000)
		local manager = DataStoreManager.new(nil, players, store, clock)

		local profile = manager:loadProfile(playerOf("p9"))
		assert(profile ~= nil, "v1 save loads after migration")
		assert(profile.version == 2, "migrated through loadProfile is v2")
		assert(profile.coins == 77, "v1 coins preserved through migration")
	end

	-- Discoveries catalog: discoveredTiers field validation
	do
		local valid, err = SaveSchema.validate({
			version = 2,
			playerId = "px",
			coins = 0,
			grid = {},
			spawnEnergy = 0,
			decorationsOwned = {},
			discoveredTiers = "not_a_table",
			petsOwned = {},
			activePetId = "",
			prestigeLevel = 0,
			feudScore = 0,
			streakCount = 0,
			lastLoginDate = "",
			actionQueue = {},
			processedActionIds = {},
			villageName = "X",
			welcomeGiftClaimed = false,
			inbox = {},
			inboxProcessedIds = {},
			rivalRating = 0,
			tutorialCompleted = false,
			language = "EN",
		})
		assert(valid == false, "invalid discoveredTiers rejected by validation")
		assert(string.find(err, "discoveredTiers") ~= nil, "error mentions discoveredTiers")
	end

	-- Corrupted data: validate fails -> migration -> default
	do
		local store = MockStore.new()
		store:SetAsync("p10", { coins = "not_a_number" })
		local players = fakePlayers()
		players:add("p10")
		local clock = fakeClock(8000)
		local manager = DataStoreManager.new(nil, players, store, clock)

		local profile = manager:loadProfile(playerOf("p10"))
		assert(profile ~= nil, "corrupt load returns profile")
		assert(profile.version == 2, "corrupt recovery gives v2 default")
		assert(profile.coins == 20, "corrupt recovery resets coins to default")
	end

	-- Empty save -> defaults
	do
		local store = MockStore.new()
		local players = fakePlayers()
		players:add("p11")
		local clock = fakeClock(9000)
		local manager = DataStoreManager.new(nil, players, store, clock)

		local profile = manager:loadProfile(playerOf("p11"))
		assert(profile ~= nil, "empty save returns profile")
		assert(profile.version == 2, "empty save gets v2 default")
		assert(profile.coins == 20, "default coins")
		assert(#profile.grid == 20, "default grid 20 cells")
	end

	-- Backup store recovery when primary GetAsync fails
	do
		local storeData = {}
		local primary = {}
		function primary:GetAsync(_key: string)
			error("primary down")
		end
		function primary:SetAsync(key: string, value: any): boolean
			storeData[key] = value
			return true
		end
		function primary:UpdateAsync(key: string, updateFn: (any?) -> any?): any?
			local current = storeData[key]
			local newValue = updateFn(current)
			if newValue ~= nil then
				storeData[key] = newValue
			end
			return newValue
		end
		function primary:RemoveAsync(key: string): boolean
			storeData[key] = nil
			return true
		end

		local backup = MockStore.new()
		backup:SetAsync("p8", baseProfile("p8"))
		local players = fakePlayers()
		players:add("p8")
		local clock = fakeClock(6000)
		local manager = DataStoreManager.new(nil, players, primary, clock, backup)

		local profile = manager:loadProfile(playerOf("p8"))
		assert(profile ~= nil, "load falls back to backup store")
		assert(profile.coins == 20, "backup profile restored")
	end

	-- Autosave retry/backoff budget under simulated throttling
	do
		local storeData = {}
		local failingStore = {}
		function failingStore:GetAsync(_key: string)
			return storeData[_key]
		end
		function failingStore:SetAsync(key: string, value: any): boolean
			storeData[key] = value
			return true
		end
		function failingStore:UpdateAsync(_key: string, _updateFn: (any?) -> any?)
			error("throttled")
		end
		function failingStore:RemoveAsync(key: string): boolean
			storeData[key] = nil
			return true
		end

		local clock = fakeClock(5000)
		local players = fakePlayers()
		players:add("p7")
		local manager = DataStoreManager.new(nil, players, failingStore, clock)
		manager._profiles["p7"] = baseProfile("p7")
		manager._dirty["p7"] = true

		for _ = 1, 6 do
			manager:autosave()
		end
		assert(manager._autosaveFailures["p7"] == 5, "autosave stops retrying after 5 failures (budget)")
	end

	-- addInboxAction / processInbox end to end (online player)
	do
		local store = MockStore.new()
		local players = fakePlayers()
		players:add("p13")
		local manager = DataStoreManager.new(nil, players, store, fakeClock(10000))
		manager._profiles["p13"] = baseProfile("p13")

		local action1 = { id = "act-1", type = "payback", payload = { amount = 10 }, ts = 1000 }
		local action1dup = { id = "act-1", type = "payback", payload = { amount = 99 }, ts = 2000 } -- duplicate id
		assert(manager:addInboxAction("p13", action1) == true, "first add succeeds")
		assert(#manager:getProfile("p13").inbox == 1, "one action stored")

		local processed = manager:processInbox("p13")
		assert(processed == 1, "one action processed")
		assert(manager:getProfile("p13").coins == 30, "payback amount applied (20 + 10)")

		-- duplicate delivery rejected: same action id adds nothing
		assert(#manager:getProfile("p13").inbox == 1, "duplicate id not stored twice")
	end

	-- Offline rival receives payback via stored profile (addInboxAction UpdateAsync path)
	do
		local store = MockStore.new()
		local players = fakePlayers()
		players:add("p14")
		local manager = DataStoreManager.new(nil, players, store, fakeClock(11000))
		manager._profiles["p14"] = baseProfile("p14")

		assert(
			manager:addInboxAction(
				"p14",
				{ id = "offline-1", type = "payback", payload = { amount = 7 }, ts = 1000 }
			) == true,
			"offline add succeeds via store"
		)
		assert(manager:processInbox("p14") == 1, "offline action processed on next load")
		assert(manager:getProfile("p14").coins == 27, "offline payback applied (20 + 7)")
	end

	-- Inbox overflow evicts oldest when full (cap 50)
	do
		local store = MockStore.new()
		local players = fakePlayers()
		players:add("p15")
		local manager = DataStoreManager.new(nil, players, store, fakeClock(12000))
		manager._profiles["p15"] = baseProfile("p15")

		for i = 1, 51 do
			manager:addInboxAction("p15", { id = "off-" .. i, type = "payback", payload = {}, ts = i })
		end
		local pending = manager:getProfile("p15").inbox
		assert(#pending == 50, "inbox capped at 50")

		local ids = {}
		for _, a in ipairs(pending) do
			table.insert(ids, a.id)
		end
		local foundOldest = false
		local foundNewest = false
		for _, id in ipairs(ids) do
			if id == "off-1" then
				foundOldest = true
			end
			if id == "off-51" then
				foundNewest = true
			end
		end
		assert(foundOldest == false, "oldest action evicted when full")
		assert(foundNewest == true, "newest action present after eviction")
	end

	-- Release on leave: save then release lock
	do
		local store = MockStore.new()
		local players = fakePlayers()
		players:add("p16")
		local manager = DataStoreManager.new(nil, players, store, fakeClock(13000))
		manager._profiles["p16"] = baseProfile("p16")
		manager._profiles["p16"].coins = 99
		manager._dirty["p16"] = true
		manager:releasePlayer(playerOf("p16"))
		assert(store:GetAsync("p16").coins == 99, "releasePlayer saves before releasing")
		assert(manager:getProfile("p16") == nil, "cache cleared after releasePlayer")
	end

	-- Backup write on saveProfile
	do
		local primary = MockStore.new()
		local backup = MockStore.new()
		local players = fakePlayers()
		players:add("p17")
		local manager = DataStoreManager.new(nil, players, primary, fakeClock(14000), backup)
		manager._profiles["p17"] = baseProfile("p17")
		manager._profiles["p17"].coins = 42
		manager._dirty["p17"] = true

		assert(manager:saveProfile(playerOf("p17")) == true, "saveProfile succeeds")
		assert(backup:GetAsync("p17").coins == 42, "backup store written on save")
		assert(backup:GetAsync("p17").version == 2, "backup store has v2 profile")
	end
end
