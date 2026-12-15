--!strict
-- Plays the ball's flight for a shot the server has already judged. Purely
-- visual and local: the outcome is fixed before the ball leaves the hand.
--
-- Make: an arc into the rim, through the net, then a loose bounce.
-- RimOut: an arc onto the front of the rim, then it bounces away.
-- Airball: an arc that falls short of the rim.

local RunService = game:GetService("RunService")

export type Outcome = "Make" | "RimOut" | "Airball"

local BALL_DIAMETER = 0.8
local BALL_COLOR = Color3.fromRGB(230, 110, 30)
local SETTLE_TIME = 1.2 -- seconds of loose physics after the scripted part
local NET_DROP_TIME = 0.22

local BallFlight = {}

local random = Random.new()

local function makeBall(at: Vector3): Part
	local ball = Instance.new("Part")
	ball.Name = "ShotBall"
	ball.Shape = Enum.PartType.Ball
	ball.Size = Vector3.one * BALL_DIAMETER
	ball.Color = BALL_COLOR
	ball.Material = Enum.Material.SmoothPlastic
	ball.Anchored = true
	ball.CanCollide = true
	ball.CanQuery = false
	ball.CastShadow = true
	ball.CustomPhysicalProperties = PhysicalProperties.new(0.3, 0.5, 0.75, 1, 1)
	ball.CFrame = CFrame.new(at)

	-- Placeholder shot trail; the trail cosmetic will replace its look.
	local top = Instance.new("Attachment")
	top.Position = Vector3.new(0, 0.3, 0)
	top.Parent = ball
	local bottom = Instance.new("Attachment")
	bottom.Position = Vector3.new(0, -0.3, 0)
	bottom.Parent = ball
	local trail = Instance.new("Trail")
	trail.Attachment0 = top
	trail.Attachment1 = bottom
	trail.Lifetime = 0.35
	trail.FaceCamera = true
	trail.LightEmission = 0.6
	trail.Color = ColorSequence.new(Color3.new(1, 1, 1), BALL_COLOR)
	trail.Transparency = NumberSequence.new(0.2, 1)
	trail.Parent = ball

	ball.Parent = workspace
	return ball
end

-- Moves the anchored ball along a parabola from `from` to `to`, yielding.
local function arc(ball: BasePart, from: Vector3, to: Vector3, duration: number, apex: number)
	local elapsed = 0
	while elapsed < duration do
		elapsed = math.min(elapsed + RunService.PreRender:Wait(), duration)
		local t = elapsed / duration
		local position = from:Lerp(to, t) + Vector3.yAxis * (4 * apex * t * (1 - t))
		ball.CFrame = CFrame.new(position) * CFrame.Angles(-t * 12, 0, 0) -- backspin
	end
end

local function release(ball: BasePart, velocity: Vector3)
	ball.Anchored = false
	ball.AssemblyLinearVelocity = velocity
end

-- Starts the flight and returns the ball at once; onDone runs when the
-- sequence ends and the ball has been cleaned up.
function BallFlight.Launch(from: Vector3, rim: Vector3, outcome: Outcome, onDone: () -> ()): BasePart
	local ball = makeBall(from)
	local flat = Vector3.new(rim.X - from.X, 0, rim.Z - from.Z)
	local distance = flat.Magnitude
	local forward = if distance > 0.01 then flat.Unit else Vector3.zAxis
	local right = forward:Cross(Vector3.yAxis)
	local duration = 0.75 + distance * 0.011
	local apex = 2.5 + distance * 0.1

	task.spawn(function()
		if outcome == "Make" then
			local entry = rim + Vector3.yAxis * 0.6
			arc(ball, from, entry, duration, apex)
			-- Straight down through the rim and net.
			local below = rim - Vector3.yAxis * 1.6
			local elapsed = 0
			while elapsed < NET_DROP_TIME do
				elapsed = math.min(elapsed + RunService.PreRender:Wait(), NET_DROP_TIME)
				ball.CFrame = CFrame.new(entry:Lerp(below, elapsed / NET_DROP_TIME))
			end
			release(ball, Vector3.new(0, -6, 0) - forward)
		elseif outcome == "RimOut" then
			local hit = rim - forward * 0.62 + Vector3.yAxis * 0.25 + right * random:NextNumber(-0.3, 0.3)
			arc(ball, from, hit, duration, apex)
			release(ball, -forward * 9 + Vector3.yAxis * 9 + right * random:NextNumber(-5, 5))
		else
			local short = rim - forward * 3 - Vector3.yAxis * 0.5 + right * random:NextNumber(-0.8, 0.8)
			arc(ball, from, short, duration, apex * 0.9)
			release(ball, forward * 8 - Vector3.yAxis * 6)
		end
		task.wait(SETTLE_TIME)
		onDone()
		task.delay(1, function()
			ball:Destroy()
		end)
	end)
	return ball
end

return BallFlight
