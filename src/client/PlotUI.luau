--!strict
-- The unit picker opened from an empty plot slot. Placeholder visuals.
-- Display only: choosing a unit sends a request the server validates.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Income = require(ReplicatedStorage.Shared.Income)
local Mutations = require(ReplicatedStorage.Shared.Config.Mutations)
local Rarities = require(ReplicatedStorage.Shared.Config.Rarities)
local Units = require(ReplicatedStorage.Shared.Config.Units)
local FitPanel = require(script.Parent.FitPanel)
local Panels = require(script.Parent.Panels)

export type Choice = { Uid: string, Id: string, Mutation: string }

local COLORS = {
	Panel = Color3.fromRGB(32, 44, 92),
	Row = Color3.fromRGB(56, 78, 150),
	Text = Color3.fromRGB(240, 240, 240),
	Muted = Color3.fromRGB(200, 212, 240),
	Income = Color3.fromRGB(120, 230, 120),
	Close = Color3.fromRGB(235, 64, 64),
}

local PlotUI = {}

local gui = Instance.new("ScreenGui")
gui.Name = "PlotUI"
gui.ResetOnSpawn = false
gui.Enabled = false

local panel = Instance.new("Frame")
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.fromOffset(380, 420)
FitPanel.Attach(panel, Vector2.new(380, 420))
panel.BackgroundColor3 = COLORS.Panel
panel.BackgroundTransparency = 0.05
panel.Parent = gui
Instance.new("UICorner").Parent = panel

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Position = UDim2.fromOffset(16, 10)
title.Size = UDim2.new(1, -70, 0, 30)
title.Font = Enum.Font.GothamBold
title.TextSize = 20
title.TextColor3 = COLORS.Text
title.TextXAlignment = Enum.TextXAlignment.Left
title.Text = "Place a unit"
title.Parent = panel

local close = Instance.new("TextButton")
close.Name = "Close"
close.AnchorPoint = Vector2.new(1, 0)
close.Position = UDim2.new(1, -10, 0, 10)
close.Size = UDim2.fromOffset(34, 30)
close.BackgroundColor3 = COLORS.Close
close.Font = Enum.Font.GothamBold
close.TextSize = 18
close.TextColor3 = COLORS.Text
close.Text = "X"
close.Parent = panel
Instance.new("UICorner").Parent = close

local list = Instance.new("ScrollingFrame")
list.Name = "List"
list.Position = UDim2.fromOffset(12, 50)
list.Size = UDim2.new(1, -24, 1, -62)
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

local empty = Instance.new("TextLabel")
empty.BackgroundTransparency = 1
empty.Size = UDim2.new(1, 0, 0, 60)
empty.Font = Enum.Font.Gotham
empty.TextSize = 16
empty.TextWrapped = true
empty.TextColor3 = COLORS.Muted
empty.Text = "No units to place. Make shots and cash out to earn units."

local onChoose: ((Choice) -> ())? = nil

close.Activated:Connect(function()
	PlotUI.Close()
end)

local function row(choice: Choice, order: number)
	local info = Units.ById[choice.Id]
	local rarity = Rarities.Info[info.Rarity]
	local mutation = (Mutations.Info :: any)[choice.Mutation]

	local button = Instance.new("TextButton")
	button.LayoutOrder = order
	button.Size = UDim2.new(1, -8, 0, 52)
	button.BackgroundColor3 = COLORS.Row
	button.AutoButtonColor = true
	button.Text = ""
	Instance.new("UICorner").Parent = button

	local swatch = Instance.new("Frame")
	swatch.Position = UDim2.fromOffset(8, 8)
	swatch.Size = UDim2.fromOffset(36, 36)
	swatch.BackgroundColor3 = rarity.Color
	swatch.Parent = button
	Instance.new("UICorner").Parent = swatch
	if choice.Mutation ~= "None" and mutation then
		local stroke = Instance.new("UIStroke")
		stroke.Color = mutation.Color
		stroke.Thickness = 3
		stroke.Parent = swatch
	end

	local name = Instance.new("TextLabel")
	name.BackgroundTransparency = 1
	name.Position = UDim2.fromOffset(54, 6)
	name.Size = UDim2.new(1, -150, 0, 22)
	name.Font = Enum.Font.GothamBold
	name.TextSize = 17
	name.TextColor3 = COLORS.Text
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.Text = info.Name
	name.Parent = button

	local detail = Instance.new("TextLabel")
	detail.BackgroundTransparency = 1
	detail.Position = UDim2.fromOffset(54, 27)
	detail.Size = UDim2.new(1, -150, 0, 18)
	detail.Font = Enum.Font.Gotham
	detail.TextSize = 14
	detail.TextColor3 = if choice.Mutation ~= "None" and mutation then mutation.Color else rarity.Color
	detail.TextXAlignment = Enum.TextXAlignment.Left
	detail.Text = if choice.Mutation ~= "None" and mutation then `{mutation.Name} {rarity.Name}` else rarity.Name
	detail.Parent = button

	local rate = Instance.new("TextLabel")
	rate.BackgroundTransparency = 1
	rate.AnchorPoint = Vector2.new(1, 0.5)
	rate.Position = UDim2.new(1, -12, 0.5, 0)
	rate.Size = UDim2.fromOffset(90, 22)
	rate.Font = Enum.Font.GothamBold
	rate.TextSize = 16
	rate.TextColor3 = COLORS.Income
	rate.TextXAlignment = Enum.TextXAlignment.Right
	rate.Text = `${Income.UnitRate(choice)}/s`
	rate.Parent = button

	button.Activated:Connect(function()
		local callback = onChoose
		PlotUI.Close()
		if callback then
			callback(choice)
		end
	end)
	button.Parent = list
end

function PlotUI.Mount()
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

-- Shows the units that can be placed, highest income first.
function PlotUI.OpenPicker(choices: { Choice }, choose: (Choice) -> ())
	for _, child in list:GetChildren() do
		if child:IsA("GuiObject") then
			child.Parent = nil
		end
	end
	table.sort(choices, function(a, b)
		local ra, rb = Income.UnitRate(a), Income.UnitRate(b)
		if ra ~= rb then
			return ra > rb
		end
		return a.Uid < b.Uid
	end)
	for i, choice in choices do
		if Units.ById[choice.Id] then
			row(choice, i)
		end
	end
	empty.Parent = if #choices == 0 then list else nil
	onChoose = choose
	gui.Enabled = true
end

function PlotUI.Close()
	onChoose = nil
	gui.Enabled = false
end

function PlotUI.IsOpen(): boolean
	return gui.Enabled
end

Panels.Register(gui, "Enabled", PlotUI.Close)

return PlotUI
