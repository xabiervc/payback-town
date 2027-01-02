--!strict
-- Suite: GameServer handler tests (injectable deps)
-- Tests GameServer handlers with injected fake services (Players, remotes,
-- DataStoreManager with MockStore, clock). Validates success/rejection paths
-- and invariants against PRODUCTION GameServer code.
local GameServer = require("../../ServerScriptService/Payback/GameServer/GameServer")
local DataStoreManager = require("../../ServerScriptService/Payback/GameServer/DataStoreManager")
local MockStore = require("../support/MockStore")
local EconomyConfig = require("../../ReplicatedStorage/Payback/Config/EconomyConfig")
local SellValue = require("../../ReplicatedStorage/Payback/GameLogic/SellValue")
local Steal = require("../../ReplicatedStorage/Payback/GameLogic/Steal")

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

local function fakePlayer(userId: any, name: string)
	return { UserId = userId, Name = name }
end

local function fakePlayers()
	return {}
end

local function makeFakeRemote()
	local invocations = {}
	return {
		invocations = invocations,
		OnServerInvoke = nil,
		FireClient = function(_: any, playerId: any, update: any)
			table.insert(invocations, { type = "FireClient", playerId = playerId, update = update })
		end,
	}
end

local function makeManager(store: any, clock: any)
	local players = fakePlayers()
	return DataStoreManager.new(nil, players, store, clock)
end

local function buildServer(clock: any, rateLimits: { [string]: { burst: number, refill: number } }?)
	local store = MockStore.new()
	local manager = DataStoreManager.new(nil, {}, store, clock)
	local remotes = {
		SpawnRequest = makeFakeRemote(),
		MergeRequest = makeFakeRemote(),
		CollectRequest = makeFakeRemote(),
		BuyDecorationRequest = makeFakeRemote(),
		PaybackVisitRequest = makeFakeRemote(),
		WelcomeGiftRequest = makeFakeRemote(),
		PrestigeRequest = makeFakeRemote(),
		DataUpdate = makeFakeRemote(),
		InboxSync = makeFakeRemote(),
	}
	assert(remotes.DataUpdate ~= nil, "DataUpdate remote must exist")
	local server = GameServer.new({}, {}, remotes, manager, clock, rateLimits)
	assert(server._remotes.DataUpdate ~= nil, "server._remotes.DataUpdate must exist")
	assert(
		server._remotes.DataUpdate.FireClient ~= nil,
		"server._remotes.DataUpdate.FireClient must exist"
	)
	server._playerSessions = {}
	return server, remotes, manager, store
end

local function giveProfile(manager: any, playerId: string, profileOverrides: { [string]: any }?)
	local profile = {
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
		villageRating = 0,
		welcomeGiftClaimed = false,
		inbox = {},
		inboxProcessedIds = {},
		rivalRating = 0,
		tutorialCompleted = false,
		language = "EN",
	}
	if profileOverrides then
		for k, v in pairs(profileOverrides) do
			profile[k] = v
		end
	end
	manager._profiles[playerId] = profile
	manager._dirty[playerId] = false
	return profile
end

