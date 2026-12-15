--!strict
-- Cosmetic panels: the Loadout (HUD button; equip owned balls, trails and
-- explosions), the Shop (Shop stall; buy with cash) and the Ball Wheel
-- (BallWheel stall; % odds shown before spinning). Placeholder visuals;
-- every button sends a request the server validates.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FitPanel = require(script.Parent.FitPanel)
local BallWheel = require(ReplicatedStorage.Shared.Config.BallWheel)
local Cosmetics = require(ReplicatedStorage.Shared.Config.Cosmetics)
local Rarities = require(ReplicatedStorage.Shared.Config.Rarities)

export type State = {
	Owned: { [string]: boolean },
	Equipped: { [string]: string },
	Cash: number,
}

export type Handlers = {
	Equip: (id: string) -> (),
	Buy: (id: string) -> (),
	Spin: () -> (),
}

local COLORS = {
	Panel = Color3.fromRGB(20, 22, 30),
	Card = Color3.fromRGB(38, 42, 56),
	Text = Color3.fromRGB(240, 240, 240),
	Muted = Color3.fromRGB(160, 165, 180),
	Action = Color3.fromRGB(50, 150, 75),
	Equipped = Color3.fromRGB(60, 110, 200),
	Disabled = Color3.fromRGB(70, 74, 86),
	Tab = Color3.fromRGB(45, 50, 66),
	Close = Color3.fromRGB(120, 45, 45),
	Cash = Color3.fromRGB(255, 205, 60),
	Hud = Color3.fromRGB(30, 34, 46),
	Highlight = Color3.fromRGB(255, 230, 120),
}
local PANEL_SIZE = Vector2.new(560, 440)
local SOURCE_TEXT = { Shop = "Shop", Wheel = "Ball Wheel", Default = "" }
local CATEGORY_SINGULAR = { Ball = "Ball", Trail = "Trail", Explosion = "Explosion" }

local CosmeticUI = {}

local gui = Instance.new("ScreenGui")
gui.Name = "CosmeticUI"
gui.ResetOnSpawn = false

local handlers: Handlers? = nil
local state: State? = nil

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

local function rarityColor(item: Cosmetics.Item): Color3
	return if item.Rarity == "Secret" then COLORS.Text else Rarities.Info[item.Rarity].Color
end

local function owns(item: Cosmetics.Item): boolean
	return item.Source == "Default" or (state ~= nil and state.Owned[item.Id] == true)
end

-- A small swatch showing the item: ball colour, trail colours or burst colours.
local function swatch(item: Cosmetics.Item, parent: Instance)
	local frame = Instance.new("Frame")
	frame.Name = "Swatch"
	frame.Position = UDim2.fromOffset(10, 10)
	frame.Size = UDim2.fromOffset(40, 40)
	frame.BackgroundColor3 = Color3.fromRGB(25, 27, 36)
	frame.Parent = parent
	corner(frame)
	local colors: { Color3 } = {}
	if item.Ball then
		colors = { item.Ball.Color }
	elseif item.Trail then
		colors = item.Trail.Colors
	elseif item.Explosion then
		colors = item.Explosion.Colors
	end
	if #colors == 0 then
		text({ Size = UDim2.fromScale(1, 1), Text = "-", TextXAlignment = Enum.TextXAlignment.Center, Parent = frame })
		return
	end
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Color3.new(1, 1, 1)
	fill.Parent = frame
	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(if item.Ball then 1 else 0, if item.Ball then 0 else 8)
	fillCorner.Parent = fill
	local points = {}
	for index, color in colors do
		local t = if #colors == 1 then 0 else (index - 1) / (#colors - 1)
		table.insert(points, ColorSequenceKeypoint.new(t, color))
	end
	if #points == 1 then
		table.insert(points, ColorSequenceKeypoint.new(1, colors[1]))
	end
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new(points)
	gradient.Parent = fill
end

type Panel = { Frame: Frame, Body: Frame, Cash: TextLabel }

