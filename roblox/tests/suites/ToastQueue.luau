--!strict
-- Suite: ToastQueue module tests
local ToastQueue = require("../../ReplicatedStorage/Payback/GameLogic/ToastQueue")

return function()
	-- New queue: empty
	local queue = ToastQueue.new(3)
	assert(queue:count() == 0, "new queue is empty")
	assert(queue:next() == nil, "next on empty queue returns nil")

	-- Add toast
	local id = queue:add("Welcome!", 4, 1)
	assert(id ~= nil, "add returns id")
	assert(queue:count() == 1, "one toast in queue")

	-- Get next toast (highest priority)
	local toast = queue:next()
	assert(toast ~= nil, "next returns toast")
	assert(toast.id == id, "next returns the added toast")
	assert(toast.text == "Welcome!", "toast text correct")
	assert(toast.duration == 4, "toast duration correct")
	assert(toast.priority == 1, "toast priority correct")

	-- Add more toasts, test priority ordering
	queue:add("Low priority", 4, 0)
	queue:add("High priority", 4, 10)
	queue:add("Medium priority", 4, 5)

	local nextToast = queue:next()
	assert(nextToast ~= nil, "next returns highest priority")
	assert(nextToast.text == "High priority", "highest priority first")
	assert(nextToast.priority == 10, "priority 10")

	-- Remove toast added right before removal (id captured just now)
	local id2 = queue:add("temp removal test", 4, 1)
	assert(queue:remove(id2) == true, "remove returns true for existing toast")
	assert(queue:remove(id2) == false, "remove returns false for already removed")
	local c = queue:count()
	assert(c == 2, "two toasts remain after maxToasts evictions + removal, got " .. tostring(c))

	-- Clear queue
	queue:clear()
	assert(queue:count() == 0, "clear empties queue")
	assert(queue:next() == nil, "next on empty after clear")

	-- Max toasts enforcement
	local smallQueue = ToastQueue.new(2)
	smallQueue:add("first", 4, 1)
	smallQueue:add("second", 4, 2)
	smallQueue:add("third", 4, 3)
	assert(smallQueue:count() == 2, "max 2 toasts enforced")

	-- Expiry: toast with short duration expires
	local expiringQueue = ToastQueue.new(5)
	expiringQueue:add("short", 0.1, 1) -- 0.1 second duration
	-- Simulate time passing by using currentTime parameter
	local toast = expiringQueue:next(os.time() + 1) -- 1 second later
	assert(toast == nil, "expired toast not returned")
	assert(expiringQueue:count(os.time() + 1) == 0, "expired toast not counted")

	-- Deduplication: same text within 2 seconds returns existing id
	local dedupQueue = ToastQueue.new(5)
	local id1 = dedupQueue:add("duplicate test", 10, 1)
	local id2 = dedupQueue:add("duplicate test", 10, 1)
	assert(id1 == id2, "deduplication returns same id")
	assert(dedupQueue:count() == 1, "only one toast stored")
end
