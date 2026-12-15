--!strict
-- Shows the Bigger Rim upgrade: scales the rim and net on this player's
-- screen only. Other players keep seeing the normal hoop, and the server
-- never reads the hoop's size (it judges makes from the meter and the
-- player's levels), so the change is purely visual.
--
-- The hoop streams as one model (ModelStreamingMode Atomic); the scale is
-- reapplied whenever its RimCenter streams in.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapTags = require(ReplicatedStorage.Shared.MapTags)

local DEFAULT_RIM_RADIUS = 1.4
local SCALED_PARTS = { "Rim", "Net" } -- children of the hoop scaled around the rim centre

local HoopVisual = {}

local scale = 1

local function rimCenter(): BasePart?
	local rim = CollectionService:GetTagged(MapTags.RimCenter)[1]
	return if rim and rim:IsA("BasePart") then rim else nil
end

local function apply(rim: BasePart)
	local hoop = rim.Parent
	if hoop == nil then
		return
	end
	for _, name in SCALED_PARTS do
		local model = hoop:FindFirstChild(name)
		if model and model:IsA("Model") and math.abs(model:GetScale() - scale) > 1e-4 then
			-- Scale about the rim centre, so the ring stays level and the net
			-- stays hung from it.
			model.WorldPivot = CFrame.new(rim.Position)
			model:ScaleTo(scale)
		end
	end
end

function HoopVisual.SetScale(newScale: number)
	scale = newScale
	local rim = rimCenter()
	if rim then
		apply(rim)
	end
end

-- The rim centre and its radius as this player sees it.
function HoopVisual.Rim(): (Vector3?, number)
	local rim = rimCenter()
	if rim == nil then
		return nil, DEFAULT_RIM_RADIUS * scale
	end
	local radius = rim:GetAttribute("RimRadius")
	local base = if type(radius) == "number" then radius else DEFAULT_RIM_RADIUS
	return rim.Position, base * scale
end

function HoopVisual.Start()
	CollectionService:GetInstanceAddedSignal(MapTags.RimCenter):Connect(function(rim)
		if rim:IsA("BasePart") then
			apply(rim)
		end
	end)
end

return HoopVisual
