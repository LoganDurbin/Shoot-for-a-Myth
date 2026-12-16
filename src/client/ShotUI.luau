--!strict
-- Builds and updates the shot interface. Placeholder visuals: functional, to
-- be replaced by proper art. Display only; it never decides anything.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Mutations = require(ReplicatedStorage.Shared.Config.Mutations)
local Odds = require(ReplicatedStorage.Shared.Odds)
local Rarities = require(ReplicatedStorage.Shared.Config.Rarities)
local Spots = require(ReplicatedStorage.Shared.Config.Spots)
local FitPanel = require(script.Parent.FitPanel)
local HudButtons = require(script.Parent.HudButtons)
local Panels = require(script.Parent.Panels)

local COLORS = {
	Panel = Color3.fromRGB(32, 44, 92),
	Green = Color3.fromRGB(60, 210, 90),
	Text = Color3.fromRGB(240, 240, 240),
	Muted = Color3.fromRGB(200, 212, 240),
	Button = Color3.fromRGB(70, 120, 230),
	Accent = Color3.fromRGB(255, 140, 40),
	Robux = Color3.fromRGB(70, 205, 90),
	Chance = Color3.fromRGB(120, 200, 255),
}

local ShotUI = {}

local function corner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local function label(props: { [string]: any }): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.GothamBold
	l.TextColor3 = COLORS.Text
	l.TextSize = 18
	for k, v in props do
		(l :: any)[k] = v
	end
	return l
end

local function button(text: string, color: Color3, parent: Instance): TextButton
	local b = Instance.new("TextButton")
	b.Text = text
	b.Font = Enum.Font.GothamBold
	b.TextSize = 18
	b.TextColor3 = COLORS.Text
	b.BackgroundColor3 = color
	b.AutoButtonColor = true
	b.Parent = parent
	corner(b, 8)
	return b
end

local function percent(chance: number): string
	if chance >= 0.1 then
		return string.format("%.0f%%", chance * 100)
	elseif chance >= 0.01 then
		return string.format("%.1f%%", chance * 100)
	end
	return string.format("%.2f%%", chance * 100)
end

local gui = Instance.new("ScreenGui")
gui.Name = "ShotUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.DisplayOrder = 10 -- above ShotMeter

-- Prompt shown in shooting stance, e.g. "Free Throw  ·  Press E to shoot"
local prompt = label({
	Name = "Prompt",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -40),
	Size = UDim2.fromOffset(520, 36),
	TextSize = 22,
	TextStrokeTransparency = 0.35,
	TextStrokeColor3 = Color3.new(0, 0, 0),
	Visible = false,
	Parent = gui,
})

-- Touch devices only, while in shooting stance.
local shootButton = button("SHOOT", COLORS.Accent, gui)
shootButton.Name = "ShootButton"
shootButton.AnchorPoint = Vector2.new(1, 1)
shootButton.Position = UDim2.new(1, -40, 1, -120)
shootButton.Size = UDim2.fromOffset(120, 120)
shootButton.TextSize = 24
shootButton.Visible = false
corner(shootButton, 60)

-- Leave the court, shown in stance between shots (all devices).
local leaveButton = button("Leave Court", COLORS.Button, gui)
leaveButton.Name = "LeaveButton"
leaveButton.AnchorPoint = Vector2.new(0, 1)
leaveButton.Position = UDim2.new(0, 20, 1, -40)
leaveButton.Size = UDim2.fromOffset(140, 44)
leaveButton.Visible = false

-- Decision panel: odds and choices after a make
local decision = Instance.new("Frame")
decision.Name = "Decision"
decision.AnchorPoint = Vector2.new(0.5, 0.5)
decision.Position = UDim2.fromScale(0.5, 0.5)
decision.Size = UDim2.fromOffset(380, 330)
FitPanel.Attach(decision, Vector2.new(380, 330))
decision.BackgroundColor3 = COLORS.Panel
decision.BackgroundTransparency = 0.05
decision.Visible = false
decision.Parent = gui
corner(decision, 12)

local decisionTitle = label({
	Name = "Title",
	Position = UDim2.fromOffset(0, 10),
	Size = UDim2.new(1, 0, 0, 30),
	TextSize = 24,
	Parent = decision,
})

label({
	Name = "OddsHeader",
	Position = UDim2.fromOffset(20, 44),
	Size = UDim2.new(1, -40, 0, 20),
	TextSize = 14,
	TextColor3 = COLORS.Muted,
	TextXAlignment = Enum.TextXAlignment.Left,
	Text = "Cash-out odds from this spot",
	Parent = decision,
})

