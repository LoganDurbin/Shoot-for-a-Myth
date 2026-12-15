--!strict
-- Client side of the shot series: reads input, animates the meter and the
-- shot, and sends requests. Every outcome shown comes from the server.
--
-- In shooting stance a prompt shows the key: hold E (gamepad X) to start the
-- shot animation and meter, release to stop the meter and shoot. Touch
-- devices get a SHOOT button only while in stance.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local ShotRules = require(ReplicatedStorage.Shared.ShotRules)
local ShotStyles = require(ReplicatedStorage.Shared.Config.ShotStyles)
local Spots = require(ReplicatedStorage.Shared.Config.Spots)
local Units = require(ReplicatedStorage.Shared.Config.Units)
local ShotAnimation = require(script.Parent.ShotAnimation)
local ShotMeter = require(script.Parent.ShotMeter)
local ShotUI = require(script.Parent.ShotUI)

type State = "Idle" | "Starting" | "Shooting" | "Releasing" | "Decision" | "Busy"

local METER_HIDE_DELAY = 0.9 -- seconds the result stays on the meter

local ShotController = {}

local player = Players.LocalPlayer
local state: State = "Idle"
local inStance = false
local spotIndex = 1
local releaseQueued = false
local shotId: number? = nil
local shotStartedAt = 0
local shotDuration = ShotRules.METER_DURATION
local meterToken = 0

local beginRemote: RemoteFunction
local releaseRemote: RemoteFunction
local decideRemote: RemoteFunction

local REASON_TEXT = {
	NotLoaded = "Loading your data...",
	ShotInProgress = "Shot already in progress",
	AwaitingDecision = "Choose Cash Out or Step Back first",
}

local function isTouch(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Touch
end

local function promptKeyText(): string
	local preferred = UserInputService.PreferredInput
	if preferred == Enum.PreferredInput.Gamepad then
		return "Hold X to shoot"
	elseif preferred == Enum.PreferredInput.Touch then
		return "Hold SHOOT to shoot"
	end
	return "Hold E to shoot"
end

local function refreshHud()
	local canShoot = inStance and state == "Idle"
	ShotUI.SetPrompt(if canShoot then `{Spots.List[spotIndex].Name}  ·  {promptKeyText()}` else nil)
	local shooting = state == "Starting" or state == "Shooting"
	ShotUI.SetTouchButtonVisible(inStance and isTouch() and (canShoot or shooting))
end

local function setState(newState: State)
	state = newState
	refreshHud()
end

local function hideMeterSoon()
	meterToken += 1
	local token = meterToken
	task.delay(METER_HIDE_DELAY, function()
		if token == meterToken then
			ShotMeter.Hide()
		end
	end)
end

local function setIdle(nextSpot: number)
	spotIndex = nextSpot
	shotId = nil
	setState("Idle")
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
	setState("Releasing")
	local result = invoke(releaseRemote, shotId, os.clock() - shotStartedAt)
	if result == nil or not result.Ok then
		ShotMeter.Hide()
		setIdle(1)
		return
	end

	-- Show where the server judged the release, then fade the meter.
	ShotMeter.ShowResult(result.Position, result.Zone)
	hideMeterSoon()

	if result.Made then
		ShotUI.Toast(
			if result.Zone == "Green" then "Green release!" else "Lucky bounce!",
			Color3.fromRGB(110, 235, 130)
		)
		setState("Decision")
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
	if state ~= "Idle" or not inStance then
		return
	end
	setState("Starting")
	releaseQueued = false
	-- Start the animation immediately so the press feels responsive.
	ShotAnimation.Play(ShotStyles.DEFAULT_ID)

	local result = invoke(beginRemote)
	if result == nil or not result.Ok then
		local reason = result and REASON_TEXT[result.Reason]
		if reason then
			ShotUI.Toast(reason)
		end
		setState("Idle")
		return
	end

	shotId = result.ShotId
	shotDuration = result.Duration
	shotStartedAt = os.clock()
	spotIndex = result.SpotIndex
	meterToken += 1 -- cancel any pending hide from the previous shot
	ShotMeter.SetZones(result.Zones)
	ShotMeter.Show()
	setState("Shooting")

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
	setState("Busy")
	local result = invoke(decideRemote, choice)
	if result == nil or not result.Ok then
		-- The server keeps the decision open; let the player try again.
		setState("Decision")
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

-- Shooting stance. Until the court exists, players are always in stance;
-- the court milestone will enter and leave stance at the shot spots.
function ShotController.SetStance(enabled: boolean)
	inStance = enabled
	refreshHud()
end

local function onCharacter(character: Model)
	ShotMeter.Attach(character, player:WaitForChild("PlayerGui"))
	ShotAnimation.Attach(character)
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
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(refreshHud)

	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
	player.CharacterAdded:Connect(onCharacter)

	RunService.PreRender:Connect(function()
		if state ~= "Shooting" then
			return
		end
		local position = (os.clock() - shotStartedAt) / shotDuration
		ShotMeter.SetFill(position)
		if position >= 1 then
			-- Held too long: the meter ran out, send the (late) release.
			release()
		end
	end)

	setIdle(1)
	ShotController.SetStance(true)
end

return ShotController
