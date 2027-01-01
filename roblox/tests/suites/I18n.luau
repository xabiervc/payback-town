--!strict
-- Suite: I18n key parity EN/ES
-- Source: scripts/autoload/I18n.gd (UI_EN/UI_ES dictionaries)

local EN = require("../ReplicatedStorage/Payback/I18n/EN")
local ES = require("../ReplicatedStorage/Payback/I18n/ES")

return function()
	-- Core keys exist
	assert(EN:get("app.title") == "Payback Town", "EN app.title")
	assert(ES:get("app.title") == "Payback Town", "ES app.title")
	assert(EN:get("welcome.title") == "Welcome to Payback Town", "EN welcome.title")
	assert(ES:get("welcome.title") == "Bienvenido a Payback Town", "ES welcome.title")

	-- Missing key returns key itself with warning
	assert(EN:get("nonexistent.key") == "nonexistent.key", "missing key returns key itself")

	-- Format substitution
	local formatted = EN:get("energy", { 3, 5 })
	assert(string.find(formatted, "3") ~= nil, "energy formatted with args: " .. formatted)

	-- Tier keys
	assert(EN:get("tier.acorn") == "Acorn", "EN tier.acorn")
	assert(ES:get("tier.acorn") == "Bellota", "ES tier.acorn")

	-- Decoration keys
	assert(EN:get("decor.acorn_pile") == "Acorn Pile", "EN decor.acorn_pile")
	assert(ES:get("decor.acorn_pile") == "Montón de Bellotas", "ES decor.acorn_pile")

	-- Key parity EN/ES: same key count
	local enKeys = {}
	for k, _ in pairs(EN) do
		if type(k) == "string" then
			table.insert(enKeys, k)
		end
	end
	local esKeys = {}
	for k, _ in pairs(ES) do
		if type(k) == "string" then
			table.insert(esKeys, k)
		end
	end

	-- Check both have same count
	assert(#enKeys == #esKeys, "EN key count (" .. #enKeys .. ") == ES key count (" .. #esKeys .. ")")

	-- Every EN key exists in ES
	for _, key in ipairs(enKeys) do
		local val = ES:get(key)
		assert(
			val ~= key or key == "app.title",
			"ES missing key: " .. key .. " (got: " .. tostring(val) .. ")"
		)
	end

	-- No empty values
	for _, key in ipairs(enKeys) do
		assert(EN:get(key) ~= "", "EN empty value: " .. key)
	end
	for _, key in ipairs(esKeys) do
		assert(ES:get(key) ~= "", "ES empty value: " .. key)
	end
end
