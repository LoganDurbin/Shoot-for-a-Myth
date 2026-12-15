--!strict
-- The Robux Store (HUD button): gamepasses, 15-minute boosts and cash packs.
-- Items that are paid random items are not shown to players whose policy
-- restricts them (the server refuses them too). Prices show Roblox's real
-- price once read, the draft price until then. Placeholder visuals.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FitPanel = require(script.Parent.FitPanel)
local Panels = require(script.Parent.Panels)
local Monetization = require(ReplicatedStorage.Shared.Config.Monetization)
local Perks = require(ReplicatedStorage.Shared.Perks)

export type State = {
	Restricted: boolean,
	Passes: { [string]: boolean },
	Boosts: { [string]: Perks.BoostWindow },
}

export type Handlers = {
	Buy: (key: string) -> (),
}

local COLORS = {
	Panel = Color3.fromRGB(20, 22, 30),
	Card = Color3.fromRGB(38, 42, 56),
	Text = Color3.fromRGB(240, 240, 240),
	Muted = Color3.fromRGB(160, 165, 180),
	Robux = Color3.fromRGB(50, 150, 75),
	Disabled = Color3.fromRGB(70, 74, 86),
	Close = Color3.fromRGB(120, 45, 45),
	Hud = Color3.fromRGB(30, 33, 44),
	Gold = Color3.fromRGB(255, 205, 60),
	Active = Color3.fromRGB(110, 235, 130),
}
local PANEL_SIZE = Vector2.new(660, 500)
local CARD_HEIGHT = 118

local StoreUI = {}

local gui = Instance.new("ScreenGui")
gui.Name = "StoreUI"
gui.ResetOnSpawn = false

local handlers: Handlers? = nil
local state: State? = nil
local realPrices: { [string]: number } = {}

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

local panel = Instance.new("Frame")
panel.Name = "Store"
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
	Size = UDim2.fromOffset(300, 30),
	TextSize = 22,
	Text = "Store",
	Parent = panel,
})
button({
	Name = "Close",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -12, 0, 12),
	Size = UDim2.fromOffset(34, 30),
	BackgroundColor3 = COLORS.Close,
	TextSize = 18,
	Text = "X",
	Parent = panel,
}).Activated:Connect(function()
	panel.Visible = false
end)

local body = Instance.new("Frame")
body.Name = "Body"
body.Position = UDim2.fromOffset(14, 48)
body.Size = UDim2.new(1, -28, 1, -60)
body.BackgroundTransparency = 1
body.Parent = panel
local list = Instance.new("UIListLayout")
list.Padding = UDim.new(0, 6)
list.SortOrder = Enum.SortOrder.LayoutOrder
list.Parent = body

local function formatTime(seconds: number): string
	seconds = math.max(math.ceil(seconds), 0)
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

local function priceText(key: string, draft: number): string
	return `R$ {realPrices[key] or draft}`
end

local function section(order: number, title: string): Frame
	text({
		LayoutOrder = order,
		Size = UDim2.new(1, 0, 0, 20),
		TextSize = 15,
		TextColor3 = COLORS.Muted,
		Text = title,
		Parent = body,
	})
	local row = Instance.new("Frame")
	row.Name = title
	row.LayoutOrder = order + 1
	row.Size = UDim2.new(1, 0, 0, CARD_HEIGHT)
	row.BackgroundTransparency = 1
	row.Parent = body
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.Padding = UDim.new(0, 10)
	layout.Parent = row
	return row
end

local function card(row: Frame, name: string, description: string): (Frame, TextButton)
	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(1 / 3, -7, 1, 0)
	frame.BackgroundColor3 = COLORS.Card
	frame.Parent = row
	corner(frame)
	text({
		Position = UDim2.fromOffset(10, 8),
		Size = UDim2.new(1, -20, 0, 20),
		TextSize = 16,
		Text = name,
		Parent = frame,
	})
	text({
		Name = "Description",
		Position = UDim2.fromOffset(10, 30),
		Size = UDim2.new(1, -20, 0, 36),
		Font = Enum.Font.Gotham,
		TextSize = 12,
		TextColor3 = COLORS.Muted,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		Text = description,
		Parent = frame,
	})
	local action = button({
		Name = "Buy",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -8),
		Size = UDim2.new(1, -20, 0, 34),
		BackgroundColor3 = COLORS.Robux,
		TextSize = 15,
		Parent = frame,
	})
	return frame, action
