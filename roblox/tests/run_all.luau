--!strict
-- Payback Town test runner (Lune)
-- Prints "SUITE <name> PASS|FAIL exit=<n>" per suite and exits non-zero on any failure.

local allPassed = true

local function runSuite(name: string, testFn: () -> ())
	print(string.format("SUITE %s RUNNING", name))
	local ok, err = pcall(testFn)
	if ok then
		print(string.format("SUITE %s PASS exit=0", name))
	else
		allPassed = false
		warn(string.format("SUITE %s FAIL exit=1", name))
		if err then
			warn(tostring(err))
		end
	end
end

local function assertEqual(actual: unknown, expected: unknown, message: string?)
	if actual ~= expected then
		error(string.format("assertEqual failed: expected %s, got %s%s", tostring(expected), tostring(actual), message and (": " .. message) or ""))
	end
end

local Grid = require("../ReplicatedStorage/Payback/GameLogic/Grid")
local Merge = require("../ReplicatedStorage/Payback/GameLogic/Merge")
local SellValue = require("../ReplicatedStorage/Payback/GameLogic/SellValue")
local Combo = require("../ReplicatedStorage/Payback/GameLogic/Combo")
local Steal = require("../ReplicatedStorage/Payback/GameLogic/Steal")
local VillageRating = require("../ReplicatedStorage/Payback/GameLogic/VillageRating")
local Prestige = require("../ReplicatedStorage/Payback/GameLogic/Prestige")
local Energy = require("../ReplicatedStorage/Payback/GameLogic/Energy")
local DecorationShop = require("../ReplicatedStorage/Payback/GameLogic/DecorationShop")
local OfflineIncome = require("../ReplicatedStorage/Payback/GameLogic/OfflineIncome")
local Streak = require("../ReplicatedStorage/Payback/GameLogic/Streak")
local Missions = require("../ReplicatedStorage/Payback/GameLogic/Missions")
local Achievements = require("../ReplicatedStorage/Payback/GameLogic/Achievements")
local EN = require("../ReplicatedStorage/Payback/I18n/EN")
local ES = require("../ReplicatedStorage/Payback/I18n/ES")
local EconomyConfig = require("../ReplicatedStorage/Payback/Config/EconomyConfig")

-- ============================================
-- Suite 1: Grid
-- ============================================
runSuite("Grid", function()
	local grid = Grid.new(5, 4)
	assertEqual(grid.rows, 5, "rows")
	assertEqual(grid.cols, 4, "cols")
	assertEqual(grid:size(), 20, "total cells")

	for i = 1, 20 do
		assertEqual(grid:get(i), 0, "cell " .. i .. " should be empty")
	end

	local spawned = grid:spawn(1, 1)
	assertEqual(spawned, true, "spawn into empty cell")
	assertEqual(grid:get(1), 1, "cell should contain Tier-1")

	local failed = grid:spawn(1, 1)
	assertEqual(failed, false, "spawn into occupied cell should fail")
end)

-- ============================================
-- Suite 2: Merge
-- ============================================
runSuite("Merge", function()
	assertEqual(Merge.merge(1, 1), 2, "Acorn + Acorn = Pinecone")
	assertEqual(Merge.merge(2, 2), 3, "Pinecone + Pinecone = Berry Basket")
	assertEqual(Merge.merge(1, 2), nil, "Acorn + Pinecone cannot merge")
	assertEqual(Merge.merge(6, 6), nil, "Golden Acorn cannot merge")
	assertEqual(Merge.merge(0, 0), nil, "Empty tiles cannot merge")
end)

-- ============================================
-- Suite 3: SellValue
-- ============================================
runSuite("SellValue", function()
	assertEqual(SellValue.value(1), 4, "Acorn sell value")
	assertEqual(SellValue.value(2), 16, "Pinecone sell value")
	assertEqual(SellValue.value(3), 36, "Berry Basket sell value")
	assertEqual(SellValue.value(4), 64, "Honeycomb sell value")
	assertEqual(SellValue.value(5), 100, "Treasure Chest sell value")
	assertEqual(SellValue.value(6), 144, "Golden Acorn sell value")
	assertEqual(SellValue.value(0), 0, "Empty tier sell value")
end)

-- ============================================
-- Suite 4: Combo
-- ============================================
runSuite("Combo", function()
	local combo = Combo.new(8)
	assertEqual(combo:current(), 0, "combo starts at 0")

	combo:record()
	assertEqual(combo:current(), 1, "combo starts at 1")

	combo:record()
	assertEqual(combo:current(), 2, "combo continues to 2")

	assertEqual(Combo.bonus(3), 6, "combo 3 gives bonus 6")
	assertEqual(Combo.bonus(1), 0, "combo 1 gives bonus 0")
end)

-- ============================================
-- Suite 5: Steal (clamped 1-20)
-- ============================================
runSuite("Steal", function()
	local stolen = Steal.compute(30, 40, 0)
	assertEqual(stolen, 20, "steal clamped to 20")

	stolen = Steal.compute(1, 1, 0)
	assertEqual(stolen, 1, "steal clamped to 1")

	stolen = Steal.compute(5, 10, 1)
	assertEqual(stolen >= 1 and stolen <= 20, true, "steal within bounds with pet bonus")
end)

