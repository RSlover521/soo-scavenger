local UI = {}
UI.Theme = {
	Background = Color3.fromRGB(15, 20, 21),
	Surface = Color3.fromRGB(24, 32, 34),
	Raised = Color3.fromRGB(33, 43, 45),
	Border = Color3.fromRGB(58, 75, 77),
	Text = Color3.fromRGB(237, 241, 232),
	Muted = Color3.fromRGB(165, 184, 184),
	Accent = Color3.fromRGB(158, 222, 190),
	Active = Color3.fromRGB(48, 76, 65),
	Warning = Color3.fromRGB(246, 197, 125),
	Error = Color3.fromRGB(255, 157, 147),
	Gap = 10,
	Padding = 16,
	Radius = 6,
	Target = 44,
	Transition = 0.16,
	Font = Enum.Font.GothamMedium,
	Bold = Enum.Font.GothamBold,
}
local T = UI.Theme

function UI.New(class, name, parent, props)
	local item = Instance.new(class)
	item.Name = name
	for key, value in pairs(props or {}) do item[key] = value end
	item.Parent = parent
	return item
end

function UI.Panel(parent, name, color)
	return UI.New("Frame", name, parent, {BackgroundColor3 = color or T.Surface, BorderSizePixel = 0})
end

function UI.Stack(parent, gap, horizontal)
	return UI.New("UIListLayout", "Layout", parent, {
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, gap or T.Gap),
		FillDirection = horizontal and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical,
	})
end

function UI.Style(frame)
	UI.New("UICorner", "Corners", frame, {CornerRadius = UDim.new(0, T.Radius)})
	UI.New("UIStroke", "Border", frame, {Color = T.Border, Transparency = 0.22, ApplyStrokeMode = Enum.ApplyStrokeMode.Border})
end

function UI.Pad(frame, pad)
	local inset = UDim.new(0, pad or T.Padding)
	UI.New("UIPadding", "Padding", frame, {PaddingTop = inset, PaddingBottom = inset, PaddingLeft = inset, PaddingRight = inset})
end

function UI.Text(parent, name, text, size, color, bold)
	return UI.New("TextLabel", name, parent, {
		Size = UDim2.new(1, 0, 0, size + 5), AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1, Text = text, TextSize = size, TextColor3 = color or T.Text,
		Font = bold and T.Bold or T.Font, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
	})
end

function UI.Enable(button, enabled)
	button.Active = enabled
	button.Selectable = enabled
	button.AutoButtonColor = enabled
	button.TextColor3 = enabled and T.Text or T.Muted
end

function UI.Button(parent, name, text, callback, primary)
	local button = UI.New("TextButton", name, parent, {
		Size = UDim2.new(1, 0, 0, T.Target), BackgroundColor3 = primary and T.Active or T.Raised,
		BorderSizePixel = 0, Font = T.Bold, Text = text, TextWrapped = true, TextSize = 14,
		TextColor3 = T.Text, Modal = true,
	})
	UI.Style(button)
	UI.Enable(button, callback ~= nil)
	if callback then
		button.Activated:Connect(function()
			if button.Active then callback() end
		end)
	end
	return button
end

function UI.Scroll(parent, name, horizontal)
	return UI.New("ScrollingFrame", name, parent, {
		BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.new(),
		AutomaticCanvasSize = horizontal and Enum.AutomaticSize.X or Enum.AutomaticSize.Y,
		ScrollingDirection = horizontal and Enum.ScrollingDirection.X or Enum.ScrollingDirection.Y,
		ScrollBarThickness = 4, ScrollBarImageColor3 = T.Muted, Active = true, Selectable = false,
	})
end

function UI.Card(parent, name, title, description, tone)
	local card = UI.Panel(parent, name)
	card.Size = UDim2.new(1, -4, 0, 0)
	card.AutomaticSize = Enum.AutomaticSize.Y
	card.LayoutOrder = #parent:GetChildren()
	UI.Style(card)
	UI.Pad(card)
	UI.Stack(card)
	UI.Text(card, "Heading", title, 19, tone, true).LayoutOrder = 1
	if description and description ~= "" then UI.Text(card, "Description", description, 14, T.Muted).LayoutOrder = 2 end
	return card
end

function UI.Action(card, name, text, callback, primary)
	local button = UI.Button(card, name, text, callback, primary)
	button.LayoutOrder = #card:GetChildren()
	return button
end

function UI.Cash(amount)
	return tostring(amount) .. " Cash"
end

return UI
