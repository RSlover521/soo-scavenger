local RS=game:GetService("ReplicatedStorage")
if RS:GetAttribute("GameMode")~="Scavenger" then return end
local Players=game:GetService("Players")
local UIS=game:GetService("UserInputService")
local Run=game:GetService("RunService")
local GS=game:GetService("GuiService")
local player=Players.LocalPlayer
local net=RS:WaitForChild("Scavenger")
local C=require(net.Config)
local rarityPresentation=require(net:WaitForChild("RarityPresentation"))
local UI=require(net:WaitForChild("UI"))
local pg=player:WaitForChild("PlayerGui")
local extraction=require(net:WaitForChild("ExtractionPresentation")).Start()
-- Nearby Commander caches share a prompt key. Hide other owners' prompts
-- locally so they cannot win selection over this player's reward.
local drops=workspace:WaitForChild("ScavengerMap"):WaitForChild("Drops")
local function filterRewardPrompt(prompt)
	if not prompt:IsA("ProximityPrompt") or not prompt.Parent then return end
	local model=prompt.Parent.Parent
	local owner=model and model:GetAttribute("BossRewardOwner")
	if owner and owner~=player.UserId then prompt.Enabled=false end
end
drops.DescendantAdded:Connect(filterRewardPrompt)
for _,descendant in ipairs(drops:GetDescendants()) do filterRewardPrompt(descendant) end
local currency=C.Economy.CurrencyName
local gui=Instance.new("ScreenGui");gui.Name="ScavengerHUD";gui.ResetOnSpawn=false;gui.DisplayOrder=15;gui.Parent=player:WaitForChild("PlayerGui")
local function signalPage(attribute)
	pg:SetAttribute(attribute,(pg:GetAttribute(attribute) or 0)+1)
end
local onboarding=require(net:WaitForChild("OnboardingUI")).Start({Gui=gui,
	Request=function(mode)net.Action:FireServer("Tutorial",mode)end,
	OpenMarket=function()signalPage("ScavengerMarketRequested")end})
local palette=UI.Color
local text,amber,green,muted,red=palette.Text,palette.Warning,palette.Accent,palette.Muted,palette.Error
local label,button=UI.label,UI.button
local function panel(name,pos,size)
	return UI.panel(gui,name,pos,size,name=="Inventory")
end
local hud=UI.make("Frame",gui,"Summary",{
	AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-12,0,12),BackgroundTransparency=1,Visible=false,
})
local readout=UI.make("Frame",hud,"Readout",{
	Size=UDim2.new(1,0,0,56),BackgroundColor3=palette.Surface,BackgroundTransparency=.22,BorderSizePixel=0,
})
UI.trim(readout,palette.AccentDim)
label(readout,"TimeLabel",UDim2.fromOffset(8,4),UDim2.new(.38,0,0,16),"TIME",muted,"mono",11)
label(readout,"LootLabel",UDim2.new(.4,4,0,4),UDim2.new(.6,-12,0,16),"LOOT VALUE",muted,"mono",11)
local timer=label(readout,"Timer",UDim2.fromOffset(8,18),UDim2.new(.4,-8,0,25),"",text,"mono",18)
local carriedValue=label(readout,"CarriedValue",UDim2.new(.4,4,0,18),UDim2.new(.6,-12,0,25),"",green,"mono",16)
carriedValue.TextScaled=true;carriedValue.TextWrapped=false
UI.make("UITextSizeConstraint",carriedValue,"TypeLimit",{MinTextSize=10,MaxTextSize=16})
local hint=label(readout,"Hint",UDim2.fromOffset(8,44),UDim2.new(1,-16,0,18),"",green,"mono",11)
hint.TextWrapped=false;hint.TextTruncate=Enum.TextTruncate.AtEnd
local gas=label(readout,"Gas",UDim2.fromOffset(8,44),UDim2.new(1,-16,0,18),"GAS AT 00:00",amber,"mono",11)
local progress=UI.line(readout,"ExtractionProgress",UDim2.new(0,8,1,-3),UDim2.new(1,-16,0,2),palette.Raised)
local fill=UI.line(progress,"Fill",UDim2.new(),UDim2.fromScale(0,1),green)
local mapDock=UI.make("Frame",hud,"MapDock",{BackgroundTransparency=1})
local function layoutField(view)
	local short=view.Y<420
	local width=view.X<500 and 146 or short and 156 or 190
	local statusHeight=gas.Visible and (hint.Visible and 83 or 65) or hint.Visible and 65 or 46
	local mapHeight=short and math.clamp(view.Y-190,62,98) or view.X<500 and 94 or 136
	readout.Size=UDim2.new(1,0,0,statusHeight)
	mapDock.Position=UDim2.fromOffset(0,statusHeight+6)
	mapDock.Size=UDim2.new(1,0,0,mapHeight)
	hud.Size=UDim2.fromOffset(width,statusHeight+6+mapHeight)
