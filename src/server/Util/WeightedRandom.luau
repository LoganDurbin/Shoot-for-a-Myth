--!strict
-- Picks from entries whose Chance values sum to 1 (as produced by shared Odds).

local WeightedRandom = {}

function WeightedRandom.pick<T>(rng: Random, entries: { { Id: T, Chance: number } }): T
	assert(#entries > 0, "No entries to pick from")
	local roll = rng:NextNumber()
	local cumulative = 0
	for _, entry in entries do
		cumulative += entry.Chance
		if roll < cumulative then
			return entry.Id
		end
	end
	-- Floating-point rounding can leave the sum fractionally below 1.
	return entries[#entries].Id
end

return WeightedRandom
