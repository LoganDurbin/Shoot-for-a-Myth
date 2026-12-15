--!strict
-- Keeps one menu open at a time: when a registered menu opens, every other
-- open one is closed (through its own close function, so its cleanup runs).
-- With a gamepad, opening a menu selects its first button so it can be
-- navigated at once, and closing it clears that selection.

local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local Panels = {}

type Entry = { Instance: Instance, Property: string, Close: () -> () }

local entries: { Entry } = {}

local function isOpen(entry: Entry): boolean
	return (entry.Instance :: any)[entry.Property] == true
end

local function visibleOnScreen(object: GuiObject): boolean
	local current: Instance? = object
	while current and current:IsA("GuiObject") do
		if not current.Visible then
			return false
		end
		current = current.Parent
	end
	return true
end

-- The first button a gamepad should land on: top-most, then left-most,
-- passing over close buttons.
function Panels.FirstButton(root: Instance): GuiButton?
	local best: GuiButton? = nil
	for _, descendant in root:GetDescendants() do
		if
			descendant:IsA("GuiButton")
			and descendant.Selectable
			and descendant.Name ~= "Close"
			and not (descendant:IsA("TextButton") and descendant.Text == "X")
			and visibleOnScreen(descendant)
		then
			local position = descendant.AbsolutePosition
			if best == nil then
				best = descendant
			else
				local bestPosition = (best :: GuiButton).AbsolutePosition
				if
					position.Y < bestPosition.Y - 2
					or (math.abs(position.Y - bestPosition.Y) <= 2 and position.X < bestPosition.X)
				then
					best = descendant
				end
			end
		end
	end
	return best
end

-- Selects the first button under `root` when the player uses a gamepad.
function Panels.SelectFirst(root: Instance)
	if UserInputService.PreferredInput ~= Enum.PreferredInput.Gamepad then
		return
	end
	-- Wait a frame so freshly built rows have their positions.
	task.defer(function()
		local first = Panels.FirstButton(root)
		if first then
			GuiService.SelectedObject = first
		end
	end)
end

-- Clears the gamepad selection if it is inside `root`.
function Panels.ClearSelection(root: Instance)
	local selected = GuiService.SelectedObject
	if selected and selected:IsDescendantOf(root) then
		GuiService.SelectedObject = nil
	end
end

-- `property` is the boolean that shows the menu ("Visible" on a Frame,
-- "Enabled" on a ScreenGui). `close` defaults to setting it false.
function Panels.Register(instance: Instance, property: "Visible" | "Enabled", close: (() -> ())?)
	local entry: Entry = {
		Instance = instance,
		Property = property,
		Close = close or function()
			(instance :: any)[property] = false
		end,
	}
	table.insert(entries, entry)
	instance:GetPropertyChangedSignal(property):Connect(function()
		if not isOpen(entry) then
			Panels.ClearSelection(instance)
			return
		end
		for _, other in entries do
			if other ~= entry and isOpen(other) then
				other.Close()
			end
		end
		Panels.SelectFirst(instance)
	end)
end

function Panels.AnyOpen(): boolean
	for _, entry in entries do
		if isOpen(entry) then
			return true
		end
	end
	return false
end

function Panels.CloseAll()
	for _, entry in entries do
		if isOpen(entry) then
			entry.Close()
		end
	end
end

return Panels
