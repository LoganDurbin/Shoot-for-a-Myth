--!strict
-- The Index panel (HUD button): one section per rarity with a card per unit,
-- each showing which mutations have been found, plus the set bonuses. Units
-- never found show as a dark silhouette with "???". Counting is shared
-- Index, the same as the server's.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FitPanel = require(script.Parent.FitPanel)
local Panels = require(script.Parent.Panels)
local Index = require(ReplicatedStorage.Shared.Index)
local Mutations = require(ReplicatedStorage.Shared.Config.Mutations)
local Rarities = require(ReplicatedStorage.Shared.Config.Rarities)
local Units = require(ReplicatedStorage.Shared.Config.Units)
local HudButtons = require(script.Parent.HudButtons)

local COLORS = {
	Panel = Color3.fromRGB(32, 44, 92),
	Section = Color3.fromRGB(46, 62, 122),
	Card = Color3.fromRGB(56, 78, 150),
	Silhouette = Color3.fromRGB(14, 15, 20),
	Text = Color3.fromRGB(240, 240, 240),
	Muted = Color3.fromRGB(200, 212, 240),
	Done = Color3.fromRGB(120, 220, 140),
	DotOff = Color3.fromRGB(80, 96, 150),
	Close = Color3.fromRGB(235, 64, 64),
	Hud = Color3.fromRGB(46, 62, 122),
}
local PANEL_SIZE = Vector2.new(720, 500)
local CARD_SIZE = Vector2.new(158, 78)
local CARDS_PER_ROW = 4 -- a rarity with more units wraps onto further rows

local IndexUI = {}

local gui = Instance.new("ScreenGui")
gui.Name = "IndexUI"
gui.ResetOnSpawn = false

local found: Index.Found = {}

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

local function percent(multiplier: number): string
	return string.format("+%d%%", math.floor((multiplier - 1) * 100 + 0.5))
end

local openButton = button({
	Name = "OpenIndex",
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 12, 0.5, 144),
	Size = UDim2.fromOffset(96, 40),
	BackgroundColor3 = COLORS.Hud,
	BackgroundTransparency = 0.1,
	TextSize = 16,
	Text = "Index",
	Parent = gui,
})
HudButtons.Add(openButton, 4, "📖", Color3.fromRGB(150, 90, 235))

