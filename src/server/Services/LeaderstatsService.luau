--!strict
-- Mirrors saved values into the player list (leaderstats). Display only:
-- these values are written by the server from saved data, never read back.

local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")

local DataService = require(ServerScriptService.Services.DataService)

local LeaderstatsService = {}

local function getCashValue(player: Player): IntValue
	local folder = player:FindFirstChild("leaderstats")
	if folder == nil then
		folder = Instance.new("Folder")
		folder.Name = "leaderstats"
		folder.Parent = player
	end
	local cash = folder:FindFirstChild("Cash") :: IntValue?
	if cash == nil then
		local value = Instance.new("IntValue")
		value.Name = "Cash"
		value.Parent = folder
		return value
	end
	return cash
end

function LeaderstatsService.Start()
	DataService.OnChanged(function(player, data)
		if player.Parent == Players then
			getCashValue(player).Value = data.Cash
		end
	end)
end

return LeaderstatsService
