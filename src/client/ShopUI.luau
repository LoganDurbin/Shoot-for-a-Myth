--!strict
-- The rotating Shop panel (Shop stall): this rotation's items with a
-- countdown to the next. Egg cards show their hatch time and % odds
-- (including Roll Luck) before purchase. Placeholder visuals; requests are
-- validated by the server.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FitPanel = require(script.Parent.FitPanel)
local Panels = require(script.Parent.Panels)
local Cosmetics = require(ReplicatedStorage.Shared.Config.Cosmetics)
local Eggs = require(ReplicatedStorage.Shared.Config.Eggs)
local Odds = require(ReplicatedStorage.Shared.Odds)
local Rarities = require(ReplicatedStorage.Shared.Config.Rarities)
local ShopRotation = require(ReplicatedStorage.Shared.ShopRotation)

export type State = {
	Rotation: number,
	EndsAt: number,
	Items: { ShopRotation.Entry },
	Bought: { [string]: number },
	Owned: { [string]: boolean },
	Stock: { [string]: number }, -- eggs left in this server
	IncubatorFull: boolean,
	Cash: number,
}

export type Handlers = {
	Buy: (id: string) -> (),
	Refresh: () -> (), -- the rotation ended; ask the server for the next
}

local COLORS = {
	Panel = Color3.fromRGB(32, 44, 92),
	Card = Color3.fromRGB(56, 78, 150),
	Text = Color3.fromRGB(240, 240, 240),
	Muted = Color3.fromRGB(200, 212, 240),
	Action = Color3.fromRGB(70, 205, 90),
	Disabled = Color3.fromRGB(110, 118, 140),
	Close = Color3.fromRGB(235, 64, 64),
	Cash = Color3.fromRGB(255, 205, 60),
}
local PANEL_SIZE = Vector2.new(580, 480)
local KIND_TEXT = { Ball = "Ball", Trail = "Shot Trail", Explosion = "Shot Explosion", Dribble = "Dribble Style" }

local ShopUI = {}

local gui = Instance.new("ScreenGui")
gui.Name = "ShopUI"
gui.ResetOnSpawn = false

local handlers: Handlers? = nil
local state: State? = nil
local rarityLuck = 1
local refreshRequestedFor = -1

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

local function rarityColor(rarity: Rarities.RarityId): Color3
	return if rarity == "Secret" then COLORS.Text else Rarities.Info[rarity].Color
end

