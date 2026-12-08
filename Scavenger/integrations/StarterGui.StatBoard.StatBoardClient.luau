local SCAVENGER = game:GetService("ReplicatedStorage"):GetAttribute("GameMode") == "Scavenger"
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local StatsService = game:GetService("Stats")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local tdmRemotes = ReplicatedStorage.TDM
local leaveRoomRemote = tdmRemotes:WaitForChild("LeaveRoom", 10)
if not leaveRoomRemote then return end

-- Wait for the GUI to replicate
local statBoardFolder = playerGui:WaitForChild("StatBoard", 10)
if not statBoardFolder then return end
local screenGui = statBoardFolder:WaitForChild("StatBoardGui", 10)
if not screenGui then return end

local UI = SCAVENGER and require(ReplicatedStorage:WaitForChild("Scavenger"):WaitForChild("UI"))
local color = UI and UI.Color
local container = screenGui.Container
if UI then
	UI.authored(screenGui);UI.trim(container)
	container.SelectionGroup=true
end
local playersTab = container.PlayersTab
local settingsTab = container.SettingsTab
local tabBar = container.TabBar
local playersTabBtn = tabBar.PlayersTabButton
local settingsTabBtn = tabBar.SettingsTabButton
local bluePlayerList = playersTab:FindFirstChild("BluePlayerList")
local redPlayerList = playersTab:FindFirstChild("RedPlayerList")
local leaveButton = tabBar:FindFirstChild("LeaveRoomButton")
local mobileToggle = screenGui.MobileToggle
if UI then
	for _,control in ipairs({playersTabBtn,settingsTabBtn,leaveButton,mobileToggle}) do
		UI.focus(control)
	end
end

-----------------------------------------
-- TAB SWITCHING
-----------------------------------------
local activeTab = "Players"

local function switchTab(tabName: string)
	activeTab = tabName
	playersTab.Visible = (tabName == "Players")
	settingsTab.Visible = (tabName == "Settings")

	-- Update tab button styling
	local playersStroke = playersTabBtn:FindFirstChild("ActiveStroke")
	local settingsStroke = settingsTabBtn:FindFirstChild("ActiveStroke")

	if tabName == "Players" then
		playersTabBtn.TextColor3 = (UI and color.Text or Color3.fromRGB(200, 200, 220))
		if playersStroke then playersStroke.Transparency = 0 end
		settingsTabBtn.TextColor3 = (UI and color.Muted or Color3.fromRGB(140, 140, 160))
		if settingsStroke then settingsStroke.Transparency = 1 end
	else
		settingsTabBtn.TextColor3 = (UI and color.Text or Color3.fromRGB(200, 200, 220))
		if settingsStroke then settingsStroke.Transparency = 0 end
		playersTabBtn.TextColor3 = (UI and color.Muted or Color3.fromRGB(140, 140, 160))
		if playersStroke then playersStroke.Transparency = 1 end
	end
end

local playersSelected = SCAVENGER and playersTabBtn.Activated or playersTabBtn.MouseButton1Click
local settingsSelected = SCAVENGER and settingsTabBtn.Activated or settingsTabBtn.MouseButton1Click
playersSelected:Connect(function()
	switchTab("Players")
end)

settingsSelected:Connect(function()
	switchTab("Settings")
end)

-----------------------------------------
-- PING TRACKING
-----------------------------------------
local currentPing = 0

local function updatePing()
	local networkStats = StatsService:FindFirstChild("Network")
	if networkStats then
		local serverStats = networkStats:FindFirstChild("ServerStatsItem")
		if serverStats then
			local dataPing = serverStats:FindFirstChild("Data Ping")
			if dataPing then
				local ok, ping = pcall(function() return dataPing:GetValue() end)
				if ok then currentPing = math.round(ping) end
			end
		end
	end
end

task.spawn(function()
	while true do
		updatePing()
		task.wait(0.5)
	end
end)

