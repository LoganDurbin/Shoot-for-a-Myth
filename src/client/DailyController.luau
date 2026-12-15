--!strict
-- The local player's side of the Daily panel: keeps what the server sends
-- and sends claims.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local DailyUI = require(script.Parent.DailyUI)
local ShotUI = require(script.Parent.ShotUI)

local REWARD_COLOR = Color3.fromRGB(255, 205, 60)
local ERROR_COLOR = Color3.fromRGB(255, 110, 90)

local DailyController = {}

local function formatCash(amount: number): string
	local digits = tostring(math.floor(amount)):reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return "$" .. digits:gsub("^,", "")
end

local function report(result: any, what: string)
	if type(result) == "table" and result.Ok and type(result.Cash) == "number" then
		ShotUI.Toast(`{what}: +{formatCash(result.Cash)}`, REWARD_COLOR)
	else
		ShotUI.Toast("Couldn't claim that right now.", ERROR_COLOR)
	end
end

function DailyController.Start()
	local loginRemote = Remotes.Function("Daily_ClaimLogin")
	local questRemote = Remotes.Function("Daily_ClaimQuest")
	DailyUI.Mount({
		ClaimLogin = function()
			report(loginRemote:InvokeServer(), "Daily reward")
		end,
		ClaimQuest = function(id)
			report(questRemote:InvokeServer(id), "Quest complete")
		end,
	})
	local function apply(payload: any)
		if type(payload) == "table" and type(payload.Quests) == "table" and type(payload.LoginRewards) == "table" then
			DailyUI.SetState(payload)
		end
	end
	Remotes.Event("Daily_Update").OnClientEvent:Connect(apply)
	task.spawn(function()
		apply(Remotes.Function("Daily_Get"):InvokeServer())
	end)
end

return DailyController
