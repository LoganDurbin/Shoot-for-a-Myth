--!strict
-- Rarity tiers, lowest to highest. Draft list; tune names and colours freely,
-- but keep ids stable once players have saved units.

export type RarityId = "Common" | "Uncommon" | "Rare" | "Epic" | "Legendary" | "Mythic" | "Secret"

export type RarityInfo = {
	Name: string,
	Color: Color3,
	IncomePerSecond: number, -- base plot income of a unit of this rarity (*tune*)
}

local Rarities = {}

Rarities.Order = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Secret" } :: { RarityId }

Rarities.Info = {
	Common = { Name = "Common", Color = Color3.fromRGB(190, 190, 190), IncomePerSecond = 1 },
	Uncommon = { Name = "Uncommon", Color = Color3.fromRGB(90, 200, 90), IncomePerSecond = 3 },
	Rare = { Name = "Rare", Color = Color3.fromRGB(70, 140, 255), IncomePerSecond = 8 },
	Epic = { Name = "Epic", Color = Color3.fromRGB(170, 80, 255), IncomePerSecond = 20 },
	Legendary = { Name = "Legendary", Color = Color3.fromRGB(255, 170, 30), IncomePerSecond = 60 },
	Mythic = { Name = "Mythic", Color = Color3.fromRGB(255, 60, 90), IncomePerSecond = 200 },
	Secret = { Name = "Secret", Color = Color3.fromRGB(20, 20, 20), IncomePerSecond = 1000 },
} :: { [RarityId]: RarityInfo }

return Rarities
