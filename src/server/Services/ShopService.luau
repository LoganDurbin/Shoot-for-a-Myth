--!strict
-- The rotating shop at the Shop stall (shared ShopRotation): buys a
-- cosmetic or a shop-only egg from the current rotation with in-game cash.
-- Cosmetics are owned once; each egg can be bought EGG_LIMIT times per
-- rotation and goes into the incubator.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local DataService = require(ServerScriptService.Services.DataService)
local Net = require(ServerScriptService.Services.Net)
local Incubator = require(ServerScriptService.Util.Incubator)
local StallPrompt = require(ServerScriptService.Util.StallPrompt)

local Shared = ReplicatedStorage.Shared
local Eggs = require(Shared.Config.Eggs)
local ShopRotation = require(Shared.ShopRotation)

type Data = DataService.Data

local REMOTE_LIMIT = { Capacity = 6, RefillPerSecond = 3 }
local MAX_ID_LENGTH = 40

local ShopService = {}

local update: RemoteEvent

-- Egg purchases in this rotation.
local function boughtCounts(data: Data, rotation: number): { [string]: number }
	if data.ShopPurchases.Rotation ~= rotation then
		return {}
	end
	return data.ShopPurchases.Counts
end

local function payload(data: Data): { [string]: any }
	local rotation = ShopRotation.Index(os.time())
	local owned = {}
	for _, entry in ShopRotation.Items(rotation) do
		if entry.Kind == "Cosmetic" and data.Cosmetics.Owned[entry.Id] then
			owned[entry.Id] = true
		end
	end
	return {
		Rotation = rotation,
		EndsAt = ShopRotation.EndsAt(rotation),
		Items = ShopRotation.Items(rotation),
		Bought = table.clone(boughtCounts(data, rotation)),
		Owned = owned,
		IncubatorFull = not Incubator.HasRoom(data),
		Cash = data.Cash,
	}
end

local function buy(player: Player, id: unknown)
	if type(id) ~= "string" or #id > MAX_ID_LENGTH then
		return { Ok = false, Reason = "BadRequest" }
	end
	local rotation = ShopRotation.Index(os.time())
	local entry = ShopRotation.Find(rotation, id)
	if entry == nil then
		-- Not in this rotation (it may have just changed).
		return { Ok = false, Reason = "NotInShop" }
	end

	local reason: string? = nil
	local ok = DataService.Mutate(player, function(data)
		if data.Cash < entry.Price then
			reason = "NotEnoughCash"
			return
		end
		if entry.Kind == "Cosmetic" then
			if data.Cosmetics.Owned[entry.Id] then
				reason = "AlreadyOwned"
				return
			end
			data.Cosmetics.Owned[entry.Id] = true
		else
			if data.ShopPurchases.Rotation ~= rotation then
				data.ShopPurchases.Rotation = rotation
				data.ShopPurchases.Counts = {}
			end
			local count = data.ShopPurchases.Counts[entry.Id] or 0
			if count >= ShopRotation.EGG_LIMIT then
				reason = "SoldOut"
				return
			end
			if not Incubator.HasRoom(data) then
				reason = "IncubatorFull"
				return
			end
			data.ShopPurchases.Counts[entry.Id] = count + 1
			Incubator.Add(data, Eggs.ById[entry.Id], os.time())
		end
		data.Cash -= entry.Price
	end)
	if reason then
		return { Ok = false, Reason = reason }
	end
	return { Ok = ok, Kind = entry.Kind }
end

local function get(player: Player)
	local data = DataService.GetSnapshot(player)
	return if data then payload(data) else nil
end

function ShopService.Start()
	update = Net.ServerToClient("Shop_Update")
	Net.HandleFunction("Shop_Buy", REMOTE_LIMIT, buy)
	Net.HandleFunction("Shop_Get", REMOTE_LIMIT, get)
	StallPrompt.Create("Shop", "Shop")

	DataService.OnChanged(function(player, data)
		if player.Parent == Players then
			update:FireClient(player, payload(data))
		end
	end)
end

return ShopService
