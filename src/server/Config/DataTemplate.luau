--!strict
-- Default shape of a player's saved data. New keys added here are filled into
-- existing profiles by Profile:Reconcile() on load.
--
-- Rules (from ProfileStore): only strings, numbers, booleans and plain tables.
-- No Instances, no Vector3/Color3/CFrame, no functions, no mixed or gapped arrays.

export type OwnedUnit = {
	Id: string, -- key into shared Config/Units
	Mutation: string, -- key into shared Config/Mutations
	ObtainedAt: number, -- os.time()
}

export type IncubatingEgg = {
	EggId: string, -- key into shared Config/Eggs
	BoughtAt: number, -- os.time()
	HatchesAt: number, -- os.time() when it may be hatched
}

export type Data = {
	Cash: number,
	-- Keyed by a per-player unit uid (string), so entries can be removed
	-- without leaving gaps in an array.
	Units: { [string]: OwnedUnit },
	NextUnitUid: number,
	-- Units placed on the player's plot: slot key ("<floor>-<slot>", e.g. "1-3")
	-- to unit uid. Plots are assigned per server, so placements are kept by
	-- slot, not by plot.
	Placed: { [string]: string },
	-- Plot income not yet collected, as of IncomeSince (os.time()). Income
	-- since then is worked out from the placed units when needed, so nothing
	-- ticks on the server. See shared Income.
	IncomeBanked: number,
	IncomeSince: number,
	-- Eggs in the incubator, keyed by a per-player egg uid. At most
	-- Upgrades.EggSlots at once; the unit is rolled when hatched.
	Eggs: { [string]: IncubatingEgg },
	NextEggUid: number,
	-- Upgrade id (shared Config/Upgrades) to level bought.
	Upgrades: { [string]: number },
	-- Spot index a series starts from; at most Upgrades.MaxStartSpot.
	StartSpot: number,
	-- Rebirths done (shared Config/Rebirth). Each resets cash and upgrades
	-- for a permanent income and luck bonus.
	Rebirths: number,
	-- Furthest stage a series has stepped into (shared Config/Spots Stages);
	-- each stage reached adds its Roll Luck bonus. Kept on rebirth.
	StageReached: number,
	-- Daily goals (shared Config/Daily; days are os.time() // DAY_SECONDS).
	-- Day: the day quests were last rolled; Baseline: Stats values when it
	-- began; Claimed: quest id to true. LoginDay: day the login reward was
	-- last claimed; Streak: consecutive days claimed. PendingEggs: streak
	-- eggs won while the incubator was full, added once there is room.
	Daily: {
		Day: number,
		Baseline: { [string]: number },
		Claimed: { [string]: boolean },
		LoginDay: number,
		Streak: number,
		PendingEggs: number,
	},
	-- Cosmetics (shared Config/Cosmetics). Defaults are owned without being
	-- listed. Equipped: category ("Ball", "Trail", "Explosion") to item id.
	Cosmetics: {
		Owned: { [string]: boolean },
		Equipped: { [string]: string },
	},
	-- Eggs bought in the current shop rotation (shared ShopRotation), to
	-- enforce PLAYER_LIMIT. Reset when Rotation is not the current one.
	ShopPurchases: {
		Rotation: number,
		Counts: { [string]: number },
	},
	-- Robux purchases (shared Config/Monetization). Receipts: purchase id to
	-- os.time() granted, so a receipt is never granted twice (pruned to the
	-- newest RECEIPT_LOG_SIZE). BoughtCurrency: ever bought cash with Robux,
	-- which makes their egg and wheel purchases paid random items. Passes:
	-- gamepass key to owned, refreshed from Roblox on join. Boosts: boost key
	-- to its latest window (os.time()).
	Robux: {
		Receipts: { [string]: number },
		BoughtCurrency: boolean,
		Passes: { [string]: boolean },
		Boosts: { [string]: { Start: number, End: number } },
		-- Second Chances bought and not yet used.
		SecondChances: number,
		-- Featured product key to the beast it was offered for when its
		-- prompt opened, so a late receipt grants what the player saw.
		FeaturedPending: { [string]: string },
	},
	-- The Index (shared Index): "<unitId>:<mutation>" to true for every unit
	-- and mutation ever obtained, kept when units are sold.
	Index: { [string]: boolean },
	Stats: {
		SeriesStarted: number,
		Shots: number,
		Makes: number,
		CashOuts: number,
		BestSpot: number, -- furthest spot index made
		EggsHatched: number,
		WheelSpins: number,
		LongestSeries: number, -- most makes in one series
		BestPull: number, -- best unit rolled, as a PullScore (rarity, then index, then mutation)
		Collects: number, -- income collected from the pad (not Auto-Collect)
	},
}

local DataTemplate: Data = {
	Cash = 0,
	Units = {},
	NextUnitUid = 1,
	Placed = {},
	IncomeBanked = 0,
	IncomeSince = 0,
	Eggs = {},
	NextEggUid = 1,
	Upgrades = {},
	StartSpot = 1,
	Cosmetics = {
		Owned = {},
		Equipped = {},
	},
	ShopPurchases = {
		Rotation = 0,
		Counts = {},
	},
	Robux = {
		Receipts = {},
		BoughtCurrency = false,
		Passes = {},
		Boosts = {},
		SecondChances = 0,
		FeaturedPending = {},
	},
	Index = {},
	Rebirths = 0,
	StageReached = 1,
	Daily = { Day = 0, Baseline = {}, Claimed = {}, LoginDay = 0, Streak = 0, PendingEggs = 0 },
	Stats = {
		SeriesStarted = 0,
		Shots = 0,
		Makes = 0,
		CashOuts = 0,
		BestSpot = 0,
		EggsHatched = 0,
		WheelSpins = 0,
		LongestSeries = 0,
		BestPull = 0,
		Collects = 0,
	},
}

return DataTemplate
