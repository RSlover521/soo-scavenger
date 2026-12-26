local UI = require(script.Parent.UI)
local Config = require(script.Parent.Config)
local Rarity = require(script.Parent.RarityPresentation)
local MapConfig = require(script.Parent.MapConfig)
local color, size = UI.Color, UI.Size
local Staging = {}
local mapDescription = "Alderbank is a fictional corporate research and development office building with labs. Search its abandoned halls for valuable resources."

local nav = {"Map", "Pack", "Market", "Gear", "Missions", "Help", "Settings"}
local tabColors = {
	Map = color.Sky, Pack = color.Accent, Market = color.Warning, Gear = color.Accent,
	Missions = color.Lilac, Help = color.Sky, Settings = color.Muted,
}
local icons = {
	Map = {{1,4,5,14},{8,2,5,14},{15,4,4,14}},
	Pack = {{3,4,14,2},{2,6,16,5},{2,11,2,7},{16,11,2,7},{4,16,12,2},{6,12,8,2},{6,1,8,3}},
	Market = {{2,2,16,3},{1,6,5,3},{8,6,4,3},{14,6,5,3},{3,10,3,8},{14,10,3,8},{6,16,8,2},{8,11,4,5}},
	Gear = {{1,4,16,2},{1,10,16,2},{1,16,16,2},{5,2,3,6},{11,8,3,6},{5,14,3,6}},
	Missions = {{3,3,14,2},{3,5,2,12},{15,5,2,12},{3,17,14,2},{7,1,6,5},{7,8,6,2},{7,12,6,2}},
	Help = {{5,2,8,2},{3,4,2,3},{13,4,2,5},{8,9,7,2},{8,11,2,3},{8,16,2,2}},
	Settings = {{7,1,6,5},{7,14,6,5},{1,7,5,6},{14,7,5,6},{4,4,12,3},{4,13,12,3},{4,7,3,6},{13,7,3,6}},
}
local wideShade = {{0, 0}, {.22, .09}, {.42, .26}, {.64, .82}, {1, .97}}

local function singleLine(label)
	label.TextWrapped = false
	label.TextTruncate = Enum.TextTruncate.AtEnd
	return label
end

local function buttonFill(button, idle, focus, pressed)
	local base, selected, tween = idle, false, nil
	local function refresh()
		local state = button.GuiState
		local tint = base
		if button.Active then
			if state == Enum.GuiState.Press then
				tint = pressed
			elseif selected or state == Enum.GuiState.Hover then
				tint = focus
			end
		end
		if tween then tween:Cancel() end
		tween = UI.tween(button, UI.Motion.Focus, {BackgroundColor3 = tint})
	end
	button.SelectionGained:Connect(function() selected = true; refresh() end)
	button.SelectionLost:Connect(function() selected = false; refresh() end)
	button:GetPropertyChangedSignal("GuiState"):Connect(refresh)
	return function(nextBase, nextFocus, nextPressed)
		base, focus, pressed = nextBase, nextFocus, nextPressed
		refresh()
	end
end

