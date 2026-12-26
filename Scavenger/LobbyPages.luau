local UI = require(script.Parent.LobbyUI)
local Registry = require(script.Parent.LobbyRegistry)
local Rarity = require(script.Parent.RarityPresentation)
local Weapons = require(script.Parent.Config).Weapons
local T = UI.Theme
local Pages = {}
local renderers = {}

local function action(ctx, card, id, text, primary)
	UI.Action(card, id, text, function() ctx.Navigate(id) end, primary)
end

local function panel(ctx, id, title, description, tone)
	return UI.Card(ctx.Body, id, title, description, tone)
end

local function open(ctx, card, id, title)
	UI.Action(card, id, title, function() ctx.Handoff(id) end)
end

local function missionCounts(data)
	if not data or not data.Missions then return nil end
	local active, completed, rewards = 0, 0, 0
	for _, mission in ipairs(data.Missions.Entries) do
		if mission.Completed then
			completed += 1
			if not mission.Claimed then rewards += 1 end
		else
			active += 1
		end
	end
	return active, completed, rewards
end

local function gear(data)
	if not data or not data.OwnedWeapons then return "Equipment is loading." end
	local labels={}
	if data.Equipment then table.insert(labels,data.Equipment.BackpackSummary or data.Equipment.BackpackName) end
	for _,id in ipairs(data.OwnedWeapons) do
		local v=Weapons.Variants[id]
		if v and (not data.WeaponLoadout or data.WeaponLoadout[v.Base]==id) then table.insert(labels,v.Label) end
	end
	return #labels>0 and table.concat(labels, ", ") or "No equipment on record."
end

local function tutorialStatus(data)
	local tutorial = data and data.Tutorial
	if not tutorial then return "Tutorial progress is loading." end
	if tutorial.Completed then return "Extraction tutorial complete." end
	if tutorial.Skipped then return "Extraction tutorial skipped. Replay it in Help." end
	local stages = {Find = "Find a loot chest on the Alderbank site.", Collect = "Collect an item from a container.", Extract = "Reach your assigned exit and extract."}
	return stages[tutorial.Stage] or "Check Help for your next tutorial step."
end

local function queueAction(ctx, card)
	local data = ctx.Data
	if not data then return end
	local queued = data.Queued == true
	local title = ctx.QueuePending and "Waiting for server…" or queued and "Leave queue" or "Join next round"
	local disabled = ctx.QueuePending or data.SaveStatus == "Save failed"
	UI.Action(card, "Queue", title, not disabled and function()
		ctx.Confirm(queued and "Leave the deployment queue?" or "Deploy to Alderbank?",
			queued and "You can join again from Deployment." or "You may deploy immediately if a round is open and a start is available. Extract to secure eligible loot.",
			queued and "Leave queue" or "Join queue",
			function() ctx.Queue(not queued) end)
	end or nil, not queued)
end

local function rankCard(parent, data)
	local rank = data and data.Progression
	if not rank then return UI.Card(parent, "ProgressSummary", "Progression", "Loading rank…") end
	local name, progress, tint, fraction = Rarity.Rank(rank)
	local card = UI.Card(parent, "ProgressSummary", name, progress, tint)
	local track = UI.New("Frame", "Track", card, {
		LayoutOrder=3, Size=UDim2.new(1,0,0,5), BackgroundColor3=T.Raised, BorderSizePixel=0,
	})
	UI.New("Frame", "Fill", track, {
		Size=UDim2.fromScale(fraction,1), BackgroundColor3=tint, BorderSizePixel=0,
	})
	return card
end

