--!strict
-- Plays a shot explosion (shared Config/Cosmetics) at a point, on this
-- client: a one-off particle burst that cleans itself up.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Cosmetics = require(ReplicatedStorage.Shared.Config.Cosmetics)

local LIFETIME = 1.4 -- seconds a particle lives (at most)

local ShotExplosion = {}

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

function ShotExplosion.Play(position: Vector3, explosionId: string?)
	local look = Cosmetics.Resolve("Explosion", explosionId).Explosion
	if look == nil then
		return -- "None"
	end

	local anchor = Instance.new("Part")
	anchor.Name = "ShotExplosion"
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.one * 0.2
	anchor.Position = position
	anchor.Parent = workspace

	local emitter = Instance.new("ParticleEmitter")
	emitter.Enabled = false
	emitter.Texture = look.Texture
	emitter.Color = sequence(look.Colors)
	emitter.LightEmission = if look.Light then 1 else 0
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, look.Size),
		NumberSequenceKeypoint.new(1, look.Size * 0.3),
	})
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.7, 0.2),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Lifetime = NumberRange.new(LIFETIME * 0.5, LIFETIME)
	emitter.Speed = NumberRange.new(look.Speed * 0.5, look.Speed)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Acceleration = Vector3.new(0, -12, 0)
	emitter.Drag = 2
	emitter.RotSpeed = NumberRange.new(-180, 180)
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.Parent = anchor
	emitter:Emit(look.Count)

	if look.Light then
		local light = Instance.new("PointLight")
		light.Color = look.Colors[1]
		light.Range = 14
		light.Brightness = 3
		light.Parent = anchor
		task.delay(0.35, function()
			light:Destroy()
		end)
	end

	Debris:AddItem(anchor, LIFETIME + 0.5)
end

return ShotExplosion
