--!strict
-- Robux items: gamepasses and developer products. Keys are saved in player
-- data: never rename or remove a shipped key. Ids are the Roblox ids (created
-- off sale on 2026-12-15; put them on sale on the Creator Dashboard). Price is
-- the draft Robux price shown until the real
-- price is read from Roblox (*tune*, set on the Creator Dashboard).
--
-- Rules (see docs/DESIGN.md):
--   * Products are granted only in MarketplaceService.ProcessReceipt.
--   * PaidRandom items improve a random outcome, or are currency that buys
--     random items (cash buys eggs and wheel spins). They are hidden from and
--     refused for players whose PolicyService ArePaidRandomItemsRestricted is
--     true; their odds are shown before purchase.

export type PassKey = "DoubleIncome" | "AutoCollect" | "VIP"
export type BoostKey = "Income" | "Luck" | "Green"

export type Pass = {
	Key: PassKey,
	PassId: number,
	Name: string,
	Description: string,
	Price: number,
}

export type Product = {
	Key: string,
	ProductId: number,
	Name: string,
	Description: string,
	Price: number,
	Kind: "Cash" | "Boost",
	Cash: number?, -- Kind "Cash"
	Boost: BoostKey?, -- Kind "Boost"
	PaidRandom: boolean,
}

local Monetization = {}

Monetization.BOOST_SECONDS = 15 * 60
Monetization.BOOST_INCOME_MULTIPLIER = 2
Monetization.BOOST_LUCK_MULTIPLIER = 2
Monetization.BOOST_GREEN_MULTIPLIER = 1.3

Monetization.PASS_INCOME_MULTIPLIER = 2
Monetization.VIP_EGG_SLOTS = 1
Monetization.AUTO_COLLECT_SECONDS = 10

Monetization.Passes = {
	{
		Key = "DoubleIncome",
		PassId = 2123682498,
		Name = "2x Income",
		Description = "Every beast on your plot earns double, forever.",
		Price = 199,
	},
	{
		Key = "AutoCollect",
		PassId = 2122381962,
		Name = "Auto-Collect",
		Description = "Your plot income goes straight to your cash, no pad needed.",
		Price = 99,
	},
	{
		Key = "VIP",
		PassId = 2121188199,
		Name = "VIP",
		Description = "A VIP chat tag and one extra incubator slot.",
		Price = 149,
	},
} :: { Pass }

Monetization.Products = {
	{
		Key = "CashSmall",
		ProductId = 3746158952,
		Name = "Pile of Cash",
		Description = "$25,000 cash.",
		Price = 49,
		Kind = "Cash",
		Cash = 25000,
		PaidRandom = true,
	},
	{
		Key = "CashMedium",
		ProductId = 3746158987,
		Name = "Bag of Cash",
		Description = "$150,000 cash.",
		Price = 199,
		Kind = "Cash",
		Cash = 150000,
		PaidRandom = true,
	},
	{
		Key = "CashLarge",
		ProductId = 3746158991,
		Name = "Vault of Cash",
		Description = "$1,000,000 cash.",
		Price = 799,
		Kind = "Cash",
		Cash = 1000000,
		PaidRandom = true,
	},
	{
		Key = "BoostIncome",
		ProductId = 3746158994,
		Name = "2x Income Boost",
		Description = "Double plot income for 15 minutes. Stacks in time.",
		Price = 39,
		Kind = "Boost",
		Boost = "Income",
		PaidRandom = false,
	},
	{
		Key = "BoostLuck",
		ProductId = 3746159031,
		Name = "2x Luck Boost",
		Description = "Double Roll Luck on cash-outs and hatches for 15 minutes.",
		Price = 49,
		Kind = "Boost",
		Boost = "Luck",
		PaidRandom = true,
	},
	{
		Key = "BoostGreen",
		ProductId = 3746159032,
		Name = "Wide Green Boost",
		Description = "A 30% wider green window for 15 minutes.",
		Price = 29,
		Kind = "Boost",
		Boost = "Green",
		PaidRandom = true,
	},
} :: { Product }

Monetization.PassByKey = {} :: { [string]: Pass }
Monetization.PassById = {} :: { [number]: Pass }
for _, pass in Monetization.Passes do
	assert(Monetization.PassByKey[pass.Key] == nil, `Duplicate pass key {pass.Key}`)
	Monetization.PassByKey[pass.Key] = pass
	if pass.PassId ~= 0 then
		Monetization.PassById[pass.PassId] = pass
	end
end

Monetization.ProductByKey = {} :: { [string]: Product }
Monetization.ProductById = {} :: { [number]: Product }
for _, product in Monetization.Products do
	assert(Monetization.ProductByKey[product.Key] == nil, `Duplicate product key {product.Key}`)
	assert((product.Kind == "Cash") == (product.Cash ~= nil), `Product {product.Key}: Cash amount must match its kind`)
	assert((product.Kind == "Boost") == (product.Boost ~= nil), `Product {product.Key}: Boost must match its kind`)
	Monetization.ProductByKey[product.Key] = product
	if product.ProductId ~= 0 then
		Monetization.ProductById[product.ProductId] = product
	end
end

return Monetization
