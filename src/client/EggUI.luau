--!strict
-- The Eggs panel, opened at the Eggs stall: the incubator (eggs with their
-- countdowns, or a Hatch button once ready) and one card per egg tier with
-- price, hatch time and odds (including the player's Roll Luck) shown
-- before purchase. Placeholder visuals; buttons send requests the server
-- validates.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Eggs = require(ReplicatedStorage.Shared.Config.Eggs)
local Odds = require(ReplicatedStorage.Shared.Odds)
local Rarities = require(ReplicatedStorage.Shared.Config.Rarities)
local FitPanel = require(script.Parent.FitPanel)
local Panels = require(script.Parent.Panels)

export type IncubatingEgg = { Uid: string, EggId: string, HatchesAt: number }

export type State = {
	Eggs: { IncubatingEgg },
	Slots: number,
	Cash: number,
}

export type Handlers = {
	Buy: (eggId: string) -> (),
	Hatch: (uid: string) -> (),
}

local COLORS = {
	Panel = Color3.fromRGB(32, 44, 92),
	Card = Color3.fromRGB(56, 78, 150),
	Slot = Color3.fromRGB(46, 62, 122),
	Text = Color3.fromRGB(240, 240, 240),
	Muted = Color3.fromRGB(200, 212, 240),
	Buy = Color3.fromRGB(70, 205, 90),
	Hatch = Color3.fromRGB(230, 150, 30),
	Disabled = Color3.fromRGB(110, 118, 140),
	Close = Color3.fromRGB(235, 64, 64),
	Cash = Color3.fromRGB(255, 205, 60),
}
local MAX_SLOTS_SHOWN = 6
local REFRESH_INTERVAL = 0.25

local EggUI = {}

local gui = Instance.new("ScreenGui")
gui.Name = "EggUI"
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
	for k, v in props do
		(b :: any)[k] = v
	end
	corner(b)
	return b
end

local function formatCash(amount: number): string
	local digits = tostring(math.floor(amount)):reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return "$" .. digits:gsub("^,", "")
end

local function percent(chance: number): string
	local value = chance * 100
	if value >= 10 then
		return string.format("%.0f%%", value)
	elseif value >= 1 then
		return string.format("%.1f%%", value)
	end
	return string.format("%.2f%%", value)
end

local panel = Instance.new("Frame")
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.fromOffset(640, 480)
FitPanel.Attach(panel, Vector2.new(640, 480))
panel.BackgroundColor3 = COLORS.Panel
panel.BackgroundTransparency = 0.05
panel.Parent = gui
corner(panel)

text({
	Position = UDim2.fromOffset(18, 12),
	Size = UDim2.fromOffset(200, 30),
	TextSize = 22,
	Text = "Eggs",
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

-- Incubator.
local incubatorTitle = text({
	Name = "IncubatorTitle",
	Position = UDim2.fromOffset(18, 50),
	Size = UDim2.fromOffset(300, 22),
	TextSize = 16,
	TextColor3 = COLORS.Muted,
	Parent = panel,
})
local incubator = Instance.new("Frame")
incubator.Name = "Incubator"
incubator.Position = UDim2.fromOffset(14, 76)
incubator.Size = UDim2.new(1, -28, 0, 92)
incubator.BackgroundTransparency = 1
incubator.Parent = panel
local incubatorLayout = Instance.new("UIListLayout")
incubatorLayout.FillDirection = Enum.FillDirection.Horizontal
incubatorLayout.Padding = UDim.new(0, 8)
incubatorLayout.SortOrder = Enum.SortOrder.LayoutOrder
incubatorLayout.Parent = incubator

type SlotView = { Frame: Frame, Name: TextLabel, Timer: TextLabel, Hatch: TextButton }
local slotViews: { SlotView } = {}

-- Egg cards.
local cards = Instance.new("Frame")
cards.Name = "Cards"
cards.Position = UDim2.fromOffset(14, 180)
cards.Size = UDim2.new(1, -28, 1, -194)
cards.BackgroundTransparency = 1
cards.Parent = panel
local cardsLayout = Instance.new("UIListLayout")
cardsLayout.FillDirection = Enum.FillDirection.Horizontal
cardsLayout.Padding = UDim.new(0, 10)
cardsLayout.SortOrder = Enum.SortOrder.LayoutOrder
cardsLayout.Parent = cards

type CardView = { Odds: Frame, Buy: TextButton }
local cardViews: { [string]: CardView } = {}

local handlers: Handlers? = nil
local state: State? = nil
local rarityLuck = 1
local hatchingSlotUid: { [number]: string } = {}

for index = 1, MAX_SLOTS_SHOWN do
	local frame = Instance.new("Frame")
	frame.Name = `Slot{index}`
	frame.LayoutOrder = index
	frame.Size = UDim2.fromOffset(95, 92)
	frame.BackgroundColor3 = COLORS.Slot
	frame.Parent = incubator
	corner(frame)
	local name = text({
		Name = "EggName",
		Position = UDim2.fromOffset(6, 6),
		Size = UDim2.new(1, -12, 0, 30),
		TextSize = 13,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = frame,
	})
	local timer = text({
		Name = "Timer",
		Position = UDim2.fromOffset(6, 40),
		Size = UDim2.new(1, -12, 0, 40),
		TextSize = 16,
		TextColor3 = COLORS.Muted,
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = frame,
	})
	local hatch = button({
		Name = "Hatch",
		Position = UDim2.new(0, 8, 1, -40),
		Size = UDim2.new(1, -16, 0, 32),
		BackgroundColor3 = COLORS.Hatch,
		TextSize = 15,
		Text = "HATCH",
		Visible = false,
		Parent = frame,
	})
	hatch.Activated:Connect(function()
		local uid = hatchingSlotUid[index]
		if handlers and uid then
			handlers.Hatch(uid)
		end
	end)
	slotViews[index] = { Frame = frame, Name = name, Timer = timer, Hatch = hatch }
end

for order, egg in Eggs.StallList do
	local card = Instance.new("Frame")
	card.Name = egg.Id
	card.LayoutOrder = order
	card.Size = UDim2.new(1 / #Eggs.StallList, -7, 1, 0)
	card.BackgroundColor3 = COLORS.Card
	card.Parent = cards
	corner(card)
	local stroke = Instance.new("UIStroke")
	stroke.Color = egg.Color
	stroke.Thickness = 2
	stroke.Parent = card
	text({
		Position = UDim2.fromOffset(12, 8),
		Size = UDim2.new(1, -24, 0, 24),
		TextSize = 18,
		TextColor3 = egg.Color,
		Text = egg.Name,
		Parent = card,
	})
	text({
		Position = UDim2.fromOffset(12, 34),
		Size = UDim2.new(1, -24, 0, 18),
		Font = Enum.Font.Gotham,
		TextSize = 14,
		TextColor3 = COLORS.Muted,
		Text = `Hatches in {Eggs.FormatDuration(egg.HatchSeconds)}`,
		Parent = card,
	})
	local odds = Instance.new("Frame")
	odds.Name = "Odds"
	odds.Position = UDim2.fromOffset(12, 58)
	odds.Size = UDim2.new(1, -24, 1, -112)
	odds.BackgroundTransparency = 1
	odds.Parent = card
	local oddsLayout = Instance.new("UIListLayout")
	oddsLayout.SortOrder = Enum.SortOrder.LayoutOrder
	oddsLayout.Parent = odds
	local buy = button({
		Name = "Buy",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -10),
		Size = UDim2.new(1, -24, 0, 40),
		BackgroundColor3 = COLORS.Buy,
		TextSize = 17,
		Text = formatCash(egg.Price),
		Parent = card,
	})
	buy.Activated:Connect(function()
		if handlers then
			handlers.Buy(egg.Id)
		end
	end)
	cardViews[egg.Id] = { Odds = odds, Buy = buy }
end

local function renderOdds()
	for _, egg in Eggs.StallList do
		local view = cardViews[egg.Id]
		for _, child in view.Odds:GetChildren() do
			if child:IsA("TextLabel") then
				child:Destroy()
			end
		end
		for order, entry in Odds.egg(egg, rarityLuck) do
			local info = Rarities.Info[entry.Id]
			local row = text({
				Name = entry.Id,
				LayoutOrder = order,
				Size = UDim2.new(1, 0, 0, 19),
				TextSize = 14,
				TextColor3 = if entry.Id == "Secret" then COLORS.Text else info.Color,
				Text = info.Name,
				Parent = view.Odds,
			})
			text({
				Size = UDim2.fromScale(1, 1),
				TextSize = 14,
				TextColor3 = COLORS.Text,
				TextXAlignment = Enum.TextXAlignment.Right,
				Text = percent(entry.Chance),
				Parent = row,
			})
		end
	end
end

local function render()
	local current = state
	if current == nil then
		return
	end
	local now = workspace:GetServerTimeNow()
	cashLabel.Text = formatCash(current.Cash)
	local full = #current.Eggs >= current.Slots
	incubatorTitle.Text = `Incubator  {#current.Eggs}/{current.Slots}`

	table.clear(hatchingSlotUid)
	for index, view in slotViews do
		view.Frame.Visible = index <= math.max(current.Slots, #current.Eggs)
		local egg = current.Eggs[index]
		local info = egg and Eggs.ById[egg.EggId]
		if egg == nil or info == nil then
			view.Name.Text = "Empty"
			view.Name.TextColor3 = COLORS.Muted
			view.Timer.Text = ""
			view.Hatch.Visible = false
			continue
		end
		view.Name.Text = info.Name
		view.Name.TextColor3 = info.Color
		local remaining = egg.HatchesAt - now
		if remaining <= 0 then
			hatchingSlotUid[index] = egg.Uid
			view.Timer.Text = ""
			view.Hatch.Visible = true
		else
			view.Timer.Text = Eggs.FormatDuration(remaining)
			view.Hatch.Visible = false
		end
	end

	for _, egg in Eggs.StallList do
		local view = cardViews[egg.Id]
		local canBuy = not full and current.Cash >= egg.Price
		view.Buy.Text = if full then "Incubator full" else formatCash(egg.Price)
		view.Buy.BackgroundColor3 = if canBuy then COLORS.Buy else COLORS.Disabled
		view.Buy.AutoButtonColor = canBuy
	end
end

close.Activated:Connect(function()
	EggUI.Close()
end)

function EggUI.Mount(newHandlers: Handlers)
	handlers = newHandlers
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	renderOdds()
	task.spawn(function()
		while true do
			if gui.Enabled then
				render()
			end
			task.wait(REFRESH_INTERVAL)
		end
	end)
end

function EggUI.SetState(newState: State)
	state = newState
	render()
end

function EggUI.SetRarityLuck(luck: number)
	if luck ~= rarityLuck then
		rarityLuck = luck
		renderOdds()
	end
end

function EggUI.Open()
	render()
	gui.Enabled = true
end

function EggUI.Close()
	gui.Enabled = false
end

Panels.Register(gui, "Enabled", EggUI.Close)

return EggUI