-----------------------------------------
-- PLAYER ROW CREATION
-----------------------------------------
local function createPlayerRow(playerObj: Player): Frame
	local row = Instance.new("Frame")
	row.Name = playerObj.Name
	row.Size = UDim2.new(1, 0, 0, 22)
	row.BackgroundColor3 = (UI and color.Surface or Color3.fromRGB(18, 18, 28))
	row.BackgroundTransparency = 0.3
	row.BorderSizePixel = 0

	local rowCorner = Instance.new("UICorner")
	rowCorner.CornerRadius = UDim.new(0, 0)
	rowCorner.Parent = row

	local rowPadding = Instance.new("UIPadding")
	rowPadding.PaddingLeft = UDim.new(0, 10)
	rowPadding.PaddingRight = UDim.new(0, 10)
	rowPadding.Parent = row

	-- Player name
	local nameLabel = Instance.new("TextLabel")
	nameLabel.Name = "PlayerName"
	nameLabel.Size = UDim2.new(0.42, 0, 1, 0)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Text = playerObj.DisplayName
	nameLabel.TextColor3 = (playerObj.Team and not playerObj.Neutral) and playerObj.Team.TeamColor.Color or (UI and color.Text or Color3.fromRGB(200, 200, 220))
	nameLabel.Font = Enum.Font.Gotham
	nameLabel.TextScaled = true
	nameLabel.TextXAlignment = Enum.TextXAlignment.Left
	nameLabel.TextTruncate = Enum.TextTruncate.AtEnd
	nameLabel.Parent = row

	local nameConstraint = Instance.new("UITextSizeConstraint")
	nameConstraint.MaxTextSize = 12
	nameConstraint.MinTextSize = 8
	nameConstraint.Parent = nameLabel

	-- Kills
	local killsLabel = Instance.new("TextLabel")
	killsLabel.Name = "Kills"
	killsLabel.Size = UDim2.new(0.18, 0, 1, 0)
	killsLabel.Position = UDim2.new(0.42, 0, 0, 0)
	killsLabel.BackgroundTransparency = 1
	killsLabel.Text = tostring(playerObj:GetAttribute("Kills") or 0)
	killsLabel.TextColor3 = Color3.fromRGB(220, 220, 240)
	killsLabel.Font = Enum.Font.GothamBold
	killsLabel.TextScaled = true
	killsLabel.TextXAlignment = Enum.TextXAlignment.Center
	killsLabel.Parent = row

	local killsConstraint = Instance.new("UITextSizeConstraint")
	killsConstraint.MaxTextSize = 12
	killsConstraint.MinTextSize = 8
	killsConstraint.Parent = killsLabel

	-- Deaths
	local deathsLabel = Instance.new("TextLabel")
	deathsLabel.Name = "Deaths"
	deathsLabel.Size = UDim2.new(0.18, 0, 1, 0)
	deathsLabel.Position = UDim2.new(0.60, 0, 0, 0)
	deathsLabel.BackgroundTransparency = 1
	deathsLabel.Text = tostring(playerObj:GetAttribute("Deaths") or 0)
	deathsLabel.TextColor3 = Color3.fromRGB(220, 220, 240)
	deathsLabel.Font = Enum.Font.GothamBold
	deathsLabel.TextScaled = true
	deathsLabel.TextXAlignment = Enum.TextXAlignment.Center
	deathsLabel.Parent = row

	local deathsConstraint = Instance.new("UITextSizeConstraint")
	deathsConstraint.MaxTextSize = 12
	deathsConstraint.MinTextSize = 8
	deathsConstraint.Parent = deathsLabel

	-- Ping
	local pingLabel = Instance.new("TextLabel")
	pingLabel.Name = "Ping"
	pingLabel.Size = UDim2.new(0.18, 0, 1, 0)
	pingLabel.Position = UDim2.new(0.78, 0, 0, 0)
	pingLabel.BackgroundTransparency = 1
	pingLabel.Text = "--"
	pingLabel.TextColor3 = Color3.fromRGB(160, 160, 180)
	pingLabel.Font = Enum.Font.Gotham
	pingLabel.TextScaled = true
	pingLabel.TextXAlignment = Enum.TextXAlignment.Center
	pingLabel.Parent = row

	local pingConstraint = Instance.new("UITextSizeConstraint")
	pingConstraint.MaxTextSize = 12
	pingConstraint.MinTextSize = 8
	pingConstraint.Parent = pingLabel

	-- Update kills/deaths when attributes change
	playerObj:GetAttributeChangedSignal("Kills"):Connect(function()
		killsLabel.Text = tostring(playerObj:GetAttribute("Kills") or 0)
	end)

	playerObj:GetAttributeChangedSignal("Deaths"):Connect(function()
		deathsLabel.Text = tostring(playerObj:GetAttribute("Deaths") or 0)
	end)

	-- Update ping for the local player's row
	if playerObj == player then
		task.spawn(function()
			while row.Parent do
				pingLabel.Text = tostring(currentPing)
				-- Color code ping: green < 50, yellow < 100, red >= 100
				if currentPing < 50 then
					pingLabel.TextColor3 = Color3.fromRGB(80, 220, 100)
				elseif currentPing < 100 then
					pingLabel.TextColor3 = Color3.fromRGB(220, 200, 80)
				else
					pingLabel.TextColor3 = Color3.fromRGB(220, 80, 80)
				end
				task.wait(0.5)
			end
		end)
	end

	return row
