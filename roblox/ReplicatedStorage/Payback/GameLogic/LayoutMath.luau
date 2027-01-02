--!strict
-- Payback Town LayoutMath - viewport-aware cell sizing and safe-area insets
-- Pure Luau: no Roblox services. Testable in Lune.
--
-- Computes cell sizes for the 4x5 merge board based on viewport dimensions
-- and safe-area insets, ensuring touch targets >= 48px equivalent on all devices.

local LayoutMath = {}

-- Board dimensions.
local BOARD_COLS = 4
local BOARD_ROWS = 5

-- Minimum touch target size in pixels (48px equivalent on standard density).
local MIN_TOUCH_TARGET = 48

-- Compute the cell size for a board that fits within the available area,
-- respecting safe-area insets and minimum touch target size.
-- Returns cellSize (square) and the board area used.
function LayoutMath.computeCellSize(
	viewportWidth: number,
	viewportHeight: number,
	safeAreaInsets: {
		left: number?,
		top: number?,
		right: number?,
		bottom: number?,
	}?
): { cellSize: number, boardWidth: number, boardHeight: number }
	local insets = safeAreaInsets or { left = 0, top = 0, right = 0, bottom = 0 }
	local left = insets.left or 0
	local top = insets.top or 0
	local right = insets.right or 0
	local bottom = insets.bottom or 0

	local availableWidth = viewportWidth - left - right
	local availableHeight = viewportHeight - top - bottom

	-- Reserve space for HUD (top) and buttons (bottom) - roughly 40% of height
	local boardAvailableHeight = availableHeight * 0.6
	local boardAvailableWidth = availableWidth

	-- Cell size constrained by both dimensions
	local cellSizeByWidth = boardAvailableWidth / BOARD_COLS
	local cellSizeByHeight = boardAvailableHeight / BOARD_ROWS
	local cellSize = math.min(cellSizeByWidth, cellSizeByHeight)

	-- Enforce minimum touch target
	if cellSize < MIN_TOUCH_TARGET then
		cellSize = MIN_TOUCH_TARGET
	end

	local boardWidth = cellSize * BOARD_COLS
	local boardHeight = cellSize * BOARD_ROWS

	return {
		cellSize = cellSize,
		boardWidth = boardWidth,
		boardHeight = boardHeight,
	}
end

-- Check if a viewport size can fit the board with minimum touch targets.
function LayoutMath.fitsViewport(viewportWidth: number, viewportHeight: number): boolean
	local result = LayoutMath.computeCellSize(viewportWidth, viewportHeight)
	return result.cellSize >= MIN_TOUCH_TARGET
end

-- Get recommended board position (centered in safe area).
function LayoutMath.computeBoardPosition(
	viewportWidth: number,
	viewportHeight: number,
	cellSize: number,
	safeAreaInsets: {
		left: number?,
		top: number?,
		right: number?,
		bottom: number?,
	}?
): { x: number, y: number }
	local insets = safeAreaInsets or { left = 0, top = 0, right = 0, bottom = 0 }
	local left = insets.left or 0
	local top = insets.top or 0

	local boardWidth = cellSize * BOARD_COLS
	local boardHeight = cellSize * BOARD_ROWS

	local availableWidth = viewportWidth - left - (insets.right or 0)
	local availableHeight = viewportHeight - top - (insets.bottom or 0)

	-- Board area is 60% of viewport height, starting from top safe area
	local boardAreaHeight = availableHeight * 0.6

	local x = left + (availableWidth - boardWidth) / 2
	local y = top + (boardAreaHeight - boardHeight) / 2

	return { x = x, y = y }
end

return LayoutMath
