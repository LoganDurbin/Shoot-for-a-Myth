--!strict
-- Owns every player's ProfileStore session. All changes to saved data go
-- through DataService.Mutate so they are atomic: the mutator runs against a
-- copy, and the copy is committed only if the mutator finished without
-- erroring or yielding.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local ProfileStore = require(ServerScriptService.Vendor.ProfileStore)
local DataTemplate = require(ServerScriptService.Config.DataTemplate)

export type Data = DataTemplate.Data
type ChangedListener = (player: Player, data: Data) -> ()

-- Bump the store name only for a deliberate wipe; prefer migrations otherwise.
-- Studio playtests use their own store so test data never mixes with live data.
local STORE_NAME = if RunService:IsStudio() then "PlayerData_v1_Studio" else "PlayerData_v1"
-- "User_<UserId>" keys let Roblox's RTBF tooling match player data by pattern.
local KEY_PREFIX = "User_"

local DataService = {}

local store = ProfileStore.New(STORE_NAME, DataTemplate)
local profiles: { [Player]: any } = {}
local changedListeners: { ChangedListener } = {}
local started = false

local function deepCopy<T>(value: T): T
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for k, v in value :: any do
		copy[k] = deepCopy(v)
	end
	return copy :: any
end

local function notifyChanged(player: Player, data: Data)
	for _, listener in changedListeners do
		-- Deferred so listeners can never yield or error inside Mutate.
		task.defer(listener, player, data)
	end
end

local function onPlayerAdded(player: Player)
	local profile = store:StartSessionAsync(KEY_PREFIX .. player.UserId, {
		Cancel = function()
			return player.Parent ~= Players
		end,
	})

	if profile == nil then
		if player.Parent == Players then
			player:Kick("Your data could not be loaded. Please rejoin.")
		end
		return
	end

	profile:AddUserId(player.UserId)
	profile:Reconcile()

	profile.OnSessionEnd:Connect(function()
		profiles[player] = nil
		if player.Parent == Players then
			player:Kick("Your data session ended (you may have joined another server). Please rejoin.")
		end
	end)

	if player.Parent ~= Players then
		profile:EndSession()
		return
	end

	profiles[player] = profile
	notifyChanged(player, profile.Data)
end

local function onPlayerRemoving(player: Player)
	local profile = profiles[player]
	if profile then
		profile:EndSession()
	end
end

-- Applies `mutator` to the player's data atomically. Returns true if the
-- change was committed. The mutator must not yield; if it yields or errors,
-- the change is discarded and nothing is saved.
function DataService.Mutate(player: Player, mutator: (data: Data) -> ()): boolean
	local profile = profiles[player]
	if profile == nil or not profile:IsActive() then
		return false
	end

	local draft: Data = deepCopy(profile.Data)
	local thread = coroutine.create(mutator)
	local ok, err = coroutine.resume(thread, draft)

	if not ok then
		warn(`[DataService] Mutate failed for {player.UserId}; change discarded.\n{debug.traceback(thread, err)}`)
		return false
	end
	if coroutine.status(thread) ~= "dead" then
		coroutine.close(thread)
		warn(`[DataService] Mutate callback yielded for {player.UserId}; change discarded.\n{debug.traceback()}`)
		return false
	end

	profile.Data = draft
	notifyChanged(player, draft)
	return true
end

-- Returns a copy of the player's data, or nil if it has not loaded.
-- Edits to the copy do nothing; use Mutate to change data.
function DataService.GetSnapshot(player: Player): Data?
	local profile = profiles[player]
	if profile == nil then
		return nil
	end
	return deepCopy(profile.Data)
end

-- Saves the player's profile now and waits until a save whose data passes
-- `check` has gone through. Returns false if the session ends or `timeout`
-- seconds pass first. Yields; for receipts, which must not be reported
-- granted before the grant is saved.
function DataService.SaveAndWait(player: Player, check: (saved: Data) -> boolean, timeout: number): boolean
	local profile = profiles[player]
	if profile == nil or not profile:IsActive() then
		return false
	end
	local saved = false
	local connection = profile.OnAfterSave:Connect(function(lastSaved)
		if check(lastSaved) then
			saved = true
		end
	end)
	profile:Save()
	local savingSince = os.clock()
	while not saved and profile:IsActive() and os.clock() - savingSince < timeout do
		task.wait(0.1)
	end
	connection:Disconnect()
	return saved
end

function DataService.IsLoaded(player: Player): boolean
	return profiles[player] ~= nil
end

-- Called after a player's data loads and after every committed Mutate.
-- `data` is live; treat it as read-only.
function DataService.OnChanged(listener: ChangedListener)
	table.insert(changedListeners, listener)
end

function DataService.Start()
	assert(not started, "DataService.Start called twice")
	started = true

	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
end

return DataService
