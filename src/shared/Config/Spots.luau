--!strict
-- Shot spots in series order. Stage 1 is the court; stage 2 is the Enchanted
-- Forest past it. All numbers are *tune* placeholders.
--
-- GreenWidth / GreyWidth: fractions of the meter (0..1). Grey is the band
--   on each side of green.
-- MissPayout: cash for missing from this spot. Zero at the first spot so
--   deliberate misses can't be farmed.
-- RarityWeights: relative weights per rarity for a cash-out from this spot.

local Rarities = require(script.Parent.Rarities)

export type SpotInfo = {
	Id: string,
	Name: string,
	Stage: number,
	GreenWidth: number,
	GreyWidth: number,
	MissPayout: number,
	RarityWeights: { [Rarities.RarityId]: number },
}

local Spots = {}

Spots.List = {
	{
		Id = "FreeThrow",
		Name = "Free Throw",
		Stage = 1,
		GreenWidth = 0.16,
		GreyWidth = 0.10,
		MissPayout = 0,
		RarityWeights = { Common = 70, Uncommon = 22, Rare = 6, Epic = 1.6, Legendary = 0.35, Mythic = 0.05 },
	},
	{
		Id = "MidRange",
		Name = "Mid-Range",
		Stage = 1,
		GreenWidth = 0.13,
		GreyWidth = 0.09,
		MissPayout = 10,
		RarityWeights = { Common = 58, Uncommon = 27, Rare = 10, Epic = 3.8, Legendary = 1, Mythic = 0.2 },
	},
	{
		Id = "Three",
		Name = "Three-Point",
		Stage = 1,
		GreenWidth = 0.10,
		GreyWidth = 0.08,
		MissPayout = 20,
		RarityWeights = {
			Common = 45,
			Uncommon = 30,
			Rare = 15,
			Epic = 7,
			Legendary = 2.4,
			Mythic = 0.55,
			Secret = 0.05,
		},
	},
	{
		Id = "Logo",
		Name = "Logo",
		Stage = 1,
		GreenWidth = 0.08,
		GreyWidth = 0.07,
		MissPayout = 40,
		RarityWeights = {
			Common = 33,
			Uncommon = 30,
			Rare = 20,
			Epic = 11,
			Legendary = 4.5,
			Mythic = 1.3,
			Secret = 0.2,
		},
	},
	{
		Id = "HalfCourt",
		Name = "Half Court",
		Stage = 1,
		GreenWidth = 0.06,
		GreyWidth = 0.06,
		MissPayout = 80,
		RarityWeights = {
			Common = 22,
			Uncommon = 27,
			Rare = 24,
			Epic = 16,
			Legendary = 7.5,
			Mythic = 2.8,
			Secret = 0.7,
		},
	},
	{
		Id = "FullCourt",
		Name = "Full Court",
		Stage = 1,
		GreenWidth = 0.045,
		GreyWidth = 0.05,
		MissPayout = 160,
		RarityWeights = { Common = 12, Uncommon = 22, Rare = 26, Epic = 21, Legendary = 12, Mythic = 5.2, Secret = 1.8 },
	},
	{
		Id = "MossyStones",
		Name = "Mossy Stones",
		Stage = 2,
		GreenWidth = 0.04,
		GreyWidth = 0.045,
		MissPayout = 300,
		RarityWeights = { Common = 8, Uncommon = 18, Rare = 25, Epic = 23, Legendary = 15, Mythic = 7.5, Secret = 3.5 },
	},
	{
		Id = "MushroomRing",
		Name = "Mushroom Ring",
		Stage = 2,
		GreenWidth = 0.035,
		GreyWidth = 0.04,
		MissPayout = 550,
		RarityWeights = { Common = 5, Uncommon = 14, Rare = 23, Epic = 25, Legendary = 18, Mythic = 9.8, Secret = 5.2 },
	},
	{
		Id = "ElderOak",
		Name = "Elder Oak",
		Stage = 2,
		GreenWidth = 0.03,
		GreyWidth = 0.035,
		MissPayout = 1000,
		RarityWeights = { Common = 3, Uncommon = 10, Rare = 20, Epic = 26, Legendary = 21, Mythic = 12.5, Secret = 7.5 },
	},
	{
		Id = "Moonwell",
		Name = "Moonwell",
		Stage = 2,
		GreenWidth = 0.025,
		GreyWidth = 0.03,
		MissPayout = 1800,
		RarityWeights = { Common = 2, Uncommon = 7, Rare = 16, Epic = 26, Legendary = 24, Mythic = 15, Secret = 10 },
	},
} :: { SpotInfo }

export type StageInfo = {
	Name: string,
	-- Permanent Roll Luck added the first time a series steps into this stage.
	RollLuckBonus: number,
}

-- Stages by number; a spot's Stage indexes this.
Spots.Stages = {
	{ Name = "The Court", RollLuckBonus = 0 },
	{ Name = "Enchanted Forest", RollLuckBonus = 0.1 },
} :: { StageInfo }

-- Roll Luck multiplier from every stage reached so far (1 = the court only).
function Spots.StageLuckMultiplier(reached: number?): number
	local bonus = 0
	for stage = 1, math.min(reached or 1, #Spots.Stages) do
		bonus += Spots.Stages[stage].RollLuckBonus
	end
	return 1 + bonus
end

return Spots
