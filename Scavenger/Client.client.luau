local RS=game:GetService("ReplicatedStorage")
if RS:GetAttribute("GameMode")~="Scavenger" then return end
local Players=game:GetService("Players")
local UIS=game:GetService("UserInputService")
local Run=game:GetService("RunService")
local Text=game:GetService("TextService")
local player=Players.LocalPlayer
local net=RS:WaitForChild("Scavenger")
local C=require(net.Config)
local rarityPresentation=require(net:WaitForChild("RarityPresentation"))
local extraction=require(net:WaitForChild("ExtractionPresentation")).Start()
local currency=C.Economy.CurrencyName
local gui=Instance.new("ScreenGui");gui.Name="ScavengerHUD";gui.ResetOnSpawn=false;gui.DisplayOrder=15;gui.Parent=player:WaitForChild("PlayerGui")
local marketRequest=0
local onboarding=require(net:WaitForChild("OnboardingUI")).Start({Gui=gui,
	Request=function(mode)net.Action:FireServer("Tutorial",mode)end,
	OpenMarket=function()marketRequest+=1;player.PlayerGui:SetAttribute("ScavengerMarketRequested",marketRequest)end})
local bg=Color3.fromRGB(20,29,32);local text=Color3.fromRGB(236,240,224);local amber=Color3.fromRGB(255,196,94);local green=Color3.fromRGB(124,231,175)
local muted=Color3.fromRGB(153,174,177);local red=Color3.fromRGB(255,151,140)
local function label(parent,name,pos,size,value,color)
	local t=Instance.new("TextLabel");t.Name=name;t.Position=pos;t.Size=size;t.BackgroundTransparency=1;t.Text=value;t.TextColor3=color or text;t.TextSize=15;t.Font=Enum.Font.GothamMedium;t.TextWrapped=true;t.TextXAlignment=Enum.TextXAlignment.Left;t.Parent=parent;return t
end
local function panel(name,pos,size)
	local f=Instance.new("Frame");f.Name=name;f.Position=pos;f.Size=size;f.BackgroundColor3=bg;f.BackgroundTransparency=0.08;f.BorderSizePixel=0;f.Parent=gui
	local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,8);corner.Parent=f;return f
end
local function button(parent,name,pos,size,value,callback)
	local b=Instance.new("TextButton");b.Name=name;b.Position=pos;b.Size=size;b.Text=value;b.TextColor3=text;b.BackgroundColor3=Color3.fromRGB(43,64,63);b.BorderSizePixel=0;b.Font=Enum.Font.GothamBold;b.TextSize=14;b.TextWrapped=true;b.Parent=parent;b.Activated:Connect(callback)
	local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,6);corner.Parent=b;return b
end
local hud=panel("Summary",UDim2.fromOffset(12,12),UDim2.fromOffset(292,224))
local missions=require(net:WaitForChild("MissionUI")).Start({Gui=gui,
	Request=function(mode,id,hidden)net.Action:FireServer("Mission",mode,id,hidden)end})
local market
local function openExternal(attribute)
	local pg=player.PlayerGui
	pg:SetAttribute(attribute,(pg:GetAttribute(attribute) or 0)+1)
