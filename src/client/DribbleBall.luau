--!strict
-- The ball a player dribbles while holding the Basketball tool, drawn by
-- each client for every such player. Procedural, from the player's dribble
-- style (Config/Cosmetics DribbleLook): the ball drops from beside the hand
-- to the floor and back, or crosses from one hand to the other. The arms
-- follow the ball by IK (IKControl): the controlling hand rides on top of the
-- ball, pushes it down a short way, waits, and catches it on the way up; on a
-- crossover the hand on the ball's side takes over.

local RunService = game:GetService("RunService")

local Cosmetics = require(game:GetService("ReplicatedStorage").Shared.Config.Cosmetics)
local BallVisual = require(script.Parent.BallVisual)

local SIDE = 1.35 -- studs right (or left) of the body centre
local AHEAD = 1 -- studs in front
local CROSSOVER_AHEAD = 1.6 -- a crossover bounces further out, clear of the legs
local STANDING_SLOWDOWN = 1.4 -- bounces take this much longer standing still
local MOVING_SPEED = 2 -- studs/s above which the player counts as moving
local PUSH_DEPTH = 0.8 -- studs the hand follows the ball down before letting go
local HAND_BLEND_SPEED = 10 -- how fast a hand's IK weight eases in or out (per second)

type Hand = { Control: IKControl, Target: Attachment, Weight: number }

-- An IK control moving one hand toward a target attachment, off until used.
-- The target hangs off the root part, so it moves with the character in the
-- same step the IK solves (a world-space target lags a frame when running).
local function newHand(humanoid: Humanoid, character: Model, root: BasePart, side: string): Hand?
	local upper = character:FindFirstChild(`{side}UpperArm`)
	local hand = character:FindFirstChild(`{side}Hand`)
	if upper == nil or hand == nil then
		return nil
	end
	local target = Instance.new("Attachment")
	target.Name = `Dribble{side}HandTarget`
	target.Parent = root
	local control = Instance.new("IKControl")
	control.Name = `Dribble{side}Hand`
	control.Type = Enum.IKControlType.Position
	control.ChainRoot = upper
	control.EndEffector = hand
	control.Target = target
	control.SmoothTime = 0
	control.Weight = 0
	control.Parent = humanoid
	return { Control = control, Target = target, Weight = 0 }
end

local DribbleBall = {}

-- Draws a dribbling ball for a character until the returned function is
-- called.
function DribbleBall.New(character: Model, player: Player): (() -> ())?
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if root == nil or humanoid == nil then
		return nil
	end
	local style =
		Cosmetics.Resolve("Dribble", player:GetAttribute(Cosmetics.AttributeName("Dribble"))).Dribble :: Cosmetics.DribbleLook
	local ball = BallVisual.Create(root.Position, BallVisual.LookFor(player, false))
	ball.Name = "DribbleBall"
	local radius = ball.Size.Y / 2
	-- Index 1 is the right hand (side +1), 2 the left (side -1).
	local rootPart = root :: BasePart
	local hands: { Hand? } =
		{ newHand(humanoid, character, rootPart, "Right"), newHand(humanoid, character, rootPart, "Left") }

	-- Phase runs 0..1 per bounce; integrated, so changing speed never jumps.
	local phase = 0
	local bounce = 0
	local connection = RunService.PreRender:Connect(function(dt)
		local velocity = root.AssemblyLinearVelocity
		local moving = Vector3.new(velocity.X, 0, velocity.Z).Magnitude > MOVING_SPEED
		local period = style.Period * (if moving then 1 else STANDING_SLOWDOWN)
		phase += dt / period
		if phase >= 1 then
			bounce += math.floor(phase)
			phase %= 1
		end

		local hipY = root.Position.Y - root.Size.Y / 2
		local floorY = hipY - humanoid.HipHeight + radius
		local handY = hipY - style.HandHeight
		local function point(side: number, y: number, ahead: number): Vector3
			return (root.CFrame * CFrame.new(side * SIDE, 0, -ahead)).Position * Vector3.new(1, 0, 1)
				+ Vector3.yAxis * y
		end

		local fromSide, toSide, floorAhead = 1, 1, AHEAD
		if style.Pattern == "Crossover" then
			fromSide = if bounce % 2 == 0 then 1 else -1
			toSide = -fromSide
			floorAhead = CROSSOVER_AHEAD
		end
		local position
		if phase < 0.5 then
			-- Pushed down: speeding up toward the floor, halfway across.
			local a = phase / 0.5
			local start = point(fromSide, handY, AHEAD)
			local floor = point((fromSide + toSide) / 2, floorY, floorAhead)
			position = start:Lerp(floor, a * a)
		else
			-- Rising into the (other) hand, slowing.
			local a = (phase - 0.5) / 0.5
			local floor = point((fromSide + toSide) / 2, floorY, floorAhead)
			local finish = point(toSide, handY, AHEAD)
			position = floor:Lerp(finish, 1 - (1 - a) * (1 - a))
		end
		ball.CFrame = CFrame.new(position)

		-- The hand on top of the ball, never deeper than the push depth.
		local activeSide = if phase < 0.5 then fromSide else toSide
		local handTarget =
			Vector3.new(position.X, math.max(position.Y + radius, handY + radius - PUSH_DEPTH), position.Z)
		for index, hand in hands do
			if hand == nil then
				continue
			end
			local side = if index == 1 then 1 else -1
			local goal = if side == activeSide then 1 else 0
			hand.Weight += math.clamp(goal - hand.Weight, -HAND_BLEND_SPEED * dt, HAND_BLEND_SPEED * dt)
			hand.Control.Weight = hand.Weight
			hand.Control.Enabled = hand.Weight > 0
			hand.Target.Position = rootPart.CFrame:PointToObjectSpace(handTarget)
		end
	end)

	return function()
		connection:Disconnect()
		ball:Destroy()
		for _, hand in hands do
			if hand then
				hand.Control:Destroy()
				hand.Target:Destroy()
			end
		end
	end
end

return DribbleBall
