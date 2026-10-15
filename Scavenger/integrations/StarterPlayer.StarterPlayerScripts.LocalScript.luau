local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local inFirstPerson = false
local currentIndex = 1
local debounce = false

-- Reset inFirstPerson on respawn so auto-equip fires again after death
player.CharacterAdded:Connect(function()
	inFirstPerson = false
end)


-- FIRST PERSON CHECK (Bulletproof method)
local function isFirstPerson()
	local char = player.Character
	if not char then return false end

	local head = char:FindFirstChild("Head")
	if not head then return false end

	-- Roblox automatically sets this above 0.5 when you zoom entirely in
	return head.LocalTransparencyModifier > 0.5
end

-- Get tools from BOTH Character and Backpack to maintain correct count
-- Uses SlotOrder attribute from inv mobile's CustomMobileHotbar ScreenGui
local function getTools()
	local char = player.Character
	local backpack = player:FindFirstChild("Backpack")
	if not char or not backpack then return {} end

	-- Build a lookup of all tools by name
	local toolMap = {}
	for _, v in ipairs(char:GetChildren()) do
		if v:IsA("Tool") then toolMap[v.Name] = v end
	end
	for _, v in ipairs(backpack:GetChildren()) do
		if v:IsA("Tool") then toolMap[v.Name] = v end
	end

	-- Try to use the slot order from inv mobile's ScreenGui attribute
	local playerGui = player:FindFirstChild("PlayerGui")
	local hotbarGui = playerGui and playerGui:FindFirstChild("CustomMobileHotbar")
	local slotOrder = hotbarGui and hotbarGui:GetAttribute("SlotOrder")

	if slotOrder and slotOrder ~= "" then
		local orderedTools = {}
		for _, name in ipairs(string.split(slotOrder, ",")) do
			if name ~= "" and toolMap[name] then
				table.insert(orderedTools, toolMap[name])
				toolMap[name] = nil
			end
		end
		-- Append any tools not in the slot order
		for _, tool in pairs(toolMap) do
			table.insert(orderedTools, tool)
		end
		return orderedTools
	end

	-- Fallback: alphabetical sort if SlotOrder attribute is missing
	local tools = {}
	for _, tool in pairs(toolMap) do
		table.insert(tools, tool)
	end
	table.sort(tools, function(a, b)
		return a.Name < b.Name
	end)
	return tools
end

-- Equip tool safely using Humanoid methods
local function equip(index)
	if player:GetAttribute("SOOSpectating") then return end
	local char = player.Character
	if not char then return end

	local humanoid = char:FindFirstChildOfClass("Humanoid")
	if not humanoid then return end

	local tools = getTools()
	if #tools == 0 then return end

	-- WRAP AROUND LOGIC (Feels much smoother than a hard clamp)
	if index > #tools then
		currentIndex = 1
	elseif index < 1 then
		currentIndex = #tools
	else
		currentIndex = index
	end

	-- Use built-in Roblox methods for smooth transitions
	humanoid:UnequipTools()

	local toolToEquip = tools[currentIndex]
	if toolToEquip then
		humanoid:EquipTool(toolToEquip)
	end
end

-- Enter first person -> auto equip first weapon
RunService.RenderStepped:Connect(function()
	local fp = isFirstPerson()

	if fp and not inFirstPerson then
		inFirstPerson = true
		currentIndex = 1
		equip(1)
	elseif not fp and inFirstPerson then
		inFirstPerson = false
	end
end)

-- FIXED SCROLL
UIS.InputChanged:Connect(function(input, gameProcessed)
	if gameProcessed then return end -- Don't trigger if scrolling in UI/Chat
	if not inFirstPerson then return end
	if debounce then return end

	if input.UserInputType == Enum.UserInputType.MouseWheel then
		debounce = true

		local delta = input.Position.Z

		if delta > 0 then
			equip(currentIndex + 1)
		elseif delta < 0 then
			equip(currentIndex - 1)
		end

		task.wait(0.5) -- prevents scroll spam
		debounce = false
	end
end)
