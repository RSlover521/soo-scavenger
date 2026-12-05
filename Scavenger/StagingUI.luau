local UI = require(script.Parent.UI)
local color, size = UI.Color, UI.Size
local Staging = {}
local navShapes = {
	Map = {{1,3,16,2},{1,5,2,12},{15,5,2,12},{1,17,16,2},{8,6,2,10},{2,10,14,2}},
	Missions = {{2,2,14,2},{2,4,2,14},{14,4,2,14},{2,18,14,2},{6,7,6,2},{6,12,6,2}},
	Pack = {{1,5,16,2},{1,7,2,10},{15,7,2,10},{1,17,16,2},{6,1,6,2},{6,3,2,2},{10,3,2,2}},
	Market = {{1,5,16,2},{12,2,2,2},{15,4,2,5},{1,13,16,2},{1,11,2,5},{4,16,2,2}},
	Gear = {{1,4,16,2},{1,10,16,2},{1,16,16,2},{5,2,3,6},{11,8,3,6},{5,14,3,6}},
	Help = {{5,2,8,2},{3,4,2,3},{13,4,2,5},{8,9,7,2},{8,11,2,3},{8,16,2,2}},
	Settings = {{1,3,16,2},{1,9,16,2},{1,15,16,2},{12,1,2,6},{5,7,2,6},{10,13,2,6}},
}

