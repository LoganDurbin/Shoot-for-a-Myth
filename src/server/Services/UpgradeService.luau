--!strict
-- Upgrades bought with in-game cash, and the starting-spot choice. Opened
-- from the Upgrades stall in the hub. Effects are read where they apply
-- (ShotService for the shot and luck, shared Income for plot income) through
-- shared Config/Upgrades, so the server and the panel use the same numbers.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local DataService = require(ServerScriptService.Services.DataService)
local Net = require(ServerScriptService.Services.Net)

local Shared = ReplicatedStorage.Shared
local Income = require(Shared.Income)
local MapTags = require(Shared.MapTags)
local Spots = require(Shared.Config.Spots)
local Upgrades = require(Shared.Config.Upgrades)

type Data = DataService.Data

local REMOTE_LIMIT = { Capacity = 6, RefillPerSecond = 3 }
local STALL_ID = "Upgrades"
-- Upgrades that change plot income: bank what has accrued at the old rate
-- (and under the old cap) before the level changes.
local AFFECTS_INCOME = { IncomeMultiplier = true, OfflineCap = true }

local UpgradeService = {}

local update: RemoteEvent

local function payload(data: Data): { [string]: any }
	return {
		Levels = table.clone(data.Upgrades),
		StartSpot = data.StartSpot,
		BestSpot = data.Stats.BestSpot,
		Cash = data.Cash,
	}
end

local function buy(player: Player, id: unknown)
	if type(id) ~= "string" or Upgrades.ById[id] == nil then
		return { Ok = false, Reason = "BadRequest" }
	end
	local upgradeId = id :: Upgrades.UpgradeId
	local reason: string? = nil
	local ok = DataService.Mutate(player, function(data)
		local level = Upgrades.Level(data.Upgrades, upgradeId)
		local cost = Upgrades.NextCost(data.Upgrades, upgradeId)
		if cost == nil then
			reason = "MaxLevel"
			return
		end
		if upgradeId == "StartingSpot" and data.Stats.BestSpot < level + 2 then
			-- The next start spot must have been made from at least once.
			reason = "SpotNotReached"
			return
		end
		if data.Cash < cost then
			reason = "NotEnoughCash"
			return
		end
		if AFFECTS_INCOME[upgradeId] then
			local now = os.time()
			data.IncomeBanked = Income.Pending(data, now)
			data.IncomeSince = now
		end
		data.Cash -= cost
		data.Upgrades[upgradeId] = level + 1
	end)
	if reason then
		return { Ok = false, Reason = reason }
	end
	return { Ok = ok }
end

local function setStartSpot(player: Player, index: unknown)
	if type(index) ~= "number" or index ~= math.floor(index) or index < 1 or index > #Spots.List then
		return { Ok = false, Reason = "BadRequest" }
	end
	local reason: string? = nil
	local ok = DataService.Mutate(player, function(data)
		if index > Upgrades.MaxStartSpot(data.Upgrades) then
			reason = "Locked"
			return
		end
		data.StartSpot = index
	end)
	if reason then
		return { Ok = false, Reason = reason }
	end
	return { Ok = ok }
end

local function get(player: Player)
	local data = DataService.GetSnapshot(player)
	return if data then payload(data) else nil
end

local function setUpStall()
	for _, part in CollectionService:GetTagged(MapTags.Stall) do
		if part:IsA("BasePart") and part:GetAttribute("StallId") == STALL_ID then
			local prompt = Instance.new("ProximityPrompt")
			prompt.Name = "StallPrompt"
			prompt.ActionText = "Open"
			prompt.ObjectText = "Upgrades"
			prompt.HoldDuration = 0
			prompt.MaxActivationDistance = 12
			prompt.RequiresLineOfSight = false
			prompt:SetAttribute("StallId", STALL_ID)
			prompt.Parent = part
		end
	end
end

function UpgradeService.Start()
	update = Net.ServerToClient("Upgrades_Update")
	Net.HandleFunction("Upgrade_Buy", REMOTE_LIMIT, buy)
	Net.HandleFunction("Upgrade_SetStartSpot", REMOTE_LIMIT, setStartSpot)
	Net.HandleFunction("Upgrades_Get", REMOTE_LIMIT, get)
	setUpStall()

	DataService.OnChanged(function(player, data)
		if player.Parent == Players then
			update:FireClient(player, payload(data))
		end
	end)
end

return UpgradeService
