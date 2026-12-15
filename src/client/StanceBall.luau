--!strict
-- The ball the shooter dribbles while waiting in stance, under the right
-- hand (at the shooter's right side, so the stance camera can see it past
-- the body). Local and visual only. Its bounce is timed from the stance
-- animation: it leaves the hand on the push, hits the floor and returns as
-- the hand comes back up.

local RunService = game:GetService("RunService")

local BallVisual = require(script.Parent.BallVisual)

-- Phases of one dribble, as fractions of the animation loop.
local LEAVE_HANDS = 0.26
local HIT_FLOOR = 0.47
local BACK_IN_HANDS = 0.71
local PALM_OFFSET = 0.16 -- half the R15 hand's thickness

local StanceBall = {}

local ball: Part? = nil
local connection: RBXScriptConnection? = nil

function StanceBall.Stop()
	if connection then
		connection:Disconnect()
		connection = nil
	end
	if ball then
		ball:Destroy()
		ball = nil
	end
end

function StanceBall.Start(character: Model, track: AnimationTrack?)
	StanceBall.Stop()
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local rightHand = character:FindFirstChild("RightHand") :: BasePart?
	if root == nil or humanoid == nil or rightHand == nil then
		return
	end

	local held = function(): Vector3
		return rightHand.Position - Vector3.yAxis * (BallVisual.DIAMETER / 2 + PALM_OFFSET)
	end
	local newBall = BallVisual.Create(held(), false)
	newBall.Name = "StanceBall"
	ball = newBall

	connection = RunService.PreRender:Connect(function()
		local hands = held()
		if track == nil or not track.IsPlaying or track.Length <= 0 then
			newBall.Position = hands
			return
		end
		local phase = (track.TimePosition % track.Length) / track.Length
		local floorY = root.Position.Y - humanoid.HipHeight - root.Size.Y / 2 + BallVisual.DIAMETER / 2
		local floor = Vector3.new(hands.X, floorY, hands.Z)
		if phase < LEAVE_HANDS or phase >= BACK_IN_HANDS then
			newBall.Position = hands
		elseif phase < HIT_FLOOR then
			local a = (phase - LEAVE_HANDS) / (HIT_FLOOR - LEAVE_HANDS)
			newBall.Position = hands:Lerp(floor, a * a) -- speeding up as it falls
		else
			local a = (phase - HIT_FLOOR) / (BACK_IN_HANDS - HIT_FLOOR)
			newBall.Position = floor:Lerp(hands, 1 - (1 - a) * (1 - a)) -- slowing as it rises
		end
	end)
end

return StanceBall
