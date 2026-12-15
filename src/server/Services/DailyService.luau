--!strict
-- Daily goals (shared Config/Daily, Util/DailyState): the login streak reward
-- and the day's quests. A new day is rolled on load, on a claim, and by a
-- check every ROLL_CHECK seconds for players who stay past midnight UTC.
-- Remotes Daily_Get, Daily_ClaimLogin, Daily_ClaimQuest(questId);
-- server-to-client Daily_Update, sent only when what the panel shows changes.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local DataService = require(ServerScriptService.Services.DataService)
local Net = require(ServerScriptService.Services.Net)
local DailyState = require(ServerScriptService.Util.DailyState)
local Incubator = require(ServerScriptService.Util.Incubator)
local Cosmetics = require(ReplicatedStorage.Shared.Config.Cosmetics)
local Daily = require(ReplicatedStorage.Shared.Config.Daily)
local Eggs = require(ReplicatedStorage.Shared.Config.Eggs)

type Data = DataService.Data

local REMOTE_LIMIT = { Capacity = 4, RefillPerSecond = 1 }
local ROLL_CHECK = 15
local MAX_ID_LENGTH = 24

local DailyService = {}

local update: RemoteEvent
local lastSent: { [Player]: string } = {}

local function today(): number
	return Daily.DayNumber(os.time())
end

local function payload(data: Data): { [string]: any }
	local day = today()
	local claimedToday = data.Daily.LoginDay == day
	local streak = if claimedToday
		then data.Daily.Streak
		else Daily.NextStreak(data.Daily.LoginDay, data.Daily.Streak, day)
	local loginRewards = {}
	for i, base in Daily.LOGIN_REWARDS do
		loginRewards[i] = Daily.Cash(base, data.Rebirths)
	end
	local quests = {}
	for _, quest in Daily.QuestsFor(day) do
		table.insert(quests, {
			Id = quest.Id,
			Text = quest.Text,
			Goal = quest.Goal,
			Progress = DailyState.Progress(data, quest, day),
			Reward = Daily.Cash(quest.Reward, data.Rebirths),
			Claimed = data.Daily.Day == day and data.Daily.Claimed[quest.Id] == true,
		})
	end
	return {
		EndsAt = (day + 1) * Daily.DAY_SECONDS,
		LoginClaimed = claimedToday,
		Streak = streak,
		CycleDay = Daily.CycleDay(streak),
		EggDay = Daily.EGG_DAY,
		CosmeticDay = Daily.COSMETIC_DAY,
		StreakEgg = Eggs.ById[Daily.STREAK_EGG].Name,
		StreakCosmetic = if data.Cosmetics.Owned[Daily.STREAK_COSMETIC]
			then nil
			else Cosmetics.ById[Daily.STREAK_COSMETIC].Name,
		PendingEggs = data.Daily.PendingEggs,
		LoginRewards = loginRewards,
		Quests = quests,
	}
end

local function signature(body: { [string]: any }): string
	local parts = {
		tostring(body.EndsAt),
		tostring(body.LoginClaimed),
		tostring(body.Streak),
		tostring(body.StreakCosmetic),
		tostring(body.PendingEggs),
	}
	for _, quest in body.Quests do
		table.insert(parts, `{quest.Id}{quest.Progress}{quest.Claimed}{quest.Reward}`)
	end
	return table.concat(parts, "|")
end

local function sendIfChanged(player: Player, data: Data)
	local body = payload(data)
	local key = signature(body)
	if lastSent[player] ~= key then
		lastSent[player] = key
		update:FireClient(player, body)
	end
end

local function roll(player: Player)
	local data = DataService.GetSnapshot(player)
	if data and data.Daily.Day ~= today() then
		DataService.Mutate(player, function(live)
			DailyState.Roll(live, today())
		end)
	end
end

local function claimLogin(player: Player)
	local reason: string?, reward: DailyState.LoginReward? = nil, nil
	local ok = DataService.Mutate(player, function(data)
		reason, reward = DailyState.ClaimLogin(data, today(), os.time())
	end)
	if reason or reward == nil then
		return { Ok = false, Reason = reason }
	end
	return {
		Ok = ok,
		Cash = reward.Cash,
		Egg = reward.Egg,
		EggHeld = reward.EggHeld,
		Cosmetic = reward.Cosmetic,
	}
end

-- Streak eggs held while the incubator was full.
local delivering: { [Player]: boolean } = {}
local function deliverEggs(player: Player)
	delivering[player] = nil
	DataService.Mutate(player, function(data)
		DailyState.DeliverEggs(data, os.time())
	end)
end

local function claimQuest(player: Player, questId: unknown)
	if type(questId) ~= "string" or #questId > MAX_ID_LENGTH or Daily.ById[questId] == nil then
		return { Ok = false, Reason = "BadRequest" }
	end
	local reason: string?, cash: number? = nil, nil
	local ok = DataService.Mutate(player, function(data)
		reason, cash = DailyState.ClaimQuest(data, questId, today())
	end)
	if reason then
		return { Ok = false, Reason = reason }
	end
	return { Ok = ok, Cash = cash }
end

function DailyService.Start()
	update = Net.ServerToClient("Daily_Update")
	Net.HandleFunction("Daily_Get", REMOTE_LIMIT, function(player)
		local data = DataService.GetSnapshot(player)
		return if data then payload(data) else nil
	end)
	Net.HandleFunction("Daily_ClaimLogin", REMOTE_LIMIT, claimLogin)
	Net.HandleFunction("Daily_ClaimQuest", REMOTE_LIMIT, claimQuest)

	DataService.OnChanged(function(player, data)
		if player.Parent ~= Players then
			return
		end
		if lastSent[player] == nil then
			task.defer(roll, player)
		end
		if data.Daily.PendingEggs > 0 and Incubator.HasRoom(data) and not delivering[player] then
			delivering[player] = true
			task.defer(deliverEggs, player)
		end
		sendIfChanged(player, data)
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastSent[player] = nil
		delivering[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(ROLL_CHECK)
			for _, player in Players:GetPlayers() do
				task.spawn(roll, player)
				local data = DataService.GetSnapshot(player)
				if data then
					sendIfChanged(player, data) -- the countdown's day may have changed
				end
			end
		end
	end)
end

return DailyService
