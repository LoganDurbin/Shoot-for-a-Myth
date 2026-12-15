--!strict
-- Puts an "Open" ProximityPrompt on a hub stall's Interact part (tag Stall,
-- attribute StallId). The client opens the matching panel when it fires.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapTags = require(ReplicatedStorage.Shared.MapTags)

local StallPrompt = {}

function StallPrompt.Create(stallId: string, objectText: string)
	for _, part in CollectionService:GetTagged(MapTags.Stall) do
		if part:IsA("BasePart") and part:GetAttribute("StallId") == stallId then
			local prompt = Instance.new("ProximityPrompt")
			prompt.Name = "StallPrompt"
			prompt.ActionText = "Open"
			prompt.ObjectText = objectText
			prompt.HoldDuration = 0
			prompt.MaxActivationDistance = 12
			prompt.RequiresLineOfSight = false
			prompt:SetAttribute("StallId", stallId)
			prompt.Parent = part
		end
	end
end

return StallPrompt
