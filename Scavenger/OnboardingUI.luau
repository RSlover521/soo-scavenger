-- Presentation only: snapshots acknowledge gameplay; controls can only skip/replay.
local M={}
function M.Start(options)
	local Players=game:GetService("Players");local UIS=game:GetService("UserInputService");local Run=game:GetService("RunService");local CAS=game:GetService("ContextActionService");local GS=game:GetService("GuiService")
	local player=Players.LocalPlayer;local pg=player:WaitForChild("PlayerGui");local gui=options.Gui
	local C=require(game:GetService("ReplicatedStorage").Scavenger.Config)
	local white=Color3.fromRGB(236,240,224);local green=Color3.fromRGB(124,231,175);local amber=Color3.fromRGB(255,196,94)
	local muted=Color3.fromRGB(153,174,177);local bg=Color3.fromRGB(20,29,32)
	local connections={};local data;local result;local dismissed;local previousStage;local completedUntil=0;local completionText=""
	local reviewing=false;local previousMouse,previousIcon,previousSelection;local renderedKey;local marketSequence=0;local objectiveStates={}
	local receiptCursor=false;local receiptMouse,receiptIcon
	local function releaseReceiptCursor()
		if receiptCursor then UIS.MouseBehavior=receiptMouse or Enum.MouseBehavior.LockCenter;UIS.MouseIconEnabled=receiptIcon;receiptCursor=false end
	end
	local function connect(signal,callback)table.insert(connections,signal:Connect(callback))end
	local function frame(name,parent)
		local f=Instance.new("Frame");f.Name=name;f.BackgroundColor3=bg;f.BackgroundTransparency=.08;f.BorderSizePixel=0;f.Parent=parent
		local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,8);corner.Parent=f;return f
	end
	local function label(parent,name,y,height,size,color)
		local t=Instance.new("TextLabel");t.Name=name;t.Position=UDim2.fromOffset(12,y);t.Size=UDim2.new(1,-24,0,height)
		t.BackgroundTransparency=1;t.Text="";t.TextColor3=color or white;t.Font=Enum.Font.GothamMedium;t.TextSize=size
		t.TextWrapped=true;t.TextXAlignment=Enum.TextXAlignment.Left;t.TextYAlignment=Enum.TextYAlignment.Top;t.Parent=parent;return t
	end
	local function button(parent,name,text,callback)
		local b=Instance.new("TextButton");b.Name=name;b.Text=text;b.TextColor3=white;b.Font=Enum.Font.GothamBold;b.TextSize=13
		b.BackgroundColor3=Color3.fromRGB(43,64,63);b.BorderSizePixel=0;b.TextWrapped=true;b.Selectable=true;b.Parent=parent;b.Activated:Connect(callback)
		local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,6);corner.Parent=b;return b
	end
	local objective=frame("CurrentObjective",gui);objective.AnchorPoint=Vector2.new(0,1);objective.Visible=false
	local heading=label(objective,"Heading",8,18,12,green);heading.Font=Enum.Font.GothamBold
	local primary=label(objective,"Primary",28,40,16);primary.Font=Enum.Font.GothamBold
	local detail=label(objective,"Detail",70,80,12)
	local optional=label(objective,"Optional",154,36,12,muted)
	local helpToggle
	local help=frame("ScavengerBasics",gui);help.AnchorPoint=Vector2.new(.5,.5);help.Position=UDim2.fromScale(.5,.5);help.Visible=false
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
	end
	helpToggle=button(gui,"ScavengerHelp","Help [F1]",function()setReview(not reviewing)end);helpToggle.Size=UDim2.fromOffset(88,44)
	local helpTitle=label(help,"Title",12,30,18,green);helpTitle.Text="SCAVENGER BASICS";helpTitle.Font=Enum.Font.GothamBold
	close=button(help,"Close","×",function()setReview(false)end);close.Position=UDim2.new(1,-52,0,4);close.Size=UDim2.fromOffset(44,44);close.Modal=true
	local instructions=Instance.new("ScrollingFrame");instructions.Name="Instructions";instructions.Position=UDim2.fromOffset(12,52);instructions.Size=UDim2.new(1,-24,1,-116)
	 instructions.BackgroundTransparency=1;instructions.BorderSizePixel=0;instructions.ScrollBarThickness=5;instructions.CanvasSize=UDim2.fromOffset(0,456);instructions.Parent=help
	local basics=label(instructions,"Basics",0,456,14);basics.Position=UDim2.new();basics.Size=UDim2.new(1,-8,0,456)
	local skip=button(help,"Skip","Skip tutorial",function()options.Request("Skip");setReview(false)end);skip.Position=UDim2.new(0,12,1,-56);skip.Size=UDim2.new(.5,-18,0,44)
	local replay=button(help,"Replay","Replay tutorial",function()options.Request("Replay");setReview(false)end);replay.Position=UDim2.new(.5,6,1,-56);replay.Size=UDim2.new(.5,-18,0,44)
	local results=frame("ExtractionResults",gui);results.AnchorPoint=Vector2.new(0,1);results.Visible=false
	local resultsTitle=label(results,"Title",8,24,16,green);resultsTitle.Font=Enum.Font.GothamBold
	local resultsBody=label(results,"Rewards",38,112,13)
	local marketHint=label(results,"MarketHint",154,48,12,muted)
	local market=button(results,"Market","Open Market",function()
		if player:GetAttribute("SOOSpectating") or not data or data.Status=="Active" then return end
		dismissed=result and result.Id;releaseReceiptCursor();marketSequence+=1;options.OpenMarket(marketSequence)
	end);market.Position=UDim2.new(0,12,1,-52);market.Size=UDim2.new(1,-72,0,44)
	local resultsClose=button(results,"Dismiss","×",function()dismissed=result and result.Id end);resultsClose.Position=UDim2.new(1,-52,1,-52);resultsClose.Size=UDim2.fromOffset(44,44)
	resultsClose.Modal=true
	local function inputHint()
		local last=UIS:GetLastInputType()
		if tostring(last):find("Gamepad") then return "Approach a container and hold X when its search prompt appears.","Open Map with Y or the Map button." end
		if tostring(last):find("Touch") then return "Approach a container and hold its on-screen search prompt.","Tap Map to find your destination." end
		return "Approach a container and hold E when its search prompt appears.","Press M or select Map to find your destination."
	end
	local function blocked()
		return not gui.Enabled or pg:GetAttribute("ScavengerLobbyOpen") or pg:GetAttribute("ScavengerWeaponShopOpen") or pg:GetAttribute("ScavengerInventoryOpen") or pg:GetAttribute("ScavengerMapOpen") or pg:GetAttribute("ScavengerMarketOpen") or pg:GetAttribute("ScavengerMissionsOpen") or pg:GetAttribute("ScavengerBoardOpen")
	end
	local function resize()
		local v=gui.AbsoluteSize;if v.X<=0 or v.Y<=0 then return end
		local short=v.Y<420 or (v.Y<520 and v.X>=520)
		local side=short and v.X>=440
		local left=side and 316 or 12
		local width=math.min(354,v.X-left-12)
		local bottom=v.Y-72
		local summaryBottom=(v.X<650 and v.Y>=420 and pg:GetAttribute("ScavengerBossVisible")) and 346 or 236
		local available=bottom-(side and 8 or summaryBottom+4)
		local height=math.clamp(available,0,196)
		objective.Position=UDim2.fromOffset(left,bottom)
		objective.Size=UDim2.fromOffset(width,height)
		objective.ClipsDescendants=true
		heading.Visible=height>=68
		primary.Position=UDim2.fromOffset(12,heading.Visible and 28 or 2)
		primary.Size=UDim2.new(1,-24,0,math.min(40,height))
		detail.Visible=height>=132 and width>=200
		optional.Visible=height>=192 and width>=200
		local receiptLeft=short and v.X>=650 and 316 or 12
		results.Position=UDim2.fromOffset(receiptLeft,short and v.Y-12 or bottom)
		results.Size=UDim2.fromOffset(math.min(354,v.X-receiptLeft-12),math.min(264,v.Y-24))
		resultsBody.Size=UDim2.new(1,-24,0,short and 100 or 112);marketHint.Position=UDim2.fromOffset(12,short and 140 or 154);marketHint.Size=UDim2.new(1,-24,0,short and 38 or 48)
		helpToggle.Position=UDim2.new(0,v.X<400 and 120 or 168,1,-56);help.Size=UDim2.fromOffset(math.min(500,v.X-24),math.min(546,v.Y-16))
		-- Shared with MapClient so a phone's minimap can shrink above this panel.
		local reserved=results.Visible and results or objective
		pg:SetAttribute("ScavengerObjectiveTop",reserved.Visible and (reserved.Position.Y.Offset-reserved.Size.Y.Offset) or -1)
		if pg:GetAttribute("ScavengerMissionTrackerVisible") then pg:SetAttribute("ScavengerObjectiveTop",pg:GetAttribute("ScavengerMissionTrackerTop")) end
	end
	refresh=function()
		local active=data and data.Phase=="Active" and data.Status=="Active";local spectating=player:GetAttribute("SOOSpectating")
		if reviewing and (blocked() or spectating) then setReview(false) end
		results.Visible=not blocked() and not reviewing and result~=nil and result.Id~=dismissed and not active
		helpToggle.Visible=not blocked() and not spectating and not reviewing and not results.Visible
		if pg:GetAttribute("ScavengerResultsOpen")~=results.Visible then pg:SetAttribute("ScavengerResultsOpen",results.Visible) end
		objective.Visible=not blocked() and not reviewing and not results.Visible and data~=nil and not pg:GetAttribute("ScavengerMissionTrackerVisible")
		local tutorial=data and data.Tutorial or {};local hint,mapHint=inputHint()
		helpToggle.Text=tostring(UIS:GetLastInputType()):find("Gamepad") and "Help [↑]" or tostring(UIS:GetLastInputType()):find("Touch") and "Help" or "Help [F1]"
		local key=tostring(data and data.Queued)..":"..tostring(tutorial.Stage)..":"..tostring(tutorial.Revision)..":"..tostring(data and data.Round)..":"..tostring(data and data.Status)..":"..tostring(data and data.CarriedLootValue)..":"..tostring(data and data.UnsecuredValue)..":"..tostring(spectating)..":"..tostring(UIS:GetLastInputType())..":"..tostring(math.floor(os.clock()<completedUntil and completedUntil or 0))
		if key~=renderedKey then
			renderedKey=key
			basics.Text="Search for valuable items, survive, and reach your extraction point to secure your loot.\n\n1. SCAVENGE\n"..hint.." Select Take to add an item to your backpack. Each item shows its sell value.\n\n2. CHOOSE YOUR RISK\nYour backpack contains unsecured loot. Extract successfully to keep your earnings. The school contains more valuable loot but may be more dangerous. Extract now, or keep searching. Combat is optional.\n\n3. EXTRACT\n"..mapHint.." Follow your assigned green extraction marker. At your destination, use Begin extraction and stay in range until the countdown finishes. Your assignment is private. Extraction is mandatory: you have 10 minutes, and the countdown must finish before 00:00. Starting in time is not enough. Toxic gas eliminates anyone left anywhere on the map, including buildings, underground rooms and extraction points. Unsecured loot is lost; purchased supplies, loadout and secured stash stay protected.\n\n4. PREPARE\nSpend Scavenger Cash on ammunition and medical supplies in the Market between rounds. Purchased supplies retained after extraction are not sold for loot earnings."
			for _,entry in ipairs(data and data.Objectives or {}) do basics.Text=basics.Text.."\n\n"..(entry.Completed and "✓ " or "OPTIONAL: ")..entry.Text.." · "..tostring(entry.Progress).." / "..tostring(entry.Target)..((entry.RewardCash or 0)>0 and (" · "..tostring(entry.RewardCash).." Cash reward") or "") end
			heading.Text="CURRENT OBJECTIVE";primary.Text="Scavenge, survive, and extract.";detail.Text="Collect valuables, then reach your assigned extraction to secure your earnings. Help reviews the basics."
			if active then
				if tutorial.Stage=="Find" then heading.Text="WELCOME TO SOO SCAVENGER";primary.Text="Find and search a loot chest.";detail.Text="Search for valuable items, survive, and reach your extraction point to secure your loot.\n"..hint
				elseif tutorial.Stage=="Collect" then primary.Text="Collect an item from a loot chest.";detail.Text="Select items to add them to your backpack. Use Take beside an item. Opening a chest alone does not collect loot."
				elseif tutorial.Stage=="Extract" then
					primary.Text="Reach your extraction point."
					detail.Text="Your backpack contains unsecured loot. Finish extraction before 00:00 to keep your earnings. Toxic gas reaches every location.\n"..mapHint.." Follow your green marker."
					if (data.CarriedLootValue or data.UnsecuredValue or 0)<=0 then primary.Text="Collect loot, then reach extraction.";detail.Text="Your backpack has no loot earnings to secure. Search a chest and collect loot, then follow your private green extraction marker." end
				elseif tutorial.Completed or tutorial.Skipped then primary.Text="Scavenge, survive, and extract.";detail.Text="Your carried loot is unsecured. Follow your private green extraction marker when ready. "..mapHint end
				if tutorial.Stage=="Extract" then
					optional.Text="Loot: "..tostring(data.CarriedLootValue or data.UnsecuredValue or 0).." Cash. Extract, or search the riskier school for better loot."
				else
					local nextObjective
					for _,entry in ipairs(data.Objectives or {}) do if not entry.Completed then nextObjective=entry;break end end
					optional.Text=nextObjective and ("Optional: "..nextObjective.Text.."  "..tostring(nextObjective.Progress).." / "..tostring(nextObjective.Target)) or "Extracting secures your loot. Cash buys supplies in the Market."
				end
			else
				primary.Text="Prepare for your next round."
				if tutorial.Outcome=="timeout" then detail.Text="Toxic gas overtook the map. Extraction failed; unsecured loot lost. Protected inventory is safe. Tutorial resumes next round."
				elseif data and data.Status=="Eliminated" then detail.Text="You were eliminated. Your unsecured loot was dropped; your loadout is safe. Tutorial progress resumes next round."
				elseif tutorial.Outcome=="extract_empty" then detail.Text="You extracted safely with no loot earnings. Search a chest and collect an item next round."
				elseif data and data.Queued==false then detail.Text="Visit the Market to prepare, then select Join next round. You can stay in the lobby as long as you like."
				else detail.Text="Waiting for deployment. Search loot chests, collect valuables, and use your private extraction to secure earnings." end
				optional.Text=spectating and "Watch the remaining players. Market becomes available after spectating." or "Spend Scavenger Cash on ammunition and medical supplies in the Market."
			end
			if os.clock()<completedUntil then heading.Text=completionText;heading.TextColor3=green end
			skip.Text="Skip tutorial"
			if tutorial.Completed then skip.Text="Tutorial complete" elseif tutorial.Skipped then skip.Text="Tutorial skipped" end
			skip.Active=not tutorial.Completed and not tutorial.Skipped;skip.AutoButtonColor=skip.Active;skip.TextTransparency=skip.Active and 0 or .5
		end
		if result then
			resultsTitle.Text=result.Reason=="extract" and "EXTRACTION SUCCESSFUL" or "ROUND RESULT"
			resultsBody.Text="Loot value secured: "..tostring(result.LootValue or 0).." Cash\nCash earned: "..tostring(result.CashEarned or 0).."\nLoot items secured: "..tostring(result.LootCount or 0).."\nPurchased items retained: "..tostring(result.ItemsRetained or 0)..((result.ObjectiveCash or 0)>0 and ("\nObjective reward: "..tostring(result.ObjectiveCash).." Cash") or "")..((result.StashValue or 0)>0 and ("\nIn stash: "..tostring(result.StashValue).." Cash value (cash limit). Sell later.") or "")
			marketHint.Text=spectating and "Cash buys ammo and medical supplies. Market opens after spectating ends." or "Spend Scavenger Cash on ammunition and medical supplies for your next round."
			market.Active=not spectating;market.AutoButtonColor=market.Active;market.TextTransparency=market.Active and 0 or .5;market.Text=spectating and "Market after spectating" or UIS.TouchEnabled and "Open Market" or "Open Market [N]"
		end
		if reviewing then UIS.MouseBehavior=Enum.MouseBehavior.Default;UIS.MouseIconEnabled=true end
		local wantsCursor=results.Visible and not spectating
		if wantsCursor and not receiptCursor then receiptMouse=UIS.MouseBehavior;receiptIcon=UIS.MouseIconEnabled
		elseif receiptCursor and not wantsCursor then UIS.MouseBehavior=receiptMouse or Enum.MouseBehavior.LockCenter;UIS.MouseIconEnabled=receiptIcon end
		receiptCursor=wantsCursor
		if receiptCursor then UIS.MouseBehavior=Enum.MouseBehavior.Default;UIS.MouseIconEnabled=true end
		resize()
		if reviewing then
			local width=math.max(1,help.Size.X.Offset-56)
			local height=game:GetService("TextService"):GetTextSize(basics.Text,basics.TextSize,basics.Font,Vector2.new(width,1000000)).Y+16
			basics.Size=UDim2.new(1,-8,0,height);instructions.CanvasSize=UDim2.fromOffset(0,height)
		end
	end
	local controller={}
	function controller.Open()
		if blocked() or player:GetAttribute("SOOSpectating") then return false end
		setReview(true)
		return reviewing
	end
	function controller.Apply(d)
		local tutorial=d.Tutorial or {};local stage=tutorial.Stage
		if previousStage and stage~=previousStage and (stage=="Collect" or stage=="Extract" or stage=="Complete") then
			completedUntil=os.clock()+4;completionText=stage=="Collect" and "✓ CHEST SEARCHED" or stage=="Extract" and "✓ ITEM COLLECTED" or "✓ TUTORIAL COMPLETE"
			if stage=="Extract" and tutorial.LastItemValue then completionText="✓ COLLECTED · "..tostring(tutorial.LastItemValue).." CASH VALUE" end
		end
		previousStage=stage
		for _,entry in ipairs(d.Objectives or {}) do
			if entry.Completed and objectiveStates[entry.Id]==false then completedUntil=os.clock()+4;completionText="✓ OPTIONAL OBJECTIVE COMPLETE" end
			objectiveStates[entry.Id]=entry.Completed==true
		end
		if d.Phase=="Active" and d.Status=="Active" and (not data or data.Round~=d.Round or data.Status~="Active") then result=nil;dismissed=nil end
		if d.Results and (d.Phase~="Active" or d.Status~="Active") then result=d.Results end
		data=d;renderedKey=nil;refresh()
	end
	connect(Run.RenderStepped,refresh)
	connect(gui:GetPropertyChangedSignal("AbsoluteSize"),resize)
	connect(UIS.InputBegan,function(input,processed)
		if reviewing and (input.KeyCode==Enum.KeyCode.Escape or input.KeyCode==Enum.KeyCode.ButtonB) then setReview(false);return end
		if processed then return end
		if results.Visible and not player:GetAttribute("SOOSpectating") then
			if input.KeyCode==Enum.KeyCode.N then dismissed=result and result.Id;releaseReceiptCursor();options.OpenMarket();return
			elseif input.KeyCode==Enum.KeyCode.Escape or input.KeyCode==Enum.KeyCode.ButtonB then dismissed=result and result.Id;return end
		end
		if (input.KeyCode==Enum.KeyCode.F1 or input.KeyCode==Enum.KeyCode.DPadUp) and not blocked() and not player:GetAttribute("SOOSpectating") then setReview(not reviewing) end
	end)
	function controller.Destroy()
		if reviewing then setReview(false) end
		if receiptCursor then UIS.MouseBehavior=receiptMouse or Enum.MouseBehavior.LockCenter;UIS.MouseIconEnabled=receiptIcon end
		for _,connection in ipairs(connections) do connection:Disconnect() end
		pg:SetAttribute("ScavengerObjectiveTop",-1);pg:SetAttribute("ScavengerHelpOpen",false);pg:SetAttribute("ScavengerResultsOpen",false)
		objective:Destroy();help:Destroy();helpToggle:Destroy();results:Destroy()
	end
	refresh();return controller
end
return M
