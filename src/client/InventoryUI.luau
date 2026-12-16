--!strict
-- The Beasts panel: every unit the player owns, highest income first, with
-- a Sell button on each unit not placed on the plot. Selling an Epic or
-- rarer unit asks for a second click. Placeholder visuals; requests are
-- validated by the server.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FitPanel = require(script.Parent.FitPanel)
local Panels = require(script.Parent.Panels)
local Income = require(ReplicatedStorage.Shared.Income)
local Mutations = require(ReplicatedStorage.Shared.Config.Mutations)
local Rarities = require(ReplicatedStorage.Shared.Config.Rarities)
local Units = require(ReplicatedStorage.Shared.Config.Units)
local HudButtons = require(script.Parent.HudButtons)

export type Inventory = {
	Units: { [string]: { Id: string, Mutation: string } },
	Placed: { [string]: string },
}

export type Handlers = {
	Sell: (uids: { string }) -> (),
}

local COLORS = {
	Panel = Color3.fromRGB(32, 44, 92),
	Row = Color3.fromRGB(56, 78, 150),
	Text = Color3.fromRGB(240, 240, 240),
	Muted = Color3.fromRGB(200, 212, 240),
	Sell = Color3.fromRGB(245, 150, 40),
	Confirm = Color3.fromRGB(235, 64, 64),
	Placed = Color3.fromRGB(110, 118, 140),
	Close = Color3.fromRGB(235, 64, 64),
	Hud = Color3.fromRGB(46, 62, 122),
}
local CONFIRM_FROM_RARITY = 4 -- index in Rarities.Order: Epic and above ask twice
local CONFIRM_SECONDS = 3
local PANEL_SIZE = Vector2.new(520, 480)

local InventoryUI = {}

local gui = Instance.new("ScreenGui")
gui.Name = "InventoryUI"
gui.ResetOnSpawn = false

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

local rarityRank: { [string]: number } = {}
for index, id in Rarities.Order do
	rarityRank[id] = index
end

-- HUD button.
local openButton = button({
	Name = "OpenBeasts",
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 12, 0.5, 0),
	Size = UDim2.fromOffset(96, 40),
	BackgroundColor3 = COLORS.Hud,
	BackgroundTransparency = 0.1,
	TextSize = 16,
	Text = "Beasts",
	Parent = gui,
})
HudButtons.Add(openButton, 1, "🐾", Color3.fromRGB(70, 200, 90))

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.fromOffset(PANEL_SIZE.X, PANEL_SIZE.Y)
panel.BackgroundColor3 = COLORS.Panel
panel.BackgroundTransparency = 0.05
panel.Visible = false
panel.Parent = gui
corner(panel)
FitPanel.Attach(panel, PANEL_SIZE)

local title =
	text({ Position = UDim2.fromOffset(18, 12), Size = UDim2.fromOffset(240, 30), TextSize = 22, Parent = panel })
local sellPlain = button({
	Name = "SellPlainCommons",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -56, 0, 12),
	Size = UDim2.fromOffset(190, 30),
	BackgroundColor3 = COLORS.Sell,
	TextSize = 14,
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
text({
	Position = UDim2.fromOffset(18, 44),
	Size = UDim2.new(1, -36, 0, 18),
	Font = Enum.Font.Gotham,
	TextSize = 13,
	TextColor3 = COLORS.Muted,
	Text = "Pick a beast up from your plot to sell it.",
	Parent = panel,
})

local list = Instance.new("ScrollingFrame")
list.Name = "List"
list.Position = UDim2.fromOffset(14, 68)
list.Size = UDim2.new(1, -28, 1, -80)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.ScrollBarThickness = 6
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new()
list.Parent = panel
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 5)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = list

local handlers: Handlers? = nil
local inventory: Inventory? = nil
local plainCommons: { string } = {}

