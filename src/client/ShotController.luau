--!strict
-- Client side of the shot series: reads input, animates the meter, and sends
-- requests. Every outcome shown comes from the server's replies.
--
-- Hold Shoot to start a shot; release it to shoot. Bindings: E (keyboard),
-- X (gamepad), and the on-screen SHOOT button (touch and mouse).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local ShotRules = require(ReplicatedStorage.Shared.ShotRules)
local Spots = require(ReplicatedStorage.Shared.Config.Spots)
local Units = require(ReplicatedStorage.Shared.Config.Units)
local ShotUI = require(script.Parent.ShotUI)

type State = "Idle" | "Starting" | "Shooting" | "Releasing" | "Decision" | "Busy"

local ShotController = {}

local state: State = "Idle"
local spotIndex = 1
local releaseQueued = false
local shotId: number? = nil
local shotStartedAt = 0
local shotDuration = ShotRules.METER_DURATION

local beginRemote: RemoteFunction
local releaseRemote: RemoteFunction
local decideRemote: RemoteFunction

local REASON_TEXT = {
	NotLoaded = "Loading your data...",
	ShotInProgress = "Shot already in progress",
	AwaitingDecision = "Choose Cash Out or Step Back first",
}

local function setIdle(nextSpot: number)
	state = "Idle"
	spotIndex = nextSpot
	shotId = nil
	ShotUI.SetSpot(spotIndex)
	ShotUI.ShowZones(nil)
	ShotUI.SetNeedle(0)
	ShotUI.SetHint("Hold E or SHOOT, release in the green.")
end

local function invoke(remote: RemoteFunction, ...: any): any
	local ok, result = pcall(remote.InvokeServer, remote, ...)
	if not ok or type(result) ~= "table" then
		return nil
	end
	return result
end

local function release()
	if state ~= "Shooting" then
		return
	end
	state = "Releasing"
	local result = invoke(releaseRemote, shotId, os.clock() - shotStartedAt)
	if result == nil or not result.Ok then
		setIdle(1)
		return
	end

	ShotUI.SetNeedle(result.Position)
	if result.Made then
		state = "Decision"
		ShotUI.SetHint(if result.Zone == "Green" then "Perfect release!" else "Lucky bounce!")
		ShotUI.ShowDecision(result.SpotIndex, result.CanStepBack)
	else
		local spot = Spots.List[result.SpotIndex]
		local payoutText = if result.Payout > 0 then `  +${result.Payout}` else ""
		ShotUI.Toast(`Miss from {spot.Name}!{payoutText}`, Color3.fromRGB(255, 110, 110))
		task.delay(0.6, function()
			if state == "Releasing" then
				setIdle(1)
			end
		end)
	end
end

local function beginShot()
	if state ~= "Idle" then
		return
	end
	state = "Starting"
	releaseQueued = false

	local result = invoke(beginRemote)
	if result == nil or not result.Ok then
		local reason = result and REASON_TEXT[result.Reason]
		if reason then
			ShotUI.Toast(reason)
		end
		state = "Idle"
		return
	end

	shotId = result.ShotId
	shotDuration = result.Duration
	shotStartedAt = os.clock()
	spotIndex = result.SpotIndex
	ShotUI.SetSpot(spotIndex)
	ShotUI.ShowZones(result.Zones)
	ShotUI.SetHint("Release in the green!")
	state = "Shooting"

	if releaseQueued then
		release()
	end
end

local function onReleased()
	if state == "Starting" then
		releaseQueued = true
	elseif state == "Shooting" then
		release()
	end
end

local function decide(choice: "CashOut" | "StepBack")
	if state ~= "Decision" then
		return
	end
	state = "Busy"
	local result = invoke(decideRemote, choice)
	if result == nil or not result.Ok then
		-- The server keeps the decision open; let the player try again.
		state = "Decision"
		ShotUI.Toast("Something went wrong. Try again.")
		return
	end

	ShotUI.HideDecision()
	if result.Choice == "CashOut" then
		local unit = result.Unit
		local info = Units.ById[unit.Id]
		local text, color = ShotUI.UnitText(if info then info.Name else unit.Id, unit.Rarity, unit.Mutation)
		ShotUI.Toast(text, color)
		setIdle(1)
	else
		setIdle(result.SpotIndex)
		ShotUI.SetHint(`Stepped back to {Spots.List[result.SpotIndex].Name}. Hold to shoot.`)
	end
end

local function createInput()
	local context = Instance.new("InputContext")
	context.Name = "ShotContext"

	local action = Instance.new("InputAction")
	action.Name = "Shoot"
	action.Type = Enum.InputActionType.Bool
	action.Parent = context

	local keyboard = Instance.new("InputBinding")
	keyboard.Name = "KeyboardBinding"
	keyboard.KeyCode = Enum.KeyCode.E
	keyboard.Parent = action

	local gamepad = Instance.new("InputBinding")
	gamepad.Name = "GamepadBinding"
	gamepad.KeyCode = Enum.KeyCode.ButtonX
	gamepad.Parent = action

	-- A binding with a KeyCode ignores UIButton, so the button gets its own.
	local touch = Instance.new("InputBinding")
	touch.Name = "TouchBinding"
	touch.UIButton = ShotUI.ShootButton
	touch.Parent = action

	context.Parent = ReplicatedStorage
	action.Pressed:Connect(beginShot)
	action.Released:Connect(onReleased)
end

function ShotController.Start()
	beginRemote = Remotes.Function("Shot_Begin")
	releaseRemote = Remotes.Function("Shot_Release")
	decideRemote = Remotes.Function("Shot_Decide")

	ShotUI.Mount()
	createInput()
	ShotUI.CashOutButton.Activated:Connect(function()
		decide("CashOut")
	end)
	ShotUI.StepBackButton.Activated:Connect(function()
		decide("StepBack")
	end)

	RunService.PreRender:Connect(function()
		if state ~= "Shooting" then
			return
		end
		local position = (os.clock() - shotStartedAt) / shotDuration
		ShotUI.SetNeedle(position)
		if position >= 1 then
			-- Held too long: the meter ran out, send the (late) release.
			release()
		end
	end)

	setIdle(1)
end

return ShotController
