--!strict
-- Draft roster of collectible creatures. Ids are saved in player data: never
-- rename or remove an id once it has shipped; change Name instead.
-- Lower tiers use well-known folklore; Secret holds original myths.

local Rarities = require(script.Parent.Rarities)

export type UnitInfo = {
	Id: string,
	Name: string,
	Rarity: Rarities.RarityId,
}

local Units = {}

Units.List = {
	-- Common
	{ Id = "Pixie", Name = "Pixie", Rarity = "Common" },
	{ Id = "Gnome", Name = "Gnome", Rarity = "Common" },
	{ Id = "Imp", Name = "Imp", Rarity = "Common" },
	{ Id = "Wisp", Name = "Will-o'-the-Wisp", Rarity = "Common" },
	-- Uncommon
	{ Id = "Satyr", Name = "Satyr", Rarity = "Uncommon" },
	{ Id = "Harpy", Name = "Harpy", Rarity = "Uncommon" },
	{ Id = "Selkie", Name = "Selkie", Rarity = "Uncommon" },
	{ Id = "Jackalope", Name = "Jackalope", Rarity = "Uncommon" },
	-- Rare
	{ Id = "Griffin", Name = "Griffin", Rarity = "Rare" },
	{ Id = "Centaur", Name = "Centaur", Rarity = "Rare" },
	{ Id = "Minotaur", Name = "Minotaur", Rarity = "Rare" },
	{ Id = "Kappa", Name = "Kappa", Rarity = "Rare" },
	-- Epic
	{ Id = "Basilisk", Name = "Basilisk", Rarity = "Epic" },
	{ Id = "Chimera", Name = "Chimera", Rarity = "Epic" },
	{ Id = "Kitsune", Name = "Kitsune", Rarity = "Epic" },
	{ Id = "Manticore", Name = "Manticore", Rarity = "Epic" },
	-- Legendary
	{ Id = "Phoenix", Name = "Phoenix", Rarity = "Legendary" },
	{ Id = "Hydra", Name = "Hydra", Rarity = "Legendary" },
	{ Id = "Kraken", Name = "Kraken", Rarity = "Legendary" },
	{ Id = "Qilin", Name = "Qilin", Rarity = "Legendary" },
	-- Mythic
	{ Id = "Fenrir", Name = "Fenrir", Rarity = "Mythic" },
	{ Id = "Jormungandr", Name = "Jormungandr", Rarity = "Mythic" },
	{ Id = "Leviathan", Name = "Leviathan", Rarity = "Mythic" },
	-- Secret (original myths)
	{ Id = "Hoopwyrm", Name = "Hoopwyrm", Rarity = "Secret" },
} :: { UnitInfo }

Units.ById = {} :: { [string]: UnitInfo }
Units.ByRarity = {} :: { [Rarities.RarityId]: { UnitInfo } }

for _, rarity in Rarities.Order do
	Units.ByRarity[rarity] = {}
end
for _, unit in Units.List do
	assert(Units.ById[unit.Id] == nil, `Duplicate unit id {unit.Id}`)
	Units.ById[unit.Id] = unit
	table.insert(Units.ByRarity[unit.Rarity], unit)
end
for _, rarity in Rarities.Order do
	assert(#Units.ByRarity[rarity] > 0, `Rarity {rarity} has no units`)
end

return Units
