local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local shopRemotes = ReplicatedStorage.Shop
local buyWeaponRemote = shopRemotes.BuyWeapon
local updateShopRemote = shopRemotes.UpdateShop
local sendCatalogRemote = shopRemotes:WaitForChild("SendCatalog")

-- Weapon catalog (received from server)
local WEAPON_CATALOG = {}

local currentCoins = 0
local ownedWeapons = {}

-- Colors
local BG_COLOR = Color3.fromRGB(25, 25, 30)
local CARD_COLOR = Color3.fromRGB(95, 95, 95)
local ACCENT_COLOR = Color3.fromRGB(0, 0, 0)
local TEXT_COLOR = Color3.fromRGB(235, 235, 235)
local PRICE_COLOR = Color3.fromRGB(255, 200, 50)
local OWNED_COLOR = Color3.fromRGB(80, 200, 120)
local CANT_AFFORD_COLOR = Color3.fromRGB(170, 0, 0)

-- =====================================================================
-- Build the Shop GUI
-- =====================================================================

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "WeaponShop"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.DisplayOrder = 10
screenGui.Parent = player:WaitForChild("PlayerGui")

-- Separate ScreenGui for the toggle button so it renders behind the shop frame and StatBoard
local toggleGui = Instance.new("ScreenGui")
toggleGui.Name = "WeaponShopToggle"
toggleGui.ResetOnSpawn = false
toggleGui.IgnoreGuiInset = true
toggleGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
toggleGui.DisplayOrder = 0
toggleGui.Parent = player:WaitForChild("PlayerGui")

-- Main shop window
local shopFrame = Instance.new("Frame")
shopFrame.Name = "ShopFrame"
shopFrame.Size = UDim2.new(0.9, 0, 0.8, 0)
shopFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
shopFrame.AnchorPoint = Vector2.new(0.5, 0.5)
shopFrame.BackgroundColor3 = BG_COLOR
shopFrame.Visible = false
shopFrame.Parent = screenGui

-- Cap the frame size on large screens so it doesn't get too wide/tall
local shopSizeConstraint = Instance.new("UISizeConstraint")
shopSizeConstraint.MaxSize = Vector2.new(520, 420)
shopSizeConstraint.Parent = shopFrame

local shopCorner = Instance.new("UICorner")
shopCorner.CornerRadius = UDim.new(0, 0)
shopCorner.Parent = shopFrame

local shopStroke = Instance.new("UIStroke")
shopStroke.Color = ACCENT_COLOR
shopStroke.Thickness = 2
shopStroke.Transparency = 0.5
shopStroke.Parent = shopFrame

-- Title bar
local titleBar = Instance.new("Frame")
titleBar.Name = "TitleBar"
titleBar.Size = UDim2.new(1, 0, 0, 50)
titleBar.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
titleBar.BorderSizePixel = 0
titleBar.Parent = shopFrame

local titleCorner = Instance.new("UICorner")
titleCorner.CornerRadius = UDim.new(0, 0)
titleCorner.Parent = titleBar

local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(0.5, -10, 1, 0)
titleLabel.Position = UDim2.new(0, 20, 0, 0)
titleLabel.TextScaled = true
titleLabel.BackgroundTransparency = 1
titleLabel.Text = "WEAPON SHOP"
titleLabel.Font = Enum.Font.Oswald
titleLabel.TextSize = 22
titleLabel.TextColor3 = TEXT_COLOR
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.Parent = titleBar

-- Coins display
local coinsFrame = Instance.new("Frame")
coinsFrame.Name = "CoinsFrame"
coinsFrame.Size = UDim2.new(0.35, 0, 0, 32)
coinsFrame.AnchorPoint = Vector2.new(1, 0)
coinsFrame.Position = UDim2.new(1, -42, 0, 9)
coinsFrame.BackgroundColor3 = Color3.fromRGB(40, 40, 48)
coinsFrame.Parent = titleBar

local coinsCorner = Instance.new("UICorner")
coinsCorner.CornerRadius = UDim.new(0, 0)
coinsCorner.Parent = coinsFrame

local coinsIcon = Instance.new("ImageLabel")
coinsIcon.Size = UDim2.new(0, 22, 0, 22)
coinsIcon.Position = UDim2.new(0, 6, 0.5, 0)
coinsIcon.AnchorPoint = Vector2.new(0, 0.5)
coinsIcon.BackgroundTransparency = 1
coinsIcon.Image = "rbxassetid://82518679346688" -- Generic coin icon
coinsIcon.Parent = coinsFrame

