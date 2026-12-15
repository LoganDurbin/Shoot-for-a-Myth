--!strict
-- Shot spots in series order. Stage 1 is the court, stage 2 the Enchanted
-- Forest past it, stage 3 the Volcanic Forge. All numbers are *tune* placeholders.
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
		RarityWeights = {
			Common = 38,
			Uncommon = 30,
			Rare = 19,
			Epic = 9,
			Legendary = 3,
			Mythic = 0.42,
			Secret = 0.005,
		},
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
	{
		Id = "Cinderfall",
		Name = "Cinderfall",
		Stage = 3,
		GreenWidth = 0.022,
		GreyWidth = 0.027,
		MissPayout = 2800,
		RarityWeights = {
			Common = 8,
			Uncommon = 16,
			Rare = 24,
			Epic = 26,
			Legendary = 17.5,
			Mythic = 4.8,
			Secret = 0.09,
		},
	},
	{
		Id = "ObsidianSteps",
		Name = "Obsidian Steps",
		Stage = 3,
		GreenWidth = 0.02,
		GreyWidth = 0.025,
		MissPayout = 4200,
		RarityWeights = {
			Common = 6,
			Uncommon = 13.5,
			Rare = 22.5,
			Epic = 27,
			Legendary = 20.5,
			Mythic = 6.4,
			Secret = 0.125,
		},
	},
	{
		Id = "DwarvenForge",
		Name = "Dwarven Forge",
		Stage = 3,
		GreenWidth = 0.018,
		GreyWidth = 0.023,
		MissPayout = 6000,
		RarityWeights = {
			Common = 4.5,
			Uncommon = 11,
			Rare = 21,
			Epic = 27.5,
			Legendary = 23.5,
			Mythic = 8.4,
			Secret = 0.17,
		},
	},
	{
		Id = "DragonsHoard",
		Name = "Dragon's Hoard",
		Stage = 3,
		GreenWidth = 0.016,
		GreyWidth = 0.021,
		MissPayout = 8500,
		RarityWeights = {
			Common = 3.5,
			Uncommon = 9,
			Rare = 19,
			Epic = 28,
			Legendary = 26,
			Mythic = 10.8,
			Secret = 0.23,
		},
	},
} :: { SpotInfo }

-- Stage odds rules (*tune*), applied by Odds.rarity on top of each spot's
-- weights, so every stage, including future ones, follows them:
-- - Each stage past the first raises the HighTiers weights by
--   STAGE_HIGH_TIER_STEP (stage 2 x1.15, stage 3 x1.3, ...).
-- - Every TIER_DROP_STAGES stages the lowest remaining tier leaves the pool:
--   Common from stage 4, Uncommon from stage 7, and so on.
Spots.STAGE_HIGH_TIER_STEP = 0.15
Spots.TIER_DROP_STAGES = 3
Spots.HighTiers = { Legendary = true, Mythic = true, Secret = true } :: { [Rarities.RarityId]: boolean }

-- Multiplier on the HighTiers weights at a stage.
function Spots.HighTierMultiplier(stage: number): number
	return 1 + Spots.STAGE_HIGH_TIER_STEP * (stage - 1)
end

-- How many of the lowest tiers (in Rarities.Order) are out of the pool at a stage.
function Spots.DroppedTiers(stage: number): number
	return (stage - 1) // Spots.TIER_DROP_STAGES
end

export type StageInfo = {
	Name: string,
	-- Permanent Roll Luck added the first time a series steps into this stage.
	RollLuckBonus: number,
}

-- Stages by number; a spot's Stage indexes this.
Spots.Stages = {
	{ Name = "The Court", RollLuckBonus = 0 },
	{ Name = "Enchanted Forest", RollLuckBonus = 0.1 },
	{ Name = "Volcanic Forge", RollLuckBonus = 0.15 },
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