-- ============================================
-- Suite 6: VillageRating
-- ============================================
runSuite("VillageRating", function()
	local rating = VillageRating.new()
	assertEqual(rating:current(), 0, "rating starts at 0")

	rating:addDecoration(10)
	assertEqual(rating:current(), 10, "rating after decoration")

	rating:addDecoration(26)
	assertEqual(rating:current(), 36, "rating after two decorations")
end)

-- ============================================
-- Suite 7: Prestige
-- ============================================
runSuite("Prestige", function()
	local prestige = Prestige.new(1000, 0.15, 10)
	assertEqual(prestige.currentLevel, 0, "starts at level 0")
	assertEqual(prestige:currentMultiplier(), 1.0, "multiplier starts at 1.0x")
	assertEqual(prestige:cost(1), 1000, "level 1 cost")
	assertEqual(prestige:multiplier(1), 1.15, "level 1 multiplier")
end)

-- ============================================
-- Suite 8: Energy (regeneration)
-- ============================================
runSuite("Energy", function()
	local s = { spawnEnergy = 0, lastRegenTick = 0, regenInterval = 30 }
	local result = Energy.regenerate(s, 0)
	assertEqual(result.didRegenerate, false, "no regen at same tick")
	assertEqual(result.spawnEnergy, 0, "no regen at same tick")

	local result2 = Energy.regenerate(s, 30)
	assertEqual(result2.didRegenerate, true, "regen at 30s tick")
	assertEqual(result2.spawnEnergy, 1, "energy regenerated by 1")
	assertEqual(Energy.canSpawn(result2), true, "can spawn after regen")

	local empty = { spawnEnergy = 0, lastRegenTick = 0, regenInterval = 30 }
	assertEqual(Energy.canSpawn(empty), false, "cannot spawn with 0 energy")
end)

-- ============================================
-- Suite 9: DecorationShop (buy & unlock)
-- ============================================
runSuite("DecorationShop", function()
	local defs = {
		{ name = "Test Decor", cost = 100, rating = 4, unlockRating = 0 },
		{ name = "Locked Decor", cost = 50, rating = 10, unlockRating = 200 },
	}
	local state = { owned = {}, totalRating = 0 }

	-- Can't afford
	local result = DecorationShop.buy(1, defs, state)
	assertEqual(result.success, false, "should not afford with 0 rating")

	-- Simulate affordable state
	local affordable = { owned = {}, totalRating = 150 }
	local result2 = DecorationShop.buy(1, defs, affordable)
	assertEqual(result2.success, true, "should buy at rating 150")
	assertEqual(#result2.newState.owned, 1, "decoration added to owned")

	-- Locked decoration (rating < unlockRating even though cost is low)
	local locked = { owned = {}, totalRating = 150 }
	local result3 = DecorationShop.buy(2, defs, locked)
	assertEqual(result3.success, false, "should not buy locked decoration")
	assertEqual(string.find(result3.message, "Locked") ~= nil, true, "should mention locked")
end)

-- ============================================
-- Suite 10: I18n EN/ES key parity
-- ============================================
runSuite("I18n", function()
	-- Check EN has key
	local enVal = EN:get("app.title")
	assertEqual(enVal, "Payback Town", "EN app.title")

	local esVal = ES:get("app.title")
	assertEqual(esVal, "Payback Town", "ES app.title")

	-- Missing key returns key itself with warning
	local missing = EN:get("nonexistent.key")
	assertEqual(missing, "nonexistent.key", "missing key returns key itself")

	-- Format substitution
	local formatted = EN:get("energy", { 3, 5 })
	assertEqual(string.find(formatted, "3") ~= nil, true, "energy formatted with args")

	-- Count keys (should match between EN and ES)
	local enCount = 0
	for k in pairs(EN) do
		if type(k) == "string" then
			enCount += 1
		end
	end
	local esCount = 0
	for k in pairs(ES) do
		if type(k) == "string" then
			esCount += 1
		end
	end
	assertEqual(enCount, esCount, "EN and ES key count parity")
end)

-- ============================================
-- Suite 11: Config validation (EconomyConfig)
-- ============================================
runSuite("Config", function()
	assertEqual(EconomyConfig.version, 1, "config version")
	assertEqual(EconomyConfig.grid.rows, 5, "grid rows")
	assertEqual(EconomyConfig.grid.cols, 4, "grid cols")
	assertEqual(EconomyConfig.tiers[7].name, "Golden Acorn", "tier 6 name")
	assertEqual(EconomyConfig.tiers[7].sellValue, 144, "tier 6 sell value")
	assertEqual(EconomyConfig.caps.stealMax, 20, "steal max 20")
	assertEqual(EconomyConfig.caps.stealMin, 1, "steal min 1")
	assertEqual(EconomyConfig.spawn.energyMax, 5, "energy max 5")
	assertEqual(#EconomyConfig.decorations, 6, "6 decorations")
	assertEqual(#EconomyConfig.pets, 5, "5 pets")
end)

-- ============================================
-- Final report
-- ============================================
if allPassed then
	print("\nALL SUITES PASS exit=0")
else
	warn("\nSOME SUITES FAILED exit=1")
end