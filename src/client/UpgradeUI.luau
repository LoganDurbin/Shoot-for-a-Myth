--!strict
-- The Upgrades panel, opened at the Upgrades stall. Placeholder visuals.
-- Display only: buttons send requests the server validates.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rebirth = require(ReplicatedStorage.Shared.Config.Rebirth)
local Spots = require(ReplicatedStorage.Shared.Config.Spots)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)
local FitPanel = require(script.Parent.FitPanel)
local Panels = require(script.Parent.Panels)

export type State = {
	Levels: Upgrades.Levels,
	StartSpot: number,
	BestSpot: number,
	Cash: number,
	Rebirths: number,
}

export type Handlers = {
	Buy: (id: string) -> (),
	SetStartSpot: (index: number) -> (),
	Rebirth: (count: number) -> (),
}

local COLORS = {
	Panel = Color3.fromRGB(32, 44, 92),
	Row = Color3.fromRGB(56, 78, 150),
	Text = Color3.fromRGB(240, 240, 240),
	Muted = Color3.fromRGB(200, 212, 240),
	Effect = Color3.fromRGB(120, 230, 120),
	Buy = Color3.fromRGB(70, 205, 90),
	Disabled = Color3.fromRGB(110, 118, 140),
	Arrow = Color3.fromRGB(70, 120, 230),
	Close = Color3.fromRGB(235, 64, 64),
	Cash = Color3.fromRGB(255, 205, 60),
	Rebirth = Color3.fromRGB(120, 70, 200),
	RebirthRow = Color3.fromRGB(98, 58, 170),
	Confirm = Color3.fromRGB(235, 64, 64),
}
local CONFIRM_SECONDS = 3

local UpgradeUI = {}

local gui = Instance.new("ScreenGui")
gui.Name = "UpgradeUI"
gui.ResetOnSpawn = false
gui.Enabled = false

local function corner(parent: Instance)
	Instance.new("UICorner").Parent = parent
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
	b.AutoButtonColor = true
	for k, v in props do
		(b :: any)[k] = v
	end
	corner(b)
	return b
end

local panel = Instance.new("Frame")
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.fromOffset(520, 470)
FitPanel.Attach(panel, Vector2.new(520, 470))
panel.BackgroundColor3 = COLORS.Panel
panel.BackgroundTransparency = 0.05
panel.Parent = gui
corner(panel)

text({
	Position = UDim2.fromOffset(18, 12),
	Size = UDim2.fromOffset(200, 30),
	TextSize = 22,
	Text = "Upgrades",
	Parent = panel,
})
local cashLabel = text({
	Name = "Cash",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -60, 0, 12),
	Size = UDim2.fromOffset(200, 30),
	TextSize = 20,
	TextColor3 = COLORS.Cash,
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

-- Starting spot selector.
local startRow = Instance.new("Frame")
startRow.Position = UDim2.fromOffset(14, 52)
startRow.Size = UDim2.new(1, -28, 0, 44)
startRow.BackgroundColor3 = COLORS.Row
startRow.Parent = panel
corner(startRow)
text({
	Position = UDim2.fromOffset(12, 0),
	Size = UDim2.fromOffset(150, 44),
	TextSize = 16,
	Text = "Start series at",
	Parent = startRow,
})
local prevSpot = button({
	Name = "PrevSpot",
	Position = UDim2.fromOffset(176, 7),
	Size = UDim2.fromOffset(34, 30),
	BackgroundColor3 = COLORS.Arrow,
	TextSize = 18,
	Text = "<",
	Parent = startRow,
})
local spotName = text({
	Name = "SpotName",
	Position = UDim2.fromOffset(214, 0),
	Size = UDim2.fromOffset(170, 44),
	TextSize = 17,
	TextXAlignment = Enum.TextXAlignment.Center,
	Parent = startRow,
})
local nextSpot = button({
	Name = "NextSpot",
	Position = UDim2.fromOffset(388, 7),
	Size = UDim2.fromOffset(34, 30),
	BackgroundColor3 = COLORS.Arrow,
	TextSize = 18,
	Text = ">",
	Parent = startRow,
})

local list = Instance.new("ScrollingFrame")
list.Name = "List"
list.Position = UDim2.fromOffset(14, 104)
list.Size = UDim2.new(1, -28, 1, -116)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.ScrollBarThickness = 6
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new()
list.Parent = panel
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 6)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = list

local handlers: Handlers? = nil
local state: State? = nil

type Row = { Level: TextLabel, Effect: TextLabel, Buy: TextButton }
local rows: { [string]: Row } = {}

for order, info in Upgrades.List do
	local row = Instance.new("Frame")
	row.Name = info.Id
	row.LayoutOrder = order
	row.Size = UDim2.new(1, -8, 0, 62)
	row.BackgroundColor3 = COLORS.Row
	row.Parent = list
	corner(row)
	text({
		Position = UDim2.fromOffset(12, 6),
		Size = UDim2.fromOffset(200, 22),
		TextSize = 17,
		Text = info.Name,
		Parent = row,
	})
	local level = text({
		Name = "Level",
		Position = UDim2.fromOffset(200, 6),
		Size = UDim2.fromOffset(80, 22),
		TextSize = 14,
		TextColor3 = COLORS.Muted,
		Parent = row,
	})
	local effect = text({
		Name = "Effect",
		Position = UDim2.fromOffset(12, 32),
		Size = UDim2.new(1, -150, 0, 22),
		Font = Enum.Font.Gotham,
		TextSize = 14,
		TextColor3 = COLORS.Effect,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = row,
	})
	local buy = button({
		Name = "Buy",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.fromOffset(118, 40),
		BackgroundColor3 = COLORS.Buy,
		TextSize = 16,
		Parent = row,
	})
	buy.Activated:Connect(function()
		if handlers then
			handlers.Buy(info.Id)
		end
	end)
	rows[info.Id] = { Level = level, Effect = effect, Buy = buy }
