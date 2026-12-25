--!nonstrict
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local RS = game:GetService("ReplicatedStorage")

local LocalPlayer = Players.LocalPlayer
local UIS = game:GetService("UserInputService")

-- 🛠️ QUICK CONFIGURATION
local UI = RS:GetAttribute("GameMode") == "Scavenger" and require(RS:WaitForChild("Scavenger"):WaitForChild("UI"))
local variants=UI and require(RS.Scavenger.Config).Weapons.Variants
local rarity=UI and require(RS.Scavenger:WaitForChild("RarityPresentation"))
local WEAPON_SLOTS = 4
local MAX_SLOTS = UI and WEAPON_SLOTS + 1 or WEAPON_SLOTS
local ACTIVE_COLOR = UI and UI.Color.Selected or Color3.fromRGB(138, 138, 138)  -- Blue highlight when holding an item
local INACTIVE_COLOR = UI and UI.Color.Surface or Color3.fromRGB(35, 35, 35) -- Dark gray background for empty/stored slots

-- This table survives death and remembers exactly which slot each item name belongs to!
local savedSlotLayout = {}

-- Flag to prevent savedSlotLayout cleanup during death/respawn transition
local respawning = false

-- Disable Roblox's default broken backpack UI
task.spawn(function()
	local success
	repeat
		success = pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
		end)
		task.wait()
	until success
end)

-- Create the UI completely via code so you don't have to build anything manually
-- Create the UI completely via code
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "CustomMobileHotbar"
screenGui:SetAttribute("NoClickSound", true)
screenGui.ResetOnSpawn = false 
screenGui.Parent = LocalPlayer:WaitForChild("PlayerGui")

local hotbarFrame = Instance.new("Frame")
-- SCALE: Width is 80% of screen, Height is 10% of screen height
hotbarFrame.Size = UDim2.new(0.8, 0, 0.1, 0)
-- SCALE: Positioned centered horizontally, 95% down the screen (leaving a 5% margin at the bottom)
hotbarFrame.Position = UDim2.new(0.5, 0, 0.95, 0)
hotbarFrame.AnchorPoint = Vector2.new(0.5, 1) -- Anchors from the bottom center
hotbarFrame.BackgroundTransparency = 1
hotbarFrame.Parent = screenGui

local layout = Instance.new("UIListLayout")
layout.FillDirection = Enum.FillDirection.Horizontal
layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
layout.VerticalAlignment = Enum.VerticalAlignment.Center
-- SCALE: Gap between slots is 1% of the frame's width
layout.Padding = UDim.new(0.01, 0)
layout.Parent = hotbarFrame
if UI then
	layout.Padding=UDim.new(0,6)
	hotbarFrame.Position=UDim2.new(.5,0,1,-10)
	local function resizeHotbar()
		local view=screenGui.AbsoluteSize
		local side=math.clamp(math.floor((view.X-42)/MAX_SLOTS),44,50)
		hotbarFrame.Size=UDim2.fromOffset(MAX_SLOTS*side+(MAX_SLOTS-1)*6,side)
	end
	resizeHotbar()
	screenGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resizeHotbar)
end

local equipped
if UI then
	equipped=UI.label(screenGui,"EquippedWeapon",UDim2.new(.5,-116,1,-88),UDim2.fromOffset(232,24),"",UI.Color.Text,"heading",14)
	equipped.TextXAlignment=Enum.TextXAlignment.Center
	equipped.BackgroundColor3=UI.Color.Surface
	equipped.BackgroundTransparency=.1
	equipped.Visible=false
end

-- Generate the visual slots with Image overlays
local visualSlots = {}
for i = 1, MAX_SLOTS do
	local button = Instance.new("TextButton")

	-- SCALE TRICK: RelativeYY makes the width strictly equal to the height, ensuring perfect squares regardless of screen width!
	button.SizeConstraint = Enum.SizeConstraint.RelativeYY
	button.Size = UDim2.new(1, 0, 1, 0) -- Fills 100% of the parent frame's height

	button.BackgroundColor3 = INACTIVE_COLOR
	button.TextColor3 = Color3.fromRGB(255, 255, 255)
	button.TextScaled = true -- Replaced fixed TextSize with dynamic scaling
	button.TextWrapped = true
	button.Font = Enum.Font.SourceSansBold
	button.Text = ""
	button.AutoButtonColor = true

	-- 🖼️ Create the image thumbnail frame inside the button
	local icon = Instance.new("ImageLabel")
	icon.Size = UDim2.new(1, 0, 1, 0) -- Fills the button
	icon.Position = UDim2.new(0.5, 0, 0.5, 0)
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.BackgroundTransparency = 1
	icon.ScaleType = Enum.ScaleType.Fit -- Prevents stretching inside the square
	icon.Image = ""
	icon.Parent = button

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 0) -- 10% rounded corners based on scale (change to 0,0 if you want perfectly sharp boxes)
	corner.Parent = button
	if UI then UI.type(button,"mono",13);corner.CornerRadius=UDim.new(0,UI.Radius.Sharp);UI.focus(button) end

	local stroke = Instance.new("UIStroke")
	stroke.Color = UI and UI.Color.Line or Color3.fromRGB(255, 255, 255)
	stroke.Transparency = 0.8
	stroke.Thickness = 1.5
	stroke.Parent = button

	button.Parent = hotbarFrame
	visualSlots[i] = { Button = button, Icon = icon, CurrentTool = nil, Stroke = stroke }
