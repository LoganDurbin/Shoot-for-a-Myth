--!strict
-- The only place remotes are created and listened to on the server.
-- Every client-to-server remote is rate-limited per player. Handlers receive
-- untrusted arguments: validate type and range of each one before use.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local RateLimiter = require(ServerScriptService.Util.RateLimiter)

export type Limit = {
	Capacity: number, -- burst size
	RefillPerSecond: number, -- sustained rate
}

local Net = {}

local folder = Instance.new("Folder")
folder.Name = "Remotes"
folder.Parent = ReplicatedStorage

local limiters: { RateLimiter.RateLimiter } = {}

Players.PlayerRemoving:Connect(function(player)
	for _, limiter in limiters do
		limiter:Remove(player)
	end
end)

local function create(className: string, name: string): Instance
	assert(folder:FindFirstChild(name) == nil, `Remote "{name}" already exists`)
	local remote = Instance.new(className)
	remote.Name = name
	remote.Parent = folder
	return remote
end

local function newLimiter(limit: Limit): RateLimiter.RateLimiter
	local limiter = RateLimiter.new(limit.Capacity, limit.RefillPerSecond)
	table.insert(limiters, limiter)
	return limiter
end

-- Creates a RemoteEvent the client may fire. Requests over the limit are dropped.
function Net.HandleEvent(name: string, limit: Limit, handler: (player: Player, ...any) -> ()): RemoteEvent
	local remote = create("RemoteEvent", name) :: RemoteEvent
	local limiter = newLimiter(limit)
	remote.OnServerEvent:Connect(function(player, ...)
		if limiter:Allow(player) then
			handler(player, ...)
		end
	end)
	return remote
end

-- Creates a RemoteFunction the client may invoke. Requests over the limit return nil.
function Net.HandleFunction(name: string, limit: Limit, handler: (player: Player, ...any) -> ...any): RemoteFunction
	local remote = create("RemoteFunction", name) :: RemoteFunction
	local limiter = newLimiter(limit)
	remote.OnServerInvoke = function(player, ...)
		if not limiter:Allow(player) then
			return nil
		end
		return handler(player, ...)
	end
	return remote
end

-- Creates a RemoteEvent used only server-to-client. Client fires are ignored.
function Net.ServerToClient(name: string): RemoteEvent
	return create("RemoteEvent", name) :: RemoteEvent
end

return Net