local oddsList = Instance.new("Frame")
oddsList.Name = "Odds"
oddsList.BackgroundTransparency = 1
oddsList.Position = UDim2.fromOffset(20, 66)
oddsList.Size = UDim2.new(1, -40, 0, 150)
oddsList.Parent = decision
local oddsLayout = Instance.new("UIListLayout")
oddsLayout.SortOrder = Enum.SortOrder.LayoutOrder
oddsLayout.Parent = oddsList

local riskLabel = label({
	Name = "Risk",
	Position = UDim2.fromOffset(20, 220),
	Size = UDim2.new(1, -40, 0, 36),
	TextSize = 14,
	TextColor3 = COLORS.Muted,
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = decision,
})

local cashOutButton = button("Cash Out", COLORS.Green, decision)
cashOutButton.Name = "CashOut"
cashOutButton.Position = UDim2.new(0, 20, 1, -64)
cashOutButton.Size = UDim2.new(0.5, -25, 0, 48)

local stepBackButton = button("Step Back", COLORS.Accent, decision)
stepBackButton.Name = "StepBack"
stepBackButton.TextSize = 15
stepBackButton.TextWrapped = true
stepBackButton.Position = UDim2.new(0.5, 5, 1, -64)
stepBackButton.Size = UDim2.new(0.5, -25, 0, 48)

-- Second Chance panel: after a miss past the starting spot, for a few
-- seconds. Shows the cash-out odds the player would be playing on for.
local secondChance = Instance.new("Frame")
secondChance.Name = "SecondChance"
secondChance.AnchorPoint = Vector2.new(0.5, 0.5)
secondChance.Position = UDim2.fromScale(0.5, 0.5)
secondChance.Size = UDim2.fromOffset(380, 360)
FitPanel.Attach(secondChance, Vector2.new(380, 360))
secondChance.BackgroundColor3 = COLORS.Panel
secondChance.BackgroundTransparency = 0.05
secondChance.Visible = false
secondChance.Parent = gui
corner(secondChance, 12)

local chanceTitle = label({
	Name = "Title",
	Position = UDim2.fromOffset(0, 10),
	Size = UDim2.new(1, 0, 0, 30),
	TextSize = 24,
	TextColor3 = COLORS.Chance,
	Text = "Second Chance?",
	Parent = secondChance,
})

local chanceInfo = label({
	Name = "Info",
	Position = UDim2.fromOffset(20, 42),
	Size = UDim2.new(1, -40, 0, 36),
	TextSize = 14,
	TextColor3 = COLORS.Muted,
	TextWrapped = true,
	Parent = secondChance,
})

local chanceOdds = Instance.new("Frame")
chanceOdds.Name = "Odds"
chanceOdds.BackgroundTransparency = 1
chanceOdds.Position = UDim2.fromOffset(20, 82)
chanceOdds.Size = UDim2.new(1, -40, 0, 150)
chanceOdds.Parent = secondChance
local chanceOddsLayout = Instance.new("UIListLayout")
chanceOddsLayout.SortOrder = Enum.SortOrder.LayoutOrder
chanceOddsLayout.Parent = chanceOdds

local chanceTimer = label({
	Name = "Timer",
	Position = UDim2.new(0, 20, 1, -116),
	Size = UDim2.new(1, -40, 0, 20),
	TextSize = 14,
	TextColor3 = COLORS.Muted,
	Parent = secondChance,
})

local chanceButton = button("Use Second Chance", COLORS.Robux, secondChance)
chanceButton.Name = "Use"
chanceButton.TextSize = 16
chanceButton.Position = UDim2.new(0, 20, 1, -92)
chanceButton.Size = UDim2.new(1, -40, 0, 44)

local declineButton = button("No thanks", COLORS.Button, secondChance)
declineButton.Name = "Decline"
declineButton.TextSize = 14
declineButton.Position = UDim2.new(0, 20, 1, -42)
declineButton.Size = UDim2.new(1, -40, 0, 32)

-- Toast: short result messages
local toast = label({
	Name = "Toast",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 70),
	Size = UDim2.fromOffset(600, 44),
	TextSize = 28,
	TextStrokeTransparency = 0.4,
	TextTransparency = 1,
	TextStrokeColor3 = Color3.new(0, 0, 0),
	Parent = gui,
})
local toastToken = 0

ShotUI.ShootButton = shootButton
ShotUI.LeaveButton = leaveButton
ShotUI.CashOutButton = cashOutButton
ShotUI.StepBackButton = stepBackButton
ShotUI.SecondChanceButton = chanceButton
ShotUI.DeclineChanceButton = declineButton