end
hint.Visible=false;gas.Visible=false;progress.Visible=false
local bag=panel("Inventory",UDim2.fromScale(0.5,0.5),UDim2.fromOffset(560,560));bag.AnchorPoint=Vector2.new(0.5,0.5);bag.Visible=false;bag.SelectionGroup=true
local resizeContents,resizeNotice
local function resize()
	-- ScreenGui excludes Roblox's top bar/device safe insets; camera size does not.
	local view=gui.AbsoluteSize
	if view.X<=0 or view.Y<=0 then return end
	-- Keep text and touch targets readable; the list shrinks and scrolls on smaller screens.
	bag.Size=UDim2.fromOffset(math.min(850,view.X-24),math.min(560,view.Y-(view.Y<420 and 12 or 24)))
	layoutField(view)
	if resizeContents then resizeContents(view.Y<420) end
	if resizeNotice then resizeNotice(view) end
end
resize();gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
player.PlayerGui:GetAttributeChangedSignal("ScavengerBossVisible"):Connect(resize)
local data;local tab="Backpack";local render;local pending;local requestSerial=0
local feedbackText="";local feedbackColor=amber;local feedbackUntil=0
local function tell(message,color)
	feedbackText=message;feedbackColor=color or amber;feedbackUntil=os.clock()+7
end
local function request(action,id,itemId)
	if player:GetAttribute("SOOSpectating") or pending or not data then return end
	requestSerial+=1;pending={Id="inventory:"..requestSerial,Until=os.clock()+5}
	tell("Waiting for server…",muted);render(data)
	net.Action:FireServer(action,id,itemId,pending.Id)
end
local previousMouse,previousIcon,previousSelection
local close,inspectPanel,hideStaging
local function setVisible(visible)
	if bag.Visible==visible then return end
	if visible and hideStaging then hideStaging(false) end
	bag.Visible=visible
	hud.Visible=not visible
	player.PlayerGui:SetAttribute("ScavengerInventoryOpen",visible)
	if visible then
		previousMouse=UIS.MouseBehavior;previousIcon=UIS.MouseIconEnabled;previousSelection=GS.SelectedObject
		if tostring(UIS:GetLastInputType()):find("Gamepad") then GS.SelectedObject=close end
		UI.reveal(bag,UI.Alpha.Modal)
	else
		if inspectPanel then inspectPanel.Visible=false end
		GS.SelectedObject=previousSelection
		UIS.MouseBehavior=previousMouse or Enum.MouseBehavior.LockCenter
		if previousIcon~=nil then UIS.MouseIconEnabled=previousIcon end
		net.Action:FireServer("CloseLoot")
	end
end
local function inventoryBlocked()
	return not gui.Enabled or player:GetAttribute("SOOSpectating") or pg:GetAttribute("ScavengerMapOpen")
		or pg:GetAttribute("ScavengerHelpOpen") or pg:GetAttribute("ScavengerMissionsOpen") or pg:GetAttribute("ScavengerBoardOpen") or pg:GetAttribute("ScavengerResultsOpen") or pg:GetAttribute("ScavengerMarketOpen") or pg:GetAttribute("ScavengerWeaponShopOpen")
end
local function toggle()
	if inventoryBlocked() then return end
	if bag.Visible and tab=="Backpack" then setVisible(false)
	else tab="Backpack";setVisible(true);if data then render(data) else net.Action:FireServer("Sync") end end
end
pg:GetAttributeChangedSignal("ScavengerBackpackRequested"):Connect(function()
	if not bag.Visible then toggle() end
end)
local bagTitle=label(bag,"Title",UDim2.fromOffset(16,7),UDim2.new(1,-86,0,36),"BACKPACK",text,"display",24)
bagTitle.TextWrapped=false;bagTitle.TextTruncate=Enum.TextTruncate.AtEnd
close=button(bag,"Close",UDim2.new(1,-60,0,4),UDim2.fromOffset(44,44),"×",function()setVisible(false)end);close.Modal=true
local backpackTab=button(bag,"BackpackTab",UDim2.fromOffset(16,52),UDim2.new(0.5,-20,0,44),"Backpack",function()tab="Backpack";if data then render(data) end end)
local chestTab=button(bag,"ChestTab",UDim2.new(0.5,4,0,52),UDim2.new(0.5,-20,0,44),"Loot",function()if data and data.Container then tab="Chest";render(data) end end)
chestTab.TextWrapped=true
local function updateChestTabText(container)
	chestTab.Text=container and ((not bagTitle.Visible and container.Title) or (container.Private and "Personal loot" or "Shared loot")) or "No loot open"
