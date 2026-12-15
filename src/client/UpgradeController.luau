--!strict
-- The local player's side of upgrades: keeps the server's upgrade state,
-- opens the panel at the Upgrades stall, sends purchase requests, and gives
-- the shot interface the player's luck so shown odds include it.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local BallVisual = require(script.Parent.BallVisual)
local HoopVisual = require(script.Parent.HoopVisual)
local ShotUI = require(script.Parent.ShotUI)
local PerkState = require(script.Parent.PerkState)
local UpgradeUI = require(script.Parent.UpgradeUI)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)

local STALL_ID = "Upgrades"
local REASONS = {
	NotEnoughCash = "Not enough cash.",
	MaxLevel = "That upgrade is maxed.",
	SpotNotReached = "Make a shot from that spot first.",
	Locked = "Unlock that spot with Starting Spot first.",
	InStance = "Leave the court first.",
}

local UpgradeController = {}

local function report(result: any)
	if type(result) == "table" and result.Ok == false and result.Reason then
		ShotUI.Toast(REASONS[result.Reason] or "Couldn't do that right now.", Color3.fromRGB(255, 110, 90))
	end
end

local function apply(payload: any)
	if type(payload) ~= "table" then
		return
	end
	UpgradeUI.SetState(payload)
	HoopVisual.SetScale(Upgrades.RimScale(payload.Levels))
	BallVisual.SetScale(Upgrades.BallScale(payload.Levels))
end

function UpgradeController.Start()
	HoopVisual.Start()
	-- Cash-out odds include Roll Luck and the Luck boost.
	PerkState.OnLuckChanged(function(rarityLuck)
		ShotUI.SetRarityLuck(rarityLuck)
	end)
	local buyRemote = Remotes.Function("Upgrade_Buy")
	local startRemote = Remotes.Function("Upgrade_SetStartSpot")
	local rebirthRemote = Remotes.Function("Rebirth")
	UpgradeUI.Mount({
		Buy = function(id)
			report(buyRemote:InvokeServer(id))
		end,
		Rebirth = function(count)
			local result = rebirthRemote:InvokeServer(count)
			report(result)
			if type(result) == "table" and result.Ok then
				ShotUI.Toast(
					`Rebirth {count + 1}! Your income and luck are permanently higher.`,
					Color3.fromRGB(190, 140, 255)
				)
			end
		end,
		SetStartSpot = function(index)
			report(startRemote:InvokeServer(index))
		end,
	})

	Remotes.Event("Upgrades_Update").OnClientEvent:Connect(apply)
	task.spawn(function()
		apply(Remotes.Function("Upgrades_Get"):InvokeServer())
	end)

	ProximityPromptService.PromptTriggered:Connect(function(prompt, player)
		if player == Players.LocalPlayer and prompt:GetAttribute("StallId") == STALL_ID then
			UpgradeUI.Open()
		end
	end)
end

return UpgradeController