local function makePanel(name: string, titleText: string): Panel
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Size = UDim2.fromOffset(PANEL_SIZE.X, PANEL_SIZE.Y)
	frame.BackgroundColor3 = COLORS.Panel
	frame.BackgroundTransparency = 0.05
	frame.Visible = false
	frame.Parent = gui
	corner(frame)
	FitPanel.Attach(frame, PANEL_SIZE)
	text({
		Position = UDim2.fromOffset(18, 12),
		Size = UDim2.fromOffset(240, 30),
		TextSize = 22,
		Text = titleText,
		Parent = frame,
	})
	local cash = text({
		Name = "Cash",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -60, 0, 12),
		Size = UDim2.fromOffset(200, 30),
		TextSize = 20,
		TextColor3 = COLORS.Cash,
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = frame,
	})
	local close = button({
		Name = "Close",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 12),
		Size = UDim2.fromOffset(34, 30),
		BackgroundColor3 = COLORS.Close,
		TextSize = 18,
		Text = "X",
		Parent = frame,
	})
	close.Activated:Connect(function()
		frame.Visible = false
	end)
	local body = Instance.new("Frame")
	body.Name = "Body"
	body.Position = UDim2.fromOffset(14, 52)
	body.Size = UDim2.new(1, -28, 1, -64)
	body.BackgroundTransparency = 1
	body.Parent = frame
	return { Frame = frame, Body = body, Cash = cash }
end

local function grid(parent: Instance, top: number): ScrollingFrame
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Grid"
	scroll.Position = UDim2.fromOffset(0, top)
	scroll.Size = UDim2.new(1, 0, 1, -top)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 6
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new()
	scroll.Parent = parent
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.fromOffset(255, 60)
	layout.CellPadding = UDim2.fromOffset(8, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = scroll
	return scroll
end

local function clear(container: Instance)
	for _, child in container:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

-- A card: swatch, name in rarity colour, a status line and an action button.
local function card(item: Cosmetics.Item, order: number, parent: Instance): (Frame, TextLabel, TextButton)
	local frame = Instance.new("Frame")
	frame.Name = item.Id
	frame.LayoutOrder = order
	frame.BackgroundColor3 = COLORS.Card
	frame.Parent = parent
	corner(frame)
	swatch(item, frame)
	text({
		Position = UDim2.fromOffset(58, 8),
		Size = UDim2.new(1, -170, 0, 22),
		TextSize = 16,
		TextColor3 = rarityColor(item),
		TextTruncate = Enum.TextTruncate.AtEnd,
		Text = item.Name,
		Parent = frame,
	})
	local status = text({
		Name = "Status",
		Position = UDim2.fromOffset(58, 32),
		Size = UDim2.new(1, -170, 0, 18),
		Font = Enum.Font.Gotham,
		TextSize = 13,
		TextColor3 = COLORS.Muted,
		Parent = frame,
	})
	local action = button({
		Name = "Action",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -8, 0.5, 0),
		Size = UDim2.fromOffset(100, 36),
		TextSize = 14,
		Parent = frame,
	})
	return frame, status, action
end

--------------------------------------------------------------------------
-- Loadout

local loadout = makePanel("Loadout", "Loadout")
local currentTab: Cosmetics.Category = "Ball"
local tabButtons: { [string]: TextButton } = {}
local loadoutGrid = grid(loadout.Body, 44)

local function renderLoadout()
	if state == nil then
		return
	end
	loadout.Cash.Text = formatCash(state.Cash)
	for category, tab in tabButtons do
		tab.BackgroundColor3 = if category == currentTab then COLORS.Equipped else COLORS.Tab
	end
	clear(loadoutGrid)
	local order = 0
	for _, item in Cosmetics.List do
		if item.Category ~= currentTab then
			continue
		end
		order += 1
		local owned = owns(item)
		local _, status, action = card(item, if owned then order else order + 1000, loadoutGrid)
		local equipped = state.Equipped[item.Category] == item.Id
		if equipped then
			status.Text = "Equipped"
			action.Text = "Equipped"
			action.BackgroundColor3 = COLORS.Equipped
			action.AutoButtonColor = false
		elseif owned then
			status.Text = Rarities.Info[item.Rarity].Name
			action.Text = "Equip"
			action.BackgroundColor3 = COLORS.Action
			action.Activated:Connect(function()
				if handlers then
					handlers.Equip(item.Id)
				end
			end)
		else
			status.Text = `Get it at the {SOURCE_TEXT[item.Source]}`
			action.Text = "Locked"
			action.BackgroundColor3 = COLORS.Disabled
			action.AutoButtonColor = false
		end
	end
