--!strict
-- Payback Town UI Builder - generates all UI elements from code
-- No Roblox service dependencies beyond Instance creation
-- L4 compliance: all player-facing strings via I18n module

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PaybackFolder = ReplicatedStorage:WaitForChild("Payback")
local EN = require(PaybackFolder:WaitForChild("I18n"):WaitForChild("EN"))
local ES = require(PaybackFolder:WaitForChild("I18n"):WaitForChild("ES"))

local UIBuilder = {}

local currentLanguage = "EN"
local function I18n(key: string, args: { unknown }?): string
	local dict = if currentLanguage == "EN" then EN else ES
	return dict:get(key, args)
end

local function setLanguage(lang: string)
	if lang == "EN" or lang == "ES" then
		currentLanguage = lang
	end
end

local function createFrame(parent: Instance, size: UDim2, position: UDim2, bgColor: Color3?): Frame
	local frame = Instance.new("Frame")
	frame.Size = size
	frame.Position = position
	frame.BackgroundColor3 = bgColor or Color3.fromRGB(255, 255, 255)
	frame.Parent = parent
	return frame
end

local function createTextLabel(
	parent: Instance,
	size: UDim2,
	position: UDim2,
	text: string,
	bgColor: Color3?,
	textColor: Color3?
): TextLabel
	local label = Instance.new("TextLabel")
	label.Size = size
	label.Position = position
	label.BackgroundColor3 = bgColor or Color3.fromRGB(255, 255, 255)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = textColor or Color3.fromRGB(0, 0, 0)
	label.TextScaled = true
	label.Font = Enum.Font.Gotham
	label.Parent = parent
	return label
end

local function createButton(
	parent: Instance,
	size: UDim2,
	position: UDim2,
	text: string,
	bgColor: Color3?,
	textColor: Color3?
): TextButton
	local button = Instance.new("TextButton")
	button.Size = size
	button.Position = position
	button.BackgroundColor3 = bgColor or Color3.fromRGB(144, 224, 144)
	button.Text = text
	button.TextColor3 = textColor or Color3.fromRGB(0, 0, 0)
	button.TextScaled = true
	button.Font = Enum.Font.GothamBold
	button.Parent = parent
	return button
end

local function createImageLabel(
	parent: Instance,
	size: UDim2,
	position: UDim2,
	image: string
): ImageLabel
	local label = Instance.new("ImageLabel")
	label.Size = size
	label.Position = position
	label.BackgroundTransparency = 1
	label.Image = image or "rbxassetid://480540588"
	label.Parent = parent
	return label
end

