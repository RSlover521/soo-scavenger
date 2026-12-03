local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local UI = require(script.Parent.LobbyUI)
local Registry = require(script.Parent.LobbyRegistry)
local Pages = require(script.Parent.LobbyPages)
local T = UI.Theme

local Lobby = {}
local overlays = {
	"ScavengerInventoryOpen", "ScavengerMapOpen", "ScavengerMarketOpen", "ScavengerHelpOpen",
	"ScavengerMissionsOpen", "ScavengerBoardOpen", "ScavengerResultsOpen", "ScavengerWeaponShopOpen",
}
local externalOverlays = {
	Map = "ScavengerMapOpen", Settings = "ScavengerBoardOpen", Weapons = "ScavengerWeaponShopOpen",
}
local function usingController()
	return UserInputService:GetLastInputType().Name:match("^Gamepad") ~= nil
end

function Lobby.Start(options)
	local player = options.Player
	local pg = player:WaitForChild("PlayerGui")
	local gui = UI.New("ScreenGui", "ScavengerLobby", pg, {
		DisplayOrder = 22, ResetOnSpawn = false, ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
		ClipToDeviceSafeArea = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})
	local root = UI.Panel(gui, "Lobby", T.Background)
	root.Size = UDim2.fromScale(1, 1)
	root.Visible = false
	local shell = UI.New("Frame", "Shell", root, {BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0)})
	UI.New("UISizeConstraint", "MaxWidth", shell, {MaxSize = Vector2.new(1240, 10000)})
	local top = UI.Panel(shell, "Header")
	UI.Style(top)
	local brand = UI.Text(top, "Brand", "SCAVENGER", 19, T.Accent, true)
	brand.Position = UDim2.fromOffset(14, 13)
	brand.Size = UDim2.new(1, -240, 0, 24)
	local cash = UI.Text(top, "Cash", "Cash loading", 14, T.Muted, true)
	cash.TextXAlignment = Enum.TextXAlignment.Right
	cash.Position = UDim2.new(1, -286, 0, 16)
	cash.Size = UDim2.fromOffset(160, 22)
	local nav = UI.Scroll(shell, "Navigation")
	local navBody = UI.New("Frame", "Destinations", nav, {Size = UDim2.new(1, -5, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1})
	UI.Stack(navBody, 7)
	local scroll = UI.Scroll(shell, "Page")
	local body = UI.New("Frame", "Content", scroll, {Size = UDim2.new(1, -7, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1})
	UI.Stack(body)
	local toast = UI.Panel(shell, "Notification")
	UI.Style(toast)
	local note = UI.Text(toast, "Message", "", 13)
	note.Position = UDim2.fromOffset(10, 4)
	note.Size = UDim2.new(1, -20, 0, 18)
	note.AutomaticSize = Enum.AutomaticSize.None
	note.Size = UDim2.new(1, -20, 1, -8)
	toast.Visible = false

	local shade = UI.Panel(root, "DialogBackdrop", Color3.new())
	shade.Size = UDim2.fromScale(1, 1)
	shade.BackgroundTransparency = 0.3
	shade.ZIndex = 10
	shade.Active = true
	shade.Visible = false

	local route = "Dashboard"
	local history = {}
	local connections = {}
	local data, pending, focusBefore, mouseBefore, iconBefore
	local notificationUntil, dialogAction, dialogScroll, menuOpen, handoffUntil, handoffOverlay
	local wanted = true
	local compact, wide, showDeferred, delayed, destroyed
	local onlineSince = os.clock()
	local render, layout, refreshVisibility, pagesButton

	-- Optional local adapter seam. This lobby has no analytics sender or player identifiers in payloads.
	local function track(name, page)
		if options.Track then options.Track(name, page or route) end
	end

	local function connect(signal, callback)
		table.insert(connections, signal:Connect(callback))
	end

	local function focus(object)
		if usingController() and root.Visible then GuiService.SelectedObject = object end
	end

	local function closeDialog()
		if not shade.Visible then return end
		shade.Visible = false
		shell.Interactable = true
		dialogScroll:Destroy()
		dialogScroll = nil
		dialogAction = nil
		if focusBefore and focusBefore.Parent then focus(focusBefore) end
		focusBefore = nil
	end

	local function confirm(title, description, actionText, callback)
		if shade.Visible then return end
		shade.Visible = true
		focusBefore = GuiService.SelectedObject
		shell.Interactable = false
		dialogAction = callback
		dialogScroll = UI.Scroll(shade, "Dialog")
		dialogScroll.AnchorPoint = Vector2.new(0.5, 0.5)
		dialogScroll.Position = UDim2.fromScale(0.5, 0.5)
		dialogScroll.Size = UDim2.new(1, -24, 1, -24)
		UI.New("UISizeConstraint", "DialogBounds", dialogScroll, {MaxSize = Vector2.new(495, 296)})
		local card = UI.Card(dialogScroll, "Confirmation", title, description, T.Accent)
		local cancel = UI.Action(card, "Cancel", callback and "Cancel" or "Close", closeDialog)
		if callback then
			UI.Action(card, "Confirm", actionText, function()
				local commit = dialogAction
				closeDialog()
				if commit then commit() end
			end, true)
		end
		focus(cancel)
	end

	local function notify(message, tone)
		if not message then return end
		notificationUntil = os.clock() + 7
		note.Text = message
		note.TextColor3 = tone or T.Accent
		toast.Visible = true
		layout()
	end

	local function blocked()
		if not gui.Enabled or GuiService.MenuIsOpen or player:GetAttribute("SOOSpectating") then return true end
		if data and data.Status == "Active" then return true end
		for _, key in ipairs(overlays) do
			if pg:GetAttribute(key) then return true end
		end
		return false
	end

	local navButtons = {}
	local function move(id, back)
		if id == route or not Registry.Visible(id, showDeferred) then return end
		if not back then table.insert(history, route) end
		route = id
		menuOpen = false
		closeDialog()
		layout()
		render(true)
		focus(nav.Visible and navButtons[Registry.Routes[route].Parent or route] or pagesButton)
		track("navigation")
	end

	local function goBack()
		if shade.Visible then closeDialog(); return end
		if menuOpen then menuOpen = false; layout(); focus(pagesButton); return end
		local previous = table.remove(history)
		if previous then move(previous, true)
		elseif route ~= "Dashboard" then move("Dashboard", true)
		else wanted = false; refreshVisibility() end
	end

	local launcher = UI.Button(gui, "OpenLobby", "Lobby [F2]", function()
		wanted = true
		refreshVisibility()
	end, true)
	launcher.AnchorPoint = Vector2.new(0.5, 0)
	launcher.Position = UDim2.new(0.5, 0, 0, 8)
	launcher.Size = UDim2.fromOffset(132, T.Target)
	launcher.Visible = false

	local hideButton = UI.Button(top, "CloseLobby", "Close lobby", function()
		wanted = false
		refreshVisibility()
	end)
	hideButton.Size = UDim2.fromOffset(104, T.Target)
	hideButton.Position = UDim2.new(1, -112, 0, 5)
	pagesButton = UI.Button(top, "Pages", "Pages", function()
		menuOpen = not menuOpen
		layout()
		if menuOpen then focus(navButtons[Registry.Routes[route].Parent or route]) end
	end)
	pagesButton.Size = UDim2.fromOffset(72, T.Target)
	pagesButton.Position = UDim2.new(1, -155, 0, 5)

	for index, group in ipairs(Registry.Groups) do
		local id = group[1]
		local button = UI.Button(navBody, id, group[2], function()
			if id == route then menuOpen = false; layout(); focus(pagesButton); return end
			move(id)
			if compact then focus(pagesButton) end
		end)
		button.LayoutOrder = index
		button.Size = UDim2.new(1, -2, 0, T.Target)
		navButtons[id] = button
	end

	layout = function()
		local size = gui.AbsoluteSize
		local inset = size.X < 760 and 10 or 24
		shell.Size = UDim2.new(1, -2 * inset, 1, -inset)
		top.Position = UDim2.fromOffset(0, inset)
		top.Size = UDim2.new(1, 0, 0, 54)
		local small = size.X < 760
		local twoColumns = size.X >= 920
		brand.Size = UDim2.new(1, small and -166 or -300, 0, 24)
		brand.TextSize = size.X < 360 and 15 or 19
		cash.Visible = size.X >= 560
		cash.Position = UDim2.new(1, small and -321 or -286, 0, 16)
		cash.Size = UDim2.fromOffset(154, 22)
		hideButton.Size = UDim2.fromOffset(small and 66 or 104, T.Target)
		hideButton.Position = UDim2.new(1, small and -74 or -112, 0, 5)
		hideButton.Text = small and "Close" or "Close lobby"
		pagesButton.Visible = small
		pagesButton.Text = menuOpen and "Back" or "Pages"
		local topOffset = inset + 66
		local contentX = small and 0 or 194
		local bottom = toast.Visible and 55 or 4
		nav.Position = UDim2.fromOffset(0, topOffset)
		nav.Size = UDim2.new(small and 1 or 0, small and 0 or 178, 1, -topOffset - bottom)
		nav.Visible = not small or menuOpen
		scroll.Position = UDim2.fromOffset(contentX, topOffset)
		scroll.Size = UDim2.new(1, -contentX, 1, -topOffset - bottom)
		scroll.Visible = not small or not menuOpen
		toast.Position = UDim2.new(0, contentX, 1, -49)
		toast.Size = UDim2.new(1, -contentX, 0, 45)
		local reflow = wide ~= twoColumns
		wide, compact = twoColumns, small
		if reflow and render then render(false) end
	end

	local function handoff(id)
		local opener = options.Open[id]
		if not opener or blocked() or not root.Visible then return end
		handoffUntil = os.clock() + 0.35
		handoffOverlay = externalOverlays[id]
		refreshVisibility()
		local opened = opener()
		if opened == false then notify("This panel is temporarily unavailable.", T.Warning) end
		track("open_" .. id)
	end

	local function queue(want)
		if not data or data.Status == "Active" or pending or (data.Queued == true) == want or data.SaveStatus == "Save failed" then return end
		pending = {Queued = want, Until = os.clock() + 6}
		options.Request("Queue", want)
		notify(want and "Joining the deployment queue…" or "Leaving the deployment queue…")
		track(want and "queue_requested" or "queue_cancel_requested")
		render(false)
	end

	render = function(reset)
		if not root.Visible then return end
		local selected = GuiService.SelectedObject
		local selectedName = selected and selected:IsDescendantOf(body) and selected.Name
		local selectedParent = selectedName and selected.Parent.Name
		local previous = scroll.CanvasPosition
		for _, child in ipairs(body:GetChildren()) do
			if child:IsA("GuiObject") then child:Destroy() end
		end
		local page = Registry.Routes[route]
		local group = page.Parent or route
		for id, button in pairs(navButtons) do
			button.BackgroundColor3 = id == group and T.Active or T.Raised
			button.TextColor3 = id == group and T.Accent or T.Text
		end
		cash.Text = data and UI.Cash(data.ScavengerCash) or "Cash loading"
		if route == "Dashboard" then
			local header = UI.New("Frame", "PageHeader", body, {Size = UDim2.new(1, -4, 0, 28), BackgroundTransparency = 1})
			UI.Text(header, "Heading", page.Name, 19, T.Text, true).Position = UDim2.fromOffset(2, 2)
		else
			local header = UI.Card(body, "PageHeader", page.Name, page.Parent and Registry.Routes[page.Parent].Name or page.Description)
			if page.Parent or #history > 0 then UI.Action(header, "Back", page.Parent and ("Back to " .. Registry.Routes[page.Parent].Name) or "Back", goBack) end
		end
		if not data then
			local status = UI.Card(body, "Connection", delayed and "Connection delayed" or "Loading player data",
				delayed and "Waiting for the server to load your profile." or "Connecting to your profile.", delayed and T.Warning or T.Muted)
			if delayed then
				UI.Action(status, "Refresh", "Refresh", function()
					onlineSince = os.clock()
					delayed = false
					options.Request("Sync")
					render(false)
				end)
			end
		elseif data.SaveStatus == "Save failed" then
			UI.Card(body, "SaveError", "Profile save failed", "Recent progress may not have saved.", T.Error)
		end
		Pages.Render({
			Body = body, Data = data, Items = options.Items, DisplayName = player.DisplayName, Username = player.Name,
			Wide = wide, ShowDeferred = showDeferred, HasMap = options.HasMap, QueuePending = pending ~= nil,
			Navigate = move, Handoff = handoff, Confirm = confirm, Queue = queue,
		}, page)
		scroll.CanvasPosition = reset and Vector2.zero or previous
		if not reset and selectedName then
			for _, candidate in ipairs(body:GetDescendants()) do
				if candidate.Name == selectedName and candidate.Parent.Name == selectedParent and candidate:IsA("GuiButton") and candidate.Selectable then
					focus(candidate)
					return
				end
			end
			focus(compact and pagesButton or navButtons[group])
		end
	end

	refreshVisibility = function()
		local unavailable = blocked() or handoffUntil ~= nil
		local visible = wanted and not unavailable
		launcher.Visible = not wanted and not unavailable
		if root.Visible == visible then return end
		if visible then
			mouseBefore, iconBefore = UserInputService.MouseBehavior, UserInputService.MouseIconEnabled
			root.Visible = true
			pg:SetAttribute("ScavengerLobbyOpen", true)
			layout()
			render(false)
			if not GuiService.ReducedMotionEnabled then
				brand.TextTransparency = 0.4
				TweenService:Create(brand, TweenInfo.new(T.Transition), {TextTransparency = 0}):Play()
			end
			focus(compact and pagesButton or navButtons[Registry.Routes[route].Parent or route])
		else
			closeDialog()
			if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(root) then GuiService.SelectedObject = nil end
			root.Visible = false
			UserInputService.MouseBehavior, UserInputService.MouseIconEnabled = mouseBefore, iconBefore
			pg:SetAttribute("ScavengerLobbyOpen", false)
			if launcher.Visible and usingController() then GuiService.SelectedObject = launcher end
		end
	end

	local controller = {}
	function controller.Apply(snapshot)
		if snapshot.Status == "Active" and (not data or data.Status ~= "Active") then
			wanted, route = true, "Dashboard"
			table.clear(history)
			menuOpen = false
			scroll.CanvasPosition = Vector2.zero
			track("deployed")
		end
		data = snapshot
		if pending and ((data.Queued == true) == pending.Queued or data.Status == "Active") then
			pending = nil
			notify(data.Queued and "Deployment queue joined." or "Deployment queue left.")
		elseif snapshot.Message then
			notify(snapshot.Message, T.Warning)
		end
		refreshVisibility()
		render(false)
	end

	showDeferred = options.ShowDeferred
	layout()
	refreshVisibility()
	connect(gui:GetPropertyChangedSignal("AbsoluteSize"), layout)
	connect(UserInputService.InputBegan, function(input, processed)
		local key = input.KeyCode
		if root.Visible and (key == Enum.KeyCode.ButtonB or (not processed and key == Enum.KeyCode.Escape)) then
			goBack()
		elseif not processed and (key == Enum.KeyCode.F2 or key == Enum.KeyCode.DPadLeft and launcher.Visible and not GuiService.SelectedObject) and not blocked() then
			wanted = not wanted
			refreshVisibility()
		end
	end)
	connect(UserInputService.LastInputTypeChanged, function()
		if root.Visible and usingController() and not GuiService.SelectedObject then
			focus(shade.Visible and dialogScroll:FindFirstChild("Cancel", true) or (compact and not menuOpen and pagesButton or navButtons[Registry.Routes[route].Parent or route]))
		end
	end)
	connect(RunService.RenderStepped, function()
		local now = os.clock()
		if handoffOverlay and pg:GetAttribute(handoffOverlay) then handoffOverlay = nil end
		if handoffUntil and now >= handoffUntil then
			handoffUntil = nil
			if handoffOverlay then
				handoffOverlay = nil
				notify("This panel is temporarily unavailable.", T.Warning)
			end
		end
		refreshVisibility()
		if root.Visible then
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
			UserInputService.MouseIconEnabled = true
		end
		if not data and not delayed and now - onlineSince >= 8 then
			delayed = true
			track("profile_snapshot_delayed")
			render(false)
		end
		if pending and now >= pending.Until then
			pending = nil
			notify("Queue response delayed. Refreshing deployment status.", T.Error)
			track("queue_response_delayed")
			options.Request("Sync")
			render(false)
		end
		if notificationUntil and now >= notificationUntil then
			notificationUntil = nil
			toast.Visible = false
			layout()
		end
	end)
	function controller.Destroy()
		if destroyed then return end
		destroyed = true
		for _, connection in ipairs(connections) do connection:Disconnect() end
		wanted = false
		refreshVisibility()
		gui:Destroy()
	end
	return controller
end

return Lobby
