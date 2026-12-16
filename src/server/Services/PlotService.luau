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
local ServerStorage = game:GetService("ServerStorage")

local DataService = require(ServerScriptService.Services.DataService)
local Net = require(ServerScriptService.Services.Net)
local MutationLook = require(ServerScriptService.Util.MutationLook)
local PlotMap = require(ServerScriptService.Util.PlotMap)

local Shared = ReplicatedStorage.Shared
local Income = require(Shared.Income)
local Mutations = require(Shared.Config.Mutations)
local Monetization = require(Shared.Config.Monetization)
local Perks = require(Shared.Perks)
local Rarities = require(Shared.Config.Rarities)
local Units = require(Shared.Config.Units)

type Plot = PlotMap.Plot
type Data = DataService.Data

local REMOTE_LIMIT = { Capacity = 8, RefillPerSecond = 4 }
local COLLECT_COOLDOWN = 1.5
local PAD_REFRESH = 1
local EMPTY_SIGN = "EMPTY PLOT"
-- Every unit is scaled to fit this box on its spot (across the spot, height,
-- out from the locker), times its rarity's DisplayScale. Spots are 8 apart;
-- there is more room out into the floor, so long units can be deeper.
local SPOT_BUDGET = Vector3.new(6.5, 9, 10) -- height keeps the nameplate above the locker in view
local PLACEHOLDER_SIZE = Vector3.new(4, 6, 4)
local UNIT_ART_FOLDER = "UnitModels" -- ServerStorage.UnitModels.<unit Id>
local PAD_IDLE = "COLLECT"
local PLATE_EMPTY = Color3.fromRGB(235, 235, 240)
local PLATE_FILLED = Color3.fromRGB(26, 28, 36)
local PLATE_EMPTY_TEXT = Color3.fromRGB(30, 32, 40)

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
		Upgrades = table.clone(data.Upgrades),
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

-- Placeholder look until a unit has art: a block in the rarity colour, with
-- a glowing cap in the mutation colour when mutated. Pivot at its feet.
local function placeholderModel(unit: { Id: string, Mutation: string }): Model
	local info = Units.ById[unit.Id]
	local rarity = Rarities.Info[info.Rarity]
	local mutation = (Mutations.Info :: any)[unit.Mutation]
	local model = Instance.new("Model")
	local body = Instance.new("Part")
	body.Name = "Body"
	body.Anchored = true
	body.Size = PLACEHOLDER_SIZE
	body.Color = rarity.Color
	body.Material = Enum.Material.SmoothPlastic
	body.CFrame = CFrame.new(0, PLACEHOLDER_SIZE.Y / 2, 0)
	body.Parent = model
	if unit.Mutation ~= "None" and mutation then
		local cap = Instance.new("Part")
		cap.Name = "MutationCap"
		cap.Anchored = true
		cap.CanCollide = false
		cap.Size = Vector3.new(PLACEHOLDER_SIZE.X + 0.2, 0.4, PLACEHOLDER_SIZE.Z + 0.2)
		cap.Color = mutation.Color
		cap.Material = Enum.Material.Neon
		cap.CFrame = CFrame.new(0, PLACEHOLDER_SIZE.Y + 0.2, 0)
		cap.Parent = model
	end
	-- No PrimaryPart, so the pivot stays at the feet rather than the body.
	model.WorldPivot = CFrame.new()
	return model
end

-- The unit's art from ServerStorage.UnitModels.<Id>, if it exists.
-- Art convention: the model's pivot is at its feet, and it faces along the
-- pivot's LookVector.
local function artModel(unitId: string): Model?
	local folder = ServerStorage:FindFirstChild(UNIT_ART_FOLDER)
	local art = folder and folder:FindFirstChild(unitId)
	if art and art:IsA("Model") then
		local model = art:Clone()
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") then
				part.Anchored = true
			end
		end
		return model
	end
	return nil
end

-- Scales a model, keeping its proportions, so it fills its share of the
-- spot's size budget whatever size it was built at.
local function fitToSpot(model: Model, share: number)
	local size = model:GetExtentsSize()
	if size.X <= 0 or size.Y <= 0 or size.Z <= 0 then
		return
	end
	local budget = SPOT_BUDGET * share
	local factor = math.min(budget.X / size.X, budget.Y / size.Y, budget.Z / size.Z)
	model:ScaleTo(model:GetScale() * factor)
end

local function buildUnitModel(plot: Plot, slot: BasePart, unit: { Id: string, Mutation: string }): Model
	local info = Units.ById[unit.Id]
	local art = artModel(unit.Id)
	if art then
		MutationLook.Apply(art, unit.Mutation)
	end
	local model = art or placeholderModel(unit)
	model.Name = "PlacedUnit"
	model:PivotTo(CFrame.new())
	fitToSpot(model, Rarities.Info[info.Rarity].DisplayScale)
	-- Stand on the spot in front of the locker, facing into the room.
	local feet = slot.Position + Vector3.yAxis * (slot.Size.Y / 2)
	model:PivotTo(CFrame.lookAt(feet, feet + PlotMap.SlotFacing(plot, slot)))
	return model
