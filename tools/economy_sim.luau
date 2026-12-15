--!nocheck
-- Economy simulation. Paste into Studio's command bar (Edit mode, Rojo
-- synced) or run with the MCP execute_luau tool; it prints a report.
--
-- Uses the real shared config (Spots, Rarities, Mutations, Upgrades, Rebirth,
-- ShotRules, Odds). Model:
-- - Release timing is normal around the green centre with standard
--   deviation SIGMA (fraction of the meter) per player profile.
-- - SHOT_SECONDS per shot, including flight and the decision.
-- - The player picks the target spot with the best expected value per
--   second, steps back to it and cashes out; re-chosen every 10 series. A
--   beast is valued at UNIT_VALUE_SECONDS of the income it adds over the
--   weakest beast on a full plot, plus its sell value; miss payouts count.
-- - Upgrades are bought cheapest first as soon as affordable. Roll Luck
--   includes the stage bonus of every stage reached.
-- - The plot keeps the SLOTS best beasts; the rest are sold (Income.SellValue).
-- - Eggs (when a variant has Eggs): stall eggs only. Whenever an incubator
--   slot is free after upgrades are bought, the player buys the egg with the
--   best (value - price) per second of hatching, if that is positive (an
--   egg's beast is valued over EGG_VALUE_SECONDS, since eggs are bought for
--   their rare pulls, which stay on the plot); a
--   hatched beast joins the plot like a cash-out. Egg Slots is then bought
--   like any other upgrade.
-- - Each variant limits the spots (MaxSpot), so a stage's effect shows.
-- - Income is collected continuously. Not modelled: shop-only eggs, the
--   shop, the wheel, events, Robux boosts and passes, Index sets, offline
--   income.

local SHOT_SECONDS = 4
local SLOTS = 14
local SIM_SECONDS = 6 * 3600
local UNIT_VALUE_SECONDS = 300
local EGG_VALUE_SECONDS = 1800
local PROFILES = { { "clumsy", 0.1 }, { "casual", 0.06 }, { "average", 0.04 }, { "skilled", 0.025 } }
local SNAPSHOTS = { 600, 1800, 3600, 7200, 14400, 21600 }
local BUYABLE = {
	"IncomeMultiplier",
	"RollLuck",
	"GreenZone",
	"BiggerRim",
	"SmallerBall",
	"StartingSpot",
	"MutationLuck",
	"EggSlots",
}
local SEED = 7
local VARIANTS = {
	{ Name = "spots 1-10, no eggs", MaxSpot = 10, Eggs = false },
	{ Name = "spots 1-14, no eggs", MaxSpot = 14, Eggs = false },
	{ Name = "spots 1-14, eggs", MaxSpot = 14, Eggs = true },
}

-- A fresh copy, so edited config is read even if an earlier run cached it.
local S = game:GetService("ReplicatedStorage").Shared:Clone()
local Spots = require(S.Config.Spots)
local Rarities = require(S.Config.Rarities)
local Mutations = require(S.Config.Mutations)
local Upgrades = require(S.Config.Upgrades)
local Rebirth = require(S.Config.Rebirth)
local ShotRules = require(S.ShotRules)
local Odds = require(S.Odds)
local Eggs = require(S.Config.Eggs)

local function phi(x: number): number
	local t = 1 / (1 + 0.2316419 * math.abs(x))
	local d = 0.3989423 * math.exp(-x * x / 2)
	local p = d * t * (0.3193815 + t * (-0.3565638 + t * (1.781478 + t * (-1.821256 + t * 1.330274))))
	return if x > 0 then 1 - p else p
end

local function makeProb(spot, mods, sigma: number): number
	local h = spot.GreenWidth * mods.GreenWidthMultiplier / 2
	local g = spot.GreyWidth + mods.GreyWidthBonus
	local green = phi(h / sigma) - phi(-h / sigma)
	local grey = 2 * (phi((h + g) / sigma) - phi(h / sigma))
	return green * ShotRules.makeChance("Green", mods) + grey * ShotRules.makeChance("Grey", mods)
end