function Staging.start(gui, player, actions)
	local input = game:GetService("UserInputService")
	local selection = game:GetService("GuiService")
	local textService = game:GetService("TextService")
	local pg = gui.Parent
	-- Keep controls in the HUD's safe area while covering the world behind its insets.
	local backdrop = UI.make("ScreenGui", pg, "ScavengerStagingBackdrop", {
		DisplayOrder = -1, Enabled = false, ResetOnSpawn = false,
		ScreenInsets = Enum.ScreenInsets.None, ClipToDeviceSafeArea = false,
	})
	UI.line(backdrop, "Background", UDim2.new(), UDim2.fromScale(1, 1), color.Background)
	local room = UI.line(gui, "Staging", UDim2.new(), UDim2.fromScale(1, 1), color.Background)
	room.Visible = false
	room.SelectionGroup = true
	local scene = UI.make("ViewportFrame", room, "SectorPreview", {
		Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(100, 118, 124), BorderSizePixel = 0,
		Ambient = Color3.fromRGB(144, 154, 160), LightColor = Color3.fromRGB(219, 211, 187),
		LightDirection = Vector3.new(-1, -.72, -.45), ImageColor3 = Color3.fromRGB(225, 235, 230),
	})
	local camera = UI.make("Camera", scene, "SectorCamera", {})
	scene.CurrentCamera = camera
	local shade = UI.line(room, "Shade", UDim2.new(), UDim2.fromScale(1, 1), color.Background)
	UI.gradient(shade, "TextScrim", 0, wideShade)
	local rim = UI.line(room, "EdgeShade", UDim2.new(), UDim2.fromScale(1, 1), color.Background)
	UI.gradient(rim, "VerticalShade", 90, {{0, .1}, {.19, .77}, {.48, 1}, {.7, .95}, {1, 0}})
	local stacked = UI.line(room, "StackedShade", UDim2.new(), UDim2.fromScale(1, 1), color.Background)
	UI.gradient(stacked, "PortraitScrim", 90, {{0, .85}, {.19, .92}, {.32, .45}, {.48, .06}, {1, 0}})

	local mast = UI.line(room, "Masthead", UDim2.new(), UDim2.new(), color.Background)
	mast.BackgroundTransparency = .14
	UI.line(mast, "Rule", UDim2.new(0, 0, 1, -1), UDim2.new(1, 0, 0, 1))
	local brandBar = UI.line(mast, "BrandMark", UDim2.new(), UDim2.new(), color.Accent)
	local brand = singleLine(UI.label(mast, "Wordmark", UDim2.new(), UDim2.new(), "STASH", color.Accent, "display", 26))
	local portrait = UI.make("ImageLabel", mast, "Portrait", {
		AnchorPoint = Vector2.new(1, .5), BackgroundColor3 = color.Raised, BorderSizePixel = 0,
		Image = player.UserId > 0 and string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150", player.UserId) or "",
	})
	UI.trim(portrait, color.Accent)
	local profile = singleLine(UI.label(mast, "Profile", UDim2.new(), UDim2.new(), player.DisplayName, color.Text, "heading", 15))
	profile.TextXAlignment = Enum.TextXAlignment.Right
	local rankBox = UI.make("Frame", mast, "Rank", {BackgroundTransparency = 1})
	local rankTitle = UI.label(rankBox, "Title", UDim2.new(), UDim2.new(1,0,.46,0), "", color.Text, "heading", 15)
	local rankXP = UI.label(rankBox, "Experience", UDim2.fromScale(0,.46), UDim2.new(1,0,.43,0), "", color.Text, "mono", 13)
	for _, text in ipairs({rankTitle, rankXP}) do
		text.TextScaled = true
		text.TextWrapped = false
		UI.make("UITextSizeConstraint", text, "Limit", {MinTextSize=8, MaxTextSize=text.TextSize})
	end
	local track = UI.line(rankBox, "Track", UDim2.new(0,0,1,-3), UDim2.new(1,0,0,3), color.Raised)
	local fill = UI.line(track, "Fill", UDim2.new(), UDim2.fromScale(0,1), color.Accent)

	local hero = UI.make("Frame", room, "Deployment", {BackgroundTransparency = 1})
	local status = singleLine(UI.label(hero, "Status", UDim2.new(), UDim2.new(), "IN LOBBY", color.Accent, "heading"))
	local title = singleLine(UI.label(hero, "Title", UDim2.new(), UDim2.new(), "DEPLOYMENT", color.Text, "display"))
	local rule = UI.line(hero, "Rule", UDim2.new(), UDim2.new(), color.Accent)
	local counter = singleLine(UI.label(hero, "Countdown", UDim2.new(), UDim2.new(), "", color.Text, "heading"))
	UI.make("UITextSizeConstraint", counter, "TypeLimit", {MinTextSize = 10, MaxTextSize = 20})
	local objectiveLabel = singleLine(UI.label(hero, "ObjectiveLabel", UDim2.new(), UDim2.new(), "FIELD OBJECTIVE", color.Accent, "mono", size.Caption))
	local objective = UI.label(hero, "Objective", UDim2.new(), UDim2.new(), "", color.Text)
	local wallet = UI.trim(UI.line(hero, "Wallet", UDim2.new(), UDim2.new(), color.Background), color.Warning, UI.Border.Feature)
	local pack = UI.trim(UI.line(hero, "PackMeter", UDim2.new(), UDim2.new(), color.Background), color.Sky)
	local coin = UI.line(wallet, "Coin", UDim2.new(), UDim2.new(), color.Warning)
	UI.round(coin, 20)
	local stamp = UI.label(coin, "Stamp", UDim2.new(), UDim2.fromScale(1, 1), "$", color.Background, "display", 17)
	stamp.TextXAlignment = Enum.TextXAlignment.Center
	local balance = singleLine(UI.label(hero, "Balance", UDim2.new(), UDim2.new(), "", color.Warning, "display"))
	local capacity = singleLine(UI.label(hero, "Capacity", UDim2.new(), UDim2.new(), "", color.Sky, "heading"))
	for _, metric in ipairs({balance, capacity}) do
		metric.TextScaled = true
		metric.TextXAlignment = Enum.TextXAlignment.Center
		UI.make("UITextSizeConstraint", metric, "TypeLimit", {MinTextSize = 10, MaxTextSize = 21})
	end
	local queue = UI.button(hero, "Queue", UDim2.new(), UDim2.new(), "", actions.Queue, true)
	local acknowledged = false
	local keep = UI.button(hero, "ContinueWaiting", UDim2.new(), UDim2.new(), "Keep waiting", function()
		acknowledged = true
		selection.SelectedObject = queue
	end, true)
	keep.Visible = false
	local queueFill = buttonFill(queue, color.Accent, color.Text, color.AccentDim)
	local queueLabel = singleLine(UI.label(queue, "Action", UDim2.fromOffset(16, 0), UDim2.new(1, -68, 1, 0), "Join next round", color.Background, "heading", 17))
	local arrowWell = UI.line(queue, "Direction", UDim2.new(1, -46, 0, 0), UDim2.new(0, 46, 1, 0), color.Background)
	UI.round(arrowWell, UI.Radius.Control)
	arrowWell.BackgroundTransparency = .84
	local arrow = UI.label(arrowWell, "Arrow", UDim2.new(), UDim2.fromScale(1, 1), "→", color.Background, "heading", 25)
	arrow.TextXAlignment = Enum.TextXAlignment.Center
	local details = UI.line(room, "MapDetails", UDim2.new(), UDim2.new(), color.Background)
	UI.trim(details, color.AccentDim)
	details.BackgroundTransparency = UI.Alpha.Hud
	local mapTag = singleLine(UI.label(details, "Tag", UDim2.new(), UDim2.new(), "DEPLOYMENT AREA", color.Muted, "mono", size.Caption))
	local mapName = singleLine(UI.label(details, "MapName", UDim2.new(), UDim2.new(), "Alderbank", color.Accent, "display", 28))
	local description = UI.label(details, "MapDescription", UDim2.new(), UDim2.new(), mapDescription, color.Text)
	local loadout = singleLine(UI.label(details, "Loadout", UDim2.new(), UDim2.new(), "", color.Muted, "mono", size.Caption))
	for _, label in ipairs({mapTag, mapName, description, loadout}) do
		label.TextXAlignment = Enum.TextXAlignment.Right
	end
	local notice = UI.panel(room, "Notification", UDim2.new(), UDim2.new(), true)
	notice.ZIndex = 3
	notice.Visible = false
	local message = UI.label(notice, "Message", UDim2.fromOffset(10, 4), UDim2.new(1, -20, 1, -8), "", color.Warning, nil, 13)

	local dock = UI.line(room, "Navigation", UDim2.new(), UDim2.new(), color.Background)
	UI.line(dock, "Rule", UDim2.new(), UDim2.new(1, 0, 0, 1))
	local tabs = {}
	for _, name in ipairs(nav) do
		local tab = UI.button(dock, name, UDim2.new(), UDim2.new(), "", actions[name], false, tabColors[name])
		tab.BackgroundColor3 = color.Surface
		buttonFill(tab, color.Surface, color.Selected, color.Raised)
		local icon = UI.make("Frame", tab, "Indicator", {Size = UDim2.fromOffset(size.Icon, size.Icon), BackgroundTransparency = 1})
		local scale = UI.make("UIScale", icon, "IconScale", {Scale = 1})
		for _, part in ipairs(icons[name]) do
			UI.line(icon, "Stroke", UDim2.fromOffset(part[1], part[2]), UDim2.fromOffset(part[3], part[4]), tabColors[name])
		end
		local label = singleLine(UI.label(tab, "Label", UDim2.new(), UDim2.new(), name, color.Text, "heading"))
		table.insert(tabs, {Button = tab, Icon = icon, Scale = scale, Label = label})
	end
	queue.NextSelectionDown = tabs[1].Button

	local noticeFits = false
	local previousMouse, previousIcon, preview
	local lastData, lastCountdown, lastQueued, lastFeedback
	local function showFeedback()
		local context = lastQueued and "IN LOBBY  /  QUEUED" or "IN LOBBY"
		notice.Visible = lastFeedback ~= nil and noticeFits
		if notice.Visible then message.Text = lastFeedback end
		status.Text = lastFeedback and not noticeFits and (context .. "  /  " .. lastFeedback) or context
	end
	local buttonWidth, buttonY, buttonSize = 0, 0, 0
	local function layout()
		local view = gui.AbsoluteSize
		if view.X <= 0 or view.Y <= 0 then return end
		local sideBySide = view.X >= 480 and view.X / view.Y >= 1.12
		local short = view.Y < 350
		local inset = math.clamp(math.floor(view.X * .042), 12, 72)
		local headerHeight = short and 43 or 61
		local portraitSize = short and 28 or 36
		mast.Size = UDim2.new(1, 0, 0, headerHeight)
		brandBar.Position = UDim2.new(0, inset, .5, -9)
		brandBar.Size = UDim2.fromOffset(3, 18)
		brand.Position = UDim2.fromOffset(inset + 11, 0)
		brand.Size = UDim2.new(.52, -inset - 11, 1, 0)
		brand.TextSize = short and 20 or view.X < 420 and 19 or 27
		portrait.Position = UDim2.new(1, -inset, .5, 0)
		portrait.Size = UDim2.fromOffset(portraitSize, portraitSize)
		profile.TextSize = short and 13 or 15
		local left = inset + (short and 86 or view.X < 420 and 81 or 118)
		local right = view.X - inset - portraitSize - 10
		profile.Visible = right - left >= 410
		local width = math.clamp(right - left - (profile.Visible and 150 or 0), 0, 270)
		local x = profile.Visible and math.max(left, math.floor((view.X-width)/2)) or left
		rankBox.Position = UDim2.fromOffset(x, 3)
		rankBox.Size = UDim2.new(0, width, 1, -8)
		profile.Position = UDim2.fromOffset(x + width + 10, 0)
		profile.Size = UDim2.new(0, math.max(0,right - x - width - 10), 1, 0)

		local navWidth = view.X - 2 * inset
		local gap, minWidth = view.X >= 760 and 10 or view.X < 500 and 5 or 6, 58
		local columns = math.clamp(math.floor((navWidth + gap) / (minWidth + gap)), 1, #tabs)
		if columns < #tabs and columns >= 4 then columns = 4 end
		local rows = math.ceil(#tabs / columns)
		local tabHeight = short and size.Touch or view.Y >= 620 and 66 or 51
		local dockHeight = rows * tabHeight + (rows - 1) * gap + 12
		dock.Size = UDim2.new(1, 0, 0, dockHeight)
		dock.Position = UDim2.new(0, 0, 1, -dockHeight)
		local tabWidth = math.floor((navWidth - gap * (columns - 1)) / columns)
		for i, tab in ipairs(tabs) do
			local row = math.floor((i - 1) / columns)
			local cell = (i - 1) % columns
			local rowCount = math.min(columns, #tabs - row * columns)
			local rowInset = math.floor((navWidth - rowCount * tabWidth - (rowCount - 1) * gap) / 2)
			tab.Button.Position = UDim2.fromOffset(inset + rowInset + cell * (tabWidth + gap), 6 + row * (tabHeight + gap))
			tab.Button.Size = UDim2.fromOffset(tabWidth, tabHeight)
			local inline = tabWidth >= 134
			local iconSize = tabHeight >= 60 and 30 or short and 20 or 24
			tab.Scale.Scale = iconSize / size.Icon
			tab.Icon.AnchorPoint = Vector2.new(inline and 0 or .5, 0)
			tab.Icon.Position = inline and UDim2.fromOffset(13, math.floor((tabHeight - iconSize) / 2)) or UDim2.new(.5, 0, 0, 3)
			tab.Label.Position = UDim2.fromOffset(inline and 51 or 0, inline and 0 or iconSize + 4)
			tab.Label.Size = UDim2.new(1, inline and -55 or 0, 1, inline and 0 or -iconSize - 5)
			tab.Label.TextSize = inline and 16 or tabWidth >= 84 and 14 or 12
			tab.Label.TextXAlignment = inline and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center
			tab.Button.NextSelectionUp = tabs[i - columns] and tabs[i - columns].Button or queue
			local nextRow = tabs[math.min(i + columns, #tabs)]
			tab.Button.NextSelectionDown = row + 1 < rows and nextRow.Button or nil
			tab.Button.NextSelectionLeft = cell > 0 and tabs[i - 1].Button or nil
			tab.Button.NextSelectionRight = cell + 1 < rowCount and tabs[i + 1].Button or nil
		end

		local bottom = view.Y - dockHeight
		local available = bottom - headerHeight
		local heroWidth = sideBySide and math.min(math.floor(view.X * .48), 540) or math.min(navWidth, 475)
		local pad = UI.Space.Inset
		local detailWidth = math.min(360, sideBySide and navWidth - heroWidth - pad or navWidth)
		local descriptionWidth = math.max(1, detailWidth - pad * 2)
		local compactDetails = available < 230 or detailWidth < 300
		mapName.TextSize = compactDetails and 21 or 28
		description.TextSize = compactDetails and 13 or 15
		local descriptionHeight = math.ceil(textService:GetTextSize(
			mapDescription, description.TextSize, description.Font, Vector2.new(descriptionWidth, 1000)
		).Y) + 3
		local nameHeight = mapName.TextSize + 5
		local descriptionY = 22 + nameHeight + 4
		local loadoutY = descriptionY + descriptionHeight + 6
		loadout.Visible = sideBySide and view.X >= 760
		local detailsHeight = loadout.Visible and loadoutY + 22 or loadoutY + 2
		-- Keep the map name and actions separate on shallow phone viewports.
		local detailBudget = available - (sideBySide and 12 or 176)
		description.Visible = detailsHeight <= detailBudget
		if not description.Visible then
			loadout.Visible = false
			detailsHeight = descriptionY
		end
		details.Visible = detailsHeight <= detailBudget
		local detailsY = bottom - UI.Space.Small - detailsHeight
		local detailsX = view.X - inset - detailWidth
		details.Position = UDim2.fromOffset(detailsX, detailsY)
		details.Size = UDim2.fromOffset(detailWidth, detailsHeight)
		mapTag.Position = UDim2.fromOffset(pad, 8)
		mapTag.Size = UDim2.fromOffset(descriptionWidth, 14)
		mapName.Position = UDim2.fromOffset(pad, 22)
		mapName.Size = UDim2.fromOffset(descriptionWidth, nameHeight)
		description.Position = UDim2.fromOffset(pad, descriptionY)
		description.Size = UDim2.fromOffset(descriptionWidth, descriptionHeight)
		loadout.Position = UDim2.fromOffset(pad, loadoutY)
		loadout.Size = UDim2.fromOffset(descriptionWidth, 15)

		local heroBottom = (sideBySide or not details.Visible) and bottom - 4 or detailsY - pad
		local heroAvailable = heroBottom - headerHeight
		local dense = heroAvailable < 220
		local heroHeight = dense and 153 or heroAvailable < 340 and 211 or 332
		local heroY = sideBySide and headerHeight + math.max(0, math.floor((heroAvailable - heroHeight) * .47))
			or math.max(headerHeight, heroBottom - heroHeight)
		hero.Position = UDim2.fromOffset(inset, heroY)
		hero.Size = UDim2.fromOffset(heroWidth, heroHeight)
		status.Size = UDim2.new(1, 0, 0, 16)
		status.TextSize = dense and 12 or 13
		title.Position = UDim2.fromOffset(0, dense and 14 or 19)
		local display = math.min(math.floor(heroWidth / 8), dense and 25 or heroHeight == 211 and 39 or 66)
		title.Size = UDim2.new(1, 0, 0, display + (dense and 5 or 12))
		title.TextSize = display
		local statusY = dense and 41 or heroHeight == 211 and 66 or 106
		rule.Visible = not dense and heroHeight == 332
		rule.Position = UDim2.fromOffset(0, statusY - 8)
		rule.Size = UDim2.fromOffset(44, 2)
		counter.Position = UDim2.fromOffset(0, statusY)
		counter.Size = UDim2.new(1, 0, 0, dense and 20 or 30)
		objectiveLabel.Visible = heroHeight == 332
		objectiveLabel.Position = UDim2.fromOffset(0, 153)
		objectiveLabel.Size = UDim2.new(1, 0, 0, 17)
		local objectiveY = dense and 61 or heroHeight == 211 and 97 or 175
		objective.Position = UDim2.fromOffset(0, objectiveY)
		objective.Size = UDim2.new(1, 0, 0, dense and 28 or heroHeight == 211 and 32 or 42)
		objective.TextSize = dense and 12 or heroHeight == 211 and 14 or 17
		objective.TextTruncate = Enum.TextTruncate.AtEnd
		objective.TextYAlignment = Enum.TextYAlignment.Top
		local large = heroHeight == 332
		local metricY = dense and 90 or large and 224 or 133
		local metricHeight = dense and 16 or large and 40 or 23
		local cashWidth = math.floor(heroWidth * .53)
		local packX = cashWidth + pad
		wallet.Visible, pack.Visible = not dense, not dense
		wallet.Position = UDim2.fromOffset(0, metricY)
		wallet.Size = UDim2.fromOffset(cashWidth, metricHeight)
		pack.Position = UDim2.fromOffset(packX, metricY)
		pack.Size = UDim2.fromOffset(heroWidth - packX, metricHeight)
		local diameter = large and 28 or 17
		coin.Position = UDim2.new(0, 6, .5, -math.floor(diameter / 2))
		coin.Size = UDim2.fromOffset(diameter, diameter)
		stamp.TextSize = large and 20 or 13
		local indent = dense and 0 or diameter + 9
		balance.Position = UDim2.fromOffset(indent, metricY)
		balance.Size = UDim2.fromOffset(cashWidth - indent - 5, metricHeight)
		capacity.Position = UDim2.fromOffset(packX + 4, metricY)
		capacity.Size = UDim2.fromOffset(heroWidth - packX - 8, metricHeight)
		balance.TypeLimit.MaxTextSize = large and 21 or dense and 13 or 16
		capacity.TypeLimit.MaxTextSize = large and 18 or dense and 12 or 14
		local buttonHeight = dense and size.Touch or heroHeight == 211 and 48 or 56
		buttonWidth, buttonY, buttonSize = heroWidth, heroHeight - buttonHeight, buttonHeight
		queue.Position = UDim2.fromOffset(0, heroHeight - buttonHeight)
		queue.Size = UDim2.fromOffset(heroWidth, buttonHeight)
		arrowWell.Visible = heroWidth >= 224
		queueLabel.Position = UDim2.fromOffset(arrowWell.Visible and 16 or 6, 0)
		queueLabel.Size = UDim2.new(1, arrowWell.Visible and -68 or -12, 1, 0)
		queueLabel.TextXAlignment = arrowWell.Visible and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center
		queueLabel.TextSize = arrowWell.Visible and 18 or 15
		noticeFits = sideBySide and detailsY >= headerHeight + 56 or not sideBySide and heroY - headerHeight >= 54
		notice.Position = UDim2.fromOffset(sideBySide and detailsX or inset, headerHeight + 6)
		notice.Size = UDim2.fromOffset(detailWidth, 42)
		showFeedback()
		shade.Visible = sideBySide
		stacked.Visible = not sideBySide

		-- Framed on the north approach in the restored geometry's local stud coordinates.
		scene.Visible = preview ~= nil
		scene.Size = UDim2.new(1, 0, sideBySide and 1 or .56, 0)
		camera.FieldOfView = sideBySide and 44 or 51
		camera.CFrame = CFrame.lookAt(Vector3.new(23, 9, -227), Vector3.new(sideBySide and 69 or 28, 24, -16))
	end

	local function mountPreview(geometry)
		if not geometry or not geometry:IsA("Model") or preview then return end
		preview = geometry:Clone()
		if not preview then return end
		-- Scale the tactical-map copy back to full-size studs for a ground-level shot.
		local pivot = preview:GetPivot()
		local factor = 1 / MapConfig.GeometryScale
		preview:ScaleTo(preview:GetScale() * factor)
		preview:PivotTo(pivot.Rotation + pivot.Position * factor)
		preview.Parent = scene
		scene.Visible = true
	end
	local geometryConnection
	local function setVisible(visible)
		if room.Visible == visible then return end
		room.Visible = visible
		backdrop.Enabled = visible
		pg:SetAttribute("ScavengerStagingVisible", visible)
		if visible then
			mountPreview(script.Parent:FindFirstChild("MapGeometry"))
			if not preview then
				geometryConnection = script.Parent.ChildAdded:Connect(function(child)
					if child.Name == "MapGeometry" then mountPreview(child) end
				end)
			end
			layout()
			previousMouse, previousIcon = input.MouseBehavior, input.MouseIconEnabled
			if tostring(input:GetLastInputType()):find("Gamepad") then selection.SelectedObject = queue end
			UI.reveal(rim, 0)
		else
			if geometryConnection then geometryConnection:Disconnect(); geometryConnection = nil end
			if preview then preview:Destroy(); preview = nil end
			scene.Visible = false
			if selection.SelectedObject and selection.SelectedObject:IsDescendantOf(room) then selection.SelectedObject = nil end
			input.MouseBehavior, input.MouseIconEnabled = previousMouse, previousIcon
		end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	gui.Destroying:Connect(function()
		setVisible(false)
		backdrop:Destroy()
	end)

	local lastLoadoutCheck = 0
	return function(data, remaining, blocked, feedback)
		local waiting = data and data.Status ~= "Active" and data.Status ~= "SaveFailed"
			and not player:GetAttribute("SOOSpectating")
		setVisible(not not waiting and gui.Enabled and not blocked)
		if not room.Visible then return false end
		input.MouseBehavior, input.MouseIconEnabled = Enum.MouseBehavior.Default, true

		if data.Equipment then
			if lastData~=data then
				loadout.TextColor3=Rarity.WeaponColor(data.Equipment.BackpackRarity) or color.Muted
				loadout.Text=(data.Equipment.BackpackSummary or data.Equipment.BackpackName).."  ·  "..(data.Equipment.GearName or "No protective gear")
			end
		elseif loadout.Visible and os.clock() >= lastLoadoutCheck then
			lastLoadoutCheck = os.clock() + .5
			local names = {}
			local equipped = player.Character and player.Character:FindFirstChildOfClass("Tool")
			for _, container in pairs({player.Character, player:FindFirstChildOfClass("Backpack")}) do
				for _, item in ipairs(container:GetChildren()) do
					if item:IsA("Tool") then
						local v=Config.Weapons.Variants[item:GetAttribute("WeaponId") or item.Name]
						table.insert(names,v and v.Label or item.Name)
					end
				end
			end
			table.sort(names)
			local v=equipped and Config.Weapons.Variants[equipped:GetAttribute("WeaponId") or equipped.Name]
			loadout.TextColor3=v and Rarity.WeaponColor(v.Rarity) or color.Muted
			loadout.Text = equipped and ("EQUIPPED / " .. (v and v.Label or equipped.Name))
				or #names > 0 and ("LOADOUT / " .. table.concat(names, "  ·  ")) or ""
		end
		local mm = data.Matchmaking
		counter.TextScaled = mm ~= nil
		local queued = data.Queued ~= false
		local queueChanged = queued ~= lastQueued
		if queueChanged then
			lastQueued = queued
			queueLabel.Text = queued and "Stay in lobby" or "Join next round"
			queueLabel.TextColor3 = queued and color.Text or color.Background
			arrow.Text = queued and "←" or "→"
			arrow.TextColor3 = queued and color.Accent or color.Background
			if queued then
				queueFill(color.Selected, color.Button, color.Raised)
			else
				queueFill(color.Accent, Color3.fromRGB(157, 255, 218), color.AccentDim)
			end
		end
		if feedback ~= lastFeedback or queueChanged then
			lastFeedback = feedback
			showFeedback()
		end
		local intermission = data.Phase == "Intermission"
		local counting = queued and intermission and remaining > 0
		local nextCountdown = "Prepare your loadout"
		if counting then
			nextCountdown = string.format("%02d:%02d", math.floor(remaining / 60), remaining % 60)
		elseif queued then
			nextCountdown = intermission and "Awaiting assignment" or "Awaiting next round"
		end
		if mm then
			local state = mm.State
			local locked = state == "Teleporting" or state == "Arriving" or state == "Returning" or state == "InMatch"
			if not mm.LongWait then acknowledged = false end
			local offer = mm.LongWait == true and not acknowledged
			keep.Visible = offer
			local width = offer and math.floor((buttonWidth - 8)/2) or buttonWidth
			queue.Size = UDim2.fromOffset(width, buttonSize)
			keep.Position = UDim2.fromOffset(width + 8, buttonY)
			keep.Size = UDim2.fromOffset(width, buttonSize)
			arrowWell.Visible = width >= 224
			queueLabel.Position = UDim2.fromOffset(arrowWell.Visible and 16 or 6, 0)
			queueLabel.Size = UDim2.new(1, arrowWell.Visible and -68 or -12, 1, 0)
			queue.Visible = not locked
			queueLabel.Text = queued and "Cancel" or "Play"
			counting = false
			if state == "Countdown" then
				nextCountdown = string.format("Match found!  %ds  ·  %d/5", mm.Seconds, mm.Selected)
			elseif state == "Searching" then
				nextCountdown = string.format("Searching for players…  %ds  ·  %d waiting", mm.Elapsed, mm.Waiting)
			elseif state == "Joining" then
				nextCountdown = "Joining queue…"
			elseif state == "Returning" then
				nextCountdown = "Returning to lobby…"
			elseif state == "InMatch" then
				nextCountdown = "Match in progress"
			elseif locked then
				nextCountdown = "Preparing your match…"
			else
				nextCountdown = "Solo  ·  2–5 players"
			end
		end
		if lastCountdown ~= nextCountdown then
			lastCountdown = nextCountdown
			counter.Text = nextCountdown
			counter.TextColor3 = counting and color.Warning or color.Text
		end
		local timerSize = counter.Size.Y.Offset == 20 and 16 or counting and 30 or 20
		if counter.TextSize ~= timerSize then counter.TextSize = timerSize end
		if lastData ~= data or (mm and mm.LongWait) then
			lastData = data
			rankBox.Visible = data.Progression ~= nil
			if data.Progression then
				local name, progress, tint, fraction = Rarity.Rank(data.Progression)
				rankTitle.Text, rankTitle.TextColor3 = name, tint
				rankXP.Text = progress
				fill.Size, fill.BackgroundColor3 = UDim2.fromScale(fraction,1), tint
			end
			local goal
			for _, entry in ipairs(data.Objectives or {}) do
				if not entry.Completed then
					goal = string.format("%s  %s / %s", entry.Text, entry.Progress, entry.Target)
					break
				end
			end
			objectiveLabel.Text = mm and ((mm.LongWait and not acknowledged) or mm.Message) and "MATCHMAKING" or "FIELD OBJECTIVE"
			objective.Text = mm and (mm.LongWait and not acknowledged and "Taking longer than expected. Keep waiting or cancel anytime." or mm.Message) or goal or "Search the sector and reach your assigned extraction."
			balance.Text = tostring(data.ScavengerCash or 0) .. " CASH"
			capacity.Text = string.format("PACK  %d / %d", data.Count, data.Capacity or Config.CarryLimit)
		end
		return true
	end, setVisible
end

return Staging
