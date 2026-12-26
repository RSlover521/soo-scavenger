-- Uses the existing Scavenger Action/Update contract and item definitions.
local M={}
function M.Start()
	local RS=game:GetService("ReplicatedStorage");local Players=game:GetService("Players")
	local UIS=game:GetService("UserInputService");local Run=game:GetService("RunService")
	local player=Players.LocalPlayer;local pg=player:WaitForChild("PlayerGui");local net=RS.Scavenger
	local C=require(net.Config);local UI=require(net:WaitForChild("UI"));local GS=game:GetService("GuiService");local data,selected,pending,confirmation;local icons={}
	local rarityPresentation=require(net:WaitForChild("RarityPresentation"))
	local equipmentConfig=require(net:WaitForChild("EquipmentConfig"))
	local equipmentAssets=require(net:WaitForChild("EquipmentAssets"))
	local equipmentIds={}
	for id,def in pairs(equipmentConfig.Items) do
		if def.Available then table.insert(equipmentIds,id) end
	end
	table.sort(equipmentIds,function(a,b)
		local x,y=equipmentConfig.Items[a],equipmentConfig.Items[b]
		if x.Slot~=y.Slot then return x.Slot<y.Slot end
		if x.Tier~=y.Tier then return x.Tier<y.Tier end
		return a<b
	end)
	local mode="Buy";local category="All";local quantity=1;local sequence=0;local feedback="Choose a supply. Each pack or medical item uses one slot."
	local gearView=false
	local color=UI.Color
	local green,amber,white=color.Accent,color.Warning,color.Text
	local gui=UI.make("ScreenGui",pg,"ScavengerMarketplace",{ResetOnSpawn=false,DisplayOrder=25})
	local window=UI.panel(gui,"Market",UDim2.fromScale(.5,.5),UDim2.new(),true)
	window.AnchorPoint=Vector2.new(.5,.5);window.Visible=false;window.SelectionGroup=true
	local label,button=UI.label,UI.button
	local title=label(window,"Title",UDim2.fromOffset(12,6),UDim2.new(1,-68,0,30),"SUPPLY EXCHANGE",white,"display",22)
	local summary=label(window,"Summary",UDim2.fromOffset(12,40),UDim2.new(1,-24,0,42),"Connecting…",amber)
	local render,setVisible
	local close=button(window,"Close",UDim2.new(1,-52,0,0),UDim2.fromOffset(44,44),"×",function()setVisible(false)end);close.Modal=true
	local function switchView(equipment, nextMode)
		if pending then return end
		gearView=equipment;mode=nextMode or mode;selected=nil;quantity=1;confirmation=nil
		feedback=equipment and "" or "Choose an item to review."
		render()
	end
	local buy=button(window,"BuyTab",UDim2.fromOffset(12,86),UDim2.new(.25,-9,0,44),"Buy",function()switchView(false,"Buy")end)
	local sell=button(window,"SellTab",UDim2.new(.25,7,0,86),UDim2.new(.25,-9,0,44),"Sell",function()switchView(false,"Sell")end)
	local filter=button(window,"Category",UDim2.new(.5,2,0,86),UDim2.new(.25,-9,0,44),"All ▾",function()
		if pending or gearView then return end
		local nextCategory={All="Ammo",Ammo="Medical",Medical="Salvage",Salvage="All"};category=nextCategory[category];selected=nil;quantity=1;confirmation=nil;render()
	end)
	local gearTab=button(window,"EquipmentTab",UDim2.new(.75,-3,0,86),UDim2.new(.25,-9,0,44),"Gear",function()switchView(true)end)
	local list=UI.scroll(window,"Items",UDim2.fromOffset(12,138),UDim2.new(1,-24,1,-240))
	UI.make("UIListLayout",list,"List",{Padding=UDim.new(0,5),SortOrder=Enum.SortOrder.LayoutOrder})
	local function adjust(n)if not pending then quantity=math.clamp(quantity+n,1,C.Marketplace.MaxQuantity);confirmation=nil;render()end end
	local minus=button(window,"Minus",UDim2.new(0,12,1,-94),UDim2.fromOffset(44,44),"−",function()adjust(-1)end)
	local qty=label(window,"Quantity",UDim2.new(0,56,1,-94),UDim2.fromOffset(28,44),"1");qty.TextXAlignment=Enum.TextXAlignment.Center
	local plus=button(window,"Plus",UDim2.new(0,84,1,-94),UDim2.fromOffset(44,44),"+",function()adjust(1)end)
	local function maximum()
		if not selected or not data or not data.Marketplace then return 0 end
		local e=selected.Entry
		return mode=="Buy" and e.BuyMax or math.min(C.Marketplace.MaxQuantity,selected.Source=="Stash" and e.Stash or e.Owned)
	end
	local max=button(window,"Max",UDim2.new(0,132,1,-94),UDim2.fromOffset(52,44),"Max",function()if not pending then quantity=math.max(1,maximum());confirmation=nil;render()end end)
	local function total()
		if not selected then return 0 end
		local e=selected.Entry
		return mode=="Buy" and e.BuyPrice*quantity or (selected.Source=="Stash" and e.SellPrice*quantity or e.SaleTotals[quantity] or 0)
	end
	local action
	local function send(modeToSend,id,count,source)
		sequence+=1
		local request={Token=data.Marketplace.Token,Sequence=sequence,Mode=modeToSend,Id=id,Quantity=count,Source=source}
		pending={Request=request,At=os.clock()};confirmation=nil;feedback="Waiting for the server…"
		render();net.Action:FireServer("Market",request)
	end
	local function transact()
		if pending then
			if os.clock()-pending.At>=6 then pending.At=os.clock();pending.TimedOut=nil;net.Action:FireServer("Market",pending.Request);feedback="Checking the same transaction…";render() end
			return
		end
		local market=data and data.Marketplace
		if not market or not (mode=="Buy" and market.CanBuy or mode=="Sell" and market.CanSell) then return end
		if not selected or quantity>maximum() or maximum()==0 then return end
		if mode=="Buy" and total()>=C.Marketplace.ConfirmCost then
			local key=selected.Key..":"..quantity..":"..total()
			if not confirmation or confirmation.Key~=key or confirmation.Until<os.clock() then confirmation={Key=key,Until=os.clock()+5};feedback="Large purchase: press Confirm within 5 seconds.";render();return end
		end
		send(mode,selected.Entry.Id,quantity,selected.Source)
	end
	action=button(window,"Transact",UDim2.new(0,192,1,-94),UDim2.new(1,-204,0,44),"Choose item",transact)
	local weaponShop=button(window,"Weapons",UDim2.new(0,12,1,-94),UDim2.fromOffset(152,44),"Weapon shop",function()
		setVisible(false)
		pg:SetAttribute("ScavengerGearRequested",(pg:GetAttribute("ScavengerGearRequested") or 0)+1)
	end)
	weaponShop.Visible=false
	local notice=label(window,"Feedback",UDim2.new(0,12,1,-44),UDim2.new(1,-24,0,40),feedback,amber);notice.TextSize=12
	local previousMouse,previousIcon,previousSelection;local hidden={}
	local function blocked()
		return not gui.Enabled or player:GetAttribute("SOOSpectating") or pg:GetAttribute("ScavengerInventoryOpen")
			or pg:GetAttribute("ScavengerMapOpen") or pg:GetAttribute("ScavengerMissionsOpen")
			or pg:GetAttribute("ScavengerHelpOpen") or pg:GetAttribute("ScavengerBoardOpen")
	end
	setVisible=function(visible)
		if visible and blocked() then return end
		if window.Visible==visible then return end
		window.Visible=visible;pg:SetAttribute("ScavengerMarketOpen",visible)
		if visible then
			for _,v in ipairs(pg:GetChildren()) do
				if v:IsA("ScreenGui") and v~=gui and v.Enabled and (v.Name=="ScavengerMapHUD" or v.Name=="ScavengerHUD" or v.Name=="WeaponShop" or v.Name=="WeaponShopToggle" or v.Name=="BlasterGui") then hidden[v]=true;v.Enabled=false end
			end
			previousMouse=UIS.MouseBehavior;previousIcon=UIS.MouseIconEnabled;previousSelection=GS.SelectedObject
			if tostring(UIS:GetLastInputType()):find("Gamepad") then GS.SelectedObject=buy end
			UI.reveal(window,UI.Alpha.Modal)
			net.Action:FireServer("Sync");render()
		else
			GS.SelectedObject=previousSelection
			for v in pairs(hidden) do if v.Parent then v.Enabled=true end end;table.clear(hidden)
			UIS.MouseBehavior=previousMouse or Enum.MouseBehavior.LockCenter;UIS.MouseIconEnabled=previousIcon or false
		end
	end
	local toggle=button(gui,"MarketToggle",UDim2.new(0,12,1,-56),UDim2.fromOffset(148,44),"Market [N]",function()setVisible(not window.Visible)end)
	local function resize()
		local v=gui.AbsoluteSize;if v.X<=0 or v.Y<=0 then return end
		toggle.Size=UDim2.fromOffset(v.X<400 and 100 or 148,44)
		local compact=v.Y<440
		window.Size=UDim2.fromOffset(math.min(720,v.X-16),math.min(620,v.Y-12))
		title.Visible=not compact;summary.Position=UDim2.fromOffset(12,compact and 2 or 40);summary.Size=UDim2.new(1,compact and -72 or -24,0,compact and 44 or 42)
		for _,b in ipairs({buy,sell,filter,gearTab}) do b.Position=UDim2.new(b.Position.X.Scale,b.Position.X.Offset,0,compact and 48 or 86) end
		list.Position=UDim2.fromOffset(12,compact and 94 or 138);list.Size=UDim2.new(1,-24,1,compact and -196 or -240)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize);resize()
	local function equipmentStats(def, current)
		local parts={}
		local function compare(value,base,unit,name)
			local delta=value-base
			table.insert(parts,name..value..unit..(delta==0 and "" or string.format(" (%+d)",delta)))
		end
		if def.Capacity then compare(def.Capacity,current and current.Capacity or C.CarryLimit," total","+"..def.AdditionalCapacity.." slots · ") end
		for _,stat in ipairs(equipmentConfig.Stats) do
			local value=def.Stats[stat.Id]
			if value then compare(value,current and current.Stats[stat.Id] or 0,stat.Unit,stat.Label.." +") end
		end
		return table.concat(parts,"  ·  ")
	end
	local function renderEquipment(loadout)
		for order,id in ipairs(equipmentIds) do
			local def=equipmentConfig.Items[id]
			local owned=loadout.Owned[id]
			local equipped=loadout.Equipped[def.Slot]==id
			local current=equipmentConfig.Items[loadout.Equipped[def.Slot]]
			local card=UI.panel(list,"Equipment_"..id,UDim2.new(),UDim2.new(1,-8,0,157),false)
			card.LayoutOrder=order
			rarityPresentation.Apply(card,def.Rarity,{Selected=equipped,Accent=rarityPresentation.WeaponColor(def.Rarity)})
			equipmentAssets.Icon(def.Icon,card,UDim2.fromOffset(3,4),UDim2.fromOffset(65,65))
			label(card,"Name",UDim2.fromOffset(68,4),UDim2.new(1,-76,0,34),def.Name,white,"heading",15)
			label(card,"State",UDim2.fromOffset(68,38),UDim2.new(1,-76,0,31),
				string.format("Tier %d · %s · %s\n%s",def.Tier,def.Rarity,equipped and "Equipped" or owned and "Owned" or "Unowned",def.BuyPrice and def.BuyPrice.." Cash" or "Unavailable for purchase"),amber,"mono",11)
			label(card,"Description",UDim2.fromOffset(9,70),UDim2.new(1,-18,0,29),def.Description,white,nil,11)
			label(card,"Stats",UDim2.fromOffset(9,97),UDim2.new(1,-18,0,15),equipmentStats(def,current),green,"mono",11)
			local function offer(operation,title,x,width)
				local control=button(card,operation,x,width,title,function()
					if pending or not loadout.CanManage then return end
					if operation=="Buy" and def.BuyPrice>=C.Marketplace.ConfirmCost and (not confirmation or confirmation.Key~=id or confirmation.Until<=os.clock()) then
						confirmation={Key=id,Until=os.clock()+5}
						feedback="Press Confirm within 5 seconds to spend "..def.BuyPrice.." Cash."
						render();return
					end
					send(operation,id,1)
				end)
				UI.state(control,loadout.CanManage and not pending,false)
			end
			local canSell=owned and not equipped and def.SellValue>0
			local at=UDim2.fromOffset(8,112)
			local width=UDim2.new(canSell and .5 or 1,-16,0,44)
			if not owned then
				if def.BuyPrice then offer("Buy",confirmation and confirmation.Key==id and "Confirm purchase" or "Buy",at,width) end
			elseif not equipped then
				offer("Equip","Equip",at,width)
			else
				offer("Unequip","Unequip",at,width)
			end
			if canSell then
				offer("Sell","Sell · "..def.SellValue.." Cash",UDim2.new(.5,0,0,112),UDim2.new(.5,-8,0,44))
			end
		end
	end
	render=function()
		if not window.Visible then return end
		resize();notice.Text=feedback;qty.Text=tostring(quantity);filter.Text=category.." ▾"
		UI.state(buy,not pending,not gearView and mode=="Buy")
		UI.state(sell,not pending,not gearView and mode=="Sell")
		UI.state(gearTab,not pending,gearView)
		UI.state(filter,not pending and not gearView,false)
		for _,control in ipairs({minus,plus,qty,max}) do control.Visible=not gearView end
		weaponShop.Visible=gearView and not pending
		action.Visible=not gearView or pending~=nil
		local market=data and data.Marketplace
		if not market then summary.Text="Loading marketplace…";return end
		summary.Text=string.format("%s Cash  ·  Backpack %d / %d  ·  %d free",tostring(data.ScavengerCash),data.Count,data.Capacity,market.Free)
		local oldPosition=list.CanvasPosition
		local focus=GS.SelectedObject and GS.SelectedObject.Parent==list and GS.SelectedObject.Name
		icons={}
		for _,v in ipairs(list:GetChildren()) do if v:IsA("GuiObject") then v:Destroy() end end
		if gearView and data.Equipment then
			renderEquipment(data.Equipment)
			list.CanvasPosition=oldPosition
			if feedback=="" then notice.Text=data.Equipment.CanManage and "Stat changes are relative to your equipped item." or "Manage gear in the safe area between deployments." end
			if pending then
				UI.state(action,true,false)
				action.Text=os.clock()-pending.At>=6 and "Check result" or "Waiting…"
			end
			return
		end
		local count=0;local refreshed
		for _,entry in ipairs(market.Entries) do
			local sources=mode=="Buy" and {"Backpack"} or {"Backpack","Stash"}
			for _,source in ipairs(sources) do
				local owned=source=="Stash" and entry.Stash or entry.Owned
				local show=mode=="Buy" and entry.BuyPrice~=nil or mode=="Sell" and owned>0 and (source=="Stash" or C.Marketplace.Catalog[entry.Id]~=nil)
				if show and (category=="All" or category==entry.Category) then
					count+=1;local def=C.Items[entry.Id];local key=entry.Id..":"..source
					local chosen=selected and selected.Key==key
					if chosen then refreshed={Key=key,Entry=entry,Source=source} end
					local card=button(list,"Item_"..entry.Id.."_"..source,UDim2.new(),UDim2.new(1,-8,0,chosen and 140 or 78),"",function()if not pending then selected={Key=key,Entry=entry,Source=source};quantity=1;confirmation=nil;feedback="Selected "..def.Name..". Review quantity and total.";render()end end)
					card.LayoutOrder=count
					UI.state(card,not pending,chosen)
					rarityPresentation.Apply(card,def.Rarity,{Selected=not not chosen,Disabled=pending~=nil})
					local icon,art=UI.artwork(card,"Icon",UDim2.fromOffset(8,9),UDim2.fromOffset(48,48),def,C.ItemPresentation.PlaceholderImage)
					if art and not art.IsLoaded then table.insert(icons,{Icon=icon,Artwork=art}) end
					UI.line(icon,"Category",UDim2.new(0,0,1,-2),UDim2.new(1,0,0,2),rarityPresentation.GetColor(def.Rarity))
					label(card,"Name",UDim2.fromOffset(64,3),UDim2.new(1,-72,0,29),def.Name,white,"heading")
					label(card,"Prices",UDim2.fromOffset(64,30),UDim2.new(1,-72,0,23),
						(mode=="Buy" and entry.BuyPrice or entry.SellPrice).." Cash"..(def.Rounds and " / full pack" or " / item"),amber,"mono",12)
					local stock=(mode=="Sell" and source or "Backpack").." · "..owned.." owned"
					if def.Rounds then stock=stock.." · "..(entry.Reserve or 0).." reserve / "..(entry.Loaded or 0).." loaded" end
					label(card,"Owned",UDim2.fromOffset(14,53),UDim2.new(1,-22,0,24),stock,color.Muted,"mono",11)
					if chosen then
						label(card,"Description",UDim2.fromOffset(12,79),UDim2.new(1,-24,0,57),def.Description,white,nil,13)
					end
					if card.Name==focus and not pending then GS.SelectedObject=card end
				end
			end
		end
		selected=refreshed
		if count==0 then label(list,"Empty",UDim2.new(),UDim2.new(1,-8,0,72),mode=="Sell" and "No eligible items in this category. Extract scavenged loot first; secured stash is also listed here." or "No supplies in this category.",amber) end
		list.CanvasPosition=oldPosition
		local can=selected and quantity<=maximum() and maximum()>0 and (mode=="Buy" and market.CanBuy or mode=="Sell" and market.CanSell)
		UI.state(action,pending~=nil or not not can,false)
		if can and not pending then action.BackgroundColor3=green;action.TextColor3=color.Background end
		action.Text=pending and (os.clock()-pending.At>=6 and "Check result" or "Waiting…") or (not selected and "Choose item" or (confirmation and confirmation.Until>os.clock() and "Confirm" or mode).." "..quantity.."\n"..total().." Cash")
		if selected and not pending and not can then notice.Text=mode=="Sell" and not market.CanSell and "Sell in the safe area after your round." or (maximum()==0 and (market.Free==0 and "Backpack full. Sell or use a supply to free space." or "Insufficient Cash or no eligible items.") or "Selected quantity exceeds funds, ownership, or backpack space.") end
		local owned=selected and (selected.Source=="Stash" and selected.Entry.Stash or selected.Entry.Owned) or 0
		max.Text=mode=="Buy" and "Buy\nMax" or (owned>C.Marketplace.MaxQuantity and "Sell\nMax" or "Sell\nAll")
	end
	net.Update.OnClientEvent:Connect(function(d)
		data=d;local market=d.Marketplace
		if market then sequence=math.max(sequence,market.Sequence) end
		local r=d.ActionResult and d.ActionResult.Market
		if pending and r and r.Sequence==pending.Request.Sequence then
			pending=nil;confirmation=nil;feedback=r.Message;notice.TextColor3=r.Ok and green or amber
			if r.Ok then UI.reveal(action,0) end
		end
		if d.ActionResult and d.ActionResult.OpenMarket then setVisible(true) end
		render()
	end)
	UIS.InputBegan:Connect(function(input,processed)
		if window.Visible and input.KeyCode==Enum.KeyCode.ButtonB then setVisible(false);return end
		if processed then return end
		if input.KeyCode==Enum.KeyCode.N and not pg:GetAttribute("ScavengerResultsOpen") then setVisible(not window.Visible)
		elseif input.KeyCode==Enum.KeyCode.Escape and window.Visible then setVisible(false) end
	end)
	pg:GetAttributeChangedSignal("ScavengerMarketRequested"):Connect(function()switchView(false,"Buy");setVisible(true)end)
	pg:GetAttributeChangedSignal("ScavengerLobbyReturnRound"):Connect(function()setVisible(false)end)
	pg:GetAttributeChangedSignal("ScavengerEquipmentRequested"):Connect(function()switchView(true);setVisible(true)end)
	pg:GetAttributeChangedSignal("ScavengerMapOpen"):Connect(function()if pg:GetAttribute("ScavengerMapOpen") then setVisible(false) end end)
	player:GetAttributeChangedSignal("SOOSpectating"):Connect(function()if player:GetAttribute("SOOSpectating") then setVisible(false) end end)
	gui:GetPropertyChangedSignal("Enabled"):Connect(function()if not gui.Enabled then setVisible(false) end end)
	local iconPollAt=0
	Run.RenderStepped:Connect(function()
		if window.Visible and #icons>0 and os.clock()>=iconPollAt then
			iconPollAt=os.clock()+.2
			for i=#icons,1,-1 do
				local entry=icons[i]
				if entry.Artwork.IsLoaded then entry.Icon.ImageTransparency=1;table.remove(icons,i) end
			end
		end
		toggle.Visible=player:GetAttribute("ScavengerStatus")~="Active" and not window.Visible and not blocked() and not pg:GetAttribute("ScavengerResultsOpen") and not pg:GetAttribute("ScavengerStagingVisible")
		if window.Visible then UIS.MouseBehavior=Enum.MouseBehavior.Default;UIS.MouseIconEnabled=true end
		if pending and not pending.TimedOut and os.clock()-pending.At>=6 then pending.TimedOut=true;render() end
		if confirmation and confirmation.Until<os.clock() then confirmation=nil;feedback="Confirmation expired. Review the total before purchasing.";render() end
	end)
	net.Action:FireServer("Sync")
end
return M
