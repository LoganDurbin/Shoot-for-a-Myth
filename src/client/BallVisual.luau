--!strict
-- Builds the local basketball part. The equipped ball cosmetic will replace
-- its look; the trail is a placeholder for the trail cosmetic. The Smaller
-- Ball upgrade shrinks it on this player's screen only (visual; the server
-- judges makes from the meter).

local BallVisual = {}

BallVisual.BASE_DIAMETER = 1.5 -- about 1.5 head widths, like a real ball; the rim is 2.8 across
BallVisual.COLOR = Color3.fromRGB(230, 110, 30)

local scale = 1

function BallVisual.SetScale(newScale: number)
	scale = newScale
end

function BallVisual.Diameter(): number
	return BallVisual.BASE_DIAMETER * scale
end

function BallVisual.Create(at: Vector3, withTrail: boolean): Part
	local ball = Instance.new("Part")
	ball.Name = "LocalBall"
	ball.Shape = Enum.PartType.Ball
	local diameter = BallVisual.Diameter()
	ball.Size = Vector3.one * diameter
	ball.Color = BallVisual.COLOR
	ball.Material = Enum.Material.SmoothPlastic
	ball.Anchored = true
	ball.CanCollide = false
	ball.CanQuery = false
	ball.CanTouch = false
	ball.CastShadow = true
	ball.CustomPhysicalProperties = PhysicalProperties.new(0.3, 0.5, 0.75, 1, 1)
	ball.CFrame = CFrame.new(at)

	if withTrail then
		local top = Instance.new("Attachment")
		top.Position = Vector3.new(0, diameter * 0.4, 0)
		top.Parent = ball
		local bottom = Instance.new("Attachment")
		bottom.Position = Vector3.new(0, -diameter * 0.4, 0)
		bottom.Parent = ball
		local trail = Instance.new("Trail")
		trail.Attachment0 = top
		trail.Attachment1 = bottom
		trail.Lifetime = 0.35
		trail.FaceCamera = true
		trail.LightEmission = 0.6
		trail.Color = ColorSequence.new(Color3.new(1, 1, 1), BallVisual.COLOR)
		trail.Transparency = NumberSequence.new(0.2, 1)
		trail.Parent = ball
	end

	ball.Parent = workspace
	return ball
end

return BallVisual
