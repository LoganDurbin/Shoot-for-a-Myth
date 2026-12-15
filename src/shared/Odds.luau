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

function Odds.rarity(spot: Spots.SpotInfo, luck: number?): { Entry<Rarities.RarityId> }
	return build(Rarities.Order, function(id)
		return spot.RarityWeights[id] or 0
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
