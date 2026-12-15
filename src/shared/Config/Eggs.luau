--!strict
-- Egg tiers, bought with in-game cash only and hatched passively on a timer.
-- Ids are saved in player data: never rename or remove one once shipped.
-- All numbers are drafts (*tune*).
--
-- RarityWeights: relative weights per rarity, like a spot's. The rarity is
-- rolled at hatch time with the player's Roll Luck, then the mutation with
-- Mutation Luck, exactly as a cash-out does.

local Rarities = require(script.Parent.Rarities)

export type EggId = "Basic" | "Golden" | "Mythic"

export type EggInfo = {
	Id: EggId,
	Name: string,
	Price: number,
	HatchSeconds: number,
	Color: Color3,
	RarityWeights: { [Rarities.RarityId]: number },
}

local Eggs = {}

Eggs.List = {
	{
		Id = "Basic",
		Name = "Basic Egg",
		Price = 1000,
		HatchSeconds = 60,
		Color = Color3.fromRGB(235, 225, 200),
		RarityWeights = { Common = 60, Uncommon = 30, Rare = 8, Epic = 1.8, Legendary = 0.2 },
	},
	{
		Id = "Golden",
		Name = "Golden Egg",
		Price = 15000,
		HatchSeconds = 5 * 60,
		Color = Color3.fromRGB(255, 200, 60),
		RarityWeights = { Uncommon = 45, Rare = 35, Epic = 15, Legendary = 4.5, Mythic = 0.5 },
	},
	{
		Id = "Mythic",
		Name = "Mythic Egg",
		Price = 250000,
		HatchSeconds = 20 * 60,
		Color = Color3.fromRGB(255, 70, 110),
		RarityWeights = { Rare = 40, Epic = 37.8, Legendary = 18, Mythic = 4, Secret = 0.2 },
	},
} :: { EggInfo }

Eggs.ById = {} :: { [string]: EggInfo }
for _, info in Eggs.List do
	assert(Eggs.ById[info.Id] == nil, `Duplicate egg id {info.Id}`)
	Eggs.ById[info.Id] = info
end

-- "1m", "5m", "20m", "1h 30m", "45s"
function Eggs.FormatDuration(seconds: number): string
	seconds = math.max(0, math.ceil(seconds))
	local h = seconds // 3600
	local m = (seconds % 3600) // 60
	local s = seconds % 60
	if h > 0 then
		return if m > 0 then `{h}h {m}m` else `{h}h`
	elseif m > 0 then
		return if s > 0 then `{m}m {s}s` else `{m}m`
	end
	return `{s}s`
end

return Eggs
