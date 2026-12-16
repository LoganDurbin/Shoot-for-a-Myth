--!strict
-- Plays the ball's flight for a shot the server has already judged, for the
-- shooter and for everyone watching. Purely visual: the outcome is fixed
-- before the ball leaves the hand. The ball, trail and make explosion are
-- the shooter's equipped cosmetics.
--
-- Make: an arc into the rim, through the net, then a loose bounce.
-- RimOut: an arc onto the front of the rim, then it bounces away.
-- Airball: an arc that falls short of the rim.

local RunService = game:GetService("RunService")

local BallVisual = require(script.Parent.BallVisual)
local ShotExplosion = require(script.Parent.ShotExplosion)

export type Outcome = "Make" | "RimOut" | "Airball"

local SETTLE_TIME = 1.2 -- seconds of loose physics after the scripted part
local NET_DROP_TIME = 0.25
local NET_LENGTH = 2.2
local MAX_APEX = 32 -- studs above the line from release to rim

local BallFlight = {}

local random = Random.new()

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
	ball.CanCollide = true
	ball.Anchored = false
	ball.AssemblyLinearVelocity = velocity
end

-- Starts the flight and returns the ball at once; onDone runs when the
-- sequence ends and the ball has been cleaned up.
function BallFlight.Launch(
	from: Vector3,
	rim: Vector3,
	rimRadius: number,
	outcome: Outcome,
	look: BallVisual.Look,
	onDone: () -> ()
): BasePart
	local ball = BallVisual.Create(from, look)
	local ballRadius = ball.Size.X / 2
	ball.Name = "ShotBall"
	local flat = Vector3.new(rim.X - from.X, 0, rim.Z - from.Z)
	local distance = flat.Magnitude
	local forward = if distance > 0.01 then flat.Unit else Vector3.zAxis
	local right = forward:Cross(Vector3.yAxis)
	local duration = 0.75 + distance * 0.011
	-- Capped so arcs never climb past y ≈ 42 however far later stages reach; the
	-- longest current shot (289 studs) peaks at 31.4, under the cap. Anything
	-- built over the shooting line needs its underside above about y 45.
	local apex = math.min(2.5 + distance * 0.1, MAX_APEX)

	task.spawn(function()
		if outcome == "Make" then
			local entry = rim + Vector3.yAxis * (ballRadius + 0.2)
			arc(ball, from, entry, duration, apex)
			ShotExplosion.Play(rim, look.ExplosionId)
			-- Straight down through the rim and net.
			local below = rim - Vector3.yAxis * (NET_LENGTH + ballRadius)
			local elapsed = 0
			while elapsed < NET_DROP_TIME do
				elapsed = math.min(elapsed + RunService.PreRender:Wait(), NET_DROP_TIME)
				ball.CFrame = CFrame.new(entry:Lerp(below, elapsed / NET_DROP_TIME))
			end
			release(ball, Vector3.new(0, -6, 0) - forward)
		elseif outcome == "RimOut" then
			-- Resting on the front of the rim.
			local hit = rim
				- forward * (rimRadius + ballRadius * 0.3)
				+ Vector3.yAxis * (ballRadius * 0.8)
				+ right * random:NextNumber(-0.3, 0.3)
			arc(ball, from, hit, duration, apex)
			release(ball, -forward * 9 + Vector3.yAxis * 9 + right * random:NextNumber(-5, 5))
		else
			local short = rim - forward * (rimRadius + 2.5) - Vector3.yAxis * 0.5 + right * random:NextNumber(-0.8, 0.8)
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
