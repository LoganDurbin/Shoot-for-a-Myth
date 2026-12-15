--!strict
-- Client side of the shot series: reads input, animates the meter, the shot
-- and the ball, and sends requests. Every outcome shown comes from the server.
--
-- Stance comes from the server (player attributes ShotStance and ShotSpot),
-- set when the player touches the shoot zone. In stance a prompt shows the
-- key: hold E (gamepad X) to start the shot animation and meter, release to
-- shoot. Q (gamepad B) or the Leave Court button leaves. Touch devices get a
-- SHOOT button only while in stance.
--
-- After a miss the server may offer a Second Chance for a few seconds. The
-- player can use one they own, or buy one: the window is held open during the
-- purchase prompt, and the new Second Chance is used as soon as the server
-- reports it (Store_Update).

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Monetization = require(ReplicatedStorage.Shared.Config.Monetization)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local ShotRules = require(ReplicatedStorage.Shared.ShotRules)
local ShotStyles = require(ReplicatedStorage.Shared.Config.ShotStyles)
local Spots = require(ReplicatedStorage.Shared.Config.Spots)
local Units = require(ReplicatedStorage.Shared.Config.Units)
local BallFlight = require(script.Parent.BallFlight)
local BallVisual = require(script.Parent.BallVisual)
local HoopVisual = require(script.Parent.HoopVisual)
local ShotAnimation = require(script.Parent.ShotAnimation)
local ShotCamera = require(script.Parent.ShotCamera)
local ShotMeter = require(script.Parent.ShotMeter)
local ShotUI = require(script.Parent.ShotUI)
local StanceBall = require(script.Parent.StanceBall)
local BallHolders = require(script.Parent.BallHolders)
local Panels = require(script.Parent.Panels)

type State = "Idle" | "Starting" | "Shooting" | "Releasing" | "Flight" | "Decision" | "Offer" | "Busy"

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
local leaveRemote: RemoteFunction
local continueRemote: RemoteFunction
local storePromptRemote: RemoteFunction

-- The open Second Chance offer, if any.
type Offer = { SpotIndex: number, EndsAt: number, Buying: boolean }
local offer: Offer? = nil
local ownedChances = 0
local chancePrice = `R$ {Monetization.ProductByKey.SecondChance.Price}`

local REASON_TEXT = {
	NotLoaded = "Loading your data...",
	ShotInProgress = "Shot already in progress",
	AwaitingDecision = "Choose Cash Out or Step Back first",
}

local CHANCE_REASONS = {
	Expired = "Too late: the Second Chance ran out.",
	NoneOwned = "You don't have a Second Chance.",
	Restricted = "Second Chance isn't available in your region.",
	NotAvailable = "Second Chance isn't on sale yet.",
}
local CHANCE_COLOR = Color3.fromRGB(120, 200, 255)
local ERROR_COLOR = Color3.fromRGB(255, 110, 90)

