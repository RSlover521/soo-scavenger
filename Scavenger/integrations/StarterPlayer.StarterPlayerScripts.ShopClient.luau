local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local SCAVENGER=ReplicatedStorage:GetAttribute("GameMode")=="Scavenger"
local UI=SCAVENGER and require(ReplicatedStorage:WaitForChild("Scavenger"):WaitForChild("UI"))
local variants=SCAVENGER and require(ReplicatedStorage.Scavenger.Config).Weapons.Variants
local rarity=SCAVENGER and require(ReplicatedStorage.Scavenger:WaitForChild("RarityPresentation"))
local currency=SCAVENGER and require(ReplicatedStorage:WaitForChild("Scavenger").Config).Economy.CurrencyName or "coins"

local player = Players.LocalPlayer
local shopRemotes = ReplicatedStorage.Shop
local buyWeaponRemote = shopRemotes.BuyWeapon
local updateShopRemote = shopRemotes.UpdateShop
local sendCatalogRemote = shopRemotes:WaitForChild("SendCatalog")

-- Weapon catalog (received from server)
local WEAPON_CATALOG = {}

local currentCoins = 0
local ownedWeapons = {}
local catalogLoaded=false;local balanceLoaded=false;local pendingPurchase;local requestSerial=0
local connectingSince=os.clock();local feedbackUntil=0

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
titleLabel.Text = SCAVENGER and "STASH SHOP" or "WEAPON SHOP"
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
if SCAVENGER then coinsLabel.TextScaled=true;coinsLabel.TextWrapped=true end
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
listLayout.SortOrder=Enum.SortOrder.LayoutOrder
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
if SCAVENGER then coinsCounterSizeConstraint.MaxSize=Vector2.new(250,40);coinsCounter.Size=UDim2.new(0.5,0,0,40) end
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
coinsCounterLabel.Text = "0 "..currency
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
local shopFeedback=Instance.new("TextLabel");shopFeedback.Name="Feedback";shopFeedback.Parent=shopFrame;shopFeedback.Visible=SCAVENGER
shopFeedback.BackgroundTransparency=1;shopFeedback.TextWrapped=true;shopFeedback.Font=Enum.Font.GothamMedium;shopFeedback.TextSize=14
shopFeedback.TextColor3=PRICE_COLOR;shopFeedback.Text="Loading weapons and STASH Cash…"
shopFeedback.Position=UDim2.new(0,16,1,-60);shopFeedback.Size=UDim2.new(1,-32,0,52)
local function defaultFeedback()
	if not catalogLoaded or not balanceLoaded then return "Loading weapons and STASH Cash…" end
	if #WEAPON_CATALOG==0 then return "No weapons available. Close and reopen the shop to refresh." end
	if not player:GetAttribute("ScavengerDataReady") then return "Loading your STASH profile. Purchases will be available shortly." end
	return "Purchases equip immediately. Switch owned variants in your backpack."
end