-- Expected value of a beast rolled from `rarityOdds` (see the model above).
local function unitValue(rarityOdds, mutationLuck: number, weakest: number, seconds: number): number
	local value = 0
	for _, r in rarityOdds do
		for _, m in Odds.mutation(mutationLuck) do
			local income = Rarities.Info[r.Id].IncomePerSecond * Mutations.Info[m.Id].IncomeMultiplier
			value += r.Chance * m.Chance * (math.max(income - weakest, 0) * seconds + income * 60)
		end
	end
	return value
end

local function pick(entries, rng: Random)
	local r = rng:NextNumber()
	for _, e in entries do
		r -= e.Chance
		if r <= 0 then
			return e.Id
		end
	end
	return entries[#entries].Id
end

local function run(sigma: number, seed: number, variant)
	local rng = Random.new(seed)
	local lastSpot = math.min(variant.MaxSpot, #Spots.List)
	local incubator = {} -- eggs incubating: { At = hatch time, Egg = info }
	local eggStats = { Bought = 0, Spent = 0, Best = nil }
	local levels = {}
	local cash, t, best = 0, 0, 1
	local roster = {}
	local milestones = {}
	local snapshots = {}
	local nextSnap = table.clone(SNAPSHOTS)
	local target, start = 1, 1

	local function rate(): number
		local sum = 0
		for _, v in roster do
			sum += v
		end
		return sum * Upgrades.IncomeMultiplier(levels)
	end
	-- Upgrade luck, with the permanent bonus of every stage reached.
	local function luck(): (number, number)
		local rarityLuck, mutationLuck = Upgrades.Luck(levels)
		return rarityLuck * Spots.StageLuckMultiplier(Spots.List[best].Stage), mutationLuck
	end
	local function mark(name: string)
		if milestones[name] == nil then
			milestones[name] = t
		end
	end
	local function chooseTarget()
		local mods = Upgrades.ShotModifiers(levels)
		local rarityLuck, mutationLuck = luck()
		start = math.min(Upgrades.MaxStartSpot(levels), best)
		local bestRate = -1
		for T = start, lastSpot do
			local reach, time, missCash = 1, 0, 0
			for k = start, T do
				local p = makeProb(Spots.List[k], mods, sigma)
				time += reach * SHOT_SECONDS
				missCash += reach * (1 - p) * (if k == start then 0 else Spots.List[k].MissPayout)
				reach *= p
			end
			local weakest = if #roster < SLOTS then 0 else roster[1]
			local value = unitValue(Odds.rarity(Spots.List[T], rarityLuck), mutationLuck, weakest, UNIT_VALUE_SECONDS)
			local r = (reach * value + missCash) / time
			if r > bestRate then
				bestRate, target = r, T
			end
		end
	end

	local function addBeast(rarityOdds, mutationLuck: number): string
		local rarity = pick(rarityOdds, rng)
		local mutation = pick(Odds.mutation(mutationLuck), rng)
		mark(rarity)
		local income = Rarities.Info[rarity].IncomePerSecond * Mutations.Info[mutation].IncomeMultiplier
		if #roster < SLOTS then
			table.insert(roster, income)
		elseif income > roster[1] then
			cash += roster[1] * 60
			roster[1] = income
		else
			cash += income * 60
		end
		table.sort(roster)
		return rarity
	end
	local rarityRank = {}
	for i, id in Rarities.Order do
		rarityRank[id] = i
	end

	chooseTarget()
	local series = 0
	while t < SIM_SECONDS do
		local mods = Upgrades.ShotModifiers(levels)
		local rarityLuck, mutationLuck = luck()
		local k = start
		while true do
			t += SHOT_SECONDS
			cash += rate() * SHOT_SECONDS
			for i = #incubator, 1, -1 do
				if incubator[i].At <= t then
					local rarity = addBeast(Odds.egg(incubator[i].Egg, rarityLuck), mutationLuck)
					mark("Egg " .. rarity)
					if eggStats.Best == nil or rarityRank[rarity] > rarityRank[eggStats.Best] then
						eggStats.Best = rarity
					end
					table.remove(incubator, i)
				end
			end
			if rng:NextNumber() < makeProb(Spots.List[k], mods, sigma) then
				best = math.max(best, k)
				if k >= target or k >= lastSpot then
					addBeast(Odds.rarity(Spots.List[k], rarityLuck), mutationLuck)
					break
				end
				k += 1
			else
				if k ~= start then
					cash += Spots.List[k].MissPayout
				end
				break
			end
		end
		while true do
			local cheapest, cheapestId = nil, nil
			for _, id in BUYABLE do
				local cost = Upgrades.NextCost(levels, id)
				local allowed = (id ~= "StartingSpot" or Upgrades.MaxStartSpot(levels) < best)
					and (id ~= "EggSlots" or variant.Eggs)
				if cost and allowed and (cheapest == nil or cost < cheapest) then
					cheapest, cheapestId = cost, id
				end
			end
			if cheapest == nil or cash < cheapest then
				break
			end
			cash -= cheapest
			levels[cheapestId] = (levels[cheapestId] or 0) + 1
		end
		while variant.Eggs and #incubator < Upgrades.EggSlots(levels) do
			rarityLuck, mutationLuck = luck()
			local weakest = if #roster < SLOTS then 0 else roster[1]
			local chosen, bestScore = nil, 0
			for _, egg in Eggs.StallList do
				local score = (
					unitValue(Odds.egg(egg, rarityLuck), mutationLuck, weakest, EGG_VALUE_SECONDS) - egg.Price
				) / egg.HatchSeconds
				if cash >= egg.Price and score > bestScore then
					chosen, bestScore = egg, score
				end
			end
			if chosen == nil then
				break
			end
			cash -= chosen.Price
			eggStats.Bought += 1
			eggStats.Spent += chosen.Price
			table.insert(incubator, { At = t + chosen.HatchSeconds, Egg = chosen })
		end
		series += 1
		if series % 10 == 0 then
			chooseTarget()
		end
		if cash >= Rebirth.Cost(0) then
			mark("Rebirth")
		end
		while nextSnap[1] and t >= nextSnap[1] do
			local total = 0
			for _, v in levels do
				total += v
			end
			table.insert(
				snapshots,
				string.format(
					"  %4dm  income %8.0f/s  cash %12.0f  upgrade levels %2d  target %s",
					nextSnap[1] // 60,
					rate(),
					cash,
					total,
					Spots.List[target].Id
				)
			)
			table.remove(nextSnap, 1)
		end
	end
	milestones.Where = string.format("ends shooting to %s from spot %d (best %d)", Spots.List[target].Id, start, best)
	return milestones, snapshots, eggStats
end

local lines = {}
local SHOW_SNAPSHOTS = false
for _, variant in VARIANTS do
	table.insert(lines, `== {variant.Name} ==`)
	for _, profile in PROFILES do
		local milestones, snapshots, eggStats = run(profile[2], SEED, variant)
		local firsts = {}
		for _, key in { "Legendary", "Mythic", "Secret", "Rebirth" } do
			table.insert(
				firsts,
				key .. " " .. (if milestones[key] then string.format("%.0fm", milestones[key] / 60) else "-")
			)
		end
		local eggText = if variant.Eggs
			then string.format(
				"; eggs %d bought, %.0fk spent, best %s",
				eggStats.Bought,
				eggStats.Spent / 1000,
				eggStats.Best or "-"
			)
			else ""
		table.insert(lines, `{profile[1]} (sigma {profile[2]}): first {table.concat(firsts, ", ")}{eggText}`)
		table.insert(lines, `  {milestones.Where}`)
		if SHOW_SNAPSHOTS then
			for _, line in snapshots do
				table.insert(lines, line)
			end
		end
		task.wait()
	end
end
local mods = Upgrades.ShotModifiers({})
table.insert(lines, "Make chance with no upgrades (" .. table.concat(
	(function()
		local names = {}
		for _, p in PROFILES do
			table.insert(names, p[1])
		end
		return names
	end)(),
	"/"
) .. "):")
for _, spot in Spots.List do
	local cells = {}
	for _, p in PROFILES do
		table.insert(cells, string.format("%2.0f%%", 100 * makeProb(spot, mods, p[2])))
	end
	table.insert(lines, `  {spot.Id}: {table.concat(cells, " ")}`)
end
local report = table.concat(lines, "\n")
print(report)
return report