end
local lobby=require(net:WaitForChild("LobbyController")).Start({
	Player=player, Items=C.Items, ShowDeferred=net:GetAttribute("LobbyShowDeferred")~=false,
	HasMap=require(net:WaitForChild("MapConfig")).Enabled,
	Request=function(...)net.Action:FireServer(...)end,
	Open={
		Buy=function()return market and market.Open("Buy") or false end,
		Sell=function()return market and market.Open("Sell") or false end,
		MissionLog=function()return missions.Open()end,
		Tutorial=function()return onboarding.Open()end,
		Map=function()openExternal("ScavengerMapRequested")end,
		Settings=function()openExternal("ScavengerSettingsRequested")end,
		Weapons=function()openExternal("ScavengerWeaponShopRequested")end,
	},
})
local title=label(hud,"Title",UDim2.fromOffset(12,8),UDim2.new(1,-24,0,24),"SCAVENGER",green);title.Font=Enum.Font.GothamBold
local timer=label(hud,"Timer",UDim2.fromOffset(12,34),UDim2.new(1,-24,0,24),"Connecting…")
local carried=label(hud,"Carried",UDim2.fromOffset(12,61),UDim2.new(1,-24,0,21),"BACKPACK  0 / "..C.CarryLimit.." slots",amber)
local secured=label(hud,"Secured",UDim2.fromOffset(12,84),UDim2.new(1,-24,0,21),"Loading cash…",green)
local carriedValue=label(hud,"CarriedValue",UDim2.fromOffset(12,107),UDim2.new(1,-24,0,21),"Loot value: 0",amber)
local hint=label(hud,"Hint",UDim2.fromOffset(12,130),UDim2.new(1,-24,0,30),"Reach your assigned extraction");hint.TextSize=12
local progress=Instance.new("Frame");progress.Name="ExtractionProgress";progress.Position=UDim2.fromOffset(12,164);progress.Size=UDim2.new(1,-24,0,6);progress.BackgroundColor3=muted;progress.BorderSizePixel=0;progress.Visible=false;progress.Parent=hud
local fill=Instance.new("Frame");fill.Name="Fill";fill.Size=UDim2.fromScale(0,1);fill.BackgroundColor3=green;fill.BorderSizePixel=0;fill.Parent=progress
local bag=panel("Inventory",UDim2.fromScale(0.5,0.5),UDim2.fromOffset(560,560));bag.AnchorPoint=Vector2.new(0.5,0.5);bag.Visible=false
local resizeContents,resizeNotice
local function resize()
	-- ScreenGui excludes Roblox's top bar/device safe insets; camera size does not.
	local view=gui.AbsoluteSize
	if view.X<=0 or view.Y<=0 then return end
	-- Keep text and touch targets readable; the list shrinks and scrolls on smaller screens.
	bag.Size=UDim2.fromOffset(math.min(560,view.X-24),math.min(560,view.Y-(view.Y<420 and 12 or 24)))
	hud.Size=UDim2.fromOffset(math.min(292,view.X-24),224)
	hud.Position=UDim2.fromOffset(12,view.X<650 and view.Y>=420 and player.PlayerGui:GetAttribute("ScavengerBossVisible") and 122 or 12)
	if resizeContents then resizeContents(view.Y<420) end
	if resizeNotice then resizeNotice(view) end
end
resize();gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
player.PlayerGui:GetAttributeChangedSignal("ScavengerBossVisible"):Connect(resize)
local data;local tab="Backpack";local render;local pending;local requestSerial=0
local queueButton=button(hud,"DeploymentQueue",UDim2.fromOffset(12,128),UDim2.new(1,-24,0,44),"Join next round",function()
	if data and data.Status~="Active" then net.Action:FireServer("Queue",data.Queued==false) end
end)
queueButton.Visible=false
queueButton.Modal=true
local feedbackText="";local feedbackColor=amber;local feedbackUntil=0
local connectingSince=os.clock()
local function tell(message,color)
	feedbackText=message;feedbackColor=color or amber;feedbackUntil=os.clock()+7
end
local function request(action,id,itemId)
	if player:GetAttribute("SOOSpectating") or pending or not data then return end
	requestSerial+=1;pending={Id="inventory:"..requestSerial,Until=os.clock()+5}
	tell("Waiting for server…",muted);render(data)
	net.Action:FireServer(action,id,itemId,pending.Id)
end
local previousMouse,previousIcon
local function setVisible(visible)
	if bag.Visible==visible then return end
	bag.Visible=visible
	hud.Visible=not visible
	player.PlayerGui:SetAttribute("ScavengerInventoryOpen",visible)
	if visible then
		previousMouse=UIS.MouseBehavior;previousIcon=UIS.MouseIconEnabled
	else
		UIS.MouseBehavior=previousMouse or Enum.MouseBehavior.LockCenter
		if previousIcon~=nil then UIS.MouseIconEnabled=previousIcon end
		net.Action:FireServer("CloseLoot")
	end