local shopBlocked
if SCAVENGER then
	local color=UI.Color
	BG_COLOR=color.Background;CARD_COLOR=color.Raised;ACCENT_COLOR=color.Button
	TEXT_COLOR=color.Text;PRICE_COLOR=color.Warning;OWNED_COLOR=color.Accent;CANT_AFFORD_COLOR=color.Surface
	screenGui.IgnoreGuiInset=false;toggleGui.IgnoreGuiInset=false
	toggleGui.DisplayOrder=16 -- The shop control sits over the summary panel (order 15).
	shopFrame.BackgroundColor3=BG_COLOR;shopFrame.BorderSizePixel=0;shopCorner.CornerRadius=UDim.new(0,UI.Radius.Sharp)
	shopStroke.Color=color.Line;titleBar.BackgroundColor3=BG_COLOR
	titleBar.Size=UDim2.new(1,0,0,92);titleLabel.Size=UDim2.new(1,-80,0,32);titleLabel.Position=UDim2.fromOffset(16,8)
	titleLabel.Font=UI.font("heading");titleLabel.TextScaled=false;titleLabel.TextSize=20;titleLabel.TextColor3=OWNED_COLOR
	coinsFrame.Position=UDim2.fromOffset(16,46);coinsFrame.AnchorPoint=Vector2.new(0,0);coinsFrame.Size=UDim2.new(1,-32,0,40);coinsFrame.BackgroundColor3=ACCENT_COLOR
	coinsIcon.Visible=false;coinsLabel.Position=UDim2.fromOffset(8,0);coinsLabel.Size=UDim2.new(1,-16,1,0)
	coinsLabel.Font=Enum.Font.GothamMedium;coinsLabel.TextScaled=false;coinsLabel.TextSize=15;coinsLabel.Text="Loading STASH Cash…";coinsLabel.TextXAlignment=Enum.TextXAlignment.Left
	closeButton.Position=UDim2.new(1,-60,0,4);closeButton.Size=UDim2.fromOffset(44,44);closeButton.BackgroundColor3=ACCENT_COLOR;closeCorner.CornerRadius=UDim.new(0,UI.Radius.Sharp)
	closeButton.Modal=true
	closeButton.Font=Enum.Font.GothamBold;closeButton.TextScaled=false;closeButton.TextSize=16
	scrollFrame.Position=UDim2.fromOffset(16,98);scrollFrame.Size=UDim2.new(1,-32,1,-164);scrollFrame.ScrollBarImageColor3=OWNED_COLOR;listLayout.Padding=UDim.new(0,UI.Space.Small)
	shopSizeConstraint.MaxSize=Vector2.new(560,560)
	toggleSizeConstraint.MaxSize=Vector2.new(144,44);toggleButton.Size=UDim2.fromOffset(144,44);toggleButton.Position=UDim2.new(1,-12,0,12);toggleButton.AnchorPoint=Vector2.new(1,0)
	toggleButton.BackgroundTransparency=0;toggleButton.BackgroundColor3=ACCENT_COLOR;toggleButton.Font=Enum.Font.GothamBold;toggleButton.TextScaled=false;toggleButton.TextSize=14;toggleButton.TextStrokeTransparency=1;toggleCorner.CornerRadius=UDim.new(0,UI.Radius.Sharp)
	-- Scavenger Cash is shown inside the shop.
	coinsCounter.Visible=false
	local blockers={"ScavengerInventoryOpen","ScavengerMissionsOpen","ScavengerHelpOpen","ScavengerMapOpen","ScavengerMarketOpen","ScavengerBoardOpen","ScavengerResultsOpen","ScavengerStagingVisible"}
	shopBlocked=function()
		for _,attribute in ipairs(blockers) do
			if player.PlayerGui:GetAttribute(attribute) then return true end
		end
		return false
	end
	local function updateToggle()
		toggleButton.Visible=player:GetAttribute("ScavengerStatus")~="Active" and not shopBlocked()
	end
	for _,attribute in ipairs(blockers) do player.PlayerGui:GetAttributeChangedSignal(attribute):Connect(updateToggle) end
	player:GetAttributeChangedSignal("ScavengerStatus"):Connect(updateToggle)
	updateToggle()
	UI.focus(closeButton);UI.focus(toggleButton)
	UI.line(titleBar,"Accent",UDim2.new(),UDim2.fromOffset(32,2),color.Accent)
	local function resizeShop()
		local view=screenGui.AbsoluteSize;if view.X<=0 or view.Y<=0 then return end
		shopFrame.Size=UDim2.fromOffset(math.min(560,view.X-24),math.min(560,view.Y-12))
		local summaryTop=view.X<650 and view.Y>=420 and player.PlayerGui:GetAttribute("ScavengerBossVisible") and 122 or 12
		toggleButton.Position=UDim2.fromOffset(154,summaryTop+158)
		toggleButton.AnchorPoint=Vector2.new(0,0)
		toggleButton.Size=UDim2.fromOffset(110,44)
	end
	resizeShop();screenGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resizeShop)
	player.PlayerGui:GetAttributeChangedSignal("ScavengerBossVisible"):Connect(resizeShop)
