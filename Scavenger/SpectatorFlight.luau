-- Local free flight only. The shared camera owner supplies the render step and
-- applies the returned CFrame; this module never changes a character or camera.
local UIS = game:GetService("UserInputService")
local CAS = game:GetService("ContextActionService")

local Flight = {}
Flight.__index = Flight

local MIN_SPEED, MAX_SPEED, SPEED_STEP = 8, 160, 8
local MOUSE_SENSITIVITY = 0.0028
local PITCH_LIMIT = math.rad(85)
local ZERO = Vector3.new()
local STICK_ZERO = Vector2.new()
local keys = {
	[Enum.KeyCode.W] = "Forward", [Enum.KeyCode.S] = "Backward",
	[Enum.KeyCode.A] = "Left", [Enum.KeyCode.D] = "Right",
	[Enum.KeyCode.Space] = "Up", [Enum.KeyCode.LeftControl] = "Down",
	[Enum.KeyCode.RightControl] = "Down", [Enum.KeyCode.LeftShift] = "Fast",
	[Enum.KeyCode.RightShift] = "Fast", [Enum.KeyCode.ButtonA] = "Up",
	[Enum.KeyCode.ButtonB] = "Down", [Enum.KeyCode.ButtonL3] = "Fast",
}
local gamepadKeys = {
	[Enum.KeyCode.Thumbstick1] = true, [Enum.KeyCode.Thumbstick2] = true,
	[Enum.KeyCode.ButtonA] = true, [Enum.KeyCode.ButtonB] = true,
	[Enum.KeyCode.ButtonL3] = true,
}

local function finite(value)
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

local function deadzone(value)
	local magnitude = value.Magnitude
	if magnitude <= 0.15 then return STICK_ZERO end
	return value.Unit * math.min(1, (magnitude - 0.15) / 0.85)
end

function Flight.new(gui, ui)
	return setmetatable({
		gui = gui, ui = ui, active = false, connections = {}, held = {}, touchHeld = {},
		speed = 40, frame = CFrame.new(), velocity = ZERO,
		moveStick = STICK_ZERO, lookStick = STICK_ZERO,
	}, Flight)
end

function Flight:_Connect(signal, callback)
	table.insert(self.connections, signal:Connect(callback))
end

function Flight:_ReleaseLook()
	self.dragging = false
	UIS.MouseBehavior = Enum.MouseBehavior.Default
	UIS.MouseIconEnabled = true
end

function Flight:_ResetInput()
	table.clear(self.held)
	table.clear(self.touchHeld)
	self.lookTouch = nil
	self.moveStick = STICK_ZERO
	self.lookStick = STICK_ZERO
	self.velocity = ZERO
	self:_ReleaseLook()
end

function Flight:_Look(delta)
	self.targetYaw -= delta.X * MOUSE_SENSITIVITY
	self.targetPitch = math.clamp(self.targetPitch - delta.Y * MOUSE_SENSITIVITY, -PITCH_LIMIT, PITCH_LIMIT)
end

function Flight:_ChangeSpeed(direction)
	self.speed = math.clamp(self.speed + direction * SPEED_STEP, MIN_SPEED, MAX_SPEED)
end

