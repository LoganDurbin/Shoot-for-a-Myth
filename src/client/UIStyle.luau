--!strict
-- The game's UI look: a chunky rounded font with a thick dark outline on all
-- text, glossy buttons with a dark border, and outlined panels. Applied
-- automatically to every ScreenGui under PlayerGui (and to whatever is added
-- to them later), so the UI modules build plain elements and keep their own
-- layout and colours. Display only.

local UIStyle = {}

UIStyle.Font = Font.fromEnum(Enum.Font.FredokaOne)
UIStyle.Outline = Color3.fromRGB(16, 16, 28)

local STYLED_ATTRIBUTE = "UIStyled"
-- An element with this attribute set to true is left exactly as built.
UIStyle.SkipAttribute = "UIStyleSkip"

local SKIP_GUIS = { ShotMeter = true }

local function darker(color: Color3, factor: number): Color3
	return Color3.new(color.R * factor, color.G * factor, color.B * factor)
end

local function luminance(color: Color3): number
	return 0.2126 * color.R + 0.7152 * color.G + 0.0722 * color.B
end

local function find(parent: Instance, className: string): Instance?
	for _, child in parent:GetChildren() do
		if child.ClassName == className then
			return child
		end
	end
	return nil
end

local function outlineThickness(text: TextLabel | TextButton | TextBox): number
	local size = if text.TextScaled then text.AbsoluteSize.Y * 0.8 else text.TextSize
	return math.clamp(size / 6.5, 1.75, 5)
end

-- A dark outline that follows the text's size and fades with it. Dark text
-- gets none (an outline would swallow it).
local function outlineText(text: TextLabel | TextBox, stroke: UIStroke)
	local function refresh()
		stroke.Thickness = outlineThickness(text)
		local hidden = luminance(text.TextColor3) < 0.3
		stroke.Transparency = if hidden then 1 else text.TextTransparency
	end
	refresh()
	text:GetPropertyChangedSignal("TextSize"):Connect(refresh)
	text:GetPropertyChangedSignal("TextColor3"):Connect(refresh)
	text:GetPropertyChangedSignal("TextTransparency"):Connect(refresh)
	text:GetPropertyChangedSignal("AbsoluteSize"):Connect(refresh)
end

local function styleLabel(text: TextLabel | TextBox)
	text.FontFace = UIStyle.Font
	text.TextStrokeTransparency = 1
	if find(text, "UIStroke") then
		return -- already outlined on purpose (e.g. a highlight)
	end
	local stroke = Instance.new("UIStroke")
	stroke.Name = "TextOutline"
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	stroke.Color = UIStyle.Outline
	stroke.LineJoinMode = Enum.LineJoinMode.Round
	stroke.Parent = text
	outlineText(text, stroke)
end

-- A UIStroke on a button outlines its border, so the button's text is drawn
-- by an outlined copy on top, kept in step with the button's own text.
local MIRRORED = {
	"Text",
	"TextSize",
	"TextColor3",
	"TextScaled",
	"TextWrapped",
	"TextXAlignment",
	"TextYAlignment",
	"RichText",
	"LineHeight",
	"TextTruncate",
}

local function mirrorText(button: TextButton)
	local copy = Instance.new("TextLabel")
	copy.Name = "StyledText"
	copy.BackgroundTransparency = 1
	copy.Size = UDim2.fromScale(1, 1)
	copy.ZIndex = button.ZIndex
	copy.Active = false
	copy.Selectable = false
	copy:SetAttribute(STYLED_ATTRIBUTE, true)
	copy.FontFace = UIStyle.Font
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	stroke.Color = UIStyle.Outline
	stroke.LineJoinMode = Enum.LineJoinMode.Round
	stroke.Parent = copy
	for _, property in MIRRORED do
		(copy :: any)[property] = (button :: any)[property]
		button:GetPropertyChangedSignal(property):Connect(function()
			(copy :: any)[property] = (button :: any)[property]
		end)
	end
	local function transparency()
		copy.TextTransparency = button.TextTransparency
	end
	transparency()
	button.TextTransparency = 1
	button:GetPropertyChangedSignal("TextTransparency"):Connect(function()
		if button.TextTransparency < 1 then
			copy.TextTransparency = button.TextTransparency
			button.TextTransparency = 1
		end
	end)
	button.TextStrokeTransparency = 1
	copy.Parent = button
	outlineText(copy, stroke)
