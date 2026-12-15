--!strict
-- The rotating shop: every PERIOD seconds a new set of SLOTS items, the same
-- in every server. The set is worked out from the rotation number alone
-- (a seeded Random), so no server has to store or agree on it. The pool is
-- every Shop cosmetic and every shop-only egg; rarer items are drawn less
-- often (RARITY_WEIGHT). Prices are the items' own. Numbers are *tune*.
--
-- Everything is bought with in-game cash. If shop eggs are ever sold for
-- Robux, they become paid random items and need the PolicyService check.

local RunService = game:GetService("RunService")

local Cosmetics = require(script.Parent.Config.Cosmetics)
local Eggs = require(script.Parent.Config.Eggs)
local Rarities = require(script.Parent.Config.Rarities)

export type Kind = "Cosmetic" | "Egg"

export type Entry = {
	Kind: Kind,
	Id: string,
	Price: number,
	Rarity: Rarities.RarityId,
}

local ShopRotation = {}

-- TESTING: Studio playtests rotate every 5 seconds; live servers use the
-- real period. Set STUDIO_PERIOD to nil to test the real timing in Studio.
local LIVE_PERIOD = 15 * 60
local STUDIO_PERIOD: number? = 5
ShopRotation.PERIOD = if RunService:IsStudio() and STUDIO_PERIOD then STUDIO_PERIOD else LIVE_PERIOD
ShopRotation.SLOTS = 4
-- Shop eggs are in limited stock: each server has SERVER_STOCK of each egg
-- per rotation, shared by its players, and one player can buy at most
-- PLAYER_LIMIT of them, so one player can't take the whole stock.
ShopRotation.SERVER_STOCK = 8
ShopRotation.PLAYER_LIMIT = 3
local SEED_SALT = 48611

-- How often an item of each rarity is drawn, relative to the others.
local RARITY_WEIGHT: { [Rarities.RarityId]: number } = {
	Common = 50,
	Uncommon = 40,
	Rare = 25,
	Epic = 12,
	Legendary = 5,
	Mythic = 2,
	Secret = 0.5,
}

ShopRotation.Pool = {} :: { Entry }
for _, item in Cosmetics.List do
	if item.Source == "Shop" then
		table.insert(
			ShopRotation.Pool,
			{ Kind = "Cosmetic", Id = item.Id, Price = item.Price :: number, Rarity = item.Rarity }
		)
	end
end
for _, egg in Eggs.List do
	if egg.ShopOnly then
		table.insert(
			ShopRotation.Pool,
			{ Kind = "Egg", Id = egg.Id, Price = egg.Price, Rarity = egg.ShopRarity :: Rarities.RarityId }
		)
	end
end
assert(#ShopRotation.Pool >= ShopRotation.SLOTS, "Shop pool is smaller than the number of slots")

-- The rotation number at a time (os.time() on the server,
-- workspace:GetServerTimeNow() on a client).
function ShopRotation.Index(now: number): number
	return math.floor(now / ShopRotation.PERIOD)
end

function ShopRotation.EndsAt(index: number): number
	return (index + 1) * ShopRotation.PERIOD
end

-- The items of a rotation, drawn by weight without repeats.
function ShopRotation.Items(index: number): { Entry }
	local rng = Random.new(index * 7919 + SEED_SALT)
	local remaining = table.clone(ShopRotation.Pool)
	local items: { Entry } = {}
	for _ = 1, ShopRotation.SLOTS do
		local total = 0
		for _, entry in remaining do
			total += RARITY_WEIGHT[entry.Rarity]
		end
		local roll = rng:NextNumber() * total
		local picked = #remaining
		for position, entry in remaining do
			roll -= RARITY_WEIGHT[entry.Rarity]
			if roll < 0 then
				picked = position
				break
			end
		end
		table.insert(items, table.remove(remaining, picked) :: Entry)
	end
	return items
end

-- The entry with this id in a rotation, or nil.
function ShopRotation.Find(index: number, id: string): Entry?
	for _, entry in ShopRotation.Items(index) do
		if entry.Id == id then
			return entry
		end
	end
	return nil
end

return ShopRotation