function Flight:_TouchControls()
	if not UIS.TouchEnabled or not self.gui then return end
	local root = Instance.new("Frame")
	root.Name = "FreeRoamTouchControls"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromScale(1, 1)
	root.Parent = self.gui
	self.touchRoot = root
	local buttons = {}
	local function button(name, text, x, row, action, callback)
		local ui = self.ui
		local b = Instance.new("TextButton")
		b.Name = name
		b.Size = UDim2.fromOffset(44, 44)
		table.insert(buttons, {Button = b, X = x, Row = row})
		b.Text = text
		b.Font = Enum.Font.GothamBold
		b.TextSize = 15
		b.TextColor3 = Color3.fromRGB(236, 240, 224)
		b.BackgroundColor3 = Color3.fromRGB(43, 64, 63)
		b.BackgroundTransparency = 0.1
		b.BorderSizePixel = 0
		b.Parent = root
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 8)
		corner.Parent = b
		if ui then
			ui.type(b,"heading",14,ui.Color.Text)
			b.BackgroundColor3=ui.Color.Button
			b.BackgroundTransparency=ui.Alpha.Hud
			corner.CornerRadius=UDim.new(0,ui.Radius.Sharp)
		end
		if callback then
			self:_Connect(b.Activated, callback)
		else
			self:_Connect(b.InputBegan, function(input)
				if input.UserInputType == Enum.UserInputType.Touch and not UIS:GetFocusedTextBox() then
					self.touchHeld[input] = action
				end
			end)
			self:_Connect(b.InputEnded, function(input) self.touchHeld[input] = nil end)
		end
	end
	-- Two rows leave space for the HUD and keep 44px touch targets. The
	-- shared owner uses its compact panel below 430px viewport height.
	button("Forward", "↑", 60, 1, "Forward")
	button("Left", "←", 12, 2, "Left")
	button("Backward", "↓", 60, 2, "Backward")
	button("Right", "→", 108, 2, "Right")
	button("Ascend", "Up", -152, 1, "Up")
	button("Descend", "Down", -104, 1, "Down")
	button("Boost", "Fast", -56, 1, "Fast")
	button("SpeedDown", "−", -104, 2, nil, function() self:_ChangeSpeed(-1) end)
	button("SpeedUp", "+", -56, 2, nil, function() self:_ChangeSpeed(1) end)
	local function layout()
		local height = root.AbsoluteSize.Y
		local margin = height > 0 and height < 400 and 160 or 216
		for _, entry in ipairs(buttons) do
			entry.Button.Position = UDim2.new(entry.X < 0 and 1 or 0, entry.X, 1, -margin - (entry.Row == 1 and 92 or 44))
		end
	end
	self:_Connect(root:GetPropertyChangedSignal("AbsoluteSize"), layout)
	layout()
end

function Flight:Start(frame)
	if self.active then self:Stop() end
	self.active = true
	self.savedMouse = UIS.MouseBehavior
	self.savedIcon = UIS.MouseIconEnabled
	if typeof(frame) ~= "CFrame" or not finite(frame.Position.X) or not finite(frame.Position.Y)
		or not finite(frame.Position.Z) or not finite(frame.LookVector.Y) then
		frame = CFrame.new(0, 140, 0)
	end
	self.frame = frame
	self.position = frame.Position
	self.targetPitch = math.asin(math.clamp(frame.LookVector.Y, -1, 1))
	self.targetYaw = math.atan2(-frame.LookVector.X, -frame.LookVector.Z)
	self.pitch, self.yaw = self.targetPitch, self.targetYaw
	self:_ResetInput()
	self:_TouchControls()
	-- Claim only flight gamepad controls above ordinary PlayerModule/GUI
	-- navigation, which may otherwise consume A/B or mark stick input processed.
	CAS:BindActionAtPriority("SOOSpectatorFlight", function(_, state, input)
		if UIS:GetFocusedTextBox() then self:_ResetInput(); return Enum.ContextActionResult.Pass end
		local released = state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel
		if input.KeyCode == Enum.KeyCode.Thumbstick1 then
			self.moveStick = released and STICK_ZERO or deadzone(Vector2.new(input.Position.X, input.Position.Y))
		elseif input.KeyCode == Enum.KeyCode.Thumbstick2 then
			self.lookStick = released and STICK_ZERO or deadzone(Vector2.new(input.Position.X, input.Position.Y))
		else
			self.held[input.KeyCode] = not released and keys[input.KeyCode] or nil
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.ContextActionPriority.High.Value,
		Enum.KeyCode.Thumbstick1, Enum.KeyCode.Thumbstick2,
		Enum.KeyCode.ButtonA, Enum.KeyCode.ButtonB, Enum.KeyCode.ButtonL3)
	self:_Connect(UIS.InputBegan, function(input, processed)
		if processed or UIS:GetFocusedTextBox() or gamepadKeys[input.KeyCode] then return end
		local action = keys[input.KeyCode]
		if action then self.held[input.KeyCode] = action end
		if input.KeyCode == Enum.KeyCode.Equals or input.KeyCode == Enum.KeyCode.KeypadPlus then
			self:_ChangeSpeed(1)
		elseif input.KeyCode == Enum.KeyCode.Minus or input.KeyCode == Enum.KeyCode.KeypadMinus then
			self:_ChangeSpeed(-1)
		elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
			self.dragging = true
			UIS.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
			UIS.MouseIconEnabled = false
		elseif input.UserInputType == Enum.UserInputType.Touch and not self.lookTouch then
			-- Unprocessed touches belong to the world, never the flight or HUD
			-- buttons. Any free world area can be dragged to look around.
			self.lookTouch = input
			self.lookPosition = Vector2.new(input.Position.X, input.Position.Y)
		end
	end)
	self:_Connect(UIS.InputEnded, function(input)
		if gamepadKeys[input.KeyCode] then return end
		self.held[input.KeyCode] = nil
		self.touchHeld[input] = nil
		if input.UserInputType == Enum.UserInputType.MouseButton2 then self:_ReleaseLook() end
		if input == self.lookTouch then self.lookTouch = nil end
	end)
	self:_Connect(UIS.InputChanged, function(input, processed)
		-- CAS exclusively owns gamepad state. Its sunk events also arrive here
		-- as processed input and must never clear a stick set by its callback.
		if UIS:GetFocusedTextBox() or gamepadKeys[input.KeyCode] then return end
		if input.UserInputType == Enum.UserInputType.MouseMovement and self.dragging then
			self:_Look(Vector2.new(input.Delta.X, input.Delta.Y))
		elseif input == self.lookTouch then
			local position = Vector2.new(input.Position.X, input.Position.Y)
			self:_Look(position - self.lookPosition)
			self.lookPosition = position
		end
	end)
	self:_Connect(UIS.WindowFocusReleased, function() self:_ResetInput() end)
	self:_Connect(UIS.TextBoxFocused, function() self:_ResetInput() end)
	self:_Connect(UIS.GamepadDisconnected, function() self:_ResetInput() end)