end

-----------------------------------------
-- PLAYER LIST MANAGEMENT
-----------------------------------------
local playerRows = {} -- [player] = row

local function getTeamList(teamName: string): Frame?
	if teamName == "Blue" then
		return bluePlayerList
	elseif teamName == "Red" then
		return redPlayerList
	end
	return nil
end

local function addPlayerToList(playerObj: Player)
	if playerRows[playerObj] then return end

	local teamName = SCAVENGER and "Blue" or (playerObj.Team and playerObj.Team.Name or nil)
	local list = teamName and getTeamList(teamName)

	if list then
		local row = createPlayerRow(playerObj)
		row.Parent = list
		playerRows[playerObj] = row
	end
end

local function removePlayerFromList(playerObj: Player)
	local row = playerRows[playerObj]
	if row then
		row.Parent = nil
		playerRows[playerObj] = nil
	end
end

local function refreshAllPlayers()
	-- Clear existing rows
	for p, row in playerRows do
		row.Parent = nil
	end
	table.clear(playerRows)

	-- Re-add all players who have a team
	for _, p in Players:GetPlayers() do
		if SCAVENGER or (p.Team and not p.Neutral) then
			addPlayerToList(p)
		end
	end
end

-----------------------------------------
-- TEAM CHANGE HANDLING
-----------------------------------------
local function onTeamChanged(playerObj: Player)
	-- Remove from current list, re-add to correct list
	removePlayerFromList(playerObj)
	if SCAVENGER or (playerObj.Team and not playerObj.Neutral) then
		addPlayerToList(playerObj)
	end
end

local function setupPlayerTeamListener(playerObj: Player)
	playerObj:GetPropertyChangedSignal("Team"):Connect(function()
		task.defer(function()
			onTeamChanged(playerObj)
		end)
	end)
	playerObj:GetPropertyChangedSignal("Neutral"):Connect(function()
		task.defer(function()
			onTeamChanged(playerObj)
		end)
	end)
end

-----------------------------------------
-- TOGGLE VISIBILITY
-----------------------------------------
local isVisible = false
local mouseUnlockConnection = nil
local fieldBlockers={"ScavengerInventoryOpen","ScavengerMapOpen","ScavengerMarketOpen","ScavengerHelpOpen","ScavengerMissionsOpen","ScavengerResultsOpen","ScavengerWeaponShopOpen"}
local function inField()
	return SCAVENGER and player:GetAttribute("ScavengerStatus")=="Active" and not player:GetAttribute("SOOSpectating")
end
local function boardBlocked()
	if not screenGui.Enabled or GuiService.MenuIsOpen then return true end
	for _,attribute in ipairs(fieldBlockers) do
		if playerGui:GetAttribute(attribute) then return true end
	end
	return false
end

local menuClose,fieldFirst
local oldMouse,oldIcon,oldSelection
local sawBoard=false
local function showBoard()
	if isVisible then return end
	if SCAVENGER then
		if boardBlocked() then return end
		oldMouse=UserInputService.MouseBehavior;oldIcon=UserInputService.MouseIconEnabled;oldSelection=GuiService.SelectedObject
		playerGui:SetAttribute("ScavengerBoardOpen",true)
		sawBoard=true
	end
	isVisible = true
	container.Visible = true
	if UI then UI.reveal(container,container.BackgroundTransparency) end
	if inField() and tostring(UserInputService:GetLastInputType()):find("Gamepad") then GuiService.SelectedObject=fieldFirst end
	refreshAllPlayers()
	-- Force mouse unlocked and visible every frame (first-person camera overrides it otherwise)
	UserInputService.MouseIconEnabled = true
	mouseUnlockConnection = RunService.RenderStepped:Connect(function()
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	end)
end

