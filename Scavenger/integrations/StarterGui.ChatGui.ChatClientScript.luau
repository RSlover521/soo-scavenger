-- ChatClientScript (LocalScript INSIDE ChatGui in StarterGui)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local StarterGui = game:GetService("StarterGui")

local LocalPlayer = Players.LocalPlayer
local UI = ReplicatedStorage:GetAttribute("GameMode") == "Scavenger"
	and require(ReplicatedStorage:WaitForChild("Scavenger"):WaitForChild("UI"))
local palette = UI and UI.Color

-- Configuration
local MAX_MESSAGES = 50
local BUBBLE_DURATION = 6
local MAX_BUBBLES = 3
local MAX_BUBBLE_HEIGHT = 6
local BUBBLE_SPACING = 2.2
local BASE_OFFSET = 2.5
local KEY_OPEN_CHAT = Enum.KeyCode.T
local KEY_HIDE_CHAT = Enum.KeyCode.H
local MESSAGE_SOUND_ID = "rbxassetid://134446062963346"

-- State
local isChatFocused = false
local tKeyPressed = false
local processedMessageIds = {}
local playerBubbles = {}

-- Disable default Roblox chat
pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, false)
end)

-- Get GUI elements (script is inside ChatGui)
local ChatGui = script.Parent
local ChatFrame = ChatGui:WaitForChild("ChatFrame")
local DragBar = ChatFrame:WaitForChild("DragBar")
local MessageContainer = ChatFrame:WaitForChild("MessageContainer")
local InputFrame = ChatFrame:WaitForChild("InputFrame")
local ChatInput = InputFrame:WaitForChild("ChatInput")
local ClickToType = InputFrame:WaitForChild("ClickToType")

-- Set Chat Frame to start VISIBLE by default
ChatFrame.Visible = not UI
if UI then UI.authored(ChatGui);UI.trim(ChatFrame) end

-- Create Message Sound Programmatically
local ChatNotificationSound = Instance.new("Sound")
ChatNotificationSound.Name = "ChatNotificationSound"
ChatNotificationSound.SoundId = MESSAGE_SOUND_ID
ChatNotificationSound.Volume = 0.4
ChatNotificationSound.Parent = ChatGui
local ChatFallbackSound = Instance.new("Sound")
ChatFallbackSound.Name = "ChatNotificationFallback"
ChatFallbackSound.SoundId = "rbxasset://sounds/volume_slider.ogg"
ChatFallbackSound.Volume = 0.2
ChatFallbackSound.PlaybackSpeed = 1.3
ChatFallbackSound.Parent = ChatGui

-- Create Chat Toggle Icon Programmatically
local ChatToggleButton = Instance.new("ImageButton")
ChatToggleButton.Name = "ChatToggleButton"
ChatToggleButton.Size = UDim2.new(0, 38, 0, 38)
ChatToggleButton.Position = UDim2.new(0, 15, 0, 15)
ChatToggleButton.BackgroundColor3 = (UI and palette.Surface or Color3.fromRGB(30, 30, 30))
ChatToggleButton.BackgroundTransparency = 1
ChatToggleButton.Image = "rbxassetid://71728473102054"
ChatToggleButton.ScaleType = Enum.ScaleType.Fit
ChatToggleButton.Active = true
ChatToggleButton.ZIndex = 100

local buttonCorner = Instance.new("UICorner")
buttonCorner.CornerRadius = UDim.new(0, 0)
buttonCorner.Parent = ChatToggleButton

local buttonStroke = Instance.new("UIStroke")
buttonStroke.Color = (UI and palette.Accent or Color3.fromRGB(85, 255, 127))
buttonStroke.Thickness = 1.5
buttonStroke.Transparency = 1
buttonStroke.Parent = ChatToggleButton

ChatToggleButton.Parent = ChatGui

-- Create a dedicated Close Window button on the DragBar for Mobile users
local CloseWindowButton = Instance.new("TextButton")
CloseWindowButton.Name = "CloseWindowButton"
CloseWindowButton.BackgroundTransparency = 1
CloseWindowButton.Text = "✕"
CloseWindowButton.TextColor3 = (UI and palette.Text or Color3.fromRGB(255, 90, 90))
CloseWindowButton.Font = Enum.Font.Oswald
CloseWindowButton.ZIndex = 10
CloseWindowButton.Parent = DragBar
if UI then
	ChatToggleButton.Size=UDim2.fromOffset(44,44)
	local function moveChatToggle()
		local staging=ChatGui.Parent:GetAttribute("ScavengerStagingVisible")
		ChatToggleButton.Position=staging and UDim2.new(1,-54,0,61) or UDim2.new(1,-56,0,62)
	end
	moveChatToggle()
	ChatGui.Parent:GetAttributeChangedSignal("ScavengerStagingVisible"):Connect(moveChatToggle)
	ChatToggleButton.AnchorPoint=Vector2.new(0,0)
	UI.type(CloseWindowButton,"heading",15)
