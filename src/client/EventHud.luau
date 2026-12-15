--!strict
-- The server-wide event banner, top centre: the running event (icon, name,
-- what it does, time left), or the next one and when it starts. Worked out
-- from the shared schedule (src/shared/Events.luau) and the server clock, so
-- it needs no remote. A short flash when an event starts.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Events = require(ReplicatedStorage.Shared.Events)
local HudButtons = require(script.Parent.HudButtons)

local EventHud = {}

local COLORS = {
	Panel = Color3.fromRGB(20, 22, 30),
	Text = Color3.fromRGB(240, 240, 245),
	Muted = Color3.fromRGB(165, 170, 185),
}

local gui = Instance.new("ScreenGui")
gui.Name = "EventHud"
gui.ResetOnSpawn = false
gui.DisplayOrder = 2

local banner = Instance.new("Frame")
banner.Name = "Banner"
banner.AnchorPoint = Vector2.new(0.5, 0)
banner.Position = UDim2.new(0.5, 0, 0, 8)
banner.Size = UDim2.fromOffset(420, 52)
banner.BackgroundColor3 = COLORS.Panel
banner.BackgroundTransparency = 0.15
banner.Parent = gui
local bannerCorner = Instance.new("UICorner")
bannerCorner.CornerRadius = UDim.new(0, 10)
bannerCorner.Parent = banner
local stroke = Instance.new("UIStroke")
stroke.Thickness = 2
stroke.Parent = banner

local function label(props: { [string]: any }): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.GothamBold
	l.TextColor3 = COLORS.Text
	l.TextXAlignment = Enum.TextXAlignment.Left
	for key, value in props do
		(l :: any)[key] = value
	end
	return l
end

local icon = label({
	Name = "Icon",
	Position = UDim2.fromOffset(10, 0),
	Size = UDim2.new(0, 36, 1, 0),
	TextSize = 26,
	TextXAlignment = Enum.TextXAlignment.Center,
	Parent = banner,
})
local title = label({
	Name = "Title",
	Position = UDim2.fromOffset(52, 6),
	Size = UDim2.new(1, -62, 0, 20),
	TextSize = 16,
	Parent = banner,
})
local detail = label({
	Name = "Detail",
	Position = UDim2.fromOffset(52, 27),
	Size = UDim2.new(1, -62, 0, 18),
	Font = Enum.Font.Gotham,
	TextSize = 12,
	TextColor3 = COLORS.Muted,
	TextTruncate = Enum.TextTruncate.AtEnd,
	Parent = banner,
})

local function formatTime(seconds: number): string
	seconds = math.max(math.ceil(seconds), 0)
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

local lastActiveStart: number? = nil

local function flash(color: Color3)
	banner.BackgroundColor3 = color
	TweenService:Create(banner, TweenInfo.new(1.2), { BackgroundColor3 = COLORS.Panel }):Play()
end

local function refresh()
	local now = workspace:GetServerTimeNow()
	local active = Events.Active(now)
	if active then
		local event = active.Event
		icon.Text = event.Icon
		title.Text = `{event.Name}!  {formatTime(active.End - now)} left`
		title.TextColor3 = event.Color
		detail.Text = event.Description
		stroke.Color = event.Color
		stroke.Transparency = 0
		banner.Size = UDim2.fromOffset(if HudButtons.IsTouch() then 300 else 420, 52)
		if lastActiveStart ~= nil and lastActiveStart ~= active.Start then
			flash(event.Color)
		end
		lastActiveStart = active.Start
	else
		local nextEvent = Events.Next(now)
		icon.Text = nextEvent.Event.Icon
		title.Text = `Next event: {nextEvent.Event.Name}`
		title.TextColor3 = COLORS.Text
		detail.Text = `Starts in {formatTime(nextEvent.Start - now)}`
		stroke.Color = COLORS.Muted
		stroke.Transparency = 0.6
		banner.Size = UDim2.fromOffset(if HudButtons.IsTouch() then 240 else 300, 52)
		-- Any later event start flashes.
		lastActiveStart = lastActiveStart or -1
	end
end

function EventHud.Start()
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	-- No flash for an event already running when the player joins.
	local active = Events.Active(workspace:GetServerTimeNow())
	lastActiveStart = if active then active.Start else -1
	task.spawn(function()
		while true do
			refresh()
			task.wait(0.5)
		end
	end)
end

return EventHud
