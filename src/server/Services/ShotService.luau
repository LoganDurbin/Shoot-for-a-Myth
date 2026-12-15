--!strict
-- Runs each player's shot series. The server owns all state and decides every
-- outcome; the client only asks to begin a shot, release it, or choose after a
-- make. Series state is per server session and is not saved.
--
-- Timing: the server notes when it starts a shot. The client reports how long
-- it held on its own meter; the server credits the difference as delay only
-- up to (ping + frame slack, capped), so lag isn't punished and a client can't
-- rewind its release beyond what its connection explains.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local DataService = require(ServerScriptService.Services.DataService)
local Net = require(ServerScriptService.Services.Net)
local WeightedRandom = require(ServerScriptService.Util.WeightedRandom)
local Mutations = require(ReplicatedStorage.Shared.Config.Mutations)
local Odds = require(ReplicatedStorage.Shared.Odds)
local ShotRules = require(ReplicatedStorage.Shared.ShotRules)
local Spots = require(ReplicatedStorage.Shared.Config.Spots)
local Units = require(ReplicatedStorage.Shared.Config.Units)

type Shot = {
	Id: number,
	StartedAt: number,
	Zones: ShotRules.Zones,
}

type Series = {
	State: "Ready" | "Shooting" | "Decision",
	SpotIndex: number,
	Shot: Shot?,
}

local REMOTE_LIMIT = { Capacity = 4, RefillPerSecond = 2 }

local ShotService = {}

local rng = Random.new()
local seriesByPlayer: { [Player]: Series } = {}
local nextShotId = 0

local function modifiersFor(_player: Player): ShotRules.Modifiers
	-- Upgrades milestone: derive from the player's saved upgrades.
	return ShotRules.DEFAULT_MODIFIERS
end

local function luckFor(_player: Player): (number, number)
	-- Upgrades milestone: Roll Luck, Mutation Luck.
	return 1, 1
end

local function shotExpired(shot: Shot): boolean
	return os.clock() - shot.StartedAt
		> ShotRules.METER_DURATION + ShotRules.MAX_LATENCY_COMPENSATION + ShotRules.RELEASE_GRACE
end

local function beginShot(player: Player)
	if not DataService.IsLoaded(player) then
		return { Ok = false, Reason = "NotLoaded" }
	end

	local series = seriesByPlayer[player]
	if series and series.State == "Shooting" then
		local shot = series.Shot :: Shot
		if not shotExpired(shot) then
			return { Ok = false, Reason = "ShotInProgress" }
		end
		-- Abandoned shot: counts as a miss with no payout.
		seriesByPlayer[player] = nil
		series = nil
	end
	if series and series.State == "Decision" then
		return { Ok = false, Reason = "AwaitingDecision" }
	end

	if series == nil then
		-- Upgrades milestone: allow a later starting spot.
		series = { State = "Ready", SpotIndex = 1 }
		seriesByPlayer[player] = series
		DataService.Mutate(player, function(data)
			data.Stats.SeriesStarted += 1
		end)
	end
	local current = series :: Series

	nextShotId += 1
	local spot = Spots.List[current.SpotIndex]
	local greenCenter = rng:NextNumber(ShotRules.GREEN_CENTER_MIN, ShotRules.GREEN_CENTER_MAX)
	local shot: Shot = {
		Id = nextShotId,
		StartedAt = os.clock(),
		Zones = ShotRules.zones(spot, greenCenter, modifiersFor(player)),
	}
	current.State = "Shooting"
	current.Shot = shot

	return {
		Ok = true,
		ShotId = shot.Id,
		SpotIndex = current.SpotIndex,
		Duration = ShotRules.METER_DURATION,
		Zones = shot.Zones,
	}
end

