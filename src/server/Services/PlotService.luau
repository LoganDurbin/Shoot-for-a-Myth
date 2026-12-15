--!strict
-- Plots: one assigned to each player when their data loads, freed when they
-- leave. Owners place units from their inventory onto slots and pick them up
-- again; placed units earn income worked out from saved timestamps (shared
-- Income), which the owner collects by stepping on the plot's collect pad.
--
-- Placements are saved by slot key, so a player's layout follows them to
-- whichever plot they get in the next server.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local DataService = require(ServerScriptService.Services.DataService)
local Net = require(ServerScriptService.Services.Net)
local PlotMap = require(ServerScriptService.Util.PlotMap)

local Shared = ReplicatedStorage.Shared
local Income = require(Shared.Income)
local Mutations = require(Shared.Config.Mutations)
local Rarities = require(Shared.Config.Rarities)
local Units = require(Shared.Config.Units)

type Plot = PlotMap.Plot
type Data = DataService.Data

local REMOTE_LIMIT = { Capacity = 8, RefillPerSecond = 4 }
local COLLECT_COOLDOWN = 1.5
local PAD_REFRESH = 1
local EMPTY_SIGN = "EMPTY PLOT"
local PAD_IDLE = "COLLECT"

local PlotService = {}

local plots: { Plot } = {}
local plotOf: { [Player]: Plot } = {}
local ownerOf: { [Plot]: Player } = {}
local latestData: { [Player]: Data } = {} -- live data from OnChanged; read only
local unitModels: { [BasePart]: { Model: Model, Uid: string } } = {}
local lastCollect: { [Player]: number } = {}
local inventoryUpdate: RemoteEvent
local collected: RemoteEvent

local function formatCash(amount: number): string
	local text = tostring(math.floor(amount))
	local formatted = text:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return "$" .. formatted:gsub("^,", "")
end

-- What the client needs to show the inventory and the plot's income.
local function inventoryPayload(data: Data): { [string]: any }
	local units = {}
	for uid, unit in data.Units do
		units[uid] = { Id = unit.Id, Mutation = unit.Mutation }
	end
	return {
		Units = units,
		Placed = table.clone(data.Placed),
		IncomeBanked = data.IncomeBanked,
		IncomeSince = data.IncomeSince,
		ServerTime = os.time(),
	}
end

-- Moves income accrued so far into the bank, so the rate can change.
local function bankIncome(data: Data, now: number)
	data.IncomeBanked = Income.Pending(data, now)
	data.IncomeSince = now
end

local function slotPrompt(slot: BasePart): ProximityPrompt?
	return slot:FindFirstChild("SlotPrompt") :: ProximityPrompt?
end

