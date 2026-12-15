--!strict
-- The Featured Beasts shop: one beast per Featured product's rarity, the same
-- for everyone, changing at midnight UTC. Seeded from the day number, so the
-- server and every client agree without sending the list. A Featured product
-- always sells this specific beast (no mutation): not a random item.

local Units = require(script.Parent.Config.Units)

local Featured = {}

Featured.DAY_SECONDS = 86400

function Featured.DayNumber(now: number): number
	return now // Featured.DAY_SECONDS
end

-- When the given day's selection ends (os.time() seconds).
function Featured.EndsAt(day: number): number
	return (day + 1) * Featured.DAY_SECONDS
end

-- The featured unit id for a rarity on a day, or nil if the rarity has no units.
function Featured.UnitFor(rarity: string, day: number): string?
	local pool = (Units.ByRarity :: any)[rarity]
	if pool == nil or #pool == 0 then
		return nil
	end
	local seed = day * 7919
	for index = 1, #rarity do
		seed += string.byte(rarity, index) * index
	end
	local rng = Random.new(seed)
	return pool[rng:NextInteger(1, #pool)].Id
end

return Featured