end

function Flight:Step(dt)
	if not self.active or not finite(dt) or dt <= 0 then return self.frame end
	dt = math.min(dt, 0.1)
	if UIS:GetFocusedTextBox() then self:_ResetInput() end
	local actions = {}
	for _, action in pairs(self.held) do actions[action] = true end
	for _, action in pairs(self.touchHeld) do actions[action] = true end
	self.targetYaw -= self.lookStick.X * math.rad(150) * dt
	self.targetPitch = math.clamp(self.targetPitch + self.lookStick.Y * math.rad(110) * dt, -PITCH_LIMIT, PITCH_LIMIT)
	local turnBlend = 1 - math.exp(-22 * dt)
	self.yaw += (self.targetYaw - self.yaw) * turnBlend
	self.pitch += (self.targetPitch - self.pitch) * turnBlend
	local rotation = CFrame.fromOrientation(self.pitch, self.yaw, 0)
	local x = (actions.Right and 1 or 0) - (actions.Left and 1 or 0) + self.moveStick.X
	local z = (actions.Forward and 1 or 0) - (actions.Backward and 1 or 0) + self.moveStick.Y
	local y = (actions.Up and 1 or 0) - (actions.Down and 1 or 0)
	local direction = rotation.RightVector * x + rotation.LookVector * z + Vector3.new(0, y, 0)
	if direction.Magnitude > 1 then direction = direction.Unit end
	local speed = actions.Fast and math.min(self.speed * 3, 320) or self.speed
	self.velocity = self.velocity:Lerp(direction * speed, 1 - math.exp(-12 * dt))
	self.position += self.velocity * dt
	self.frame = CFrame.new(self.position) * rotation
	return self.frame
end

function Flight:GetSpeed()
	return self.speed
end

function Flight:Stop()
	if not self.active then return end
	self.active = false
	CAS:UnbindAction("SOOSpectatorFlight")
	for _, connection in ipairs(self.connections) do connection:Disconnect() end
	table.clear(self.connections)
	self:_ResetInput()
	if self.touchRoot then self.touchRoot:Destroy(); self.touchRoot = nil end
	UIS.MouseBehavior = self.savedMouse
	UIS.MouseIconEnabled = self.savedIcon
	self.savedMouse, self.savedIcon = nil, nil
end

function Flight:Destroy()
	self:Stop()
	self.gui = nil
end

return Flight