function renderers.Dashboard(ctx)
	local data = ctx.Data
	local available, completed, rewards = missionCounts(data)
	local ready = data and (data.Queued and "Queued for deployment" or "Ready to prepare") or "Connecting to the safe area"
	local hero = panel(ctx, "Briefing", "Welcome, " .. ctx.DisplayName, ready .. "   /   @" .. ctx.Username, T.Accent)
	action(ctx, hero, "Deployment", "Deployment", true)
	local columns = UI.New("Frame", "OverviewColumns", ctx.Body, {
		Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1, LayoutOrder = #ctx.Body:GetChildren(),
	})
	UI.Stack(columns, T.Gap, ctx.Wide)
	local function column(name, order)
		local view = UI.New("Frame", name, columns, {
			Size = ctx.Wide and UDim2.new(0.5, -5, 0, 0) or UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = order,
		})
		UI.Stack(view)
		return view
	end
	local equipment = column("EquipmentColumn", 1)
	local activity = column("ActivityColumn", 2)
	local loadout = UI.Card(equipment, "Loadout", "Equipment", gear(data))
	action(ctx, loadout, "Inventory", "View inventory")
	local market = UI.Card(equipment, "Trade", "NPC traders", data and UI.Cash(data.ScavengerCash) or "Cash balance is loading.")
	action(ctx, market, "Commerce", "Visit traders")
	local missions = UI.Card(activity, "MissionSummary", "Missions & rewards",
		rewards and string.format("%d mission%s available · %d completed · %d reward%s to claim", available,
			available == 1 and "" or "s", completed, rewards, rewards == 1 and "" or "s") or "Mission status is loading.")
	action(ctx, missions, "Missions", "View missions")
	local progression = rankCard(activity, data)
	UI.Text(progression, "Tutorial", tutorialStatus(data), 14, T.Muted).LayoutOrder = 4
	action(ctx, progression, "Progression", "View progression")
	panel(ctx, "Announcements", "Announcements", "No announcements are available.")
end

function renderers.Deployment(ctx)
	local data = ctx.Data
	local school = panel(ctx, "School", "Alderbank Research & Technology",
		"Current map  /  Solo entry  /  PvPvE\nRecover valuables from the decommissioned corporate research facility and its grounds, then use your assigned exit. Purchased supplies are protected under current round rules.", T.Accent)
	local status = data and (data.Queued and ("Queued · " .. data.Phase) or "Waiting in the safe area") or "Loading deployment status…"
	panel(ctx, "QueueStatus", "Local deployment queue", status)
	queueAction(ctx, school)
	local prepare = panel(ctx, "Prepare", "Loadout preparation", gear(data))
	action(ctx, prepare, "Inventory", "Review inventory")
	if ctx.HasMap then open(ctx, prepare, "Map", "Open Alderbank map") end
	panel(ctx, "FieldNotes", "Field notes", "Search shared containers and leave through your assigned exit before time runs out. The Commander encounter is optional. Spectating is available to eligible players during a round.")
end