local function hideBoard()
	if not isVisible then return end
	isVisible = false
	container.Visible = false
	if UI then
		playerGui:SetAttribute("ScavengerBoardOpen",false)
		if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(container) then
			GuiService.SelectedObject=oldSelection and oldSelection.Parent and oldSelection or nil
		end
	end

	if not SCAVENGER then
		local tabTextGui = playerGui:FindFirstChild("TABtext")
		if tabTextGui and tabTextGui:IsA("ScreenGui") then
			local tabConnection
			tabConnection = container:GetPropertyChangedSignal("Visible"):Connect(function()
				if container.Visible then
					tabTextGui.Enabled = false
					tabConnection:Disconnect()
				end
			end)
		end
	end
	-- Stop the RenderStepped override
	if mouseUnlockConnection then
		mouseUnlockConnection:Disconnect()
		mouseUnlockConnection = nil
	end
	-- Restore FPS mouse lock state
	UserInputService.MouseBehavior = SCAVENGER and oldMouse or Enum.MouseBehavior.LockCenter
	if SCAVENGER then UserInputService.MouseIconEnabled=oldIcon;return end
	-- Re-hide mouse icon if the blaster GUI is active
	local blasterGui = playerGui:FindFirstChild("BlasterGui")
	if blasterGui and blasterGui:IsA("ScreenGui") and blasterGui.Enabled then
		UserInputService.MouseIconEnabled = false
	end
end

if UI then
	menuClose=UI.button(container,"Close",UDim2.new(1,-48,0,4),UDim2.fromOffset(44,44),"×",hideBoard)
	menuClose.ZIndex=10
	playerGui:GetAttributeChangedSignal("ScavengerSettingsRequested"):Connect(function()
		switchTab("Settings")
		showBoard()
		if isVisible and tostring(UserInputService:GetLastInputType()):find("Gamepad") then GuiService.SelectedObject=menuClose end
	end)
	UserInputService.InputBegan:Connect(function(input)
		if isVisible and (input.KeyCode==Enum.KeyCode.Escape or input.KeyCode==Enum.KeyCode.ButtonB) then hideBoard() end
	end)
end
local function toggleBoard()
	if isVisible then
		hideBoard()
	else
		showBoard()
	end
end
if SCAVENGER then script.Destroying:Connect(function() playerGui:SetAttribute("ScavengerBoardOpen",false) end) end

