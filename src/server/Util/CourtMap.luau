--!strict
-- Server lookups into the Studio-built map, found by CollectionService tag.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapTags = require(ReplicatedStorage.Shared.MapTags)

local CourtMap = {}

local function first(tag: string): BasePart?
	local tagged = CollectionService:GetTagged(tag)
	local part = tagged[1]
	if part and part:IsA("BasePart") then
		return part
	end
	return nil
end

function CourtMap.SpotMarker(spotId: string): BasePart?
	for _, part in CollectionService:GetTagged(MapTags.ShotSpot) do
		if part:IsA("BasePart") and part:GetAttribute("SpotId") == spotId then
			return part
		end
	end
	return nil
end

function CourtMap.RimPosition(): Vector3?
	local rim = first(MapTags.RimCenter)
	return if rim then rim.Position else nil
end

-- Height of the root part's centre above the floor for this character.
local function rootHeight(character: Model): number
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if humanoid and root then
		return humanoid.HipHeight + root.Size.Y / 2
	end
	return 3
end

-- Standing on the spot marker, facing the rim.
function CourtMap.StandCFrame(spotId: string, character: Model): CFrame?
	local marker = CourtMap.SpotMarker(spotId)
	local rim = CourtMap.RimPosition()
	if marker == nil or rim == nil then
		return nil
	end
	local position = marker.Position + Vector3.new(0, rootHeight(character), 0)
	local facing = Vector3.new(rim.X, position.Y, rim.Z)
	return CFrame.lookAt(position, facing)
end

function CourtMap.ExitCFrame(character: Model): CFrame?
	local exit = first(MapTags.CourtExit)
	if exit == nil then
		return nil
	end
	return exit.CFrame + Vector3.new(0, rootHeight(character) - exit.Size.Y / 2, 0)
end

function CourtMap.ShootZones(): { BasePart }
	local zones = {}
	for _, part in CollectionService:GetTagged(MapTags.ShootZone) do
		if part:IsA("BasePart") then
			table.insert(zones, part)
		end
	end
	return zones
end

return CourtMap
