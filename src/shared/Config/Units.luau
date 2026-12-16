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

	-- Added 2026-12-15. New units always go at the end, whatever their rarity:
	-- Rarest Pull scores (PullScore) store each unit's place in this list.
	-- Common
	{ Id = "Goblin", Name = "Goblin", Rarity = "Common" },
	{ Id = "Mandrake", Name = "Mandrake", Rarity = "Common" },
	{ Id = "Mimic", Name = "Mimic", Rarity = "Common" },
	{ Id = "Mushling", Name = "Mushling", Rarity = "Common" }, -- original
	-- Uncommon
	{ Id = "Kelpie", Name = "Kelpie", Rarity = "Uncommon" },
	{ Id = "Gargoyle", Name = "Gargoyle", Rarity = "Uncommon" },
	{ Id = "Treant", Name = "Treant", Rarity = "Uncommon" },
	{ Id = "Cockatrice", Name = "Cockatrice", Rarity = "Uncommon" },
	-- Rare
	{ Id = "Cyclops", Name = "Cyclops", Rarity = "Rare" },
	{ Id = "Pegasus", Name = "Pegasus", Rarity = "Rare" },
	{ Id = "Unicorn", Name = "Unicorn", Rarity = "Rare" },
	{ Id = "CrystalGolem", Name = "Crystal Golem", Rarity = "Rare" },
	-- Epic
	{ Id = "Sphinx", Name = "Sphinx", Rarity = "Epic" },
	{ Id = "Roc", Name = "Roc", Rarity = "Epic" },
	{ Id = "Wyvern", Name = "Wyvern", Rarity = "Epic" },
	{ Id = "Starhorn", Name = "Starhorn", Rarity = "Epic" }, -- original
	-- Legendary
	{ Id = "Cerberus", Name = "Cerberus", Rarity = "Legendary" },
	{ Id = "Simurgh", Name = "Simurgh", Rarity = "Legendary" },
	{ Id = "ElderDragon", Name = "Elder Dragon", Rarity = "Legendary" },
	{ Id = "Skywhale", Name = "Skywhale", Rarity = "Legendary" }, -- original
	-- Mythic
	{ Id = "Behemoth", Name = "Behemoth", Rarity = "Mythic" },
	{ Id = "Ziz", Name = "Ziz", Rarity = "Mythic" },
	{ Id = "WorldTurtle", Name = "World Turtle", Rarity = "Mythic" },
	-- Secret (original myths)
	{ Id = "Slamander", Name = "Slamander", Rarity = "Secret" },
	{ Id = "Dunkatrice", Name = "Dunkatrice", Rarity = "Secret" },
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
