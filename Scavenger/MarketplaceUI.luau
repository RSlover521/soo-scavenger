-- Uses the existing Scavenger Action/Update contract and item definitions.
local M={}
function M.Start()
	local RS=game:GetService("ReplicatedStorage");local Players=game:GetService("Players")
	local UIS=game:GetService("UserInputService");local Run=game:GetService("RunService")
	local player=Players.LocalPlayer;local pg=player:WaitForChild("PlayerGui");local net=RS.Scavenger
	local C=require(net.Config);local data,selected,pending,confirmation;local icons={}
	local rarityPresentation=require(net:WaitForChild("RarityPresentation"))
	local mode="Buy";local category="All";local quantity=1;local sequence=0;local feedback="Choose a supply. Each pack or medical item uses one slot."
	local green=Color3.fromRGB(124,231,175);local amber=Color3.fromRGB(255,196,94);local white=Color3.fromRGB(236,240,224)
	local gui=Instance.new("ScreenGui");gui.Name="ScavengerMarketplace";gui.ResetOnSpawn=false;gui.DisplayOrder=25;gui.Parent=pg
	local window=Instance.new("Frame");window.Name="Market";window.AnchorPoint=Vector2.new(0.5,0.5);window.Position=UDim2.fromScale(0.5,0.5);window.BackgroundColor3=Color3.fromRGB(20,29,32);window.BorderSizePixel=0;window.Visible=false;window.Parent=gui
	local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,8);corner.Parent=window
	local function label(parent,name,pos,size,value,color)
		local v=Instance.new("TextLabel");v.Name=name;v.Position=pos;v.Size=size;v.Text=value;v.TextWrapped=true;v.Font=Enum.Font.GothamMedium;v.TextSize=14;v.TextColor3=color or white;v.TextXAlignment=Enum.TextXAlignment.Left;v.BackgroundTransparency=1;v.Parent=parent;return v
	end
	local function button(parent,name,pos,size,value,fn)
		local v=Instance.new("TextButton");v.Name=name;v.Position=pos;v.Size=size;v.Text=value;v.TextWrapped=true;v.Font=Enum.Font.GothamBold;v.TextSize=14;v.TextColor3=white;v.BackgroundColor3=Color3.fromRGB(43,64,63);v.BorderSizePixel=0;v.Parent=parent;v.Activated:Connect(fn);return v
	end
	local title=label(window,"Title",UDim2.fromOffset(12,6),UDim2.new(1,-68,0,30),"SUPPLY MARKET",green)
	local summary=label(window,"Summary",UDim2.fromOffset(12,40),UDim2.new(1,-24,0,42),"Connecting…",amber)
	local render,setVisible
	local close=button(window,"Close",UDim2.new(1,-52,0,0),UDim2.fromOffset(44,44),"×",function()setVisible(false)end);close.Modal=true
	local buy=button(window,"BuyTab",UDim2.fromOffset(12,86),UDim2.new(1/3,-12,0,44),"Buy",function()if pending then return end;mode="Buy";selected=nil;quantity=1;confirmation=nil;render()end)
	local sell=button(window,"SellTab",UDim2.new(1/3,4,0,86),UDim2.new(1/3,-12,0,44),"Sell",function()if pending then return end;mode="Sell";selected=nil;quantity=1;confirmation=nil;render()end)
	local filter=button(window,"Category",UDim2.new(2/3,0,0,86),UDim2.new(1/3,-12,0,44),"All ▾",function()
		if pending then return end
		local nextCategory={All="Ammo",Ammo="Medical",Medical="Salvage",Salvage="All"};category=nextCategory[category];selected=nil;quantity=1;confirmation=nil;render()
	end)
	local list=Instance.new("ScrollingFrame");list.Name="Items";list.Position=UDim2.fromOffset(12,138);list.Size=UDim2.new(1,-24,1,-240);list.BackgroundTransparency=1;list.BorderSizePixel=0;list.ScrollBarThickness=5;list.AutomaticCanvasSize=Enum.AutomaticSize.Y;list.CanvasSize=UDim2.new();list.Parent=window
	local layout=Instance.new("UIListLayout");layout.Padding=UDim.new(0,6);layout.SortOrder=Enum.SortOrder.LayoutOrder;layout.Parent=list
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
	local function transact()
		if pending then
			if os.clock()-pending.At>=6 then pending.At=os.clock();pending.TimedOut=nil;net.Action:FireServer("Market",pending.Request);feedback="Checking the same transaction…";render() end
			return
		end
		if not selected or quantity>maximum() or maximum()==0 then return end
		if mode=="Buy" and total()>=C.Marketplace.ConfirmCost then
			local key=selected.Key..":"..quantity..":"..total()
			if not confirmation or confirmation.Key~=key or confirmation.Until<os.clock() then confirmation={Key=key,Until=os.clock()+5};feedback="Large purchase: press Confirm within 5 seconds.";render();return end
		end
		sequence+=1
		local request={Token=data.Marketplace.Token,Sequence=sequence,Mode=mode,Id=selected.Entry.Id,Quantity=quantity,Source=selected.Source}
		pending={Request=request,At=os.clock()};confirmation=nil;feedback="Waiting for the server…";render();net.Action:FireServer("Market",request)
	end
	action=button(window,"Transact",UDim2.new(0,192,1,-94),UDim2.new(1,-204,0,44),"Choose item",transact)
	local notice=label(window,"Feedback",UDim2.new(0,12,1,-44),UDim2.new(1,-24,0,40),feedback,amber);notice.TextSize=12
	local previousMouse,previousIcon;local hidden={}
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
			previousMouse=UIS.MouseBehavior;previousIcon=UIS.MouseIconEnabled
			net.Action:FireServer("Sync");render()
		else
			for v in pairs(hidden) do if v.Parent then v.Enabled=true end end;table.clear(hidden)
			UIS.MouseBehavior=previousMouse or Enum.MouseBehavior.LockCenter;UIS.MouseIconEnabled=previousIcon or false
		end
	end
	local toggle=button(gui,"MarketToggle",UDim2.new(0,12,1,-56),UDim2.fromOffset(148,44),"Market [N]",function()setVisible(not window.Visible)end)
	local function resize()
		local v=gui.AbsoluteSize;if v.X<=0 or v.Y<=0 then return end
		toggle.Size=UDim2.fromOffset(v.X<400 and 100 or 148,44)
		local compact=v.Y<440
		window.Size=UDim2.fromOffset(math.min(600,v.X-16),math.min(620,v.Y-12))
		title.Visible=not compact;summary.Position=UDim2.fromOffset(12,compact and 2 or 40);summary.Size=UDim2.new(1,compact and -72 or -24,0,compact and 44 or 42)
		for _,b in ipairs({buy,sell,filter}) do b.Position=UDim2.new(b.Position.X.Scale,b.Position.X.Offset,0,compact and 48 or 86) end
		list.Position=UDim2.fromOffset(12,compact and 94 or 138);list.Size=UDim2.new(1,-24,1,compact and -196 or -240)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize);resize()
	render=function()
		if not window.Visible then return end
		resize();notice.Text=feedback;qty.Text=tostring(quantity);filter.Text=category.." ▾"
		buy.BackgroundColor3=mode=="Buy" and Color3.fromRGB(55,94,75) or Color3.fromRGB(43,64,63)
		sell.BackgroundColor3=mode=="Sell" and Color3.fromRGB(55,94,75) or Color3.fromRGB(43,64,63)
		local market=data and data.Marketplace
		if not market then summary.Text="Loading marketplace…";return end
		summary.Text=string.format("%s Cash  ·  Backpack %d / %d  ·  %d free",tostring(data.ScavengerCash),data.Count,data.Capacity,market.Free)
		local oldPosition=list.CanvasPosition
		icons={}
		for _,v in ipairs(list:GetChildren()) do if v:IsA("GuiObject") then v:Destroy() end end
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
					local card=button(list,"Item_"..entry.Id.."_"..source,UDim2.new(),UDim2.new(1,-8,0,172),"",function()if not pending then selected={Key=key,Entry=entry,Source=source};quantity=1;confirmation=nil;feedback="Selected "..def.Name..". Review quantity and total.";render()end end)
					card.LayoutOrder=count;card.Active=not pending
					rarityPresentation.Apply(card,def.Rarity,{Selected=not not chosen,Disabled=pending~=nil})
					local icon=Instance.new("ImageLabel");icon.Name="Icon";icon.Position=UDim2.fromOffset(8,8);icon.Size=UDim2.fromOffset(44,44);icon.BackgroundTransparency=1;icon.ScaleType=Enum.ScaleType.Fit;icon.Image=C.ItemPresentation.PlaceholderImage;icon.Parent=card
					if type(def.Image)=="string" and def.Image:match("^rbxassetid://[1-9]%d*$") then
						local art=Instance.new("ImageLabel");art.Name="Artwork";art.Size=UDim2.fromScale(1,1);art.BackgroundTransparency=1;art.ScaleType=Enum.ScaleType.Fit;art.Image=def.Image;art.Parent=icon
						icon.ImageTransparency=art.IsLoaded and 1 or 0;table.insert(icons,{Icon=icon,Artwork=art})
					end
					label(card,"Name",UDim2.fromOffset(60,6),UDim2.new(1,-68,0,40),def.Name,white)
					label(card,"Prices",UDim2.fromOffset(8,50),UDim2.new(1,-16,0,38),(entry.BuyPrice and "Buy "..entry.BuyPrice.."  ·  " or "").."Sell "..entry.SellPrice.." Cash"..(def.Rounds and " / full pack" or " / item"),amber)
					label(card,"Description",UDim2.fromOffset(8,88),UDim2.new(1,-16,0,42),def.Description,white).TextSize=12
					label(card,"Owned",UDim2.fromOffset(8,132),UDim2.new(1,-16,0,36),(mode=="Sell" and source.." · " or "Backpack · ")..owned.." owned · "..(def.Rounds and (entry.Reserve or 0).." reserve / "..(entry.Loaded or 0).." loaded" or "1 item / slot"),green).TextSize=12
				end
			end
		end
		selected=refreshed
		if count==0 then label(list,"Empty",UDim2.new(),UDim2.new(1,-8,0,72),mode=="Sell" and "No eligible items in this category. Extract scavenged loot first; secured stash is also listed here." or "No supplies in this category.",amber) end
		list.CanvasPosition=oldPosition
		local can=selected and quantity<=maximum() and maximum()>0 and (mode=="Buy" and market.CanBuy or mode=="Sell" and market.CanSell)
		action.Active=pending~=nil or not not can;action.AutoButtonColor=action.Active;action.TextTransparency=action.Active and 0 or 0.5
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
			if r.Ok then action.BackgroundColor3=Color3.fromRGB(55,112,78);task.delay(.35,function()action.BackgroundColor3=Color3.fromRGB(43,64,63)end) end
		end
		if d.ActionResult and d.ActionResult.OpenMarket then setVisible(true) end
		render()
	end)
	UIS.InputBegan:Connect(function(input,processed)
		if processed then return end
		if input.KeyCode==Enum.KeyCode.N and not pg:GetAttribute("ScavengerResultsOpen") then setVisible(not window.Visible)
		elseif input.KeyCode==Enum.KeyCode.Escape and window.Visible then setVisible(false) end
	end)
	pg:GetAttributeChangedSignal("ScavengerMarketRequested"):Connect(function()setVisible(true)end)
	pg:GetAttributeChangedSignal("ScavengerMapOpen"):Connect(function()if pg:GetAttribute("ScavengerMapOpen") then setVisible(false) end end)
	player:GetAttributeChangedSignal("SOOSpectating"):Connect(function()if player:GetAttribute("SOOSpectating") then setVisible(false) end end)
	gui:GetPropertyChangedSignal("Enabled"):Connect(function()if not gui.Enabled then setVisible(false) end end)
	Run.RenderStepped:Connect(function()
		for _,entry in ipairs(icons) do entry.Icon.ImageTransparency=entry.Artwork.IsLoaded and 1 or 0 end
		toggle.Visible=not window.Visible and not blocked() and not pg:GetAttribute("ScavengerResultsOpen")
		if window.Visible then UIS.MouseBehavior=Enum.MouseBehavior.Default;UIS.MouseIconEnabled=true end
		if pending and not pending.TimedOut and os.clock()-pending.At>=6 then pending.TimedOut=true;render() end
		if confirmation and confirmation.Until<os.clock() then confirmation=nil;feedback="Confirmation expired. Review the total before purchasing.";render() end
	end)
	net.Action:FireServer("Sync")
end
return M