local refreshField
if SCAVENGER then
	local starterGui=game:GetService("StarterGui")
	local playerList=Enum.CoreGuiType.PlayerList
	local playerListWasEnabled
	local originalSize,originalPosition=container.Size,container.Position
	local originalInsets=screenGui.ScreenInsets
	local originalOrder,originalOpacity,originalActive=screenGui.DisplayOrder,container.BackgroundTransparency,container.Active
	local originalBar=tabBar.Size
	local originalPlayerPosition,originalPlayerSize=playersTab.Position,playersTab.Size
	local originalSettingsPosition,originalSettingsSize=settingsTab.Position,settingsTab.Size
	local sections=UI.make("Frame",container,"FieldSections",{BackgroundTransparency=1,Visible=false})
	local links={
		{"Backpack","ScavengerBackpackRequested"},{"Market","ScavengerMarketRequested"},{"Gear","ScavengerGearRequested"},
		{"Missions","ScavengerMissionsRequested"},{"Map","ScavengerMapRequested"},{"Help","ScavengerHelpRequested"},
		{"Goals","ScavengerObjectivesRequested"},
	}
	local buttons={}
	for index,link in ipairs(links) do
		local name,attribute=link[1],link[2]
		buttons[index]=UI.button(sections,name,UDim2.new(),UDim2.new(),name,function()
			hideBoard()
			playerGui:SetAttribute(attribute,(playerGui:GetAttribute(attribute) or 0)+1)
		end)
		buttons[index].SelectionOrder=index
		buttons[index].TextSize=13
	end
	fieldFirst=buttons[1]
	local open=UI.button(screenGui,"FieldMenuButton",UDim2.fromOffset(12,12),UDim2.fromOffset(74,44),"Menu",toggleBoard)
	open.Visible=false
	local hint=UI.label(screenGui,"FieldMenuHint",UDim2.fromOffset(12,12),UDim2.fromOffset(112,24),"HOLD TAB · MENU",color.Text,"mono",11)
	hint.Visible=false
	local hintShown,hintUntil=false,0
	local legacyWasEnabled
	local wasActive
	refreshField=function()
		local active=inField()
		if active~=wasActive then
			wasActive=active
			screenGui.DisplayOrder=active and 24 or originalOrder
			container.BackgroundTransparency=active and .08 or originalOpacity
			container.Active=active or originalActive
		end
		if active and playerListWasEnabled==nil then
			playerListWasEnabled=starterGui:GetCoreGuiEnabled(playerList)
			starterGui:SetCoreGuiEnabled(playerList,false)
		elseif not active and playerListWasEnabled~=nil then
			starterGui:SetCoreGuiEnabled(playerList,playerListWasEnabled)
			playerListWasEnabled=nil
		end
		local insets=active and Enum.ScreenInsets.CoreUISafeInsets or originalInsets
		if screenGui.ScreenInsets~=insets then screenGui.ScreenInsets=insets end
		local available=active and not isVisible and not boardBlocked()
		local controller=tostring(UserInputService:GetLastInputType()):find("Gamepad")~=nil
		open.Visible=available and UserInputService.TouchEnabled and not controller
		mobileToggle.Visible=not active and UserInputService.TouchEnabled
		if available and not open.Visible and not hintShown then
			hintShown=true;hintUntil=os.clock()+6;task.delay(6,function() if hint.Parent then refreshField() end end)
		end
		hint.Text=controller and "MENU · ↓" or "HOLD TAB · MENU"
		hint.Visible=available and not open.Visible and os.clock()<hintUntil
		local legacyHint=playerGui:FindFirstChild("TABtext")
		if legacyHint and legacyHint:IsA("ScreenGui") then
			if active or sawBoard then
				if legacyWasEnabled==nil then legacyWasEnabled=legacyHint.Enabled end
				legacyHint.Enabled=false
			elseif legacyWasEnabled~=nil then
				legacyHint.Enabled=legacyWasEnabled
				legacyWasEnabled=nil
			end
		end
		sections.Visible=active
		if not active then
			container.Size=originalSize;container.Position=originalPosition;tabBar.Size=originalBar
			playersTab.Position=originalPlayerPosition;playersTab.Size=originalPlayerSize
			settingsTab.Position=originalSettingsPosition;settingsTab.Size=originalSettingsSize
			return
		end
		local view=screenGui.AbsoluteSize
		if view.X<=0 or view.Y<=0 then return end
		local width=math.min(720,view.X-24)
		local columns=width>=620 and 7 or 4
		local rows=math.ceil(#buttons/columns)
		local cellWidth=math.floor((width-20-(columns-1)*6)/columns)
		local navHeight=rows*50
		container.Size=UDim2.fromOffset(width,math.min(520,view.Y-16))
		container.Position=UDim2.fromScale(.5,.5)
		tabBar.Size=UDim2.new(1,-52,0,44)
		sections.Position=UDim2.fromOffset(10,50);sections.Size=UDim2.new(1,-20,0,navHeight)
		for index,b in ipairs(buttons) do
			b.Size=UDim2.fromOffset(cellWidth,44)
			b.Position=UDim2.fromOffset((index-1)%columns*(cellWidth+6),math.floor((index-1)/columns)*50)
			b.NextSelectionUp=buttons[index-columns] or playersTabBtn
			b.NextSelectionDown=buttons[index+columns]
		end
		playersTab.Position=UDim2.fromOffset(0,54+navHeight);playersTab.Size=UDim2.new(1,0,1,-60-navHeight)
		settingsTab.Position=playersTab.Position;settingsTab.Size=playersTab.Size
	end
	for _,attribute in ipairs(fieldBlockers) do playerGui:GetAttributeChangedSignal(attribute):Connect(refreshField) end
	playerGui:GetAttributeChangedSignal("ScavengerBoardOpen"):Connect(function() task.defer(refreshField) end)
	playerGui:GetAttributeChangedSignal("ScavengerLobbyReturnRound"):Connect(hideBoard)
	for _,attribute in ipairs({"ScavengerStatus","SOOSpectating"}) do
		player:GetAttributeChangedSignal(attribute):Connect(function()
			if not inField() then hideBoard() end
			refreshField()
		end)
	end
	screenGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(refreshField)
	screenGui:GetPropertyChangedSignal("Enabled"):Connect(function() if not screenGui.Enabled then hideBoard() end;refreshField() end)
	UserInputService.LastInputTypeChanged:Connect(refreshField)
	GuiService.MenuOpened:Connect(function() if inField() then hideBoard();refreshField() end end)
	GuiService.MenuClosed:Connect(refreshField)
	UserInputService.WindowFocusReleased:Connect(function() if inField() then hideBoard() end end)
	script.Destroying:Connect(function()
		if playerListWasEnabled~=nil then starterGui:SetCoreGuiEnabled(playerList,playerListWasEnabled) end
	end)
	refreshField()
end

-----------------------------------------
-- INPUT HANDLING
-----------------------------------------
-- Tab key: hold to show, release to hide (PC)
UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if input.KeyCode == Enum.KeyCode.Tab then
		if SCAVENGER and UserInputService:GetFocusedTextBox() then return end
		showBoard()
	elseif not gameProcessed and inField() and input.KeyCode==Enum.KeyCode.DPadDown and not isVisible then
		showBoard()
	end
end)