end

-- Function to handle equipping/unequipping when tapping a mobile slot
local function onSlotTapped(slotIndex)
	if LocalPlayer:GetAttribute("SOOSpectating") then return end
	local character = LocalPlayer.Character
	if not character then return end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then return end

	local slotData = visualSlots[slotIndex]
	local targetTool = slotData.CurrentTool

	if targetTool then
		if targetTool.Parent == character then
			-- It's already in our hands, unequip it back to the backpack
			targetTool.Parent = LocalPlayer:WaitForChild("Backpack")
		else
			-- It's in the backpack, force the character to hold it
			humanoid:EquipTool(targetTool)
		end
	end
end

-- Hook up touch/click events to the buttons
for i = 1, MAX_SLOTS do
	visualSlots[i].Button.MouseButton1Click:Connect(function()
		onSlotTapped(i)
	end)
end

-- Refresh the UI elements to match what is currently in the Backpack/Hands
local function _updateHotbarImpl()
	local character = LocalPlayer.Character
	local backpack = LocalPlayer:FindFirstChild("Backpack")

	-- Clear tool associations from the active visual slots before re-mapping
	for i = 1, MAX_SLOTS do
		visualSlots[i].CurrentTool = nil
	end

	if not backpack then return end

	-- Gather all existing tools the player owns right now
	local allTools = {}
	for _, item in ipairs(backpack:GetChildren()) do
		if item:IsA("Tool") then table.insert(allTools, item) end
	end
	if character then
		for _, item in ipairs(character:GetChildren()) do
			if item:IsA("Tool") then table.insert(allTools, item) end
		end
	end

	-- Clean up savedSlotLayout entries for tools that are no longer present
	-- Skip cleanup during respawn transition so slot positions survive death
	if not respawning then
		local currentToolNames = {}
		for _, tool in ipairs(allTools) do
			currentToolNames[tool.Name] = true
		end
		for name in pairs(savedSlotLayout) do
			if not currentToolNames[name] then
				savedSlotLayout[name] = nil
			end
		end
	end

	-- Track which slots are occupied during assignment
	local slotOccupied = {}
	for i = 1, MAX_SLOTS do
		slotOccupied[i] = false
	end

	-- Pass 1: Assign tools that have saved slots (only if slot is free)
	local unassignedTools = {}
	for _, tool in ipairs(allTools) do
		local assignedSlot = savedSlotLayout[tool.Name]
		if UI and tool:GetAttribute("SOODagger") then
			visualSlots[MAX_SLOTS].CurrentTool = tool
		elseif assignedSlot and assignedSlot <= WEAPON_SLOTS and not slotOccupied[assignedSlot] then
			visualSlots[assignedSlot].CurrentTool = tool
			slotOccupied[assignedSlot] = true
		else
			table.insert(unassignedTools, tool)
		end
	end

	-- Pass 2: Assign remaining tools to the first open slot
	for _, tool in ipairs(unassignedTools) do
		for i = 1, WEAPON_SLOTS do
			if not slotOccupied[i] then
				visualSlots[i].CurrentTool = tool
				slotOccupied[i] = true
				savedSlotLayout[tool.Name] = i
				break
			end
		end
	end

	if equipped then equipped.Visible=false end
	-- Redraw the buttons visually based on current tool states
	for i = 1, MAX_SLOTS do
		local slot = visualSlots[i]
		if UI then
			local tool=slot.CurrentTool
			local v=tool and variants[tool:GetAttribute("WeaponId") or tool.Name]
			slot.Stroke.Color=v and rarity.WeaponColor(v.Rarity) or UI.Color.Text
			if v and tool.Parent==character then
				equipped.Text=v.Label
				equipped.TextColor3=slot.Stroke.Color
				equipped.Visible=true
			end
		end
		if slot.CurrentTool then
			-- Check if the tool has an assigned image thumbnail
			if slot.CurrentTool.TextureId ~= "" then
				slot.Icon.Image = slot.CurrentTool.TextureId
				slot.Button.Text = "" -- Hide text because we have an image thumbnail!
			else
				slot.Icon.Image = "" -- No image found
				slot.Button.Text = slot.CurrentTool.Name -- Fallback to displaying text name
			end

			-- Highlight the background color dynamically if the item is actively being held
			if slot.CurrentTool.Parent == character then
				slot.Button.BackgroundColor3 = ACTIVE_COLOR
				slot.Stroke.Transparency = 0.4
				slot.Button.BackgroundTransparency=0.7
			else
				slot.Button.BackgroundColor3 = INACTIVE_COLOR
				slot.Stroke.Transparency = 0.8
				slot.Button.BackgroundTransparency=0.7
			end
		else
			-- Slot is empty, reset appearance fully
			slot.Button.Text = ""
			slot.Icon.Image = ""
			slot.Button.BackgroundColor3 = INACTIVE_COLOR
			slot.Stroke.Transparency = 0.9
			slot.Button.BackgroundTransparency=0.5
		end
	end

	-- Expose slot order as attribute for other scripts (e.g. scrollwheel LocalScript)
	local orderNames = {}
	for i = 1, MAX_SLOTS do
		local tool = visualSlots[i].CurrentTool
		table.insert(orderNames, tool and tool.Name or "")
	end
	screenGui:SetAttribute("SlotOrder", table.concat(orderNames, ","))