end

for index, category in Cosmetics.Categories do
	local tab = button({
		Name = `Tab{category}`,
		Position = UDim2.fromOffset((index - 1) * 128, 0),
		Size = UDim2.fromOffset(120, 34),
		BackgroundColor3 = COLORS.Tab,
		TextSize = 15,
		Text = Cosmetics.CategoryNames[category],
		Parent = loadout.Body,
	})
	tab.Activated:Connect(function()
		currentTab = category
		renderLoadout()
	end)
	tabButtons[category] = tab
end

local loadoutButton = button({
	Name = "OpenLoadout",
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 12, 0.5, 48),
	Size = UDim2.fromOffset(96, 40),
	BackgroundColor3 = COLORS.Hud,
	BackgroundTransparency = 0.1,
	TextSize = 16,
	Text = "Loadout",
	Parent = gui,
})
loadoutButton.Activated:Connect(function()
	loadout.Frame.Visible = not loadout.Frame.Visible
	renderLoadout()
end)

--------------------------------------------------------------------------
-- Shop

local shop = makePanel("Shop", "Shop")
local shopGrid = grid(shop.Body, 0)

local function renderShop()
	if state == nil then
		return
	end
	shop.Cash.Text = formatCash(state.Cash)
	clear(shopGrid)
	local order = 0
	for _, item in Cosmetics.List do
		if item.Source ~= "Shop" then
			continue
		end
		order += 1
		local _, status, action = card(item, order, shopGrid)
		local price = item.Price :: number
		status.Text = CATEGORY_SINGULAR[item.Category] -- the name's colour shows the rarity
		if owns(item) then
			action.Text = "Owned"
			action.BackgroundColor3 = COLORS.Disabled
			action.AutoButtonColor = false
		else
			local affordable = state.Cash >= price
			action.Text = formatCash(price)
			action.BackgroundColor3 = if affordable then COLORS.Action else COLORS.Disabled
			action.AutoButtonColor = affordable
			action.Activated:Connect(function()
				if handlers then
					handlers.Buy(item.Id)
				end
			end)
		end
	end
end

--------------------------------------------------------------------------
-- Ball wheel

local wheel = makePanel("BallWheel", "Ball Wheel")
text({
	Position = UDim2.fromOffset(0, 0),
	Size = UDim2.new(1, 0, 0, 18),
	Font = Enum.Font.Gotham,
	TextSize = 13,
	TextColor3 = COLORS.Muted,
	Text = `Each spin lands on one ball. Already own it? You get {math.floor(BallWheel.DUPLICATE_REFUND * 100)}% of the spin back.`,
	Parent = wheel.Body,
})
local wheelList = Instance.new("Frame")
wheelList.Name = "Entries"
wheelList.Position = UDim2.fromOffset(0, 26)
wheelList.Size = UDim2.new(1, 0, 1, -86)
wheelList.BackgroundTransparency = 1
wheelList.Parent = wheel.Body
local wheelLayout = Instance.new("UIListLayout")
wheelLayout.Padding = UDim.new(0, 5)
wheelLayout.SortOrder = Enum.SortOrder.LayoutOrder
wheelLayout.Parent = wheelList
local spinButton = button({
	Name = "Spin",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.fromScale(0.5, 1),
	Size = UDim2.fromOffset(240, 48),
	BackgroundColor3 = COLORS.Action,
	TextSize = 18,
	Parent = wheel.Body,
})
local wheelRows: { [string]: Frame } = {}
local spinning = false

