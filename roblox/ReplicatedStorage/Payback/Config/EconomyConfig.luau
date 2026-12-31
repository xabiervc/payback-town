--!strict
-- Generated from roblox/spec/economy.json
-- Do not edit directly; regenerate from spec tables.
-- Source: scripts/autoload/GameState.gd (data/economy.json); scripts/data/economy.json

local EconomyConfig = {}

EconomyConfig.version = 1

EconomyConfig.grid = {
	rows = 5,
	cols = 4,
	maxTier = 6,
	cellSize = 70,
}

EconomyConfig.spawn = {
	energyMax = 5,
	regenSeconds = 30.0,
	comboWindowSeconds = 8,
}

EconomyConfig.tiers = {
	{ tier = 0, name = "", icon = "", description = "", sellValue = 0 },
	{
		tier = 1,
		name = "Acorn",
		icon = "🌰",
		description = "Freshly fallen woodland acorn. The basic currency and seed of the hollow.",
		sellValue = 4,
	},
	{
		tier = 2,
		name = "Pinecone",
		icon = "🍍",
		description = "Crisp evergreen pinecone. Twice as sturdy as a simple acorn.",
		sellValue = 16,
	},
	{
		tier = 3,
		name = "Berry Basket",
		icon = "🍓",
		description = "Sweet wild forest berries. Critters love trading for this harvest.",
		sellValue = 36,
	},
	{
		tier = 4,
		name = "Honeycomb",
		icon = "🍯",
		description = "Rich golden comb from forest bees. Highly prized at the woodland market.",
		sellValue = 64,
	},
	{
		tier = 5,
		name = "Treasure Chest",
		icon = "🧺",
		description = "Buried hollow stash filled with polished forest trinkets and coins.",
		sellValue = 100,
	},
	{
		tier = 6,
		name = "Golden Acorn",
		icon = "✨",
		description = "Legendary woodland treasure! Radiates warm autumn energy. Tap to collect a massive harvest!",
		sellValue = 144,
	},
}

EconomyConfig.decorations = {
	{ name = "Acorn Pile", cost = 15, rating = 4, unlockRating = 0 },
	{ name = "Pinecone Fence", cost = 40, rating = 10, unlockRating = 0 },
	{ name = "Mud Puddle Trap", cost = 70, rating = 16, unlockRating = 10 },
	{ name = "Berry Bush", cost = 120, rating = 26, unlockRating = 20 },
	{ name = "Treehouse Lookout", cost = 220, rating = 45, unlockRating = 40 },
	{ name = "Golden Acorn Statue", cost = 400, rating = 80, unlockRating = 70 },
}

EconomyConfig.pets = {
	{
		id = "raccoon",
		nameKey = "pet.raccoon",
		icon = "🦝",
		cost = 0,
		bonusType = "merge_income",
		bonusValue = 0.10,
	},
	{
		id = "fox",
		nameKey = "pet.fox",
		icon = "🦊",
		cost = 200,
		bonusType = "energy_cap",
		bonusValue = 1.0,
	},
	{
		id = "hedgehog",
		nameKey = "pet.hedgehog",
		icon = "🦔",
		cost = 500,
		bonusType = "rating_bonus",
		bonusValue = 0.05,
	},
	{
		id = "owl",
		nameKey = "pet.owl",
		icon = "🦉",
		cost = 1000,
		bonusType = "offline_income",
		bonusValue = 0.20,
	},
	{
		id = "squirrel",
		nameKey = "pet.squirrel",
		icon = "🐿️",
		cost = 2000,
		bonusType = "payback_bonus",
		bonusValue = 1.0,
	},
}

EconomyConfig.caps = {
	offlineHours = 24.0,
	stealMin = 1,
	stealMax = 20,
}

EconomyConfig.rivals = {
	{
		id = "hazel",
		name = "Hazel's Hollow",
		rating = 40,
		score = 8,
		trait = "Feisty Competitor",
		retaliation = 0.50,
	},
	{
		id = "pip",
		name = "Pip's Pinecraft",
		rating = 28,
		score = 5,
		trait = "Quiet Hoarder",
		retaliation = 0.30,
	},
	{
		id = "mossy",
		name = "Mossy's Burrow",
		rating = 55,
		score = 12,
		trait = "Master Builder",
		retaliation = 0.60,
	},
	{
		id = "juniper",
		name = "Juniper Junction",
		rating = 34,
		score = 3,
		trait = "Cunning Trickster",
		retaliation = 0.40,
	},
}

EconomyConfig.prestige = {
	base_cost = 1000,
	multiplier_per_level = 0.15,
	max_level = 10,
}

return EconomyConfig
