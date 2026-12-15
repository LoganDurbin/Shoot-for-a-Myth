--!strict
-- Finds plot parts in the Studio-built map. Plots are found by the Plot tag;
-- parts inside a plot by name (CollectPad, OwnerSign), slots by their
-- SlotIndex attribute under Floors.Floor<N>, and each slot's locker by the
-- FloorIndex and SlotIndex attributes on the models under Lockers.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapTags = require(ReplicatedStorage.Shared.MapTags)

export type Nameplate = {
	Part: BasePart,
	Title: TextLabel,
	Detail: TextLabel,
}

export type Plot = {
	Index: number,
	Model: Model,
	Center: Vector3, -- centre of the plot's Base
	Slots: { [string]: BasePart }, -- slot key "<floor>-<slot>" to slot part
	Nameplates: { [string]: Nameplate }, -- slot key to its locker's nameplate
	CollectPad: BasePart?,
	SignLabel: TextLabel?,
	PadLabel: TextLabel?,
	-- Where the owner spawns: just inside the entrance arch, facing into the
	-- room. Nil if the plot has no ArchLeft / ArchRight.
	Spawn: CFrame?,
}

local SPAWN_INSIDE = 4 -- studs past the arch, into the room
local SPAWN_HEIGHT = 3 -- root part above the floor

local PlotMap = {}

function PlotMap.SlotKey(floor: number, slot: number): string
	return `{floor}-{slot}`
end

local function label(part: Instance?): TextLabel?
	local gui = part and part:FindFirstChildOfClass("SurfaceGui")
	return gui and gui:FindFirstChildOfClass("TextLabel")
end

local function readPlot(model: Model): Plot?
	local index = model:GetAttribute("PlotIndex")
	if type(index) ~= "number" then
		warn(`[PlotMap] {model:GetFullName()} has no PlotIndex`)
		return nil
	end
	local slots = {}
	local floors = model:FindFirstChild("Floors")
	for _, floor in if floors then floors:GetChildren() else {} do
		local floorIndex = floor:GetAttribute("FloorIndex")
		local slotFolder = floor:FindFirstChild("Slots")
		if type(floorIndex) == "number" and slotFolder then
			for _, slot in slotFolder:GetChildren() do
				local slotIndex = slot:GetAttribute("SlotIndex")
				if slot:IsA("BasePart") and type(slotIndex) == "number" then
					slots[PlotMap.SlotKey(floorIndex, slotIndex)] = slot
				end
			end
		end
	end
	local nameplates = {}
	local lockers = model:FindFirstChild("Lockers")
	for _, locker in if lockers then lockers:GetChildren() else {} do
		local floorIndex, slotIndex = locker:GetAttribute("FloorIndex"), locker:GetAttribute("SlotIndex")
		local part = locker:FindFirstChild("Nameplate")
		local gui = part and part:FindFirstChild("Plate")
		local title = gui and gui:FindFirstChild("Title")
		local detail = gui and gui:FindFirstChild("Detail")
		if
			type(floorIndex) == "number"
			and type(slotIndex) == "number"
			and part
			and part:IsA("BasePart")
			and title
			and title:IsA("TextLabel")
			and detail
			and detail:IsA("TextLabel")
		then
			nameplates[PlotMap.SlotKey(floorIndex, slotIndex)] = { Part = part, Title = title, Detail = detail }
		end
	end
	local pad = model:FindFirstChild("CollectPad")
	local base = model:FindFirstChild("Base")
	local center = if base and base:IsA("BasePart") then base.Position else model:GetPivot().Position
	local spawn: CFrame? = nil
	local archLeft, archRight = model:FindFirstChild("ArchLeft"), model:FindFirstChild("ArchRight")
	if
		archLeft
		and archLeft:IsA("BasePart")
		and archRight
		and archRight:IsA("BasePart")
		and base
		and base:IsA("BasePart")
	then
		local gate = (archLeft.Position + archRight.Position) / 2
		local inward = Vector3.new(center.X - gate.X, 0, center.Z - gate.Z).Unit
		local floorY = base.Position.Y + base.Size.Y / 2
		local at = Vector3.new(gate.X, floorY + SPAWN_HEIGHT, gate.Z) + inward * SPAWN_INSIDE
		spawn = CFrame.lookAt(at, at + inward)
	end
	return {
		Index = index,
		Model = model,
		Center = center,
		Slots = slots,
		Nameplates = nameplates,
		CollectPad = if pad and pad:IsA("BasePart") then pad else nil,
		SignLabel = label(model:FindFirstChild("OwnerSign")),
		PadLabel = label(pad),
		Spawn = spawn,
	}
end

-- Direction from a slot out into the room, away from its locker: the slot's
-- FacingX / FacingZ attributes, or else away from the axis on which the slot
-- is furthest from the centre.
function PlotMap.SlotFacing(plot: Plot, slot: BasePart): Vector3
	local x, z = slot:GetAttribute("FacingX"), slot:GetAttribute("FacingZ")
	if type(x) == "number" and type(z) == "number" and (x ~= 0 or z ~= 0) then
		return Vector3.new(x, 0, z).Unit
	end
	local offset = slot.Position - plot.Center
	if math.abs(offset.X) > math.abs(offset.Z) then
		return Vector3.new(-math.sign(offset.X), 0, 0)
	end
	return Vector3.new(0, 0, -math.sign(offset.Z))
end

-- Every tagged plot, ordered by PlotIndex.
function PlotMap.All(): { Plot }
	local plots = {}
	for _, model in CollectionService:GetTagged(MapTags.Plot) do
		if model:IsA("Model") then
			local plot = readPlot(model)
			if plot then
				table.insert(plots, plot)
			end
		end
	end
	table.sort(plots, function(a, b)
		return a.Index < b.Index
	end)
	return plots
end

return PlotMap