end

local function hasLayout(instance: Instance): boolean
	return find(instance, "UIListLayout") ~= nil or find(instance, "UIGridLayout") ~= nil
end

-- Gloss from top to bottom (a gradient multiplies the background colour).
local function gloss(element: GuiObject, bottom: number)
	if find(element, "UIGradient") then
		return
	end
	local gradient = Instance.new("UIGradient")
	gradient.Name = "Gloss"
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(0.5, Color3.new(0.95, 0.95, 0.95)),
		ColorSequenceKeypoint.new(1, Color3.new(bottom, bottom, bottom)),
	})
	gradient.Parent = element
end

-- A dark border in the element's own colour family.
local function border(element: GuiObject, thickness: number, factor: number)
	if find(element, "UIStroke") then
		return
	end
	local stroke = Instance.new("UIStroke")
	stroke.Name = "Border"
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Thickness = thickness
	stroke.LineJoinMode = Enum.LineJoinMode.Round
	local function refresh()
		stroke.Color = darker(element.BackgroundColor3, factor)
		stroke.Transparency = math.clamp(element.BackgroundTransparency * 1.5, 0, 1)
	end
	refresh()
	element:GetPropertyChangedSignal("BackgroundColor3"):Connect(refresh)
	element:GetPropertyChangedSignal("BackgroundTransparency"):Connect(refresh)
	stroke.Parent = element
end

local function rounder(element: GuiObject, minimum: number)
	local corner = find(element, "UICorner") :: UICorner?
	if corner and corner.CornerRadius.Scale == 0 and corner.CornerRadius.Offset < minimum then
		corner.CornerRadius = UDim.new(0, minimum)
	end
end

local function styleButton(button: GuiButton)
	if button.BackgroundTransparency < 0.95 then
		border(button, 3, 0.45)
		gloss(button, 0.72)
		rounder(button, 10)
	end
	if button:IsA("TextButton") then
		button.FontFace = UIStyle.Font
		if hasLayout(button) then
			-- A copy would be laid out by the layout: outline the text itself.
			button.TextStrokeTransparency = 0
			button.TextStrokeColor3 = UIStyle.Outline
		else
			mirrorText(button)
		end
	end
end

-- Panels (big filled frames at the top of a ScreenGui) and the rows and cards
-- inside them.
local function styleFrame(frame: Frame)
	if frame.BackgroundTransparency > 0.5 then
		return
	end
	local isPanel = frame.Parent ~= nil and frame.Parent:IsA("LayerCollector")
	if isPanel then
		border(frame, 4, 0.35)
		gloss(frame, 0.8)
		rounder(frame, 16)
	elseif find(frame, "UICorner") then
		border(frame, 2, 0.55)
		rounder(frame, 8)
	end
end

local function style(instance: Instance)
	if not instance:IsA("GuiObject") or instance:GetAttribute(STYLED_ATTRIBUTE) then
		return
	end
	if instance:GetAttribute(UIStyle.SkipAttribute) then
		return
	end
	instance:SetAttribute(STYLED_ATTRIBUTE, true)
	if instance:IsA("GuiButton") then
		styleButton(instance)
	elseif instance:IsA("TextLabel") or instance:IsA("TextBox") then
		styleLabel(instance)
	elseif instance:IsA("Frame") then
		styleFrame(instance)
	end
end

-- Elements are often built before their children (corners, layouts) and
-- before their colours are final, so each is styled a frame after it appears.
local function styleSoon(instance: Instance)
	task.defer(style, instance)
end

function UIStyle.Apply(gui: LayerCollector)
	if SKIP_GUIS[gui.Name] or gui:GetAttribute(STYLED_ATTRIBUTE) then
		return
	end
	gui:SetAttribute(STYLED_ATTRIBUTE, true)
	for _, descendant in gui:GetDescendants() do
		styleSoon(descendant)
	end
	gui.DescendantAdded:Connect(styleSoon)
end

-- Styles every ScreenGui in the player's PlayerGui, now and later.
function UIStyle.Watch(playerGui: PlayerGui)
	local function onChild(child: Instance)
		if child:IsA("ScreenGui") then
			UIStyle.Apply(child)
		end
	end
	for _, child in playerGui:GetChildren() do
		onChild(child)
	end
	playerGui.ChildAdded:Connect(onChild)
end

return UIStyle
