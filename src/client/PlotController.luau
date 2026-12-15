--!strict
-- The local player's side of plots: keeps a copy of their inventory from the
-- server, shows slot prompts only on their own plot, opens the unit picker on
-- an empty slot, and asks the server to place or pick up units.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlotUI = require(script.Parent.PlotUI)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local ShotUI = require(script.Parent.ShotUI)

local player = Players.LocalPlayer

local PROMPT_NAME = "SlotPrompt"
local REASONS = {
	SlotTaken = "That slot is already taken.",
	AlreadyPlaced = "That unit is already placed.",
	NotOwned = "You no longer own that unit.",
	NoSuchSlot = "That slot isn't on your plot.",
}

type Inventory = {
	Units: { [string]: { Id: string, Mutation: string } },
	Placed: { [string]: string },
}

local PlotController = {}

local inventory: Inventory? = nil
local prompts: { [ProximityPrompt]: true } = {}
local placeRemote: RemoteFunction
local pickUpRemote: RemoteFunction

local function isMine(prompt: ProximityPrompt): boolean
	local mine = player:GetAttribute("PlotIndex")
	return mine ~= nil and prompt:GetAttribute("PlotIndex") == mine
end

-- Slot prompts are created by the server for every plot; only the owner's
-- are shown. The server checks ownership again on every request.
local function updatePrompt(prompt: ProximityPrompt)
	prompt.Enabled = isMine(prompt)
end

local function trackPrompt(instance: Instance)
	if instance:IsA("ProximityPrompt") and instance.Name == PROMPT_NAME and not prompts[instance] then
		prompts[instance] = true
		updatePrompt(instance)
		instance.Destroying:Connect(function()
			prompts[instance] = nil
		end)
	end
end

local function unplacedUnits(): { PlotUI.Choice }
	local choices = {}
	if inventory == nil then
		return choices
	end
	local placed = {}
	for _, uid in inventory.Placed do
		placed[uid] = true
	end
	for uid, unit in inventory.Units do
		if not placed[uid] then
			table.insert(choices, { Uid = uid, Id = unit.Id, Mutation = unit.Mutation })
		end
	end
	return choices
end

local function report(result: any)
	if type(result) == "table" and result.Ok == false and result.Reason then
		ShotUI.Toast(REASONS[result.Reason] or "Couldn't do that right now.", Color3.fromRGB(255, 110, 90))
	end
end

local function onPromptTriggered(prompt: ProximityPrompt)
	local slotKey = prompt:GetAttribute("SlotKey")
	if type(slotKey) ~= "string" or not isMine(prompt) then
		return
	end
	local slot = prompt.Parent
	if slot and slot:GetAttribute("Occupied") == true then
		report(pickUpRemote:InvokeServer(slotKey))
		return
	end
	PlotUI.OpenPicker(unplacedUnits(), function(choice)
		report(placeRemote:InvokeServer(slotKey, choice.Uid))
	end)
end

function PlotController.Start()
	PlotUI.Mount()
	placeRemote = Remotes.Function("Plot_Place")
	pickUpRemote = Remotes.Function("Plot_PickUp")

	Remotes.Event("Inventory_Update").OnClientEvent:Connect(function(payload)
		inventory = payload
	end)
	Remotes.Event("Plot_Collected").OnClientEvent:Connect(function(amount)
		if type(amount) == "number" then
			ShotUI.Toast(`Collected ${amount}`, Color3.fromRGB(120, 230, 120))
		end
	end)
	task.spawn(function()
		local payload = Remotes.Function("Inventory_Get"):InvokeServer()
		if inventory == nil and payload ~= nil then
			inventory = payload
		end
	end)

	player:GetAttributeChangedSignal("PlotIndex"):Connect(function()
		for prompt in prompts do
			updatePrompt(prompt)
		end
	end)
	workspace.DescendantAdded:Connect(trackPrompt)
	for _, instance in workspace:GetDescendants() do
		trackPrompt(instance)
	end
	ProximityPromptService.PromptTriggered:Connect(onPromptTriggered)
end

return PlotController
