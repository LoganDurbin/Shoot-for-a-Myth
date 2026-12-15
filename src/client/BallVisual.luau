--!strict
-- Builds a basketball part on this client, dressed in a player's equipped
-- ball and trail (shared Config/Cosmetics, read from the player's Equipped*
-- attributes). The Smaller Ball upgrade shrinks the local player's own ball
-- on their screen only (visual; the server judges makes from the meter).

local Cosmetics = require(game:GetService("ReplicatedStorage").Shared.Config.Cosmetics)

export type Look = {
	BallId: string?,
	TrailId: string?, -- nil: no trail
	ExplosionId: string?,
	Scale: number?, -- default 1
}

local BallVisual = {}

BallVisual.BASE_DIAMETER = 1.8 -- the rim is 2.8 across

-- Basketball seam lines (transparent images), one per pair of opposite faces,
-- drawn over the ball's colour so every ball cosmetic looks like a basketball.
local SEAM_FRONT = "rbxassetid://97685823260889" -- cross and two side arcs
local SEAM_SIDE = "rbxassetid://114297709819523" -- equator and a ring
local SEAM_TOP = "rbxassetid://106154475911077" -- meridian and two arcs edge-on
local SEAMS: { [Enum.NormalId]: string } = {
	[Enum.NormalId.Front] = SEAM_FRONT,
	[Enum.NormalId.Back] = SEAM_FRONT,
	[Enum.NormalId.Left] = SEAM_SIDE,
	[Enum.NormalId.Right] = SEAM_SIDE,
	[Enum.NormalId.Top] = SEAM_TOP,
	[Enum.NormalId.Bottom] = SEAM_TOP,
}

local localScale = 1

-- The local player's Smaller Ball scale, for their own balls.
function BallVisual.SetScale(newScale: number)
	localScale = newScale
end

function BallVisual.LocalScale(): number
	return localScale
end

-- A player's equipped look, from the attributes the server sets.
function BallVisual.LookFor(player: Player, withTrail: boolean): Look
	return {
		BallId = player:GetAttribute(Cosmetics.AttributeName("Ball")) :: string?,
		TrailId = if withTrail then player:GetAttribute(Cosmetics.AttributeName("Trail")) :: string? else nil,
		ExplosionId = player:GetAttribute(Cosmetics.AttributeName("Explosion")) :: string?,
		Scale = if player == game:GetService("Players").LocalPlayer then localScale else 1,
	}
end

local function sequence(colors: { Color3 }): ColorSequence
	if #colors == 1 then
		return ColorSequence.new(colors[1])
	end
	local points = {}
	for index, color in colors do
		table.insert(points, ColorSequenceKeypoint.new((index - 1) / (#colors - 1), color))
	end
	return ColorSequence.new(points)
end

function BallVisual.Create(at: Vector3, look: Look): Part
	local diameter = BallVisual.BASE_DIAMETER * (look.Scale or 1)
	local ballLook = Cosmetics.Resolve("Ball", look.BallId).Ball :: Cosmetics.BallLook

	local ball = Instance.new("Part")
	ball.Name = "LocalBall"
	ball.Shape = Enum.PartType.Ball
	ball.Size = Vector3.one * diameter
	ball.Color = ballLook.Color
	ball.Material = ballLook.Material
	ball.Anchored = true
	ball.CanCollide = false
	ball.CanQuery = false
	ball.CanTouch = false
	ball.CastShadow = true
	ball.CustomPhysicalProperties = PhysicalProperties.new(0.3, 0.5, 0.75, 1, 1)
	ball.CFrame = CFrame.new(at)
	for face, image in SEAMS do
		local seam = Instance.new("Decal")
		seam.Name = "Seam"
		seam.Face = face
		seam.Texture = image
		seam.Parent = ball
	end

	if ballLook.Glow then
		local light = Instance.new("PointLight")
		light.Color = ballLook.Glow
		light.Range = 6
		light.Brightness = 1.5
		light.Parent = ball
	end

	if look.TrailId ~= nil then
		local trailLook = Cosmetics.Resolve("Trail", look.TrailId).Trail :: Cosmetics.TrailLook
		local top = Instance.new("Attachment")
		top.Position = Vector3.new(0, diameter * 0.4, 0)
		top.Parent = ball
		local bottom = Instance.new("Attachment")
		bottom.Position = Vector3.new(0, -diameter * 0.4, 0)
		bottom.Parent = ball
		local trail = Instance.new("Trail")
		trail.Attachment0 = top
		trail.Attachment1 = bottom
		trail.Lifetime = trailLook.Lifetime
		trail.FaceCamera = true
		trail.LightEmission = trailLook.LightEmission
		trail.Color = sequence(trailLook.Colors)
		trail.Transparency = NumberSequence.new(0.2, 1)
		trail.Parent = ball
	end

	ball.Parent = workspace
	return ball
end

return BallVisual