end

-- Wait for Remotes
local ChatRemotes = ReplicatedStorage:WaitForChild("ChatRemotes")
local SendMessage = ChatRemotes:WaitForChild("SendMessage")
local ReceiveMessage = ChatRemotes:WaitForChild("ReceiveMessage")

print("Chat Client: Elements loaded!")

--================================
-- INPUT FOCUS LOGIC
--================================

local function openChat(fromKey)
	if isChatFocused then return end
	ChatFrame.Visible = true
	isChatFocused = true
	tKeyPressed = fromKey or false
	ClickToType.Visible = false
	ChatInput.Visible = true
	ChatInput.Text = ""
	ChatInput:CaptureFocus()
end

local function closeChat()
	isChatFocused = false
	tKeyPressed = false
	ChatInput:ReleaseFocus()
	ChatInput.Visible = false
	ChatInput.Text = ""
	ClickToType.Visible = true
end

--================================
-- TOGGLE CHAT VISIBILITY
--================================

local function toggleChatWindow()
	if ChatFrame.Visible then
		ChatFrame.Visible = false
		if isChatFocused then
			closeChat()
		end
	else
		ChatFrame.Visible = true
	end
end

-- Using .Activated instead of MouseButton1Click for perfect Mobile response
ChatToggleButton.Activated:Connect(toggleChatWindow)
CloseWindowButton.Activated:Connect(toggleChatWindow)

--================================
-- RESPONSIVE UI (MOBILE JOYSTICK OPTIMIZED)
--================================

local function isSmallScreen()
	local camera = workspace.CurrentCamera
	if not camera then return false end
	local viewportSize = camera.ViewportSize
	return viewportSize.X < 700 or viewportSize.Y < 500
end

local function isMobileDevice()
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end

-- Place this function ABOVE updateUISize()
local function getScaledTextSize()
	local camera = workspace.CurrentCamera
	if not camera then return 18 end
	local baseSize = (camera.ViewportSize.Y / 1080) * 26
	return math.clamp(math.round(baseSize), 16, 30)
end

local function updateUISize()
	local smallScreen = isSmallScreen()
	local mobile = isMobileDevice()
	local scaledSize = getScaledTextSize()

	if smallScreen or mobile then
		-- MOBILE LAYOUT
		ChatFrame.AnchorPoint = Vector2.new(0, 0)

		-- Changed Y-offset from 60 down to 15 to move the chat box higher up
		ChatFrame.Position = UDim2.new(0, 10, 0, 15)
		ChatFrame.Size = UDim2.new(0, 300, 0, 200)

		ChatInput.TextSize = scaledSize
		ClickToType.TextSize = scaledSize
		ClickToType.Text = "Tap here to chat..."

		DragBar.Size = UDim2.new(1, 0, 0, 22)
		local dragLabel = DragBar:FindFirstChild("DragLabel")
		if dragLabel then dragLabel.TextSize = 14 end

		CloseWindowButton.Size = UDim2.new(0, 22, 1, 0)
		CloseWindowButton.Position = UDim2.new(1, -26, 0, 0)
		CloseWindowButton.TextSize = 16

		-- Made the container shorter to make room for the higher input box
		MessageContainer.Position = UDim2.new(0, 4, 0, 26)
		MessageContainer.Size = UDim2.new(1, -8, 1, -82)

		InputFrame.Size = UDim2.new(1, -8, 0, 32)
		-- Changed Y offset from -4 to -24 to push the input box higher
		InputFrame.Position = UDim2.new(0, 4, 1, -34)
	else
		-- PC LAYOUT (Remains the same)
		ChatFrame.AnchorPoint = Vector2.new(0, 1)
		ChatFrame.Position = UDim2.new(0, 10, 1, -10)
		ChatFrame.Size = UDim2.new(0, 450, 0, 300)

		ChatInput.TextSize = scaledSize
		ClickToType.TextSize = scaledSize
		ClickToType.Text = "Click here or press T to chat..."

		DragBar.Size = UDim2.new(1, 0, 0, 26)
		local dragLabel = DragBar:FindFirstChild("DragLabel")
		if dragLabel then dragLabel.TextSize = 16 end

		CloseWindowButton.Size = UDim2.new(0, 26, 1, 0)
		CloseWindowButton.Position = UDim2.new(1, -30, 0, 0)
		CloseWindowButton.TextSize = 18

		MessageContainer.Position = UDim2.new(0, 5, 0, 31)
		MessageContainer.Size = UDim2.new(1, -10, 1, -77)
		InputFrame.Size = UDim2.new(1, -10, 0, 40)
		InputFrame.Position = UDim2.new(0, 5, 1, -5)
	end