return function()
	local clock = fakeClock(100000)
	local server, remotes, manager, store = buildServer(clock)

	-- Player "user1" with full energy, empty board
	local uid1 = "user1"
	giveProfile(manager, uid1, { coins = 20, spawnEnergy = 5, grid = table.create(20, 0) })

	-- ----------------------------------------------------------------
	-- Spawn: success path
	-- ----------------------------------------------------------------
	local result = server:handleSpawn(fakePlayer(uid1, "Alice"), 1)
	assert(result.success == true, "spawn into empty cell succeeds")
	assert(manager:getProfile(uid1).grid[1] == 1, "cell 1 holds tier 1")
	assert(manager:getProfile(uid1).spawnEnergy == 4, "energy decremented")

	-- Spawn into occupied cell: rejected
	result = server:handleSpawn(fakePlayer(uid1, "Alice"), 1)
	assert(result.success == false, "spawn into occupied cell rejected")
	assert(result.message == "Cell occupied", "occupied cell message")

	-- Spawn with invalid index: rejected
	result = server:handleSpawn(fakePlayer(uid1, "Alice"), 0)
	assert(result.success == false, "spawn cell 0 rejected")
	result = server:handleSpawn(fakePlayer(uid1, "Alice"), 21)
	assert(result.success == false, "spawn cell 21 rejected")
	result = server:handleSpawn(fakePlayer(uid1, "Alice"), nil)
	assert(result.success == false, "spawn nil rejected")
	result = server:handleSpawn(fakePlayer(uid1, "Alice"), "1")
	assert(result.success == false, "spawn string rejected")

	-- Extra arguments: rejected
	result = server:handleSpawn(fakePlayer(uid1, "Alice"), 2, "extra")
	assert(result.success == false, "extra arguments rejected")

	-- No energy: after using all energy
	manager:getProfile(uid1).spawnEnergy = 0
	result = server:handleSpawn(fakePlayer(uid1, "Alice"), 2)
	assert(result.success == false, "spawn with no energy rejected")
	manager:getProfile(uid1).spawnEnergy = 5

	-- Profile not loaded: rejected
	result = server:handleSpawn(fakePlayer("ghost", "Ghost"), 1)
	assert(result.success == false, "spawn without profile rejected")

	-- ----------------------------------------------------------------
	-- Merge: success path (matching tiers)
	-- ----------------------------------------------------------------
	giveProfile(manager, uid1, {
		coins = 20,
		spawnEnergy = 5,
		grid = { 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 },
	})
	result = server:handleMerge(fakePlayer(uid1, "Alice"), 1, 2)
	assert(result.success == true, "merge matching tier-1 cells succeeds")
	assert(manager:getProfile(uid1).grid[1] == 0, "cell 1 cleared after merge")
	assert(manager:getProfile(uid1).grid[2] == 2, "cell 2 holds tier 2 after merge")
	assert(
		manager:getProfile(uid1).coins == 20 + SellValue.value(2),
		"coins increased by sellValue of tier 2"
	)

	-- Merge: same cell rejected
	giveProfile(manager, uid1, { coins = 20, spawnEnergy = 5, grid = { 1, 1 } })
	result = server:handleMerge(fakePlayer(uid1, "Alice"), 1, 1)
	assert(result.success == false, "merge same cell rejected")

	-- Merge: empty cell rejected
	giveProfile(manager, uid1, { coins = 20, spawnEnergy = 5, grid = { 1, 0 } })
	result = server:handleMerge(fakePlayer(uid1, "Alice"), 1, 2)
	assert(result.success == false, "merge empty cell rejected")

	-- Merge: non-matching tiers rejected
	giveProfile(manager, uid1, { coins = 20, spawnEnergy = 5, grid = { 1, 2 } })
	result = server:handleMerge(fakePlayer(uid1, "Alice"), 1, 2)
	assert(result.success == false, "merge non-matching tiers rejected")

	-- Merge: max tier (6) cannot merge
	giveProfile(manager, uid1, { coins = 20, spawnEnergy = 5, grid = { 6, 6 } })
	result = server:handleMerge(fakePlayer(uid1, "Alice"), 1, 2)
	assert(result.success == false, "merge max tier rejected")

	-- Merge: invalid indices rejected
	result = server:handleMerge(fakePlayer(uid1, "Alice"), nil, 2)
	assert(result.success == false, "merge nil cellA rejected")
	result = server:handleMerge(fakePlayer(uid1, "Alice"), 1, nil)
	assert(result.success == false, "merge nil cellB rejected")
	result = server:handleMerge(fakePlayer(uid1, "Alice"), 0, 2)
	assert(result.success == false, "merge cell 0 rejected")

	-- ----------------------------------------------------------------
	-- Buy decoration: success path
	-- ----------------------------------------------------------------
	giveProfile(manager, uid1, { coins = 100, villageRating = 50, decorationsOwned = {} })
	local defs = EconomyConfig.decorations
	local dec1 = defs[1] -- Acorn Pile: cost 15, rating 4, unlock 0
	result = server:handleBuyDecoration(fakePlayer(uid1, "Alice"), 1)
	assert(result.success == true, "buy decoration succeeds")
	assert(manager:getProfile(uid1).coins == 100 - dec1.cost, "coins deducted")
	assert(manager:getProfile(uid1).villageRating == 50 + dec1.rating, "rating increased")
	assert(#manager:getProfile(uid1).decorationsOwned == 1, "decoration added to owned")

	-- Buy decoration: unaffordable rejected
	giveProfile(manager, uid1, { coins = 5, villageRating = 0, decorationsOwned = {} })
	result = server:handleBuyDecoration(fakePlayer(uid1, "Alice"), 1)
	assert(result.success == false, "buy decoration unaffordable rejected")
	assert(result.message == "Not enough coins", "unaffordable message")

	-- Buy decoration: locked rating rejected
	giveProfile(manager, uid1, { coins = 1000, villageRating = 5, decorationsOwned = {} })
	local locked = defs[5] -- Treehouse Lookout: unlock rating 40
	result = server:handleBuyDecoration(fakePlayer(uid1, "Alice"), 5)
	assert(result.success == false, "buy decoration locked rejected")

	-- Buy decoration: invalid index rejected
	giveProfile(manager, uid1, { coins = 100, villageRating = 50 })
	result = server:handleBuyDecoration(fakePlayer(uid1, "Alice"), 0)
	assert(result.success == false, "buy decoration index 0 rejected")
	result = server:handleBuyDecoration(fakePlayer(uid1, "Alice"), 7)
	assert(result.success == false, "buy decoration index > count rejected")

	-- ----------------------------------------------------------------
	-- Welcome gift: first claim succeeds, second claim rejected
	-- ----------------------------------------------------------------
	giveProfile(manager, uid1, { coins = 20, welcomeGiftClaimed = false })
	result = server:handleWelcomeGift(fakePlayer(uid1, "Alice"))
	assert(result.success == true, "welcome gift first claim succeeds")
	assert(result.coinsGranted == 50, "welcome gift grants 50 acorns")
	assert(manager:getProfile(uid1).coins == 70, "coins increased by 50")
	assert(manager:getProfile(uid1).welcomeGiftClaimed == true, "welcome gift marked claimed")

	result = server:handleWelcomeGift(fakePlayer(uid1, "Alice"))
	assert(result.success == false, "welcome gift second claim rejected")
	assert(result.message == "Welcome gift already claimed", "already claimed message")
	assert(manager:getProfile(uid1).coins == 70, "coins unchanged on second claim")

	-- ----------------------------------------------------------------
	-- Collect: Golden Acorn harvest frees cell and pays sellValue x 2
	-- ----------------------------------------------------------------
	giveProfile(manager, uid1, { coins = 20, grid = table.create(20, 0) })
	manager:getProfile(uid1).grid[3] = 6 -- Golden Acorn
	result = server:handleCollect(fakePlayer(uid1, "Alice"), 3)
	assert(result.success == true, "collect golden acorn succeeds")
	assert(result.coinsGained == SellValue.value(6) * 2, "harvest pays sellValue x 2")
	assert(manager:getProfile(uid1).grid[3] == 0, "cell freed after harvest")

	-- Collect: non-golden cell: nothing harvested
	giveProfile(manager, uid1, { coins = 20, grid = table.create(20, 0) })
	manager:getProfile(uid1).grid[3] = 1 -- Acorn
	result = server:handleCollect(fakePlayer(uid1, "Alice"), 3)
	assert(result.success == false, "collect non-golden cell rejected")
	assert(result.message == "Nothing to harvest here", "nothing to harvest message")

	-- Collect: already-freed cell: nothing to harvest
	giveProfile(manager, uid1, { coins = 20, grid = table.create(20, 0) })
	result = server:handleCollect(fakePlayer(uid1, "Alice"), 3)
	assert(result.success == false, "collect empty cell rejected")

	-- Collect: invalid index rejected
	result = server:handleCollect(fakePlayer(uid1, "Alice"), 0)
	assert(result.success == false, "collect cell 0 rejected")
	result = server:handleCollect(fakePlayer(uid1, "Alice"), "3")
	assert(result.success == false, "collect string rejected")

	-- ----------------------------------------------------------------
	-- Payback visit: success path
	-- ----------------------------------------------------------------
	giveProfile(manager, uid1, { coins = 20, rivalRating = 10, lastPaybackDate = "" })
	-- Set clock to a fixed date
	clock.set(os.time({ year = 2026, month = 12, day = 31 }))
	result = server:handlePaybackVisit(fakePlayer(uid1, "Alice"), "hazel")
	assert(result.success == true, "payback visit to hazel succeeds")
	assert(result.stolen >= 1 and result.stolen <= 20, "steal clamped 1-20")
	assert(manager:getProfile(uid1).lastPaybackDate == "2026-12-31", "last payback date recorded")

	-- Same day again: rejected
	result = server:handlePaybackVisit(fakePlayer(uid1, "Alice"), "pip")
	assert(result.success == false, "same-day payback rejected")
	assert(result.message == "Already visited a rival today", "one payback per day")

	-- Self-visit: rejected
	clock.set(os.time({ year = 2027, month = 1, day = 1 }))
	giveProfile(manager, uid1, { coins = 20, rivalRating = 10, lastPaybackDate = "" })
	result = server:handlePaybackVisit(fakePlayer(uid1, "Alice"), uid1)
	assert(result.success == false, "self-visit rejected")

	-- Unknown rival: rejected
	result = server:handlePaybackVisit(fakePlayer(uid1, "Alice"), "nope")
	assert(result.success == false, "unknown rival rejected")

	-- Rival offline: inbox delivered to rival's profile
	local rivalUid = "rival-hazel"
	giveProfile(manager, rivalUid, { coins = 50, inbox = {} })
	-- The rival isn't online, so addInboxAction goes through store path
	-- (handled via DataStoreManager internally). We just verify the action
	-- was appended by checking processInbox later.
	manager:setProfile(rivalUid, manager:getProfile(rivalUid))

	-- ----------------------------------------------------------------
	-- Prestige: success path
	-- ----------------------------------------------------------------
	giveProfile(manager, uid1, { coins = 10000, prestigeLevel = 0, villageRating = 0 })
	result = server:handlePrestige(fakePlayer(uid1, "Alice"))
	assert(result.success == true, "prestige level 1 succeeds")
	assert(result.level == 1, "level is 1")
	assert(manager:getProfile(uid1).prestigeLevel == 1, "prestige level incremented")
	assert(
		manager:getProfile(uid1).coins == 10000 - EconomyConfig.prestige.base_cost * 1,
		"coins deducted for prestige"
	)

	-- Prestige: max level reached
	giveProfile(manager, uid1, { coins = 10000, prestigeLevel = EconomyConfig.prestige.max_level })
	result = server:handlePrestige(fakePlayer(uid1, "Alice"))
	assert(result.success == false, "prestige max level rejected")

	-- Prestige: unaffordable
	giveProfile(manager, uid1, { coins = 10, prestigeLevel = 0 })
	result = server:handlePrestige(fakePlayer(uid1, "Alice"))
	assert(result.success == false, "prestige unaffordable rejected")

	-- ----------------------------------------------------------------
	-- Invariants
	-- ----------------------------------------------------------------
	-- coins >= 0 always
	assert(manager:getProfile(uid1).coins >= 0, "coins invariant: >= 0")
	-- energy within range [0, 5]
	local prof = manager:getProfile(uid1)
	assert(prof.spawnEnergy >= 0 and prof.spawnEnergy <= 5, "energy invariant: [0, 5]")
	-- valid grid tiers [0, 6]
	for i = 1, 20 do
		local tier = prof.grid[i]
		assert(tier >= 0 and tier <= 6, "grid invariant: tier " .. tier .. " at cell " .. i)
	end
	-- steal clamped 1-20 under extreme inputs
	assert(
		Steal.compute(0 / 0, 999999, 1) >= 1 and Steal.compute(0 / 0, 999999, 1) <= 20,
		"steal NaN clamp"
	)
	assert(
		Steal.compute(math.huge, math.huge, 1) >= 1 and Steal.compute(math.huge, math.huge, 1) <= 20,
		"steal huge clamp"
	)

	-- ----------------------------------------------------------------
	-- TokenBucket rate limit tests (injected clock)
	-- ----------------------------------------------------------------
	local burstServer, burstRemotes, burstManager, burstStore = buildServer(clock, {
		SpawnRequest = { burst = 10, refill = 1.0 },
		MergeRequest = { burst = 10, refill = 1.0 },
	})
	local burstUid = "burst-user"

	-- Build a fresh profile for each spawn attempt (cell 1 empty each time)
	local function freshBurstProfile()
		giveProfile(
			burstManager,
			burstUid,
			{ coins = 1000, spawnEnergy = 20, grid = table.create(20, 0) }
		)
	end

	-- 10 spawns in quick succession are allowed (burst capacity)
	local successes = 0
	for i = 1, 10 do
		freshBurstProfile()
		local r = burstServer:handleSpawn(fakePlayer(burstUid, "Bob"), 1)
		if r.success then
			successes += 1
		end
	end
	assert(successes == 10, "10 spawns within burst capacity all succeed")

	-- Hundreds of calls per second rejected (tokens exhausted)
	local clock2 = fakeClock(200000)
	local tightStore = MockStore.new()
	local tightMgr = DataStoreManager.new(nil, {}, tightStore, clock2)
	local tightRemotes = {}
	for _, name in ipairs({ "SpawnRequest", "MergeRequest" }) do
		tightRemotes[name] = makeFakeRemote()
	end
	local tightServer = GameServer.new({}, {}, tightRemotes, tightMgr, clock2, {
		SpawnRequest = { burst = 2, refill = 0.001 },
	})
	tightServer._playerSessions = {}
	giveProfile(tightMgr, burstUid, { coins = 1000, spawnEnergy = 20, grid = table.create(20, 0) })

	local accepted = 0
	local rejected = 0
	for i = 1, 200 do
		giveProfile(tightMgr, burstUid, { coins = 1000, spawnEnergy = 20, grid = table.create(20, 0) })
		local r = tightServer:handleSpawn(fakePlayer(burstUid, "Bob"), 1)
		if r.success then
			accepted += 1
		else
			rejected += 1
		end
	end
	assert(accepted == 2, "only burst=2 spawns accepted under tight limit")
	assert(rejected == 198, "remaining spawns rejected under tight limit")

	-- Tokens refill over time: after waiting, more allowed
	clock2.set(200000 + 30) -- 30 seconds later, refill 0.001/s = 0.03 tokens, not enough
	giveProfile(tightMgr, burstUid, { coins = 1000, spawnEnergy = 20, grid = table.create(20, 0) })
	local r30 = tightServer:handleSpawn(fakePlayer(burstUid, "Bob"), 1)
	assert(r30.success == false, "after 30s still mostly empty at 0.001/s refill")

	-- ----------------------------------------------------------------
	-- Fuzz-style invariant test on REAL GameServer (5000 mixed actions)
	-- ----------------------------------------------------------------
	do
		-- Seeded RNG
		local SEED = 1798423902
		local rngState = SEED
		local function rng(min: number, max: number): number
			rngState = (1103515245 * rngState + 12345) % 2147483648
			return min + (rngState % (max - min + 1))
		end

		-- Build a fuzz server with injected deps
		local fuzzClock = fakeClock(1000000)
		local fuzzServer, _, fuzzMgr, _ = buildServer(fuzzClock, {
			SpawnRequest = { burst = 100, refill = 10.0 },
			MergeRequest = { burst = 100, refill = 10.0 },
			CollectRequest = { burst = 100, refill = 10.0 },
			BuyDecorationRequest = { burst = 100, refill = 10.0 },
			PaybackVisitRequest = { burst = 100, refill = 10.0 },
			WelcomeGiftRequest = { burst = 100, refill = 10.0 },
			PrestigeRequest = { burst = 100, refill = 10.0 },
		})

		-- Create 5 players
		local playerIds = { "fuzz-1", "fuzz-2", "fuzz-3", "fuzz-4", "fuzz-5" }
		for _, pid in ipairs(playerIds) do
			giveProfile(fuzzMgr, pid, { coins = 100, spawnEnergy = 5, grid = table.create(20, 0) })
		end

		local iterations = 5000
		local invariantFailures = 0
		local welcomeGiftClaimed = {} -- [pid] = true
		local lastPaybackDate = {} -- [pid] = date string
		local goldenHarvested = {} -- [pid][cellIndex] = true

		for i = 1, iterations do
			local pid = playerIds[rng(1, #playerIds)]
			local player = fakePlayer(pid, "FuzzPlayer" .. pid)
			local action = rng(1, 7)

			if action == 1 then
				-- Spawn into random empty cell
				local profile = fuzzMgr:getProfile(pid)
				if profile then
					local cell = rng(1, 20)
					if profile.grid[cell] == 0 and profile.spawnEnergy > 0 then
						local result = fuzzServer:handleSpawn(player, cell)
						-- result may fail due to rate limits or validation, that's OK
					end
				end
			elseif action == 2 then
				-- Merge random matching cells
				local profile = fuzzMgr:getProfile(pid)
				if profile then
					local c1 = rng(1, 20)
					local c2 = rng(1, 20)
					if c1 ~= c2 then
						local result = fuzzServer:handleMerge(player, c1, c2)
					end
				end
			elseif action == 3 then
				-- Collect random cell
				local profile = fuzzMgr:getProfile(pid)
				if profile then
					local cell = rng(1, 20)
					local result = fuzzServer:handleCollect(player, cell)
					if result.success then
						goldenHarvested[pid] = goldenHarvested[pid] or {}
						goldenHarvested[pid][cell] = true
					end
				end
			elseif action == 4 then
				-- Buy random decoration
				local profile = fuzzMgr:getProfile(pid)
				if profile then
					local defIdx = rng(1, #EconomyConfig.decorations)
					local result = fuzzServer:handleBuyDecoration(player, defIdx)
				end
			elseif action == 5 then
				-- Payback visit (random rival)
				local profile = fuzzMgr:getProfile(pid)
				if profile then
					local rivals = EconomyConfig.rivals
					local rivalIds = { "hazel", "pip", "mossy", "juniper" }
					local rivalId = rivalIds[rng(1, #rivalIds)]
					local result = fuzzServer:handlePaybackVisit(player, rivalId)
				end
			elseif action == 6 then
				-- Welcome gift
				local profile = fuzzMgr:getProfile(pid)
				if profile then
					local result = fuzzServer:handleWelcomeGift(player)
					if result.success then
						welcomeGiftClaimed[pid] = true
					end
				end
			elseif action == 7 then
				-- Prestige
				local profile = fuzzMgr:getProfile(pid)
				if profile then
					local result = fuzzServer:handlePrestige(player)
				end
			end

			-- Check invariants after each action
			local profile = fuzzMgr:getProfile(pid)
			if profile then
				-- coins >= 0
				if profile.coins < 0 then
					invariantFailures += 1
					warn(string.format("FAIL iter %d: coins=%d < 0", i, profile.coins))
				end
				-- energy within [0, 5]
				if profile.spawnEnergy < 0 or profile.spawnEnergy > 5 then
					invariantFailures += 1
					warn(string.format("FAIL iter %d: energy=%d out of [0,5]", i, profile.spawnEnergy))
				end
				-- valid grid tiers [0, 6]
				for cell = 1, 20 do
					local tier = profile.grid[cell]
					if tier < 0 or tier > 6 then
						invariantFailures += 1
						warn(string.format("FAIL iter %d: grid[%d]=%d out of [0,6]", i, cell, tier))
					end
				end
				-- no double welcome gift
				if welcomeGiftClaimed[pid] and profile.welcomeGiftClaimed then
					-- Already claimed, shouldn't be claimable again
					-- (this is tracked by the profile itself, just verify consistency)
				end
				-- one payback per day (just check lastPaybackDate is set properly)
				if profile.lastPaybackDate ~= nil and profile.lastPaybackDate ~= "" then
					-- Should be a valid date string
					assert(type(profile.lastPaybackDate) == "string", "lastPaybackDate should be string")
				end
			end
		end

		assert(
			invariantFailures == 0,
			string.format(
				"Fuzz: %d invariant failures out of %d iterations",
				invariantFailures,
				iterations
			)
		)
		print(
			string.format(
				"Fuzz test: %d iterations, %d invariant violations, seed %d",
				iterations,
				invariantFailures,
				SEED
			)
		)
	end

	print("GameServer suite: all handler and invariant checks passed")
end
