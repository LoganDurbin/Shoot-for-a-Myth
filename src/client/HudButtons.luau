--!strict
-- Places the HUD menu buttons (Beasts, Loadout, Store, Index, Daily) for the
-- player's preferred input: a column at the left middle for keyboard, mouse
-- and gamepad, or a compact two-column grid at the top left on touch screens,
-- clear of the thumbstick. Re-placed when the preferred input changes. Each is
-- a square tile in its own colour, with a big icon over its name.

local UserInputService = game:GetService("UserInputService")

local HudButtons = {}

local COLUMN_SIZE = Vector2.new(76, 76)
local COLUMN_STEP = 84
local GRID_SIZE = Vector2.new(58, 58)
local GRID_GAP = 6
local GRID_COLUMNS = 2
local GRID_TOP = 6

type Entry = { Button: GuiButton, Order: number, Icon: TextLabel? }
local entries: { Entry } = {}

function HudButtons.IsTouch(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Touch
end

-- The bottom of the touch grid, in pixels from the top of the screen.
function HudButtons.TouchGridBottom(): number
	local rows = math.ceil(math.max(#entries, 1) / GRID_COLUMNS)
	return GRID_TOP + rows * GRID_SIZE.Y + (rows - 1) * GRID_GAP
end

local function place(entry: Entry)
	local button = entry.Button
	local index = entry.Order - 1
	if HudButtons.IsTouch() then
		local column = index % GRID_COLUMNS
		local row = index // GRID_COLUMNS
		button.AnchorPoint = Vector2.new(0, 0)
		button.Position =
			UDim2.fromOffset(12 + column * (GRID_SIZE.X + GRID_GAP), GRID_TOP + row * (GRID_SIZE.Y + GRID_GAP))
		button.Size = UDim2.fromOffset(GRID_SIZE.X, GRID_SIZE.Y)
		if button:IsA("TextButton") then
			button.TextSize = 13
		end
		if entry.Icon then
			entry.Icon.TextSize = 28
		end
	else
		-- The column is centred on the middle of the screen.
		local offset = (index - (#entries - 1) / 2) * COLUMN_STEP
		button.AnchorPoint = Vector2.new(0, 0.5)
		button.Position = UDim2.new(0, 12, 0.5, offset)
		button.Size = UDim2.fromOffset(COLUMN_SIZE.X, COLUMN_SIZE.Y)
		if button:IsA("TextButton") then
			button.TextSize = 16
		end
		if entry.Icon then
			entry.Icon.TextSize = 38
		end
	end
end

-- `order` is the button's place in the column (1 at the top); `icon` is drawn
-- large above the button's name, on a tile of `color`.
function HudButtons.Add(button: GuiButton, order: number, icon: string?, color: Color3?)
	local entry: Entry = { Button = button, Order = order }
	if color then
		button.BackgroundColor3 = color
		button.BackgroundTransparency = 0
	end
	if icon and button:IsA("TextButton") then
		button.TextColor3 = Color3.new(1, 1, 1)
		button.TextYAlignment = Enum.TextYAlignment.Bottom
		local padding = Instance.new("UIPadding")
		padding.PaddingBottom = UDim.new(0, 4)
		padding.Parent = button
		local iconLabel = Instance.new("TextLabel")
		iconLabel.Name = "Icon"
		iconLabel.BackgroundTransparency = 1
		iconLabel.AnchorPoint = Vector2.new(0.5, 0)
		iconLabel.Position = UDim2.new(0.5, 0, 0, 2)
		iconLabel.Size = UDim2.fromScale(1, 0.68)
		iconLabel.Text = icon
		iconLabel.TextColor3 = Color3.new(1, 1, 1)
		iconLabel.Parent = button
		entry.Icon = iconLabel
	end
	table.insert(entries, entry)
	table.sort(entries, function(a, b)
		return a.Order < b.Order
	end)
	-- Adding a button moves the centred column.
	for _, each in entries do
		place(each)
	end
end

-- The HUD buttons, top first (for gamepad selection).
function HudButtons.List(): { GuiButton }
	local list = {}
	for _, entry in entries do
		table.insert(list, entry.Button)
	end
	return list
end

UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
	for _, entry in entries do
		place(entry)
	end
end)

return HudButtons