local panel = Instance.new("Frame")
panel.Name = "Index"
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
	Size = UDim2.fromOffset(120, 30),
	TextSize = 22,
	Text = "Index",
	Parent = panel,
})
local progress = text({
	Name = "Progress",
	Position = UDim2.fromOffset(110, 16),
	Size = UDim2.fromOffset(200, 24),
	TextSize = 16,
	TextColor3 = COLORS.Muted,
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

-- Bonus summary and the three mutation sets.
local bonuses = text({
	Name = "Bonuses",
	Position = UDim2.fromOffset(18, 46),
	Size = UDim2.new(1, -36, 0, 20),
	Font = Enum.Font.Gotham,
	TextSize = 14,
	TextColor3 = COLORS.Muted,
	RichText = true,
	Parent = panel,
})
local mutationChips: { [string]: TextLabel } = {}
for i, mutation in Index.SET_MUTATIONS do
	local chip = text({
		Name = `Set{mutation}`,
		Position = UDim2.fromOffset(18 + (i - 1) * 228, 72),
		Size = UDim2.fromOffset(220, 26),
		BackgroundTransparency = 0,
		BackgroundColor3 = COLORS.Section,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = panel,
	})
	corner(chip, 6)
	mutationChips[mutation] = chip
end

local scroll = Instance.new("ScrollingFrame")
scroll.Name = "Sections"
scroll.Position = UDim2.fromOffset(14, 106)
scroll.Size = UDim2.new(1, -28, 1, -118)
scroll.BackgroundTransparency = 1
scroll.BorderSizePixel = 0
scroll.ScrollBarThickness = 6
scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
scroll.CanvasSize = UDim2.new()
scroll.Parent = panel
local scrollLayout = Instance.new("UIListLayout")
scrollLayout.SortOrder = Enum.SortOrder.LayoutOrder
scrollLayout.Padding = UDim.new(0, 8)
scrollLayout.Parent = scroll

type Card = { Swatch: Frame, Mark: TextLabel, Name: TextLabel, Dots: { [string]: Frame } }
type Section = { Status: TextLabel, Cards: { [string]: Card } }

local sections: { [string]: Section } = {}

for order, rarity in Rarities.Order do
	local pool = Units.ByRarity[rarity] or {}
	if #pool == 0 then
		continue
	end
	local info = Rarities.Info[rarity]
	local section = Instance.new("Frame")
	section.Name = rarity
	section.LayoutOrder = order
	local rows = math.ceil(#pool / CARDS_PER_ROW)
	section.Size = UDim2.new(1, -8, 0, 34 + rows * (CARD_SIZE.Y + 8) + 2)
	section.BackgroundColor3 = COLORS.Section
	section.Parent = scroll
	corner(section, 8)
	text({
		Position = UDim2.fromOffset(12, 6),
		Size = UDim2.fromOffset(160, 22),
		TextSize = 16,
		TextColor3 = if rarity == "Secret" then COLORS.Text else info.Color,
		Text = info.Name,
		Parent = section,
	})
	local status = text({
		Name = "Status",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 6),
		Size = UDim2.fromOffset(300, 22),
		Font = Enum.Font.Gotham,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = section,
	})
	local cards: { [string]: Card } = {}
	for i, unit in pool do
		local card = Instance.new("Frame")
		card.Name = unit.Id
		local column, row = (i - 1) % CARDS_PER_ROW, (i - 1) // CARDS_PER_ROW
		card.Position = UDim2.fromOffset(10 + column * (CARD_SIZE.X + 8), 34 + row * (CARD_SIZE.Y + 8))
		card.Size = UDim2.fromOffset(CARD_SIZE.X, CARD_SIZE.Y)
		card.BackgroundColor3 = COLORS.Card
		card.Parent = section
		corner(card, 8)
		local swatch = Instance.new("Frame")
		swatch.Name = "Swatch"
		swatch.Position = UDim2.fromOffset(8, 8)
		swatch.Size = UDim2.fromOffset(40, 40)
		swatch.Parent = card
		corner(swatch, 8)
		local mark = text({
			Size = UDim2.fromScale(1, 1),
			TextSize = 22,
			TextXAlignment = Enum.TextXAlignment.Center,
			Text = "?",
			TextColor3 = COLORS.Muted,
			Parent = swatch,
		})
		local name = text({
			Position = UDim2.fromOffset(56, 10),
			Size = UDim2.new(1, -62, 0, 34),
			TextSize = 13,
			TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Top,
			Parent = card,
		})
		local dots: { [string]: Frame } = {}
		for d, mutation in Mutations.Order do
			local dot = Instance.new("Frame")
			dot.Name = mutation
			dot.Position = UDim2.fromOffset(8 + (d - 1) * 20, 56)
			dot.Size = UDim2.fromOffset(14, 14)
			dot.Parent = card
			corner(dot, 7)
			local stroke = Instance.new("UIStroke")
			stroke.Color = Mutations.Info[mutation].Color
			stroke.Thickness = 1.5
			stroke.Parent = dot
			dots[mutation] = dot
		end
		cards[unit.Id] = { Swatch = swatch, Mark = mark, Name = name, Dots = dots }
	end
	sections[rarity] = { Status = status, Cards = cards }
end

local function render()
	progress.Text = `{Index.Count(found)} / {Index.Total()} found`
	local income = Index.IncomeMultiplier(found)
	local luck = Index.MutationLuckMultiplier(found)
	local complete = Index.IsComplete(found)
	bonuses.Text = `Plot income <b>{percent(income)}</b>   ·   Mutation Luck <b>{percent(luck)}</b>   ·   `
		.. (if complete then "Collector ball <b>unlocked</b>" else "Find everything for the Collector ball")
	for _, mutation in Index.SET_MUTATIONS do
		local have, total = Index.MutationProgress(found, mutation)
		local chip = mutationChips[mutation]
		local done = have == total
		chip.Text = if done
			then `{Mutations.Info[mutation].Name} set done: Mutation Luck +{math.floor(Index.MUTATION_SET_LUCK * 100)}%`
			else `{Mutations.Info[mutation].Name} set {have}/{total}`
		chip.TextColor3 = if done then COLORS.Done else Mutations.Info[mutation].Color
	end
	for rarity, section in sections do
		local have, total = Index.RarityProgress(found, rarity :: Rarities.RarityId)
		local bonus = `+{math.floor(Index.RARITY_SET_INCOME * 100)}% income`
		section.Status.Text = if have == total
			then `Complete: {bonus}`
			else `{have}/{total} found · complete for {bonus}`
		section.Status.TextColor3 = if have == total then COLORS.Done else COLORS.Muted
		local color = Rarities.Info[rarity :: Rarities.RarityId].Color
		for unitId, card in section.Cards do
			local seen = Index.HasUnit(found, unitId)
			card.Swatch.BackgroundColor3 = if seen then color else COLORS.Silhouette
			card.Mark.Visible = not seen
			card.Name.Text = if seen then Units.ById[unitId].Name else "???"
			card.Name.TextColor3 = if seen then COLORS.Text else COLORS.Muted
			for mutation, dot in card.Dots do
				local has = found[Index.Key(unitId, mutation)] == true
				dot.BackgroundColor3 = if has then Mutations.Info[mutation :: any].Color else COLORS.DotOff
			end
		end
	end
end

openButton.Activated:Connect(function()
	panel.Visible = not panel.Visible
	if panel.Visible then
		render()
	end
end)

function IndexUI.Mount()
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

function IndexUI.SetFound(newFound: Index.Found)
	found = newFound
	if panel.Visible then
		render()
	end
end

Panels.Register(panel, "Visible")

return IndexUI
