--!strict
-- Turns config weights into percentages. Shared so the odds shown to players
-- are computed by the same code the server rolls with.
--
-- Luck multiplies each tier's weight by luck^(tierIndex - 1), so it shifts
-- odds toward higher tiers. luck = 1 leaves the configured odds unchanged.

local Eggs = require(script.Parent.Config.Eggs)
local Mutations = require(script.Parent.Config.Mutations)
local Rarities = require(script.Parent.Config.Rarities)
local Spots = require(script.Parent.Config.Spots)

export type Entry<T> = { Id: T, Chance: number } -- Chance is 0..1, entries sum to 1

local Odds = {}

local function build<T>(order: { T }, weightOf: (T) -> number, luck: number): { Entry<T> }
	local entries: { Entry<T> } = {}
	local total = 0
	for index, id in order do
		local weight = weightOf(id) * luck ^ (index - 1)
		if weight > 0 then
			table.insert(entries, { Id = id, Chance = weight })
			total += weight
		end
	end
	assert(total > 0, "No positive weights")
	for _, entry in entries do
		entry.Chance /= total
	end
	return entries
end

local rarityIndex: { [Rarities.RarityId]: number } = {}
for index, id in Rarities.Order do
	rarityIndex[id] = index
end

-- A spot's odds, with its stage's rules (Spots.HighTierMultiplier and
-- Spots.DroppedTiers) applied before luck.
function Odds.rarity(spot: Spots.SpotInfo, luck: number?): { Entry<Rarities.RarityId> }
	local dropped = Spots.DroppedTiers(spot.Stage)
	local high = Spots.HighTierMultiplier(spot.Stage)
	return build(Rarities.Order, function(id)
		if rarityIndex[id] <= dropped then
			return 0
		end
		local weight = spot.RarityWeights[id] or 0
		return if Spots.HighTiers[id] then weight * high else weight
	end, luck or 1)
end

function Odds.egg(egg: Eggs.EggInfo, luck: number?): { Entry<Rarities.RarityId> }
	return build(Rarities.Order, function(id)
		return egg.RarityWeights[id] or 0
	end, luck or 1)
end

function Odds.mutation(luck: number?): { Entry<Mutations.MutationId> }
	return build(Mutations.Order, function(id)
		return Mutations.Info[id].Weight
	end, luck or 1)
end

return Odds
