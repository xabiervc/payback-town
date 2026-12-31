--!strict
-- Pure session lock: acquire/release via UpdateAsync compare-and-merge with
-- TTL-based expiry. Injectables: store (any object implementing GetAsync/
-- SetAsync/UpdateAsync/RemoveAsync) and clock ({ now: () -> number }).
-- No Roblox services: fully testable in Lune with a fake store and clock.

local SessionLock = {}
SessionLock.__index = SessionLock

export type Store = {
	GetAsync: (store: Store, key: string) -> any?,
	SetAsync: (store: Store, key: string, value: any) -> boolean,
	UpdateAsync: (store: Store, key: string, updateFn: (any?) -> any?) -> any?,
	RemoveAsync: (store: Store, key: string) -> boolean,
}

export type Clock = {
	now: (clock: Clock) -> number,
}

local LOCK_TTL_SECONDS: number = 30
local LOCK_KEY_PREFIX: string = "lock_"

function SessionLock.new(store: Store, clock: Clock): SessionLock
	local self = setmetatable({}, SessionLock)
	self._store = store
	self._clock = clock
	return self
end

-- Atomically acquire the session lock for playerId. Returns true only when this
-- server set the expiry (empty lock or expired lock). A lock held by another
-- server (expiry in the future) is left untouched and the acquire fails.
function SessionLock:acquire(playerId: string): boolean
	local lockKey = LOCK_KEY_PREFIX .. playerId
	local now: number = self._clock.now(self._clock)
	local acquired = false
	self._store:UpdateAsync(lockKey, function(current)
		if current == nil then
			acquired = true
			return now + LOCK_TTL_SECONDS
		end
		if type(current) == "number" and current <= now then
			-- Lock expired: re-acquire.
			acquired = true
			return now + LOCK_TTL_SECONDS
		end
		-- Lock still held by another server: do not overwrite.
		acquired = false
		return current
	end)
	return acquired
end

-- Release the session lock for playerId. Best-effort: failure to remove is
-- reported false; the lock expires on its own after LOCK_TTL_SECONDS anyway.
function SessionLock:release(playerId: string): boolean
	local ok: boolean, _ = pcall(function()
		return self._store:RemoveAsync(LOCK_KEY_PREFIX .. playerId)
	end)
	return ok
end

-- Whether the lock is currently held (expiry in the future).
function SessionLock:held(playerId: string): boolean
	local current = self._store:GetAsync(LOCK_KEY_PREFIX .. playerId)
	if type(current) ~= "number" then
		return false
	end
	return current > self._clock.now(self._clock)
end

return SessionLock