function UIBuilder.build(playerGui: ScreenGui)
	-- Main container - fills screen
	local container = createFrame(
		playerGui,
		UDim2.new(1, 0, 1, 0),
		UDim2.new(0, 0, 0, 0),
		Color3.fromRGB(34, 139, 34)
	)
	container.Name = "MainContainer"

	-- Merge board area (top portion)
	local boardContainer = createFrame(
		container,
		UDim2.new(0, 448, 0, 448),
		UDim2.new(0.5, -224, 0, 40),
		Color3.fromRGB(178, 225, 166)
	)
	boardContainer.Name = "BoardContainer"

	local boardTitle = createTextLabel(
		boardContainer,
		UDim2.new(0, 400, 0, 40),
		UDim2.new(0, 24, 0, 0),
		I18n("tab.my_hollow"),
		Color3.fromRGB(178, 225, 166),
		Color3.fromRGB(0, 0, 0)
	)

	-- Grid of 20 tiles (5 rows x 4 cols)
	local gridLayout = Instance.new("UIGridLayout")
	gridLayout.CellSize = UDim2.new(0, 80, 0, 80)
	gridLayout.CellPadding = UDim2.new(0, 8, 0, 8)
	gridLayout.StartCorner = Enum.StartCorner.TopLeft
	gridLayout.FillDirection = Enum.FillDirection.Horizontal
	gridLayout.FillDirectionMax = 4
	gridLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	gridLayout.VerticalAlignment = Enum.VerticalAlignment.Top
	gridLayout.Parent = boardContainer

	-- Create 20 cell buttons
	local cellButtons: { TextButton } = {}
	for i = 1, 20 do
		local cellBtn = Instance.new("TextButton")
		cellBtn.Name = "Cell" .. i
		cellBtn.Size = UDim2.new(0, 80, 0, 80)
		cellBtn.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		cellBtn.BackgroundTransparency = 0.3
		cellBtn.Text = ""
		cellBtn.Parent = boardContainer
		table.insert(cellButtons, cellBtn)
	end

	-- Decorations owned panel (left side, below board)
	local decoContainer = createFrame(
		container,
		UDim2.new(0, 448, 0, 120),
		UDim2.new(0.5, -224, 0, 508),
		Color3.fromRGB(220, 200, 180)
	)
	decoContainer.Name = "DecorationContainer"

	local decoTitle = createTextLabel(
		decoContainer,
		UDim2.new(0, 400, 0, 24),
		UDim2.new(0, 12, 0, 6),
		I18n("tab.my_hollow"),
		Color3.fromRGB(220, 200, 180),
		Color3.fromRGB(0, 0, 0)
	)
	decoTitle.Name = "DecorationTitle"

	local decoList = createFrame(
		decoContainer,
		UDim2.new(0, 424, 0, 80),
		UDim2.new(0, 12, 0, 34),
		Color3.fromRGB(255, 255, 255)
	)
	decoList.Name = "DecorationList"
	decoList.BackgroundTransparency = 0.5

	-- HUD area (right side)
	local hudContainer = createFrame(
		container,
		UDim2.new(0, 240, 0, 448),
		UDim2.new(0.5, 224 + 48, 0, 40),
		Color3.fromRGB(178, 225, 166)
	)
	hudContainer.Name = "HUDContainer"

	local energyLabel = createTextLabel(
		hudContainer,
		UDim2.new(0, 200, 0, 32),
		UDim2.new(0, 20, 0, 20),
		I18n("energy", { 5, 5 }),
		Color3.fromRGB(178, 225, 166),
		Color3.fromRGB(0, 0, 0)
	)
	energyLabel.Name = "EnergyLabel"

	local coinsLabel = createTextLabel(
		hudContainer,
		UDim2.new(0, 200, 0, 32),
		UDim2.new(0, 20, 0, 60),
		I18n("acorns", { 0 }),
		Color3.fromRGB(178, 225, 166),
		Color3.fromRGB(0, 0, 0)
	)
	coinsLabel.Name = "CoinsLabel"

	local ratingLabel = createTextLabel(
		hudContainer,
		UDim2.new(0, 200, 0, 32),
		UDim2.new(0, 20, 0, 100),
		I18n("rating", { 0 }),
		Color3.fromRGB(178, 225, 166),
		Color3.fromRGB(0, 0, 0)
	)
	ratingLabel.Name = "RatingLabel"

	-- Bottom area - action buttons
	local buttonContainer = createFrame(
		container,
		UDim2.new(1, 0, 0, 160),
		UDim2.new(0, 0, 1, -160),
		Color3.fromRGB(220, 200, 180)
	)
	buttonContainer.Name = "ButtonContainer"

	local forageBtn = createButton(
		buttonContainer,
		UDim2.new(0.25, -10, 0, 48),
		UDim2.new(0.05, 0, 0, 20),
		I18n("forage"),
		Color3.fromRGB(144, 224, 144),
		Color3.fromRGB(0, 0, 0)
	)
	forageBtn.Name = "ForageButton"

	local collectBtn = createButton(
		buttonContainer,
		UDim2.new(0.25, -10, 0, 48),
		UDim2.new(0.333, 0, 0, 20),
		I18n("collect.golden_acorn"),
		Color3.fromRGB(255, 215, 0),
		Color3.fromRGB(0, 0, 0)
	)
	collectBtn.Name = "CollectButton"

	local mergeBtn = createButton(
		buttonContainer,
		UDim2.new(0.25, -10, 0, 48),
		UDim2.new(0.333, 0, 0, 20),
		I18n("action.merge_complete", { "", 0 }),
		Color3.fromRGB(144, 224, 144),
		Color3.fromRGB(0, 0, 0)
	)
	mergeBtn.Name = "MergeButton"

	local decorBtn = createButton(
		buttonContainer,
		UDim2.new(0.25, -10, 0, 48),
		UDim2.new(0.616, 0, 0, 20),
		I18n("tab.my_hollow"),
		Color3.fromRGB(144, 224, 144),
		Color3.fromRGB(0, 0, 0)
	)
	decorBtn.Name = "DecorationButton"

	local rivalBtn = createButton(
		buttonContainer,
		UDim2.new(0.25, -10, 0, 48),
		UDim2.new(0.899, 0, 0, 20),
		I18n("choose.rival"),
		Color3.fromRGB(144, 224, 144),
		Color3.fromRGB(0, 0, 0)
	)
	rivalBtn.Name = "RivalButton"

	-- Message/feedback area
	local messageLabel = createTextLabel(
		container,
		UDim2.new(1, -40, 0, 40),
		UDim2.new(0, 20, 1, -180),
		"",
		Color3.fromRGB(34, 139, 34),
		Color3.fromRGB(255, 255, 255)
	)
	messageLabel.Name = "MessageLabel"
	messageLabel.TextWrapped = true

	-- Language toggle (bottom right)
	local langBtn = createButton(
		container,
		UDim2.new(0, 100, 0, 32),
		UDim2.new(1, -110, 0, 20),
		I18n("lang.toggle"),
		Color3.fromRGB(144, 224, 144),
		Color3.fromRGB(0, 0, 0)
	)
	langBtn.Name = "LanguageButton"

	return {
		container = container,
		cellButtons = cellButtons,
		decoList = decoList,
		energyLabel = energyLabel,
		coinsLabel = coinsLabel,
		ratingLabel = ratingLabel,
		forageBtn = forageBtn,
		collectBtn = collectBtn,
		mergeBtn = mergeBtn,
		decorBtn = decorBtn,
		rivalBtn = rivalBtn,
		messageLabel = messageLabel,
		langBtn = langBtn,
		setLanguage = setLanguage,
		I18n = I18n,
	}
end

return UIBuilder