end
local capacity=label(bag,"Capacity",UDim2.fromOffset(16,100),UDim2.new(1,-32,0,26),"Loading inventory…",amber)
local total=label(bag,"Total",UDim2.fromOffset(16,128),UDim2.new(1,-32,0,24),"");total.TextSize=14
local scroll=UI.scroll(bag,"Items",UDim2.fromOffset(16,160),UDim2.new(1,-32,1,-302))
scroll.AutomaticCanvasSize=Enum.AutomaticSize.None
local records={}
local function layoutSlots()
	local width=bag.Size.X.Offset-32
	local columns=width>=610 and 2 or 1
	local slotWidth=math.floor((width-8-(columns-1)*8)/columns)
	local column,y=0,0
	for _,record in ipairs(records) do
		local node=record.Node
		if record.Section then
			if column>0 then y+=86;column=0 end
			node.Position=UDim2.fromOffset(0,y)
			node.Size=UDim2.fromOffset(width-8,record.Height)
			y+=record.Height
		else
			node.Position=UDim2.fromOffset(column*(slotWidth+8),y)
			node.Size=UDim2.fromOffset(slotWidth,80)
			column+=1
			if column>=columns then y+=86;column=0 end
		end
	end
	scroll.CanvasSize=UDim2.fromOffset(0,y+(column>0 and 86 or 0))
end
inspectPanel=UI.panel(bag,"Inspection",UDim2.fromOffset(8,4),UDim2.new(1,-16,1,-8),true)
inspectPanel.Visible=false;inspectPanel.ZIndex=3;inspectPanel.Active=true;inspectPanel.SelectionGroup=true
local inspectedName=label(inspectPanel,"ItemName",UDim2.fromOffset(12,8),UDim2.new(1,-74,0,44),"",green,"heading",20)
inspectedName.TextTruncate=Enum.TextTruncate.AtEnd
local previousSlot
local closeInspection=button(inspectPanel,"Back",UDim2.new(1,-54,0,8),UDim2.fromOffset(44,44),"‹",function()
	inspectPanel.Visible=false;GS.SelectedObject=previousSlot and previousSlot.Parent and previousSlot or close
end)
local inspectionScroll=UI.scroll(inspectPanel,"Details",UDim2.fromOffset(12,61),UDim2.new(1,-24,1,-73))
UI.make("UIListLayout",inspectionScroll,"List",{Padding=UDim.new(0,8),SortOrder=Enum.SortOrder.LayoutOrder})
local function inspect(def,name,description,value)
	for _,child in ipairs(inspectionScroll:GetChildren()) do if child:IsA("GuiObject") then child:Destroy() end end
	inspectedName.Text=name
	inspectedName.TextColor3=(def.Kind=="Weapon" or def.Slot=="Backpack") and rarityPresentation.WeaponColor(def.Rarity)
		or def.Kind=="Ammo" and rarityPresentation.GetColor(def.Rarity) or green
	if def.Slot=="Backpack" then
		require(net:WaitForChild("EquipmentAssets")).Icon(def.Icon,inspectionScroll,UDim2.new(),UDim2.fromOffset(96,86))
	else
		local image, artwork=UI.artwork(inspectionScroll,"Preview",UDim2.new(),UDim2.fromOffset(96,86),def,C.ItemPresentation.PlaceholderImage)
		if artwork then artwork:GetPropertyChangedSignal("IsLoaded"):Connect(function() image.ImageTransparency=artwork.IsLoaded and 1 or 0 end) end
	end
	local fullName=label(inspectionScroll,"FullName",UDim2.new(),UDim2.new(1,-8,0,24),name,text,"heading")
	fullName.LayoutOrder=1;fullName.AutomaticSize=Enum.AutomaticSize.Y
	local facts={(def.Kind=="Weapon" or def.Market==false) and "Not for resale" or value and (value.." Cash sell value") or "Sell value unavailable"}
	if def.Slot=="Backpack" then facts={def.BuyPrice and def.BuyPrice.." Cash purchase price" or "Unavailable for purchase"} end
	if type(def.Kind)=="string" and def.Kind:match("%S") then table.insert(facts,def.Kind) end
	if type(def.Rarity)=="string" and def.Rarity:match("%S") then table.insert(facts,def.Rarity) end
	local meta=label(inspectionScroll,"Stats",UDim2.new(),UDim2.new(1,-8,0,25),table.concat(facts,"  /  "),amber,"mono",12)
	meta.LayoutOrder=2;meta.AutomaticSize=Enum.AutomaticSize.Y
	local detail=label(inspectionScroll,"Description",UDim2.new(),UDim2.new(1,-8,0,22),description,muted)
	detail.LayoutOrder=3;detail.AutomaticSize=Enum.AutomaticSize.Y
	inspectPanel.Visible=true
	if tostring(UIS:GetLastInputType()):find("Gamepad") then GS.SelectedObject=closeInspection end
