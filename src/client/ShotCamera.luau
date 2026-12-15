--!strict
-- Camera while in shooting stance: an offset view from behind and to the
-- shooter's right (STANCE_ANGLE off their back), so the ball in their hands
-- and the rim are both in view. During a shot it follows the ball, then
-- eases back.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local MapTags = require(ReplicatedStorage.Shared.MapTags)

type Mode = "Off" | "Stance" | "Follow"

local BIND_NAME = "ShotCamera"
local STANCE_DISTANCE = 10 -- studs from the shooter, measured flat
local STANCE_ANGLE = math.rad(65) -- around the shooter, from directly behind toward their right
local STANCE_UP = 3.5
local STANCE_LOOK_AHEAD = 8 -- focus point ahead of the shooter...
local STANCE_LOOK_UP = 1 -- ...and above their root, tilting the view down onto the ball
local FOLLOW_BACK = 11
local FOLLOW_UP = 4
local STANCE_RATE = 10 -- higher = snappier easing
local FOLLOW_RATE = 6

local ShotCamera = {}

local mode: Mode = "Off"
local ball: BasePart? = nil
local current: CFrame? = nil

local function rimPosition(): Vector3?
	local rim = CollectionService:GetTagged(MapTags.RimCenter)[1]
	if rim and rim:IsA("BasePart") then
		return rim.Position
	end
	return nil
end

local function rootPart(): BasePart?
	local character = Players.LocalPlayer.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- Flat direction from the shooter toward the rim.
local function shotDirection(root: BasePart): Vector3
	local rim = rimPosition()
	if rim then
		local flat = Vector3.new(rim.X - root.Position.X, 0, rim.Z - root.Position.Z)
		if flat.Magnitude > 0.01 then
			return flat.Unit
		end
	end
	local look = root.CFrame.LookVector
	return Vector3.new(look.X, 0, look.Z).Unit
end

local function targetCFrame(): (CFrame?, number)
	local root = rootPart()
	if root == nil then
		return nil, STANCE_RATE
	end
	local forward = shotDirection(root)
	if mode == "Follow" and ball and ball.Parent then
		local position = ball.Position - forward * FOLLOW_BACK + Vector3.yAxis * FOLLOW_UP
		return CFrame.lookAt(position, ball.Position), FOLLOW_RATE
	end
	local right = forward:Cross(Vector3.yAxis)
	local offset = -forward * math.cos(STANCE_ANGLE) + right * math.sin(STANCE_ANGLE)
	local position = root.Position + offset * STANCE_DISTANCE + Vector3.yAxis * STANCE_UP
	local focus = root.Position + forward * STANCE_LOOK_AHEAD + Vector3.yAxis * STANCE_LOOK_UP
	return CFrame.lookAt(position, focus), STANCE_RATE
end

local function step(dt: number)
	local camera = workspace.CurrentCamera
	local target, rate = targetCFrame()
	if target == nil then
		return
	end
	camera.CameraType = Enum.CameraType.Scriptable
	current = (current or camera.CFrame):Lerp(target, 1 - math.exp(-rate * dt))
	camera.CFrame = current :: CFrame
end

function ShotCamera.Enter()
	if mode == "Off" then
		current = workspace.CurrentCamera.CFrame
		RunService:BindToRenderStep(BIND_NAME, Enum.RenderPriority.Camera.Value + 1, step)
	end
	mode = "Stance"
	ball = nil
end

function ShotCamera.Follow(part: BasePart)
	if mode ~= "Off" then
		mode = "Follow"
		ball = part
	end
end

function ShotCamera.Stance()
	if mode ~= "Off" then
		mode = "Stance"
		ball = nil
	end
end

function ShotCamera.Exit()
	if mode == "Off" then
		return
	end
	mode = "Off"
	ball = nil
	current = nil
	RunService:UnbindFromRenderStep(BIND_NAME)
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Custom
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		camera.CameraSubject = humanoid
	end
end

return ShotCamera
