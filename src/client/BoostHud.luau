--!strict
-- Bottom-left badges for each active Robux boost (icon, name, time left).
-- On touch screens they sit under the HUD buttons instead, clear of the
-- thumbstick.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Monetization = require(ReplicatedStorage.Shared.Config.Monetization)
local Perks = require(ReplicatedStorage.Shared.Perks)
local PerkState = require(script.Parent.PerkState)
local HudButtons = require(script.Parent.HudButtons)

type BoostKey = Monetization.BoostKey

local BADGE_SIZE = Vector2.new(74, 74)
local ORDER: { BoostKey } = { "Income", "Luck", "Green" }
local LOOK: { [BoostKey]: { Icon: string, Name: string, Color: Color3 } } = {
	Income = { Icon = "💰", Name = "2x Income", Color = Color3.fromRGB(110, 210, 120) },
	Luck = { Icon = "🍀", Name = "2x Luck", Color = Color3.fromRGB(90, 200, 150) },
	Green = { Icon = "🎯", Name = "Wide Green", Color = Color3.fromRGB(240, 200, 80) },
}

local BoostHud = {}

local gui = Instance.new("ScreenGui")
gui.Name = "BoostHud"
gui.ResetOnSpawn = false

local tray = Instance.new("Frame")
tray.Name = "Boosts"
tray.BackgroundTransparency = 1
tray.Size = UDim2.fromOffset(3 * BADGE_SIZE.X + 2 * 8, BADGE_SIZE.Y)
tray.Parent = gui

local layout = Instance.new("UIListLayout")
layout.FillDirection = Enum.FillDirection.Horizontal
layout.Padding = UDim.new(0, 8)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = tray

local function label(props: { [string]: any }): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.GothamBold
	l.TextColor3 = Color3.fromRGB(240, 240, 245)
	for k, v in props do
		(l :: any)[k] = v
	end
	return l
end

type Badge = { Frame: Frame, Timer: TextLabel }
local badges: { [BoostKey]: Badge } = {}

for index, key in ORDER do
	local look = LOOK[key]
	local frame = Instance.new("Frame")
	frame.Name = key
	frame.LayoutOrder = index
	frame.Size = UDim2.fromOffset(BADGE_SIZE.X, BADGE_SIZE.Y)
	frame.BackgroundColor3 = Color3.fromRGB(40, 54, 108)
	frame.BackgroundTransparency = 0.1
	frame.Visible = false
	frame.Parent = tray
	Instance.new("UICorner").Parent = frame
	local stroke = Instance.new("UIStroke")
	stroke.Color = look.Color
	stroke.Thickness = 2
	stroke.Parent = frame
	label({
		Position = UDim2.fromOffset(0, 4),
		Size = UDim2.new(1, 0, 0, 30),
		TextSize = 26,
		Text = look.Icon,
		Parent = frame,
	})
	label({
		Position = UDim2.fromOffset(2, 35),
		Size = UDim2.new(1, -4, 0, 14),
		TextSize = 11,
		TextColor3 = look.Color,
		TextScaled = true,
		Text = look.Name,
		Parent = frame,
	})
	local timer =
		label({ Position = UDim2.fromOffset(0, 51), Size = UDim2.new(1, 0, 0, 18), TextSize = 15, Parent = frame })
	badges[key] = { Frame = frame, Timer = timer }
end

local function place()
	if UserInputService.PreferredInput == Enum.PreferredInput.Touch then
		-- Under the HUD button grid (top left).
		tray.AnchorPoint = Vector2.new(0, 0)
		tray.Position = UDim2.fromOffset(12, HudButtons.TouchGridBottom() + 8)
	else
		tray.AnchorPoint = Vector2.new(0, 1)
		tray.Position = UDim2.new(0, 12, 1, -12)
	end
end

local function formatTime(seconds: number): string
	seconds = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

local function refresh()
	local state = PerkState.Get()
	local now = workspace:GetServerTimeNow()
	for key, badge in badges do
		local active = Perks.BoostActive(state, key, now)
		badge.Frame.Visible = active
		if active then
			local window = Perks.Boost(state, key)
			badge.Timer.Text = formatTime((window :: Perks.BoostWindow).End - now)
		end
	end
end

function BoostHud.Start()
	place()
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(place)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	PerkState.OnChanged(refresh)
	task.spawn(function()
		while true do
			refresh()
			task.wait(0.5)
		end
	end)
end

return BoostHud