end
local function heal()
	if not data then return end
	for _,id in ipairs({"bandage","medkit"}) do for _,item in ipairs(data.Unsecured) do if item.Id==id then request("Heal",id);return end end end
	tell("No medical item in your backpack.",amber);render(data)
end
local sell=button(bag,"Sell",UDim2.new(0,16,1,-136),UDim2.new(0.5,-20,0,44),"Sell stash [Y]",function()if data and data.Status~="Active" and data.SecuredValue>0 then request("Sell") end end)
button(bag,"Heal",UDim2.new(0.5,4,1,-136),UDim2.new(0.5,-20,0,44),"Use medical [J]",heal)
local feedback=label(bag,"Feedback",UDim2.new(0,16,1,-88),UDim2.new(1,-32,0,56),"Loading inventory…",amber);feedback.TextSize=13
local bagProgress=Instance.new("Frame");bagProgress.Name="ExtractionProgress";bagProgress.Position=UDim2.new(0,16,1,-4);bagProgress.Size=UDim2.new(1,-32,0,4);bagProgress.BackgroundColor3=muted;bagProgress.BorderSizePixel=0;bagProgress.Visible=false;bagProgress.Parent=bag
local bagFill=Instance.new("Frame");bagFill.Name="Fill";bagFill.Size=UDim2.fromScale(0,1);bagFill.BackgroundColor3=green;bagFill.BorderSizePixel=0;bagFill.Parent=bagProgress
local save=label(bag,"Save",UDim2.new(0,16,1,-32),UDim2.new(1,-32,0,28),"");save.TextSize=11
resizeContents=function(compact)
	total.Visible=not compact;save.Visible=not compact
	layoutSlots()
	-- Short landscape uses one header line, with full-size actions and a scrolling list.
	backpackTab.Position=UDim2.fromOffset(16,compact and 4 or 52);backpackTab.Size=UDim2.new(0.5,compact and -48 or -20,0,44)
	chestTab.Position=UDim2.new(0.5,compact and -24 or 4,0,compact and 4 or 52);chestTab.Size=UDim2.new(0.5,compact and -48 or -20,0,44)
	bagTitle.Visible=not compact
	capacity.Position=UDim2.fromOffset(16,compact and 48 or 100);capacity.Size=UDim2.new(1,-32,0,compact and 38 or 26)
	scroll.Position=UDim2.fromOffset(16,compact and 87 or 160)
	scroll.Size=UDim2.new(1,-32,1,compact and -169 or -302)
	sell.Position=UDim2.new(0,16,1,compact and -78 or -136)
	bag.Heal.Position=UDim2.new(0.5,4,1,compact and -78 or -136)
	feedback.Position=UDim2.new(0,16,1,compact and -30 or -88)
	feedback.Size=UDim2.new(1,-32,0,compact and 26 or 56)
	if data then
		updateChestTabText(data.Container)
		local maximum=data.Capacity or C.CarryLimit
		capacity.Text=string.format("%d / %d slots%s",data.Count,maximum,data.Count>=maximum and " · FULL" or "")
		if compact then capacity.Text=capacity.Text.." · Loot value "..(data.CarriedLootValue or data.UnsecuredValue).."\n"..currency.." "..data.ScavengerCash end
	end
end
resize()
local notice=UI.make("Frame",gui,"Notice",{
	BackgroundColor3=palette.Surface,BackgroundTransparency=.22,BorderSizePixel=0,Visible=false,
})
UI.line(notice,"Accent",UDim2.new(),UDim2.fromOffset(18,1),green)
resizeNotice=function(view)
	local short=view.Y<420
	local bossVisible=pg:GetAttribute("ScavengerBossVisible")
	local top=bossVisible and (view.X<650 and 126 or view.X<940 and 82) or 62
	notice.Position=UDim2.fromOffset(12,top)
	notice.Size=UDim2.fromOffset(math.min(short and 220 or 278,view.X-hud.Size.X.Offset-32),short and 42 or 54)
