--!strict
-- Mutations, lowest to highest. Weights are relative (*tune*). IncomeMultiplier
-- is used by plot income in a later milestone.

export type MutationId = "None" | "Gold" | "Diamond" | "Rainbow"

export type MutationInfo = {
	Name: string,
	Weight: number,
	IncomeMultiplier: number,
	Color: Color3,
}

local Mutations = {}

Mutations.Order = { "None", "Gold", "Diamond", "Rainbow" } :: { MutationId }

Mutations.Info = {
	None = { Name = "Normal", Weight = 85, IncomeMultiplier = 1, Color = Color3.fromRGB(255, 255, 255) },
	Gold = { Name = "Gold", Weight = 10, IncomeMultiplier = 2, Color = Color3.fromRGB(255, 205, 50) },
	Diamond = { Name = "Diamond", Weight = 4, IncomeMultiplier = 4, Color = Color3.fromRGB(120, 230, 255) },
	Rainbow = { Name = "Rainbow", Weight = 1, IncomeMultiplier = 10, Color = Color3.fromRGB(255, 120, 220) },
} :: { [MutationId]: MutationInfo }

return Mutations
