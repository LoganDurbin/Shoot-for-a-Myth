--!strict
-- Client entry point. The client only renders state and sends requests;
-- the server validates every request and decides the outcome.

local PlotController = require(script.Parent.PlotController)
local ShotController = require(script.Parent.ShotController)
local CosmeticController = require(script.Parent.CosmeticController)
local ShopController = require(script.Parent.ShopController)
local BallHolders = require(script.Parent.BallHolders)
local EggController = require(script.Parent.EggController)
local InventoryController = require(script.Parent.InventoryController)
local UpgradeController = require(script.Parent.UpgradeController)

ShotController.Start()
PlotController.Start()
UpgradeController.Start()
EggController.Start()
CosmeticController.Start()
ShopController.Start()
BallHolders.Start()
InventoryController.Start()
