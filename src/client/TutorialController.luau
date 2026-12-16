--!strict
-- The first-time guide: a hint card under the event banner and a beam from
-- the character to where the step happens (the court pad, the player's
-- locker room, its collect pad). The step comes from the server (player
-- attribute TutorialStep, shared Tutorial); 0 hides everything.
--
-- The beam ends on a local, invisible anchor placed at the target's position,
-- so it keeps pointing the way even while the target is streamed out.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapTags = require(ReplicatedStorage.Shared.MapTags)
local Tutorial = require(ReplicatedStorage.Shared.Tutorial)
local HudButtons = require(script.Parent.HudButtons)

local player = Players.LocalPlayer

local TutorialController = {}

local ACCENT = Color3.fromRGB(255, 200, 70)

local gui = Instance.new("ScreenGui")
gui.Name = "TutorialHud"
gui.ResetOnSpawn = false
gui.DisplayOrder = 1

local card = Instance.new("Frame")
card.Name = "Card"
card.AnchorPoint = Vector2.new(0.5, 0)
card.Position = UDim2.new(0.5, 0, 0, 68)
card.Size = UDim2.fromOffset(380, 58)
card.BackgroundColor3 = Color3.fromRGB(32, 44, 92)
card.BackgroundTransparency = 0.1
card.Visible = false
card.Parent = gui
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = card
local stroke = Instance.new("UIStroke")
stroke.Color = ACCENT
stroke.Thickness = 2
stroke.Parent = card

local function label(props: { [string]: any }): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.TextXAlignment = Enum.TextXAlignment.Left
	for key, value in props do
		(l :: any)[key] = value
	end
	l.Parent = card
	return l
end

local title = label({
	Name = "Title",
	Position = UDim2.fromOffset(14, 6),
	Size = UDim2.new(1, -28, 0, 22),
	Font = Enum.Font.GothamBold,
	TextSize = 17,
	TextColor3 = ACCENT,
})
local hint = label({
	Name = "Hint",
	Position = UDim2.fromOffset(14, 29),
	Size = UDim2.new(1, -28, 0, 22),
	Font = Enum.Font.Gotham,
	TextSize = 13,
	TextColor3 = Color3.fromRGB(230, 232, 240),
	TextWrapped = true,
})

-- Beam: from an attachment on the root part to a local anchor.
local anchor = Instance.new("Part")
anchor.Name = "TutorialTarget"
anchor.Anchored = true
anchor.CanCollide = false
anchor.CanQuery = false
anchor.CanTouch = false
anchor.Transparency = 1
anchor.Size = Vector3.new(1, 1, 1)
local targetAttachment = Instance.new("Attachment")
targetAttachment.Parent = anchor

local beam = Instance.new("Beam")
beam.Name = "TutorialBeam"
beam.Attachment1 = targetAttachment
beam.Color = ColorSequence.new(ACCENT)
beam.LightEmission = 1
beam.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.6),
	NumberSequenceKeypoint.new(0.15, 0.1),
	NumberSequenceKeypoint.new(1, 0.1),
})
beam.Width0 = 0.9
beam.Width1 = 0.9
beam.FaceCamera = true
beam.Segments = 1
beam.Enabled = false
beam.Parent = anchor

local function myPlot(): Model?
	local index = player:GetAttribute("PlotIndex")
	for _, plot in CollectionService:GetTagged(MapTags.Plot) do
		if plot:IsA("Model") and plot:GetAttribute("PlotIndex") == index then
			return plot
		end
	end
	return nil
end

-- Where the step's target is, if it can be found now.
local function targetPosition(target: string?): Vector3?
	if target == "Court" then
		for _, zone in CollectionService:GetTagged(MapTags.ShootZone) do
			if zone:IsA("BasePart") then
				return zone.Position
			end
		end
	elseif target == "Plot" or target == "CollectPad" then
		local plot = myPlot()
		if plot == nil then
			return nil
		end
		if target == "CollectPad" then
			local pad = plot:FindFirstChild("CollectPad", true)
			if pad and pad:IsA("BasePart") then
				return pad.Position
			end
		end
		return plot:GetPivot().Position
	end
	return nil
end

local lastPosition: Vector3? = nil

local function refresh()
	local step = player:GetAttribute("TutorialStep")
	if type(step) ~= "number" or step <= 0 or Tutorial.Steps[step] == nil then
		card.Visible = false
		beam.Enabled = false
		return
	end
	-- Once on the court the first step is done in practice: show the next.
	local inStance = player:GetAttribute("ShotStance") == true
	if step == 1 and inStance then
		step = 2
	end
	local info = Tutorial.Steps[step]
	title.Text = `{info.Title}  ({step}/{#Tutorial.Steps})`
	hint.Text = info.Hint
	-- Narrower and taller on touch screens, clear of the HUD button grid.
	local touch = HudButtons.IsTouch()
	card.Size = UDim2.fromOffset(if touch then 300 else 380, if touch then 70 else 58)
	hint.Size = UDim2.new(1, -28, 0, if touch then 34 else 22)
	card.Visible = true

	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local position = if inStance then nil else targetPosition(info.Target)
	if position and root then
		if lastPosition == nil or (lastPosition - position).Magnitude > 0.5 then
			anchor.CFrame = CFrame.new(position + Vector3.new(0, 1, 0))
			lastPosition = position
		end
		local attachment = root:FindFirstChild("TutorialAttachment") :: Attachment?
		if attachment == nil then
			local created = Instance.new("Attachment")
			created.Name = "TutorialAttachment"
			created.Position = Vector3.new(0, -1.5, 0)
			created.Parent = root
			attachment = created
		end
		beam.Attachment0 = attachment
		-- Hide the beam once the player is standing at the target.
		beam.Enabled = ((root :: BasePart).Position - position).Magnitude > 8
	else
		beam.Enabled = false
	end
end

function TutorialController.Start()
	gui.Parent = player:WaitForChild("PlayerGui")
	anchor.Parent = workspace
	player:GetAttributeChangedSignal("TutorialStep"):Connect(refresh)
	player:GetAttributeChangedSignal("ShotStance"):Connect(refresh)
	task.spawn(function()
		while true do
			refresh()
			task.wait(0.5)
		end
	end)
end

return TutorialController
