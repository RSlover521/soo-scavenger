-- Shared presentation for Scavenger clients. This module owns no gameplay state.
local UI = {}
UI.Color = {
	Background = Color3.fromRGB(15, 19, 26),
	Surface = Color3.fromRGB(27, 34, 43),
	Raised = Color3.fromRGB(42, 53, 67),
	Button = Color3.fromRGB(46, 59, 74),
	Selected = Color3.fromRGB(24, 79, 73),
	Accent = Color3.fromRGB(83, 246, 184),
	AccentDim = Color3.fromRGB(53, 175, 137),
	Text = Color3.fromRGB(248, 251, 255),
	Muted = Color3.fromRGB(190, 205, 220),
	Warning = Color3.fromRGB(255, 205, 65),
	Error = Color3.fromRGB(241, 147, 141),
	Line = Color3.fromRGB(86, 107, 127),
	Sky = Color3.fromRGB(73, 196, 255),
	Lilac = Color3.fromRGB(187, 156, 255),
}
local color = UI.Color
UI.Space = {Small = 6, Inset = 12, Gutter = 16, Section = 24}
UI.Size = {Caption = 12, Body = 14, Heading = 20, Display = 42, Touch = 44, Icon = 20, Item = 48}
UI.Alpha = {Hud = .055, Glass = .24, Disabled = .38, Modal = .02}
UI.Radius = {Sharp = 0, Control = 8, Panel = 13, Circle = .5}
UI.Border = {Control = 1, Panel = 2, Feature = 3}
UI.Motion = {Focus = .12, Enter = .2, Exit = .18}

function UI.font(role)
	if role == "display" then return Enum.Font.GothamBlack end
	if role == "heading" then return Enum.Font.GothamBlack end
	if role == "mono" then return Enum.Font.RobotoMono end
	return Enum.Font.GothamMedium
end

function UI.make(class, parent, name, properties)
	local object = Instance.new(class)
	object.Name = name
	for key, value in pairs(properties or {}) do object[key] = value end
	object.Parent = parent
	return object
end

function UI.type(object, role, size, tint)
	object.Font = UI.font(role)
	object.TextSize = size
	object.TextColor3 = tint or color.Text
	return object
end

function UI.label(parent, name, position, size, value, tint, role, textSize)
	local object = UI.make("TextLabel", parent, name, {
		Position = position, Size = size, Text = value, TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left, BackgroundTransparency = 1,
	})
	return UI.type(object, role, textSize or UI.Size.Body, tint)
end

function UI.line(parent, name, position, size, tint)
	return UI.make("Frame", parent, name, {
		Position = position, Size = size, BackgroundColor3 = tint or color.Line,
		BorderSizePixel = 0,
	})
end

function UI.gradient(parent, name, rotation, stops)
	local keys = {}
	for _, stop in ipairs(stops) do
		table.insert(keys, NumberSequenceKeypoint.new(stop[1], stop[2]))
	end
	return UI.make("UIGradient", parent, name, {Rotation = rotation, Transparency = NumberSequence.new(keys)})
end

function UI.round(object, radius)
	local corner = object:FindFirstChildOfClass("UICorner") or UI.make("UICorner", object, "Corners")
	corner.CornerRadius = UDim.new(0, radius)
end

function UI.trim(panel, tint, thickness)
	panel.BorderSizePixel = 0
	UI.round(panel, UI.Radius.Panel)
	local outline = panel:FindFirstChildOfClass("UIStroke") or UI.make("UIStroke", panel, "Outline")
	outline.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	outline.Color = tint or color.Line
	outline.Thickness = thickness or UI.Border.Panel
	return panel
end

local panelColors = {
	Inventory = color.Sky, Market = color.Warning, Missions = color.Lilac,
	Notification = color.Warning, Inspection = color.AccentDim,
}

function UI.panel(parent, name, position, size, floating)
	local panel = UI.trim(UI.make("Frame", parent, name, {
		Position = position, Size = size, BackgroundColor3 = floating and color.Background or color.Surface,
		BackgroundTransparency = floating and UI.Alpha.Modal or UI.Alpha.Hud,
	}), panelColors[name], floating and UI.Border.Feature or UI.Border.Panel)
	if floating then
		UI.make("UIGradient", panel, "SurfaceLight", {
			Rotation = 90, Color = ColorSequence.new(color.Surface, color.Background),
		})
		panel.BackgroundColor3 = Color3.new(1, 1, 1)
	end
	return panel
end

function UI.scroll(parent, name, position, size)
	return UI.make("ScrollingFrame", parent, name, {
		Position = position, Size = size, BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 4, ScrollBarImageColor3 = color.AccentDim,
		AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
	})
