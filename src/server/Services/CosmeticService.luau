--!strict
-- Cosmetics: owning and equipping balls, trails and explosions, the cash
-- shop at the Shop stall, and the ball wheel at the BallWheel stall.
-- Equipped items are copied to player attributes (Cosmetics.AttributeName)
-- so every client draws each player's shots with them.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local DataService = require(ServerScriptService.Services.DataService)
local Net = require(ServerScriptService.Services.Net)
local StallPrompt = require(ServerScriptService.Util.StallPrompt)
local WeightedRandom = require(ServerScriptService.Util.WeightedRandom)

local BallWheel = require(ReplicatedStorage.Shared.Config.BallWheel)
local Cosmetics = require(ReplicatedStorage.Shared.Config.Cosmetics)

type Data = DataService.Data

local REMOTE_LIMIT = { Capacity = 6, RefillPerSecond = 3 }
local MAX_ID_LENGTH = 40

for _, entry in BallWheel.Entries do
	local item = Cosmetics.ById[entry.Id]
	assert(item and item.Category == "Ball" and item.Source == "Wheel", `Wheel entry {entry.Id} must be a Wheel ball`)
end

local CosmeticService = {}

local rng = Random.new()
local update: RemoteEvent

local function owns(data: Data, item: Cosmetics.Item): boolean
	return item.Source == "Default" or data.Cosmetics.Owned[item.Id] == true
end

local function payload(data: Data): { [string]: any }
	local equipped = {}
	for _, category in Cosmetics.Categories do
		equipped[category] = Cosmetics.Resolve(category, data.Cosmetics.Equipped[category]).Id
	end
	return {
		Owned = table.clone(data.Cosmetics.Owned),
		Equipped = equipped,
		Cash = data.Cash,
	}
end

local function readItem(id: unknown): Cosmetics.Item?
	if type(id) ~= "string" or #id > MAX_ID_LENGTH then
		return nil
	end
	return Cosmetics.ById[id]
end

local function equip(player: Player, id: unknown)
	local item = readItem(id)
	if item == nil then
		return { Ok = false, Reason = "BadRequest" }
	end
	local reason: string? = nil
	local ok = DataService.Mutate(player, function(data)
		if not owns(data, item) then
			reason = "NotOwned"
			return
		end
		data.Cosmetics.Equipped[item.Category] = item.Id
	end)
	if reason then
		return { Ok = false, Reason = reason }
	end
	return { Ok = ok }
end

local function buy(player: Player, id: unknown)
	local item = readItem(id)
	if item == nil or item.Source ~= "Shop" or item.Price == nil then
		return { Ok = false, Reason = "BadRequest" }
	end
	local price = item.Price :: number
	local reason: string? = nil
	local ok = DataService.Mutate(player, function(data)
		if owns(data, item) then
			reason = "AlreadyOwned"
			return
		end
		if data.Cash < price then
			reason = "NotEnoughCash"
			return
		end
		data.Cash -= price
		data.Cosmetics.Owned[item.Id] = true
	end)
	if reason then
		return { Ok = false, Reason = reason }
	end
	return { Ok = ok }
end

local function spin(player: Player)
	local id = WeightedRandom.pick(rng, BallWheel.Odds())
	local reason: string? = nil
	local duplicate = false
	local refund = 0
	local ok = DataService.Mutate(player, function(data)
		if data.Cash < BallWheel.SPIN_PRICE then
			reason = "NotEnoughCash"
			return
		end
		data.Cash -= BallWheel.SPIN_PRICE
		data.Stats.WheelSpins += 1
		if data.Cosmetics.Owned[id] then
			duplicate = true
			refund = math.floor(BallWheel.SPIN_PRICE * BallWheel.DUPLICATE_REFUND)
			data.Cash += refund
		else
			data.Cosmetics.Owned[id] = true
		end
	end)
	if reason then
		return { Ok = false, Reason = reason }
	end
	if not ok then
		return { Ok = false, Reason = "SaveFailed" }
	end
	return { Ok = true, Id = id, Duplicate = duplicate, Refund = refund }
end

local function get(player: Player)
	local data = DataService.GetSnapshot(player)
	return if data then payload(data) else nil
end

local function setAttributes(player: Player, data: Data)
	for _, category in Cosmetics.Categories do
		local id = Cosmetics.Resolve(category, data.Cosmetics.Equipped[category]).Id
		local name = Cosmetics.AttributeName(category)
		if player:GetAttribute(name) ~= id then
			player:SetAttribute(name, id)
		end
	end
end

function CosmeticService.Start()
	update = Net.ServerToClient("Cosmetics_Update")
	Net.HandleFunction("Cosmetic_Equip", REMOTE_LIMIT, equip)
	Net.HandleFunction("Cosmetic_Buy", REMOTE_LIMIT, buy)
	Net.HandleFunction("Wheel_Spin", REMOTE_LIMIT, spin)
	Net.HandleFunction("Cosmetics_Get", REMOTE_LIMIT, get)
	StallPrompt.Create("Shop", "Shop")
	StallPrompt.Create("BallWheel", "Ball Wheel")

	DataService.OnChanged(function(player, data)
		if player.Parent == Players then
			setAttributes(player, data)
			update:FireClient(player, payload(data))
		end
	end)
end

return CosmeticService
