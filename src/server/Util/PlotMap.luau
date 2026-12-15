--!strict
-- Finds plot parts in the Studio-built map. Plots are found by the Plot tag;
-- parts inside a plot by name (CollectPad, OwnerSign) and slots by their
-- SlotIndex attribute under Floors.Floor<N>.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapTags = require(ReplicatedStorage.Shared.MapTags)

export type Plot = {
	Index: number,
	Model: Model,
	Slots: { [string]: BasePart }, -- slot key "<floor>-<slot>" to slot part
	CollectPad: BasePart?,
	SignLabel: TextLabel?,
	PadLabel: TextLabel?,
}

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
	local pad = model:FindFirstChild("CollectPad")
	return {
		Index = index,
		Model = model,
		Slots = slots,
		CollectPad = if pad and pad:IsA("BasePart") then pad else nil,
		SignLabel = label(model:FindFirstChild("OwnerSign")),
		PadLabel = label(pad),
	}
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
