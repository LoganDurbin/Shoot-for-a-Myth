--!strict
-- Marks a unit's art model with its mutation without changing the art: a soft
-- haze in the mutation's colour drifting up around it, a few sparkles and a
-- gentle light (Rainbow cycles through the hues). The model keeps its own
-- colours, materials and textures; the locker nameplate names the mutation.
--
-- Everything is added under an invisible `MutationAura` part the size of the
-- model's bounding box, so fitting the model to its spot (Model:ScaleTo) keeps
-- the effect in proportion and the box doesn't grow.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Mutations = require(ReplicatedStorage.Shared.Config.Mutations)

local MutationLook = {}

local HAZE = "rbxasset://textures/particles/smoke_main.dds"
local SPARKLES = "rbxasset://textures/particles/sparkles_main.dds"

local function tint(mutation: string, colour: Color3): ColorSequence
	if mutation == "Rainbow" then
		local keys = {}
		for i = 0, 6 do
			table.insert(keys, ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i / 6 * 0.85, 0.7, 1)))
		end
		return ColorSequence.new(keys)
	end
	return ColorSequence.new(colour)
end

-- Adds the aura to `model` in place. Does nothing for "None" or an unknown
-- mutation.
function MutationLook.Apply(model: Model, mutation: string)
	local info = (Mutations.Info :: any)[mutation]
	if mutation == "None" or info == nil then
		return
	end
	local boxCFrame, size = model:GetBoundingBox()
	local height = size.Y
	local colours = tint(mutation, info.Color)

	local aura = Instance.new("Part")
	aura.Name = "MutationAura"
	aura.Transparency = 1
	aura.Anchored = true
	aura.CanCollide = false
	aura.CanTouch = false
	aura.CanQuery = false
	aura.CastShadow = false
	aura.Size = size
	aura.CFrame = boxCFrame

	-- The haze: large, faint, glowing puffs rising slowly round the body.
	local haze = Instance.new("ParticleEmitter")
	haze.Name = "MutationHaze"
	haze.Texture = HAZE
	haze.Color = colours
	haze.LightEmission = 1
	haze.LightInfluence = 0
	haze.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.25, 0.55),
		NumberSequenceKeypoint.new(1, 1),
	})
	haze.Size = NumberSequence.new(height * 0.3, height * 0.5)
	haze.Lifetime = NumberRange.new(1.8, 2.6)
	haze.Rate = 9
	haze.Speed = NumberRange.new(height * 0.05, height * 0.12)
	haze.EmissionDirection = Enum.NormalId.Top
	haze.Shape = Enum.ParticleEmitterShape.Box
	haze.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	haze.Rotation = NumberRange.new(0, 360)
	haze.RotSpeed = NumberRange.new(-20, 20)
	haze.Parent = aura

	local sparkles = Instance.new("ParticleEmitter")
	sparkles.Name = "MutationSparkles"
	sparkles.Texture = SPARKLES
	sparkles.Color = colours
	sparkles.LightEmission = 1
	sparkles.Size = NumberSequence.new(height * 0.09, 0)
	sparkles.Lifetime = NumberRange.new(0.8, 1.4)
	sparkles.Rate = 8
	sparkles.Speed = NumberRange.new(height * 0.05, height * 0.15)
	sparkles.SpreadAngle = Vector2.new(180, 180)
	sparkles.Shape = Enum.ParticleEmitterShape.Box
	sparkles.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	sparkles.Parent = aura

	local light = Instance.new("PointLight")
	light.Name = "MutationLight"
	light.Color = info.Color
	light.Range = math.max(size.X, size.Y, size.Z) * 1.2
	light.Brightness = 0.8
	light.Parent = aura

	aura.Parent = model
end

return MutationLook