local function isTouch(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Touch
end

local function promptKeyText(): string
	local preferred = UserInputService.PreferredInput
	if preferred == Enum.PreferredInput.Gamepad then
		return "Hold X to shoot  ·  B to leave"
	elseif preferred == Enum.PreferredInput.Touch then
		return "Hold SHOOT to shoot"
	end
	return "Hold E to shoot  ·  Q to leave"
end

local function refreshHud()
	local canShoot = inStance and state == "Idle"
	local spot = Spots.List[spotIndex]
	ShotUI.SetPrompt(if canShoot and spot then `{spot.Name}  ·  {promptKeyText()}` else nil)
	local shooting = state == "Starting" or state == "Shooting"
	ShotUI.SetTouchButtonVisible(inStance and isTouch() and (canShoot or shooting))
	ShotUI.SetLeaveVisible(canShoot)
end

-- The stance routine (dribble with a local ball) runs while the player waits
-- in stance, and stops for the shot and the ball's flight.
local routineActive = false
local function updateRoutine()
	local want = inStance and (state == "Idle" or state == "Decision" or state == "Busy")
	if want == routineActive then
		return
	end
	routineActive = want
	local character = player.Character
	if want and character then
		StanceBall.Start(character, ShotAnimation.PlayStance(ShotStyles.DEFAULT_ID))
	else
		StanceBall.Stop()
		ShotAnimation.StopStance()
	end
end

local function setState(newState: State)
	state = newState
	refreshHud()
	updateRoutine()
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

local function setIdle()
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

-- Rim centre and radius (attribute RimRadius on the tagged part).
-- Where the ball leaves a shooter's hands: above the head, slightly toward
-- the rim.
local function releasePoint(character: Model?): Vector3?
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root == nil then
		return nil
	end
	local look = root.CFrame.LookVector
	return root.Position + Vector3.yAxis * 3 + Vector3.new(look.X, 0, look.Z).Unit
end

-- Plays the ball flight with the camera following it; calls onDone after.
local function playFlight(outcome: BallFlight.Outcome, onDone: () -> ())
	local from = releasePoint(player.Character)
	local rim, rimRadius = HoopVisual.Rim()
	if from == nil or rim == nil then
		onDone()
		return
	end
	local look = BallVisual.LookFor(player, true)
	local ball = BallFlight.Launch(from, rim, rimRadius, outcome, look, function()
		ShotCamera.Stance()
		onDone()
	end)
	ShotCamera.Follow(ball)
end

local function closeOffer()
	offer = nil
	ShotUI.HideSecondChance()
end

local function useSecondChance()
	local current = offer
	if current == nil or state ~= "Offer" then
		return
	end
	local result = invoke(continueRemote, "Use")
	if result and result.Ok then
		closeOffer()
		ShotUI.Toast(`Second Chance! Shoot again from {Spots.List[current.SpotIndex].Name}`, CHANCE_COLOR)
		setIdle()
		return
	end
	local reason = if result then result.Reason else nil
	ShotUI.Toast(CHANCE_REASONS[reason] or "Couldn't use a Second Chance.", ERROR_COLOR)
	if reason == "Expired" or reason == "NoMiss" then
		closeOffer()
		setIdle()
	end
end

local function buySecondChance()
	local current = offer
	if current == nil or current.Buying then
		return
	end
	-- Keep the miss open while the purchase prompt is up.
	local held = invoke(continueRemote, "Hold")
	if held and held.Ok and type(held.Seconds) == "number" then
		current.EndsAt = os.clock() + held.Seconds
	end
	local result = invoke(storePromptRemote, "SecondChance")
	if result and result.Ok then
		current.Buying = true
		return
	end
	local reason = if result then result.Reason else nil
	ShotUI.Toast(CHANCE_REASONS[reason] or "Couldn't open that purchase.", ERROR_COLOR)
end

local function declineSecondChance()
	if offer == nil then
		return
	end
	closeOffer()
	invoke(continueRemote, "Decline")
	setIdle()
end

-- releasedAt: when the server answered the release, which is when its
-- window started (the ball flight plays out before the offer shows).
local function offerSecondChance(index: number, info: any, releasedAt: number)
	local seconds = if type(info.Seconds) == "number" then info.Seconds else 0
	if type(info.Owned) == "number" then
		ownedChances = info.Owned
	end
	local endsAt = releasedAt + seconds
	if endsAt <= os.clock() then
		setIdle()
		return
	end
	offer = { SpotIndex = index, EndsAt = endsAt, Buying = false }
	setState("Offer")
	ShotUI.ShowSecondChance(index, ownedChances, chancePrice)
	ShotUI.SetSecondChanceTime(endsAt - os.clock())
end

local function release()
	if state ~= "Shooting" then
		return
	end
	setState("Releasing")
	local result = invoke(releaseRemote, shotId, os.clock() - shotStartedAt)
	local releasedAt = os.clock()
	if result == nil or not result.Ok then
		ShotMeter.Hide()
		setIdle()
		return
	end

	-- Show where the server judged the release, then fade the meter.
	ShotMeter.ShowResult(result.Position, result.Zone)
	hideMeterSoon()
	if result.Zone == "Green" then
		ShotUI.Toast("Green release!", Color3.fromRGB(110, 235, 130))
	end

	setState("Flight")
	playFlight(result.Outcome, function()
		if state ~= "Flight" then
			return -- stance ended during the flight
		end
		if result.Made then
			if result.Zone ~= "Green" then
				ShotUI.Toast("Lucky bounce!", Color3.fromRGB(110, 235, 130))
			end
			setState("Decision")
			ShotUI.ShowDecision(result.SpotIndex, result.CanStepBack)
		else
			local spot = Spots.List[result.SpotIndex]
			local payoutText = if result.Payout > 0 then `  +${result.Payout}` else ""
			ShotUI.Toast(`Miss from {spot.Name}!{payoutText}`, Color3.fromRGB(255, 110, 110))
			if type(result.SecondChance) == "table" then
				offerSecondChance(result.SpotIndex, result.SecondChance, releasedAt)
			else
				setIdle()
			end
		end
	end)
end

local function beginShot()
	-- Not while a menu is open (a gamepad's X would shoot while browsing).
	if state ~= "Idle" or not inStance or Panels.AnyOpen() then
		return
	end
	setState("Starting")
	releaseQueued = false
	-- Start the animation immediately so the press feels responsive.
	ShotAnimation.PlayShot(ShotStyles.DEFAULT_ID)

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
	elseif result.Choice == "StepBack" and type(result.NewStage) == "table" then
		local bonus = math.round((tonumber(result.NewStage.RollLuckBonus) or 0) * 100)
		ShotUI.Toast(`New stage: {result.NewStage.Name}! +{bonus}% Roll Luck`, Color3.fromRGB(150, 235, 170))
	end
	setIdle()
end

local function leave()
	-- B closes an open menu first (GamepadController) rather than leaving.
	if not inStance or state ~= "Idle" or Panels.AnyOpen() then
		return
	end
	setState("Busy")
	local result = invoke(leaveRemote)
	if result == nil or not result.Ok then
		setState("Idle")
	end
	-- On success the ShotStance attribute clears and onStanceChanged resets us.
end

local function onStanceChanged()
	local enabled = player:GetAttribute("ShotStance") == true
	if enabled == inStance then
		return
	end
	inStance = enabled
	ShotUI.HideDecision()
	closeOffer()
	ShotMeter.Hide()
	if enabled then
		ShotAnimation.Preload(ShotStyles.DEFAULT_ID)
		ShotCamera.Enter()
	else
		ShotCamera.Exit()
	end
	setIdle()
end

local function onSpotChanged()
	local value = player:GetAttribute("ShotSpot")
	if type(value) == "number" and Spots.List[value] then
		spotIndex = value
	end
	refreshHud()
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

	local leaveAction = Instance.new("InputAction")
	leaveAction.Name = "LeaveCourt"
	leaveAction.Type = Enum.InputActionType.Bool
	leaveAction.Parent = context

	local leaveKey = Instance.new("InputBinding")
	leaveKey.Name = "KeyboardBinding"
	leaveKey.KeyCode = Enum.KeyCode.Q
	leaveKey.Parent = leaveAction

	local leavePad = Instance.new("InputBinding")
	leavePad.Name = "GamepadBinding"
	leavePad.KeyCode = Enum.KeyCode.ButtonB
	leavePad.Parent = leaveAction

	context.Parent = ReplicatedStorage
	action.Pressed:Connect(beginShot)
	action.Released:Connect(onReleased)
	leaveAction.Pressed:Connect(leave)
end

local function onCharacter(character: Model)
	routineActive = false
	StanceBall.Stop()
	ShotMeter.Attach(character, player:WaitForChild("PlayerGui"))
	ShotAnimation.Attach(character)
	updateRoutine()
end

function ShotController.Start()
	beginRemote = Remotes.Function("Shot_Begin")
	releaseRemote = Remotes.Function("Shot_Release")
	decideRemote = Remotes.Function("Shot_Decide")
	leaveRemote = Remotes.Function("Shot_Leave")
	continueRemote = Remotes.Function("Shot_Continue")
	storePromptRemote = Remotes.Function("Store_Prompt")

	ShotUI.Mount()
	createInput()
	ShotUI.CashOutButton.Activated:Connect(function()
		decide("CashOut")
	end)
	ShotUI.StepBackButton.Activated:Connect(function()
		decide("StepBack")
	end)
	ShotUI.LeaveButton.Activated:Connect(leave)
	ShotUI.SecondChanceButton.Activated:Connect(function()
		if ownedChances > 0 then
			useSecondChance()
		else
			buySecondChance()
		end
	end)
	ShotUI.DeclineChanceButton.Activated:Connect(declineSecondChance)

	-- Second Chances owned; a purchase made from the offer is used at once.
	local function onStore(payload: any)
		if type(payload) ~= "table" or type(payload.SecondChances) ~= "number" then
			return
		end
		ownedChances = payload.SecondChances
		local current = offer
		if current then
			ShotUI.SetSecondChanceOwned(ownedChances, chancePrice)
			if current.Buying and ownedChances > 0 then
				current.Buying = false
				useSecondChance()
			end
		end
	end
	Remotes.Event("Store_Update").OnClientEvent:Connect(onStore)
	task.spawn(function()
		onStore(Remotes.Function("Store_Get"):InvokeServer())
	end)
	MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId, productId, purchased)
		local current = offer
		local product = Monetization.ProductById[productId]
		if current and not purchased and userId == player.UserId and product and product.Key == "SecondChance" then
			current.Buying = false
		end
	end)
	task.spawn(function()
		local product = Monetization.ProductByKey.SecondChance
		if product.ProductId ~= 0 then
			local ok, info =
				pcall(MarketplaceService.GetProductInfo, MarketplaceService, product.ProductId, Enum.InfoType.Product)
			if ok and type(info) == "table" and type(info.PriceInRobux) == "number" then
				chancePrice = `R$ {info.PriceInRobux}`
			end
		end
	end)
	-- Count the offer down; when it runs out the server has reset the series.
	task.spawn(function()
		while true do
			task.wait(0.2)
			local current = offer
			if current and state == "Offer" then
				local left = current.EndsAt - os.clock()
				ShotUI.SetSecondChanceTime(left)
				if left <= 0 then
					closeOffer()
					setIdle()
				end
			end
		end
	end)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(refreshHud)

	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
	player.CharacterAdded:Connect(onCharacter)

	-- Other players' shots, drawn with their cosmetics. Their shot animation
	-- replicates on its own.
	Remotes.Event("Shot_Played").OnClientEvent:Connect(function(shooter: Player, outcome: BallFlight.Outcome)
		if typeof(shooter) ~= "Instance" or shooter == player then
			return
		end
		local from = releasePoint(shooter.Character)
		local rim, rimRadius = HoopVisual.Rim()
		if from and rim then
			BallHolders.SetFlying(shooter, true)
			BallFlight.Launch(from, rim, rimRadius, outcome, BallVisual.LookFor(shooter, true), function()
				BallHolders.SetFlying(shooter, false)
			end)
		end
	end)

	player:GetAttributeChangedSignal("ShotStance"):Connect(onStanceChanged)
	player:GetAttributeChangedSignal("ShotSpot"):Connect(onSpotChanged)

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

	onSpotChanged()
	onStanceChanged()
	setIdle()
end

return ShotController
