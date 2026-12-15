--!strict
-- The local player's side of cosmetics: keeps the server's cosmetic state,
-- opens the Shop and Ball Wheel at their stalls, and sends equip, buy and
-- spin requests.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local CosmeticUI = require(script.Parent.CosmeticUI)
local ShotUI = require(script.Parent.ShotUI)
local Cosmetics = require(ReplicatedStorage.Shared.Config.Cosmetics)
local Rarities = require(ReplicatedStorage.Shared.Config.Rarities)

local ERROR_COLOR = Color3.fromRGB(255, 110, 90)
local REASONS = {
	NotEnoughCash = "Not enough cash.",
	NotOwned = "You don't own that yet.",
	AlreadyOwned = "You already own that.",
}

local CosmeticController = {}

local function report(result: any): boolean
	if type(result) == "table" and result.Ok == true then
		return true
	end
	local reason = if type(result) == "table" then REASONS[result.Reason] else nil
	ShotUI.Toast(reason or "Couldn't do that right now.", ERROR_COLOR)
	return false
end

function CosmeticController.Start()
	local equipRemote = Remotes.Function("Cosmetic_Equip")
	local buyRemote = Remotes.Function("Cosmetic_Buy")
	local spinRemote = Remotes.Function("Wheel_Spin")

	CosmeticUI.Mount({
		Equip = function(id)
			report(equipRemote:InvokeServer(id))
		end,
		Buy = function(id)
			if report(buyRemote:InvokeServer(id)) then
				local item = Cosmetics.ById[id]
				ShotUI.Toast(`Bought {item.Name}! Equip it in your Loadout.`, Rarities.Info[item.Rarity].Color)
			end
		end,
		Spin = function()
			local result = spinRemote:InvokeServer()
			if not report(result) then
				return
			end
			CosmeticUI.PlaySpin(result.Id, function()
				local item = Cosmetics.ById[result.Id]
				local color = Rarities.Info[item.Rarity].Color
				if result.Duplicate then
					ShotUI.Toast(`{item.Name} Ball again: +${result.Refund} back`, color)
				else
					ShotUI.Toast(`You won the {item.Name} Ball!`, color)
				end
			end)
		end,
	})

	local function apply(payload: any)
		if type(payload) == "table" and type(payload.Owned) == "table" and type(payload.Equipped) == "table" then
			CosmeticUI.SetState(payload)
		end
	end
	Remotes.Event("Cosmetics_Update").OnClientEvent:Connect(apply)
	task.spawn(function()
		apply(Remotes.Function("Cosmetics_Get"):InvokeServer())
	end)

	ProximityPromptService.PromptTriggered:Connect(function(prompt, player)
		if player ~= Players.LocalPlayer then
			return
		end
		local stall = prompt:GetAttribute("StallId")
		if stall == "Shop" then
			CosmeticUI.OpenShop()
		elseif stall == "BallWheel" then
			CosmeticUI.OpenWheel()
		end
	end)
end

return CosmeticController
