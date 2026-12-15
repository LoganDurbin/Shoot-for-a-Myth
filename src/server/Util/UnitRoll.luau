--!strict
-- Rolls a unit (rarity, then a unit of that rarity, then a mutation) and
-- adds it to saved data. Shared by cash-outs and egg hatching so both roll
-- the same way.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local DataTemplate = require(ServerScriptService.Config.DataTemplate)
local IndexRecord = require(ServerScriptService.Util.IndexRecord)
local PullScore = require(ServerScriptService.Util.PullScore)
local WeightedRandom = require(ServerScriptService.Util.WeightedRandom)
local Odds = require(ReplicatedStorage.Shared.Odds)
local Rarities = require(ReplicatedStorage.Shared.Config.Rarities)
local Units = require(ReplicatedStorage.Shared.Config.Units)

export type Rolled = {
	Id: string,
	Rarity: Rarities.RarityId,
	Mutation: string,
}

local UnitRoll = {}

function UnitRoll.Roll(rng: Random, rarityOdds: { Odds.Entry<Rarities.RarityId> }, mutationLuck: number): Rolled
	local rarity = WeightedRandom.pick(rng, rarityOdds)
	local pool = Units.ByRarity[rarity]
	local unit = pool[rng:NextInteger(1, #pool)]
	local mutation = WeightedRandom.pick(rng, Odds.mutation(mutationLuck))
	return { Id = unit.Id, Rarity = rarity, Mutation = mutation }
end

-- For use inside DataService.Mutate. Returns the new unit's uid.
function UnitRoll.Add(data: DataTemplate.Data, rolled: Rolled): string
	local uid = tostring(data.NextUnitUid)
	data.NextUnitUid += 1
	data.Units[uid] = { Id = rolled.Id, Mutation = rolled.Mutation, ObtainedAt = os.time() }
	IndexRecord.Discover(data, rolled.Id, rolled.Mutation, os.time())
	data.Stats.BestPull = math.max(data.Stats.BestPull, PullScore.Of(rolled.Id, rolled.Mutation))
	return uid
end

return UnitRoll
