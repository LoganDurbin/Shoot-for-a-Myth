--!strict
-- Plot income math, shared so the server decides and the client can show the
-- same numbers. Income is never ticked: the server keeps a banked amount and
-- the time it was banked, and works out what has accrued since from the
-- placed units' rate. Bank before changing which units are placed, or
-- anything that changes the rate (upgrades, passes, boosts, Index sets).

local Config = script.Parent.Config
local Mutations = require(Config.Mutations)
local Rarities = require(Config.Rarities)
local Units = require(Config.Units)
local Monetization = require(Config.Monetization)
local Upgrades = require(Config.Upgrades)
local Perks = require(script.Parent.Perks)

export type UnitRecord = { Id: string, Mutation: string }

export type IncomeState = {
	Units: { [string]: UnitRecord },
	Placed: { [string]: string },
	IncomeBanked: number,
	IncomeSince: number,
	Upgrades: Upgrades.Levels?, -- Income and Offline Cap levels
	Robux: Perks.RobuxState?, -- 2x Income pass and the Income boost
	Index: { [string]: boolean }?, -- Index rarity sets
	Rebirths: number?,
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

-- Cash for selling a unit: SELL_SECONDS of its base income (rarity and
-- mutation, without the Income upgrade) (*tune*).
Income.SELL_SECONDS = 60

function Income.SellValue(unit: UnitRecord): number
	return math.floor(Income.UnitRate(unit) * Income.SELL_SECONDS)
end

-- Cash per second earned by every placed unit together, with upgrades and
-- passes (not the Income boost, which only counts while it runs).
function Income.Rate(state: IncomeState): number
	local total = 0
	for _, uid in state.Placed do
		local unit = state.Units[uid]
		if unit then
			total += Income.UnitRate(unit)
		end
	end
	return total * Perks.IncomeMultiplier(state)
end

-- Uncollected income at time `now` (os.time()), including the banked amount.
-- Accrues from IncomeSince for at most the Offline Cap; the Income boost adds
-- its extra only for the part of that time it was running. (Buying a boost
-- banks first, so only the latest boost window can overlap.)
function Income.Pending(state: IncomeState, now: number): number
	local since = state.IncomeSince
	if since <= 0 then
		return state.IncomeBanked
	end
	local stop = math.min(now, since + Upgrades.IncomeCapSeconds(state.Upgrades))
	local elapsed = math.max(stop - since, 0)
	local rate = Income.Rate(state)
	local earned = rate * elapsed
	local boost = Perks.Boost(state, "Income")
	if boost then
		local overlap = math.max(math.min(stop, boost.End) - math.max(since, boost.Start), 0)
		earned += rate * (Monetization.BOOST_INCOME_MULTIPLIER - 1) * overlap
	end
	return state.IncomeBanked + earned
end

return Income
