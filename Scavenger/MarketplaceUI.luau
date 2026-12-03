-- Uses the existing Scavenger Action/Update contract and item definitions.
local M={}
function M.Start()
	local RS=game:GetService("ReplicatedStorage");local Players=game:GetService("Players")
	local UIS=game:GetService("UserInputService");local Run=game:GetService("RunService");local GS=game:GetService("GuiService")
	local player=Players.LocalPlayer;local pg=player:WaitForChild("PlayerGui");local net=RS.Scavenger
	local C=require(net.Config);local data,selected,pending,confirmation;local icons={}
	local rarityPresentation=require(net:WaitForChild("RarityPresentation"))
	local presentation=require(net:WaitForChild("MarketPresentation"))
	local theme=require(net:WaitForChild("LobbyUI")).Theme
	local mode="Buy";local category="All";local sortMode="Name";local quantity=1;local sequence=0;local feedback="Select an item to review its price."
	local toolsOpen=false
	local green,amber,white=theme.Accent,theme.Warning,theme.Text
	local gui=Instance.new("ScreenGui");gui.Name="ScavengerMarketplace";gui.ResetOnSpawn=false;gui.DisplayOrder=25;gui.Parent=pg
	local window=Instance.new("Frame");window.Name="Market";window.AnchorPoint=Vector2.new(0.5,0.5);window.Position=UDim2.fromScale(0.5,0.5);window.BackgroundColor3=theme.Surface;window.BorderSizePixel=0;window.Visible=false;window.Parent=gui
	local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,8);corner.Parent=window
	local function label(parent,name,pos,size,value,color)
		local v=Instance.new("TextLabel");v.Name=name;v.Position=pos;v.Size=size;v.Text=value;v.TextWrapped=true;v.Font=Enum.Font.GothamMedium;v.TextSize=14;v.TextColor3=color or white;v.TextXAlignment=Enum.TextXAlignment.Left;v.BackgroundTransparency=1;v.Parent=parent;return v
	end
	local function button(parent,name,pos,size,value,fn)
		local v=Instance.new("TextButton");v.Name=name;v.Position=pos;v.Size=size;v.Text=value;v.TextWrapped=true;v.Font=Enum.Font.GothamBold;v.TextSize=14;v.TextColor3=white;v.BackgroundColor3=theme.Raised;v.BorderSizePixel=0;v.Parent=parent;v.Activated:Connect(fn);return v
	end
	local title=label(window,"Title",UDim2.fromOffset(12,6),UDim2.new(1,-68,0,30),"NPC SUPPLY TRADER",green)
	local summary=label(window,"Summary",UDim2.fromOffset(12,40),UDim2.new(1,-24,0,42),"Connecting…",amber)
	local render,setVisible
	local close=button(window,"Close",UDim2.new(1,-52,0,0),UDim2.fromOffset(44,44),"×",function()setVisible(false)end);close.Modal=true
	local buy=button(window,"BuyTab",UDim2.fromOffset(12,86),UDim2.new(1/3,-12,0,44),"Buy",function()if pending then return end;mode="Buy";selected=nil;quantity=1;confirmation=nil;render()end)
	local sell=button(window,"SellTab",UDim2.new(1/3,4,0,86),UDim2.new(1/3,-12,0,44),"Sell",function()if pending then return end;mode="Sell";selected=nil;quantity=1;confirmation=nil;render()end)
	local filter=button(window,"Category",UDim2.new(2/3,0,0,86),UDim2.new(1/3,-12,0,44),"All items",function()
		if pending then return end
		local nextCategory={All="Ammo",Ammo="Medical",Medical="Salvage",Salvage="All"};category=nextCategory[category];selected=nil;quantity=1;confirmation=nil;render()
	end)
	local search=Instance.new("TextBox");search.Name="Search";search.PlaceholderText="Search items";search.Text="";search.ClearTextOnFocus=false
	search.BackgroundColor3=theme.Raised;search.BorderSizePixel=0;search.TextColor3=white;search.PlaceholderColor3=theme.Muted;search.TextSize=14;search.Font=theme.Font;search.Parent=window
	search:GetPropertyChangedSignal("Text"):Connect(function()if render then render() end end)
	local sort=button(window,"Sort",UDim2.new(),UDim2.fromOffset(88,44),"By name",function()
		if pending then return end
		sortMode=sortMode=="Name" and "Price" or "Name";render()
	end)
	local toolsButton=button(window,"SearchTools",UDim2.new(),UDim2.new(),"Search & sort",function()
		toolsOpen=not toolsOpen;render()
		if not toolsOpen then search:ReleaseFocus() end
	end)
	local list=Instance.new("ScrollingFrame");list.Name="Items";list.Position=UDim2.fromOffset(12,138);list.Size=UDim2.new(1,-24,1,-240);list.BackgroundTransparency=1;list.BorderSizePixel=0;list.ScrollBarThickness=5;list.AutomaticCanvasSize=Enum.AutomaticSize.Y;list.CanvasSize=UDim2.new();list.Parent=window
	local layoutItems=presentation.ItemLayout(list)
	local function adjust(n)if not pending then quantity=math.clamp(quantity+n,1,C.Marketplace.MaxQuantity);confirmation=nil;render()end end
	local minus=button(window,"Minus",UDim2.new(0,12,1,-94),UDim2.fromOffset(44,44),"−",function()adjust(-1)end)
	local qty=label(window,"Quantity",UDim2.new(0,56,1,-94),UDim2.fromOffset(28,44),"1");qty.TextXAlignment=Enum.TextXAlignment.Center
	local plus=button(window,"Plus",UDim2.new(0,84,1,-94),UDim2.fromOffset(44,44),"+",function()adjust(1)end)
	local function maximum()
		return presentation.Limit(selected,mode,C.Marketplace.MaxQuantity)
	end
	local max=button(window,"Max",UDim2.new(0,132,1,-94),UDim2.fromOffset(52,44),"Max",function()if not pending then quantity=math.max(1,maximum());confirmation=nil;render()end end)
	local function total()
		return presentation.Total(selected,mode,quantity)
	end
	local action,cancelQuote
	local function permitted()
		local market=data and data.Marketplace
		return market and (mode=="Buy" and market.CanBuy or mode=="Sell" and market.CanSell)
	end
	local function transact()
		if not window.Visible then return end
		if pending then
			if os.clock()-pending.At>=6 then pending.At=os.clock();pending.TimedOut=nil;net.Action:FireServer("Market",pending.Request);feedback="Checking the same transaction…";render() end
			return
		end
		if not permitted() or not selected or quantity>maximum() or maximum()==0 then return end
		if mode=="Sell" or total()>=C.Marketplace.ConfirmCost then
			local quote=presentation.Quote(selected,mode,quantity)
			if not confirmation or not presentation.SameQuote(confirmation,quote) or confirmation.Until<os.clock() then
				confirmation=quote;confirmation.Until=os.clock()+12
				feedback=string.format("%s %d × %s %s %s for %d Cash.",mode,quantity,quote.Name,mode=="Sell" and "from" or "to",quote.Source,quote.Total)
				render();return
			end
		end
		sequence+=1
		local request={Token=data.Marketplace.Token,Sequence=sequence,Mode=mode,Id=selected.Entry.Id,Quantity=quantity,Source=selected.Source}
		pending={Request=request,At=os.clock()};confirmation=nil;feedback="Waiting for the server…";render();net.Action:FireServer("Market",request)
	end
	action=button(window,"Transact",UDim2.new(0,192,1,-94),UDim2.new(1,-204,0,44),"Choose item",transact)
	cancelQuote=button(window,"CancelQuote",UDim2.new(0,12,1,-94),UDim2.fromOffset(172,44),"Cancel review",function()
		confirmation=nil;feedback="Review canceled. Select a quantity to continue.";render()
	end)
	cancelQuote.Visible=false
	local notice=label(window,"Feedback",UDim2.new(0,12,1,-44),UDim2.new(1,-24,0,40),feedback,amber);notice.TextSize=12
	local previousMouse,previousIcon,previousSelection;local hidden={}
	local function blocked()
		return not gui.Enabled or player:GetAttribute("SOOSpectating") or pg:GetAttribute("ScavengerLobbyOpen") or pg:GetAttribute("ScavengerWeaponShopOpen") or pg:GetAttribute("ScavengerInventoryOpen")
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
			if UIS:GetLastInputType().Name:match("^Gamepad") then GS.SelectedObject=close end
			net.Action:FireServer("Sync");render()
		else
			for v in pairs(hidden) do if v.Parent then v.Enabled=true end end;table.clear(hidden)
			UIS.MouseBehavior=previousMouse or Enum.MouseBehavior.LockCenter;UIS.MouseIconEnabled=previousIcon or false
			if GS.SelectedObject and GS.SelectedObject:IsDescendantOf(window) then GS.SelectedObject=previousSelection and previousSelection.Parent and previousSelection or nil end
			confirmation=nil
		end
	end
	local toggle=button(gui,"MarketToggle",UDim2.new(0,12,1,-56),UDim2.fromOffset(148,44),"Market [N]",function()setVisible(not window.Visible)end)
	local function resize()
		local v=gui.AbsoluteSize;if v.X<=0 or v.Y<=0 then return end
		toggle.Size=UDim2.fromOffset(v.X<400 and 100 or 148,44)
		local compact=v.Y<440
		local short=v.Y<310
		local width=math.min(680,v.X-16)
		window.Size=UDim2.fromOffset(width,math.min(620,v.Y-12))
		layoutItems(width>=600 and not short and 2 or 1)
		title.Visible=not compact;summary.Position=UDim2.fromOffset(12,compact and 2 or 40);summary.Size=UDim2.new(1,compact and -72 or -24,0,compact and 44 or 42)
		local fraction=short and 0.25 or 1/3
		for index,b in ipairs({buy,sell,filter,toolsButton}) do
			b.Position=UDim2.new(fraction*(index-1),12,0,compact and 48 or 86)
			b.Size=UDim2.new(fraction,-15,0,44)
		end
		local searchY=short and 2 or compact and 96 or 134
		toolsButton.Visible=short
		toolsButton.Text=toolsOpen and "Done" or search.Text~="" and "Search active" or "Search & sort"
		summary.Visible=not (short and toolsOpen)
		search.Visible=not short or toolsOpen;sort.Visible=search.Visible
		search.Position=UDim2.fromOffset(12,searchY);search.Size=UDim2.new(1,short and -160 or -116,0,44)
		sort.Position=UDim2.new(1,short and -144 or -100,0,searchY)
		local listTop=short and 94 or searchY+49
		list.Position=UDim2.fromOffset(12,listTop);list.Size=UDim2.new(1,-24,1,-listTop-98)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize);resize()
	render=function()
		if not window.Visible then return end
		resize();notice.Text=feedback;qty.Text=tostring(quantity);filter.Text=category=="All" and "All items" or category
		buy.BackgroundColor3=mode=="Buy" and theme.Active or theme.Raised
		sell.BackgroundColor3=mode=="Sell" and theme.Active or theme.Raised
		sort.Text=sortMode=="Name" and "By name" or "By price"
		search.TextEditable=not pending
		local market=data and data.Marketplace
		if not market then summary.Text="Loading marketplace…";return end
		summary.Text=string.format("%s Cash  ·  Backpack %d / %d  ·  %d free",tostring(data.ScavengerCash),data.Count,data.Capacity,market.Free)
		local oldPosition=list.CanvasPosition
		local focused=GS.SelectedObject
		local previousFocus=focused and focused.Parent==list and focused.Name
		icons={}
		for _,v in ipairs(list:GetChildren()) do if v:IsA("GuiObject") then v:Destroy() end end
		local rows = presentation.Rows(market.Entries, C.Items, C.Marketplace.Catalog, mode, category, string.lower(search.Text), sortMode)
		local refreshed
		for index, row in ipairs(rows) do
			local chosen = selected and selected.Key == row.Key
			if chosen then refreshed = row end
			presentation.ItemCard({
				Parent = list, Row = row, Definition = C.Items[row.Entry.Id], Order = index,
				Button = button, Label = label, Rarity = rarityPresentation, PriceColor = amber,
				Placeholder = C.ItemPresentation.PlaceholderImage, Chosen = not not chosen,
				Pending = pending ~= nil, Mode = mode,
				AddIcon = function(icon, artwork) table.insert(icons, {Icon = icon, Artwork = artwork}) end,
				Select = function()
					if pending or not window.Visible then return end
					selected = row;quantity = 1;confirmation = nil
					feedback = "Selected " .. row.Name .. ". Review quantity and total."
					render()
				end,
			})
		end
		selected = refreshed
		if #rows == 0 then
			local message = search.Text ~= "" and "No items match your search." or mode == "Sell" and "No eligible items in this category." or "No supplies in this category."
			label(list, "Empty", UDim2.new(), UDim2.new(1, -8, 0, 72), message, amber)
		end
		if confirmation and not presentation.SameQuote(confirmation, presentation.Quote(selected, mode, quantity)) then
			confirmation = nil
			feedback = "Price or inventory changed. Review the updated selection."
			notice.Text = feedback
		end
		cancelQuote.Visible = confirmation ~= nil
		for _, item in ipairs({minus,qty,plus,max}) do item.Visible = not cancelQuote.Visible end
		list.CanvasPosition=oldPosition
		local can=selected and quantity<=maximum() and maximum()>0 and permitted()
		action.Active=pending~=nil or not not can;action.Selectable=action.Active;action.AutoButtonColor=action.Active;action.TextTransparency=action.Active and 0 or 0.5
		if previousFocus then
			local replacement=list:FindFirstChild(previousFocus)
			GS.SelectedObject=replacement and replacement.Selectable and replacement or (action.Selectable and action or close)
		end
		action.Text=pending and (os.clock()-pending.At>=6 and "Check result" or "Waiting…") or (not selected and "Choose item" or (confirmation and confirmation.Until>os.clock() and "Confirm" or mode).." "..quantity.."\n"..total().." Cash")
		if selected and not pending and not can then notice.Text=mode=="Sell" and not market.CanSell and "Sell in the safe area after your round." or (maximum()==0 and (market.Free==0 and "Backpack full. Sell or use a supply to free space." or "Insufficient Cash or no eligible items.") or "Selected quantity exceeds funds, ownership, or backpack space.") end
		local owned=selected and selected.Owned or 0
		max.Text=mode=="Buy" and "Buy\nMax" or (owned>C.Marketplace.MaxQuantity and "Sell\nMax" or "Sell\nAll")
	end
	net.Update.OnClientEvent:Connect(function(d)
		data=d;local market=d.Marketplace
		if market then sequence=math.max(sequence,market.Sequence) end
		local r=d.ActionResult and d.ActionResult.Market
		if pending and r and r.Sequence==pending.Request.Sequence then
			pending=nil;confirmation=nil;feedback=r.Message;notice.TextColor3=r.Ok and green or amber
			if r.Ok then action.BackgroundColor3=theme.Active;task.delay(.35,function()action.BackgroundColor3=theme.Raised end) end
		end
		if d.ActionResult and d.ActionResult.OpenMarket then setVisible(true) end
		render()
	end)
	UIS.InputBegan:Connect(function(input,processed)
		if input.KeyCode==Enum.KeyCode.ButtonB and window.Visible then
			if confirmation then confirmation=nil;feedback="Review canceled.";render() else setVisible(false) end
			return
		end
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
		if confirmation and confirmation.Until<os.clock() then confirmation=nil;feedback="Confirmation expired. Review the total again.";render() end
	end)
	net.Action:FireServer("Sync")
	return {
		Open=function(tab)
			if blocked() then return false end
			if not pending and tab then
				mode=tab;category="All";selected=nil;quantity=1;confirmation=nil;search.Text=""
				feedback="Select an item to review its price."
			end
			setVisible(true)
			render()
			return window.Visible
		end,
	}
end
return M
