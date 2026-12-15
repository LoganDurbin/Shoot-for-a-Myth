--!strict
-- Builds and updates the shot interface. Placeholder visuals: functional, to
-- be replaced by proper art. Display only; it never decides anything.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Mutations = require(ReplicatedStorage.Shared.Config.Mutations)
local Odds = require(ReplicatedStorage.Shared.Odds)
local Rarities = require(ReplicatedStorage.Shared.Config.Rarities)
local ShotRules = require(ReplicatedStorage.Shared.ShotRules)
local Spots = require(ReplicatedStorage.Shared.Config.Spots)

local COLORS = {
	Panel = Color3.fromRGB(20, 22, 30),
	Miss = Color3.fromRGB(150, 45, 45),
	Yellow = Color3.fromRGB(235, 200, 60),
	Green = Color3.fromRGB(60, 210, 90),
	Needle = Color3.fromRGB(255, 255, 255),
	Text = Color3.fromRGB(240, 240, 240),
	Muted = Color3.fromRGB(160, 165, 180),
	Button = Color3.fromRGB(45, 50, 65),
	Accent = Color3.fromRGB(255, 140, 40),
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

-- Bottom panel: spot, meter, hint, shoot button
local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.AnchorPoint = Vector2.new(0.5, 1)
panel.Position = UDim2.new(0.5, 0, 1, -24)
panel.Size = UDim2.fromOffset(460, 130)
panel.BackgroundColor3 = COLORS.Panel
panel.BackgroundTransparency = 0.15
panel.Parent = gui
corner(panel, 12)

local spotLabel = label({
	Name = "Spot",
	Position = UDim2.fromOffset(16, 8),
	Size = UDim2.new(1, -150, 0, 24),
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = panel,
})

local meter = Instance.new("Frame")
meter.Name = "Meter"
meter.Position = UDim2.fromOffset(16, 44)
meter.Size = UDim2.new(1, -150, 0, 30)
meter.BackgroundColor3 = COLORS.Miss
meter.ClipsDescendants = true
meter.Parent = panel
corner(meter, 6)

local yellowZone = Instance.new("Frame")
yellowZone.Name = "Yellow"
yellowZone.BorderSizePixel = 0
yellowZone.BackgroundColor3 = COLORS.Yellow
yellowZone.Size = UDim2.fromScale(0, 1)
yellowZone.Parent = meter

local greenZone = Instance.new("Frame")
greenZone.Name = "Green"
greenZone.BorderSizePixel = 0
greenZone.BackgroundColor3 = COLORS.Green
greenZone.Size = UDim2.fromScale(0, 1)
greenZone.Parent = meter

local needle = Instance.new("Frame")
needle.Name = "Needle"
needle.BorderSizePixel = 0
needle.AnchorPoint = Vector2.new(0.5, 0)
needle.BackgroundColor3 = COLORS.Needle
needle.Size = UDim2.new(0, 4, 1, 0)
needle.Position = UDim2.fromScale(0, 0)
needle.Parent = meter

local hintLabel = label({
	Name = "Hint",
	Position = UDim2.fromOffset(16, 86),
	Size = UDim2.new(1, -150, 0, 30),
	TextSize = 15,
	TextColor3 = COLORS.Muted,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextWrapped = true,
	Parent = panel,
})

local shootButton = button("SHOOT", COLORS.Accent, panel)
shootButton.Name = "ShootButton"
shootButton.AnchorPoint = Vector2.new(1, 0.5)
shootButton.Position = UDim2.new(1, -14, 0.5, 0)
shootButton.Size = UDim2.fromOffset(110, 100)
shootButton.TextSize = 22

-- Decision panel: odds and choices after a make
local decision = Instance.new("Frame")
decision.Name = "Decision"
decision.AnchorPoint = Vector2.new(0.5, 0.5)
decision.Position = UDim2.fromScale(0.5, 0.45)
decision.Size = UDim2.fromOffset(380, 330)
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
ShotUI.CashOutButton = cashOutButton
ShotUI.StepBackButton = stepBackButton

function ShotUI.Mount()
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

function ShotUI.SetSpot(spotIndex: number)
	local spot = Spots.List[spotIndex]
	spotLabel.Text = `{spot.Name}  ({spotIndex}/{#Spots.List})`
end

function ShotUI.SetHint(text: string)
	hintLabel.Text = text
end

function ShotUI.ShowZones(zones: ShotRules.Zones?)
	if zones == nil then
		yellowZone.Size = UDim2.fromScale(0, 1)
		greenZone.Size = UDim2.fromScale(0, 1)
		return
	end
	yellowZone.Position = UDim2.fromScale(zones.YellowStart, 0)
	yellowZone.Size = UDim2.fromScale(zones.YellowEnd - zones.YellowStart, 1)
	greenZone.Position = UDim2.fromScale(zones.GreenStart, 0)
	greenZone.Size = UDim2.fromScale(zones.GreenEnd - zones.GreenStart, 1)
end

function ShotUI.SetNeedle(position: number)
	needle.Position = UDim2.fromScale(math.clamp(position, 0, 1), 0)
end

function ShotUI.ShowDecision(spotIndex: number, canStepBack: boolean)
	local spot = Spots.List[spotIndex]
	decisionTitle.Text = `Bucket! {spot.Name}`

	for _, child in oddsList:GetChildren() do
		if child:IsA("TextLabel") then
			child:Destroy()
		end
	end
	for order, entry in Odds.rarity(spot) do
		local info = Rarities.Info[entry.Id]
		label({
			Name = entry.Id,
			LayoutOrder = order,
			Size = UDim2.new(1, 0, 0, 20),
			TextSize = 16,
			TextColor3 = if entry.Id == "Secret" then COLORS.Text else info.Color,
			TextXAlignment = Enum.TextXAlignment.Left,
			Text = `{info.Name}   {percent(entry.Chance)}`,
			Parent = oddsList,
		})
	end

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
end

function ShotUI.HideDecision()
	decision.Visible = false
end

function ShotUI.Toast(text: string, color: Color3?)
	toastToken += 1
	local token = toastToken
	toast.Text = text
	toast.TextColor3 = color or COLORS.Text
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
