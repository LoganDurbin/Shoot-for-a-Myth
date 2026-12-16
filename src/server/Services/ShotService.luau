--!strict
-- Runs each player's shot series. The server owns all state and decides every
-- outcome; the client only asks to begin a shot, release it, choose after a
-- make, or leave the court. Series state is per server session and is not saved.
--
-- Stance: touching the shoot zone puts the player in shooting stance. The
-- server places them on their starting spot facing the rim, with walking,
-- jumping and turning switched off, and moves them as the series moves.
-- (Not anchored: an anchored Humanoid never reports its speed dropping, so
-- the default Animate script would keep playing the run cycle.) Player attributes ShotStance and ShotSpot
-- tell the client what to show.
--
-- Timing: the server notes when it starts a shot. The client reports how long
-- it held on its own meter; the server credits the difference as delay only
-- up to (ping + frame slack, capped), so lag isn't punished and a client can't
-- rewind its release beyond what its connection explains.
--
-- Second Chance: a miss past the series' starting spot keeps the series for
-- a short window (state "Missed"). Shot_Continue "Use" spends a saved Second
-- Chance (bought in MonetizationService) to carry on from the same spot, at
-- most once per series; "Hold" keeps the window open while the player is in
-- the purchase prompt; "Decline" ends it. Not offered to players whose
-- policy restricts paid random items.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local StarterPlayer = game:GetService("StarterPlayer")

local CourtMap = require(ServerScriptService.Util.CourtMap)
local DataService = require(ServerScriptService.Services.DataService)
local Net = require(ServerScriptService.Services.Net)
local PaidRandomPolicy = require(ServerScriptService.Util.PaidRandomPolicy)
local UnitRoll = require(ServerScriptService.Util.UnitRoll)
local Mutations = require(ReplicatedStorage.Shared.Config.Mutations)
local Odds = require(ReplicatedStorage.Shared.Odds)
local ShotRules = require(ReplicatedStorage.Shared.ShotRules)
local Spots = require(ReplicatedStorage.Shared.Config.Spots)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)
local Monetization = require(ReplicatedStorage.Shared.Config.Monetization)
local Perks = require(ReplicatedStorage.Shared.Perks)

type Shot = {
	Id: number,
	StartedAt: number,
	Zones: ShotRules.Zones,
}

type Series = {
	State: "Ready" | "Shooting" | "Decision" | "Missed",
	StartSpot: number, -- where this series began; a miss there pays nothing
	SpotIndex: number,
	Makes: number, -- makes so far in this series
	Shot: Shot?,
	MissedUntil: number?, -- os.clock() the Second Chance window closes (state "Missed")
	Held: boolean?, -- the window was already extended for a purchase prompt
	SecondChanceUsed: boolean?,
}

local REMOTE_LIMIT = { Capacity = 4, RefillPerSecond = 2 }
-- After a miss the player is moved back to the starting spot once the client's
-- ball flight has mostly played out.
local MISS_RESET_DELAY = 2.0
local AIRBALL_SHARE = 0.5 -- share of red-zone misses shown as airballs (looks only)

local ShotService = {}

local shotPlayed: RemoteEvent

local rng = Random.new()
local seriesByPlayer: { [Player]: Series } = {}
local inStance: { [Player]: boolean } = {}
local endMissedSeries: (player: Player, series: Series) -> ()
local scheduleMissExpiry: (player: Player, series: Series) -> ()
local entering: { [Player]: boolean } = {}
local nextShotId = 0

-- Upgrades, passes and boosts (shared Perks); defaults if data isn't loaded.
local function perkState(player: Player): Perks.State
	return DataService.GetSnapshot(player) or {}
end

local function modifiersFor(player: Player): ShotRules.Modifiers
	return Perks.ShotModifiers(perkState(player), os.time())
end

local function luckFor(player: Player): (number, number)
	return Perks.Luck(perkState(player), os.time())
end

-- The starting spot the player picked, within what Starting Spot unlocks.
local function startSpotFor(player: Player): number
	local data = DataService.GetSnapshot(player)
	if data == nil then
		return 1
	end
	return math.clamp(math.floor(data.StartSpot), 1, Upgrades.MaxStartSpot(data.Upgrades))
