--!strict
-- The Daily panel (HUD button): the login streak (7 days of rewards, the
-- current one highlighted) and the day's quests with progress bars and Claim
-- buttons, plus the time until the next day. The HUD button shows a "!" when
-- something can be claimed. The server decides every claim.

local Players = game:GetService("Players")

local FitPanel = require(script.Parent.FitPanel)
local Panels = require(script.Parent.Panels)
local HudButtons = require(script.Parent.HudButtons)

export type QuestView = {
	Id: string,
	Text: string,
	Goal: number,
	Progress: number,
	Reward: number,
	Claimed: boolean,
}

export type State = {
	EndsAt: number,
	LoginClaimed: boolean,
	Streak: number,
	CycleDay: number,
	EggDay: number,
	CosmeticDay: number,
	StreakEgg: string,
	StreakCosmetic: string?, -- nil once owned
	PendingEggs: number,
	LoginRewards: { number },
	Quests: { QuestView },
}

export type Handlers = {
	ClaimLogin: () -> (),
	ClaimQuest: (id: string) -> (),
}

local COLORS = {
	Panel = Color3.fromRGB(32, 44, 92),
	Row = Color3.fromRGB(56, 78, 150),
	Text = Color3.fromRGB(240, 240, 240),
	Muted = Color3.fromRGB(200, 212, 240),
	Cash = Color3.fromRGB(255, 205, 60),
	Claim = Color3.fromRGB(70, 205, 90),
	Disabled = Color3.fromRGB(110, 118, 140),
	Today = Color3.fromRGB(60, 110, 200),
	Done = Color3.fromRGB(40, 140, 70),
	Bar = Color3.fromRGB(110, 200, 120),
	BarBack = Color3.fromRGB(24, 32, 70),
	Close = Color3.fromRGB(235, 64, 64),
	Hud = Color3.fromRGB(46, 62, 122),
	Badge = Color3.fromRGB(220, 60, 60),
	Streak = Color3.fromRGB(120, 60, 170),
	Egg = Color3.fromRGB(255, 120, 200),
}
local PANEL_SIZE = Vector2.new(560, 440)
local QUEST_ROWS = 3

local DailyUI = {}

local gui = Instance.new("ScreenGui")
gui.Name = "DailyUI"
gui.ResetOnSpawn = false

local handlers: Handlers? = nil
local state: State? = nil

local function corner(parent: Instance, radius: number?)
	local c = Instance.new("UICorner")
	if radius then
		c.CornerRadius = UDim.new(0, radius)
	end
	c.Parent = parent
end

local function text(props: { [string]: any }): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.GothamBold
	l.TextColor3 = COLORS.Text
	l.TextXAlignment = Enum.TextXAlignment.Left
	for k, v in props do
		(l :: any)[k] = v
	end
	return l
end

local function button(props: { [string]: any }): TextButton
	local b = Instance.new("TextButton")
	b.Font = Enum.Font.GothamBold
	b.TextColor3 = COLORS.Text
	for k, v in props do
		(b :: any)[k] = v
	end
	corner(b)
	return b
end

local function formatCash(amount: number): string
	if amount >= 1e6 then
		return string.format("$%.1fM", amount / 1e6)
	elseif amount >= 1e4 then
		return string.format("$%.1fK", amount / 1e3)
	end
	local digits = tostring(math.floor(amount)):reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return "$" .. digits:gsub("^,", "")
end

local function formatTime(seconds: number): string
	seconds = math.max(0, math.floor(seconds))
	return string.format("%d:%02d:%02d", seconds // 3600, seconds // 60 % 60, seconds % 60)
end

local openButton = button({
	Name = "OpenDaily",
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 12, 0.5, 192),
	Size = UDim2.fromOffset(96, 40),
	BackgroundColor3 = COLORS.Hud,
	BackgroundTransparency = 0.1,
	TextSize = 16,
	Text = "Daily",
	Parent = gui,
})
HudButtons.Add(openButton, 5, "📅", Color3.fromRGB(240, 80, 95))
local badge = text({
	Name = "Badge",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(1, -4, 0, 4),
	Size = UDim2.fromOffset(20, 20),
	BackgroundTransparency = 0,
	BackgroundColor3 = COLORS.Badge,
	TextSize = 14,
	TextXAlignment = Enum.TextXAlignment.Center,
	Text = "!",
	Visible = false,
	Parent = openButton,
})
corner(badge, 10)

