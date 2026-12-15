--!strict
-- Adding eggs to a player's incubator. For use inside DataService.Mutate;
-- shared by the Eggs stall and the rotating shop.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local DataTemplate = require(ServerScriptService.Config.DataTemplate)
local Eggs = require(ReplicatedStorage.Shared.Config.Eggs)
local Events = require(ReplicatedStorage.Shared.Events)
local Perks = require(ReplicatedStorage.Shared.Perks)

local Incubator = {}

function Incubator.Count(data: DataTemplate.Data): number
	local count = 0
	for _ in data.Eggs do
		count += 1
	end
	return count
end

function Incubator.HasRoom(data: DataTemplate.Data): boolean
	return Incubator.Count(data) < Perks.EggSlots(data)
end

-- The hatch time of an egg added at `now` (shortened by a Quick Hatch event).
function Incubator.HatchSeconds(egg: Eggs.EggInfo, now: number): number
	local event = Events.Multipliers(now)
	return math.ceil(egg.HatchSeconds * (if event then event.HatchTime else 1))
end

-- Adds the egg with its hatch time; the caller checks HasRoom and takes payment.
function Incubator.Add(data: DataTemplate.Data, egg: Eggs.EggInfo, now: number)
	local uid = tostring(data.NextEggUid)
	data.NextEggUid += 1
	data.Eggs[uid] = { EggId = egg.Id, BoughtAt = now, HatchesAt = now + Incubator.HatchSeconds(egg, now) }
end

return Incubator
