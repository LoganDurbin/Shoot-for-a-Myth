--!strict
-- The Index: every unit in every mutation the player has ever obtained (kept
-- even if the unit is sold). Completing sets gives permanent bonuses, applied
-- automatically: every unit of one rarity (in any mutation) adds
-- RARITY_SET_INCOME to plot income; every unit in one of SET_MUTATIONS adds
-- MUTATION_SET_LUCK to Mutation Luck. The whole Index unlocks FULL_REWARD.
-- Shared, so the server and the menus count the same way.

local Config = script.Parent.Config
local Mutations = require(Config.Mutations)
local Rarities = require(Config.Rarities)
local Units = require(Config.Units)

export type Found = { [string]: boolean } -- Index.Key to true

local Index = {}

Index.RARITY_SET_INCOME = 0.05 -- +5% plot income per rarity set (*tune*)
Index.MUTATION_SET_LUCK = 0.10 -- +10% Mutation Luck per mutation set (*tune*)
Index.SET_MUTATIONS = { "Gold", "Diamond", "Rainbow" } :: { Mutations.MutationId }
Index.FULL_REWARD = "CollectorBall" -- cosmetic id (Config/Cosmetics)

function Index.Key(unitId: string, mutation: string): string
	return `{unitId}:{mutation}`
end

function Index.Total(): number
	return #Units.List * #Mutations.Order
end

function Index.Count(found: Found): number
	local count = 0
	for _, unit in Units.List do
		for _, mutation in Mutations.Order do
			if found[Index.Key(unit.Id, mutation)] then
				count += 1
			end
		end
	end
	return count
end

-- Found in any mutation.
function Index.HasUnit(found: Found, unitId: string): boolean
	for _, mutation in Mutations.Order do
		if found[Index.Key(unitId, mutation)] then
			return true
		end
	end
	return false
end

-- (units of the rarity found, units of the rarity)
function Index.RarityProgress(found: Found, rarity: Rarities.RarityId): (number, number)
	local pool = Units.ByRarity[rarity] or {}
	local have = 0
	for _, unit in pool do
		if Index.HasUnit(found, unit.Id) then
			have += 1
		end
	end
	return have, #pool
end

-- (units found in the mutation, all units)
function Index.MutationProgress(found: Found, mutation: string): (number, number)
	local have = 0
	for _, unit in Units.List do
		if found[Index.Key(unit.Id, mutation)] then
			have += 1
		end
	end
	return have, #Units.List
end

function Index.RarityComplete(found: Found, rarity: Rarities.RarityId): boolean
	local have, total = Index.RarityProgress(found, rarity)
	return total > 0 and have == total
end

function Index.MutationComplete(found: Found, mutation: string): boolean
	local have, total = Index.MutationProgress(found, mutation)
	return have == total
end

function Index.IsComplete(found: Found): boolean
	return Index.Count(found) == Index.Total()
end

function Index.IncomeMultiplier(found: Found?): number
	if found == nil then
		return 1
	end
	local sets = 0
	for _, rarity in Rarities.Order do
		if Index.RarityComplete(found, rarity) then
			sets += 1
		end
	end
	return 1 + sets * Index.RARITY_SET_INCOME
end

function Index.MutationLuckMultiplier(found: Found?): number
	if found == nil then
		return 1
	end
	local sets = 0
	for _, mutation in Index.SET_MUTATIONS do
		if Index.MutationComplete(found, mutation) then
			sets += 1
		end
	end
	return 1 + sets * Index.MUTATION_SET_LUCK
end

return Index
