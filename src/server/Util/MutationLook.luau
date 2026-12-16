--!strict
-- Restyles a unit's art model for its mutation: Gold turns it to polished
-- gold, Diamond to clear crystal, Rainbow to bands of colour by height.
-- Every mutation adds sparkles and a soft light in its colour. Eyes and light
-- holders are left alone so faces still read.
--
-- Textured models (free or imported art with a painted SurfaceAppearance) would
-- hide the mutation colour, so a mutated copy drops the painted texture. If the
-- model has a `MutationSurfaces` folder, the part gets the SurfaceAppearance of
-- the same name from it instead: the same normal and roughness maps without the
-- colour map, so the sculpted detail stays under the gold, crystal or rainbow.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Mutations = require(ReplicatedStorage.Shared.Config.Mutations)

local MutationLook = {}

local KEEP = { Eye = true, Pupil = true, Glint = true, LightSource = true }
local GOLD = Color3.fromRGB(255, 200, 60)
local DIAMOND = Color3.fromRGB(190, 240, 255)
local SPARKLES = "rbxasset://textures/particles/sparkles_main.dds"

local function stripTexture(part: BasePart, surfaces: Instance?)
	local painted = part:FindFirstChildOfClass("SurfaceAppearance")
	if painted then
		painted:Destroy()
		local detail = surfaces and surfaces:FindFirstChild(part.Name)
		if detail and detail:IsA("SurfaceAppearance") then
			detail:Clone().Parent = part
		end
	end
	if part:IsA("MeshPart") and part.TextureID ~= "" then
		part.TextureID = ""
	end
end

local function restyle(part: BasePart, mutation: string, height: number, bottom: number, surfaces: Instance?)
	stripTexture(part, surfaces)
	if mutation == "Gold" then
		part.Color = part.Color:Lerp(GOLD, 0.8)
		part.Material = Enum.Material.Metal
		part.Reflectance = 0.15
	elseif mutation == "Diamond" then
		part.Color = part.Color:Lerp(DIAMOND, 0.75)
		part.Material = Enum.Material.Glass
		part.Transparency = math.max(part.Transparency, 0.1)
		part.Reflectance = 0.25
	elseif mutation == "Rainbow" then
		local t = if height > 0 then (part.Position.Y - bottom) / height else 0
		part.Color = Color3.fromHSV((t * 0.85) % 1, 0.75, 1)
		part.Material = Enum.Material.SmoothPlastic
	end
end

-- Applies the look to `model` in place. Does nothing for "None" or an
-- unknown mutation.
function MutationLook.Apply(model: Model, mutation: string)
	local info = (Mutations.Info :: any)[mutation]
	if mutation == "None" or info == nil then
		return
	end
	local boxCFrame, size = model:GetBoundingBox()
	local bottom = boxCFrame.Position.Y - size.Y / 2
	local largest: BasePart? = nil
	local surfaces = model:FindFirstChild("MutationSurfaces")
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part.Transparency < 1 and not KEEP[part.Name] then
			restyle(part, mutation, size.Y, bottom, surfaces)
			if largest == nil or part.Size.Magnitude > largest.Size.Magnitude then
				largest = part
			end
		end
	end
	if largest then
		local emitter = Instance.new("ParticleEmitter")
		emitter.Name = "MutationSparkles"
		emitter.Texture = SPARKLES
		emitter.Color = ColorSequence.new(info.Color)
		emitter.LightEmission = 1
		emitter.Size = NumberSequence.new(0.4, 0)
		emitter.Lifetime = NumberRange.new(0.8, 1.4)
		emitter.Rate = 6
		emitter.Speed = NumberRange.new(0.5, 1.5)
		emitter.SpreadAngle = Vector2.new(180, 180)
		emitter.Parent = largest
		local light = Instance.new("PointLight")
		light.Name = "MutationLight"
		light.Color = info.Color
		light.Range = 8
		light.Brightness = 1
		light.Parent = largest
	end
end

return MutationLook
