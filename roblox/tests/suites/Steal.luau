--!strict
-- Suite: Steal module tests (clamped 1-20)
local Steal = require("../../ReplicatedStorage/Payback/GameLogic/Steal")

return function()
	local stolen = Steal.compute(30, 40, 0)
	assert(stolen == 20, "steal clamped to 20")

	stolen = Steal.compute(1, 1, 0)
	assert(stolen == 1, "steal clamped to 1")

	stolen = Steal.compute(5, 10, 1)
	assert(stolen >= 1 and stolen <= 20, "steal within bounds with pet bonus")
end
