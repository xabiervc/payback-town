--!strict
-- Suite: Inbox module tests (idempotent actions, dedup, cap)
local Inbox = require("../../ReplicatedStorage/Payback/GameLogic/Inbox")

return function()
	-- new: empty inbox
	local inbox = Inbox.new(3)
	assert(Inbox.pendingCount(inbox) == 0, "new inbox has 0 pending")
	assert(Inbox.processedCount(inbox) == 0, "new inbox has 0 processed")

	-- addAction: basic add
	local action1 = { id = "a1", type = "payback", payload = { amount = 10 }, ts = 1000 }
	local result = Inbox.addAction(inbox, action1)
	assert(result == true, "first add succeeds")
	assert(Inbox.pendingCount(inbox) == 1, "one pending after add")

	-- addAction: dedup (same ID)
	local result2 =
		Inbox.addAction(inbox, { id = "a1", type = "payback", payload = { amount = 20 }, ts = 2000 })
	assert(result2 == false, "duplicate ID rejected")
	assert(Inbox.pendingCount(inbox) == 1, "still 1 pending after duplicate add")

	-- addAction: different IDs
	local action3 = { id = "a3", type = "retaliation", payload = { amount = 5 }, ts = 3000 }
	local result3 = Inbox.addAction(inbox, action3)
	assert(result3 == true, "second distinct add succeeds")
	assert(Inbox.pendingCount(inbox) == 2, "two pending after two adds")

	-- getUnprocessedActions
	local pending = Inbox.getUnprocessedActions(inbox)
	assert(#pending == 2, "two unprocessed actions")

	-- markProcessed
	Inbox.markProcessed(inbox, "a1")
	assert(Inbox.isActionProcessed(inbox, "a1") == true, "a1 marked processed")
	assert(Inbox.pendingCount(inbox) == 1, "one pending after marking a1 processed")
	assert(Inbox.processedCount(inbox) == 1, "one processed")

	-- isActionPending: a1 is still in actions list but processed
	assert(Inbox.isActionPending(inbox, "a1") == true, "a1 still pending in actions list")
	assert(Inbox.isActionProcessed(inbox, "a1") == true, "a1 also marked processed")

	-- addAction after processing: same ID should be rejected (already processed)
	local result4 =
		Inbox.addAction(inbox, { id = "a1", type = "payback", payload = { amount = 99 }, ts = 4000 })
	assert(result4 == false, "re-add of processed ID rejected")

	-- Cap: evict oldest when full
	local smallInbox = Inbox.new(2)
	Inbox.addAction(smallInbox, { id = "old1", type = "payback", payload = {}, ts = 1 })
	Inbox.addAction(smallInbox, { id = "old2", type = "payback", payload = {}, ts = 2 })
	assert(Inbox.pendingCount(smallInbox) == 2, "inbox at capacity (2)")
	Inbox.addAction(smallInbox, { id = "new3", type = "payback", payload = {}, ts = 3 })
	assert(Inbox.pendingCount(smallInbox) == 2, "still at capacity after eviction")
	-- old1 should be evicted
	local pending3 = Inbox.getUnprocessedActions(smallInbox)
	local ids = {}
	for _, a in ipairs(pending3) do
		table.insert(ids, a.id)
	end
	local foundOld1 = false
	local foundNew3 = false
	for _, id in ipairs(ids) do
		if id == "old1" then
			foundOld1 = true
		end
		if id == "new3" then
			foundNew3 = true
		end
	end
	assert(foundOld1 == false, "oldest action evicted when at capacity")
	assert(foundNew3 == true, "newest action present after eviction")
end
