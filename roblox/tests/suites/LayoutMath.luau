--!strict
-- Suite: LayoutMath module tests (viewport-aware cell sizing)
local LayoutMath = require("../../ReplicatedStorage/Payback/GameLogic/LayoutMath")

return function()
	-- Minimum touch target is 48px equivalent
	local MIN_TARGET = 48

	-- Phone portrait 360x800
	local result = LayoutMath.computeCellSize(360, 800)
	assert(result.cellSize >= MIN_TARGET, "phone 360x800: cell size >= 48px, got " .. result.cellSize)
	assert(result.cellSize > 0, "phone 360x800: positive cell size")
	assert(result.boardWidth <= 360, "phone 360x800: board fits width")
	assert(result.boardHeight <= 800 * 0.6, "phone 360x800: board fits height allocation")

	-- Phone portrait 390x844
	result = LayoutMath.computeCellSize(390, 844)
	assert(result.cellSize >= MIN_TARGET, "phone 390x844: cell size >= 48px, got " .. result.cellSize)

	-- Tablet 768x1024
	result = LayoutMath.computeCellSize(768, 1024)
	assert(result.cellSize >= MIN_TARGET, "tablet 768x1024: cell size >= 48px")
	assert(result.cellSize > 48, "tablet: larger cell size on tablet")

	-- Desktop 1920x1080
	result = LayoutMath.computeCellSize(1920, 1080)
	assert(result.cellSize >= MIN_TARGET, "desktop 1920x1080: cell size >= 48px")
	assert(result.cellSize > 48, "desktop: larger cell size on desktop")

	-- Safe area insets reduce available space but cell size stays >= 48
	result = LayoutMath.computeCellSize(360, 800, { left = 40, top = 60, right = 40, bottom = 60 })
	assert(
		result.cellSize >= MIN_TARGET,
		"with safe area insets: cell size >= 48px, got " .. result.cellSize
	)

	-- fitsViewport: small viewport should still fit (with minimum target)
	assert(LayoutMath.fitsViewport(360, 800) == true, "360x800 fits viewport")
	assert(LayoutMath.fitsViewport(1920, 1080) == true, "1920x1080 fits viewport")

	-- Board position is centered
	local pos =
		LayoutMath.computeBoardPosition(360, 800, 48, { left = 0, top = 0, right = 0, bottom = 0 })
	assert(pos.x >= 0, "board x >= 0")
	assert(pos.y >= 0, "board y >= 0")
	assert(pos.x + 48 * 4 <= 360, "board fits width from position")
	assert(pos.y + 48 * 5 <= 800 * 0.6, "board fits within board area (60% of viewport height)")

	-- Very small viewport: cell size still at minimum 48 (may overflow)
	result = LayoutMath.computeCellSize(100, 100)
	assert(result.cellSize == MIN_TARGET, "tiny viewport: cell size clamped to minimum")
end
