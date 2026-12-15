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
		RarityWeights = { Common = 70, Uncommon = 24, Rare = 5, Epic = 0.9, Legendary = 0.1, Mythic = 0.006 },
	},
	{
		Id = "MidRange",
		Name = "Mid-Range",
		Stage = 1,
		GreenWidth = 0.13,
		GreyWidth = 0.09,
		MissPayout = 10,
		RarityWeights = { Common = 62, Uncommon = 27, Rare = 8.5, Epic = 2, Legendary = 0.4, Mythic = 0.03 },
	},
	{
		Id = "Three",
		Name = "Three-Point",
		Stage = 1,
		GreenWidth = 0.10,
		GreyWidth = 0.08,
		MissPayout = 20,
		RarityWeights = {
			Common = 54,
			Uncommon = 29,
			Rare = 12,
			Epic = 3.8,
			Legendary = 0.9,
			Mythic = 0.09,
			Secret = 0.00125,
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
			Common = 46,
			Uncommon = 30,
			Rare = 15.5,
			Epic = 6,
			Legendary = 1.8,
			Mythic = 0.21,
			Secret = 0.0025,
		},
	},
	{
		Id = "HalfCourt",
		Name = "Half Court",
		Stage = 1,
		GreenWidth = 0.06,
		GreyWidth = 0.06,
		MissPayout = 80,
		RarityWeights = { Common = 38, Uncommon = 30, Rare = 19, Epic = 9, Legendary = 3, Mythic = 0.42, Secret = 0.005 },
	},
	{
		Id = "FullCourt",
		Name = "Full Court",
		Stage = 1,
		GreenWidth = 0.045,
		GreyWidth = 0.05,
		MissPayout = 160,
		RarityWeights = {
			Common = 30,
			Uncommon = 29,
			Rare = 22,
			Epic = 13,
			Legendary = 4.6,
			Mythic = 0.72,
			Secret = 0.01,
		},
	},
	{
		Id = "MossyStones",
		Name = "Mossy Stones",
		Stage = 2,
		GreenWidth = 0.04,
		GreyWidth = 0.045,
		MissPayout = 300,
		RarityWeights = {
			Common = 24,
			Uncommon = 27,
			Rare = 24,
			Epic = 16,
			Legendary = 6.5,
			Mythic = 1.14,
			Secret = 0.0175,
		},
	},
	{
		Id = "MushroomRing",
		Name = "Mushroom Ring",
		Stage = 2,
		GreenWidth = 0.035,
		GreyWidth = 0.04,
		MissPayout = 550,
		RarityWeights = {
			Common = 19,
			Uncommon = 25,
			Rare = 25,
			Epic = 19,
			Legendary = 8.8,
			Mythic = 1.68,
			Secret = 0.0275,
		},
	},
	{
		Id = "ElderOak",
		Name = "Elder Oak",
		Stage = 2,
		GreenWidth = 0.03,
		GreyWidth = 0.035,
		MissPayout = 1000,
		RarityWeights = {
			Common = 15,
			Uncommon = 22,
			Rare = 25,
			Epic = 22,
			Legendary = 11.5,
			Mythic = 2.4,
			Secret = 0.0425,
		},
	},
	{
		Id = "Moonwell",
		Name = "Moonwell",
		Stage = 2,
		GreenWidth = 0.025,
		GreyWidth = 0.03,
		MissPayout = 1800,
		RarityWeights = {
			Common = 11,
			Uncommon = 19,
			Rare = 25,
			Epic = 24,
			Legendary = 14.5,
			Mythic = 3.48,
			Secret = 0.0625,
		},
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