end

local function shotExpired(shot: Shot): boolean
	return os.clock() - shot.StartedAt
		> ShotRules.METER_DURATION + ShotRules.MAX_LATENCY_COMPENSATION + ShotRules.RELEASE_GRACE
end

local function liveCharacter(player: Player): (Model?, Humanoid?)
	local character = player.Character
	if character == nil then
		return nil, nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid == nil or humanoid.Health <= 0 or character:FindFirstChild("HumanoidRootPart") == nil then
		return nil, nil
	end
	return character, humanoid
end

local function setMovementLocked(humanoid: Humanoid, locked: boolean)
	humanoid.WalkSpeed = if locked then 0 else StarterPlayer.CharacterWalkSpeed
	humanoid.JumpHeight = if locked then 0 else StarterPlayer.CharacterJumpHeight
	humanoid.JumpPower = if locked then 0 else StarterPlayer.CharacterJumpPower
	humanoid.AutoRotate = not locked
end

-- Puts the player on a spot facing the rim, unable to walk away.
local function placeAt(player: Player, spotIndex: number): boolean
	local character, humanoid = liveCharacter(player)
	local spot = Spots.List[spotIndex]
	if character == nil or humanoid == nil or spot == nil then
		return false
	end
	local target = CourtMap.StandCFrame(spot.Id, character)
	if target == nil then
		warn(`[ShotService] No marker for spot {spot.Id}`)
		return false
	end
	setMovementLocked(humanoid, true)
	character:PivotTo(target)
	player:SetAttribute("ShotSpot", spotIndex)
	return true
end

local function clearStance(player: Player)
	inStance[player] = nil
	seriesByPlayer[player] = nil
	player:SetAttribute("ShotStance", nil)
	player:SetAttribute("ShotSpot", nil)
	player.DevEnableMouseLock = StarterPlayer.EnableMouseLockOption
end

local function enterStance(player: Player)
	if inStance[player] or entering[player] or not DataService.IsLoaded(player) then
		return
	end
	local character = liveCharacter(player)
	local spot = Spots.List[startSpotFor(player)]
	local marker = CourtMap.SpotMarker(spot.Id)
	if character == nil or marker == nil then
		return
	end
	entering[player] = true
	-- Make sure the court has streamed in on the client before moving there.
	pcall(player.RequestStreamAroundAsync, player, marker.Position, 5)
	entering[player] = nil
	if player.Character ~= character or not placeAt(player, startSpotFor(player)) then
		return
	end
	seriesByPlayer[player] = nil
	inStance[player] = true
	player:SetAttribute("ShotStance", true)
	-- Shift-lock turns the character to face the camera, which would swing the
	-- shooter away from the rim; it can only be switched off from the server.
	player.DevEnableMouseLock = false
end

local function leaveCourt(player: Player)
	if not inStance[player] then
		return { Ok = false, Reason = "NotInStance" }
	end
	local series = seriesByPlayer[player]
	if series and series.State == "Decision" then
		return { Ok = false, Reason = "AwaitingDecision" }
	end
	if series and series.State == "Shooting" and not shotExpired(series.Shot :: Shot) then
		return { Ok = false, Reason = "ShotInProgress" }
	end
	clearStance(player)
	local character, humanoid = liveCharacter(player)
	if character and humanoid then
		local exit = CourtMap.ExitCFrame(character)
		setMovementLocked(humanoid, false)
		if exit then
			character:PivotTo(exit)
		end
	end
	return { Ok = true }
end

-- Ends a "Missed" series once its Second Chance window has closed, and
-- moves the player back to their starting spot.
endMissedSeries = function(player: Player, series: Series)
	if seriesByPlayer[player] ~= series or series.State ~= "Missed" then
		return
	end
	if os.clock() < (series.MissedUntil or 0) then
		return
	end
	seriesByPlayer[player] = nil
	if inStance[player] then
		placeAt(player, startSpotFor(player))
	end
end