end
local function inventoryBlocked()
	local pg=player.PlayerGui
	return not gui.Enabled or player:GetAttribute("SOOSpectating") or pg:GetAttribute("ScavengerMapOpen")
		or pg:GetAttribute("ScavengerLobbyOpen") or pg:GetAttribute("ScavengerMarketOpen") or pg:GetAttribute("ScavengerWeaponShopOpen")
		or pg:GetAttribute("ScavengerHelpOpen") or pg:GetAttribute("ScavengerMissionsOpen") or pg:GetAttribute("ScavengerBoardOpen") or pg:GetAttribute("ScavengerResultsOpen")
end
local function toggle()
	if inventoryBlocked() then return end
	if bag.Visible and tab=="Backpack" then setVisible(false)
	else tab="Backpack";setVisible(true);if data then render(data) else net.Action:FireServer("Sync") end end
end
button(hud,"OpenBag",UDim2.fromOffset(12,176),UDim2.new(0.5,-16,0,44),"Backpack [V]",toggle)
local bagTitle=label(bag,"Title",UDim2.fromOffset(16,8),UDim2.new(1,-86,0,28),"BACKPACK",green)
local close=button(bag,"Close",UDim2.new(1,-60,0,4),UDim2.fromOffset(44,44),"×",function()setVisible(false)end);close.Modal=true
local backpackTab=button(bag,"BackpackTab",UDim2.fromOffset(16,52),UDim2.new(0.5,-20,0,44),"Backpack",function()tab="Backpack";if data then render(data) end end)
local chestTab=button(bag,"ChestTab",UDim2.new(0.5,4,0,52),UDim2.new(0.5,-20,0,44),"Loot",function()if data and data.Container then tab="Chest";render(data) end end)
local capacity=label(bag,"Capacity",UDim2.fromOffset(16,100),UDim2.new(1,-32,0,26),"Loading inventory…",amber)
local total=label(bag,"Total",UDim2.fromOffset(16,128),UDim2.new(1,-32,0,24),"");total.TextSize=14
local scroll=Instance.new("ScrollingFrame");scroll.Name="Items";scroll.Position=UDim2.fromOffset(16,160);scroll.Size=UDim2.new(1,-32,1,-302);scroll.BackgroundTransparency=1;scroll.BorderSizePixel=0;scroll.ScrollBarThickness=5;scroll.AutomaticCanvasSize=Enum.AutomaticSize.Y;scroll.CanvasSize=UDim2.new();scroll.Parent=bag
local layout=Instance.new("UIListLayout");layout.Padding=UDim.new(0,6);layout.SortOrder=Enum.SortOrder.LayoutOrder;layout.Parent=scroll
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
	-- Short landscape uses one header line, with full-size actions and a scrolling list.
	backpackTab.Position=UDim2.fromOffset(16,compact and 4 or 52);backpackTab.Size=UDim2.new(0.5,compact and -48 or -20,0,44)
	chestTab.Position=UDim2.new(0.5,compact and -24 or 4,0,compact and 4 or 52);chestTab.Size=UDim2.new(0.5,compact and -48 or -20,0,44)
	bagTitle.Visible=not compact
	capacity.Position=UDim2.fromOffset(16,compact and 48 or 100);capacity.Size=UDim2.new(1,-32,0,compact and 24 or 26)
	scroll.Position=UDim2.fromOffset(16,compact and 76 or 160)
	scroll.Size=UDim2.new(1,-32,1,compact and -158 or -302)
	sell.Position=UDim2.new(0,16,1,compact and -78 or -136)
	bag.Heal.Position=UDim2.new(0.5,4,1,compact and -78 or -136)
	feedback.Position=UDim2.new(0,16,1,compact and -30 or -88)
	feedback.Size=UDim2.new(1,-32,0,compact and 26 or 56)
	if data then
		local maximum=data.Capacity or C.CarryLimit
		capacity.Text=string.format("%d / %d slots%s",data.Count,maximum,data.Count>=maximum and " · FULL" or "")
		if compact then capacity.Text=capacity.Text.." · Loot value: "..data.UnsecuredValue.." Cash" end
	end
