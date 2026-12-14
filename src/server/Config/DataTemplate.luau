--!strict
-- Default shape of a player's saved data. New keys added here are filled into
-- existing profiles by Profile:Reconcile() on load.
--
-- Rules (from ProfileStore): only strings, numbers, booleans and plain tables.
-- No Instances, no Vector3/Color3/CFrame, no functions, no mixed or gapped arrays.
--
-- The fields below are placeholders until the core loop is decided.

export type Data = {
	Currency: number,
	Inventory: { [string]: number },
}

local DataTemplate: Data = {
	Currency = 0,
	Inventory = {},
}

return DataTemplate