scheduleMissExpiry = function(player: Player, series: Series)
	local delay = math.max((series.MissedUntil or 0) - os.clock(), 0) + 0.1
	task.delay(delay, endMissedSeries, player, series)
end

local function beginShot(player: Player)
	if not DataService.IsLoaded(player) then
		return { Ok = false, Reason = "NotLoaded" }
	end
	if not inStance[player] then
		return { Ok = false, Reason = "NotInStance" }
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
	if series and (series.State == "Decision" or series.State == "Missed") then
		return { Ok = false, Reason = "AwaitingDecision" }
	end

	if series == nil then
		local start = startSpotFor(player)
		-- The starting spot may have changed since the player was placed.
		if player:GetAttribute("ShotSpot") ~= start and not placeAt(player, start) then
			return { Ok = false, Reason = "NotInStance" }
		end
		series = { State = "Ready", StartSpot = start, SpotIndex = start, Makes = 0 }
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
	-- How the shot looks, decided here so every client shows the same thing.
	local outcome = if made
		then "Make"
		elseif zone == "Miss" and rng:NextNumber() < AIRBALL_SHARE then "Airball"
		else "RimOut"

	local spotIndex = series.SpotIndex
	local spot = Spots.List[spotIndex]
	-- A miss pays only after stepping back at least once, so deliberate misses
	-- from the starting spot (whichever one the player starts from) earn nothing.
	local payout = if made or spotIndex == series.StartSpot then 0 else spot.MissPayout

	local seriesMakes = if made then series.Makes + 1 else series.Makes
	series.Makes = seriesMakes
	local secondChances = 0
	DataService.Mutate(player, function(data)
		secondChances = data.Robux.SecondChances
		data.Stats.Shots += 1
		if made then
			data.Stats.Makes += 1
			data.Stats.BestSpot = math.max(data.Stats.BestSpot, spotIndex)
			data.Stats.LongestSeries = math.max(data.Stats.LongestSeries, seriesMakes)
		else
			data.Cash += payout
		end
	end)

	series.Shot = nil
	local offer = not made
		and spotIndex ~= series.StartSpot
		and not series.SecondChanceUsed
		and not PaidRandomPolicy.IsRestricted(player)
	if made then
		series.State = "Decision"
	elseif offer then
		series.State = "Missed"
		series.MissedUntil = os.clock() + Monetization.SECOND_CHANCE_WINDOW
		scheduleMissExpiry(player, series)
	else
		seriesByPlayer[player] = nil
		local startSpot = startSpotFor(player)
		if spotIndex ~= startSpot then
			task.delay(MISS_RESET_DELAY, function()
				-- Only if nothing has started since.
				if inStance[player] and seriesByPlayer[player] == nil then
					placeAt(player, startSpot)
				end
			end)
		end
	end

	-- Everyone else draws the shot too, with the shooter's cosmetics.
	for _, other in Players:GetPlayers() do
		if other ~= player then
			shotPlayed:FireClient(other, player, outcome)
		end
	end

	return {
		Ok = true,
		Made = made,
		Outcome = outcome,
		Zone = zone,
		Position = position,
		SpotIndex = spotIndex,
		Payout = payout,
		CanStepBack = made and spotIndex < #Spots.List,
		SecondChance = if offer then { Seconds = Monetization.SECOND_CHANCE_WINDOW, Owned = secondChances } else nil,
	}
end