function ShotUI.Mount()
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

-- text = nil hides the prompt.
function ShotUI.SetPrompt(text: string?)
	prompt.Visible = text ~= nil
	prompt.Text = text or ""
end

function ShotUI.SetTouchButtonVisible(visible: boolean)
	shootButton.Visible = visible
end

function ShotUI.SetLeaveVisible(visible: boolean)
	leaveButton.Visible = visible
end

local rarityLuck = 1

-- The player's Roll Luck, so the odds shown include it (the server rolls
-- with the same value).
function ShotUI.SetRarityLuck(luck: number)
	rarityLuck = luck
end

-- The cash-out odds from a spot (with the player's Roll Luck) into a list.
local function fillOdds(list: Frame, spot: Spots.SpotInfo)
	for _, child in list:GetChildren() do
		if child:IsA("TextLabel") then
			child:Destroy()
		end
	end
	for order, entry in Odds.rarity(spot, rarityLuck) do
		local info = Rarities.Info[entry.Id]
		label({
			Name = entry.Id,
			LayoutOrder = order,
			Size = UDim2.new(1, 0, 0, 20),
			TextSize = 16,
			TextColor3 = if entry.Id == "Secret" then COLORS.Text else info.Color,
			TextXAlignment = Enum.TextXAlignment.Left,
			Text = `{info.Name}   {percent(entry.Chance)}`,
			Parent = list,
		})
	end
end

function ShotUI.ShowDecision(spotIndex: number, canStepBack: boolean)
	local spot = Spots.List[spotIndex]
	decisionTitle.Text = `Bucket! {spot.Name}`
	fillOdds(oddsList, spot)

	stepBackButton.Visible = canStepBack
	if canStepBack then
		local nextSpot = Spots.List[spotIndex + 1]
		stepBackButton.Text = `Step Back: {nextSpot.Name}`
		riskLabel.Text =
			`Step back for better odds. A miss from {nextSpot.Name} ends the series and pays ${nextSpot.MissPayout}.`
		cashOutButton.Size = UDim2.new(0.5, -25, 0, 48)
	else
		riskLabel.Text = "This is the furthest spot. Cash out your roll."
		cashOutButton.Size = UDim2.new(1, -40, 0, 48)
	end
	decision.Visible = true
	Panels.SelectFirst(decision)
end

function ShotUI.HideDecision()
	decision.Visible = false
	Panels.ClearSelection(decision)
end

-- owned: Second Chances the player has; price: the purchase button's text
-- when they have none.
function ShotUI.ShowSecondChance(spotIndex: number, owned: number, price: string)
	local spot = Spots.List[spotIndex]
	chanceTitle.Text = "Second Chance?"
	chanceInfo.Text = `Keep your series going: shoot again from {spot.Name}. Cash-out odds from there:`
	fillOdds(chanceOdds, spot)
	ShotUI.SetSecondChanceOwned(owned, price)
	secondChance.Visible = true
	Panels.SelectFirst(secondChance)
end

function ShotUI.SetSecondChanceOwned(owned: number, price: string)
	chanceButton.Text = if owned > 0 then `Use Second Chance ({owned} left)` else `Buy Second Chance  {price}`
end

function ShotUI.SetSecondChanceTime(seconds: number)
	chanceTimer.Text = `{math.max(math.ceil(seconds), 0)}s left`
end

function ShotUI.HideSecondChance()
	secondChance.Visible = false
	Panels.ClearSelection(secondChance)
end

function ShotUI.Toast(text: string, color: Color3?)
	toastToken += 1
	local token = toastToken
	toast.Text = text
	toast.TextColor3 = color or COLORS.Text
	-- On touch screens the panels fill the height: keep the toast at the top.
	local touch = HudButtons.IsTouch()
	toast.Position = UDim2.new(0.5, 0, 0, if touch then 4 else 70)
	toast.TextSize = if touch then 22 else 28
	toast.TextTransparency = 0
	toast.TextStrokeTransparency = 0.4
	task.delay(2.5, function()
		if token == toastToken then
			TweenService:Create(toast, TweenInfo.new(0.5), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		end
	end)
end

function ShotUI.UnitText(unitName: string, rarity: string, mutation: string): (string, Color3)
	local rarityInfo = (Rarities.Info :: any)[rarity]
	local mutationInfo = (Mutations.Info :: any)[mutation]
	local prefix = if mutation ~= "None" and mutationInfo then mutationInfo.Name .. " " else ""
	return `{rarityInfo.Name}: {prefix}{unitName}!`, rarityInfo.Color
end

return ShotUI
