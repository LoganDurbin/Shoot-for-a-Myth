--!strict
-- The local player's side of eggs: keeps the server's incubator state,
-- opens the panel at the Eggs stall, sends buy and hatch requests, and
-- announces what hatched.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local EggUI = require(script.Parent.EggUI)
local ShotUI = require(script.Parent.ShotUI)
local Mutations = require(ReplicatedStorage.Shared.Config.Mutations)
local Rarities = require(ReplicatedStorage.Shared.Config.Rarities)
local Units = require(ReplicatedStorage.Shared.Config.Units)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)

local STALL_ID = "Eggs"
local ERROR_COLOR = Color3.fromRGB(255, 110, 90)
local REASONS = {
	NotEnoughCash = "Not enough cash.",
	IncubatorFull = "Your incubator is full. Hatch an egg or buy Egg Slots.",
	NotReady = "That egg isn't ready yet.",
}

local EggController = {}

local function report(result: any): boolean
	if type(result) == "table" and result.Ok == false then
		ShotUI.Toast(REASONS[result.Reason] or "Couldn't do that right now.", ERROR_COLOR)
		return false
	end
	return type(result) == "table" and result.Ok == true
end

local function announce(unit: any)
	local info = Units.ById[unit.Id]
	local rarity = Rarities.Info[unit.Rarity]
	local mutation = Mutations.Info[unit.Mutation]
	if info == nil or rarity == nil then
		return
	end
	local prefix = if mutation and unit.Mutation ~= "None" then `{mutation.Name} ` else ""
	ShotUI.Toast(`Hatched {prefix}{rarity.Name} {info.Name}!`, rarity.Color)
end

function EggController.Start()
	local buyRemote = Remotes.Function("Egg_Buy")
	local hatchRemote = Remotes.Function("Egg_Hatch")
	EggUI.Mount({
		Buy = function(eggId)
			report(buyRemote:InvokeServer(eggId))
		end,
		Hatch = function(uid)
			local result = hatchRemote:InvokeServer(uid)
			if report(result) then
				announce(result.Unit)
			end
		end,
	})

	Remotes.Event("Eggs_Update").OnClientEvent:Connect(function(payload)
		if type(payload) == "table" then
			EggUI.SetState(payload)
		end
	end)
	-- Roll Luck comes with the upgrade state.
	Remotes.Event("Upgrades_Update").OnClientEvent:Connect(function(payload)
		if type(payload) == "table" then
			EggUI.SetRarityLuck((Upgrades.Luck(payload.Levels)))
		end
	end)
	task.spawn(function()
		local eggs = Remotes.Function("Eggs_Get"):InvokeServer()
		if type(eggs) == "table" then
			EggUI.SetState(eggs)
		end
		local upgrades = Remotes.Function("Upgrades_Get"):InvokeServer()
		if type(upgrades) == "table" then
			EggUI.SetRarityLuck((Upgrades.Luck(upgrades.Levels)))
		end
	end)

	ProximityPromptService.PromptTriggered:Connect(function(prompt, player)
		if player == Players.LocalPlayer and prompt:GetAttribute("StallId") == STALL_ID then
			EggUI.Open()
		end
	end)
end

return EggController
