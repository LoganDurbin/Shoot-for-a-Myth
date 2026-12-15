--!strict
-- The local player's upgrade levels, rebirths, stage reached, passes, boosts and Index, as
-- the server last sent them (Upgrades_Update, Store_Update, Index_Update),
-- for menus that show numbers
-- that depend on them (shared Perks). OnLuckChanged also fires when a boost
-- or a server-wide event starts or runs out, so shown odds always match what the server will use.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Events = require(ReplicatedStorage.Shared.Events)
local Perks = require(ReplicatedStorage.Shared.Perks)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local PerkState = {}

local state: Perks.State = {}
local listeners: { (rarityLuck: number, mutationLuck: number) -> () } = {}
local changeListeners: { () -> () } = {}
local lastRarity, lastMutation = 1, 1
local expiryTimer: thread? = nil

local function now(): number
	return workspace:GetServerTimeNow()
end

function PerkState.Get(): Perks.State
	return state
end

function PerkState.Luck(): (number, number)
	return Perks.Luck(state, now())
end

local function notify(force: boolean?)
	local rarity, mutation = PerkState.Luck()
	if force or rarity ~= lastRarity or mutation ~= lastMutation then
		lastRarity, lastMutation = rarity, mutation
		for _, listener in listeners do
			task.spawn(listener, rarity, mutation)
		end
	end
end

-- Re-check when the next boost window starts or ends.
local function scheduleExpiry()
	if expiryTimer then
		task.cancel(expiryTimer)
		expiryTimer = nil
	end
	local robux = state.Robux
	local soonest = math.huge
	local current = now()
	for _, window in if robux then robux.Boosts else {} do
		for _, edge in { window.Start, window.End } do
			if edge > current and edge < soonest then
				soonest = edge
			end
		end
	end
	-- Event edges change luck too.
	local active = Events.Active(current)
	local eventEdge = if active then active.End else Events.Next(current).Start
	soonest = math.min(soonest, eventEdge)
	if soonest < math.huge then
		expiryTimer = task.delay(soonest - current + 0.25, function()
			expiryTimer = nil
			notify()
			scheduleExpiry()
		end)
	end
end

-- Calls `listener(rarityLuck, mutationLuck)` now and whenever they change.
function PerkState.OnLuckChanged(listener: (rarityLuck: number, mutationLuck: number) -> ())
	table.insert(listeners, listener)
	task.spawn(listener, PerkState.Luck())
end

-- Calls `listener()` whenever the passes or boosts change (and once now).
function PerkState.OnChanged(listener: () -> ())
	table.insert(changeListeners, listener)
	task.spawn(listener)
end

function PerkState.Start()
	local function applyUpgrades(payload: any)
		if type(payload) == "table" and type(payload.Levels) == "table" then
			state = table.clone(state)
			state.Upgrades = payload.Levels
			state.Rebirths = if type(payload.Rebirths) == "number" then payload.Rebirths else 0
			state.StageReached = if type(payload.StageReached) == "number" then payload.StageReached else 1
			notify()
		end
	end
	local function applyStore(payload: any)
		if type(payload) == "table" and type(payload.Passes) == "table" and type(payload.Boosts) == "table" then
			state = table.clone(state)
			state.Robux = { Passes = payload.Passes, Boosts = payload.Boosts }
			notify()
			scheduleExpiry()
			for _, listener in changeListeners do
				task.spawn(listener)
			end
		end
	end
	local function applyIndex(payload: any)
		if type(payload) == "table" and type(payload.Found) == "table" then
			state = table.clone(state)
			state.Index = payload.Found
			notify()
		end
	end
	scheduleExpiry()
	Remotes.Event("Upgrades_Update").OnClientEvent:Connect(applyUpgrades)
	Remotes.Event("Index_Update").OnClientEvent:Connect(applyIndex)
	task.spawn(function()
		applyIndex(Remotes.Function("Index_Get"):InvokeServer())
	end)
	Remotes.Event("Store_Update").OnClientEvent:Connect(applyStore)
	task.spawn(function()
		applyUpgrades(Remotes.Function("Upgrades_Get"):InvokeServer())
	end)
	task.spawn(function()
		applyStore(Remotes.Function("Store_Get"):InvokeServer())
	end)
end

return PerkState
