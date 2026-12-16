--!strict
-- Gamepad access to the menus. Y moves the selection onto the HUD buttons
-- (Beasts, Loadout, Store, Index, Daily), or closes the open menu; B closes
-- the open menu. A presses the selected button (Roblox's own navigation).
-- A small "Y Menu" hint sits above the HUD buttons while a gamepad is the
-- preferred input.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local HudButtons = require(script.Parent.HudButtons)
local Panels = require(script.Parent.Panels)

local GamepadController = {}

local function isHudButton(object: GuiObject?): boolean
	if object == nil then
		return false
	end
	for _, button in HudButtons.List() do
		if button == object then
			return true
		end
	end
	return false
end

local function onMenu()
	if Panels.AnyOpen() then
		Panels.CloseAll()
		GuiService.SelectedObject = nil
	elseif isHudButton(GuiService.SelectedObject) then
		GuiService.SelectedObject = nil
	else
		local first = HudButtons.List()[1]
		if first then
			GuiService.SelectedObject = first
		end
	end
end

local function onBack()
	-- Deferred so the stance's own B handler still sees the menu as open
	-- and doesn't leave the court on the same press.
	task.defer(function()
		if Panels.AnyOpen() then
			Panels.CloseAll()
			GuiService.SelectedObject = nil
		elseif isHudButton(GuiService.SelectedObject) then
			GuiService.SelectedObject = nil
		end
	end)
end

local function createInput()
	local context = Instance.new("InputContext")
	context.Name = "MenuContext"

	local menu = Instance.new("InputAction")
	menu.Name = "Menu"
	menu.Type = Enum.InputActionType.Bool
	menu.Parent = context
	local menuPad = Instance.new("InputBinding")
	menuPad.Name = "GamepadBinding"
	menuPad.KeyCode = Enum.KeyCode.ButtonY
	menuPad.Parent = menu

	local back = Instance.new("InputAction")
	back.Name = "CloseMenu"
	back.Type = Enum.InputActionType.Bool
	back.Parent = context
	local backPad = Instance.new("InputBinding")
	backPad.Name = "GamepadBinding"
	backPad.KeyCode = Enum.KeyCode.ButtonB
	backPad.Parent = back

	context.Parent = ReplicatedStorage
	menu.Pressed:Connect(onMenu)
	back.Pressed:Connect(onBack)
end

local function createHint()
	local gui = Instance.new("ScreenGui")
	gui.Name = "GamepadHint"
	gui.ResetOnSpawn = false

	local hint = Instance.new("TextLabel")
	hint.Name = "MenuHint"
	hint.AnchorPoint = Vector2.new(0, 1)
	hint.Position = UDim2.new(0, 12, 0.5, -26)
	hint.Size = UDim2.fromOffset(96, 22)
	hint.BackgroundColor3 = Color3.fromRGB(32, 44, 92)
	hint.BackgroundTransparency = 0.2
	hint.Font = Enum.Font.GothamBold
	hint.TextSize = 13
	hint.TextColor3 = Color3.fromRGB(240, 240, 245)
	local key = UserInputService:GetStringForKeyCode(Enum.KeyCode.ButtonY)
	hint.Text = `{if key ~= "" then key else "Y"}  Menu`
	hint.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = hint

	local function update()
		hint.Visible = UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(update)
	update()
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

function GamepadController.Start()
	createInput()
	createHint()
end

return GamepadController
