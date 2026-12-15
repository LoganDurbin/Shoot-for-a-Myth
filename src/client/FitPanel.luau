--!strict
-- Shrinks a fixed-size panel to fit small screens (phones, a small Studio
-- viewport). Panels are laid out in pixels at full size; a UIScale keeps the
-- whole panel on screen, never scaling it above 1.

local MARGIN = 16 -- pixels kept clear on each side

local FitPanel = {}

function FitPanel.Attach(panel: GuiObject, fullSize: Vector2)
	local scale = Instance.new("UIScale")
	scale.Parent = panel

	local function update()
		local camera = workspace.CurrentCamera
		if camera == nil then
			return
		end
		local viewport = camera.ViewportSize
		scale.Scale =
			math.clamp(math.min((viewport.X - MARGIN * 2) / fullSize.X, (viewport.Y - MARGIN * 2) / fullSize.Y), 0.2, 1)
	end

	local connection: RBXScriptConnection? = nil
	local function watch()
		if connection then
			connection:Disconnect()
		end
		local camera = workspace.CurrentCamera
		if camera then
			connection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(update)
		end
		update()
	end
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watch)
	watch()
end

return FitPanel
