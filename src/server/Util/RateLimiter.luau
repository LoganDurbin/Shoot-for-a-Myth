--!strict
-- Per-player token bucket. Each player starts with `capacity` tokens and
-- regains `refillPerSecond` tokens per second, up to `capacity`. A request
-- costs one token; with no token left it is refused.

local RateLimiter = {}
RateLimiter.__index = RateLimiter

type Bucket = { tokens: number, updatedAt: number }

export type RateLimiter = typeof(setmetatable(
	{} :: { capacity: number, refillPerSecond: number, buckets: { [Player]: Bucket } },
	RateLimiter
))

function RateLimiter.new(capacity: number, refillPerSecond: number): RateLimiter
	assert(capacity >= 1, "capacity must be at least 1")
	assert(refillPerSecond > 0, "refillPerSecond must be positive")
	return setmetatable({
		capacity = capacity,
		refillPerSecond = refillPerSecond,
		buckets = {},
	}, RateLimiter)
end

function RateLimiter.Allow(self: RateLimiter, player: Player): boolean
	local now = os.clock()
	local bucket = self.buckets[player]
	if bucket == nil then
		bucket = { tokens = self.capacity, updatedAt = now }
		self.buckets[player] = bucket
	else
		local refilled = bucket.tokens + (now - bucket.updatedAt) * self.refillPerSecond
		bucket.tokens = math.min(self.capacity, refilled)
		bucket.updatedAt = now
	end

	if bucket.tokens < 1 then
		return false
	end
	bucket.tokens -= 1
	return true
end

function RateLimiter.Remove(self: RateLimiter, player: Player)
	self.buckets[player] = nil
end

return RateLimiter