end

task.defer(updateUISize)

if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateUISize)
end

--================================
-- CHAT BUBBLES
--================================

local function removeBubble(userId, bubbleGui, instant)
	if not bubbleGui or not bubbleGui.Parent then return end

	if instant then
		bubbleGui:Destroy()
		return
	end

	local bubbleFrame = bubbleGui:FindFirstChild("BubbleFrame")
	if not bubbleFrame then
		bubbleGui:Destroy()
		return
	end

	local messageLabel = bubbleFrame:FindFirstChild("Message")
	local stroke = bubbleFrame:FindFirstChildOfClass("UIStroke")
	local tail = bubbleFrame:FindFirstChild("Tail")

	local fadeInfo = TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In)

	TweenService:Create(bubbleFrame, fadeInfo, {BackgroundTransparency = 1}):Play()
	if messageLabel then TweenService:Create(messageLabel, fadeInfo, {TextTransparency = 1}):Play() end
	if stroke then TweenService:Create(stroke, fadeInfo, {Transparency = 1}):Play() end
	if tail then TweenService:Create(tail, fadeInfo, {BackgroundTransparency = 1}):Play() end

	task.delay(0.3, function()
		if bubbleGui and bubbleGui.Parent then bubbleGui:Destroy() end
	end)
end

local function updateBubblePositions(userId)
	if not playerBubbles[userId] then return end

	local bubbles = playerBubbles[userId]
	local toRemove = {}

	for i, bubbleData in ipairs(bubbles) do
		local bubbleGui = bubbleData.gui
		if bubbleGui and bubbleGui.Parent then
			local newOffset = BASE_OFFSET + ((i - 1) * BUBBLE_SPACING)
			if newOffset > MAX_BUBBLE_HEIGHT then
				table.insert(toRemove, i)
				removeBubble(userId, bubbleGui, false)
			else
				local tweenInfo = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
				TweenService:Create(bubbleGui, tweenInfo, {StudsOffset = Vector3.new(0, newOffset, 0)}):Play()
			end
		else
			table.insert(toRemove, i)
		end
	end

	for i = #toRemove, 1, -1 do
		table.remove(bubbles, toRemove[i])
	end
end