end
resize()
local notice=panel("Notice",UDim2.new(0.5,0,1,-104),UDim2.new(1,-24,0,72));notice.AnchorPoint=Vector2.new(0.5,1);notice.Visible=false
resizeNotice=function(view)
	if view.Y<420 then
		local left=math.min(292,view.X-24)+24
		notice.AnchorPoint=Vector2.new(0,0);notice.Position=UDim2.fromOffset(left,12);notice.Size=UDim2.fromOffset(math.max(1,view.X-left-12),96)
	elseif view.X<700 then
		notice.AnchorPoint=Vector2.new(0.5,0);notice.Position=UDim2.new(0.5,0,0,248);notice.Size=UDim2.fromOffset(view.X-24,80)
	else
		notice.AnchorPoint=Vector2.new(1,1);notice.Position=UDim2.new(1,-12,1,-104);notice.Size=UDim2.fromOffset(math.min(640,view.X-402),72)
	end
	if player.PlayerGui:GetAttribute("ScavengerBossVisible") and (view.X<650 or view.Y<420) then
		notice.Position=notice.Position+UDim2.fromOffset(0,110)
	end
end
resize()
local msg=label(notice,"Message",UDim2.fromOffset(12,6),UDim2.new(1,-24,1,-12),"");msg.TextXAlignment=Enum.TextXAlignment.Center
local noticeUntil=0
local rowOrder=0
local itemIcons={}
local itemText={}
local function section(value)
	local t=label(scroll,"Section",UDim2.new(),UDim2.new(1,-8,0,24),value,green)
	t.AutomaticSize=Enum.AutomaticSize.Y
	rowOrder+=1;t.LayoutOrder=rowOrder
end
local function nonempty(value)
	return type(value)=="string" and value:match("%S") and value or nil
