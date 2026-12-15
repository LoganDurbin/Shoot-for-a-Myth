--!strict
-- Adding eggs to a player's incubator. For use inside DataService.Mutate;
-- shared by the Eggs stall and the rotating shop.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local DataTemplate = require(ServerScriptService.Config.DataTemplate)
local Eggs = require(ReplicatedStorage.Shared.Config.Eggs)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)

local Incubator = {}

function Incubator.Count(data: DataTemplate.Data): number
	local count = 0
	for _ in data.Eggs do
		count += 1
	end
	return count
end

function Incubator.HasRoom(data: DataTemplate.Data): boolean
	return Incubator.Count(data) < Upgrades.EggSlots(data.Upgrades)
end

-- Adds the egg with its hatch time; the caller checks HasRoom and takes payment.
function Incubator.Add(data: DataTemplate.Data, egg: Eggs.EggInfo, now: number)
	local uid = tostring(data.NextEggUid)
	data.NextEggUid += 1
	data.Eggs[uid] = { EggId = egg.Id, BoughtAt = now, HatchesAt = now + egg.HatchSeconds }
end

return Incubator
