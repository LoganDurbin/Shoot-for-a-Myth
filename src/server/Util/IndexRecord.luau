--!strict
-- Adds a unit and mutation to a player's Index (shared Index), inside
-- DataService.Mutate. Income is banked first whenever the entry completes a
-- rarity set (the income rate goes up from now, not retroactively), and the
-- full-Index cosmetic is granted when the last entry is found.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local DataTemplate = require(ServerScriptService.Config.DataTemplate)
local Income = require(ReplicatedStorage.Shared.Income)
local Index = require(ReplicatedStorage.Shared.Index)

local IndexRecord = {}

-- Returns true if the entry is new.
function IndexRecord.Discover(data: DataTemplate.Data, unitId: string, mutation: string, now: number): boolean
	local key = Index.Key(unitId, mutation)
	if data.Index[key] then
		return false
	end
	local pending = Income.Pending(data, now)
	local before = Index.IncomeMultiplier(data.Index)
	data.Index[key] = true
	if Index.IncomeMultiplier(data.Index) ~= before then
		data.IncomeBanked = pending
		data.IncomeSince = now
	end
	if Index.IsComplete(data.Index) then
		data.Cosmetics.Owned[Index.FULL_REWARD] = true
	end
	return true
end

return IndexRecord