end

-- The locker nameplate shows the slot number when empty, and the unit's
-- name, rarity and income when filled.
-- The nameplate labels' dark outline (a UIStroke, if the label has one) is
-- shown only on the dark filled plate; the empty plate is light with dark text.
local function setOutlines(plate: PlotMap.Nameplate, shown: boolean)
	for _, text in { plate.Title, plate.Detail } do
		local outline = text:FindFirstChildOfClass("UIStroke")
		if outline then
			outline.Enabled = shown
		end
	end
end

local function setNameplate(plot: Plot, key: string, unit: { Id: string, Mutation: string }?)
	local plate = plot.Nameplates[key]
	if plate == nil then
		return
	end
	setOutlines(plate, unit ~= nil)
	if unit == nil then
		local _, slotIndex = string.match(key, "^(%d+)-(%d+)$")
		plate.Part.Color = PLATE_EMPTY
		plate.Title.Text = string.format("%02d", tonumber(slotIndex) or 0)
		plate.Title.TextColor3 = PLATE_EMPTY_TEXT
		plate.Detail.Text = ""
		return
	end
	local info = Units.ById[unit.Id]
	local rarity = Rarities.Info[info.Rarity]
	local mutation = (Mutations.Info :: any)[unit.Mutation]
	local mutated = unit.Mutation ~= "None" and mutation ~= nil
	local color = if mutated then mutation.Color else rarity.Color
	if color.R + color.G + color.B < 0.5 then
		color = Color3.fromRGB(230, 230, 235) -- keep very dark rarities readable on the dark plate
	end
	plate.Part.Color = PLATE_FILLED
	-- A mutation is named in the title, in its colour ("Gold Goblin"): the model
	-- itself only gains a subtle aura (MutationLook).
	plate.Title.Text = if mutated then `{mutation.Name} {info.Name}` else info.Name
	plate.Title.TextColor3 = if mutated then color else Color3.new(1, 1, 1)
	plate.Detail.Text = `{rarity.Name} · {formatCash(Income.UnitRate(unit))}/s`
	plate.Detail.TextColor3 = if mutated then Color3.new(1, 1, 1) else color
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
			setNameplate(plot, key, nil)
			continue
		end
		local existing = unitModels[slot]
		if existing and existing.Uid == uid then
			continue
		end
		clearSlot(slot)
		local model = buildUnitModel(plot, slot, unit)
		model.Parent = plot.Model
		unitModels[slot] = { Model = model, Uid = uid :: string }
		setNameplate(plot, key, unit)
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

-- Puts the player's character at their plot's entrance, facing in.
local function spawnAtPlot(player: Player, character: Model?)
	local plot = plotOf[player]
	if plot == nil or plot.Spawn == nil or character == nil then
		return
	end
	local root = character:WaitForChild("HumanoidRootPart", 5)
	if root and character.Parent and plotOf[player] == plot then
		character:PivotTo(plot.Spawn :: CFrame)
	end
end

local function onDataChanged(player: Player, data: Data)
	if player.Parent ~= Players then
		return
	end
	latestData[player] = data
	local plot = plotOf[player]
	if plot == nil then
		plot = assignPlot(player)
		if plot then
			-- First assignment: move them from the hub spawn to their plot.
			task.spawn(spawnAtPlot, player, player.Character)
		end
	end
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

-- Moves pending income into cash. `quiet` (Auto-Collect) skips the pad
-- cooldown and the toast.
local function collect(player: Player, quiet: boolean?)
	local now = os.clock()
	if not quiet then
		if now - (lastCollect[player] or 0) < COLLECT_COOLDOWN then
			return
		end
		lastCollect[player] = now
	end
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
		if not quiet then
			data.Stats.Collects += 1
		end
	end)
	if amount > 0 and not quiet then
		collected:FireClient(player, amount)
	end
end

-- Auto-Collect pass: income goes to cash every AUTO_COLLECT_SECONDS.
local function autoCollectLoop()
	while true do
		task.wait(Monetization.AUTO_COLLECT_SECONDS)
		for _, player in Players:GetPlayers() do
			local data = DataService.GetSnapshot(player)
			if data and Perks.HasPass(data, "AutoCollect") then
				collect(player, true)
			end
		end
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
	-- Every later spawn (respawns) is at the player's plot too.
	local function watchSpawns(player: Player)
		player.CharacterAdded:Connect(function(character)
			task.defer(spawnAtPlot, player, character)
		end)
	end
	Players.PlayerAdded:Connect(watchSpawns)
	for _, player in Players:GetPlayers() do
		watchSpawns(player)
	end
	task.spawn(autoCollectLoop)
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
