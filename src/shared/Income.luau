--!strict
-- Plot income math, shared so the server decides and the client can show the
-- same numbers. Income is never ticked: the server keeps a banked amount and
-- the time it was banked, and works out what has accrued since from the
-- placed units' rate. Bank before changing which units are placed.

local Config = script.Parent.Config
local Mutations = require(Config.Mutations)
local Rarities = require(Config.Rarities)
local Units = require(Config.Units)
local Upgrades = require(Config.Upgrades)

export type UnitRecord = { Id: string, Mutation: string }

export type IncomeState = {
	Units: { [string]: UnitRecord },
	Placed: { [string]: string },
	IncomeBanked: number,
	IncomeSince: number,
	Upgrades: Upgrades.Levels?, -- Income and Offline Cap levels
}

local Income = {}

-- Cash per second earned by one unit, or 0 for an unknown id.
function Income.UnitRate(unit: UnitRecord): number
	local info = Units.ById[unit.Id]
	if info == nil then
		return 0
	end
	local mutation = (Mutations.Info :: any)[unit.Mutation]
	local multiplier = if mutation then mutation.IncomeMultiplier else 1
	return Rarities.Info[info.Rarity].IncomePerSecond * multiplier
end

-- Cash per second earned by every placed unit together, with upgrades.
function Income.Rate(state: IncomeState): number
	local total = 0
	for _, uid in state.Placed do
		local unit = state.Units[uid]
		if unit then
			total += Income.UnitRate(unit)
		end
	end
	return total * Upgrades.IncomeMultiplier(state.Upgrades)
end

-- Uncollected income at time `now` (os.time()), including the banked amount.
function Income.Pending(state: IncomeState, now: number): number
	if state.IncomeSince <= 0 then
		return state.IncomeBanked
	end
	local elapsed = math.clamp(now - state.IncomeSince, 0, Upgrades.IncomeCapSeconds(state.Upgrades))
	return state.IncomeBanked + Income.Rate(state) * elapsed
end

return Income