UserInputService.InputEnded:Connect(function(input, gameProcessed)
	if input.KeyCode == Enum.KeyCode.Tab then
		hideBoard()
	end
end)

-- Mobile toggle button
local function isTouchDevice()
	return UserInputService.TouchEnabled and (SCAVENGER or not UserInputService.KeyboardEnabled)
end

if isTouchDevice() then
	mobileToggle.Visible = not inField()
end

mobileToggle.MouseButton1Click:Connect(function()
	toggleBoard()
end)

-- Also show mobile button if touch becomes available later
UserInputService:GetPropertyChangedSignal("TouchEnabled"):Connect(function()
	if refreshField then refreshField()
	elseif isTouchDevice() then
		mobileToggle.Visible = true
	end
end)

-----------------------------------------
-- TEAM SWITCH BUTTONS
-----------------------------------------
local selectTeamRemote = tdmRemotes:WaitForChild("SelectTeam", 10)

local teamSwitchDebounce = false

local teamSwitchSection = Instance.new("Frame")
teamSwitchSection.Name = "TeamSwitchSection"
teamSwitchSection.Size = UDim2.new(1, 0, 0, 44)
teamSwitchSection.BackgroundTransparency = 1
teamSwitchSection.LayoutOrder = 8 -- After LeaveRoomButton (9)
teamSwitchSection.Parent = playersTab
teamSwitchSection.Visible = not SCAVENGER
if SCAVENGER then
 for _,v in ipairs(playersTab:GetDescendants()) do
  if v:IsA("TextLabel") and string.find(string.lower(v.Text),"blue") then v.Text="SCAVENGERS" end
  if v:IsA("TextLabel") and string.find(string.lower(v.Text),"red team") then v.Text="" end
 end
end

local teamSwitchLayout = Instance.new("UIListLayout")
teamSwitchLayout.FillDirection = Enum.FillDirection.Horizontal
teamSwitchLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
teamSwitchLayout.VerticalAlignment = Enum.VerticalAlignment.Center
teamSwitchLayout.Padding = UDim.new(0, 8)
teamSwitchLayout.Parent = teamSwitchSection

