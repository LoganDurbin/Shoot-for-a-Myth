--!strict
-- Client entry point. The client only renders state and sends requests;
-- the server validates every request and decides the outcome.

local Players = game:GetService("Players")

local UIStyle = require(script.Parent.UIStyle)
local PlotController = require(script.Parent.PlotController)
local ShotController = require(script.Parent.ShotController)
local CosmeticController = require(script.Parent.CosmeticController)
local ShopController = require(script.Parent.ShopController)
local BallHolders = require(script.Parent.BallHolders)
local PerkState = require(script.Parent.PerkState)
local StoreController = require(script.Parent.StoreController)
local BoostHud = require(script.Parent.BoostHud)
local EventHud = require(script.Parent.EventHud)
local TutorialController = require(script.Parent.TutorialController)
local GamepadController = require(script.Parent.GamepadController)
local EggController = require(script.Parent.EggController)
local InventoryController = require(script.Parent.InventoryController)
local IndexController = require(script.Parent.IndexController)
local DailyController = require(script.Parent.DailyController)
local UpgradeController = require(script.Parent.UpgradeController)

-- Every ScreenGui gets the game's look, including those mounted below.
UIStyle.Watch(Players.LocalPlayer:WaitForChild("PlayerGui") :: PlayerGui)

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
EventHud.Start()
TutorialController.Start()
GamepadController.Start()
InventoryController.Start()
IndexController.Start()
DailyController.Start()