end
local function row(item,value,action,enabled,callback)
	-- All item-specific presentation comes from the existing shared definitions.
	local def=C.Items[item.Id] or {}
	local name=nonempty(def.Name) or nonempty(item.Name) or nonempty(item.Id) or "Salvaged item"
	if item.Count then name=name.." ×"..item.Count end
	if def.Rounds and item.Units then name=name.." · "..item.Units.." rounds" end
	local description=nonempty(def.Description) or "Recovered salvage. Someone might find a use for it."
	local rarity=nonempty(def.Rarity)
	local image=nonempty(def.Image)
	if image and not image:match("^rbxassetid://[1-9]%d*$") then image=nil end
	rowOrder+=1
	local frame=Instance.new("Frame");frame.Name="Item";frame.Size=UDim2.new(1,-8,0,72);frame.BackgroundColor3=Color3.fromRGB(29,42,45);frame.BorderSizePixel=0;frame.LayoutOrder=rowOrder;frame.Parent=scroll
	frame.AutomaticSize=Enum.AutomaticSize.Y
	rarityPresentation.Apply(frame,def.Rarity,{Disabled=action~=nil and (not enabled or pending~=nil)})
	local content=Instance.new("Frame");content.Name="Content";content.Position=UDim2.fromOffset(8,8);content.Size=UDim2.new(1,-16,0,0);content.AutomaticSize=Enum.AutomaticSize.Y;content.BackgroundTransparency=1;content.Parent=frame
	local padding=Instance.new("UIPadding");padding.PaddingBottom=UDim.new(0,8);padding.Parent=content
	local stack=Instance.new("UIListLayout");stack.Padding=UDim.new(0,4);stack.SortOrder=Enum.SortOrder.LayoutOrder;stack.Parent=content
	local header=Instance.new("Frame");header.Name="Header";header.Size=UDim2.new(1,0,0,48);header.AutomaticSize=Enum.AutomaticSize.Y;header.BackgroundTransparency=1;header.LayoutOrder=1;header.Parent=content
	local icon=Instance.new("ImageLabel");icon.Name="Icon";icon.Size=UDim2.fromOffset(48,48);icon.BackgroundTransparency=1;icon.ScaleType=Enum.ScaleType.Fit;icon.Image=C.ItemPresentation.PlaceholderImage;icon.Parent=header
	if image then
		local artwork=Instance.new("ImageLabel");artwork.Name="Artwork";artwork.Size=UDim2.fromScale(1,1);artwork.BackgroundTransparency=1;artwork.ScaleType=Enum.ScaleType.Fit;artwork.Image=image;artwork.Parent=icon
		-- Fully transparent images may not load, and IsLoaded notifications are not
		-- reliable in Studio. Keep artwork drawable; poll only current rows below.
		icon.ImageTransparency=artwork.IsLoaded and 1 or 0
		table.insert(itemIcons,{Icon=icon,Artwork=artwork})
	end
	local details=Instance.new("Frame");details.Name="Details";details.Position=UDim2.fromOffset(56,0);details.Size=UDim2.new(1,action and -144 or -56,0,0);details.AutomaticSize=Enum.AutomaticSize.Y;details.BackgroundTransparency=1;details.Parent=header
	local lines=Instance.new("UIListLayout");lines.Padding=UDim.new(0,2);lines.SortOrder=Enum.SortOrder.LayoutOrder;lines.Parent=details
	local function line(parent,key,value,color,size,order)
		local t=label(parent,key,UDim2.new(),UDim2.new(1,0,0,size+2),value,color)
		t.TextSize=size;t.TextYAlignment=Enum.TextYAlignment.Top;t.LayoutOrder=order
		-- Labels use measured heights; their existing parent stacks grow to fit.
		-- Nested automatic text sizing can truncate text to the parent height.
		table.insert(itemText,{Label=t});return t
	end
	line(details,"Name",name,text,15,1)
	line(details,"Value",value and (value.." Cash sell value") or "Sell value unavailable",amber,13,2)
	if rarity then line(details,"Rarity",rarity,rarityPresentation.MutedText,12,3) end
	line(content,"Description",description,rarityPresentation.MutedText,13,2)
	if action then
		local b=button(frame,"Action",UDim2.new(1,-88,0,8),UDim2.fromOffset(80,44),pending and "Wait…" or action,function()if enabled and not pending then callback() end end)
		enabled=enabled and not pending
		b.Active=enabled;b.AutoButtonColor=enabled;b.TextTransparency=enabled and 0 or 0.5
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
	carried.Text=string.format("BACKPACK  %d / %d slots",d.Count,maximum)
	carriedValue.Text="Loot value: "..d.UnsecuredValue.." Cash"
	secured.Text=(d.ScavengerCash or 0).." "..currency
	capacity.Text=string.format("%d / %d slots%s",d.Count,maximum,full and " · FULL" or "")
	total.Text="Carried value: "..d.UnsecuredValue.." "..currency
	if not total.Visible then capacity.Text=capacity.Text.." · Loot value: "..d.UnsecuredValue.." Cash" end
	bagTitle.Text=tab=="Chest" and ("LOOT / "..d.Container.Name) or "YOUR BACKPACK"
	chestTab.Text=d.Container and "Shared loot" or "No loot open"
	chestTab.Active=not not d.Container;chestTab.AutoButtonColor=not not d.Container
	backpackTab.TextColor3=tab=="Backpack" and green or text;chestTab.TextColor3=tab=="Chest" and green or text
	local position=scroll.CanvasPosition
	itemIcons={}
	itemText={}
	for _,child in ipairs(scroll:GetChildren()) do if child:IsA("GuiObject") then child:Destroy() end end
	rowOrder=0
	if tab=="Chest" then
		if d.Tutorial and d.Tutorial.Stage=="Collect" then section("Select items to add them to your backpack. Use Take beside an item.") end
		if #d.Container.Items==0 then section("Empty container — all items have been taken.") end
		for _,item in ipairs(d.Container.Items) do
			local containerId=d.Container.Id;local instanceId=item.InstanceId
			row(item,item.Value,full and "Full" or "Take",not full and d.Status=="Active",function()request("Take",containerId,instanceId)end)
		end
	else
		section("CARRIED / unsecured")
		if #d.Backpack==0 then section("Empty backpack — inspect a loot container.") end
		for _,item in ipairs(d.Backpack) do
			local instanceId=item.InstanceId
			row(item,item.Value,"Drop",d.CanDrop,function()request("Drop",instanceId)end)
		end
		section("SECURED STASH / available to sell")
		for _,item in ipairs(d.Secured) do local def=C.Items[item.Id];row(item,def and def.Value and def.Value*item.Count) end
		if #d.Secured==0 then section("Finish extraction before 00:00 to earn "..currency..". Toxic gas eliminates anyone left.") end
	end
	scroll.CanvasPosition=position
	sell.Text=d.Status=="Active" and "Extract to earn Cash" or ("Sell stash [Y]\n"..d.SecuredValue.." Cash")
	sell.Active=not pending and d.Status~="Active" and d.SecuredValue>0;sell.AutoButtonColor=sell.Active;sell.TextTransparency=sell.Active and 0 or 0.5
	bag.Heal.Active=not pending and d.Status=="Active";bag.Heal.AutoButtonColor=bag.Heal.Active
	save.Text=d.SessionOnly and "Studio session: cash, stash and weapons last for this play session." or
		(d.SaveStatus=="Save failed" and "SAVE FAILED — recent progress may not have saved." or
		(d.SaveStatus=="Saving" and "Saving Scavenger Cash, stash and weapons…" or "Scavenger Cash, stash and weapons save to your profile."))
	feedback.Text=pending and "Waiting for server…" or (os.clock()<feedbackUntil and feedbackText or (tab=="Chest" and (full and "Backpack full. Open Backpack and drop an item." or "Shared loot: choose items to take. Others can take them too.") or (d.CanDrop and "Drop permanently discards an item and frees one slot." or "Backpack changes are available during an active round.")))
	feedback.TextColor3=os.clock()<feedbackUntil and feedbackColor or amber