local function releaseShot(player: Player, shotId: unknown, clientElapsed: unknown)
	local series = seriesByPlayer[player]
	if series == nil or series.State ~= "Shooting" or series.Shot == nil then
		return { Ok = false, Reason = "NoShot" }
	end
	local shot = series.Shot :: Shot
	if type(shotId) ~= "number" or shotId ~= shot.Id then
		return { Ok = false, Reason = "WrongShot" }
	end

	-- clientElapsed is untrusted: only used within the bounds latencyCredit allows.
	local reported: number? = nil
	if type(clientElapsed) == "number" and clientElapsed == clientElapsed and clientElapsed >= 0 then
		reported = clientElapsed
	end
	local serverElapsed = os.clock() - shot.StartedAt
	local credit = ShotRules.latencyCredit(serverElapsed, reported, player:GetNetworkPing())
	local position = math.max(serverElapsed - credit, 0) / ShotRules.METER_DURATION
	local mods = modifiersFor(player)
	local zone = ShotRules.zoneAt(shot.Zones, position)
	local made = rng:NextNumber() < ShotRules.makeChance(zone, mods)

	local spotIndex = series.SpotIndex
	local spot = Spots.List[spotIndex]
	local payout = if made then 0 else spot.MissPayout

	DataService.Mutate(player, function(data)
		data.Stats.Shots += 1
		if made then
			data.Stats.Makes += 1
			data.Stats.BestSpot = math.max(data.Stats.BestSpot, spotIndex)
		else
			data.Cash += payout
		end
	end)

	series.Shot = nil
	if made then
		series.State = "Decision"
	else
		seriesByPlayer[player] = nil
	end

	return {
		Ok = true,
		Made = made,
		Zone = zone,
		Position = position,
		SpotIndex = spotIndex,
		Payout = payout,
		CanStepBack = made and spotIndex < #Spots.List,
	}
end

local function cashOut(player: Player, series: Series)
	local spot = Spots.List[series.SpotIndex]
	local rollLuck, mutationLuck = luckFor(player)
	local rarity = WeightedRandom.pick(rng, Odds.rarity(spot, rollLuck))
	local pool = Units.ByRarity[rarity]
	local unit = pool[rng:NextInteger(1, #pool)]
	local mutation = WeightedRandom.pick(rng, Odds.mutation(mutationLuck))

	local uid: string? = nil
	local ok = DataService.Mutate(player, function(data)
		local newUid = tostring(data.NextUnitUid)
		data.NextUnitUid += 1
		data.Units[newUid] = { Id = unit.Id, Mutation = mutation, ObtainedAt = os.time() }
		data.Stats.CashOuts += 1
		uid = newUid
	end)
	if not ok then
		-- Keep the decision open so the player can retry.
		return { Ok = false, Reason = "SaveFailed" }
	end

	seriesByPlayer[player] = nil
	return {
		Ok = true,
		Choice = "CashOut",
		Unit = { Uid = uid, Id = unit.Id, Rarity = rarity, Mutation = mutation },
	}
end

local function decide(player: Player, choice: unknown)
	local series = seriesByPlayer[player]
	if series == nil or series.State ~= "Decision" then
		return { Ok = false, Reason = "NoDecision" }
	end

	if choice == "CashOut" then
		return cashOut(player, series)
	elseif choice == "StepBack" then
		if series.SpotIndex >= #Spots.List then
			return { Ok = false, Reason = "LastSpot" }
		end
		series.SpotIndex += 1
		series.State = "Ready"
		return { Ok = true, Choice = "StepBack", SpotIndex = series.SpotIndex }
	end
	return { Ok = false, Reason = "BadChoice" }
end

function ShotService.Start()
	Net.HandleFunction("Shot_Begin", REMOTE_LIMIT, beginShot)
	Net.HandleFunction("Shot_Release", REMOTE_LIMIT, releaseShot)
	Net.HandleFunction("Shot_Decide", REMOTE_LIMIT, decide)

	Players.PlayerRemoving:Connect(function(player)
		seriesByPlayer[player] = nil
	end)

	-- Sanity check at boot: every mutation id rolled must exist.
	for _, entry in Odds.mutation() do
		assert(Mutations.Info[entry.Id], `Unknown mutation {entry.Id}`)
	end
end

return ShotService
