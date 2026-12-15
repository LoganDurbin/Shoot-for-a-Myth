--!strict
-- Server entry point: starts services in dependency order.

local ServerScriptService = game:GetService("ServerScriptService")

-- Requiring Net creates ReplicatedStorage.Remotes, which the client waits for.
local _Net = require(ServerScriptService.Services.Net)
local CharacterService = require(ServerScriptService.Services.CharacterService)
local DataService = require(ServerScriptService.Services.DataService)
local LeaderstatsService = require(ServerScriptService.Services.LeaderstatsService)
local LeaderboardService = require(ServerScriptService.Services.LeaderboardService)
local PlotService = require(ServerScriptService.Services.PlotService)
local ShotService = require(ServerScriptService.Services.ShotService)
local CosmeticService = require(ServerScriptService.Services.CosmeticService)
local EggService = require(ServerScriptService.Services.EggService)
local InventoryService = require(ServerScriptService.Services.InventoryService)
local IndexService = require(ServerScriptService.Services.IndexService)
local ShopService = require(ServerScriptService.Services.ShopService)
local BasketballService = require(ServerScriptService.Services.BasketballService)
local MonetizationService = require(ServerScriptService.Services.MonetizationService)
local PaidRandomPolicy = require(ServerScriptService.Util.PaidRandomPolicy)
local UpgradeService = require(ServerScriptService.Services.UpgradeService)

-- Listeners and remotes first, then DataService starts loading players.
CharacterService.Start()
LeaderstatsService.Start()
LeaderboardService.Start()
ShotService.Start()
PlotService.Start()
UpgradeService.Start()
EggService.Start()
CosmeticService.Start()
InventoryService.Start()
IndexService.Start()
ShopService.Start()
BasketballService.Start()
PaidRandomPolicy.Start()
MonetizationService.Start()
DataService.Start()
