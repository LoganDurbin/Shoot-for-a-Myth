--!strict
-- Selling units for cash. A unit placed on the plot must be picked up
-- first. The price is shared Income.SellValue, so the panel shows exactly
-- what the server pays.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local DataService = require(ServerScriptService.Services.DataService)
local Net = require(ServerScriptService.Services.Net)
local Income = require(ReplicatedStorage.Shared.Income)

local REMOTE_LIMIT = { Capacity = 6, RefillPerSecond = 3 }
local MAX_PER_REQUEST = 100
local MAX_UID_LENGTH = 12

local InventoryService = {}

-- Accepts an array of 1..MAX_PER_REQUEST distinct uid strings.
local function readUids(value: unknown): { string }?
	if type(value) ~= "table" then
		return nil
	end
	local list = value :: { [any]: any }
	local count = #list
	if count < 1 or count > MAX_PER_REQUEST then
		return nil
	end
	local seen: { [string]: boolean } = {}
	local uids: { string } = {}
	for key, uid in list do
		if type(key) ~= "number" or type(uid) ~= "string" or #uid > MAX_UID_LENGTH or seen[uid] then
			return nil
		end
		seen[uid] = true
		table.insert(uids, uid)
	end
	if #uids ~= count then
		return nil -- a gapped or mixed table
	end
	return uids
end

local function sell(player: Player, value: unknown)
	local uids = readUids(value)
	if uids == nil then
		return { Ok = false, Reason = "BadRequest" }
	end
	local sold, earned = 0, 0
	local ok = DataService.Mutate(player, function(data)
		local placed: { [string]: boolean } = {}
		for _, uid in data.Placed do
			placed[uid] = true
		end
		for _, uid in uids do
			local unit = data.Units[uid]
			if unit and not placed[uid] then
				local price = Income.SellValue(unit)
				data.Units[uid] = nil
				data.Cash += price
				sold += 1
				earned += price
			end
		end
	end)
	if not ok then
		return { Ok = false, Reason = "SaveFailed" }
	end
	if sold == 0 then
		return { Ok = false, Reason = "NothingToSell" }
	end
	return { Ok = true, Sold = sold, Earned = earned }
end

function InventoryService.Start()
	Net.HandleFunction("Unit_Sell", REMOTE_LIMIT, sell)
end

return InventoryService
