--!strict
-- The Index: sends each player the entries they have found, and on load adds
-- every unit they already own (for players from before the Index existed).
-- New entries are recorded where units are obtained (Util/UnitRoll, through
-- Util/IndexRecord). Remote Index_Get; server-to-client Index_Update, sent
-- only when the count changes.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local DataService = require(ServerScriptService.Services.DataService)
local Net = require(ServerScriptService.Services.Net)
local IndexRecord = require(ServerScriptService.Util.IndexRecord)
local Index = require(ReplicatedStorage.Shared.Index)

local REMOTE_LIMIT = { Capacity = 4, RefillPerSecond = 1 }

local IndexService = {}

local update: RemoteEvent
local lastCount: { [Player]: number } = {}
local backfilled: { [Player]: boolean } = {}

local function payload(data: DataService.Data)
	return { Found = table.clone(data.Index) }
end

-- Adds owned units that are not in the Index yet.
local function backfill(player: Player, data: DataService.Data)
	local missing = false
	for _, unit in data.Units do
		if not data.Index[Index.Key(unit.Id, unit.Mutation)] then
			missing = true
			break
		end
	end
	if missing then
		DataService.Mutate(player, function(live)
			local now = os.time()
			for _, unit in live.Units do
				IndexRecord.Discover(live, unit.Id, unit.Mutation, now)
			end
		end)
	end
end

function IndexService.Start()
	update = Net.ServerToClient("Index_Update")
	Net.HandleFunction("Index_Get", REMOTE_LIMIT, function(player)
		local data = DataService.GetSnapshot(player)
		return if data then payload(data) else nil
	end)

	DataService.OnChanged(function(player, data)
		if player.Parent ~= Players then
			return
		end
		if not backfilled[player] then
			backfilled[player] = true
			task.defer(backfill, player, data)
		end
		local count = Index.Count(data.Index)
		if count ~= lastCount[player] then
			lastCount[player] = count
			update:FireClient(player, payload(data))
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastCount[player] = nil
		backfilled[player] = nil
	end)
end

return IndexService
