--!strict
-- The ball a player dribbles while holding the Basketball tool, drawn by
-- each client for every such player. Procedural, from the player's dribble
-- style (Config/Cosmetics DribbleLook): the ball drops from beside the hand
-- to the floor and back, or crosses from one hand to the other. A dribble
-- animation can replace the hand positions later; the ball path stays.

local RunService = game:GetService("RunService")

local Cosmetics = require(game:GetService("ReplicatedStorage").Shared.Config.Cosmetics)
local BallVisual = require(script.Parent.BallVisual)

local SIDE = 1.35 -- studs right (or left) of the body centre
local AHEAD = 1 -- studs in front
local CROSSOVER_AHEAD = 1.6 -- a crossover bounces further out, clear of the legs
local STANDING_SLOWDOWN = 1.4 -- bounces take this much longer standing still
local MOVING_SPEED = 2 -- studs/s above which the player counts as moving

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
	end)

	return function()
		connection:Disconnect()
		ball:Destroy()
	end
end

return DribbleBall
