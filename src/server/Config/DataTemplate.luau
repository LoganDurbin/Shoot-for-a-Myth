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

export type Data = {
	Cash: number,
	-- Keyed by a per-player unit uid (string), so entries can be removed
	-- without leaving gaps in an array.
	Units: { [string]: OwnedUnit },
	NextUnitUid: number,
	Stats: {
		SeriesStarted: number,
		Shots: number,
		Makes: number,
		CashOuts: number,
		BestSpot: number, -- furthest spot index made
	},
}

local DataTemplate: Data = {
	Cash = 0,
	Units = {},
	NextUnitUid = 1,
	Stats = {
		SeriesStarted = 0,
		Shots = 0,
		Makes = 0,
		CashOuts = 0,
		BestSpot = 0,
	},
}

return DataTemplate
