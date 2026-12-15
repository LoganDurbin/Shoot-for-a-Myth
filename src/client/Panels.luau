--!strict
-- Keeps one menu open at a time: when a registered menu opens, every other
-- open one is closed (through its own close function, so its cleanup runs).

local Panels = {}

type Entry = { Instance: Instance, Property: string, Close: () -> () }

local entries: { Entry } = {}

local function isOpen(entry: Entry): boolean
	return (entry.Instance :: any)[entry.Property] == true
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
			return
		end
		for _, other in entries do
			if other ~= entry and isOpen(other) then
				other.Close()
			end
		end
	end)
end

return Panels