local coinsLabel = Instance.new("TextLabel")
coinsLabel.Name = "CoinsLabel"
coinsLabel.Size = UDim2.new(1, -35, 1, 0)
coinsLabel.Position = UDim2.new(0, 32, 0, 0)
coinsLabel.BackgroundTransparency = 1
coinsLabel.Text = "0"
coinsLabel.Font = Enum.Font.Oswald
coinsLabel.TextSize = 18
coinsLabel.TextColor3 = PRICE_COLOR
coinsLabel.TextXAlignment = Enum.TextXAlignment.Right
coinsLabel.Parent = coinsFrame

-- Close button
local closeButton = Instance.new("TextButton")
closeButton.Name = "CloseButton"
closeButton.Size = UDim2.new(0, 32, 0, 32)
closeButton.Position = UDim2.new(1, -38, 0, 9)
closeButton.AnchorPoint = Vector2.new(0, 0)
closeButton.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
closeButton.Text = "X"
closeButton.Font = Enum.Font.Oswald
closeButton.TextSize = 18
closeButton.TextScaled=true
closeButton.TextColor3 = TEXT_COLOR
closeButton.Parent = titleBar

local closeCorner = Instance.new("UICorner")
closeCorner.CornerRadius = UDim.new(0, 0)
closeCorner.Parent = closeButton

-- Scrolling frame for weapon cards
local scrollFrame = Instance.new("ScrollingFrame")
scrollFrame.Name = "WeaponList"
scrollFrame.Size = UDim2.new(1, -20, 1, -60)
scrollFrame.Position = UDim2.new(0, 10, 0, 55)
scrollFrame.BackgroundTransparency = 1
scrollFrame.BorderSizePixel = 0
scrollFrame.ScrollBarThickness = 6
scrollFrame.ScrollBarImageColor3 = ACCENT_COLOR
scrollFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
scrollFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
scrollFrame.Parent = shopFrame

local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 0)
listLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
listLayout.Parent = scrollFrame

-- Toggle button (always visible on screen)
local isMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

local toggleButton = Instance.new("TextButton")
toggleButton.Name = "ShopToggle"
if isMobile then
	toggleButton.Size = UDim2.new(0.18, 0, 0, 28)
else
	toggleButton.Size = UDim2.new(0.25, 0, 0, 36)
end
toggleButton.Position = UDim2.new(0.5, 0, 0.85, 0)
toggleButton.AnchorPoint = Vector2.new(0.5, 1)

local toggleSizeConstraint = Instance.new("UISizeConstraint")
toggleSizeConstraint.MaxSize = isMobile and Vector2.new(100, 30) or Vector2.new(140, 40)
toggleSizeConstraint.Parent = toggleButton
toggleButton.BackgroundColor3 = ACCENT_COLOR
toggleButton.Text = "Shop [B]"
toggleButton.TextScaled=true
toggleButton.Font = Enum.Font.Oswald
toggleButton.TextSize = 16
toggleButton.TextColor3 = TEXT_COLOR
toggleButton.TextStrokeColor3=Color3.fromRGB(0,0,0)
toggleButton.TextStrokeTransparency=0.5
toggleButton.Visible = true
toggleButton.Parent = toggleGui
toggleButton.BackgroundTransparency=1

local toggleCorner = Instance.new("UICorner")
toggleCorner.CornerRadius = UDim.new(0, 0)
toggleCorner.Parent = toggleButton

-- Persistent coins counter (always visible, even when shop is closed)
local coinsCounter = Instance.new("Frame")
coinsCounter.Name = "CoinsCounter"
coinsCounter.Size = UDim2.new(0.3, 0, 0, 32)
coinsCounter.Position = UDim2.new(1, -15, 0, 15)
coinsCounter.AnchorPoint = Vector2.new(1, 0)

local coinsCounterSizeConstraint = Instance.new("UISizeConstraint")
coinsCounterSizeConstraint.MaxSize = Vector2.new(160, 40)
coinsCounterSizeConstraint.Parent = coinsCounter
coinsCounter.BackgroundTransparency=1
coinsCounter.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
coinsCounter.Parent = screenGui

local coinsCounterCorner = Instance.new("UICorner")
coinsCounterCorner.CornerRadius = UDim.new(0, 0)
coinsCounterCorner.Parent = coinsCounter

local coinsCounterIcon = Instance.new("ImageLabel")
coinsCounterIcon.Size = UDim2.new(0, 20, 0, 20)
coinsCounterIcon.Position = UDim2.new(0, 6, 0.5, 0)
coinsCounterIcon.AnchorPoint = Vector2.new(0, 0.5)
coinsCounterIcon.BackgroundTransparency = 1
coinsCounterIcon.Image = "rbxassetid://82518679346688"
coinsCounterIcon.Parent = coinsCounter