local panel = Instance.new("Frame")
panel.Name = "Shop"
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
	Position = UDim2.fromOffset(18, 10),
	Size = UDim2.fromOffset(200, 30),
	TextSize = 22,
	Text = "Shop",
	Parent = panel,
})
local countdown = text({
	Name = "Countdown",
	Position = UDim2.fromOffset(18, 38),
	Size = UDim2.fromOffset(300, 18),
	Font = Enum.Font.Gotham,
	TextSize = 13,
	TextColor3 = COLORS.Muted,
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
local close = Instance.new("TextButton")
close.Name = "Close"
close.AnchorPoint = Vector2.new(1, 0)
close.Position = UDim2.new(1, -12, 0, 12)
close.Size = UDim2.fromOffset(34, 30)
close.BackgroundColor3 = COLORS.Close
close.Font = Enum.Font.GothamBold
close.TextColor3 = COLORS.Text
close.TextSize = 18
close.Text = "X"
close.Parent = panel
corner(close)
close.Activated:Connect(function()
	panel.Visible = false
end)

local cards = Instance.new("Frame")
cards.Name = "Cards"
cards.Position = UDim2.fromOffset(14, 64)
cards.Size = UDim2.new(1, -28, 1, -76)
cards.BackgroundTransparency = 1
cards.Parent = panel
local layout = Instance.new("UIGridLayout")
layout.CellSize = UDim2.new(0.5, -5, 0.5, -5)
layout.CellPadding = UDim2.fromOffset(10, 10)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = cards

local function swatchColors(entry: ShopRotation.Entry): ({ Color3 }, boolean)
	if entry.Kind == "Egg" then
		return { Eggs.ById[entry.Id].Color }, true
	end
	local item = Cosmetics.ById[entry.Id]
	if item.Ball then
		return { item.Ball.Color }, true
	elseif item.Trail then
		return item.Trail.Colors, false
	elseif item.Explosion then
		return item.Explosion.Colors, false
	elseif item.Dribble then
		return { item.Dribble.Color }, false
	end
	return { COLORS.Muted }, false
end

local function swatch(entry: ShopRotation.Entry, parent: Instance)
	local colors, round = swatchColors(entry)
	local frame = Instance.new("Frame")
	frame.Name = "Swatch"
	frame.Position = UDim2.fromOffset(12, 12)
	frame.Size = UDim2.fromOffset(44, if entry.Kind == "Egg" then 54 else 44)
	frame.BackgroundColor3 = Color3.new(1, 1, 1)
	frame.Parent = parent
	local shape = Instance.new("UICorner")
	shape.CornerRadius = if round then UDim.new(0.5, 0) else UDim.new(0, 8)
	shape.Parent = frame
	local points = {}
	for index, color in colors do
		table.insert(points, ColorSequenceKeypoint.new(if #colors == 1 then 0 else (index - 1) / (#colors - 1), color))
	end
	if #points == 1 then
		table.insert(points, ColorSequenceKeypoint.new(1, colors[1]))
	end
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new(points)
	gradient.Parent = frame
end

local function render()
	local current = state
	if current == nil then
		return
	end
	cashLabel.Text = formatCash(current.Cash)
	for _, child in cards:GetChildren() do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end

	for order, entry in current.Items do
		local card = Instance.new("Frame")
		card.Name = entry.Id
		card.LayoutOrder = order
		card.BackgroundColor3 = COLORS.Card
		card.Parent = cards
		corner(card)
		local stroke = Instance.new("UIStroke")
		stroke.Color = rarityColor(entry.Rarity)
		stroke.Thickness = 2
		stroke.Parent = card
		swatch(entry, card)

		local name, kind
		if entry.Kind == "Egg" then
			local egg = Eggs.ById[entry.Id]
			name = egg.Name
			kind = `Egg · hatches in {Eggs.FormatDuration(egg.HatchSeconds)}`
		else
			local item = Cosmetics.ById[entry.Id]
			name = item.Name
			kind = KIND_TEXT[item.Category]
		end
		text({
			Position = UDim2.fromOffset(66, 10),
			Size = UDim2.new(1, -76, 0, 22),
			TextSize = 17,
			TextColor3 = rarityColor(entry.Rarity),
			TextTruncate = Enum.TextTruncate.AtEnd,
			Text = name,
			Parent = card,
		})
		text({
			Position = UDim2.fromOffset(66, 32),
			Size = UDim2.new(1, -76, 0, 18),
			Font = Enum.Font.Gotham,
			TextSize = 13,
			TextColor3 = COLORS.Muted,
			Text = `{Rarities.Info[entry.Rarity].Name} {kind}`,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Parent = card,
		})

		if entry.Kind == "Egg" then
			-- % odds before purchase, including the player's Roll Luck.
			local parts = {}
			for _, odd in Odds.egg(Eggs.ById[entry.Id], rarityLuck) do
				table.insert(parts, `{Rarities.Info[odd.Id].Name} {percent(odd.Chance)}`)
			end
			text({
				Name = "Odds",
				Position = UDim2.fromOffset(12, 72),
				Size = UDim2.new(1, -24, 0, 54),
				Font = Enum.Font.Gotham,
				TextSize = 13,
				TextWrapped = true,
				TextYAlignment = Enum.TextYAlignment.Top,
				Text = table.concat(parts, "  ·  "),
				Parent = card,
			})
		end

		local action = Instance.new("TextButton")
		action.Name = "Buy"
		action.AnchorPoint = Vector2.new(0.5, 1)
		action.Position = UDim2.new(0.5, 0, 1, -10)
		action.Size = UDim2.new(1, -24, 0, 38)
		action.Font = Enum.Font.GothamBold
		action.TextColor3 = COLORS.Text
		action.TextSize = 16
		action.Parent = card
		corner(action)

		local blocked: string? = nil
		if entry.Kind == "Cosmetic" and current.Owned[entry.Id] then
			blocked = "Owned"
		elseif entry.Kind == "Egg" then
			local bought = current.Bought[entry.Id] or 0
			if (current.Stock[entry.Id] or 0) <= 0 then
				blocked = "Sold out"
			elseif bought >= ShopRotation.PLAYER_LIMIT then
				blocked = "Limit reached"
			elseif current.IncubatorFull then
				blocked = "Incubator full"
			end
		end
		if entry.Kind == "Egg" then
			local stock = math.max(current.Stock[entry.Id] or 0, 0)
			local mine = ShopRotation.PLAYER_LIMIT - (current.Bought[entry.Id] or 0)
			text({
				Name = "Stock",
				Position = UDim2.new(0, 12, 1, -70),
				Size = UDim2.new(1, -24, 0, 18),
				TextSize = 13,
				TextColor3 = if stock <= 2 then Color3.fromRGB(255, 150, 90) else COLORS.Muted,
				Text = `{stock}/{ShopRotation.SERVER_STOCK} left in server · {math.max(mine, 0)} for you`,
				TextTruncate = Enum.TextTruncate.AtEnd,
				Parent = card,
			})
		end
		local affordable = blocked == nil and current.Cash >= entry.Price
		if blocked then
			action.Text = blocked
		else
			action.Text = formatCash(entry.Price)
		end
		action.BackgroundColor3 = if affordable then COLORS.Action else COLORS.Disabled
		action.AutoButtonColor = affordable
		if blocked == nil then
			action.Activated:Connect(function()
				if handlers then
					handlers.Buy(entry.Id)
				end
			end)
		end
	end
end

local function tick()
	local current = state
	if current == nil then
		return
	end
	local remaining = current.EndsAt - workspace:GetServerTimeNow()
	if remaining <= 0 then
		countdown.Text = "New items arriving..."
		if handlers and refreshRequestedFor ~= current.Rotation then
			refreshRequestedFor = current.Rotation
			handlers.Refresh()
		end
		return
	end
	local seconds = math.ceil(remaining)
	countdown.Text = string.format("New items in %d:%02d", seconds // 60, seconds % 60)
end

function ShopUI.Mount(newHandlers: Handlers)
	handlers = newHandlers
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	task.spawn(function()
		while true do
			if panel.Visible then
				tick()
			end
			task.wait(0.5)
		end
	end)
end

function ShopUI.SetState(newState: State)
	state = newState
	if panel.Visible then
		render()
		tick()
	end
end

function ShopUI.SetRarityLuck(luck: number)
	if luck ~= rarityLuck then
		rarityLuck = luck
		if panel.Visible then
			render()
		end
	end
end

function ShopUI.Open()
	panel.Visible = true
	render()
	tick()
end

function ShopUI.IsStale(): boolean
	return state == nil or workspace:GetServerTimeNow() >= state.EndsAt
end

Panels.Register(panel, "Visible")

return ShopUI