for order, entry in BallWheel.Odds() do
	local item = Cosmetics.ById[entry.Id]
	local row = Instance.new("Frame")
	row.Name = entry.Id
	row.LayoutOrder = order
	row.Size = UDim2.new(1, 0, 0, 46)
	row.BackgroundColor3 = COLORS.Card
	row.Parent = wheelList
	corner(row)
	local stroke = Instance.new("UIStroke")
	stroke.Name = "Highlight"
	stroke.Color = COLORS.Highlight
	stroke.Thickness = 3
	stroke.Enabled = false
	stroke.Parent = row
	local ball = Instance.new("Frame")
	ball.Position = UDim2.fromOffset(10, 8)
	ball.Size = UDim2.fromOffset(30, 30)
	ball.BackgroundColor3 = (item.Ball :: Cosmetics.BallLook).Color
	ball.Parent = row
	local ballCorner = Instance.new("UICorner")
	ballCorner.CornerRadius = UDim.new(1, 0)
	ballCorner.Parent = ball
	text({
		Position = UDim2.fromOffset(52, 0),
		Size = UDim2.fromScale(0.5, 1),
		TextSize = 16,
		TextColor3 = rarityColor(item),
		Text = `{item.Name} Ball`,
		Parent = row,
	})
	text({
		Name = "Owned",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -100, 0, 0),
		Size = UDim2.fromOffset(100, 46),
		Font = Enum.Font.Gotham,
		TextSize = 13,
		TextColor3 = COLORS.Muted,
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = row,
	})
	text({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 0),
		Size = UDim2.fromOffset(80, 46),
		TextSize = 16,
		TextXAlignment = Enum.TextXAlignment.Right,
		Text = string.format(if entry.Chance >= 0.1 then "%.0f%%" else "%.1f%%", entry.Chance * 100),
		Parent = row,
	})
	wheelRows[entry.Id] = row
end

local function renderWheel()
	if state == nil then
		return
	end
	wheel.Cash.Text = formatCash(state.Cash)
	-- While spinning, keep the old labels so the result isn't given away.
	for id, row in if spinning then {} else wheelRows do
		(row:FindFirstChild("Owned") :: TextLabel).Text = if state.Owned[id] then "Owned" else ""
	end
	local affordable = state.Cash >= BallWheel.SPIN_PRICE and not spinning
	spinButton.Text = if spinning then "Spinning..." else `Spin  {formatCash(BallWheel.SPIN_PRICE)}`
	spinButton.BackgroundColor3 = if affordable then COLORS.Action else COLORS.Disabled
	spinButton.AutoButtonColor = affordable
end

local function highlight(id: string?)
	for rowId, row in wheelRows do
		(row:FindFirstChild("Highlight") :: UIStroke).Enabled = rowId == id
	end
end

spinButton.Activated:Connect(function()
	if handlers and not spinning then
		handlers.Spin()
	end
end)

-- Cycles the highlight down the list, slowing, and stops on the result.
function CosmeticUI.PlaySpin(resultId: string, onDone: () -> ())
	spinning = true
	renderWheel()
	local order: { string } = {}
	for _, entry in BallWheel.Entries do
		table.insert(order, entry.Id)
	end
	local target = table.find(order, resultId) or 1
	local steps = #order * 3 + target
	task.spawn(function()
		for step = 1, steps do
			highlight(order[(step - 1) % #order + 1])
			task.wait(0.04 + 0.22 * (step / steps) ^ 3)
		end
		spinning = false
		renderWheel()
		onDone()
		task.delay(2, function()
			if not spinning then
				highlight(nil)
			end
		end)
	end)
end

--------------------------------------------------------------------------

local function render()
	if loadout.Frame.Visible then
		renderLoadout()
	end
	if shop.Frame.Visible then
		renderShop()
	end
	if wheel.Frame.Visible then
		renderWheel()
	end
end

function CosmeticUI.Mount(newHandlers: Handlers)
	handlers = newHandlers
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

function CosmeticUI.SetState(newState: State)
	state = newState
	render()
end

function CosmeticUI.OpenShop()
	shop.Frame.Visible = true
	renderShop()
end

function CosmeticUI.OpenWheel()
	wheel.Frame.Visible = true
	renderWheel()
end

return CosmeticUI