local coinsCounterLabel = Instance.new("TextLabel")
coinsCounterLabel.Name = "CoinsLabel"
coinsCounterLabel.Size = UDim2.new(1, -35, 1, 0)
coinsCounterLabel.Position = UDim2.new(0, 30, 0, 0)
coinsCounterLabel.BackgroundTransparency = 1
coinsCounterLabel.Text = "0 coins"
coinsCounterLabel.Font = Enum.Font.Oswald
coinsCounterLabel.TextSize = 32
coinsCounterLabel.TextScaled=true
coinsCounterLabel.TextColor3 = PRICE_COLOR
coinsCounterLabel.TextStrokeColor3=ACCENT_COLOR
coinsCounterLabel.TextStrokeTransparency = 0.7
coinsCounterLabel.TextXAlignment = Enum.TextXAlignment.Center
coinsCounterLabel.Parent = coinsCounter

-- =====================================================================
-- Build weapon cards (dynamically from server catalog)
-- =====================================================================

local buyButtons = {}

local updateBuyButtons
local function buildCards(catalog)
	-- Clear existing cards
	for _, child in ipairs(scrollFrame:GetChildren()) do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
	table.clear(buyButtons)

	WEAPON_CATALOG = catalog

	for i, weapon in ipairs(WEAPON_CATALOG) do
		local card = Instance.new("Frame")
		card.Name = weapon.name
		card.Size = UDim2.new(1, -10, 0, 110)
		card.BackgroundColor3 = CARD_COLOR
		card.Parent = scrollFrame

		local cardCorner = Instance.new("UICorner")
		cardCorner.CornerRadius = UDim.new(0, 0)
		cardCorner.Parent = card

		-- Weapon icon
		local icon = Instance.new("ImageLabel")
		icon.Size = UDim2.new(0, 64, 0, 64)
		icon.Position = UDim2.new(0, 12, 0.5, 0)
		icon.AnchorPoint = Vector2.new(0, 0.5)
		icon.BackgroundTransparency = 1
		icon.Image = weapon.icon or ""
		icon.ScaleType = Enum.ScaleType.Fit -- Prevents stretching
		icon.Parent = card

		-- Flip the image if flagged in the catalog
		if weapon.mirrorImage then
			-- Note: 512 is standard for Roblox decals. If your image is 1024x1024, change both 512s to 1024.
			icon.ImageRectOffset = Vector2.new(1080, 0)
			icon.ImageRectSize = Vector2.new(-1080, 1080)
		end

		-- Weapon name
		local nameLabel = Instance.new("TextLabel")
		nameLabel.Size = UDim2.new(1, -120, 0, 24)
		nameLabel.Position = UDim2.new(0, 90, 0, 8)
		nameLabel.BackgroundTransparency = 1
		nameLabel.Text = weapon.name
		nameLabel.Font = Enum.Font.Oswald
		nameLabel.TextSize = 18
		nameLabel.TextScaled=true
		nameLabel.TextColor3 = TEXT_COLOR
		nameLabel.TextXAlignment = Enum.TextXAlignment.Left
		nameLabel.Parent = card

		-- Stats line (customizable per weapon via statsText)
		local statsLabel = Instance.new("TextLabel")
		statsLabel.Size = UDim2.new(1, -120, 0, 18)
		statsLabel.Position = UDim2.new(0, 90, 0, 32)
		statsLabel.BackgroundTransparency = 1
		statsLabel.Text = weapon.statsText or ""
		statsLabel.Font = Enum.Font.SourceSans
		statsLabel.TextSize = 14
		statsLabel.TextColor3 = Color3.fromRGB(180, 180, 180)
		statsLabel.TextXAlignment = Enum.TextXAlignment.Left
		statsLabel.Parent = card

		-- Description line (customizable per weapon)
		local descLabel = Instance.new("TextLabel")
		descLabel.Size = UDim2.new(1, -120, 0, 18)
		descLabel.Position = UDim2.new(0, 90, 0, 52)
		descLabel.BackgroundTransparency = 1
		descLabel.Text = weapon.description or ""
		descLabel.Font = Enum.Font.SourceSans
		descLabel.TextSize = 13
		descLabel.TextColor3 = Color3.fromRGB(150, 150, 150)
		descLabel.TextXAlignment = Enum.TextXAlignment.Left
		descLabel.Parent = card

		-- Price label
		local priceLabel = Instance.new("TextLabel")
		priceLabel.Size = UDim2.new(1, -120, 0, 18)
		priceLabel.Position = UDim2.new(0, 90, 0, 74)
		priceLabel.BackgroundTransparency = 1
		priceLabel.Text = string.format("Price: %d coins", weapon.price)
		priceLabel.Font = Enum.Font.Oswald
		priceLabel.TextSize = 14
		priceLabel.TextScaled=true
		priceLabel.TextColor3 = PRICE_COLOR
		priceLabel.TextXAlignment = Enum.TextXAlignment.Left
		priceLabel.Parent = card

		-- Buy button
		local buyButton = Instance.new("TextButton")
		buyButton.Name = "BuyButton"
		buyButton.Size = UDim2.new(0, 90, 0, 40)
		buyButton.Position = UDim2.new(1, -12, 0.5, 0)
		buyButton.AnchorPoint = Vector2.new(1, 0.5)
		buyButton.BackgroundColor3 = ACCENT_COLOR
		buyButton.Text = "Buy"
		buyButton.TextScaled=true
		buyButton.Font = Enum.Font.Oswald
		buyButton.TextSize = 16
		buyButton.TextColor3 = TEXT_COLOR
		buyButton.Parent = card

		local buyCorner = Instance.new("UICorner")
		buyCorner.CornerRadius = UDim.new(0, 0)
		buyCorner.Parent = buyButton

		buyButtons[weapon.name] = buyButton

		-- Buy button click handler
		buyButton.MouseButton1Click:Connect(function()
			buyWeaponRemote:FireServer(weapon.name)
		end)
	end

	-- Refresh button states with current data
	updateBuyButtons()
