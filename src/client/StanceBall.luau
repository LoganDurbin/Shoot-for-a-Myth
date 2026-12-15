--!strict
-- The ball a shooter dribbles while waiting in stance, held between both
-- hands in front of the body. Visual only, drawn by each client for every
-- shooter (Start/Stop for the local player; New for others). Its bounce is
-- timed from the stance animation, so it leaves the hands on the push, hits
-- the floor and returns as the hands come back up.

local RunService = game:GetService("RunService")

local BallVisual = require(script.Parent.BallVisual)

-- Phases of one dribble, as fractions of the animation loop.
local LEAVE_HANDS = 0.26
local HIT_FLOOR = 0.47
local BACK_IN_HANDS = 0.71
local BELOW_HANDS = 0.1 -- ball centre sits a little under the palms...
local AHEAD_OF_HANDS = 0.4 -- ...and out in front of them, clear of the torso

local StanceBall = {}

-- Draws a stance ball for a character until the returned function is
-- called. getTrack returns the playing stance track (nil: held still).
function StanceBall.New(character: Model, getTrack: () -> AnimationTrack?): (() -> ())?
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local rightHand = character:FindFirstChild("RightHand") :: BasePart?
	local leftHand = character:FindFirstChild("LeftHand") :: BasePart?
	if root == nil or humanoid == nil or rightHand == nil or leftHand == nil then
		return nil
	end

	local held = function(): Vector3
		local look = root.CFrame.LookVector
		local ahead = Vector3.new(look.X, 0, look.Z).Unit * AHEAD_OF_HANDS
		return (rightHand.Position + leftHand.Position) / 2 - Vector3.yAxis * BELOW_HANDS + ahead
	end
	local owner = game:GetService("Players"):GetPlayerFromCharacter(character)
	local look = if owner then BallVisual.LookFor(owner, false) else {}
	local newBall = BallVisual.Create(held(), look)
	newBall.Name = "StanceBall"

	local connection = RunService.PreRender:Connect(function()
		local hands = held()
		local track = getTrack()
		if track == nil or not track.IsPlaying or track.Length <= 0 then
			newBall.Position = hands
			return
		end
		local phase = (track.TimePosition % track.Length) / track.Length
		local floorY = root.Position.Y - humanoid.HipHeight - root.Size.Y / 2 + newBall.Size.Y / 2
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
	return function()
		connection:Disconnect()
		newBall:Destroy()
	end
end

local stopLocal: (() -> ())? = nil

function StanceBall.Stop()
	if stopLocal then
		stopLocal()
		stopLocal = nil
	end
end

-- The local player's stance ball.
function StanceBall.Start(character: Model, track: AnimationTrack?)
	StanceBall.Stop()
	stopLocal = StanceBall.New(character, function()
		return track
	end)
end

return StanceBall
