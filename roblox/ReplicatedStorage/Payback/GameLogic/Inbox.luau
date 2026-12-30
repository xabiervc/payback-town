--!strict
-- Pure logic: inbox management for async payback actions.
-- Idempotent actions (UUID-deduplicated) are appended to a player's inbox.
-- Actions are applied when the player joins or next saves, with dedup on
-- processed action IDs. Capped inbox size with oldest-entry eviction.
-- No Roblox services: testable in Lune.

local Inbox = {}

type InboxAction = {
	id: string, -- UUID, unique per action
	type: string, -- "payback", "retaliation", etc.
	payload: any, -- action-specific data
	ts: number, -- timestamp
}

type InboxData = {
	actions: { InboxAction }, -- pending actions
	processedIds: { string }, -- IDs of already-applied actions
	maxSize: number, -- max inbox size (oldest evicted when full)
}

-- Create a new empty inbox.
function Inbox.new(maxSize: number?): InboxData
	return {
		actions = {},
		processedIds = {},
		maxSize = maxSize or 50,
	}
end

-- Add an action to the inbox. Idempotent: if the action ID already exists
-- (either as a pending action or a processed ID), the add is a no-op.
-- Returns true if the action was added, false if it was a duplicate.
-- Evicts the oldest pending action if the inbox is full.
function Inbox.addAction(inbox: InboxData, action: InboxAction): boolean
	-- Dedup: skip if already pending or already processed
	if Inbox.isActionProcessed(inbox, action.id) then
		return false
	end
	for _, existing in ipairs(inbox.actions) do
		if existing.id == action.id then
			return false
		end
	end

	-- Evict oldest if at capacity
	while #inbox.actions >= inbox.maxSize do
		table.remove(inbox.actions, 1)
	end

	table.insert(inbox.actions, action)
	return true
end

-- Get all unprocessed (pending) actions.
function Inbox.getUnprocessedActions(inbox: InboxData): { InboxAction }
	local pending: { InboxAction } = {}
	for _, action in ipairs(inbox.actions) do
		if not Inbox.isActionProcessed(inbox, action.id) then
			table.insert(pending, action)
		end
	end
	return pending
end

-- Mark an action ID as processed.
function Inbox.markProcessed(inbox: InboxData, actionId: string)
	-- Avoid duplicates in processedIds
	for _, id in ipairs(inbox.processedIds) do
		if id == actionId then
			return
		end
	end
	table.insert(inbox.processedIds, actionId)
end

-- Check whether an action ID has been processed.
function Inbox.isActionProcessed(inbox: InboxData, actionId: string): boolean
	for _, id in ipairs(inbox.processedIds) do
		if id == actionId then
			return true
		end
	end
	return false
end

-- Check whether an action ID exists as a pending action.
function Inbox.isActionPending(inbox: InboxData, actionId: string): boolean
	for _, action in ipairs(inbox.actions) do
		if action.id == actionId then
			return true
		end
	end
	return false
end

-- Get the count of pending (unprocessed) actions.
function Inbox.pendingCount(inbox: InboxData): number
	return #Inbox.getUnprocessedActions(inbox)
end

-- Get the count of processed actions.
function Inbox.processedCount(inbox: InboxData): number
	return #inbox.processedIds
end

return Inbox
