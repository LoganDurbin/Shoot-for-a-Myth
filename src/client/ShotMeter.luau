--!strict
-- 2K-style curved shot meter shown beside the player's character.
-- The arc is built from short segments. Each segment shows its zone colour
-- dimly; segments below the fill level light up. Display only.
--
-- Drawn in a ScreenGui and placed each frame by projecting a point beside
-- the character, so it keeps a fixed on-screen size like 2K's meter.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ShotRules = require(ReplicatedStorage.Shared.ShotRules)

local SEGMENTS = 80
local ARC_DEGREES = 70 -- total sweep of the arc
local RADIUS = 260 -- pixels; larger = flatter curve
local THICKNESS = 10 -- pixels
local SIZE = Vector2.new(90, 300) -- meter frame size in pixels
local WORLD_OFFSET = Vector3.new(-3.4, 0.8, 0) -- camera-relative studs: left of and above the root

-- Unfilled sections show their zone colour; the rising fill is white, and on
-- release the fill takes the colour of the zone the server judged.
local ZONE_COLORS = {
	Green = Color3.fromRGB(55, 200, 85),
	Grey = Color3.fromRGB(150, 150, 158),
	Miss = Color3.fromRGB(175, 45, 45),
}
local RESULT_COLORS = {
	Green = Color3.fromRGB(90, 255, 120),
	Grey = Color3.fromRGB(235, 235, 240),
	Miss = Color3.fromRGB(255, 70, 70),
}
local FILL_COLOR = Color3.fromRGB(255, 255, 255)

local ShotMeter = {}

local gui = Instance.new("ScreenGui")
gui.Name = "ShotMeter"
gui.ResetOnSpawn = false
gui.DisplayOrder = 5 -- below ShotUI (cash-out panel)
gui.Enabled = false

local container = Instance.new("Frame")
container.Name = "Meter"
container.AnchorPoint = Vector2.new(0.5, 0.5)
container.Size = UDim2.fromOffset(SIZE.X, SIZE.Y)
container.BackgroundTransparency = 1
container.Parent = gui

local rootPart: BasePart? = nil

type Segment = { Frame: Frame, Position: number, Zone: ShotRules.Zone }
local segments: { Segment } = {}

do
	-- "(" shaped arc: circle centre to the right of the arc, so both ends bend right.
	local half = math.rad(ARC_DEGREES / 2)
	local step = (2 * half) / SEGMENTS
	local segmentLength = RADIUS * step
	-- Place the arc's ends near the right edge; its middle bulges left.
	local centerX = SIZE.X - 8 - THICKNESS / 2 + RADIUS * math.cos(half)
	local centerY = SIZE.Y / 2
	for i = 1, SEGMENTS do
		-- i = 1 is the bottom of the meter, SEGMENTS the top.
		local theta = -half + (i - 0.5) * step
		local frame = Instance.new("Frame")
		frame.Name = `Segment{i}`
		frame.AnchorPoint = Vector2.new(0.5, 0.5)
		frame.BorderSizePixel = 0
		frame.Size = UDim2.fromOffset(THICKNESS, segmentLength + 1)
		frame.Position = UDim2.fromOffset(centerX - RADIUS * math.cos(theta), centerY - RADIUS * math.sin(theta))
		frame.Rotation = math.deg(theta)
		frame.Parent = container
		segments[i] = { Frame = frame, Position = (i - 0.5) / SEGMENTS, Zone = "Miss" }
	end
end

local currentFill = 0
local resultZone: ShotRules.Zone? = nil

local function paint()
	local filled = math.clamp(math.ceil(currentFill * SEGMENTS), 0, SEGMENTS)
	local fillColor = if resultZone then RESULT_COLORS[resultZone] else FILL_COLOR
	for i, segment in segments do
		segment.Frame.BackgroundColor3 = if i <= filled then fillColor else ZONE_COLORS[segment.Zone]
		segment.Frame.BackgroundTransparency = if i <= filled then 0 else 0.25
	end
end

local function follow()
	local camera = workspace.CurrentCamera
	if rootPart == nil or camera == nil then
		return
	end
	local cf = camera.CFrame
	local anchor = rootPart.Position + cf.RightVector * WORLD_OFFSET.X + cf.UpVector * WORLD_OFFSET.Y
	local point, onScreen = camera:WorldToViewportPoint(anchor)
	container.Visible = onScreen
	-- WorldToViewportPoint includes the top bar inset; ScreenGui positions don't.
	local inset = GuiService:GetGuiInset()
	container.Position = UDim2.fromOffset(point.X, point.Y - inset.Y)
end

RunService.PreRender:Connect(function()
	if gui.Enabled then
		follow()
	end
end)

function ShotMeter.Attach(character: Model, playerGui: Instance)
	gui.Parent = playerGui
	local root = character:WaitForChild("HumanoidRootPart", 10)
	rootPart = if root and root:IsA("BasePart") then root else nil
end

-- Starts a new shot: sets the zones and empties the meter.
function ShotMeter.SetZones(zones: ShotRules.Zones)
	for _, segment in segments do
		segment.Zone = ShotRules.zoneAt(zones, segment.Position)
	end
	currentFill = 0
	resultZone = nil
	paint()
end

-- position: 0..1 fill level (values above 1 show a full meter).
function ShotMeter.SetFill(position: number)
	currentFill = math.clamp(position, 0, 1)
	paint()
end

-- Freezes the fill where the server judged the release, in that zone's colour.
function ShotMeter.ShowResult(position: number, zone: ShotRules.Zone)
	currentFill = math.clamp(position, 0, 1)
	resultZone = zone
	paint()
end

function ShotMeter.Show()
	follow()
	gui.Enabled = true
end

function ShotMeter.Hide()
	gui.Enabled = false
end

return ShotMeter
