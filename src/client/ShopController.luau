--!strict
-- The local player's side of the rotating shop: opens it at the Shop stall,
-- keeps the server's view of the current rotation, and sends purchases.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local ShopUI = require(script.Parent.ShopUI)
local ShotUI = require(script.Parent.ShotUI)
local Cosmetics = require(ReplicatedStorage.Shared.Config.Cosmetics)
local Eggs = require(ReplicatedStorage.Shared.Config.Eggs)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)

local ERROR_COLOR = Color3.fromRGB(255, 110, 90)
local SUCCESS_COLOR = Color3.fromRGB(110, 235, 130)
local REASONS = {
	NotEnoughCash = "Not enough cash.",
	AlreadyOwned = "You already own that.",
	SoldOut = "Sold out! Someone got the last one.",
	LimitReached = "You've bought as many of those as you can this rotation.",
	IncubatorFull = "Your incubator is full. Hatch an egg first.",
	NotInShop = "The shop just changed. Take a look at the new items!",
}

local ShopController = {}

function ShopController.Start()
	local buyRemote = Remotes.Function("Shop_Buy")
	local getRemote = Remotes.Function("Shop_Get")

	local function apply(payload: any)
		if type(payload) == "table" and type(payload.Items) == "table" then
			ShopUI.SetState(payload)
		end
	end
	local function refresh()
		task.spawn(function()
			apply(getRemote:InvokeServer())
		end)
	end

	ShopUI.Mount({
		Buy = function(id)
			local result = buyRemote:InvokeServer(id)
			if type(result) == "table" and result.Ok then
				local name = if Eggs.ById[id] then Eggs.ById[id].Name else Cosmetics.ById[id].Name
				local where = if result.Kind == "Egg" then "It's in your incubator." else "Equip it in your Loadout."
				ShotUI.Toast(`Bought {name}! {where}`, SUCCESS_COLOR)
				return
			end
			local reason = if type(result) == "table" then result.Reason else nil
			ShotUI.Toast(REASONS[reason] or "Couldn't buy that right now.", ERROR_COLOR)
			if reason == "NotInShop" then
				refresh()
			end
		end,
		Refresh = refresh,
	})

	Remotes.Event("Shop_Update").OnClientEvent:Connect(apply)
	Remotes.Event("Upgrades_Update").OnClientEvent:Connect(function(payload)
		if type(payload) == "table" then
			ShopUI.SetRarityLuck((Upgrades.Luck(payload.Levels)))
		end
	end)
	refresh()

	ProximityPromptService.PromptTriggered:Connect(function(prompt, player)
		if player == Players.LocalPlayer and prompt:GetAttribute("StallId") == "Shop" then
			if ShopUI.IsStale() then
				refresh()
			end
			ShopUI.Open()
		end
	end)
end

return ShopController
