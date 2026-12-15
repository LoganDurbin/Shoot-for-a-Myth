--!strict
-- Places the HUD menu buttons (Beasts, Loadout, Store, Index, Daily) for the
-- player's preferred input: a column at the left middle for keyboard, mouse
-- and gamepad, or a compact two-column grid at the top left on touch screens,
-- clear of the thumbstick. Re-placed when the preferred input changes.

local UserInputService = game:GetService("UserInputService")

local HudButtons = {}

local COLUMN_SIZE = Vector2.new(96, 40)
local COLUMN_STEP = 48
local GRID_SIZE = Vector2.new(78, 32)
local GRID_GAP = 6
local GRID_COLUMNS = 2
local GRID_TOP = 6

type Entry = { Button: GuiButton, Order: number }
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
			button.TextSize = 14
		end
	else
		button.AnchorPoint = Vector2.new(0, 0.5)
		button.Position = UDim2.new(0, 12, 0.5, index * COLUMN_STEP)
		button.Size = UDim2.fromOffset(COLUMN_SIZE.X, COLUMN_SIZE.Y)
		if button:IsA("TextButton") then
			button.TextSize = 16
		end
	end
end

-- `order` is the button's place in the column (1 at the top).
function HudButtons.Add(button: GuiButton, order: number)
	local entry = { Button = button, Order = order }
	table.insert(entries, entry)
	table.sort(entries, function(a, b)
		return a.Order < b.Order
	end)
	place(entry)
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
