--!strict
-- Suite: I18nBinding module tests
local I18nBinding = require("../../ReplicatedStorage/Payback/GameLogic/I18nBinding")

return function()
	-- English and Spanish dictionaries
	local enDict = {
		["app.title"] = "Payback Town",
		["energy"] = "Merge energy: %d / %d",
		["welcome.body"] = "Welcome to Payback Town",
	}
	local esDict = {
		["app.title"] = "Payback Town",
		["energy"] = "Energía de fusión: %d / %d",
		["welcome.body"] = "Bienvenido a Payback Town",
	}

	-- New binding: default language EN
	local binding = I18nBinding.new(enDict, esDict)
	assert(binding:getLanguage() == "EN", "default language is EN")

	-- Resolve key in EN
	assert(binding:resolve("app.title") == "Payback Town", "EN app.title")
	assert(binding:resolve("energy", { 3, 5 }) == "Merge energy: 3 / 5", "EN energy with args")

	-- Missing key returns key itself
	assert(binding:resolve("nonexistent.key") == "nonexistent.key", "missing key returns key")

	-- Switch to ES
	binding:setLanguage("ES")
	assert(binding:getLanguage() == "ES", "language switched to ES")
	assert(binding:resolve("app.title") == "Payback Town", "ES app.title")
	assert(binding:resolve("energy", { 3, 5 }) == "Energía de fusión: 3 / 5", "ES energy with args")
	assert(binding:resolve("welcome.body") == "Bienvenido a Payback Town", "ES welcome.body")

	-- Invalid language throws
	local ok, err = pcall(function()
		binding:setLanguage("FR")
	end)
	assert(ok == false, "invalid language throws")
	assert(
		string.find(err or "", "unsupported language") ~= nil,
		"error mentions unsupported language"
	)

	-- Bind element and update
	local element = { Text = "" }
	binding:setLanguage("EN")
	binding:bind(element, "app.title")
	assert(element.Text == "Payback Town", "bound element text set")

	-- Switch language updates bound element
	binding:setLanguage("ES")
	assert(element.Text == "Payback Town", "bound element updated on language switch")

	-- Update specific element
	local element2 = { Text = "" }
	binding:bind(element2, "energy", { 5, 5 })
	assert(element2.Text == "Energía de fusión: 5 / 5", "bound element with args")

	-- Get bound keys
	local keys = binding:getBoundKeys()
	assert(#keys == 2, "2 bound keys")
	assert(keys[1] == "app.title", "first bound key")
	assert(keys[2] == "energy", "second bound key")

	-- Update all
	binding:setLanguage("EN")
	binding:updateAll()
	assert(element.Text == "Payback Town", "updateAll sets EN text")
	assert(element2.Text == "Merge energy: 5 / 5", "updateAll sets EN text with args")
end