local panel = Instance.new("Frame")
panel.Name = "Daily"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.fromOffset(PANEL_SIZE.X, PANEL_SIZE.Y)
panel.BackgroundColor3 = COLORS.Panel
panel.BackgroundTransparency = 0.05
panel.Visible = false
panel.Parent = gui
corner(panel)
FitPanel.Attach(panel, PANEL_SIZE)

text({
	Position = UDim2.fromOffset(18, 12),
	Size = UDim2.fromOffset(200, 30),
	TextSize = 22,
	Text = "Daily",
	Parent = panel,
})
local resetLabel = text({
	Name = "Reset",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -56, 0, 16),
	Size = UDim2.fromOffset(240, 24),
	Font = Enum.Font.Gotham,
	TextSize = 14,
	TextColor3 = COLORS.Muted,
	TextXAlignment = Enum.TextXAlignment.Right,
	Parent = panel,
})
local close = button({
	Name = "Close",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -12, 0, 12),
	Size = UDim2.fromOffset(34, 30),
	BackgroundColor3 = COLORS.Close,
	TextSize = 18,
	Text = "X",
	Parent = panel,
})
close.Activated:Connect(function()
	panel.Visible = false
end)

-- Login streak.
local loginRow = Instance.new("Frame")
loginRow.Name = "Login"
loginRow.Position = UDim2.fromOffset(14, 52)
loginRow.Size = UDim2.new(1, -28, 0, 152)
loginRow.BackgroundColor3 = COLORS.Row
loginRow.Parent = panel
corner(loginRow)
local streakLabel = text({
	Position = UDim2.fromOffset(12, 6),
	Size = UDim2.new(1, -150, 0, 24),
	TextSize = 16,
	Parent = loginRow,
})
local loginClaim = button({
	Name = "ClaimLogin",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -10, 0, 6),
	Size = UDim2.fromOffset(120, 30),
	TextSize = 15,
	Parent = loginRow,
})
local streakNote = text({
	Name = "StreakNote",
	Position = UDim2.fromOffset(12, 126),
	Size = UDim2.new(1, -24, 0, 18),
	Font = Enum.Font.Gotham,
	TextSize = 13,
	TextColor3 = COLORS.Egg,
	TextTruncate = Enum.TextTruncate.AtEnd,
	Parent = loginRow,
})
type DayBox = { Frame: Frame, Day: TextLabel, Amount: TextLabel }
local dayBoxes: { DayBox } = {}
for i = 1, 7 do
	local box = Instance.new("Frame")
	box.Name = `Day{i}`
	box.Position = UDim2.fromOffset(10 + (i - 1) * 74, 44)
	box.Size = UDim2.fromOffset(68, 78)
	box.Parent = loginRow
	corner(box, 8)
	local day = text({
		Size = UDim2.new(1, 0, 0, 30),
		Position = UDim2.fromOffset(0, 6),
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = `Day {i}`,
		Parent = box,
	})
	local amount = text({
		Size = UDim2.new(1, 0, 0, 30),
		Position = UDim2.fromOffset(0, 40),
		TextSize = 14,
		TextColor3 = COLORS.Cash,
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = box,
	})
	dayBoxes[i] = { Frame = box, Day = day, Amount = amount }
end

-- Quests.
text({
	Position = UDim2.fromOffset(18, 214),
	Size = UDim2.fromOffset(200, 24),
	TextSize = 16,
	Text = "Today's quests",
	Parent = panel,
})
type QuestRow = { Frame: Frame, Text: TextLabel, Fill: Frame, Count: TextLabel, Claim: TextButton }
local questRows: { QuestRow } = {}
for i = 1, QUEST_ROWS do
	local row = Instance.new("Frame")
	row.Name = `Quest{i}`
	row.Position = UDim2.fromOffset(14, 242 + (i - 1) * 64)
	row.Size = UDim2.new(1, -28, 0, 58)
	row.BackgroundColor3 = COLORS.Row
	row.Parent = panel
	corner(row)
	local label = text({
		Position = UDim2.fromOffset(12, 6),
		Size = UDim2.new(1, -150, 0, 22),
		TextSize = 15,
		Parent = row,
	})
	local bar = Instance.new("Frame")
	bar.Position = UDim2.fromOffset(12, 34)
	bar.Size = UDim2.new(1, -230, 0, 12)
	bar.BackgroundColor3 = COLORS.BarBack
	bar.Parent = row
	corner(bar, 6)
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BackgroundColor3 = COLORS.Bar
	fill.Parent = bar
	corner(fill, 6)
	local count = text({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -140, 0, 28),
		Size = UDim2.fromOffset(80, 24),
		Font = Enum.Font.Gotham,
		TextSize = 13,
		TextColor3 = COLORS.Muted,
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = row,
	})
	local claim = button({
		Name = "Claim",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.fromOffset(120, 38),
		TextSize = 14,
		Parent = row,
	})
	local index = i
	claim.Activated:Connect(function()
		local current = state
		local quest = current and current.Quests[index]
		if handlers and quest and not quest.Claimed and quest.Progress >= quest.Goal then
			handlers.ClaimQuest(quest.Id)
		end
	end)
	questRows[i] = { Frame = row, Text = label, Fill = fill, Count = count, Claim = claim }
