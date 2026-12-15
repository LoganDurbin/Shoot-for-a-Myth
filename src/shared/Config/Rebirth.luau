--!strict
-- Rebirth: give up cash, upgrade levels and the starting spot for permanent
-- bonuses. Units, the plot, the Index, cosmetics, eggs and Robux items are
-- kept. Draft numbers (*tune*).

local Rebirth = {}

Rebirth.BASE_COST = 50000000 -- cash needed for the first rebirth
Rebirth.COST_GROWTH = 3 -- each rebirth costs this much more than the last
Rebirth.INCOME_PER_REBIRTH = 0.5 -- +50% plot income per rebirth
Rebirth.LUCK_PER_REBIRTH = 0.1 -- +10% Roll Luck per rebirth
Rebirth.FIRST_REWARD = "RebornTrail" -- cosmetic id (Config/Cosmetics), on the first rebirth

-- Cash needed for the next rebirth after `count` rebirths.
function Rebirth.Cost(count: number): number
	return Rebirth.BASE_COST * Rebirth.COST_GROWTH ^ count
end

function Rebirth.IncomeMultiplier(count: number?): number
	return 1 + (count or 0) * Rebirth.INCOME_PER_REBIRTH
end

function Rebirth.LuckMultiplier(count: number?): number
	return 1 + (count or 0) * Rebirth.LUCK_PER_REBIRTH
end

return Rebirth