end
net.Update.OnClientEvent:Connect(function(d)
	extraction.Apply(d)
	if data and (data.Round~=d.Round or data.Phase~=d.Phase or data.Status~=d.Status) then
		if pending then pending=nil;feedbackUntil=0 end
		if not d.Message then
			local transition=d.Status=="Eliminated" and "Eliminated. Unsecured loot dropped; your loadout is safe." or
				(d.Status=="Extracted" and "Extraction complete. Carried loot secured." or
				(d.Phase=="Results" and "Round ended. Next round soon."))
			if transition then tell(transition,d.Status=="Eliminated" and red or green);msg.Text=transition;msg.TextColor3=feedbackColor;noticeUntil=os.clock()+7 end
		end
	end
	if d.Message then tell(d.Message);msg.Text=d.Message;msg.TextColor3=amber;noticeUntil=os.clock()+7 end
	local result=d.ActionResult
	if pending and result and result.Id==pending.Id then
		pending=nil;tell(result.Message,result.Ok and green or red);msg.Text=result.Message;msg.TextColor3=result.Ok and green or red;noticeUntil=os.clock()+7
	end
	render(d,d.OpenLoot)
	onboarding.Apply(d)
	missions.Apply(d)
	lobby.Apply(d)
end)
gui:GetPropertyChangedSignal("Enabled"):Connect(function()
	if not gui.Enabled and bag.Visible then setVisible(false) end
end)
player:GetAttributeChangedSignal("SOOSpectating"):Connect(function()
	if player:GetAttribute("SOOSpectating") then pending=nil;setVisible(false) end
end)
UIS.InputBegan:Connect(function(input,processed)
	if inventoryBlocked() then return end
	if processed then return end
	if input.KeyCode==Enum.KeyCode.V then toggle()
	elseif input.KeyCode==Enum.KeyCode.Escape and bag.Visible then setVisible(false)
	elseif input.KeyCode==Enum.KeyCode.J then heal()
	elseif input.KeyCode==Enum.KeyCode.Y then request("Sell") end
end)
Run.RenderStepped:Connect(function()
	for _,entry in ipairs(itemIcons) do entry.Icon.ImageTransparency=entry.Artwork.IsLoaded and 1 or 0 end
	for _,entry in ipairs(itemText) do
		local t=entry.Label;local width=t.AbsoluteSize.X
		if width>0 and (entry.Width~=width or t.TextFits==false) then
			entry.Width=width
			local height=math.ceil(Text:GetTextSize(t.Text,t.TextSize,t.Font,Vector2.new(width,1000000)).Y)+2
			if t.Size.Y.Offset~=height then t.Size=UDim2.new(1,0,0,height) end
		end
	end
	if bag.Visible and gui.Enabled then UIS.MouseBehavior=Enum.MouseBehavior.Default;UIS.MouseIconEnabled=true end
	notice.Visible=not inventoryBlocked() and not bag.Visible and os.clock()<noticeUntil
	local objectivePanel=gui:FindFirstChild("CurrentObjective");local resultsPanel=gui:FindFirstChild("ExtractionResults")
	if resultsPanel and resultsPanel.Visible then notice.Visible=false
	elseif objectivePanel and objectivePanel.Visible and (gui.AbsoluteSize.X<700 or gui.AbsoluteSize.Y<520) then notice.Visible=false end
	if not data then
		if os.clock()-connectingSince>8 then timer.Text="Connection delayed";feedback.Text="Inventory is still loading. Close and reopen to refresh." end
		return
	end
	if pending and os.clock()>=pending.Until then
		pending=nil;tell("Server response delayed. Refreshing inventory; check the list before retrying.",red);render(data);net.Action:FireServer("Sync")
	elseif not pending and feedbackUntil>0 and os.clock()>=feedbackUntil then feedbackUntil=0;render(data) end
	local remaining=math.max(0,math.ceil(data.Deadline-workspace:GetServerTimeNow()-0.000001))
	timer.Text=data.Phase=="Results" and "ROUND ENDED" or string.format("%s · %d:%02d",data.Phase=="Active" and "Round" or data.Phase,math.floor(remaining/60),remaining%60)
	timer.TextColor3=data.Phase=="Active" and remaining<=30 and amber or text
	local extracting=data.Phase=="Active" and data.Status=="Active" and remaining>0 and data.ExtractUntil~=nil
	progress.Visible=extracting;fill.Size=UDim2.fromScale(extracting and math.clamp(1-(data.ExtractUntil-workspace:GetServerTimeNow())/C.ExtractSeconds,0,1) or 0,1)
	bagProgress.Visible=extracting;bagFill.Size=fill.Size
	hud.Visible=not bag.Visible and not (resultsPanel and resultsPanel.Visible) and not inventoryBlocked()
	queueButton.Visible=data.Status~="Active" and not player:GetAttribute("SOOSpectating")
	hint.Visible=not queueButton.Visible
	queueButton.Text=data.Queued==false and "Join next round" or "Queued · Stay in lobby"
	if data.Queued==false then timer.Text="LOBBY · Prepare for deployment" end
	if extracting then
			hint.Text="EXTRACTING: "..math.max(0,math.ceil(data.ExtractUntil-workspace:GetServerTimeNow())).."s — finish before 00:00"
		if bag.Visible and not pending then feedback.Text=hint.Text.." · Loot: "..data.UnsecuredValue.." Cash";feedback.TextColor3=green end
	elseif data.Status=="Active" and data.Phase=="Active" and remaining<=60 then hint.Text="TOXIC GAS · finish extraction before 00:00"
	elseif data.Status=="Active" then hint.Text=data.Extraction and ("EXTRACT: "..data.Extraction.Name.." · one life") or "Reach your assigned extraction · one life"
	elseif data.Status=="Waiting" then hint.Text="Waiting for deployment"
	else hint.Text=data.Status.." · next round soon" end
end)
-- Reliable initial snapshot even if the first server update preceded this LocalScript.
net.Action:FireServer("Sync")
gui.Destroying:Connect(extraction.Destroy)
gui.Destroying:Connect(onboarding.Destroy)
gui.Destroying:Connect(missions.Destroy)
gui.Destroying:Connect(lobby.Destroy)
task.delay(2,function()net.Action:FireServer("Sync")end)
if C.Boss and C.Boss.Enabled then task.spawn(function() require(net:WaitForChild("BossHUD")).Start() end) end
task.spawn(function()market=require(net:WaitForChild("MarketplaceUI")).Start()end)
