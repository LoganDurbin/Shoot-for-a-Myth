--!strict
-- Eggs: bought with in-game cash at the Eggs stall, incubated on server
-- timestamps (so they keep hatching while the player is offline), and
-- hatched by the player once ready. The unit is rolled at hatch time with
-- the player's luck, from odds shown in the panel before purchase.
--
-- Eggs cost in-game cash only. If cash ever becomes buyable with Robux,
-- eggs become paid random items and need the PolicyService check.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local DataService = require(ServerScriptService.Services.DataService)
local Net = require(ServerScriptService.Services.Net)
local StallPrompt = require(ServerScriptService.Util.StallPrompt)
local UnitRoll = require(ServerScriptService.Util.UnitRoll)

local Shared = ReplicatedStorage.Shared
local Eggs = require(Shared.Config.Eggs)
local Odds = require(Shared.Odds)
local Upgrades = require(Shared.Config.Upgrades)

type Data = DataService.Data

local REMOTE_LIMIT = { Capacity = 6, RefillPerSecond = 3 }
local MAX_UID_LENGTH = 12

local EggService = {}

local rng = Random.new()
local update: RemoteEvent

local function countEggs(data: Data): number
	local count = 0
	for _ in data.Eggs do
		count += 1
	end
	return count
end

local function payload(data: Data): { [string]: any }
	local eggs = {}
	for uid, egg in data.Eggs do
		table.insert(eggs, { Uid = uid, EggId = egg.EggId, HatchesAt = egg.HatchesAt })
	end
	table.sort(eggs, function(a, b)
		return a.HatchesAt < b.HatchesAt
	end)
	return {
		Eggs = eggs,
		Slots = Upgrades.EggSlots(data.Upgrades),
		Cash = data.Cash,
	}
end

local function buy(player: Player, eggId: unknown)
	if type(eggId) ~= "string" or Eggs.ById[eggId] == nil then
		return { Ok = false, Reason = "BadRequest" }
	end
	local egg = Eggs.ById[eggId]
	local reason: string? = nil
	local ok = DataService.Mutate(player, function(data)
		if countEggs(data) >= Upgrades.EggSlots(data.Upgrades) then
			reason = "IncubatorFull"
			return
		end
		if data.Cash < egg.Price then
			reason = "NotEnoughCash"
			return
		end
		local now = os.time()
		local uid = tostring(data.NextEggUid)
		data.NextEggUid += 1
		data.Cash -= egg.Price
		data.Eggs[uid] = { EggId = egg.Id, BoughtAt = now, HatchesAt = now + egg.HatchSeconds }
	end)
	if reason then
		return { Ok = false, Reason = reason }
	end
	return { Ok = ok }
end

local function hatch(player: Player, uid: unknown)
	if type(uid) ~= "string" or #uid > MAX_UID_LENGTH then
		return { Ok = false, Reason = "BadRequest" }
	end
	local data = DataService.GetSnapshot(player)
	local owned = data and data.Eggs[uid]
	if data == nil or owned == nil then
		return { Ok = false, Reason = "NoSuchEgg" }
	end
	local egg = Eggs.ById[owned.EggId]
	if egg == nil then
		return { Ok = false, Reason = "NoSuchEgg" }
	end
	if os.time() < owned.HatchesAt then
		return { Ok = false, Reason = "NotReady" }
	end

	-- Roll outside the mutator; the mutator re-checks the egg is still there.
	local rollLuck, mutationLuck = Upgrades.Luck(data.Upgrades)
	local rolled = UnitRoll.Roll(rng, Odds.egg(egg, rollLuck), mutationLuck)
	local reason: string? = nil
	local unitUid: string? = nil
	local ok = DataService.Mutate(player, function(live)
		local current = live.Eggs[uid]
		if current == nil or os.time() < current.HatchesAt then
			reason = "NoSuchEgg"
			return
		end
		live.Eggs[uid] = nil
		live.Stats.EggsHatched += 1
		unitUid = UnitRoll.Add(live, rolled)
	end)
	if reason then
		return { Ok = false, Reason = reason }
	end
	if not ok then
		return { Ok = false, Reason = "SaveFailed" }
	end
	return {
		Ok = true,
		Unit = { Uid = unitUid, Id = rolled.Id, Rarity = rolled.Rarity, Mutation = rolled.Mutation },
	}
end

local function get(player: Player)
	local data = DataService.GetSnapshot(player)
	return if data then payload(data) else nil
end

function EggService.Start()
	update = Net.ServerToClient("Eggs_Update")
	Net.HandleFunction("Egg_Buy", REMOTE_LIMIT, buy)
	Net.HandleFunction("Egg_Hatch", REMOTE_LIMIT, hatch)
	Net.HandleFunction("Eggs_Get", REMOTE_LIMIT, get)
	StallPrompt.Create("Eggs", "Eggs")

	DataService.OnChanged(function(player, data)
		if player.Parent == Players then
			update:FireClient(player, payload(data))
		end
	end)
end

return EggService