end

local function wireBuy(action: TextButton, key: string)
	action.Activated:Connect(function()
		if handlers then
			handlers.Buy(key)
		end
	end)
end

local boostLabels: { [string]: TextLabel } = {}

local function render()
	local current = state
	if current == nil then
		return
	end
	for _, child in body:GetChildren() do
		if not child:IsA("UIListLayout") then
			child:Destroy()
		end
	end
	table.clear(boostLabels)
	local perks: Perks.State = { Robux = { Passes = current.Passes, Boosts = current.Boosts } }

	local passes = section(1, "Gamepasses")
	for _, pass in Monetization.Passes do
		local _, action = card(passes, pass.Name, pass.Description)
		if Perks.HasPass(perks, pass.Key) then
			action.Text = "Owned"
			action.BackgroundColor3 = COLORS.Disabled
			action.AutoButtonColor = false
		else
			action.Text = priceText(pass.Key, pass.Price)
			wireBuy(action, pass.Key)
		end
	end

	local boosts = section(3, "15-minute boosts")
	local cash = section(5, "Cash")
	for _, product in Monetization.Products do
		if product.PaidRandom and current.Restricted then
			continue
		end
		local row = if product.Kind == "Boost" then boosts else cash
		local frame, action = card(row, product.Name, product.Description)
		action.Text = priceText(product.Key, product.Price)
		wireBuy(action, product.Key)
		if product.Kind == "Boost" then
			boostLabels[product.Boost :: string] = text({
				Name = "Timer",
				Position = UDim2.new(0, 10, 1, -62),
				Size = UDim2.new(1, -20, 0, 16),
				TextSize = 13,
				TextColor3 = COLORS.Active,
				Text = "",
				Parent = frame,
			})
		end
	end
	if current.Restricted then
		text({
			LayoutOrder = 7,
			Size = UDim2.new(1, 0, 0, 36),
			Font = Enum.Font.Gotham,
			TextSize = 12,
			TextColor3 = COLORS.Muted,
			TextWrapped = true,
			Text = "Some items aren't available in your region.",
			Parent = body,
		})
	end
end

local function tick()
	local current = state
	if current == nil then
		return
	end
	local now = workspace:GetServerTimeNow()
	for key, label in boostLabels do
		local window = current.Boosts[key]
		if window and now >= window.Start and now < window.End then
			label.Text = `Active: {formatTime(window.End - now)} left`
		else
			label.Text = ""
		end
	end
end

-- Reads the real Robux prices for created items (draft prices until then).
local function loadPrices()
	for _, pass in Monetization.Passes do
		if pass.PassId ~= 0 then
			local ok, info =
				pcall(MarketplaceService.GetProductInfo, MarketplaceService, pass.PassId, Enum.InfoType.GamePass)
			if ok and type(info) == "table" and type(info.PriceInRobux) == "number" then
				realPrices[pass.Key] = info.PriceInRobux
			end
		end
	end
	for _, product in Monetization.Products do
		if product.ProductId ~= 0 then
			local ok, info =
				pcall(MarketplaceService.GetProductInfo, MarketplaceService, product.ProductId, Enum.InfoType.Product)
			if ok and type(info) == "table" and type(info.PriceInRobux) == "number" then
				realPrices[product.Key] = info.PriceInRobux
			end
		end
	end
	if panel.Visible then
		render()
	end
end

function StoreUI.Mount(newHandlers: Handlers)
	handlers = newHandlers
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	button({
		Name = "OpenStore",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 12, 0.5, 96),
		Size = UDim2.fromOffset(96, 40),
		BackgroundColor3 = COLORS.Gold,
		TextColor3 = COLORS.Panel,
		TextSize = 16,
		Text = "Store",
		Parent = gui,
	}).Activated:Connect(function()
		panel.Visible = not panel.Visible
		render()
		tick()
	end)
	task.spawn(loadPrices)
	task.spawn(function()
		while true do
			if panel.Visible then
				tick()
			end
			task.wait(0.5)
		end
	end)
end

function StoreUI.SetState(newState: State)
	state = newState
	if panel.Visible then
		render()
		tick()
	end
end

Panels.Register(panel, "Visible")

return StoreUI