end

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
		local variant=variants and variants[weapon.name]
		card.LayoutOrder=i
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
		nameLabel.Name = "WeaponTitle"
		nameLabel.Text = variant and variant.Label or weapon.name
		nameLabel.Font = Enum.Font.Oswald
		nameLabel.TextSize = 18
		nameLabel.TextScaled=true
		nameLabel.TextColor3 = variant and rarity.WeaponColor(variant.Rarity) or TEXT_COLOR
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
		if SCAVENGER then statsLabel.TextScaled=true end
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
		priceLabel.Text = string.format("Price: %d %s", weapon.price,currency)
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
		if SCAVENGER then
			card.Size=UDim2.new(1,-8,0,160);UI.focus(buyButton);UI.line(card,"Accent",UDim2.new(),UDim2.fromOffset(2,160),nameLabel.TextColor3);card.BorderSizePixel=0;cardCorner.CornerRadius=UDim.new(0,UI.Radius.Sharp)
			icon.Size=UDim2.fromOffset(48,48);icon.Position=UDim2.fromOffset(12,12);icon.AnchorPoint=Vector2.new(0,0);icon.BackgroundColor3=UI.Color.Background;icon.BackgroundTransparency=0
			nameLabel.Position=UDim2.fromOffset(76,8);nameLabel.Size=UDim2.new(1,-88,0,24);nameLabel.Font=UI.font("heading");nameLabel.TextScaled=true
			local cap=Instance.new("UITextSizeConstraint");cap.MaxTextSize=16;cap.Parent=nameLabel
			statsLabel.Position=UDim2.fromOffset(76,34);statsLabel.Size=UDim2.new(1,-88,0,38);statsLabel.Font=UI.font("mono");statsLabel.TextScaled=false;statsLabel.TextWrapped=true;statsLabel.TextSize=12;statsLabel.TextColor3=UI.Color.Muted
			descLabel.Position=UDim2.fromOffset(12,74);descLabel.Size=UDim2.new(1,-24,0,26);descLabel.Font=UI.font();descLabel.TextWrapped=true;descLabel.TextSize=13;descLabel.TextColor3=UI.Color.Text
			priceLabel.Position=UDim2.fromOffset(12,106);priceLabel.Size=UDim2.new(1,-124,0,44);priceLabel.Font=UI.font("mono");priceLabel.TextScaled=false;priceLabel.TextWrapped=true;priceLabel.TextSize=13
			buyButton.Position=UDim2.new(1,-12,0,106);buyButton.AnchorPoint=Vector2.new(1,0);buyButton.Size=UDim2.fromOffset(96,44);buyButton.Font=UI.font("heading");buyButton.TextScaled=false;buyButton.TextWrapped=true;buyButton.TextSize=13;buyButton.BorderSizePixel=0;buyCorner.CornerRadius=UDim.new(0,UI.Radius.Sharp)
		end

		buyButtons[weapon.name] = buyButton

		-- Buy button click handler
		local buySignal=SCAVENGER and buyButton.Activated or buyButton.MouseButton1Click
		buySignal:Connect(function()
			if player:GetAttribute("SOOSpectating") then return end
			if SCAVENGER then
				if pendingPurchase or not catalogLoaded or not balanceLoaded or not player:GetAttribute("ScavengerDataReady") then return end
				if ownedWeapons[weapon.name] or currentCoins<weapon.price then return end
				requestSerial+=1;pendingPurchase={Id="shop:"..requestSerial,Until=os.clock()+5,Name=weapon.name}
				shopFeedback.Text="Purchasing "..(variant and variant.Label or weapon.name).."…";shopFeedback.TextColor3=PRICE_COLOR;updateBuyButtons()
				buyWeaponRemote:FireServer(weapon.name,pendingPurchase.Id);return
			end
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
		if SCAVENGER then btn.TextColor3=TEXT_COLOR end

		if SCAVENGER and pendingPurchase then
			btn.Text=pendingPurchase.Name==weapon.name and "Buying…" or "Wait…";btn.BackgroundColor3=CANT_AFFORD_COLOR;btn.Active=false;btn.AutoButtonColor=false
		elseif SCAVENGER and (not balanceLoaded or not player:GetAttribute("ScavengerDataReady")) then
			btn.Text="Loading…";btn.BackgroundColor3=CANT_AFFORD_COLOR;btn.Active=false;btn.AutoButtonColor=false
		elseif isOwned then
			btn.Text = "Owned"
			btn.BackgroundColor3 = OWNED_COLOR
			btn.Active = false
			btn.AutoButtonColor = false
			if SCAVENGER then btn.TextColor3=BG_COLOR end
		elseif canAfford then
			btn.Text = "Buy"
			btn.BackgroundColor3 = ACCENT_COLOR
			btn.Active = true
			btn.AutoButtonColor = true
		else
			btn.Text = SCAVENGER and "Need Cash" or "Buy"
			btn.BackgroundColor3 = CANT_AFFORD_COLOR
			btn.Active = false
			btn.AutoButtonColor = false
		end
	end
end

local mouseUnlockConnection = nil
local hiddenGuis = {}
local selection=SCAVENGER and game:GetService("GuiService")
local previousSelection

local function setShopVisible(visible)
	if visible and (player:GetAttribute("SOOSpectating") or (SCAVENGER and (shopBlocked() or not toggleGui.Enabled))) then return end
	if SCAVENGER and shopFrame.Visible==visible then return end
	shopFrame.Visible = visible
	local playerGui = player:FindFirstChild("PlayerGui")
	if SCAVENGER and playerGui then playerGui:SetAttribute("ScavengerWeaponShopOpen",visible) end

	if visible then
		if SCAVENGER then
			sendCatalogRemote:FireServer()
			if tostring(UserInputService:GetLastInputType()):find("Gamepad") then
				previousSelection=selection.SelectedObject;selection.SelectedObject=closeButton
			end
			UI.reveal(shopFrame,0)
		end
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
		if SCAVENGER and selection.SelectedObject==closeButton then selection.SelectedObject=previousSelection end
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

if SCAVENGER then
	player.PlayerGui:GetAttributeChangedSignal("ScavengerGearRequested"):Connect(function()setShopVisible(true)end)
	player.PlayerGui:GetAttributeChangedSignal("ScavengerLobbyReturnRound"):Connect(function()setShopVisible(false)end)
end
player:GetAttributeChangedSignal("SOOSpectating"):Connect(function()
	if player:GetAttribute("SOOSpectating") and shopFrame.Visible then setShopVisible(false) end
end)

-- =====================================================================
-- Event connections
-- =====================================================================

-- Receive catalog from server
sendCatalogRemote.OnClientEvent:Connect(function(catalog)
	catalogLoaded=true
	buildCards(catalog)
	if SCAVENGER and not pendingPurchase and os.clock()>=feedbackUntil then shopFeedback.Text=defaultFeedback() end
end)

-- Update from server
updateShopRemote.OnClientEvent:Connect(function(coins, owned,result)
	balanceLoaded=true
	currentCoins = coins
	ownedWeapons = {}
	for _, weaponName in ipairs(owned) do
		ownedWeapons[weaponName] = true
	end

	coinsLabel.Text = tostring(coins)..(SCAVENGER and " "..currency or "")
	coinsCounterLabel.Text = tostring(coins) .. " "..currency
	if SCAVENGER then
		if pendingPurchase and result and result.Id==pendingPurchase.Id then
			pendingPurchase=nil;shopFeedback.Text=result.Message or "Purchase could not be completed.";shopFeedback.TextColor3=result.Ok and OWNED_COLOR or Color3.fromRGB(255,151,140)
			feedbackUntil=os.clock()+7
		elseif not pendingPurchase and not result and os.clock()>=feedbackUntil then shopFeedback.Text=defaultFeedback();shopFeedback.TextColor3=OWNED_COLOR end
	end
	updateBuyButtons()
end)

if SCAVENGER then
	player:GetAttributeChangedSignal("ScavengerDataReady"):Connect(function()
		updateBuyButtons();if not pendingPurchase and os.clock()>=feedbackUntil then shopFeedback.Text=defaultFeedback() end
	end)
	RunService.RenderStepped:Connect(function()
		if (not catalogLoaded or not balanceLoaded) and os.clock()-connectingSince>8 then shopFeedback.Text="Shop connection delayed. Close and reopen to refresh." end
		if pendingPurchase and os.clock()>=pendingPurchase.Until then
			pendingPurchase=nil;shopFeedback.Text="Server response delayed. Refreshing cash and ownership; check before retrying.";shopFeedback.TextColor3=Color3.fromRGB(255,151,140);updateBuyButtons();sendCatalogRemote:FireServer()
			feedbackUntil=os.clock()+7
		end
	end)
end

-- Toggle button click
local toggleSignal=SCAVENGER and toggleButton.Activated or toggleButton.MouseButton1Click
toggleSignal:Connect(function()
	setShopVisible(not shopFrame.Visible)
end)

-- Close button click
local closeSignal=SCAVENGER and closeButton.Activated or closeButton.MouseButton1Click
closeSignal:Connect(function()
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