local function createChatBubble(player, message)
	if not player or not player.Character then return end

	local head = player.Character:FindFirstChild("Head")
	if not head then return end

	local userId = player.UserId

	if not playerBubbles[userId] then
		playerBubbles[userId] = {}
	end

	-- Replace these two lines:
	local bubbleTextSize = getScaledTextSize()
	local maxBubbleWidth = (isSmallScreen() or isMobileDevice()) and 240 or 350

	local bubbleGui = Instance.new("BillboardGui")
	bubbleGui.Name = "ChatBubble"
	bubbleGui.Adornee = head
	bubbleGui.Size = UDim2.new(0, 200, 0, 50)
	bubbleGui.StudsOffset = Vector3.new(0, BASE_OFFSET, 0)
	bubbleGui.AlwaysOnTop = false
	bubbleGui.MaxDistance = 50
	bubbleGui.Parent = head

	local bubbleFrame = Instance.new("Frame")
	bubbleFrame.Name = "BubbleFrame"
	bubbleFrame.Size = UDim2.new(1, 0, 1, 0)
	bubbleFrame.BackgroundColor3 = (UI and palette.Surface or Color3.fromRGB(30, 30, 30))
	bubbleFrame.BackgroundTransparency = 1
	bubbleFrame.BorderSizePixel = 0
	bubbleFrame.Parent = bubbleGui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 0)
	corner.Parent = bubbleFrame

	local stroke = Instance.new("UIStroke")
	stroke.Color = (UI and palette.Accent or Color3.fromRGB(85, 255, 127))
	stroke.Thickness = 2
	stroke.Transparency = 1
	stroke.Parent = bubbleFrame

	local messageLabel = Instance.new("TextLabel")
	messageLabel.Name = "Message"
	messageLabel.Size = UDim2.new(1, -16, 1, -8)
	messageLabel.Position = UDim2.new(0, 8, 0, 4)
	messageLabel.BackgroundTransparency = 1
	messageLabel.Font = Enum.Font.Oswald
	messageLabel.Text = message
	messageLabel.TextColor3 = UI and palette.Text or Color3.fromRGB(255, 255, 255)
	messageLabel.TextSize = bubbleTextSize
	messageLabel.TextWrapped = true
	messageLabel.TextXAlignment = Enum.TextXAlignment.Center
	messageLabel.TextYAlignment = Enum.TextYAlignment.Center
	messageLabel.TextTransparency = 1
	messageLabel.Parent = bubbleFrame

	local tail = Instance.new("Frame")
	tail.Name = "Tail"
	tail.Size = UDim2.new(0, 12, 0, 12)
	tail.Position = UDim2.new(0.5, -6, 1, -2)
	tail.Rotation = 45
	tail.BackgroundColor3 = (UI and palette.Surface or Color3.fromRGB(30, 30, 30))
	tail.BackgroundTransparency = 1
	tail.BorderSizePixel = 0
	tail.ZIndex = 0
	tail.Parent = bubbleFrame

	local tailCorner = Instance.new("UICorner")
	tailCorner.CornerRadius = UDim.new(0, 0)
	tailCorner.Parent = tail

	-- Fade in
	local appearInfo = TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	TweenService:Create(bubbleFrame, appearInfo, {BackgroundTransparency = 0.15}):Play()
	TweenService:Create(messageLabel, appearInfo, {TextTransparency = 0}):Play()
	TweenService:Create(stroke, appearInfo, {Transparency = 0.3}):Play()
	TweenService:Create(tail, appearInfo, {BackgroundTransparency = 0.15}):Play()

	-- Auto-size
	task.spawn(function()
		task.wait(0.05)
		if not bubbleGui.Parent then return end
		local textBounds = messageLabel.TextBounds
		local width = math.clamp(textBounds.X + 24, 60, maxBubbleWidth)
		local height = math.clamp(textBounds.Y + 16, 30, 100)
		bubbleGui.Size = UDim2.new(0, width, 0, height)
	end)

	-- Add to list
	table.insert(playerBubbles[userId], 1, {gui = bubbleGui, createdAt = tick()})
	updateBubblePositions(userId)

	-- Remove excess bubbles
	while #playerBubbles[userId] > MAX_BUBBLES do
		local old = table.remove(playerBubbles[userId])
		if old and old.gui then removeBubble(userId, old.gui, false) end
	end

	-- Auto-remove after duration
	task.spawn(function()
		task.wait(BUBBLE_DURATION)
		if not bubbleGui.Parent then return end

		if playerBubbles[userId] then
			for i, data in ipairs(playerBubbles[userId]) do
				if data.gui == bubbleGui then
					table.remove(playerBubbles[userId], i)
					break
				end
			end
		end

		removeBubble(userId, bubbleGui, false)
		updateBubblePositions(userId)
	end)
end

-- Cleanup on player leave
Players.PlayerRemoving:Connect(function(player)
	if playerBubbles[player.UserId] then
		for _, data in ipairs(playerBubbles[player.UserId]) do
			if data.gui then data.gui:Destroy() end
		end
		playerBubbles[player.UserId] = nil
	end
end)

--================================
-- DRAGGING
--================================

local isDragging = false
local dragStart, startPos

DragBar.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		isDragging = true
		dragStart = input.Position
		startPos = ChatFrame.Position
		DragBar.BackgroundTransparency = 0.1
	end
end)

DragBar.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		isDragging = false
		DragBar.BackgroundTransparency = 0.3
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if isDragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		local delta = input.Position - dragStart
		local screenSize = ChatGui.AbsoluteSize
		local frameSize = ChatFrame.AbsoluteSize
		local newX = math.clamp(startPos.X.Offset + delta.X, 0, screenSize.X - frameSize.X)
		local newY = math.clamp(startPos.Y.Offset + delta.Y, 0, screenSize.Y - frameSize.Y)
		ChatFrame.Position = UDim2.new(0, newX, 0, newY)
	end
end)

--================================
-- MESSAGES
--================================

local function getScaledTextSize()
	local camera = workspace.CurrentCamera
	if not camera then return 18 end
	-- Scales text smoothly based on screen resolution (min 16, max 30)
	local baseSize = (camera.ViewportSize.Y / 1080) * 26
	return math.clamp(math.round(baseSize), 16, 30)
end