local function buildUnitModel(slot: BasePart, unit: { Id: string, Mutation: string }): Model
	local info = Units.ById[unit.Id]
	local rarity = Rarities.Info[info.Rarity]
	local mutation = (Mutations.Info :: any)[unit.Mutation] or Mutations.Info.None

	-- Placeholder look until unit art exists: a block in the rarity colour,
	-- with a glowing cap in the mutation colour when mutated.
	local model = Instance.new("Model")
	model.Name = "PlacedUnit"
	local base = slot.Position + Vector3.yAxis * (slot.Size.Y / 2)
	local body = Instance.new("Part")
	body.Name = "Body"
	body.Anchored = true
	body.Size = Vector3.new(2.6, 3, 2.6)
	body.Color = rarity.Color
	body.Material = Enum.Material.SmoothPlastic
	body.CFrame = CFrame.new(base + Vector3.yAxis * 1.5) * slot.CFrame.Rotation
	body.Parent = model
	if unit.Mutation ~= "None" then
		local cap = Instance.new("Part")
		cap.Name = "MutationCap"
		cap.Anchored = true
		cap.CanCollide = false
		cap.Size = Vector3.new(2.8, 0.4, 2.8)
		cap.Color = mutation.Color
		cap.Material = Enum.Material.Neon
		cap.CFrame = body.CFrame * CFrame.new(0, 1.7, 0)
		cap.Parent = model
	end
	model.PrimaryPart = body

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "Info"
	billboard.Adornee = body
	billboard.Size = UDim2.fromOffset(170, 62)
	billboard.StudsOffset = Vector3.new(0, 3.4, 0)
	billboard.MaxDistance = 70
	billboard.Parent = model
	local lines = {
		{ Text = info.Name, Color = Color3.new(1, 1, 1), Size = 20 },
		{
			Text = if unit.Mutation == "None" then rarity.Name else `{mutation.Name} {rarity.Name}`,
			Color = if unit.Mutation == "None" then rarity.Color else mutation.Color,
			Size = 15,
		},
		{ Text = `{formatCash(Income.UnitRate(unit))}/s`, Color = Color3.fromRGB(120, 230, 120), Size = 15 },
	}
	for i, line in lines do
		local text = Instance.new("TextLabel")
		text.BackgroundTransparency = 1
		text.Size = UDim2.fromScale(1, 1 / #lines)
		text.Position = UDim2.fromScale(0, (i - 1) / #lines)
		text.Font = Enum.Font.GothamBold
		text.Text = line.Text
		text.TextColor3 = line.Color
		text.TextSize = line.Size
		text.TextStrokeTransparency = 0.4
		text.Parent = billboard
	end
	return model
end

local function clearSlot(slot: BasePart)
	local existing = unitModels[slot]
	if existing then
		existing.Model:Destroy()
		unitModels[slot] = nil
	end
	slot:SetAttribute("Occupied", false)
	local prompt = slotPrompt(slot)
	if prompt then
		prompt.ActionText = "Place unit"
		prompt.ObjectText = "Empty slot"
	end
end

-- Makes the plot's unit models match the owner's saved placements.
local function syncPlot(plot: Plot, data: Data?)
	for key, slot in plot.Slots do
		local uid = data and data.Placed[key]
		local unit = uid and data and data.Units[uid]
		if unit == nil or Units.ById[unit.Id] == nil then
			clearSlot(slot)
			continue
		end
		local existing = unitModels[slot]
		if existing and existing.Uid == uid then
			continue
		end
		clearSlot(slot)
		local model = buildUnitModel(slot, unit)
		model.Parent = plot.Model
		unitModels[slot] = { Model = model, Uid = uid :: string }
		slot:SetAttribute("Occupied", true)
		local prompt = slotPrompt(slot)
		if prompt then
			prompt.ActionText = "Pick up"
			prompt.ObjectText = Units.ById[unit.Id].Name
		end
	end
end

local function assignPlot(player: Player): Plot?
	for _, plot in plots do
		if ownerOf[plot] == nil then
			ownerOf[plot] = player
			plotOf[player] = plot
			player:SetAttribute("PlotIndex", plot.Index)
			if plot.SignLabel then
				plot.SignLabel.Text = `{player.DisplayName:upper()}'S PLOT`
			end
			return plot
		end
	end
	warn(`[PlotService] No free plot for {player.UserId}; is MaxPlayers above the plot count?`)
	return nil
end

local function releasePlot(player: Player)
	local plot = plotOf[player]
	if plot == nil then
		return
	end
	plotOf[player] = nil
	ownerOf[plot] = nil
	syncPlot(plot, nil)
	if plot.SignLabel then
		plot.SignLabel.Text = EMPTY_SIGN
	end
	if plot.PadLabel then
		plot.PadLabel.Text = PAD_IDLE
	end
end

local function onDataChanged(player: Player, data: Data)
	if player.Parent ~= Players then
		return
	end
	latestData[player] = data
	local plot = plotOf[player] or assignPlot(player)
	if plot then
		syncPlot(plot, data)
	end
	inventoryUpdate:FireClient(player, inventoryPayload(data))
end

local function placeUnit(player: Player, slotKey: unknown, uid: unknown)
	if type(slotKey) ~= "string" or type(uid) ~= "string" or #slotKey > 8 or #uid > 16 then
		return { Ok = false, Reason = "BadRequest" }
	end
	local plot = plotOf[player]
	if plot == nil or plot.Slots[slotKey] == nil then
		return { Ok = false, Reason = "NoSuchSlot" }
	end
	local reason: string? = nil
	local ok = DataService.Mutate(player, function(data)
		if data.Units[uid] == nil then
			reason = "NotOwned"
			return
		end
		if data.Placed[slotKey] ~= nil then
			reason = "SlotTaken"
			return
		end
		for _, placedUid in data.Placed do
			if placedUid == uid then
				reason = "AlreadyPlaced"
				return
			end
		end
		bankIncome(data, os.time())
		data.Placed[slotKey] = uid
	end)
	if reason then
		return { Ok = false, Reason = reason }
	end
	return { Ok = ok }
end

local function pickUpUnit(player: Player, slotKey: unknown)
	if type(slotKey) ~= "string" or #slotKey > 8 then
		return { Ok = false, Reason = "BadRequest" }
	end
	local plot = plotOf[player]
	if plot == nil or plot.Slots[slotKey] == nil then
		return { Ok = false, Reason = "NoSuchSlot" }
	end
	local reason: string? = nil
	local ok = DataService.Mutate(player, function(data)
		if data.Placed[slotKey] == nil then
			reason = "SlotEmpty"
			return
		end
		bankIncome(data, os.time())
		data.Placed[slotKey] = nil
	end)
	if reason then
		return { Ok = false, Reason = reason }
	end
	return { Ok = ok }
end

local function getInventory(player: Player)
	local data = latestData[player]
	return if data then inventoryPayload(data) else nil
end

local function collect(player: Player)
	local now = os.clock()
	if now - (lastCollect[player] or 0) < COLLECT_COOLDOWN then
		return
	end
	lastCollect[player] = now
	local amount = 0
	DataService.Mutate(player, function(data)
		local pending = Income.Pending(data, os.time())
		amount = math.floor(pending)
		if amount <= 0 then
			return
		end
		data.Cash += amount
		data.IncomeBanked = pending - amount
		data.IncomeSince = os.time()
	end)
	if amount > 0 then
		collected:FireClient(player, amount)
	end
end

local function setUpPlot(plot: Plot)
	for key, slot in plot.Slots do
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "SlotPrompt"
		prompt.ActionText = "Place unit"
		prompt.ObjectText = "Empty slot"
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 9
		prompt.RequiresLineOfSight = false
		prompt:SetAttribute("SlotKey", key)
		prompt:SetAttribute("PlotIndex", plot.Index)
		prompt.Parent = slot
		slot:SetAttribute("Occupied", false)
	end
	if plot.SignLabel then
		plot.SignLabel.Text = EMPTY_SIGN
	end
	local pad = plot.CollectPad
	if pad then
		pad.Touched:Connect(function(hit)
			local character = hit:FindFirstAncestorOfClass("Model")
			local player = character and Players:GetPlayerFromCharacter(character)
			if player and plotOf[player] == plot then
				collect(player)
			end
		end)
	end
end

-- Shows each owned plot's uncollected income on its pad.
local function refreshPads()
	local now = os.time()
	for plot, owner in ownerOf do
		local data = latestData[owner]
		if plot.PadLabel and data then
			plot.PadLabel.Text = `{PAD_IDLE}\n{formatCash(Income.Pending(data, now))}`
		end
	end
end

function PlotService.Start()
	plots = PlotMap.All()
	for _, plot in plots do
		setUpPlot(plot)
	end

	inventoryUpdate = Net.ServerToClient("Inventory_Update")
	collected = Net.ServerToClient("Plot_Collected")
	Net.HandleFunction("Plot_Place", REMOTE_LIMIT, placeUnit)
	Net.HandleFunction("Plot_PickUp", REMOTE_LIMIT, pickUpUnit)
	Net.HandleFunction("Inventory_Get", REMOTE_LIMIT, getInventory)

	DataService.OnChanged(onDataChanged)
	Players.PlayerRemoving:Connect(function(player)
		releasePlot(player)
		latestData[player] = nil
		lastCollect[player] = nil
	end)

	task.spawn(function()
		while true do
			task.wait(PAD_REFRESH)
			refreshPads()
		end
	end)
end

return PlotService