function Staging.start(gui, player, actions)
	local input = game:GetService("UserInputService")
	local selection = game:GetService("GuiService")
	local pg = gui.Parent
	local room = UI.line(gui, "Staging", UDim2.new(), UDim2.fromScale(1, 1), color.Background)
	room.Visible = false
	room.SelectionGroup = true
	local scene = UI.make("ViewportFrame", room, "SectorPreview", {
		Size = UDim2.fromScale(1, 1), BackgroundColor3 = color.Surface, BorderSizePixel = 0,
		Ambient = color.Muted, LightColor = color.Accent, LightDirection = Vector3.new(-1, -1, -.4),
	})
	local camera = UI.make("Camera", scene, "SectorCamera", {FieldOfView = 46})
	scene.CurrentCamera = camera
	local shade = UI.line(room, "Shade", UDim2.new(), UDim2.fromScale(1, 1), color.Background)
	UI.make("UIGradient", shade, "Vignette", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, .03), NumberSequenceKeypoint.new(.48, .17), NumberSequenceKeypoint.new(1, .66),
		}),
	})
	local mast = UI.line(room, "Masthead", UDim2.new(), UDim2.new(1, 0, 0, 50), color.Background)
	UI.line(mast, "Rule", UDim2.new(0, 0, 1, -1), UDim2.new(1, 0, 0, 1))
	UI.label(mast, "Wordmark", UDim2.fromOffset(16, 0), UDim2.new(.52, -16, 1, 0), "SCAVENGER", color.Accent, "heading", 17)
	UI.make("ImageLabel",mast,"Portrait",{
		Position=UDim2.new(1,-48,0,8),Size=UDim2.fromOffset(34,34),BackgroundColor3=color.Raised,BorderSizePixel=0,
		Image=player.UserId>0 and string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150",player.UserId) or "",
	})
	local profile = UI.label(mast, "Profile", UDim2.new(.52, 0, 0, 0), UDim2.new(.48, -57, 1, 0), player.DisplayName, color.Text, "heading")
	profile.TextXAlignment = Enum.TextXAlignment.Right
	profile.TextWrapped = false
	profile.TextTruncate = Enum.TextTruncate.AtEnd
	profile.TextSize=13

	local hero = UI.make("Frame", room, "Deployment", {BackgroundTransparency = 1})
	local status = UI.label(hero, "Status", UDim2.new(), UDim2.new(1, 0, 0, 20), "", color.Accent, "mono", size.Caption)
	local title = UI.label(hero, "Title", UDim2.new(), UDim2.new(), "DEPLOYMENT", color.Text, "display", size.Display)
	local counter = UI.label(hero, "Countdown", UDim2.new(), UDim2.new(), "", color.Text, "mono", 30)
	local mission = UI.label(hero, "Objective", UDim2.fromOffset(0, 117), UDim2.new(1, 0, 0, 49), "", color.Muted)
	local loadout = UI.label(room,"Loadout",UDim2.new(1,-32,1,-125),UDim2.fromOffset(280,58),"",color.Text,"mono",12)
	loadout.AnchorPoint=Vector2.new(1,0)
	loadout.TextXAlignment=Enum.TextXAlignment.Right
	loadout.Visible=false
	local balance = UI.label(hero, "Balance", UDim2.new(), UDim2.new(), "", color.Warning, "mono")
	balance.TextScaled=true;balance.TextWrapped=false
	UI.make("UITextSizeConstraint",balance,"TypeLimit",{MinTextSize=10,MaxTextSize=14})
	local queue = UI.button(hero, "Queue", UDim2.new(0, 0, 1, -44), UDim2.new(1, 0, 0, 44), "Join next round", actions.Queue, true)
	local dock = UI.line(room, "Navigation", UDim2.new(0, 0, 1, -56), UDim2.new(1, 0, 0, 56), color.Background)
	UI.line(dock, "Rule", UDim2.new(), UDim2.new(1, 0, 0, 1))
	local notice = UI.panel(room,"Notification",UDim2.new(1,-16,0,58),UDim2.fromOffset(310,56))
	notice.AnchorPoint=Vector2.new(1,0);notice.ZIndex=3;notice.Visible=false
	local message=UI.label(notice,"Message",UDim2.fromOffset(10,4),UDim2.new(1,-20,1,-8),"",color.Warning,nil,12)
	local tabs = {}
	for _, name in ipairs({"Map", "Pack", "Market", "Gear", "Missions", "Help", "Settings"}) do
		local tab=UI.button(dock,name,UDim2.new(),UDim2.new(),name,actions[name])
		tab.BackgroundColor3=color.Surface
		local icon=UI.make("Frame",tab,"Indicator",{
			Position=UDim2.fromOffset(10,12),Size=UDim2.fromOffset(size.Icon,size.Icon),BackgroundTransparency=1,
		})
		for _, part in ipairs(navShapes[name]) do
			UI.line(icon,"Stroke",UDim2.fromOffset(part[1],part[2]),UDim2.fromOffset(part[3],part[4]),color.Accent)
		end
		table.insert(tabs,tab)
	end
	queue.NextSelectionDown = tabs[1]

	local function layout()
		local view = gui.AbsoluteSize
		if view.X <= 0 or view.Y <= 0 then return end
		local wide, short = view.X >= 760, view.Y < 362
		local inset = wide and 44 or 12
		notice.Size=UDim2.fromOffset(math.min(310,view.X-24),short and 44 or 56)
		notice.Position=wide and UDim2.new(1,-12,0,59) or UDim2.new(1,-12,1,-(short and 101 or 114))
		local columns=math.min(#tabs,math.max(1,math.floor((view.X-2*inset+3)/47)))
		local dockHeight=math.ceil(#tabs/columns)*47+9
		dock.Size=UDim2.new(1,0,0,dockHeight)
		dock.Position=UDim2.new(0,0,1,-dockHeight)
		local width = math.min(145, math.floor((view.X - 2 * inset - 3*(columns-1)) / columns))
		for i, tab in ipairs(tabs) do
			tab.Position = UDim2.fromOffset(inset + ((i - 1) % columns) * (width + 3), 6 + math.floor((i-1)/columns)*47)
			tab.Size = UDim2.fromOffset(width, size.Touch)
			tab.TextSize = wide and size.Body or 11
			tab.Indicator.Visible=width>=120
			tab.NextSelectionUp=tabs[i-columns] or queue
		end
		hero.Position = UDim2.new(0, inset, 0, short and 52 or math.max(52,math.min(view.Y - dockHeight - 254, math.max(54, view.Y * .21))))
		hero.Size = UDim2.fromOffset(math.min(view.X - inset * 2, wide and 402 or 350), short and 134 or 248)
		title.Position = UDim2.fromOffset(0, short and 17 or 22)
		title.Size = UDim2.new(1, 0, 0, short and 28 or 54)
		title.TextSize = short and 24 or wide and size.Display or 34
		counter.Position = UDim2.fromOffset(0, short and 44 or 75)
		counter.Size = UDim2.new(1, 0, 0, short and 22 or 40)
		counter.TextSize = short and 16 or 25
		mission.Visible = not short
		balance.Position = UDim2.fromOffset(0, short and 64 or 169)
		balance.Size = UDim2.new(1, 0, 0, short and 23 or 29)
		camera.CFrame = CFrame.lookAt(Vector3.new(-7, 6.2, 10), Vector3.new(wide and -2.8 or 0, .25, 0))
	end

	local previousMouse, previousIcon, preview
	local function setVisible(visible)
		if room.Visible == visible then return end
		room.Visible = visible
		pg:SetAttribute("ScavengerStagingVisible", visible)
		if visible then
			local geometry = script.Parent:FindFirstChild("MapGeometry")
			if geometry and not preview then preview = geometry:Clone(); preview.Parent = scene end
			layout()
			previousMouse, previousIcon = input.MouseBehavior, input.MouseIconEnabled
			if tostring(input:GetLastInputType()):find("Gamepad") then selection.SelectedObject = queue end
			UI.reveal(shade, 0)
		else
			if preview then preview:Destroy();preview=nil end
			if selection.SelectedObject and selection.SelectedObject:IsDescendantOf(room) then selection.SelectedObject = nil end
			input.MouseBehavior, input.MouseIconEnabled = previousMouse, previousIcon
		end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	gui.Destroying:Connect(function() setVisible(false) end)
	local lastData, lastCountdown
	local lastLoadoutCheck=0
	return function(data, remaining, blocked, feedback)
		local waiting = data and data.Status ~= "Active" and data.Status ~= "SaveFailed"
			and not player:GetAttribute("SOOSpectating")
		setVisible(not not waiting and gui.Enabled and not blocked)
		if not room.Visible then return false end
		input.MouseBehavior, input.MouseIconEnabled = Enum.MouseBehavior.Default, true
		local intermission = data.Phase == "Intermission"
		if os.clock()>=lastLoadoutCheck then
			lastLoadoutCheck=os.clock()+.5
			local names={}
			local equipped=player.Character and player.Character:FindFirstChildOfClass("Tool")
			for _, container in pairs({player.Character,player:FindFirstChildOfClass("Backpack")}) do
				for _, item in ipairs(container:GetChildren()) do
					if item:IsA("Tool") then table.insert(names,item.Name) end
				end
			end
			table.sort(names)
			loadout.Visible=gui.AbsoluteSize.X>=760 and #names>0
			if loadout.Visible then loadout.Text=equipped and ("EQUIPPED / "..equipped.Name) or ("LOADOUT / "..table.concat(names,"  ·  ")) end
		end
		notice.Visible=feedback~=nil and gui.AbsoluteSize.X>=760 and gui.AbsoluteSize.Y>=430
		if notice.Visible then message.Text=feedback end
		local queued=data.Queued~=false
		local nextCountdown = not queued and "PREPARE YOUR LOADOUT" or intermission and
			(remaining>0 and string.format("%02d:%02d",math.floor(remaining/60),remaining%60) or "AWAITING ASSIGNMENT")
			or "AWAITING NEXT ROUND"
		if lastCountdown ~= nextCountdown then lastCountdown = nextCountdown; counter.Text = nextCountdown end
		if feedback and not notice.Visible then
			status.Text=feedback
			status.TextTruncate=Enum.TextTruncate.AtEnd
			status.TextWrapped=false
		else
			status.Text=queued and "QUEUED FOR DEPLOYMENT" or "IN LOBBY"
		end
		if lastData ~= data then
			lastData = data
			queue.Text=queued and "Queued · Stay in lobby" or "Join next round"
			queue.BackgroundColor3=queued and color.Selected or color.Accent
			queue.TextColor3=queued and color.Text or color.Background
			local goal
			for _, objective in ipairs(data.Objectives or {}) do
				if not objective.Completed then
					goal = string.format("%s  %s / %s", objective.Text, objective.Progress, objective.Target)
					break
				end
			end
			mission.Text = goal or "Search the sector and reach your assigned extraction."
			balance.Text = tostring(data.ScavengerCash or 0) .. " CASH   /   " .. data.Count .. " SLOTS USED"
		end
		return true
	end, setVisible
end

return Staging
