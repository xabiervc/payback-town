--!strict
-- Payback Town ToastQueue - message queue for transient toasts
-- Pure Luau: no Roblox services. Testable in Lune.
--
-- Manages a queue of toast messages with display duration. Supports
-- prioritization, deduplication, and automatic expiry.

local ToastQueue = {}
ToastQueue.__index = ToastQueue

export type Toast = {
	id: string,
	text: string,
	duration: number, -- seconds
	priority: number, -- higher = shown sooner
	ts: number, -- timestamp
}

export type ToastQueue = {
	toasts: { Toast },
	maxToasts: number,
	_idCounter: number,
}

-- Create a new ToastQueue.
function ToastQueue.new(maxToasts: number?): ToastQueue
	local self = setmetatable({}, ToastQueue)
	self.toasts = {}
	self.maxToasts = maxToasts or 5
	self._idCounter = 0
	return self
end

-- Add a toast to the queue. Returns the toast id.
function ToastQueue:add(text: string, duration: number?, priority: number?): string
	self._idCounter += 1
	local id = string.format("toast-%d-%d", os.time(), self._idCounter)
	local toast: Toast = {
		id = id,
		text = text,
		duration = duration or 4,
		priority = priority or 0,
		ts = os.time(),
	}

	-- Deduplicate: don't add same text within 2 seconds
	for _, existing in ipairs(self.toasts) do
		if existing.text == text and (toast.ts - existing.ts) < 2 then
			return existing.id
		end
	end

	-- Enforce max toasts: remove lowest priority oldest
	if #self.toasts >= self.maxToasts then
		table.remove(self.toasts, 1)
	end

	table.insert(self.toasts, toast)
	return id
end

-- Get the next toast to display (highest priority, oldest first).
-- Removes expired toasts based on currentTime.
function ToastQueue:next(currentTime: number?): Toast?
	local now = currentTime or os.time()

	-- Remove expired toasts
	local validToasts = {}
	for _, toast in ipairs(self.toasts) do
		if now - toast.ts < toast.duration then
			table.insert(validToasts, toast)
		end
	end
	self.toasts = validToasts

	if #self.toasts == 0 then
		return nil
	end

	-- Sort by priority (desc), then by timestamp (asc)
	table.sort(self.toasts, function(a, b)
		if a.priority ~= b.priority then
			return a.priority > b.priority
		end
		return a.ts < b.ts
	end)

	return self.toasts[1]
end

-- Remove a toast by id.
function ToastQueue:remove(id: string): boolean
	for i, toast in ipairs(self.toasts) do
		if toast.id == id then
			table.remove(self.toasts, i)
			return true
		end
	end
	return false
end

-- Get the number of pending toasts.
function ToastQueue:count(currentTime: number?): number
	local now = currentTime or os.time()
	local count = 0
	for _, toast in ipairs(self.toasts) do
		if now - toast.ts < toast.duration then
			count += 1
		end
	end
	return count
end

-- Clear all toasts.
function ToastQueue:clear()
	self.toasts = {}
end

return ToastQueue
