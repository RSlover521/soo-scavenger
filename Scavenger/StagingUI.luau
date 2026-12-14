local UI = require(script.Parent.UI)
local Config = require(script.Parent.Config)
local MapConfig = require(script.Parent.MapConfig)
local color, size = UI.Color, UI.Size
local Staging = {}
local mapDescription = "Alderbank is a fictional corporate research and development office building with labs. Search its abandoned halls for valuable resources."

local nav = {"Map", "Pack", "Market", "Gear", "Missions", "Help", "Settings"}
local icons = {
	Map = {{1,3,16,2},{1,5,2,12},{15,5,2,12},{1,17,16,2},{8,6,2,10},{2,10,14,2}},
	Pack = {{1,5,16,2},{1,7,2,10},{15,7,2,10},{1,17,16,2},{6,1,6,2},{6,3,2,2},{10,3,2,2}},
	Market = {{1,5,16,2},{12,2,2,2},{15,4,2,5},{1,13,16,2},{1,11,2,5},{4,16,2,2}},
	Gear = {{1,4,16,2},{1,10,16,2},{1,16,16,2},{5,2,3,6},{11,8,3,6},{5,14,3,6}},
	Missions = {{2,2,14,2},{2,4,2,14},{14,4,2,14},{2,18,14,2},{6,7,6,2},{6,12,6,2}},
	Help = {{5,2,8,2},{3,4,2,3},{13,4,2,5},{8,9,7,2},{8,11,2,3},{8,16,2,2}},
	Settings = {{1,3,16,2},{1,9,16,2},{1,15,16,2},{12,1,2,6},{5,7,2,6},{10,13,2,6}},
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
	local profile = singleLine(UI.label(mast, "Profile", UDim2.new(), UDim2.new(), player.DisplayName, color.Text, "heading", 15))
	profile.TextXAlignment = Enum.TextXAlignment.Right

	local hero = UI.make("Frame", room, "Deployment", {BackgroundTransparency = 1})
	local status = singleLine(UI.label(hero, "Status", UDim2.new(), UDim2.new(), "IN LOBBY", color.Accent, "mono"))
	local title = singleLine(UI.label(hero, "Title", UDim2.new(), UDim2.new(), "DEPLOYMENT", color.Text, "display"))
	local rule = UI.line(hero, "Rule", UDim2.new(), UDim2.new(), color.Accent)
	local counter = singleLine(UI.label(hero, "Countdown", UDim2.new(), UDim2.new(), "", color.Text, "mono"))
	local objectiveLabel = singleLine(UI.label(hero, "ObjectiveLabel", UDim2.new(), UDim2.new(), "FIELD OBJECTIVE", color.Accent, "mono", size.Caption))
	local objective = UI.label(hero, "Objective", UDim2.new(), UDim2.new(), "", color.Text)
	local balance = singleLine(UI.label(hero, "Balance", UDim2.new(), UDim2.new(), "", color.Warning, "mono"))
	local capacity = singleLine(UI.label(hero, "Capacity", UDim2.new(), UDim2.new(), "", color.Muted, "mono"))
	local queue = UI.button(hero, "Queue", UDim2.new(), UDim2.new(), "", actions.Queue, true)
	local queueFill = buttonFill(queue, color.Accent, color.Text, color.AccentDim)
	local queueLabel = singleLine(UI.label(queue, "Action", UDim2.fromOffset(16, 0), UDim2.new(1, -68, 1, 0), "Join next round", color.Background, "heading", 17))
	local arrowWell = UI.line(queue, "Direction", UDim2.new(1, -46, 0, 0), UDim2.new(0, 46, 1, 0), color.Background)
	arrowWell.BackgroundTransparency = .84
	local arrow = UI.label(arrowWell, "Arrow", UDim2.new(), UDim2.fromScale(1, 1), "→", color.Background, "heading", 25)
	arrow.TextXAlignment = Enum.TextXAlignment.Center
	local details = UI.line(room, "MapDetails", UDim2.new(), UDim2.new(), color.Background)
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
		local tab = UI.button(dock, name, UDim2.new(), UDim2.new(), "", actions[name])
		tab.BackgroundColor3 = color.Surface
		buttonFill(tab, color.Surface, color.Selected, color.Raised)
		local icon = UI.make("Frame", tab, "Indicator", {Size = UDim2.fromOffset(size.Icon, size.Icon), BackgroundTransparency = 1})
		for _, part in ipairs(icons[name]) do
			UI.line(icon, "Stroke", UDim2.fromOffset(part[1], part[2]), UDim2.fromOffset(part[3], part[4]), color.Accent)
		end
		local label = singleLine(UI.label(tab, "Label", UDim2.new(), UDim2.new(), name, color.Text, "heading"))
		table.insert(tabs, {Button = tab, Icon = icon, Label = label})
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
	local function layout()
		local view = gui.AbsoluteSize
		if view.X <= 0 or view.Y <= 0 then return end
		local sideBySide = view.X >= 540 and view.X / view.Y >= 1.12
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
		profile.Position = UDim2.fromScale(.52, 0)
		profile.Size = UDim2.new(.48, -inset - portraitSize - 9, 1, 0)
		profile.TextSize = short and 13 or 15

		local navWidth = view.X - 2 * inset
		local gap, minWidth = 3, 52
		local columns = math.clamp(math.floor((navWidth + gap) / (minWidth + gap)), 1, #tabs)
		local rows = math.ceil(#tabs / columns)
		local tabHeight = short and size.Touch or 51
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
			local inline = tabWidth >= 105
			tab.Icon.AnchorPoint = Vector2.new(inline and 0 or .5, 0)
			tab.Icon.Position = inline and UDim2.fromOffset(13, math.floor((tabHeight - size.Icon) / 2)) or UDim2.new(.5, 0, 0, 3)
			tab.Label.Position = UDim2.fromOffset(inline and 43 or 0, inline and 0 or 23)
			tab.Label.Size = UDim2.new(1, inline and -47 or 0, 1, inline and 0 or -24)
			tab.Label.TextSize = inline and size.Body or 12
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

		local heroBottom = sideBySide and bottom or detailsY - pad
		local heroAvailable = heroBottom - headerHeight
		local dense = heroAvailable < 220
		local heroHeight = dense and 153 or heroAvailable < 320 and 211 or 314
		local heroY = sideBySide and headerHeight + math.max(0, math.floor((heroAvailable - heroHeight) * .47))
			or math.max(headerHeight, heroBottom - heroHeight)
		hero.Position = UDim2.fromOffset(inset, heroY)
		hero.Size = UDim2.fromOffset(heroWidth, heroHeight)
		status.Size = UDim2.new(1, 0, 0, 16)
		status.TextSize = dense and 12 or 13
		title.Position = UDim2.fromOffset(0, dense and 14 or 19)
		local display = dense and 26 or heroHeight == 211 and 39 or math.clamp(math.floor(heroWidth / 7.7), 36, 66)
		title.Size = UDim2.new(1, 0, 0, display + (dense and 5 or 12))
		title.TextSize = display
		local statusY = dense and 45 or heroHeight == 211 and 70 or 106
		rule.Visible = not dense and heroHeight == 314
		rule.Position = UDim2.fromOffset(0, statusY - 8)
		rule.Size = UDim2.fromOffset(44, 2)
		counter.Position = UDim2.fromOffset(0, statusY)
		counter.Size = UDim2.new(1, 0, 0, dense and 20 or 30)
		objectiveLabel.Visible = heroHeight == 314
		objectiveLabel.Position = UDim2.fromOffset(0, 153)
		objectiveLabel.Size = UDim2.new(1, 0, 0, 17)
		local objectiveY = dense and 62 or heroHeight == 211 and 102 or 175
		objective.Position = UDim2.fromOffset(0, objectiveY)
		objective.Size = UDim2.new(1, 0, 0, dense and 31 or heroHeight == 211 and 33 or 42)
		objective.TextSize = dense and 12 or heroHeight == 211 and 14 or 17
		objective.TextYAlignment = Enum.TextYAlignment.Top
		local metricY = dense and 91 or heroHeight == 211 and 137 or 223
		local cashWidth = math.floor(heroWidth * .44)
		balance.Position = UDim2.fromOffset(0, metricY)
		balance.Size = UDim2.fromOffset(cashWidth, 18)
		capacity.Position = UDim2.fromOffset(cashWidth + 4, metricY)
		capacity.Size = UDim2.new(1, -cashWidth - 4, 0, 18)
		balance.TextSize = dense and 12 or 14
		capacity.TextSize = balance.TextSize
		local buttonHeight = dense and size.Touch or heroHeight == 211 and 48 or 56
		local buttonWidth = math.min(heroWidth, math.clamp(math.floor(navWidth * .36), 112, 300))
		queue.Position = UDim2.fromOffset(0, heroHeight - buttonHeight)
		queue.Size = UDim2.fromOffset(buttonWidth, buttonHeight)
		arrowWell.Visible = buttonWidth >= 206
		queueLabel.Position = UDim2.fromOffset(arrowWell.Visible and 16 or 6, 0)
		queueLabel.Size = UDim2.new(1, arrowWell.Visible and -68 or -12, 1, 0)
		queueLabel.TextXAlignment = arrowWell.Visible and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center
		queueLabel.TextSize = arrowWell.Visible and 18 or (buttonWidth < 146 and 13 or 15)
		noticeFits = sideBySide and detailsY >= headerHeight + 54 or heroY - headerHeight >= 50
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
				loadout.Text=data.Equipment.BackpackName.."  ·  "..(data.Equipment.GearName or "No protective gear")
			end
		elseif loadout.Visible and os.clock() >= lastLoadoutCheck then
			lastLoadoutCheck = os.clock() + .5
			local names = {}
			local equipped = player.Character and player.Character:FindFirstChildOfClass("Tool")
			for _, container in pairs({player.Character, player:FindFirstChildOfClass("Backpack")}) do
				for _, item in ipairs(container:GetChildren()) do
					if item:IsA("Tool") then table.insert(names, item.Name) end
				end
			end
			table.sort(names)
			loadout.Text = equipped and ("EQUIPPED / " .. equipped.Name)
				or #names > 0 and ("LOADOUT / " .. table.concat(names, "  ·  ")) or ""
		end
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
				queueFill(color.Accent, Color3.fromRGB(173, 222, 199), color.Accent)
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
		if lastCountdown ~= nextCountdown then
			lastCountdown = nextCountdown
			counter.Text = nextCountdown
			counter.TextColor3 = counting and color.Warning or color.Text
		end
		local timerSize = counter.Size.Y.Offset == 20 and 16 or counting and 30 or 20
		if counter.TextSize ~= timerSize then counter.TextSize = timerSize end
		if lastData ~= data then
			lastData = data
			local goal
			for _, entry in ipairs(data.Objectives or {}) do
				if not entry.Completed then
					goal = string.format("%s  %s / %s", entry.Text, entry.Progress, entry.Target)
					break
				end
			end
			objective.Text = goal or "Search the sector and reach your assigned extraction."
			balance.Text = tostring(data.ScavengerCash or 0) .. " CASH"
			capacity.Text = string.format("PACK  %d / %d", data.Count, data.Capacity or Config.CarryLimit)
		end
		return true
	end, setVisible
end

return Staging