end

-- Debounced wrapper: coalesces rapid-fire calls into a single update
local updatePending = false
local function updateHotbar()
	if updatePending then return end
	updatePending = true
	task.defer(function()
		updatePending = false
		_updateHotbarImpl()
	end)
end

-- Watch for tools moving around or being loaded in
local function setupInventoryListeners()
	-- Helper to connect Backpack ChildAdded/ChildRemoved listeners
	local function connectBackpackListeners(backpack)
		backpack.ChildAdded:Connect(updateHotbar)
		backpack.ChildRemoved:Connect(updateHotbar)
	end

	local function connectCharacter(character)
		if not character then return end

		-- Update hotbar when items are pulled out or put away
		character.ChildAdded:Connect(updateHotbar)
		character.ChildRemoved:Connect(updateHotbar)

		local humanoid = character:WaitForChild("Humanoid")
		humanoid.Died:Connect(function()
			-- Set respawning flag so savedSlotLayout is preserved through death
			respawning = true
			updateHotbar()
			-- Clear flag after respawn window - tools should be re-given by then
			task.delay(3, function()
				respawning = false
				updateHotbar()
			end)
		end)
	end

	-- Connect to the initial Backpack
	connectBackpackListeners(LocalPlayer:WaitForChild("Backpack"))

	-- Re-connect when Backpack is recreated (on respawn)
	LocalPlayer.ChildAdded:Connect(function(child)
		if child:IsA("Backpack") then
			connectBackpackListeners(child)
			updateHotbar()
		end
	end)

	-- Listen for explicit pickup notification from ToolDropSystem
	-- (Backpack.ChildAdded may not fire when a tool moves from ServerStorage back to Backpack)
	local toolDropFolder = RS:FindFirstChild("ToolDropSystem")
	if toolDropFolder then
		local pickupEvent = toolDropFolder:FindFirstChild("ToolPickupEvent")
		if pickupEvent then
			pickupEvent.OnClientEvent:Connect(function(toolName)
				updateHotbar()
			end)
		end
	end

	LocalPlayer.CharacterAdded:Connect(function(char)
		connectCharacter(char)
		task.wait(0.2) -- Give items time to transfer from StarterPack
		updateHotbar()
	end)

	if LocalPlayer.Character then
		connectCharacter(LocalPlayer.Character)
	end

	updateHotbar()
end

setupInventoryListeners()

-- =====================================================================
-- Number key (1-5) support for weapon switching
-- =====================================================================

local numberKeys = {
	[Enum.KeyCode.One] = 1,
	[Enum.KeyCode.Two] = 2,
	[Enum.KeyCode.Three] = 3,
	[Enum.KeyCode.Four] = 4,
	[Enum.KeyCode.Five] = 5,
}

UIS.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then return end
	local slotIndex = numberKeys[input.KeyCode]
	if slotIndex and slotIndex <= MAX_SLOTS then
		onSlotTapped(slotIndex)
	end
end)
