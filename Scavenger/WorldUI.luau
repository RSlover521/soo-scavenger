-- Keep Roblox's prompt lifecycle and input handling. Only render the local visuals here.
local UI = require(script.Parent.UI)
local World = {}

function World.start(gui)
	local service = game:GetService("ProximityPromptService")
	local input = game:GetService("UserInputService")
	local connections, shown = {}, {}
	-- Keep each prompt's Lua reference until DescendantRemoving releases it.
	local watched = {}
	local pg = gui.Parent
	local blockers = {"ScavengerStagingVisible","ScavengerInventoryOpen","ScavengerMapOpen","ScavengerMarketOpen","ScavengerHelpOpen","ScavengerBoardOpen","ScavengerMissionsOpen","ScavengerResultsOpen","ScavengerWeaponShopOpen"}
	local function refreshVisibility()
		local visible=gui.Enabled
		for _, attribute in ipairs(blockers) do
			if pg:GetAttribute(attribute) then visible=false;break end
		end
		for prompt, record in pairs(shown) do
			record.Gui.Enabled=visible
			if not visible and record.Held then
				record.Held=nil
				prompt:InputHoldEnd()
			end
		end
	end
	table.insert(connections,gui:GetPropertyChangedSignal("Enabled"):Connect(refreshVisibility))
	for _, attribute in ipairs(blockers) do
		table.insert(connections,pg:GetAttributeChangedSignal(attribute):Connect(refreshVisibility))
	end

	local function belongs(object)
		local map = workspace:FindFirstChild("ScavengerMap")
		local extraction = workspace:FindFirstChild("PersonalExtraction")
		local guaranteed = workspace:FindFirstChild("GuaranteedExtraction")
		return (map and object:IsDescendantOf(map)) or (extraction and object:IsDescendantOf(extraction))
			or (guaranteed and object:IsDescendantOf(guaranteed))
	end

	local function prepare(object)
		if object:IsA("ProximityPrompt") and belongs(object) then
			watched[object] = object.Style
			object.Style = Enum.ProximityPromptStyle.Custom
		elseif object:IsA("BillboardGui") and belongs(object) then
			UI.authored(object)
		end
	end

	local function hide(prompt)
		local record = shown[prompt]
		if not record then return end
		shown[prompt] = nil
		for _, connection in ipairs(record.Connections) do connection:Disconnect() end
		if record.Held and prompt.Parent then prompt:InputHoldEnd() end
		if record.Tween then record.Tween:Cancel() end
		record.Gui:Destroy()
	end

	table.insert(connections, service.PromptShown:Connect(function(prompt, inputType)
		if not watched[prompt] then return end
		hide(prompt)
		local billboard = UI.make("BillboardGui", gui.Parent, "ScavengerInteraction", {
			Adornee = prompt.Parent, Size = UDim2.fromOffset(244, 64), AlwaysOnTop = true,
			MaxDistance = prompt.MaxActivationDistance + 2,
			StudsOffset = Vector3.new(0, 1.75, 0), ResetOnSpawn = false, Active = true,
		})
		local panel = UI.panel(billboard, "Prompt", UDim2.new(), UDim2.fromScale(1, 1))
		local code = inputType == Enum.ProximityPromptInputType.Gamepad and prompt.GamepadKeyCode or prompt.KeyboardKeyCode
		local key = inputType == Enum.ProximityPromptInputType.Touch and (prompt.HoldDuration > 0 and "HOLD" or "TAP") or input:GetStringForKeyCode(code)
		if key == "" then key = code.Name end
		local press = UI.button(panel, "Input", UDim2.fromOffset(6, 8), UDim2.fromOffset(52, 44), key)
		press.Selectable = false
		press.Active = prompt.ClickablePrompt or inputType == Enum.ProximityPromptInputType.Touch
		local action = UI.label(panel, "Action", UDim2.fromOffset(68, 5), UDim2.new(1, -74, 0, 25), prompt.ActionText, UI.Color.Text, "heading")
		local subject = UI.label(panel, "Object", UDim2.fromOffset(68, 30), UDim2.new(1, -74, 0, 26), prompt.ObjectText, UI.Color.Muted, "mono", 11)
		local fill = UI.line(panel, "HoldProgress", UDim2.new(0, 0, 1, -3), UDim2.fromOffset(0, 3), UI.Color.Accent)
		local record = {Gui = billboard, Connections = {}}
		shown[prompt] = record
		refreshVisibility()
		local function bind(signal, callback)
			table.insert(record.Connections, signal:Connect(callback))
		end
		bind(prompt:GetPropertyChangedSignal("ActionText"), function() action.Text = prompt.ActionText end)
		bind(prompt:GetPropertyChangedSignal("ObjectText"), function() subject.Text = prompt.ObjectText end)
		bind(prompt.PromptButtonHoldBegan, function()
			if record.Tween then record.Tween:Cancel() end
			if prompt.HoldDuration <= 0 then return end
			record.Tween = UI.tween(fill, prompt.HoldDuration, {Size = UDim2.new(1, 0, 0, 3)}, true)
		end)
		bind(prompt.PromptButtonHoldEnded, function()
			if record.Tween then record.Tween:Cancel(); record.Tween = nil end
			fill.Size = UDim2.fromOffset(0, 3)
		end)
		bind(press.InputBegan, function(event)
			if press.Active and not record.Held and (event.UserInputType == Enum.UserInputType.Touch or event.UserInputType == Enum.UserInputType.MouseButton1) then
				record.Held = event
				prompt:InputHoldBegin()
			end
		end)
		bind(input.InputEnded, function(event)
			if event == record.Held then record.Held = nil; prompt:InputHoldEnd() end
		end)
	end))
	table.insert(connections, service.PromptHidden:Connect(hide))
	table.insert(connections, workspace.DescendantAdded:Connect(prepare))
	table.insert(connections, workspace.DescendantRemoving:Connect(function(object)
		if watched[object] then hide(object); watched[object] = nil end
	end))
	local map = workspace:FindFirstChild("ScavengerMap")
	if map then for _, object in ipairs(map:GetDescendants()) do prepare(object) end end
	gui.Destroying:Connect(function()
		for _, connection in ipairs(connections) do connection:Disconnect() end
		for prompt in pairs(shown) do hide(prompt) end
		for prompt, style in pairs(watched) do if prompt.Parent then prompt.Style = style end end
	end)
end

return World
