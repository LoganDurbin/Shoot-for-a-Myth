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
-- - Upgrades are bought cheapest first as soon as affordable.
-- - The plot keeps the SLOTS best beasts; the rest are sold (Income.SellValue).
-- - Income is collected continuously. Not modelled: eggs, the shop, the
--   wheel, events, Robux boosts and passes, Index sets, offline income.

local SHOT_SECONDS = 4
local SLOTS = 14
local SIM_SECONDS = 6 * 3600
local UNIT_VALUE_SECONDS = 300
local PROFILES = { { "clumsy", 0.1 }, { "casual", 0.06 }, { "average", 0.04 }, { "skilled", 0.025 } }
local SNAPSHOTS = { 600, 1800, 3600, 7200, 14400, 21600 }
local BUYABLE =
	{ "IncomeMultiplier", "RollLuck", "GreenZone", "BiggerRim", "SmallerBall", "StartingSpot", "MutationLuck" }
local SEED = 7

-- A fresh copy, so edited config is read even if an earlier run cached it.
local S = game:GetService("ReplicatedStorage").Shared:Clone()
local Spots = require(S.Config.Spots)
local Rarities = require(S.Config.Rarities)
local Mutations = require(S.Config.Mutations)
local Upgrades = require(S.Config.Upgrades)
local Rebirth = require(S.Config.Rebirth)
local ShotRules = require(S.ShotRules)
local Odds = require(S.Odds)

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

-- Expected value of a cash-out from `spot` (see the model above).
local function unitValue(spot, rarityLuck: number, mutationLuck: number, weakest: number): number
	local value = 0
	for _, r in Odds.rarity(spot, rarityLuck) do
		for _, m in Odds.mutation(mutationLuck) do
			local income = Rarities.Info[r.Id].IncomePerSecond * Mutations.Info[m.Id].IncomeMultiplier
			value += r.Chance * m.Chance * (math.max(income - weakest, 0) * UNIT_VALUE_SECONDS + income * 60)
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

local function run(sigma: number, seed: number)
	local rng = Random.new(seed)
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
	local function mark(name: string)
		if milestones[name] == nil then
			milestones[name] = t
		end
	end
	local function chooseTarget()
		local mods = Upgrades.ShotModifiers(levels)
		local rarityLuck, mutationLuck = Upgrades.Luck(levels)
		start = math.min(Upgrades.MaxStartSpot(levels), best)
		local bestRate = -1
		for T = start, #Spots.List do
			local reach, time, missCash = 1, 0, 0
			for k = start, T do
				local p = makeProb(Spots.List[k], mods, sigma)
				time += reach * SHOT_SECONDS
				missCash += reach * (1 - p) * (if k == start then 0 else Spots.List[k].MissPayout)
				reach *= p
			end
			local weakest = if #roster < SLOTS then 0 else roster[1]
			local r = (reach * unitValue(Spots.List[T], rarityLuck, mutationLuck, weakest) + missCash) / time
			if r > bestRate then
				bestRate, target = r, T
			end
		end
	end

	chooseTarget()
	local series = 0
	while t < SIM_SECONDS do
		local mods = Upgrades.ShotModifiers(levels)
		local rarityLuck, mutationLuck = Upgrades.Luck(levels)
		local k = start
		while true do
			t += SHOT_SECONDS
			cash += rate() * SHOT_SECONDS
			if rng:NextNumber() < makeProb(Spots.List[k], mods, sigma) then
				best = math.max(best, k)
				if k >= target then
					local rarity = pick(Odds.rarity(Spots.List[k], rarityLuck), rng)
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
				local allowed = id ~= "StartingSpot" or Upgrades.MaxStartSpot(levels) < best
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
	return milestones, snapshots
end

local lines = {}
for _, profile in PROFILES do
	local milestones, snapshots = run(profile[2], SEED)
	local firsts = {}
	for _, key in { "Epic", "Legendary", "Mythic", "Secret", "Rebirth" } do
		table.insert(
			firsts,
			key .. " " .. (if milestones[key] then string.format("%.0fm", milestones[key] / 60) else "-")
		)
	end
	table.insert(lines, `{profile[1]} (sigma {profile[2]}): first {table.concat(firsts, ", ")}`)
	for _, line in snapshots do
		table.insert(lines, line)
	end
	task.wait()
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
