--!strict
-- Applies one rebirth to a player's data, inside DataService.Mutate (shared
-- Config/Rebirth): cash, uncollected plot income, upgrades and the starting
-- spot reset; the rebirth count goes up and the first-rebirth cosmetic is
-- granted. Units, placements, the Index, cosmetics, eggs and Robux items are
-- kept. Returns a reason when the rebirth is refused.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local DataTemplate = require(ServerScriptService.Config.DataTemplate)
local Rebirth = require(ReplicatedStorage.Shared.Config.Rebirth)

local RebirthReset = {}

-- `expected`: the rebirth count the player confirmed, so a stale panel can't
-- rebirth twice.
function RebirthReset.Apply(data: DataTemplate.Data, expected: number, now: number): string?
	if data.Rebirths ~= expected then
		return "BadRequest"
	end
	if data.Cash < Rebirth.Cost(data.Rebirths) then
		return "NotEnoughCash"
	end
	data.Cash = 0
	data.IncomeBanked = 0
	data.IncomeSince = now
	data.Upgrades = {}
	data.StartSpot = 1
	data.Rebirths += 1
	data.Cosmetics.Owned[Rebirth.FIRST_REWARD] = true
	return nil
end

return RebirthReset
