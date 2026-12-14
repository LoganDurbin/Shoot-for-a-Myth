--!strict
-- Server entry point: starts services in dependency order.

local ServerScriptService = game:GetService("ServerScriptService")

-- Requiring Net creates ReplicatedStorage.Remotes, which the client waits for.
local _Net = require(ServerScriptService.Services.Net)
local DataService = require(ServerScriptService.Services.DataService)

DataService.Start()
