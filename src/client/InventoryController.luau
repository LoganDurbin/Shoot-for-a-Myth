--!strict
-- The local player's side of the Beasts panel: keeps the inventory the
-- server sends and sends sell requests.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local InventoryUI = require(script.Parent.InventoryUI)
local ShotUI = require(script.Parent.ShotUI)

local SOLD_COLOR = Color3.fromRGB(255, 205, 60)
local ERROR_COLOR = Color3.fromRGB(255, 110, 90)

local InventoryController = {}

local function formatCash(amount: number): string
	local digits = tostring(math.floor(amount)):reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return "$" .. digits:gsub("^,", "")
end

function InventoryController.Start()
	local sellRemote = Remotes.Function("Unit_Sell")
	InventoryUI.Mount({
		Sell = function(uids)
			local result = sellRemote:InvokeServer(uids)
			if type(result) ~= "table" or not result.Ok then
				ShotUI.Toast("Couldn't sell that right now.", ERROR_COLOR)
				return
			end
			local what = if result.Sold == 1 then "a beast" else `{result.Sold} beasts`
			ShotUI.Toast(`Sold {what} for {formatCash(result.Earned)}`, SOLD_COLOR)
		end,
	})

	local function apply(payload: any)
		if type(payload) == "table" and type(payload.Units) == "table" and type(payload.Placed) == "table" then
			InventoryUI.SetInventory(payload)
		end
	end
	Remotes.Event("Inventory_Update").OnClientEvent:Connect(apply)
	task.spawn(function()
		apply(Remotes.Function("Inventory_Get"):InvokeServer())
	end)
end

return InventoryController
