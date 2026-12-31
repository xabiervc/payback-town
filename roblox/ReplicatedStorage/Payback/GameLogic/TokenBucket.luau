--!strict
-- Pure token-bucket rate limiter with an injectable clock.
-- Each bucket tracks its own token count and last-consumed time; tokens
-- refill continuously at refillRate tokens per second up to capacity.
-- Consuming more tokens than available returns false (rejected).
-- No Roblox services: fully testable in Lune with an injected clock.

local TokenBucket = {}
TokenBucket.__index = TokenBucket

export type TokenBucket = {
	capacity: number,
	refillRate: number, -- tokens per second
	_clock: { now: () -> number },
	_tokens: number,
	_lastConsumed: number,
}

-- Create a new bucket with capacity tokens initially full.
function TokenBucket.new(
	capacity: number,
	refillRate: number,
	clock: { now: () -> number }
): TokenBucket
	local self = setmetatable({}, TokenBucket)
	self.capacity = capacity
	self.refillRate = refillRate
	self._clock = clock
	self._tokens = capacity
	self._lastConsumed = clock.now(clock)
	return self
end

-- Try to consume `tokens` tokens. Returns true on success, false if there are
-- not enough tokens remaining after refilling.
function TokenBucket:consume(tokens: number): boolean
	if tokens <= 0 then
		return true
	end
	local now = self._clock.now(self._clock)
	-- Refill: elapsed time * refillRate, capped at capacity.
	local elapsed = now - self._lastConsumed
	self._tokens = math.min(self.capacity, self._tokens + elapsed * self.refillRate)
	self._lastConsumed = now

	if self._tokens >= tokens then
		self._tokens -= tokens
		return true
	end
	return false
end

-- How many tokens are currently available (refilled to now).
function TokenBucket:available(): number
	local now = self._clock.now(self._clock)
	local elapsed = now - self._lastConsumed
	return math.min(self.capacity, self._tokens + elapsed * self.refillRate)
end

-- Reset the bucket to full (for tests).
function TokenBucket:reset()
	self._tokens = self.capacity
	self._lastConsumed = self._clock.now(self._clock)
end

return TokenBucket
