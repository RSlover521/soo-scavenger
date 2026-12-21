-- Presentation only: snapshots acknowledge gameplay; controls can only skip/replay.
local M={}
function M.Start(options)
	local Players=game:GetService("Players");local UIS=game:GetService("UserInputService");local Run=game:GetService("RunService");local CAS=game:GetService("ContextActionService");local GS=game:GetService("GuiService")
	local player=Players.LocalPlayer;local pg=player:WaitForChild("PlayerGui");local gui=options.Gui
	local C=require(game:GetService("ReplicatedStorage").Scavenger.Config)
	local UI=require(game:GetService("ReplicatedStorage").Scavenger:WaitForChild("UI"))
	local Rarity=require(game:GetService("ReplicatedStorage").Scavenger:WaitForChild("RarityPresentation"))
	local color=UI.Color
	local white,green,amber,muted=color.Text,color.Accent,color.Warning,color.Muted
	local connections={};local data;local result;local dismissed;local previousStage;local completedUntil=0;local completionText=""
	local reviewing=false;local previousMouse,previousIcon,previousSelection;local renderedKey;local marketSequence=0;local objectiveStates={}
	local receiptCursor=false;local receiptMouse,receiptIcon,receiptSelection
	local function releaseReceiptCursor()
		if receiptCursor then UIS.MouseBehavior=receiptMouse or Enum.MouseBehavior.LockCenter;UIS.MouseIconEnabled=receiptIcon;GS.SelectedObject=receiptSelection;receiptCursor=false end
	end
	local function connect(signal,callback)table.insert(connections,signal:Connect(callback))end
	local function frame(name,parent)
		return UI.panel(parent,name,UDim2.new(),UDim2.new(),name=="ScavengerBasics")
	end
	local function label(parent,name,y,height,size,tint)
		local t=UI.label(parent,name,UDim2.fromOffset(12,y),UDim2.new(1,-24,0,height),"",tint or white,nil,size)
		t.TextYAlignment=Enum.TextYAlignment.Top
		return t
	end
	local function button(parent,name,text,callback)
		return UI.button(parent,name,UDim2.new(),UDim2.new(),text,callback)
	end
	local objective=UI.make("Frame",gui,"CurrentObjective",{
		AnchorPoint=Vector2.new(0,1),Visible=false,BackgroundColor3=color.Surface,BackgroundTransparency=.25,BorderSizePixel=0,
	})
	UI.line(objective,"Accent",UDim2.new(),UDim2.fromOffset(20,1),green)
	local heading=label(objective,"Heading",5,15,11,green);heading.Font=UI.font("mono")
	local primary=label(objective,"Primary",21,32,14);primary.Font=UI.font("heading")
	primary.TextTruncate=Enum.TextTruncate.AtEnd
	local optional=label(objective,"Optional",54,15,11,muted);optional.Font=UI.font("mono")
	local details=UI.scroll(objective,"Details",UDim2.fromOffset(12,75),UDim2.new(1,-24,1,-80));details.Visible=false
	UI.make("UIListLayout",details,"List",{Padding=UDim.new(0,6),SortOrder=Enum.SortOrder.LayoutOrder})
	local detail=UI.label(details,"Detail",UDim2.new(),UDim2.new(1,-8,0,0),"",white,"body",12)
	local milestones=UI.label(details,"Milestones",UDim2.new(),UDim2.new(1,-8,0,0),"",muted,"body",12)
	detail.AutomaticSize=Enum.AutomaticSize.Y
	milestones.AutomaticSize=Enum.AutomaticSize.Y;milestones.LayoutOrder=1
	local expanded=false
	local expand=button(objective,"Expand","")
	expand.Position=UDim2.new(1,-44,0,0);expand.Size=UDim2.fromOffset(44,44);expand.BackgroundTransparency=1
	local cue=UI.label(expand,"Cue",UDim2.fromOffset(0,4),UDim2.new(1,0,0,15),"+",green,"mono",12)
	cue.TextXAlignment=Enum.TextXAlignment.Center
	local helpToggle
	local help=frame("ScavengerBasics",gui);help.AnchorPoint=Vector2.new(.5,.5);help.Position=UDim2.fromScale(.5,.5);help.Visible=false;help.SelectionGroup=true
	local setReview,refresh,close
	local function setCursor(open)
		if open then
			previousMouse=UIS.MouseBehavior;previousIcon=UIS.MouseIconEnabled;previousSelection=GS.SelectedObject
			if tostring(UIS:GetLastInputType()):find("Gamepad") then GS.SelectedObject=close end
			CAS:BindActionAtPriority("SOOHelpBlockFire",function()return Enum.ContextActionResult.Sink end,false,3000,Enum.UserInputType.MouseButton1,Enum.UserInputType.MouseButton2,Enum.KeyCode.ButtonR2,Enum.KeyCode.ButtonL2)
		else
			CAS:UnbindAction("SOOHelpBlockFire")
			GS.SelectedObject=previousSelection
			UIS.MouseBehavior=previousMouse or Enum.MouseBehavior.LockCenter;if previousIcon~=nil then UIS.MouseIconEnabled=previousIcon end
		end
	end
	setReview=function(open)
		if reviewing==open then return end
		if open then releaseReceiptCursor() end
		reviewing=open;help.Visible=open;pg:SetAttribute("ScavengerHelpOpen",open);setCursor(open);renderedKey=nil
		if open then UI.reveal(help,UI.Alpha.Modal) end
	end
	helpToggle=button(gui,"ScavengerHelp","Help [F1]",function()setReview(not reviewing)end);helpToggle.Size=UDim2.fromOffset(88,44)
	local helpTitle=label(help,"Title",12,30,20,white);helpTitle.Text="STASH BASICS";helpTitle.Font=UI.font("display")
	close=button(help,"Close","×",function()setReview(false)end);close.Position=UDim2.new(1,-52,0,4);close.Size=UDim2.fromOffset(44,44);close.Modal=true
	local instructions=UI.scroll(help,"Instructions",UDim2.fromOffset(12,52),UDim2.new(1,-24,1,-116));instructions.AutomaticCanvasSize=Enum.AutomaticSize.None
	local basics=label(instructions,"Basics",0,456,14);basics.Position=UDim2.new();basics.Size=UDim2.new(1,-8,0,456)
	local skip=button(help,"Skip","Skip tutorial",function()options.Request("Skip");setReview(false)end);skip.Position=UDim2.new(0,12,1,-56);skip.Size=UDim2.new(.5,-18,0,44)
	local replay=button(help,"Replay","Replay tutorial",function()options.Request("Replay");setReview(false)end);replay.Position=UDim2.new(.5,6,1,-56);replay.Size=UDim2.new(.5,-18,0,44)
	local results=frame("ExtractionResults",gui);results.AnchorPoint=Vector2.new(0,1);results.Visible=false
	local resultsTitle=label(results,"Title",9,28,18,green);resultsTitle.Font=UI.font("heading")
	local payout=label(results,"CashEarned",39,35,26,amber);payout.Font=UI.font("mono")
	payout.TextScaled=true;payout.TextWrapped=false
	UI.make("UITextSizeConstraint",payout,"TypeLimit",{MinTextSize=12,MaxTextSize=26})
	local receipt=UI.scroll(results,"Receipt",UDim2.fromOffset(12,80),UDim2.new(1,-24,1,-173))
	local track=UI.line(results,"XPTrack",UDim2.fromOffset(12,74),UDim2.new(1,-24,0,3),color.Raised)
	local fill=UI.line(track,"Fill",UDim2.new(),UDim2.fromScale(0,1),green)
	local resultsBody=label(receipt,"Rewards",0,20,13)
	resultsBody.Position=UDim2.new();resultsBody.Size=UDim2.new(1,-8,0,20)
	resultsBody.AutomaticSize=Enum.AutomaticSize.Y
	local marketHint=label(results,"MarketHint",167,36,12,muted)
	local market=button(results,"Market","Open Market",function()
		if player:GetAttribute("SOOSpectating") or not data or data.Status=="Active" then return end
		dismissed=result and result.Id;results.Visible=false;pg:SetAttribute("ScavengerResultsOpen",false);releaseReceiptCursor();marketSequence+=1;options.OpenMarket(marketSequence)
	end);market.Position=UDim2.new(0,12,1,-52);market.Size=UDim2.new(1,-72,0,44)
	local resultsClose=button(results,"Dismiss","×",function()dismissed=result and result.Id end);resultsClose.Position=UDim2.new(1,-52,1,-52);resultsClose.Size=UDim2.fromOffset(44,44)
	resultsClose.Modal=true
	local lastReceipt
	local function renderReceipt()
		if result.Id~=lastReceipt then
			lastReceipt=result.Id
			receipt.CanvasPosition=Vector2.new(0,0)
		end
		resultsTitle.Text=result.Reason=="extract" and "EXTRACTION SUCCESSFUL" or "ROUND RESULT"
		payout.Text=tostring(result.CashEarned or 0).." CASH EARNED"
		resultsBody.Text="Loot value secured: "..tostring(result.LootValue or 0).." Cash\nLoot items secured: "..tostring(result.LootCount or 0).."\nPurchased items retained: "..tostring(result.ItemsRetained or 0)..((result.ObjectiveCash or 0)>0 and ("\nObjective reward: "..tostring(result.ObjectiveCash).." Cash") or "")..((result.StashValue or 0)>0 and ("\nIn stash: "..tostring(result.StashValue).." Cash value (cash limit). Sell later.") or "")
		resultsTitle.TextColor3=green
		payout.TextColor3=amber
		local xp=result.Experience
		track.Visible=xp~=nil and data.Progression~=nil
		if track.Visible then
			local title,progress,tint,fraction=Rarity.Rank(data.Progression)
			resultsTitle.Text=xp.Notification or (result.Reason=="extract" and "EXTRACTION SUCCESSFUL" or "EXTRACTION FAILED")
			resultsTitle.TextColor3=xp.Notification and tint or white
			payout.Text=title
			payout.TextColor3=tint
			fill.Size=UDim2.fromScale(fraction,1)
			fill.BackgroundColor3=tint
			local outcome=result.Reason=="extract" and ("EXTRACTED  ·  "..result.CashEarned.." CASH EARNED\n"..resultsBody.Text)
				or "EXTRACTION FAILED  ·  0 CASH EARNED"
			resultsBody.Text=progress.."\n\nMATCH EXPERIENCE\n"
				..string.format("Cash Earnings    +%d XP\nRegular Bots    +%d XP\nBoss Bots    +%d XP\nPlayer Eliminations    +%d XP\nTOTAL    +%d XP\n\n",xp.Cash,xp.Regular,xp.Boss,xp.Player,xp.Total)
				..outcome
		end
	end
	local function inputHint()
		local last=UIS:GetLastInputType()
		if tostring(last):find("Gamepad") then return "Approach a chest and hold X to search.","Open Map with Y or from the field menu." end
		if tostring(last):find("Touch") then return "Approach a chest and hold its on-screen search prompt.","Open Map from Menu." end
		return "Approach a chest and hold E to search.","Press M or select Map to find your destination."
	end
	local function blocked()
		return not gui.Enabled or pg:GetAttribute("ScavengerWeaponShopOpen") or pg:GetAttribute("ScavengerInventoryOpen") or pg:GetAttribute("ScavengerMapOpen") or pg:GetAttribute("ScavengerMarketOpen") or pg:GetAttribute("ScavengerMissionsOpen") or pg:GetAttribute("ScavengerBoardOpen")
	end
	local function resize()
		local v=gui.AbsoluteSize;if v.X<=0 or v.Y<=0 then return end
		local short=v.Y<420
		local narrow=v.X<500
		local dockTop=short or narrow
		local bottom=v.Y-72
		local bossVisible=pg:GetAttribute("ScavengerBossVisible")
		local toast=not expanded and pg:GetAttribute("ScavengerNoticeVisible")
		local top=dockTop and ((bossVisible and (v.X<650 and 126 or v.X<940 and 82) or 62)+(toast and (short and 46 or 58) or 0)) or 126
		local floor=short and v.Y-12 or v.Y-106
		local height=expanded and math.clamp(floor-top,72,228) or 72
		local width=math.min(256,narrow and v.X-178 or short and math.floor(v.X*.38) or v.X-106)
		objective.Position=UDim2.fromOffset(12,dockTop and top+height or floor)
		objective.Size=UDim2.fromOffset(width,height)
		details.Visible=expanded and height>=100
		local onKeyboard=not UIS.TouchEnabled and not tostring(UIS:GetLastInputType()):find("Gamepad")
		cue.Text=(expanded and "−" or "+")..(onKeyboard and " G" or "")
		local receiptLeft=short and v.X>=650 and 316 or 12
		results.Position=UDim2.fromOffset(receiptLeft,short and v.Y-12 or bottom)
		results.Size=UDim2.fromOffset(math.min(354,v.X-receiptLeft-12),math.min(462,v.Y-(short and 24 or 84)))
		marketHint.Position=UDim2.new(0,12,1,-89)
		helpToggle.Position=UDim2.new(0,v.X<400 and 120 or 168,1,-56);help.Size=UDim2.fromOffset(math.min(500,v.X-24),math.min(546,v.Y-16))
	end
	local lastHelpKey,lastHelpWidth
	refresh=function()
		local active=data and data.Phase=="Active" and data.Status=="Active";local spectating=player:GetAttribute("SOOSpectating")
		if reviewing and (blocked() or spectating) then setReview(false) end
		results.Visible=not blocked() and not reviewing and result~=nil and result.Id~=dismissed and not active
		helpToggle.Visible=not active and not blocked() and not spectating and not reviewing and not results.Visible and not pg:GetAttribute("ScavengerStagingVisible")
		if pg:GetAttribute("ScavengerResultsOpen")~=results.Visible then pg:SetAttribute("ScavengerResultsOpen",results.Visible) end
		objective.Visible=not not active and not spectating and not blocked() and not reviewing and not results.Visible
		local detailsOpen=objective.Visible and expanded
		if pg:GetAttribute("ScavengerObjectiveExpanded")~=detailsOpen then pg:SetAttribute("ScavengerObjectiveExpanded",detailsOpen) end
		local tutorial=data and data.Tutorial or {};local hint,mapHint=inputHint()
		helpToggle.Text=tostring(UIS:GetLastInputType()):find("Gamepad") and "Help [↑]" or tostring(UIS:GetLastInputType()):find("Touch") and "Help" or "Help [F1]"
		local key=tostring(data and data.Queued)..":"..tostring(tutorial.Stage)..":"..tostring(tutorial.Revision)..":"..tostring(data and data.Round)..":"..tostring(data and data.Status)..":"..tostring(data and data.CarriedLootValue)..":"..tostring(data and data.UnsecuredValue)..":"..tostring(spectating)..":"..tostring(UIS:GetLastInputType())..":"..tostring(math.floor(os.clock()<completedUntil and completedUntil or 0))
		if key~=renderedKey then
			renderedKey=key
			basics.Text="Explore the decommissioned Alderbank research facility, recover valuable items, and extract to secure your loot.\n\n1. SCAVENGE\n"..hint.." Select Take to add an item to your backpack. Each item shows its sell value.\n\n2. CHOOSE YOUR RISK\nYour backpack contains unsecured loot. Extract successfully to keep your earnings. The facility offers more valuable loot and greater risk. Extract now, or keep searching. You can focus on scavenging, but other players and hostile NPCs can still pose a threat.\n\n3. EXTRACT\n"..mapHint.." Follow your assigned green extraction marker. At your destination, use Begin extraction and stay in range until the countdown finishes. Your assignment is private. Extraction is mandatory: you have 10 minutes, and the countdown must finish before 00:00. Starting in time is not enough. Toxic gas eliminates anyone left anywhere on the map, including buildings, underground rooms and extraction points. Unsecured loot is lost; purchased supplies, loadout and secured stash stay protected.\n\n4. PREPARE\nSpend STASH Cash on ammunition and medical supplies in the Market between rounds. Purchased supplies retained after extraction are not sold for loot earnings."
			for _,entry in ipairs(data and data.Objectives or {}) do basics.Text=basics.Text.."\n\n"..(entry.Completed and "✓ " or "OPTIONAL: ")..entry.Text.." · "..tostring(entry.Progress).." / "..tostring(entry.Target)..((entry.RewardCash or 0)>0 and (" · "..tostring(entry.RewardCash).." Cash reward") or "") end
			heading.Text="OBJECTIVE";primary.Text="Search for loot containers."
			detail.Text="Collect valuables and secure them at your assigned exit before 00:00."
			if active then
				if data.ExtractUntil then
					primary.Text="Stay in the extraction zone.";detail.Text="Hold your position until extraction completes."
				elseif tutorial.Stage=="Find" and not tutorial.Skipped then
					primary.Text="Find and search a loot chest.";detail.Text=hint
				elseif tutorial.Stage=="Collect" then primary.Text="Collect an item from the chest.";detail.Text="Select Take beside an item to add it to your backpack."
				elseif tutorial.Stage=="Extract" then
					primary.Text="Reach your extraction point."
					detail.Text="Follow the green marker and finish before 00:00. "..mapHint
					if (data.CarriedLootValue or data.UnsecuredValue or 0)<=0 then primary.Text="Collect loot, then reach extraction." end
				elseif (data.CarriedLootValue or data.UnsecuredValue)>0 then primary.Text="Secure your loot at extraction." end
				local lines,complete={},0
				local objectives=data.Objectives or {}
				for _,entry in ipairs(objectives) do
					if entry.Completed then complete+=1 end
					table.insert(lines,string.format("%d/%d  %s",entry.Progress,entry.Target,entry.Text))
				end
				optional.Text=#objectives>0 and string.format("OPTIONAL  %d/%d",complete,#objectives) or ""
				local missions=data.Missions
				if missions and not missions.Hidden and not tutorial.Reviewing and (tutorial.Completed or tutorial.Skipped) then
					for _,entry in ipairs(missions.Entries or {}) do
						if entry.Id==missions.Tracked then
							table.insert(lines,string.format("Tracked: %s  %d/%d",entry.Name,entry.Progress,entry.Target))
							break
						end
					end
				end
				milestones.Text=table.concat(lines,"\n")
			end
			if os.clock()<completedUntil then heading.Text=completionText;heading.TextColor3=green end
			skip.Text="Skip tutorial"
			if tutorial.Completed then skip.Text="Tutorial complete" elseif tutorial.Skipped then skip.Text="Tutorial skipped" end
			skip.Active=not tutorial.Completed and not tutorial.Skipped;skip.AutoButtonColor=skip.Active;skip.TextTransparency=skip.Active and 0 or .5
		end
		if result then
			marketHint.Text=spectating and "Cash buys ammo and medical supplies. Market opens after spectating ends." or "Spend STASH Cash on ammunition and medical supplies for your next round."
			market.Active=not spectating;market.AutoButtonColor=market.Active;market.TextTransparency=market.Active and 0 or .5;market.Text=spectating and "Market after spectating" or UIS.TouchEnabled and "Open Market" or "Open Market [N]"
		end
		if reviewing then UIS.MouseBehavior=Enum.MouseBehavior.Default;UIS.MouseIconEnabled=true end
		local wantsCursor=results.Visible and not spectating
		if wantsCursor and not receiptCursor then
			receiptMouse=UIS.MouseBehavior;receiptIcon=UIS.MouseIconEnabled;receiptSelection=GS.SelectedObject
			if tostring(UIS:GetLastInputType()):find("Gamepad") then GS.SelectedObject=market end
		elseif receiptCursor and not wantsCursor then releaseReceiptCursor() end
		receiptCursor=wantsCursor
		if receiptCursor then UIS.MouseBehavior=Enum.MouseBehavior.Default;UIS.MouseIconEnabled=true end
		resize()
		if reviewing and (key~=lastHelpKey or help.Size.X.Offset~=lastHelpWidth) then
			lastHelpKey,lastHelpWidth=key,help.Size.X.Offset
			local width=math.max(1,help.Size.X.Offset-56)
			local height=game:GetService("TextService"):GetTextSize(basics.Text,basics.TextSize,basics.Font,Vector2.new(width,1000000)).Y+16
			basics.Size=UDim2.new(1,-8,0,height);instructions.CanvasSize=UDim2.fromOffset(0,height)
		end
	end
	local controller={}
	local function toggleDetails()
		if not data or data.Phase~="Active" or data.Status~="Active" or blocked() or reviewing or player:GetAttribute("SOOSpectating") then return end
		expanded=not expanded
		resize()
	end
	connect(expand.Activated,toggleDetails)
	connect(pg:GetAttributeChangedSignal("ScavengerObjectivesRequested"),toggleDetails)
	function controller.Open()
		if not blocked() and not player:GetAttribute("SOOSpectating") then setReview(true) end
	end
	function controller.Apply(d)
		local tutorial=d.Tutorial or {};local stage=tutorial.Stage
		if previousStage and stage~=previousStage and (stage=="Collect" or stage=="Extract" or stage=="Complete") then
			completedUntil=os.clock()+4;completionText=stage=="Collect" and "✓ CHEST SEARCHED" or stage=="Extract" and "✓ ITEM COLLECTED" or "✓ TUTORIAL COMPLETE"
		end
		previousStage=stage
		for _,entry in ipairs(d.Objectives or {}) do
			if entry.Completed and objectiveStates[entry.Id]==false then completedUntil=os.clock()+4;completionText="✓ OPTIONAL OBJECTIVE COMPLETE" end
			objectiveStates[entry.Id]=entry.Completed==true
		end
		if d.Phase=="Active" and d.Status=="Active" and (not data or data.Round~=d.Round or data.Status~="Active") then result=nil;dismissed=nil;expanded=false end
		result=d.Phase~="Intermission" and d.Results and d.Results.Round==d.Round and d.Results or nil
		data=d
		if result then renderReceipt() end
		renderedKey=nil;refresh()
	end
	connect(Run.RenderStepped,refresh)
	connect(pg:GetAttributeChangedSignal("ScavengerLobbyReturnRound"),function()setReview(false)end)
	connect(gui:GetPropertyChangedSignal("AbsoluteSize"),resize)
	connect(UIS.InputBegan,function(input,processed)
		if reviewing and (input.KeyCode==Enum.KeyCode.Escape or input.KeyCode==Enum.KeyCode.ButtonB) then setReview(false);return end
		if processed then return end
		if input.KeyCode==Enum.KeyCode.G then toggleDetails();return end
		if results.Visible and not player:GetAttribute("SOOSpectating") then
			if input.KeyCode==Enum.KeyCode.N then dismissed=result and result.Id;results.Visible=false;pg:SetAttribute("ScavengerResultsOpen",false);releaseReceiptCursor();options.OpenMarket();return
			elseif input.KeyCode==Enum.KeyCode.Escape or input.KeyCode==Enum.KeyCode.ButtonB then dismissed=result and result.Id;return end
		end
		if (input.KeyCode==Enum.KeyCode.F1 or input.KeyCode==Enum.KeyCode.DPadUp) and not blocked() and not player:GetAttribute("SOOSpectating") then setReview(not reviewing) end
	end)
	function controller.Destroy()
		if reviewing then setReview(false) end
		releaseReceiptCursor()
		for _,connection in ipairs(connections) do connection:Disconnect() end
		pg:SetAttribute("ScavengerHelpOpen",false);pg:SetAttribute("ScavengerResultsOpen",false);pg:SetAttribute("ScavengerObjectiveExpanded",false)
		objective:Destroy();help:Destroy();helpToggle:Destroy();results:Destroy()
	end
	refresh();return controller
end
return M
