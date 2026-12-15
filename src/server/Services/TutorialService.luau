--!strict
-- Keeps each player's first-time guide step (shared Tutorial) on the player
-- attribute TutorialStep, from their saved stats. Nothing extra is saved.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local DataService = require(ServerScriptService.Services.DataService)
local Tutorial = require(ReplicatedStorage.Shared.Tutorial)

local TutorialService = {}

function TutorialService.Start()
	DataService.OnChanged(function(player, data)
		local step = Tutorial.StepFor({
			SeriesStarted = data.Stats.SeriesStarted,
			Makes = data.Stats.Makes,
			CashOuts = data.Stats.CashOuts,
			HasPlaced = next(data.Placed) ~= nil,
			Collects = data.Stats.Collects,
		})
		if player:GetAttribute("TutorialStep") ~= step then
			player:SetAttribute("TutorialStep", step)
		end
	end)
end

return TutorialService
