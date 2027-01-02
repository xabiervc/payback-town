--!strict
-- Payback Town test runner (Lune)
-- Requires each suite from roblox/tests/suites/ and runs each with pcall.
-- Exits 0 when all pass, 1 when any fail. No inline test logic lives here.

local allPassed = true
local passed = 0
local failed = 0

local function runSuite(name: string, testFn: () -> ())
	local ok, err = pcall(testFn)
	if ok then
		print(string.format("SUITE %s PASS exit=0", name))
		passed += 1
	else
		allPassed = false
		failed += 1
		print(string.format("SUITE %s FAIL exit=1", name))
		if err then
			print(tostring(err))
		end
	end
end

-- ============================================
-- Require all suites
-- ============================================

local GridSuite = require("../tests/suites/Grid")
local MergeSuite = require("../tests/suites/Merge")
local SellValueSuite = require("../tests/suites/SellValue")
local ComboSuite = require("../tests/suites/Combo")
local StealSuite = require("../tests/suites/Steal")
local VillageRatingSuite = require("../tests/suites/VillageRating")
local PrestigeSuite = require("../tests/suites/Prestige")
local EnergySuite = require("../tests/suites/Energy")
local DecorationShopSuite = require("../tests/suites/DecorationShop")
local I18nSuite = require("../tests/suites/I18n")
local ConfigSuite = require("../tests/suites/Config")
local OfflineIncomeSuite = require("../tests/suites/OfflineIncome")
local StreakSuite = require("../tests/suites/Streak")
local MissionsSuite = require("../tests/suites/Missions")
local AchievementsSuite = require("../tests/suites/Achievements")
local FuzzSuite = require("../tests/suites/Fuzz")
local WelcomeGiftSuite = require("../tests/suites/WelcomeGift")
local HarvestSuite = require("../tests/suites/Harvest")
local SpecVsConfigSuite = require("../tests/suites/SpecVsConfig")
local SnapshotDiffSuite = require("../tests/suites/SnapshotDiff")
local RivalsSuite = require("../tests/suites/Rivals")
local InboxSuite = require("../tests/suites/Inbox")
local HostileInputSuite = require("../tests/suites/HostileInput")
local MockStoreSuite = require("../tests/suites/MockStore")
local GameServerSuite = require("../tests/suites/GameServer")

-- Q5: UI logic modules (pure Luau, testable in Lune)
local BoardControllerSuite = require("../tests/suites/BoardController")
local TutorialControllerSuite = require("../tests/suites/TutorialController")
local LayoutMathSuite = require("../tests/suites/LayoutMath")
local ToastQueueSuite = require("../tests/suites/ToastQueue")
local I18nBindingSuite = require("../tests/suites/I18nBinding")

-- Mutation proofs
local MutationStealSuite = require("../tests/suites/MutationSteal")
local MutationMergeSuite = require("../tests/suites/MutationMerge")
local MutationOfflineSuite = require("../tests/suites/MutationOffline")
local MutationPrestigeSuite = require("../tests/suites/MutationPrestige")
local MutationGridSuite = require("../tests/suites/MutationGrid")

-- ============================================
-- Run all suites
-- ============================================

runSuite("Grid", GridSuite)
runSuite("Merge", MergeSuite)
runSuite("SellValue", SellValueSuite)
runSuite("Combo", ComboSuite)
runSuite("Steal", StealSuite)
runSuite("VillageRating", VillageRatingSuite)
runSuite("Prestige", PrestigeSuite)
runSuite("Energy", EnergySuite)
runSuite("DecorationShop", DecorationShopSuite)
runSuite("I18n", I18nSuite)
runSuite("Config", ConfigSuite)
runSuite("OfflineIncome", OfflineIncomeSuite)
runSuite("Streak", StreakSuite)
runSuite("Missions", MissionsSuite)
runSuite("Achievements", AchievementsSuite)
runSuite("Fuzz", FuzzSuite)
runSuite("WelcomeGift", WelcomeGiftSuite)
runSuite("Harvest", HarvestSuite)
runSuite("SpecVsConfig", SpecVsConfigSuite)
runSuite("SnapshotDiff", SnapshotDiffSuite)
runSuite("Rivals", RivalsSuite)
runSuite("Inbox", InboxSuite)
runSuite("HostileInput", HostileInputSuite)
runSuite("MockStore", MockStoreSuite)
runSuite("GameServer", GameServerSuite)

-- Q5: UI logic modules
runSuite("BoardController", BoardControllerSuite)
runSuite("TutorialController", TutorialControllerSuite)
runSuite("LayoutMath", LayoutMathSuite)
runSuite("ToastQueue", ToastQueueSuite)
runSuite("I18nBinding", I18nBindingSuite)

-- Mutation proofs
runSuite("Mutation: Steal Clamp", MutationStealSuite)
runSuite("Mutation: Merge Tier Rule", MutationMergeSuite)
runSuite("Mutation: Offline Cap", MutationOfflineSuite)
runSuite("Mutation: Prestige Multiplier", MutationPrestigeSuite)
runSuite("Mutation: Grid Boundary", MutationGridSuite)

-- ============================================
-- Final report
-- ============================================

if allPassed then
	print("ALL SUITES PASS exit=0")
else
	print("SOME SUITES FAILED exit=1")
	error("Test suite failure")
end