end
resize()
local msg=label(notice,"Message",UDim2.fromOffset(8,3),UDim2.new(1,-16,1,-6),"",text,"body",12)
msg.TextTruncate=Enum.TextTruncate.AtEnd
local noticeUntil=0
local function showNotice(message,tint,duration)
	msg.Text=message;msg.TextColor3=tint;noticeUntil=os.clock()+duration
end
local missions=require(net:WaitForChild("MissionUI")).Start({Gui=gui,
	Request=function(mode,id,hidden)net.Action:FireServer("Mission",mode,id,hidden)end,
	Notify=function(message)
		if noticeUntil<=os.clock() then showNotice(message,green,4) end
	end,
})
local itemIcons={}
local iconPollAt=0
local function section(value,accent)
	local t=label(scroll,"Section",UDim2.new(),UDim2.new(),value,accent or green,"mono",12)
	table.insert(records,{Node=t,Section=true,Height=#value>44 and 40 or 28})
end
local function nonempty(value)
	return type(value)=="string" and value:match("%S") and value or nil
end
local function row(item,value,action,enabled,callback)
	local def=C.Items[item.Id] or {}
	local name=nonempty(def.Name) or nonempty(item.Name) or nonempty(item.Id) or "Salvaged item"
	if item.Count then name=name.." ×"..item.Count end
	if def.Rounds and item.Units then name=name.." · "..item.Units.." rounds" end
	local description=nonempty(def.Description) or "Recovered salvage. Someone might find a use for it."
	local rarity=nonempty(def.Rarity)
	local weapon=def.Kind=="Weapon"
	local tier=weapon and rarityPresentation.WeaponColor(rarity) or rarityPresentation.GetColor(rarity)
	local frame=UI.line(scroll,"Item",UDim2.new(),UDim2.new(),palette.Raised)
	rarityPresentation.Apply(frame,rarity,{Accent=tier,Disabled=action~=nil and (not enabled or pending~=nil)})
	table.insert(records,{Node=frame})
	local content=UI.make("Frame",frame,"Content",{Position=UDim2.fromOffset(7,7),Size=UDim2.new(1,-14,1,-14),BackgroundTransparency=1})
	local header=UI.make("Frame",content,"Header",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1})
	local icon,artwork=UI.artwork(header,"Icon",UDim2.fromOffset(0,3),UDim2.fromOffset(48,48),def,C.ItemPresentation.PlaceholderImage)
	if artwork and not artwork.IsLoaded then table.insert(itemIcons,{Icon=icon,Artwork=artwork}) end
	UI.line(icon,"Category",UDim2.new(0,0,1,-2),UDim2.new(1,0,0,2),tier)
	local details=UI.make("Frame",header,"Details",{Position=UDim2.fromOffset(55,0),Size=UDim2.new(1,action and -129 or -55,1,0),BackgroundTransparency=1})
	label(details,"Name",UDim2.new(),UDim2.new(1,0,0,36),name,text,"heading",13).TextTruncate=Enum.TextTruncate.AtEnd
	label(details,"Value",UDim2.fromOffset(0,35),UDim2.new(1,0,0,25),(weapon or def.Market==false) and rarity or value and (value.." Cash sell value") or "Sell value unavailable",weapon and tier or amber,"mono",11)
	local inspectButton
	inspectButton=button(frame,"Inspect",UDim2.new(),UDim2.new(1,action and -76 or 0,1,0),"",function()
		previousSlot=GS.SelectedObject==inspectButton and inspectButton or nil
		inspect(def,name,description,value)
	end)
	inspectButton.BackgroundTransparency=1
	inspectButton.SelectionOrder=#records*2
	if action then
		local b=button(frame,"Action",UDim2.new(1,-72,0,18),UDim2.fromOffset(66,44),pending and "Wait…" or action,function()if enabled and not pending then callback() end end)
		UI.state(b,enabled and not pending,false);b.SelectionOrder=inspectButton.SelectionOrder+1
	end
end
render=function(d,openLoot)
	data=d
	if openLoot and d.Container then
		if not inventoryBlocked() then tab="Chest";setVisible(true) else net.Action:FireServer("CloseLoot") end
	end
	-- Chest and player-drop viewers share this close path, including cursor restore.
	-- A removed container must not close a backpack the player selected manually.
	if tab=="Chest" and not d.Container then tab="Backpack";setVisible(false) end
	local maximum=d.Capacity or C.CarryLimit;local full=d.Count>=maximum
	local lootValue=d.CarriedLootValue or d.UnsecuredValue
	carriedValue.Text=tostring(lootValue)
	capacity.Text=string.format("%d / %d slots%s",d.Count,maximum,d.Count>maximum and " · OVER CAPACITY" or full and " · FULL" or "")
	total.Text="Loot value "..lootValue.."  ·  "..currency.." "..d.ScavengerCash
	if not total.Visible then capacity.Text=capacity.Text.." · Loot value "..lootValue.."\n"..currency.." "..d.ScavengerCash end
	if not bag.Visible then return end
	bagTitle.Text=tab=="Chest" and (d.Container.Title or "LOOT / "..d.Container.Name) or "YOUR BACKPACK"
	bagTitle.TextSize=tab=="Chest" and d.Container.Title and 20 or 24
	updateChestTabText(d.Container)
	chestTab.Active=not not d.Container;chestTab.AutoButtonColor=not not d.Container
	UI.state(backpackTab,true,tab=="Backpack");UI.state(chestTab,not not d.Container,tab=="Chest")
	local position=scroll.CanvasPosition
	itemIcons={}
	for _,child in ipairs(scroll:GetChildren()) do if child:IsA("GuiObject") then child:Destroy() end end
	records={}
	if tab=="Chest" then
		if d.Tutorial and d.Tutorial.Stage=="Collect" then section("Select items to add them to your backpack. Use Take beside an item.") end
		if #d.Container.Items==0 then section("Empty container — all items have been taken.") end
		for _,item in ipairs(d.Container.Items) do
			local containerId=d.Container.Id;local instanceId=item.InstanceId
			row(item,item.Value,full and "Full" or "Take",not full and d.Status=="Active",function()request("Take",containerId,instanceId)end)
		end
	else
		if d.Equipment then
			section((d.Equipment.BackpackSummary or d.Equipment.BackpackName).."  ·  "..(d.Equipment.GearName or "No protective gear"),
				rarityPresentation.WeaponColor(d.Equipment.BackpackRarity))
			if d.Count>maximum then section("Items retained. Free slots or equip a larger pack to add items.",amber) end
			local id=d.Equipment.Equipped.Backpack
			if id then
				local pack=require(net.EquipmentConfig).Items[id]
				local details=button(scroll,"InspectBackpack",UDim2.new(),UDim2.new(),"Inspect "..pack.Name,function()
					previousSlot=GS.SelectedObject
					inspect(pack,pack.Name,pack.Description)
				end)
				table.insert(records,{Node=details,Section=true,Height=44})
			end
			if d.Marketplace then
				local gear=button(scroll,"ManageEquipment",UDim2.new(),UDim2.new(),"View equipment",function()
					setVisible(false);signalPage("ScavengerEquipmentRequested")
				end)
				table.insert(records,{Node=gear,Section=true,Height=44})
			end
		end
		section("CARRIED / unsecured")
		if #d.Backpack==0 then section("Empty backpack — inspect a loot container.") end
		for _,item in ipairs(d.Backpack) do
			local instanceId=item.InstanceId
			row(item,item.Value,"Drop",d.CanDrop,function()request("Drop",instanceId)end)
		end
		if d.WeaponLoadout and d.OwnedWeapons then
			section("WEAPONS / permanent stash")
			for _,id in ipairs(d.OwnedWeapons) do
				local v=C.Weapons.Variants[id]
				if v then
					local selected=d.WeaponLoadout[v.Base]==id
					local action=selected and "Equipped" or d.CanSelectWeapon and "Equip" or nil
					row({Id=id},nil,action,not selected,function()request("SelectWeapon",id)end)
				end
			end
		end
		section("SECURED STASH / available to sell")
		for _,item in ipairs(d.Secured) do local def=C.Items[item.Id];row(item,def and def.Value and def.Value*item.Count) end
		if #d.Secured==0 then section("Finish extraction before 00:00 to earn "..currency..". Toxic gas eliminates anyone left.") end
	end
	layoutSlots()
	scroll.CanvasPosition=position
	sell.Text=d.Status=="Active" and "Extract to earn Cash" or ("Sell stash [Y]\n"..d.SecuredValue.." Cash")
	sell.Active=not pending and d.Status~="Active" and d.SecuredValue>0;sell.AutoButtonColor=sell.Active;sell.TextTransparency=sell.Active and 0 or 0.5
	bag.Heal.Active=not pending and d.Status=="Active";bag.Heal.AutoButtonColor=bag.Heal.Active
	save.Text=d.SessionOnly and "Studio session: cash, stash and equipment last for this play session." or
		(d.SaveStatus=="Save failed" and "SAVE FAILED — recent progress may not have saved." or
		(d.SaveStatus=="Saving" and "Saving STASH Cash, stash and equipment…" or "STASH Cash, stash and equipment save to your profile."))
	feedback.Text=pending and "Waiting for server…" or (os.clock()<feedbackUntil and feedbackText or (tab=="Chest" and (full and "Backpack full. Open Backpack and drop an item." or (d.Container.Private and "Choose items to take. Only you can collect this reward." or "Shared loot: choose items to take. Others can take them too.")) or (d.CanDrop and "Drop permanently discards an item and frees one slot." or "Select a weapon to equip it for your next match.")))
	feedback.TextColor3=os.clock()<feedbackUntil and feedbackColor or amber
end
net.Update.OnClientEvent:Connect(function(d)
	extraction.Apply(d)
	local previous=data
	if previous and previous.Phase=="Results" and d.Phase=="Intermission" and previous.Round==d.Round
		and (d.Status=="Eliminated" or d.Status=="Extracted") then
		setVisible(false)
		pg:SetAttribute("ScavengerLobbyReturnRound",d.Round)
	end
	if data and (data.Round~=d.Round or data.Phase~=d.Phase or data.Status~=d.Status) then
		if pending then pending=nil;feedbackUntil=0 end
		if not d.Message then
			local transition=d.Status=="Eliminated" and "Eliminated. Unsecured loot dropped; your loadout is safe." or
				(d.Status=="Extracted" and "Extraction complete. Carried loot secured." or
				(d.Phase=="Results" and "Round ended."))
			if transition then tell(transition,d.Status=="Eliminated" and red or green);showNotice(transition,feedbackColor,7) end
		end
	end
	if d.Message then tell(d.Message);showNotice(d.Message,amber,7) end
	local result=d.ActionResult
	if pending and result and result.Id==pending.Id then
		pending=nil;tell(result.Message,result.Ok and green or red);showNotice(result.Message,feedbackColor,7)
	end
	if previous and d.Status=="Active" and d.Phase=="Active" and noticeUntil<=os.clock() then
		local maximum=d.Capacity or C.CarryLimit
		local near=math.ceil(maximum*.8)
		local lootChange=(d.CarriedLootValue or d.UnsecuredValue)-(previous.CarriedLootValue or previous.UnsecuredValue)
		local message
		if d.Extraction and (previous.Round~=d.Round or not previous.Extraction or previous.Extraction.Id~=d.Extraction.Id) then
			message="Extraction assigned · "..d.Extraction.Name
			if d.GuaranteedExtraction then message..=" · "..d.GuaranteedExtraction.Name.." also available" end
		elseif d.Count>=near and previous.Count<near then
			message=string.format("Backpack %d/%d slots",d.Count,maximum)
		elseif previous.Round==d.Round and previous.Status=="Active" and lootChange~=0 then
			message=string.format("Loot value %+d",lootChange)
		end
		if message then showNotice(message,d.Count>=near and previous.Count<near and amber or green,3) end
	end
	render(d,d.OpenLoot)
	onboarding.Apply(d)
	missions.Apply(d)
end)
gui:GetPropertyChangedSignal("Enabled"):Connect(function()
	if not gui.Enabled and bag.Visible then setVisible(false) end
end)
player:GetAttributeChangedSignal("SOOSpectating"):Connect(function()
	if player:GetAttribute("SOOSpectating") then pending=nil;setVisible(false) end
end)
UIS.InputBegan:Connect(function(input,processed)
	if inventoryBlocked() then return end
	if bag.Visible and (input.KeyCode==Enum.KeyCode.Escape or input.KeyCode==Enum.KeyCode.ButtonB) then
		if inspectPanel.Visible then inspectPanel.Visible=false;GS.SelectedObject=close else setVisible(false) end
		return
	end
	if processed then return end
	if input.KeyCode==Enum.KeyCode.V or input.KeyCode==Enum.KeyCode.DPadLeft then toggle()
	elseif input.KeyCode==Enum.KeyCode.J then heal()
	elseif input.KeyCode==Enum.KeyCode.Y then request("Sell") end
end)
local function openFromStaging(attribute)
	hideStaging(false)
	signalPage(attribute)
end
local stage
stage,hideStaging=require(net:WaitForChild("StagingUI")).start(gui,player,{
	Queue=function()
		if data and data.Status~="Active" then net.Action:FireServer("Queue",data.Queued==false) end
	end,
	Map=function()openFromStaging("ScavengerMapRequested")end,
	Missions=function()hideStaging(false);missions.Open()end,
	Pack=toggle,
	Market=function()openFromStaging("ScavengerMarketRequested")end,
	Gear=function()openFromStaging("ScavengerEquipmentRequested")end,
	Help=function()hideStaging(false);onboarding.Open()end,
	Settings=function()openFromStaging("ScavengerSettingsRequested")end,
})
pg:GetAttributeChangedSignal("ScavengerMissionsRequested"):Connect(missions.Open)
pg:GetAttributeChangedSignal("ScavengerHelpRequested"):Connect(onboarding.Open)
require(net:WaitForChild("WorldUI")).start(gui)
Run.RenderStepped:Connect(function()
	if bag.Visible and #itemIcons>0 and os.clock()>=iconPollAt then
		iconPollAt=os.clock()+.2
		for i=#itemIcons,1,-1 do
			local entry=itemIcons[i]
			if entry.Artwork.IsLoaded then entry.Icon.ImageTransparency=1;table.remove(itemIcons,i) end
		end
	end
	if bag.Visible and gui.Enabled then UIS.MouseBehavior=Enum.MouseBehavior.Default;UIS.MouseIconEnabled=true end
	notice.Visible=not inventoryBlocked() and not bag.Visible and os.clock()<noticeUntil
		and not ((gui.AbsoluteSize.Y<420 or gui.AbsoluteSize.X<500) and pg:GetAttribute("ScavengerObjectiveExpanded"))
	local resultsPanel=gui:FindFirstChild("ExtractionResults")
	if pg:GetAttribute("ScavengerMapOpen") or pg:GetAttribute("ScavengerBoardOpen") or (resultsPanel and resultsPanel.Visible) then notice.Visible=false end
	if not data then return end
	if pending and os.clock()>=pending.Until then
		pending=nil;tell("Server response delayed. Refreshing inventory; check the list before retrying.",red);render(data);net.Action:FireServer("Sync")
	elseif not pending and feedbackUntil>0 and os.clock()>=feedbackUntil then feedbackUntil=0;render(data) end
	local serverNow=workspace:GetServerTimeNow()
	local remaining=math.max(0,math.ceil(data.Deadline-serverNow-.000001))
	local active=data.Phase=="Active" and data.Status=="Active"
	-- The minimap CanvasGroup needs sibling rendering for its circular mask.
	local layerOrder=active and Enum.ZIndexBehavior.Sibling or Enum.ZIndexBehavior.Global
	if gui.ZIndexBehavior~=layerOrder then gui.ZIndexBehavior=layerOrder end
	local extracting=active and remaining>0 and data.ExtractUntil~=nil
	progress.Visible=extracting
	fill.Size=UDim2.fromScale(extracting and math.clamp(1-(data.ExtractUntil-serverNow)/C.ExtractSeconds,0,1) or 0,1)
	bagProgress.Visible=extracting;bagFill.Size=fill.Size
	local staging=stage(data,remaining,bag.Visible or inventoryBlocked() or (resultsPanel and resultsPanel.Visible),
		os.clock()<noticeUntil and msg.Text or nil)
	hud.Visible=active and not bag.Visible and not staging and not inventoryBlocked()
	if staging then notice.Visible=false end
	if pg:GetAttribute("ScavengerNoticeVisible")~=notice.Visible then pg:SetAttribute("ScavengerNoticeVisible",notice.Visible) end
	local exit=active and data.Extraction and data.Extraction.Round==data.Round and data.Extraction
	local showExit=not not (extracting or exit)
	local showGas=active and remaining<=60
	if showExit~=hint.Visible or showGas~=gas.Visible then
		hint.Visible=showExit;gas.Visible=showGas
		gas.Position=UDim2.fromOffset(8,showExit and 62 or 44)
		layoutField(gui.AbsoluteSize)
	end
	local clockText=string.format("%d:%02d",math.floor(remaining/60),remaining%60)
	if timer.Text~=clockText then timer.Text=clockText end
	timer.TextColor3=showGas and amber or text
	if extracting then
		hint.Text="EXTRACTING  "..math.max(0,math.ceil(data.ExtractUntil-serverNow)).."s"
		if bag.Visible and not pending then feedback.Text=hint.Text.." · Finish before 00:00";feedback.TextColor3=green end
	elseif exit then hint.Text="EXIT  "..exit.Name end
end)
-- Reliable initial snapshot even if the first server update preceded this LocalScript.
net.Action:FireServer("Sync")
gui.Destroying:Connect(extraction.Destroy)
gui.Destroying:Connect(onboarding.Destroy)
gui.Destroying:Connect(missions.Destroy)
task.delay(2,function()net.Action:FireServer("Sync")end)
if C.Boss and C.Boss.Enabled then task.spawn(function() require(net:WaitForChild("BossHUD")).Start() end) end
task.spawn(function()require(net:WaitForChild("MarketplaceUI")).Start()end)