local function inventoryCard(ctx, source, title, items, empty)
	local card = panel(ctx, source, title, #items == 0 and empty or nil)
	local rows = table.clone(items)
	table.sort(rows, function(a, b)
		local aName = (ctx.Items[a.Id] or {}).Name or a.Id
		local bName = (ctx.Items[b.Id] or {}).Name or b.Id
		if aName == bName then return tostring(a.InstanceId or a.Id) < tostring(b.InstanceId or b.Id) end
		return aName < bName
	end)
	for _, item in ipairs(rows) do
		local def = ctx.Items[item.Id] or {}
		local count = item.Count and " ×" .. item.Count or ""
		local key = item.InstanceId or item.Id
		local inspect=UI.Action(card, "Inspect_" .. tostring(key), (def.Label or def.Name or item.Id) .. count, function()
			local price = item.Value or def.Value
			local details = def.Description or "Item details are unavailable."
			if def.Rarity then details ..= "\nRarity: " .. def.Rarity end
			if price and def.Kind~="Weapon" and def.Market~=false then details ..= "\nSell value per item: " .. UI.Cash(price) end
			if item.Units then details ..= "\nRounds: " .. tostring(item.Units) end
			ctx.Confirm(def.Label or def.Name or item.Id, details)
		end)
		if def.Kind=="Weapon" then inspect.TextColor3=Rarity.WeaponColor(def.Rarity)
		elseif def.Kind=="Ammo" then inspect.TextColor3=Rarity.GetColor(def.Rarity) end
	end
	return card
end

function renderers.Inventory(ctx)
	local data = ctx.Data
	local equipped = panel(ctx, "Equipment", "Owned equipment", gear(data))
	open(ctx, equipped, "Weapons", "Open weapon shop")
	if not data then return end
	local capacity = string.format("%d / %d slots", data.Count, data.Capacity)
	panel(ctx, "Capacity", "Backpack capacity", capacity .. (data.Count > data.Capacity and " · Items retained. Free space or equip a larger pack." or data.Count == data.Capacity and " · Full" or ""))
	inventoryCard(ctx, "Backpack", "Carried inventory", data.Backpack, "Your backpack is empty.")
	local stash = inventoryCard(ctx, "Stash", "Secured stash", data.Secured, "Your stash is empty. Eligible loot usually converts to Cash at extraction.")
	if data.SecuredValue > 0 then
		UI.Text(stash, "StashValue", "Stash value: " .. UI.Cash(data.SecuredValue), 14, T.Accent).LayoutOrder = #stash:GetChildren()
		open(ctx, stash, "Sell", "Choose items to sell")
	end
end

function renderers.Commerce(ctx)
	local data = ctx.Data
	local supplies = panel(ctx, "SupplyTrader", "NPC supply trader", "Purchase ammunition and medical supplies with earned Cash, or select eligible items to sell.")
	open(ctx, supplies, "Buy", "Browse supplies")
	open(ctx, supplies, "Sell", "Sell items")
	local weapons = panel(ctx, "WeaponTrader", "NPC weapon shop", "View owned and available weapons from the existing shop catalog.")
	open(ctx, weapons, "Weapons", "Open weapon shop")
	if data then panel(ctx, "Balance", "STASH Cash", UI.Cash(data.ScavengerCash), T.Accent) end
end

function renderers.Progression(ctx)
	rankCard(ctx.Body, ctx.Data)
	panel(ctx, "TutorialProgress", "First extraction", tutorialStatus(ctx.Data))
	local _, completed, rewards = missionCounts(ctx.Data)
	if completed then
		local card = panel(ctx, "MissionProgress", "Mission milestones", string.format("%d completed · %d rewards available", completed, rewards))
		action(ctx, card, "Missions", "View mission log")
	end
end

function renderers.Missions(ctx)
	local data = ctx.Data
	local active, completed, rewards = missionCounts(data)
	local missions = panel(ctx, "MissionLog", "Mission log",
		active and string.format("%d available · %d completed · %d rewards to claim", active, completed, rewards) or "Loading the mission log…")
	open(ctx, missions, "MissionLog", "Open mission log")
	if not data then return end
	local board = panel(ctx, "Objectives", "Optional field objectives")
	if not data.Objectives or #data.Objectives == 0 then
		UI.Text(board, "Empty", "No field objectives available.", 14, T.Muted).LayoutOrder = 2
	else
		for i, entry in ipairs(data.Objectives) do
			UI.Text(board, "Objective" .. i, string.format("%s  ·  %d / %d", entry.Text, entry.Progress, entry.Target), 14).LayoutOrder = i + 2
		end
	end
end

function renderers.Support(ctx)
	local tips = panel(ctx, "Tutorial", "Extraction tutorial & controls", tutorialStatus(ctx.Data))
	open(ctx, tips, "Tutorial", "Open Help")
	local settings = panel(ctx, "Settings", "Settings & accessibility", "Adjust in-game shadows and exposure. Use the Roblox menu for platform audio, graphics and accessibility settings.")
	open(ctx, settings, "Settings", "Open display settings")
end

function Pages.Render(ctx, route)
	if route.Status then
		local feature = panel(ctx, "Availability", Registry.Availability[route.Status], route.Description, T.Warning)
		UI.Action(feature, "Unavailable", "Unavailable")
		return
	end
	local render = renderers[route.Id]
	if render then render(ctx) end
	for _, child in ipairs(Registry.Children[route.Id]) do
		if Registry.Visible(child.Id, ctx.ShowDeferred) then
			local card = panel(ctx, child.Id, child.Name, Registry.Availability[child.Status])
			action(ctx, card, child.Id, "View " .. child.Name)
		end
	end
end

return Pages