local function createMessageLabel(username, message, isSystem, nameColor)
	local messageFrame = Instance.new("Frame")
	messageFrame.Name = isSystem and "SystemMessage" or "MessageFrame"
	messageFrame.Size = UDim2.new(1, 0, 0, 0)
	messageFrame.AutomaticSize = Enum.AutomaticSize.Y
	messageFrame.BackgroundTransparency = 1
	messageFrame.LayoutOrder = #MessageContainer:GetChildren()

	local textLabel = Instance.new("TextLabel")
	textLabel.Name = "MessageText"
	textLabel.Size = UDim2.new(1, 0, 0, 0)
	textLabel.AutomaticSize = Enum.AutomaticSize.Y
	textLabel.BackgroundTransparency = 1
	textLabel.Font = Enum.Font.Oswald
	-- Find this line and replace it:
	textLabel.TextSize = getScaledTextSize()
	textLabel.TextXAlignment = Enum.TextXAlignment.Left
	textLabel.TextYAlignment = Enum.TextYAlignment.Top
	textLabel.TextWrapped = true
	textLabel.RichText = true

	if isSystem then
		textLabel.Text = '<font color="rgb(255, 255, 100)">[System] ' .. message .. '</font>'
	else
		local color = nameColor or (UI and palette.Accent or Color3.fromRGB(85, 255, 127))
		local r = math.floor(color.R * 255 + 0.5)
		local g = math.floor(color.G * 255 + 0.5)
		local b = math.floor(color.B * 255 + 0.5)
		textLabel.Text = string.format(
			'<font color="rgb(%d, %d, %d)">&lt;%s&gt;</font> : <font color="rgb(255, 255, 255)">%s</font>',
			r, g, b, username, message
		)
	end

	textLabel.Parent = messageFrame
	messageFrame.Parent = MessageContainer

	-- Remove old messages
	local frames = {}
	for _, child in ipairs(MessageContainer:GetChildren()) do
		if child:IsA("Frame") then table.insert(frames, child) end
	end
	while #frames > MAX_MESSAGES do
		frames[1]:Destroy()
		table.remove(frames, 1)
	end

	-- Scroll to bottom
	task.spawn(function()
		task.wait(0.05)
		MessageContainer.CanvasPosition = Vector2.new(0, MessageContainer.AbsoluteCanvasSize.Y)
	end)
end

local function systemMessage(text)
	createMessageLabel("", text, true)
end

--================================
-- KEYBOARD/TOUCH INPUT HANDLING
--================================

local function sendMessage()
	local message = ChatInput.Text:gsub("^%s*(.-)%s*$", "%1")
	if message ~= "" and #message <= 200 then
		SendMessage:FireServer(message)
	end
	closeChat()
end

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then return end

	if input.KeyCode == KEY_OPEN_CHAT then
		if not isChatFocused then
			openChat(true)
		end
	elseif input.KeyCode == KEY_HIDE_CHAT then
		toggleChatWindow()
	elseif input.KeyCode == Enum.KeyCode.Escape then
		if isChatFocused then
			closeChat()
		end
	end
end)

-- Robustly intercepts the 't' key so it doesn't print inside the box upon opening
ChatInput:GetPropertyChangedSignal("Text"):Connect(function()
	if tKeyPressed then
		local currentText = ChatInput.Text
		if #currentText > 0 then
			if currentText:sub(1, 1):lower() == "t" then
				ChatInput.Text = currentText:sub(2)
			end
			tKeyPressed = false
		end
	end
end)

-- Using .Activated instead of MouseButton1Click for perfect Mobile response
ClickToType.Activated:Connect(function()
	openChat(false)
end)

ChatInput.FocusLost:Connect(function(enterPressed)
	if enterPressed then sendMessage() else closeChat() end
end)

--================================
-- RECEIVE MESSAGES
--================================

ReceiveMessage.OnClientEvent:Connect(function(messageId, userId, username, message)
	if processedMessageIds[messageId] then
		return
	end

	processedMessageIds[messageId] = true

	local count = 0
	for _ in pairs(processedMessageIds) do count = count + 1 end
	if count > 100 then
		processedMessageIds = {[messageId] = true}
	end

	if not ChatNotificationSound.Playing and not ChatFallbackSound.Playing then
		local sound = if ChatNotificationSound.IsLoaded then ChatNotificationSound else ChatFallbackSound
		sound:Play()
	end

	if userId == 0 then
		systemMessage(message)
		return
	end

	-- Look up the sender's team color for their name
	local senderPlayer = Players:GetPlayerByUserId(userId)
	local nameColor = nil
	if senderPlayer and senderPlayer.Team and not senderPlayer.Neutral then
		nameColor = senderPlayer.Team.TeamColor.Color
	end

	createMessageLabel(username, message, false, nameColor)

	if senderPlayer then
		createChatBubble(senderPlayer, message)
	end
end)

-- Welcome System Message
systemMessage("Press T to Chat | Press H to Hide")

print("Chat Client fully initialized with responsive Mobile toggles!")
