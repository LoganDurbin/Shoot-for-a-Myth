--!strict
-- Client entry point. The client only renders state and sends requests;
-- the server validates every request and decides the outcome.

local PlotController = require(script.Parent.PlotController)
local ShotController = require(script.Parent.ShotController)
local CosmeticController = require(script.Parent.CosmeticController)
local ShopController = require(script.Parent.ShopController)
local BallHolders = require(script.Parent.BallHolders)
local PerkState = require(script.Parent.PerkState)
local StoreController = require(script.Parent.StoreController)
local BoostHud = require(script.Parent.BoostHud)
local EggController = require(script.Parent.EggController)
local InventoryController = require(script.Parent.InventoryController)
local IndexController = require(script.Parent.IndexController)
local UpgradeController = require(script.Parent.UpgradeController)

ShotController.Start()
PlotController.Start()
UpgradeController.Start()
EggController.Start()
CosmeticController.Start()
ShopController.Start()
BallHolders.Start()
PerkState.Start()
StoreController.Start()
BoostHud.Start()
InventoryController.Start()
IndexController.Start()
