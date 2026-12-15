--!strict
-- Shot spots in series order. Stage 1 is the court; later stages (beyond the
-- court) come in a later milestone. All numbers are *tune* placeholders.
--
-- GreenWidth / YellowWidth: fractions of the meter (0..1). Yellow is the band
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
	YellowWidth: number,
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
		YellowWidth = 0.10,
		MissPayout = 0,
		RarityWeights = { Common = 70, Uncommon = 22, Rare = 6, Epic = 1.6, Legendary = 0.35, Mythic = 0.05 },
	},
	{
		Id = "MidRange",
		Name = "Mid-Range",
		Stage = 1,
		GreenWidth = 0.13,
		YellowWidth = 0.09,
		MissPayout = 10,
		RarityWeights = { Common = 58, Uncommon = 27, Rare = 10, Epic = 3.8, Legendary = 1, Mythic = 0.2 },
	},
	{
		Id = "Three",
		Name = "Three-Point",
		Stage = 1,
		GreenWidth = 0.10,
		YellowWidth = 0.08,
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
		YellowWidth = 0.07,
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
		YellowWidth = 0.06,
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
		YellowWidth = 0.05,
		MissPayout = 160,
		RarityWeights = { Common = 12, Uncommon = 22, Rare = 26, Epic = 21, Legendary = 12, Mythic = 5.2, Secret = 1.8 },
	},
} :: { SpotInfo }

return Spots
