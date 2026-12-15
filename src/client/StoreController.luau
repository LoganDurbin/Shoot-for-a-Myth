--!strict
-- The local player's side of the Robux Store: keeps the server's view of
-- their passes, boosts and policy, and asks the server to open purchase
-- prompts (the server checks what they may buy).

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Monetization = require(ReplicatedStorage.Shared.Config.Monetization)
local ShotUI = require(script.Parent.ShotUI)
local StoreUI = require(script.Parent.StoreUI)

local ERROR_COLOR = Color3.fromRGB(255, 110, 90)
local THANKS_COLOR = Color3.fromRGB(255, 205, 60)
local REASONS = {
	AlreadyOwned = "You already own that.",
	NotAvailable = "That isn't on sale yet.",
	Restricted = "That isn't available in your region.",
	NotLoaded = "Your data is still loading.",
}

local VIP_TAG = '<font color="#FFD23C">[VIP]</font> '

local StoreController = {}

-- The VIP pass's chat tag, from the VIP attribute the server sets.
local function tagVipMessages()
	TextChatService.OnIncomingMessage = function(message: TextChatMessage)
		local source = message.TextSource
		local speaker = source and Players:GetPlayerByUserId(source.UserId)
		if speaker and speaker:GetAttribute("VIP") == true then
			local properties = Instance.new("TextChatMessageProperties")
			properties.PrefixText = VIP_TAG .. message.PrefixText
			return properties
		end
		return nil
	end
end

function StoreController.Start()
	tagVipMessages()
	local promptRemote = Remotes.Function("Store_Prompt")
	local function apply(payload: any)
		if type(payload) == "table" and type(payload.Passes) == "table" then
			StoreUI.SetState(payload)
		end
	end

	StoreUI.Mount({
		Buy = function(key)
			local result = promptRemote:InvokeServer(key)
			if type(result) == "table" and result.Ok then
				return
			end
			local reason = if type(result) == "table" then result.Reason else nil
			ShotUI.Toast(REASONS[reason] or "Couldn't open that purchase.", ERROR_COLOR)
		end,
	})

	Remotes.Event("Store_Update").OnClientEvent:Connect(apply)
	task.spawn(function()
		apply(Remotes.Function("Store_Get"):InvokeServer())
	end)

	MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId, productId, purchased)
		local product = Monetization.ProductById[productId]
		if purchased and userId == Players.LocalPlayer.UserId and product then
			ShotUI.Toast(`Thanks! {product.Name} is yours.`, THANKS_COLOR)
		end
	end)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		local pass = Monetization.PassById[passId]
		if purchased and player == Players.LocalPlayer and pass then
			ShotUI.Toast(`Thanks! {pass.Name} is yours.`, THANKS_COLOR)
		end
	end)
end

return StoreController