end

-- =====================================================================
-- UI update logic
-- =====================================================================

updateBuyButtons = function()
	for _, weapon in ipairs(WEAPON_CATALOG) do
		local btn = buyButtons[weapon.name]
		if not btn then continue end

		local isOwned = ownedWeapons[weapon.name] ~= nil
		local canAfford = currentCoins >= weapon.price

		if isOwned then
			btn.Text = "Owned"
			btn.BackgroundColor3 = OWNED_COLOR
			btn.Active = false
			btn.AutoButtonColor = false
		elseif canAfford then
			btn.Text = "Buy"
			btn.BackgroundColor3 = ACCENT_COLOR
			btn.Active = true
			btn.AutoButtonColor = true
		else
			btn.Text = "Buy"
			btn.BackgroundColor3 = CANT_AFFORD_COLOR
			btn.Active = false
			btn.AutoButtonColor = false
		end
	end
end

local mouseUnlockConnection = nil
local hiddenGuis = {}

local function setShopVisible(visible)
	shopFrame.Visible = visible
	local playerGui = player:FindFirstChild("PlayerGui")

	if visible then
		-- Hide all other ScreenGuis while shop is open
		if playerGui then
			for _, gui in ipairs(playerGui:GetChildren()) do
				if gui:IsA("ScreenGui") and gui ~= screenGui and gui.Enabled then
					hiddenGuis[gui] = true
					gui.Enabled = false
				end
			end
		end

		-- Continuously force mouse unlocked every frame (first-person camera re-locks it otherwise)
		UserInputService.MouseIconEnabled = true
		mouseUnlockConnection = RunService.RenderStepped:Connect(function()
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		end)
	else
		-- Restore previously hidden ScreenGuis
		for gui in pairs(hiddenGuis) do
			if gui.Parent then
				gui.Enabled = true
			end
		end
		table.clear(hiddenGuis)

		-- Stop overriding and restore first-person mouse lock
		if mouseUnlockConnection then
			mouseUnlockConnection:Disconnect()
			mouseUnlockConnection = nil
		end
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
		-- Re-hide mouse icon if any BlasterGui is active (multiple may exist)
		if playerGui then
			for _, gui in ipairs(playerGui:GetChildren()) do
				if gui:IsA("ScreenGui") and gui.Name == "BlasterGui" and gui.Enabled then
					UserInputService.MouseIconEnabled = false
					break
				end
			end
		end
	end
end

-- =====================================================================
-- Event connections
-- =====================================================================

-- Receive catalog from server
sendCatalogRemote.OnClientEvent:Connect(function(catalog)
	buildCards(catalog)
end)

-- Update from server
updateShopRemote.OnClientEvent:Connect(function(coins, owned)
	currentCoins = coins
	ownedWeapons = {}
	for _, weaponName in ipairs(owned) do
		ownedWeapons[weaponName] = true
	end

	coinsLabel.Text = tostring(coins)
	coinsCounterLabel.Text = tostring(coins) .. " coins"
	updateBuyButtons()
end)

-- Toggle button click
toggleButton.MouseButton1Click:Connect(function()
	setShopVisible(not shopFrame.Visible)
end)

-- Close button click
closeButton.MouseButton1Click:Connect(function()
	setShopVisible(false)
end)

-- B key to toggle shop
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.KeyCode == Enum.KeyCode.B then
		setShopVisible(not shopFrame.Visible)
	end
end)

-- Initial state (cards will be built when catalog arrives from server)
-- Request only after both response handlers are connected.
sendCatalogRemote:FireServer()
task.delay(2,function() if #WEAPON_CATALOG==0 then sendCatalogRemote:FireServer() end end)
