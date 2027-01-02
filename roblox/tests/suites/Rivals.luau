--!strict
-- Suite: Rivals module tests (matchmaking, steal computation)
local Rivals = require("../../ReplicatedStorage/Payback/GameLogic/Rivals")
local EconomyConfig = require("../../ReplicatedStorage/Payback/Config/EconomyConfig")

return function()
	local rivals = EconomyConfig.rivals

	-- selectRivals: returns up to maxResults, closest by rating first
	local selected = Rivals.selectRivals(rivals, 40, 10, 2)
	assert(#selected <= 2, "selectRivals returns at most maxResults")
	assert(#selected >= 1, "selectRivals returns at least 1 rival")

	-- selectRivals with player rating 40: hazel (40, dist 0) and juniper (34, dist 6) should be in range
	local hazelFound = false
	local juniperFound = false
	for _, r in ipairs(selected) do
		if r.id == "hazel" then
			hazelFound = true
		end
		if r.id == "juniper" then
			juniperFound = true
		end
	end
	assert(hazelFound == true, "hazel (rating 40, dist 0) selected for player rating 40")

	-- getRivalById
	local hazel = Rivals.getRivalById(rivals, "hazel")
	assert(hazel ~= nil, "getRivalById hazel found")
	assert(hazel.name == "Hazel's Hollow", "hazel name correct")

	local nonexistent = Rivals.getRivalById(rivals, "nonexistent")
	assert(nonexistent == nil, "getRivalById nonexistent returns nil")

	-- computeSteal: always clamped 1-20
	local stolen = Rivals.computeSteal(40, 40, 0)
	assert(stolen >= 1 and stolen <= 20, "steal clamped 1-20")

	-- computeSteal with extreme rating still clamped
	local stolen2 = Rivals.computeSteal(99999, 0, 1)
	assert(stolen2 >= 1 and stolen2 <= 20, "extreme rating steal clamped")

	-- computeRetaliation: clamped 1-20
	local ret = Rivals.computeRetaliation(100, 0.50)
	assert(ret >= 1 and ret <= 20, "retaliation clamped 1-20")

	local ret2 = Rivals.computeRetaliation(1, 0.30)
	assert(ret2 >= 1 and ret2 <= 20, "small retaliation clamped to at least 1")
end