local function render()
	local current = inventory
	if current == nil then
		return
	end
	for _, child in list:GetChildren() do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end

	local placed: { [string]: boolean } = {}
	for _, uid in current.Placed do
		placed[uid] = true
	end

	type Entry = { Uid: string, Id: string, Mutation: string, Rate: number }
	local entries: { Entry } = {}
	table.clear(plainCommons)
	for uid, unit in current.Units do
		local info = Units.ById[unit.Id]
		if info then
			table.insert(entries, { Uid = uid, Id = unit.Id, Mutation = unit.Mutation, Rate = Income.UnitRate(unit) })
			if info.Rarity == "Common" and unit.Mutation == "None" and not placed[uid] then
				table.insert(plainCommons, uid)
			end
		end
	end
	table.sort(entries, function(a, b)
		if a.Rate ~= b.Rate then
			return a.Rate > b.Rate
		end
		return (tonumber(a.Uid) or 0) < (tonumber(b.Uid) or 0)
	end)

	title.Text = `Beasts  ({#entries})`
	sellPlain.Visible = #plainCommons > 0
	sellPlain.Text = `Sell {#plainCommons} plain Commons`

	for order, entry in entries do
		local info = Units.ById[entry.Id]
		local rarity = Rarities.Info[info.Rarity]
		local mutation = (Mutations.Info :: any)[entry.Mutation]
		local row = Instance.new("Frame")
		row.Name = `Unit{entry.Uid}`
		row.LayoutOrder = order
		row.Size = UDim2.new(1, -8, 0, 48)
		row.BackgroundColor3 = COLORS.Row
		row.Parent = list
		corner(row)
		local strip = Instance.new("Frame")
		strip.Size = UDim2.new(0, 6, 1, -12)
		strip.Position = UDim2.fromOffset(6, 6)
		strip.BackgroundColor3 = if info.Rarity == "Secret" then COLORS.Text else rarity.Color
		strip.BorderSizePixel = 0
		strip.Parent = row
		text({
			Position = UDim2.fromOffset(20, 4),
			Size = UDim2.new(1, -170, 0, 22),
			TextSize = 16,
			Text = info.Name,
			Parent = row,
		})
		local prefix = if mutation and entry.Mutation ~= "None" then `{mutation.Name} ` else ""
		text({
			Position = UDim2.fromOffset(20, 25),
			Size = UDim2.new(1, -170, 0, 18),
			Font = Enum.Font.Gotham,
			TextSize = 13,
			TextColor3 = if mutation and entry.Mutation ~= "None" then mutation.Color else COLORS.Muted,
			Text = `{prefix}{rarity.Name} · {formatCash(entry.Rate)}/s`,
			Parent = row,
		})

		local value = Income.SellValue(current.Units[entry.Uid])
		if placed[entry.Uid] then
			text({
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -12, 0.5, 0),
				Size = UDim2.fromOffset(130, 34),
				TextSize = 14,
				TextColor3 = COLORS.Muted,
				TextXAlignment = Enum.TextXAlignment.Center,
				Text = "On plot",
				Parent = row,
			})
			continue
		end
		local sellButton = button({
			Name = "Sell",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -8, 0.5, 0),
			Size = UDim2.fromOffset(130, 34),
			BackgroundColor3 = COLORS.Sell,
			TextSize = 14,
			Text = `Sell {formatCash(value)}`,
			Parent = row,
		})
		local needsConfirm = (rarityRank[info.Rarity] or 1) >= CONFIRM_FROM_RARITY or entry.Mutation ~= "None"
		local armedUntil = 0
		sellButton.Activated:Connect(function()
			if needsConfirm and os.clock() > armedUntil then
				armedUntil = os.clock() + CONFIRM_SECONDS
				sellButton.Text = "Confirm?"
				sellButton.BackgroundColor3 = COLORS.Confirm
				task.delay(CONFIRM_SECONDS, function()
					if sellButton.Parent and os.clock() >= armedUntil then
						sellButton.Text = `Sell {formatCash(value)}`
						sellButton.BackgroundColor3 = COLORS.Sell
					end
				end)
				return
			end
			if handlers then
				handlers.Sell({ entry.Uid })
			end
		end)
	end
end

openButton.Activated:Connect(function()
	panel.Visible = not panel.Visible
	if panel.Visible then
		render()
	end
end)
close.Activated:Connect(function()
	panel.Visible = false
end)
sellPlain.Activated:Connect(function()
	if handlers and #plainCommons > 0 then
		handlers.Sell(table.clone(plainCommons))
	end
end)

function InventoryUI.Mount(newHandlers: Handlers)
	handlers = newHandlers
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

function InventoryUI.SetInventory(newInventory: Inventory)
	inventory = newInventory
	if panel.Visible then
		render()
	end
end

Panels.Register(panel, "Visible")

return InventoryUI