local function createTeamButton(teamName: string, teamColor: Color3): TextButton
	local btn = Instance.new("TextButton")
	btn.Name = teamName .. "Button"
	btn.Size = UDim2.new(0.48, 0, 0, 36)
	btn.BackgroundColor3 = (UI and color.Surface or Color3.fromRGB(18, 18, 28))
	btn.BackgroundTransparency = 0.3
	btn.BorderSizePixel = 0
	btn.Text = "Join " .. teamName .. " Team"
	btn.TextColor3 = teamColor
	btn.Font = Enum.Font.GothamBold
	btn.TextScaled = true
	btn.AutoButtonColor = true

	local btnTextConstraint = Instance.new("UITextSizeConstraint")
	btnTextConstraint.MaxTextSize = 13
	btnTextConstraint.MinTextSize = 9
	btnTextConstraint.Parent = btn

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 0)
	corner.Parent = btn

	local stroke = Instance.new("UIStroke")
	stroke.Color = teamColor
	stroke.Transparency = 0.6
	stroke.Thickness = 1
	stroke.Parent = btn

	btn.MouseButton1Click:Connect(function()
		if teamSwitchDebounce then return end
		teamSwitchDebounce = true
		if selectTeamRemote then
			selectTeamRemote:FireServer(teamName)
		end
		task.delay(2, function()
			teamSwitchDebounce = false
		end)
	end)

	return btn
end

local joinBlueBtn = createTeamButton("Blue", Color3.fromRGB(80, 160, 255))
joinBlueBtn.Parent = teamSwitchSection

local joinRedBtn = createTeamButton("Red", Color3.fromRGB(255, 80, 80))
joinRedBtn.Parent = teamSwitchSection

-- Highlight the button for the player's current team
local function updateTeamButtonHighlights()
	local currentTeam = player.Team and player.Team.Name or nil

	local blueStroke = joinBlueBtn:FindFirstChildOfClass("UIStroke")
	local redStroke = joinRedBtn:FindFirstChildOfClass("UIStroke")

	if currentTeam == "Blue" then
		joinBlueBtn.Text = "Blue Team"
		if blueStroke then blueStroke.Transparency = 1 end
		joinRedBtn.Text = "Join Red Team"
		if redStroke then redStroke.Transparency = 1 end
	elseif currentTeam == "Red" then
		joinRedBtn.Text = "Red Team"
		if redStroke then redStroke.Transparency = 1 end
		joinBlueBtn.Text = "Join Blue Team"
		if blueStroke then blueStroke.Transparency = 1 end
	else
		joinBlueBtn.Text = "Join Blue Team"
		if blueStroke then blueStroke.Transparency = 1 end
		joinRedBtn.Text = "Join Red Team"
		if redStroke then redStroke.Transparency = 1 end
	end
end

player:GetPropertyChangedSignal("Team"):Connect(updateTeamButtonHighlights)
player:GetPropertyChangedSignal("Neutral"):Connect(updateTeamButtonHighlights)
updateTeamButtonHighlights()

-----------------------------------------
-- LEAVE ROOM BUTTON
-----------------------------------------
if UI then
	local round=ReplicatedStorage:WaitForChild("Scavenger")
	local confirmRound
	local confirmUntil=0
	local confirm=UI.panel(screenGui,"ConfirmLeaveRoom",UDim2.fromScale(.5,.5),UDim2.new(.9,0,0,160),true)
	confirm.AnchorPoint=Vector2.new(.5,.5);confirm.Visible=false;confirm.ZIndex=20
	UI.make("UISizeConstraint",confirm,"Limit",{MaxSize=Vector2.new(410,160)})
	UI.label(confirm,"Title",UDim2.fromOffset(12,9),UDim2.new(1,-24,0,26),"RETURN TO LOBBY?",color.Accent,"heading",18)
	UI.label(confirm,"Warning",UDim2.fromOffset(12,39),UDim2.new(1,-24,0,54),"Leaving the room forfeits any unsecured loot.",color.Text)
	local cancel
	local function dismiss()
		confirm.Visible=false
		if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(confirm) then GuiService.SelectedObject=leaveButton end
	end
	cancel=UI.button(confirm,"Cancel",UDim2.new(0,12,1,-56),UDim2.new(.5,-16,0,44),"Stay",dismiss)
	UI.button(confirm,"Leave",UDim2.new(.5,4,1,-56),UDim2.new(.5,-16,0,44),"Return to lobby",function()
		dismiss()
		if os.clock()<confirmUntil and confirmRound==round:GetAttribute("Round") then
			leaveRoomRemote:FireServer(confirmRound);hideBoard()
		end
	end,true)
	container:GetPropertyChangedSignal("Visible"):Connect(function()if not container.Visible then dismiss() end end)
	leaveButton.Activated:Connect(function()
		local id=round:GetAttribute("Round")
		if player:GetAttribute("ScavengerStatus")~="Active" then leaveRoomRemote:FireServer(id);hideBoard();return end
		confirmRound=id;confirmUntil=os.clock()+5
		confirm.Visible=true;UI.reveal(confirm,UI.Alpha.Modal)
		task.delay(5,function()if confirm.Visible and os.clock()>=confirmUntil then dismiss() end end)
		if tostring(UserInputService:GetLastInputType()):find("Gamepad") then GuiService.SelectedObject=cancel end
	end)