end

-- Rebirth, under the upgrades.
local rebirthRow = Instance.new("Frame")
rebirthRow.Name = "Rebirth"
rebirthRow.LayoutOrder = #Upgrades.List + 1
rebirthRow.Size = UDim2.new(1, -8, 0, 100)
rebirthRow.BackgroundColor3 = COLORS.RebirthRow
rebirthRow.Parent = list
corner(rebirthRow)
local rebirthTitle = text({
	Position = UDim2.fromOffset(12, 6),
	Size = UDim2.new(1, -150, 0, 22),
	TextSize = 17,
	Parent = rebirthRow,
})
local rebirthInfo = text({
	Name = "Info",
	Position = UDim2.fromOffset(12, 30),
	Size = UDim2.new(1, -150, 0, 64),
	Font = Enum.Font.Gotham,
	TextSize = 13,
	TextColor3 = COLORS.Muted,
	TextWrapped = true,
	RichText = true,
	TextYAlignment = Enum.TextYAlignment.Top,
	Parent = rebirthRow,
})
local rebirthButton = button({
	Name = "RebirthButton",
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -10, 0.5, 0),
	Size = UDim2.fromOffset(118, 44),
	BackgroundColor3 = COLORS.Rebirth,
	TextSize = 14,
	TextWrapped = true,
	Parent = rebirthRow,
})
local confirmUntil = 0

local function formatCash(amount: number): string
	local digits = tostring(math.floor(amount)):reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return "$" .. digits:gsub("^,", "")
end

local function render()
	local current = state
	if current == nil then
		return
	end
	cashLabel.Text = formatCash(current.Cash)

	local maxStart = Upgrades.MaxStartSpot(current.Levels)
	local start = math.clamp(current.StartSpot, 1, maxStart)
	spotName.Text = Spots.List[start].Name
	prevSpot.Visible = start > 1
	nextSpot.Visible = start < maxStart

	local count = current.Rebirths or 0
	local rebirthCost = Rebirth.Cost(count)
	local function bonus(n: number): string
		return `income x{string.format("%.1f", Rebirth.IncomeMultiplier(n))}, Roll Luck x{string.format(
			"%.1f",
			Rebirth.LuckMultiplier(n)
		)}`
	end
	rebirthTitle.Text = if count > 0 then `Rebirth (done {count})` else "Rebirth"
	rebirthInfo.Text = `<font color="#78E678">{bonus(count)}  →  {bonus(count + 1)}</font>\nResets cash, uncollected income and upgrades. Beasts, Index and cosmetics are kept.`
		.. (if count == 0 then " First rebirth: the Reborn trail." else "")
	local canRebirth = current.Cash >= rebirthCost
	if os.clock() < confirmUntil then
		rebirthButton.Text = "Confirm?"
		rebirthButton.BackgroundColor3 = COLORS.Confirm
	else
		rebirthButton.Text = formatCash(rebirthCost)
		rebirthButton.BackgroundColor3 = if canRebirth then COLORS.Rebirth else COLORS.Disabled
	end
	rebirthButton.AutoButtonColor = canRebirth

	for _, info in Upgrades.List do
		local row = rows[info.Id]
		local level = Upgrades.Level(current.Levels, info.Id)
		local cost = Upgrades.NextCost(current.Levels, info.Id)
		row.Level.Text = `Lv {level}/{info.MaxLevel}`
		if cost == nil then
			row.Effect.Text = info.Format(level)
			row.Buy.Text = "MAX"
			row.Buy.BackgroundColor3 = COLORS.Disabled
			row.Buy.AutoButtonColor = false
			continue
		end
		row.Effect.Text = `{info.Format(level)}  →  {info.Format(level + 1)}`
		local blocked = info.Id == "StartingSpot" and current.BestSpot < level + 2
		if blocked then
			row.Effect.Text = `Make a shot from {Spots.List[level + 2].Name} to unlock`
		end
		local affordable = current.Cash >= cost and not blocked
		row.Buy.Text = formatCash(cost)
		row.Buy.BackgroundColor3 = if affordable then COLORS.Buy else COLORS.Disabled
		row.Buy.AutoButtonColor = affordable
	end
end

prevSpot.Activated:Connect(function()
	if handlers and state then
		handlers.SetStartSpot(state.StartSpot - 1)
	end
end)
nextSpot.Activated:Connect(function()
	if handlers and state then
		handlers.SetStartSpot(state.StartSpot + 1)
	end
end)
close.Activated:Connect(function()
	UpgradeUI.Close()
end)
rebirthButton.Activated:Connect(function()
	local current = state
	if handlers == nil or current == nil or current.Cash < Rebirth.Cost(current.Rebirths or 0) then
		return
	end
	if os.clock() < confirmUntil then
		confirmUntil = 0
		handlers.Rebirth(current.Rebirths or 0)
	else
		confirmUntil = os.clock() + CONFIRM_SECONDS
		task.delay(CONFIRM_SECONDS, render)
	end
	render()
end)

function UpgradeUI.Mount(newHandlers: Handlers)
	handlers = newHandlers
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

function UpgradeUI.SetState(newState: State)
	state = newState
	render()
end

function UpgradeUI.Open()
	render()
	gui.Enabled = true
end

function UpgradeUI.Close()
	gui.Enabled = false
end

Panels.Register(gui, "Enabled", UpgradeUI.Close)

return UpgradeUI
