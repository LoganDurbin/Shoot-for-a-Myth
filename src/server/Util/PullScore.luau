--!strict
-- The Rarest Pull score of a unit, as one integer for the leaderboard's
-- ordered data store: rarity first, then the unit's index (its place in
-- Units.List), and the mutation only between pulls of the same unit. A higher
-- rarity or index always wins, whatever the mutation. Decoded back into words
-- for the boards.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local DataTemplate = require(ServerScriptService.Config.DataTemplate)
local Mutations = require(ReplicatedStorage.Shared.Config.Mutations)
local Rarities = require(ReplicatedStorage.Shared.Config.Rarities)
local Units = require(ReplicatedStorage.Shared.Config.Units)

local RARITY_STEP = 100000
local UNIT_STEP = 10 -- room for the mutation rank below it

local PullScore = {}

function PullScore.Of(unitId: string, mutation: string): number
	local unit = Units.ById[unitId]
	if unit == nil then
		return 0
	end
	local rarity = table.find(Rarities.Order, unit.Rarity) or 0
	local mutationRank = table.find(Mutations.Order, mutation :: any) or 1
	local unitRank = table.find(Units.List, unit) or 0
	return rarity * RARITY_STEP + unitRank * UNIT_STEP + mutationRank
end

-- The best pull on record: the saved stat, or a unit still owned (for
-- players from before the stat existed).
function PullScore.Best(data: DataTemplate.Data): number
	local best = data.Stats.BestPull
	for _, unit in data.Units do
		best = math.max(best, PullScore.Of(unit.Id, unit.Mutation))
	end
	return best
end

-- "Rainbow Minotaur (Mythic)", or nil for an unknown score.
function PullScore.Describe(score: number): string?
	local rarity = Rarities.Order[score // RARITY_STEP]
	local unit = Units.List[(score % RARITY_STEP) // UNIT_STEP]
	local mutation = Mutations.Order[score % UNIT_STEP]
	if rarity == nil or mutation == nil or unit == nil then
		return nil
	end
	local prefix = if mutation == "None" then "" else Mutations.Info[mutation].Name .. " "
	return `{prefix}{unit.Name} ({Rarities.Info[rarity].Name})`
end

return PullScore
