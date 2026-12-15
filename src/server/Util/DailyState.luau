--!strict
-- Daily goals on a player's data (shared Config/Daily), used inside
-- DataService.Mutate. Roll starts a new day: quest progress counts from the
-- Stats at that moment and quest claims clear. Claims return a reason when
-- refused.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local DataTemplate = require(ServerScriptService.Config.DataTemplate)
local Incubator = require(ServerScriptService.Util.Incubator)
local Daily = require(ReplicatedStorage.Shared.Config.Daily)
local Eggs = require(ReplicatedStorage.Shared.Config.Eggs)

type Data = DataTemplate.Data

local DailyState = {}

local function stat(data: Data, name: string): number
	local value = (data.Stats :: any)[name]
	return if type(value) == "number" then value else 0
end

function DailyState.Roll(data: Data, day: number)
	if data.Daily.Day == day then
		return
	end
	data.Daily.Day = day
	data.Daily.Claimed = {}
	local baseline = {}
	for _, quest in Daily.QuestPool do
		baseline[quest.Stat] = stat(data, quest.Stat)
	end
	data.Daily.Baseline = baseline
end

-- Progress toward a quest today (0 if the day hasn't been rolled yet).
function DailyState.Progress(data: Data, quest: Daily.Quest, day: number): number
	if data.Daily.Day ~= day then
		return 0
	end
	local start = data.Daily.Baseline[quest.Stat] or stat(data, quest.Stat)
	return math.clamp(stat(data, quest.Stat) - start, 0, quest.Goal)
end

-- Adds held streak eggs while the incubator has room. Returns how many.
function DailyState.DeliverEggs(data: Data, now: number): number
	local added = 0
	while data.Daily.PendingEggs > 0 and Incubator.HasRoom(data) do
		Incubator.Add(data, Eggs.ById[Daily.STREAK_EGG], now)
		data.Daily.PendingEggs -= 1
		added += 1
	end
	return added
end

export type LoginReward = { Cash: number, Egg: string?, EggHeld: boolean?, Cosmetic: string? }

function DailyState.ClaimLogin(data: Data, day: number, now: number): (string?, LoginReward?)
	if data.Daily.LoginDay == day then
		return "AlreadyClaimed", nil
	end
	local streak = Daily.NextStreak(data.Daily.LoginDay, data.Daily.Streak, day)
	local cycleDay = Daily.CycleDay(streak)
	local reward: LoginReward = { Cash = Daily.Cash(Daily.LOGIN_REWARDS[cycleDay], data.Rebirths) }
	data.Daily.LoginDay = day
	data.Daily.Streak = streak
	if cycleDay == Daily.EGG_DAY then
		data.Daily.PendingEggs += 1
		reward.Egg = Daily.STREAK_EGG
		reward.EggHeld = DailyState.DeliverEggs(data, now) == 0
	end
	if cycleDay == Daily.COSMETIC_DAY and not data.Cosmetics.Owned[Daily.STREAK_COSMETIC] then
		data.Cosmetics.Owned[Daily.STREAK_COSMETIC] = true
		reward.Cosmetic = Daily.STREAK_COSMETIC
		reward.Cash = 0
	end
	data.Cash += reward.Cash
	return nil, reward
end

function DailyState.ClaimQuest(data: Data, questId: string, day: number): (string?, number?)
	DailyState.Roll(data, day)
	local quest: Daily.Quest? = nil
	for _, candidate in Daily.QuestsFor(day) do
		if candidate.Id == questId then
			quest = candidate
		end
	end
	if quest == nil then
		return "NotToday", nil
	end
	if data.Daily.Claimed[quest.Id] then
		return "AlreadyClaimed", nil
	end
	if DailyState.Progress(data, quest, day) < quest.Goal then
		return "NotDone", nil
	end
	local cash = Daily.Cash(quest.Reward, data.Rebirths)
	data.Daily.Claimed[quest.Id] = true
	data.Cash += cash
	return nil, cash
end

return DailyState
