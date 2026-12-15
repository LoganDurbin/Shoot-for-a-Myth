--!strict
-- Daily goals: a login reward with a 7-day streak, and QUESTS_PER_DAY quests
-- a day, the same for everyone (picked from the day number). Days are UTC.
-- Quest progress is how far one of the player's Stats has moved since the
-- day began. Cash rewards grow with rebirths (shared Config/Rebirth).
-- Draft numbers (*tune*).

local Rebirth = require(script.Parent.Rebirth)

export type Quest = {
	Id: string,
	Stat: string, -- a key of the saved Stats
	Goal: number,
	Text: string,
	Reward: number, -- cash before the rebirth bonus
}

local Daily = {}

Daily.DAY_SECONDS = 86400
Daily.QUESTS_PER_DAY = 3
-- Cash for each day of a streak; day 8 starts again at day 1. EGG_DAY gives
-- STREAK_EGG instead (into the incubator, or held until there is room).
-- COSMETIC_DAY unlocks STREAK_COSMETIC the first time, and pays its cash
-- once the cosmetic is owned.
Daily.LOGIN_REWARDS = { 500, 1000, 2000, 0, 5000, 7500, 15000 }
Daily.EGG_DAY = 4
Daily.COSMETIC_DAY = 7
Daily.STREAK_EGG = "Mythic" -- Config/Eggs id
Daily.STREAK_COSMETIC = "StreakBurst" -- Config/Cosmetics id

Daily.QuestPool = {
	{ Id = "Makes25", Stat = "Makes", Goal = 25, Text = "Make 25 shots", Reward = 2500 },
	{ Id = "Makes60", Stat = "Makes", Goal = 60, Text = "Make 60 shots", Reward = 6000 },
	{ Id = "Shots40", Stat = "Shots", Goal = 40, Text = "Take 40 shots", Reward = 2500 },
	{ Id = "CashOuts5", Stat = "CashOuts", Goal = 5, Text = "Cash out 5 times", Reward = 3000 },
	{ Id = "CashOuts12", Stat = "CashOuts", Goal = 12, Text = "Cash out 12 times", Reward = 7000 },
	{ Id = "Series10", Stat = "SeriesStarted", Goal = 10, Text = "Start 10 series", Reward = 2000 },
	{ Id = "Hatch2", Stat = "EggsHatched", Goal = 2, Text = "Hatch 2 eggs", Reward = 4000 },
	{ Id = "Spin1", Stat = "WheelSpins", Goal = 1, Text = "Spin the Ball Wheel", Reward = 3000 },
} :: { Quest }

Daily.ById = {} :: { [string]: Quest }
for _, quest in Daily.QuestPool do
	assert(Daily.ById[quest.Id] == nil, `Duplicate quest id {quest.Id}`)
	Daily.ById[quest.Id] = quest
end

function Daily.DayNumber(time: number): number
	return math.floor(time / Daily.DAY_SECONDS)
end

-- The day's quests: a shuffle seeded by the day, no two on the same stat.
function Daily.QuestsFor(day: number): { Quest }
	local order = table.clone(Daily.QuestPool)
	local random = Random.new(day * 7919 + 17)
	for i = #order, 2, -1 do
		local j = random:NextInteger(1, i)
		order[i], order[j] = order[j], order[i]
	end
	local picked: { Quest } = {}
	local stats: { [string]: boolean } = {}
	for _, quest in order do
		if not stats[quest.Stat] then
			stats[quest.Stat] = true
			table.insert(picked, quest)
			if #picked == Daily.QUESTS_PER_DAY then
				break
			end
		end
	end
	return picked
end

-- The streak length after claiming on `day`, given the last claim.
function Daily.NextStreak(loginDay: number, streak: number, day: number): number
	return if loginDay == day - 1 then streak + 1 else 1
end

-- Position 1..7 of a streak length in the reward cycle.
function Daily.CycleDay(streak: number): number
	return (streak - 1) % #Daily.LOGIN_REWARDS + 1
end

function Daily.Cash(base: number, rebirths: number?): number
	return math.floor(base * Rebirth.IncomeMultiplier(rebirths))
end

return Daily