-- Second Chance: Use / Hold / Decline while the series is "Missed".
local function continueSeries(player: Player, action: unknown)
	local series = seriesByPlayer[player]
	if series == nil or series.State ~= "Missed" then
		return { Ok = false, Reason = "NoMiss" }
	end
	if action == "Decline" then
		series.MissedUntil = 0
		endMissedSeries(player, series)
		return { Ok = true }
	elseif action == "Hold" then
		if series.Held then
			return { Ok = false, Reason = "AlreadyHeld" }
		end
		series.Held = true
		series.MissedUntil = os.clock() + Monetization.SECOND_CHANCE_PROMPT_WINDOW
		scheduleMissExpiry(player, series)
		return { Ok = true, Seconds = Monetization.SECOND_CHANCE_PROMPT_WINDOW }
	elseif action == "Use" then
		if os.clock() > (series.MissedUntil or 0) then
			return { Ok = false, Reason = "Expired" }
		end
		if PaidRandomPolicy.IsRestricted(player) then
			return { Ok = false, Reason = "Restricted" }
		end
		local left = -1
		DataService.Mutate(player, function(data)
			if data.Robux.SecondChances >= 1 then
				data.Robux.SecondChances -= 1
				left = data.Robux.SecondChances
			end
		end)
		if left < 0 then
			return { Ok = false, Reason = "NoneOwned" }
		end
		series.State = "Ready"
		series.MissedUntil = nil
		series.SecondChanceUsed = true
		placeAt(player, series.SpotIndex)
		return { Ok = true, SpotIndex = series.SpotIndex, Left = left }
	end
	return { Ok = false, Reason = "BadRequest" }
end

local function cashOut(player: Player, series: Series)
	local spot = Spots.List[series.SpotIndex]
	local rollLuck, mutationLuck = luckFor(player)
	local rolled = UnitRoll.Roll(rng, Odds.rarity(spot, rollLuck), mutationLuck)

	local uid: string? = nil
	local ok = DataService.Mutate(player, function(data)
		data.Stats.CashOuts += 1
		uid = UnitRoll.Add(data, rolled)
	end)
	if not ok then
		-- Keep the decision open so the player can retry.
		return { Ok = false, Reason = "SaveFailed" }
	end

	seriesByPlayer[player] = nil
	placeAt(player, startSpotFor(player))
	return {
		Ok = true,
		Choice = "CashOut",
		Unit = { Uid = uid, Id = rolled.Id, Rarity = rolled.Rarity, Mutation = rolled.Mutation },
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
		placeAt(player, series.SpotIndex)
		-- The first step into a new stage grants its permanent bonus.
		local stage = Spots.List[series.SpotIndex].Stage
		local newStage: Spots.StageInfo? = nil
		DataService.Mutate(player, function(data)
			if stage > data.StageReached then
				data.StageReached = stage
				newStage = Spots.Stages[stage]
			end
		end)
		local reached = newStage :: Spots.StageInfo?
		return {
			Ok = true,
			Choice = "StepBack",
			SpotIndex = series.SpotIndex,
			NewStage = if reached then { Name = reached.Name, RollLuckBonus = reached.RollLuckBonus } else nil,
		}
	end
	return { Ok = false, Reason = "BadChoice" }
end

function ShotService.Start()
	shotPlayed = Net.ServerToClient("Shot_Played")
	Net.HandleFunction("Shot_Begin", REMOTE_LIMIT, beginShot)
	Net.HandleFunction("Shot_Release", REMOTE_LIMIT, releaseShot)
	Net.HandleFunction("Shot_Decide", REMOTE_LIMIT, decide)
	Net.HandleFunction("Shot_Leave", REMOTE_LIMIT, leaveCourt)
	Net.HandleFunction("Shot_Continue", REMOTE_LIMIT, continueSeries)

	local function onPlayer(player: Player)
		player.CharacterAdded:Connect(function(character)
			clearStance(player)
			local humanoid = character:WaitForChild("Humanoid") :: Humanoid
			humanoid.Died:Connect(function()
				clearStance(player)
			end)
		end)
	end
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
	Players.PlayerAdded:Connect(onPlayer)
	Players.PlayerRemoving:Connect(function(player)
		clearStance(player)
		entering[player] = nil
	end)

	local zones = CourtMap.ShootZones()
	if #zones == 0 then
		warn("[ShotService] No ShootZone in the map")
	end
	for _, zone in zones do
		zone.Touched:Connect(function(hit)
			local character = hit:FindFirstAncestorOfClass("Model")
			local player = character and Players:GetPlayerFromCharacter(character)
			if player and not inStance[player] then
				task.spawn(enterStance, player)
			end
		end)
	end

	-- Sanity check at boot: every mutation id rolled must exist.
	for _, entry in Odds.mutation() do
		assert(Mutations.Info[entry.Id], `Unknown mutation {entry.Id}`)
	end
end

return ShotService