end

function UI.reducedMotion()
	return game:GetService("GuiService").ReducedMotionEnabled == true
end

function UI.tween(object, duration, props, progress)
	if not progress and UI.reducedMotion() then
		for key, value in pairs(props) do object[key] = value end
		return
	end
	local ease = TweenInfo.new(duration, progress and Enum.EasingStyle.Linear or Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local tween = game:GetService("TweenService"):Create(object, ease, props)
	tween:Play()
	return tween
end

function UI.reveal(object, transparency)
	if UI.reducedMotion() then return end
	object.BackgroundTransparency = math.min(.4, transparency + .22)
	UI.tween(object, UI.Motion.Enter, {BackgroundTransparency = transparency})
end

function UI.focus(button, tint)
	UI.round(button, UI.Radius.Control)
	-- A context stroke leaves text and explicit selected/disabled fills intact.
	local outline = UI.make("UIStroke", button, "Focus", {
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = tint or color.Line, Thickness = tint and UI.Border.Panel or UI.Border.Control,
	})
	local hovered, selected = false, false
	local tween
	local function refresh()
		if tween then tween:Cancel() end
		local pressed = button.GuiState == Enum.GuiState.Press
		local focused = button.Active and (selected or pressed or hovered)
		outline.Thickness = (focused or tint) and UI.Border.Panel or UI.Border.Control
		tween = UI.tween(outline, UI.Motion.Focus, {
			Color = focused and color.Text or tint or color.Line,
			Transparency = button.Active and 0 or UI.Alpha.Disabled,
		})
	end
	button.MouseEnter:Connect(function() hovered = true; refresh() end)
	button.MouseLeave:Connect(function() hovered = false; refresh() end)
	button.SelectionGained:Connect(function() selected = true; refresh() end)
	button.SelectionLost:Connect(function() selected = false; refresh() end)
	button:GetPropertyChangedSignal("GuiState"):Connect(refresh)
	button:GetPropertyChangedSignal("Active"):Connect(refresh)
end

function UI.button(parent, name, position, size, value, callback, primary, tint)
	local button = UI.make("TextButton", parent, name, {
		Position = position, Size = size, Text = value, TextWrapped = true,
		BackgroundColor3 = primary and color.Accent or color.Button, BorderSizePixel = 0,
		AutoButtonColor = false, Selectable = true,
	})
	UI.type(button, "heading", UI.Size.Body, primary and color.Background or color.Text)
	UI.focus(button, tint or (primary and color.AccentDim))
	if callback then button.Activated:Connect(callback) end
	return button
end

function UI.state(button, enabled, selected)
	button.Active = enabled
	button.Selectable = enabled
	button.AutoButtonColor = false
	button.BackgroundColor3 = selected and color.Selected or color.Button
	button.TextColor3 = selected and color.Accent or color.Text
	button.TextTransparency = enabled and 0 or UI.Alpha.Disabled
end

function UI.artwork(parent, name, position, size, def, placeholder)
	local icon = UI.make("ImageLabel", parent, name, {
		Position = position, Size = size, BackgroundColor3 = color.Background, BorderSizePixel = 0,
		ScaleType = Enum.ScaleType.Fit, Image = placeholder,
	})
	local image = def.Image
	if type(image) == "string" and image:match("^rbxassetid://[1-9]%d*$") then
		local artwork = UI.make("ImageLabel", icon, "Artwork", {
			Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Fit,
			BackgroundTransparency = 1, Image = image,
		})
		icon.ImageTransparency = artwork.IsLoaded and 1 or 0
		return icon, artwork
	end
	return icon
end

-- Styles authored GUI trees in the saved place without replacing their objects or bindings.
function UI.authored(root)
	local function style(object)
		if object:IsA("UICorner") then
			object.CornerRadius = UDim.new(0, UI.Radius.Control)
		elseif object:IsA("UIStroke") then
			object.Color = color.Line
			object.Thickness = UI.Border.Control
		elseif object:IsA("GuiObject") then
			object.BorderSizePixel = 0
			if object.BackgroundTransparency < 1 then
				object.BackgroundColor3 = object:IsA("GuiButton") and color.Button or color.Surface
			end
			if object:IsA("TextLabel") or object:IsA("TextBox") or object:IsA("TextButton") then
				object.TextColor3 = color.Text
				object.Font = UI.font(object:IsA("TextButton") and "heading" or nil)
			end
			if object:IsA("ScrollingFrame") then object.ScrollBarImageColor3 = color.AccentDim end
		end
	end
	style(root)
	for _, object in ipairs(root:GetDescendants()) do style(object) end
end

return UI
