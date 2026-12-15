--!strict
-- What a player's upgrades, gamepasses, active boosts, Index sets and rebirths
-- add up to, with the server-wide event running at `now`. Shared,
-- so the server decides with the same numbers the menus show. `now` is
-- os.time() on the server, workspace:GetServerTimeNow() on a client.

local Config = script.Parent.Config
local Events = require(script.Parent.Events)
local Index = require(script.Parent.Index)
local Monetization = require(Config.Monetization)
local Rebirth = require(Config.Rebirth)
local Spots = require(Config.Spots)
local ShotRules = require(script.Parent.ShotRules)
local Upgrades = require(Config.Upgrades)

export type BoostWindow = { Start: number, End: number }

export type RobuxState = {
	Passes: { [string]: boolean },
	Boosts: { [string]: BoostWindow },
}

export type State = {
	Upgrades: Upgrades.Levels?,
	Robux: RobuxState?,
	Index: Index.Found?,
	Rebirths: number?,
	StageReached: number?,
}

local Perks = {}

function Perks.HasPass(state: State, key: Monetization.PassKey): boolean
	return state.Robux ~= nil and state.Robux.Passes[key] == true
end

-- The boost's window, or nil if it was never bought.
function Perks.Boost(state: State, key: Monetization.BoostKey): BoostWindow?
	return if state.Robux then state.Robux.Boosts[key] else nil
end

function Perks.BoostActive(state: State, key: Monetization.BoostKey, now: number): boolean
	local window = Perks.Boost(state, key)
	return window ~= nil and now >= window.Start and now < window.End
end

-- (rarity luck, mutation luck): Roll and Mutation Luck upgrades, with the
-- Lucky Shooter pass raising and the Luck boost doubling rarity luck, rebirths and stages reached
-- raising rarity luck and Index mutation sets raising mutation luck.
function Perks.Luck(state: State, now: number): (number, number)
	local rarity, mutation = Upgrades.Luck(state.Upgrades)
	rarity *= Rebirth.LuckMultiplier(state.Rebirths)
	rarity *= Spots.StageLuckMultiplier(state.StageReached)
	mutation *= Index.MutationLuckMultiplier(state.Index)
	if Perks.HasPass(state, "LuckyShooter") then
		rarity *= Monetization.PASS_LUCK_MULTIPLIER
	end
	if Perks.BoostActive(state, "Luck", now) then
		rarity *= Monetization.BOOST_LUCK_MULTIPLIER
	end
	local event = Events.Multipliers(now)
	if event then
		rarity *= event.RollLuck
		mutation *= event.MutationLuck
	end
	return rarity, mutation
end

function Perks.ShotModifiers(state: State, now: number): ShotRules.Modifiers
	local modifiers = Upgrades.ShotModifiers(state.Upgrades)
	if Perks.BoostActive(state, "Green", now) then
		modifiers.GreenWidthMultiplier *= Monetization.BOOST_GREEN_MULTIPLIER
	end
	local event = Events.Multipliers(now)
	if event then
		modifiers.GreenWidthMultiplier *= event.GreenWidth
	end
	return modifiers
end

function Perks.EggSlots(state: State): number
	local extra = if Perks.HasPass(state, "VIP") then Monetization.VIP_EGG_SLOTS else 0
	return Upgrades.EggSlots(state.Upgrades) + extra
end

-- The steady income multiplier: the Income upgrade, the 2x Income pass,
-- Index rarity sets and rebirths.
-- The Income boost is time-limited and handled by Income.Pending.
function Perks.IncomeMultiplier(state: State): number
	local pass = if Perks.HasPass(state, "DoubleIncome") then Monetization.PASS_INCOME_MULTIPLIER else 1
	return Upgrades.IncomeMultiplier(state.Upgrades)
		* pass
		* Index.IncomeMultiplier(state.Index)
		* Rebirth.IncomeMultiplier(state.Rebirths)
end

return Perks
