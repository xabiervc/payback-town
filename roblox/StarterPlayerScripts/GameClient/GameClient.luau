--!strict
-- Payback Town Game Client
-- Handles client-server communication via remotes
-- Never trusts client-provided values; all validation is server-side
-- L4: all player-facing strings via I18n module

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local PaybackFolder = ReplicatedStorage:WaitForChild("Payback")
local NetworkFolder = PaybackFolder:WaitForChild("Network")
local EN = require(PaybackFolder:WaitForChild("I18n"):WaitForChild("EN"))
local ES = require(PaybackFolder:WaitForChild("I18n"):WaitForChild("ES"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local paybackGui = playerGui:WaitForChild("PaybackUI")

-- Load UI builder
local UIBuilder = require(paybackGui:WaitForChild("UIBuilder"))

local currentLanguage = "EN"
local function I18n(key: string, args: { unknown }?): string
	local dict = if currentLanguage == "EN" then EN else ES
	return dict:get(key, args)
end

-- Build UI
local ui = UIBuilder.build(paybackGui)
ui:setLanguage(currentLanguage)

-- Client state
local playerId = tostring(player.UserId)
local pendingRequests: { number } = {} -- track request IDs for dedup
local requestCounter = 0

-- Remote references
local spawnRemote = NetworkFolder:WaitForChild("SpawnRequest")
local mergeRemote = NetworkFolder:WaitForChild("MergeRequest")
local collectRemote = NetworkFolder:WaitForChild("CollectRequest")
local buyDecorationRemote = NetworkFolder:WaitForChild("BuyDecorationRequest")
local paybackRemote = NetworkFolder:WaitForChild("PaybackVisitRequest")
local welcomeGiftRemote = NetworkFolder:WaitForChild("WelcomeGiftRequest")
local dataUpdateRemote = NetworkFolder:WaitForChild("DataUpdate")

-- UI references
local cellButtons = ui.cellButtons
local decoList = ui.decoList
local energyLabel = ui.energyLabel
local coinsLabel = ui.coinsLabel
local ratingLabel = ui.ratingLabel
local messageLabel = ui.messageLabel
local forageBtn = ui.forageBtn
local mergeBtn = ui.mergeBtn
local decorBtn = ui.decorBtn
local rivalBtn = ui.rivalBtn
local langBtn = ui.langBtn

-- Track visible decorations
local decorationLabels: { TextLabel } = {}

-- Local state (mirror of server profile, updated via DataUpdate)
local profile = {
	grid = table.create(20, 0),
	spawnEnergy = 5,
	coins = 20,
	villageRating = 0,
	decorationsOwned = {},
	tutorialCompleted = false,
	language = "EN",
}

-- Tutorial state
local tutorialStep = 0 -- 0 = not started, 1-4 = steps, 5 = completed
local tutorialHints = {
	[1] = I18n("goal.first_merge"),
	[2] = I18n("goal.buy_decoration"),
	[3] = I18n("goal.visit_rivals"),
}

-- ============================================
-- UI Update Helpers
-- ============================================

local function showMessage(text: string, duration: number?)
	messageLabel.Text = text
	if duration then
		task.delay(duration, function()
			messageLabel.Text = ""
		end)
	end
end

local function updateHUD()
	energyLabel.Text = I18n("energy", { profile.spawnEnergy, 5 })
	coinsLabel.Text = I18n("acorns", { profile.coins })
	ratingLabel.Text = I18n("rating", { profile.villageRating })
end

local function updateBoard()
	for i = 1, 20 do
		local tier = profile.grid[i]
		local btn = cellButtons[i]
		if tier == 0 then
			btn.Text = ""
			btn.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			btn.BackgroundTransparency = 0.3
		else
			local tierName = I18n("tier.acorn", {})
			if tier == 2 then
				tierName = I18n("tier.pinecone", {})
			elseif tier == 3 then
				tierName = I18n("tier.berry_basket", {})
			elseif tier == 4 then
				tierName = I18n("tier.honeycomb", {})
			elseif tier == 5 then
				tierName = I18n("tier.treasure_chest", {})
			elseif tier == 6 then
				tierName = I18n("tier.golden_acorn", {})
			end
			btn.Text = tierName
			btn.BackgroundColor3 = Color3.fromRGB(178, 225, 166)
			btn.BackgroundTransparency = 0
		end
	end
end

-- ============================================
-- Feel: tween helpers for pop/merge feedback
-- ============================================

local function tweenPop(btn: TextButton)
	local originalSize = btn.Size
	local popSize = UDim2.new(
		originalSize.X.Scale,
		originalSize.X.Offset + 12,
		originalSize.Y.Scale,
		originalSize.Y.Offset + 12
	)
	local tweenInfo = TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local tweenOut = TweenService:Create(btn, tweenInfo, { Size = popSize })
	local tweenIn = TweenService:Create(btn, tweenInfo, { Size = originalSize })
	tweenOut:Play()
	tweenOut.Completed:Connect(function()
		tweenIn:Play()
	end)
end

local function showFloatingNumber(btn: TextButton, text: string)
	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(0, 80, 0, 24)
	label.Position = UDim2.new(0, btn.Position.X.Offset - 20, 0, btn.Position.Y.Offset - 30)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = Color3.fromRGB(255, 215, 0)
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.Parent = btn.Parent

	local tweenInfo = TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local tween = TweenService:Create(label, tweenInfo, {
		Position = UDim2.new(0, label.Position.X.Offset, 0, label.Position.Y.Offset - 40),
		TextTransparency = 1,
	})
	tween:Play()
	tween.Completed:Connect(function()
		label:Destroy()
	end)
end

-- ============================================
-- Tutorial (R6.1 - skippable forage → merge → decorate → payback)
-- ============================================

local function initTutorial()
	if profile.tutorialCompleted then
		tutorialStep = 5
		return
	end
	tutorialStep = 1
end

local function advanceTutorial()
	if tutorialStep >= 5 then
		return
	end
	tutorialStep += 1
	if tutorialStep >= 4 then
		-- Tutorial complete: persist to server
		tutorialStep = 5
		profile.tutorialCompleted = true
		-- Notify server via spawn remote (reusing as tutorial flag)
		-- Server stores tutorialCompleted in profile
		spawnRemote:InvokeServer(-1) -- special signal: tutorial complete
	end
end

local function showTutorialHint()
	if tutorialStep >= 5 or tutorialStep == 0 then
		return
	end
	showMessage(tutorialHints[tutorialStep], 6)
end

-- ============================================
-- Remote Handlers
-- ============================================

dataUpdateRemote.OnClientEvent:Connect(function(update: {})
	if update.type == "initial" then
		profile = update.profile
		tutorialStep = if profile.tutorialCompleted then 5 else 1
		updateHUD()
		updateBoard()
		showMessage(I18n("toast.tutorial"), 4)
		if tutorialStep == 1 then
			showTutorialHint()
		end
	elseif update.type == "spawn" then
		profile = update.profile
		updateHUD()
		updateBoard()
		tweenPop(cellButtons[update.cellIndex])
		if tutorialStep == 1 then
			advanceTutorial()
		end
		showMessage(I18n("action.collect_ready", { I18n("tier.acorn") }))
	elseif update.type == "merge" then
		profile = update.profile
		updateHUD()
		updateBoard()
		tweenPop(cellButtons[update.cellA])
		tweenPop(cellButtons[update.cellB])
		showFloatingNumber(cellButtons[update.cellB], I18n("ui.merge_reward", { update.reward }))
		if tutorialStep == 2 then
			advanceTutorial()
		end
		local rewardText = I18n("ui.merge_reward", { update.reward })
		local tierName = I18n("tier.acorn", {})
		if update.newTier == 2 then
			tierName = I18n("tier.pinecone", {})
		elseif update.newTier == 3 then
			tierName = I18n("tier.berry_basket", {})
		elseif update.newTier == 4 then
			tierName = I18n("tier.honeycomb", {})
		elseif update.newTier == 5 then
			tierName = I18n("tier.treasure_chest", {})
		elseif update.newTier == 6 then
			tierName = I18n("tier.golden_acorn", {})
		end
		showMessage(I18n("action.merge_complete", { tierName, update.reward, "" }), 3)
	elseif update.type == "decoration_bought" then
		profile = update.profile
		updateHUD()
		updateBoard()
		-- Add visible decoration to the hollow panel
		local decoLabel = Instance.new("TextLabel")
		decoLabel.Size = UDim2.new(0, 100, 0, 24)
		decoLabel.Position = UDim2.new(0, #decorationLabels * 105 + 4, 0, 6)
		decoLabel.BackgroundColor3 = Color3.fromRGB(178, 225, 166)
		decoLabel.BackgroundTransparency = 0.3
		decoLabel.Text = I18n("owned", { update.name, update.cost, 1 })
		decoLabel.TextColor3 = Color3.fromRGB(0, 0, 0)
		decoLabel.TextScaled = true
		decoLabel.Font = Enum.Font.Gotham
		decoLabel.Parent = decoList
		table.insert(decorationLabels, decoLabel)
		if tutorialStep == 3 then
			advanceTutorial()
		end
		showMessage(
			string.format(
				"%s (%d acorns) - %s",
				update.name,
				update.cost,
				I18n("toast.decoration_placed", { update.name })
			),
			4
		)
	elseif update.type == "payback_visit" then
		profile = update.profile
		updateHUD()
		updateBoard()
		if tutorialStep == 4 then
			advanceTutorial()
		end
		showMessage(I18n("incoming.pending", { update.rivalName, update.stolen }), 5)
	elseif update.type == "harvest" then
		profile = update.profile
		updateHUD()
		updateBoard()
		showMessage(I18n("action.harvested", { I18n("tier.golden_acorn"), update.coinsGained }), 3)
	end
end)

-- ============================================
-- Client-Side Action Handlers (send requests to server)
-- ============================================

local function onForageClicked()
	-- Client sends spawn request to server
	-- Server validates energy, cell availability, etc.
	-- For demo: spawn into first empty cell
	local targetCell = nil
	for i = 1, 20 do
		if profile.grid[i] == 0 then
			targetCell = i
			break
		end
	end
	if not targetCell then
		showMessage(I18n("board.full"), 2)
		return
	end
	if profile.spawnEnergy <= 0 then
		showMessage("No energy - wait for regen", 2)
		return
	end

	-- Send spawn request to server via SpawnRequest remote
	requestCounter += 1
	spawnRemote:InvokeServer(targetCell)
end

local function onCollectClicked()
	-- Collect from a cell: only Golden Acorn (tier 6) gives reward.
	-- For demo: try first cell that has a Golden Acorn.
	for i = 1, 20 do
		if profile.grid[i] == 6 then
			requestCounter += 1
			collectRemote:InvokeServer(i)
			return
		end
	end
	showMessage(I18n("board.no_golden_acorn"), 2)
end

local function onMergeClicked()
	-- Find two matching adjacent cells
	-- For demo: find first pair of matching non-empty adjacent cells
	for i = 1, 20 do
		local tier = profile.grid[i]
		if tier > 0 then
			-- Check adjacent cells (right, down)
			local right = i % 4 ~= 0 and profile.grid[i + 1] or nil
			local down = i <= 16 and profile.grid[i + 4] or nil
			if right == tier then
				requestCounter += 1
				mergeRemote:InvokeServer(i, i + 1)
				return
			end
			if down == tier then
				requestCounter += 1
				mergeRemote:InvokeServer(i, i + 4)
				return
			end
		end
	end
	showMessage(I18n("toast.tutorial"), 2)
end

local function onDecorationClicked()
	-- Buy first decoration (index 1 = Acorn Pile)
	requestCounter += 1
	buyDecorationRemote:InvokeServer(1)
end

local function onRivalClicked()
	-- Visit first rival (hazel)
	requestCounter += 1
	paybackRemote:InvokeServer("hazel")
end

local function onLanguageClicked()
	currentLanguage = if currentLanguage == "EN" then "ES" else "EN"
	ui:setLanguage(currentLanguage)
	-- Refresh all text
	energyLabel.Text = I18n("energy", { profile.spawnEnergy, 5 })
	coinsLabel.Text = I18n("acorns", { profile.coins })
	ratingLabel.Text = I18n("rating", { profile.villageRating })
	forageBtn.Text = I18n("forage")
	mergeBtn.Text = I18n("action.merge_complete", { "", 0 })
	decorBtn.Text = I18n("tab.my_hollow")
	rivalBtn.Text = I18n("choose.rival")
	langBtn.Text = if currentLanguage == "EN" then "EN/ES" else "EN/ES"
	showMessage("Language: " .. currentLanguage, 2)
end

-- ============================================
-- Event Connections
-- ============================================

forageBtn.MouseButton1Click:Connect(onForageClicked)
collectBtn.MouseButton1Click:Connect(onCollectClicked)
mergeBtn.MouseButton1Click:Connect(onMergeClicked)
decorBtn.MouseButton1Click:Connect(onDecorationClicked)
rivalBtn.MouseButton1Click:Connect(onRivalClicked)
langBtn.MouseButton1Click:Connect(onLanguageClicked)

-- ============================================
-- Initialization
-- ============================================

updateHUD()
updateBoard()
showMessage(I18n("welcome.body"), 6)

print("Payback Town client initialized for player " .. player.Name .. " (id: " .. playerId .. ")")