end

loginClaim.Activated:Connect(function()
	if handlers and state and not state.LoginClaimed then
		handlers.ClaimLogin()
	end
end)

local function claimable(current: State): boolean
	if not current.LoginClaimed then
		return true
	end
	for _, quest in current.Quests do
		if not quest.Claimed and quest.Progress >= quest.Goal then
			return true
		end
	end
	return false
end

local function render()
	local current = state
	if current == nil then
		return
	end
	badge.Visible = claimable(current)
	resetLabel.Text = `New day in {formatTime(current.EndsAt - workspace:GetServerTimeNow())}`

	streakNote.Text = `Day {current.EggDay}: a {current.StreakEgg}`
		.. (if current.StreakCosmetic
			then ` · Day {current.CosmeticDay}: the exclusive {current.StreakCosmetic} explosion`
			else "")
		.. (
			if current.PendingEggs > 0
				then `. {current.PendingEggs} egg{if current.PendingEggs == 1 then "" else "s"} waiting for incubator room.`
				else ""
		)
	streakLabel.Text = if current.LoginClaimed
		then `Login streak: {current.Streak} day{if current.Streak == 1 then "" else "s"}. Come back tomorrow!`
		else `Login streak: day {current.Streak}`
	-- What a day of the cycle gives: (short text, is a special reward)
	local function dayReward(i: number): (string, boolean)
		if i == current.EggDay then
			return current.StreakEgg, true
		elseif i == current.CosmeticDay and current.StreakCosmetic then
			return current.StreakCosmetic, true
		end
		return formatCash(current.LoginRewards[i] or 0), false
	end
	loginClaim.Text = if current.LoginClaimed then "Claimed" else `Claim {(dayReward(current.CycleDay))}`
	loginClaim.BackgroundColor3 = if current.LoginClaimed then COLORS.Disabled else COLORS.Claim
	loginClaim.AutoButtonColor = not current.LoginClaimed
	for i, box in dayBoxes do
		local label, isStreak = dayReward(i)
		box.Amount.Text = label
		box.Amount.TextColor3 = if isStreak then COLORS.Egg else COLORS.Cash
		local done = i < current.CycleDay or (i == current.CycleDay and current.LoginClaimed)
		box.Frame.BackgroundColor3 = if done
			then COLORS.Done
			elseif i == current.CycleDay then COLORS.Today
			elseif isStreak then COLORS.Streak
			else COLORS.BarBack
		box.Day.Text = if done then "✓" else `Day {i}`
	end

	for i, row in questRows do
		local quest = current.Quests[i]
		row.Frame.Visible = quest ~= nil
		if quest == nil then
			continue
		end
		row.Text.Text = quest.Text
		row.Fill.Size = UDim2.fromScale(math.clamp(quest.Progress / quest.Goal, 0, 1), 1)
		row.Count.Text = `{quest.Progress}/{quest.Goal}`
		local ready = quest.Progress >= quest.Goal
		row.Claim.Text = if quest.Claimed then "Claimed" else formatCash(quest.Reward)
		row.Claim.BackgroundColor3 = if quest.Claimed or not ready then COLORS.Disabled else COLORS.Claim
		row.Claim.AutoButtonColor = ready and not quest.Claimed
	end
end

openButton.Activated:Connect(function()
	panel.Visible = not panel.Visible
	render()
end)

function DailyUI.Mount(newHandlers: Handlers)
	handlers = newHandlers
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	task.spawn(function()
		while true do
			task.wait(1)
			if panel.Visible then
				render()
			end
		end
	end)
end

function DailyUI.SetState(newState: State)
	state = newState
	render()
end

Panels.Register(panel, "Visible")

return DailyUI