else
	leaveButton.MouseButton1Click:Connect(function()leaveRoomRemote:FireServer()end)
end

-----------------------------------------
-- SETTINGS
-----------------------------------------
local settingsList = settingsTab:FindFirstChild("SettingsList")

if settingsList then
	-- Exposure Compensation toggle
	local exposureRow = settingsList:FindFirstChild("ExposureCompRow")
	if exposureRow then
		local exposureBtn = exposureRow:FindFirstChild("ToggleButton")
		if exposureBtn then
			local exposureOn = false
			exposureBtn.MouseButton1Click:Connect(function()
				exposureOn = not exposureOn
				if exposureOn then
					Lighting.ExposureCompensation = 1
					exposureBtn.Text = "ON"
					exposureBtn.BackgroundColor3 = Color3.fromRGB(35, 90, 55)
					exposureBtn.TextColor3 = Color3.fromRGB(80, 220, 100)
				else
					Lighting.ExposureCompensation = 0
					exposureBtn.Text = "OFF"
					exposureBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 55)
					exposureBtn.TextColor3 = Color3.fromRGB(160, 160, 180)
				end
			end)
		end
	end

	-- Render Fidelity cycle (FIXED: Property cannot be changed at runtime)
	local fidelityRow = settingsList:FindFirstChild("RenderFidelityRow")
	if fidelityRow then
		local fidelityBtn = fidelityRow:FindFirstChild("ToggleButton")
		if fidelityBtn then
			local isPerformance = true

			fidelityBtn.MouseButton1Click:Connect(function()
				isPerformance = not isPerformance
				if isPerformance then
					fidelityBtn.Text = "PERFORMANCE"
					fidelityBtn.BackgroundColor3 = Color3.fromRGB(35, 90, 55)
					fidelityBtn.TextColor3 = Color3.fromRGB(80, 220, 100)
				else
					fidelityBtn.Text = "PRECISE"
					fidelityBtn.BackgroundColor3 = Color3.fromRGB(110, 75, 25)
					fidelityBtn.TextColor3 = Color3.fromRGB(255, 200, 80)
				end

				-- ⚠️ RenderFidelity cannot be changed via script! 
				-- The lines attempting to change descendant.RenderFidelity have been removed 
				-- so your script no longer crashes.
			end)
		end
	end

	-- Global Shadows toggle
	local shadowsRow = settingsList:FindFirstChild("ShadowsRow")
	if shadowsRow then
		local shadowsBtn = shadowsRow:FindFirstChild("ToggleButton")
		if shadowsBtn then
			local shadowsOn = true
			shadowsBtn.MouseButton1Click:Connect(function()
				shadowsOn = not shadowsOn
				if shadowsOn then
					Lighting.GlobalShadows = true
					shadowsBtn.Text = "ON"
					shadowsBtn.BackgroundColor3 = Color3.fromRGB(35, 90, 55)
					shadowsBtn.TextColor3 = Color3.fromRGB(80, 220, 100)
				else
					Lighting.GlobalShadows = false
					shadowsBtn.Text = "OFF"
					shadowsBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 55)
					shadowsBtn.TextColor3 = Color3.fromRGB(160, 160, 180)
				end
			end)
		end
	end
end

-----------------------------------------
-- PLAYER JOIN/LEAVE
-----------------------------------------
local function onPlayerAdded(playerObj: Player)
	setupPlayerTeamListener(playerObj)
	-- If the board is visible, add them immediately
	if isVisible and playerObj.Team and not playerObj.Neutral then
		addPlayerToList(playerObj)
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(removePlayerFromList)

-- Setup existing players
for _, p in Players:GetPlayers() do
	setupPlayerTeamListener(p)
end

-----------------------------------------
-- INITIAL STATE
-----------------------------------------
container.Visible = false
