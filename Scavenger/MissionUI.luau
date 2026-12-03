-- Server snapshots only. Reward amounts and progress are never sent as requests.
local M={}
function M.Start(options)
	local Players=game:GetService("Players");local UIS=game:GetService("UserInputService");local Run=game:GetService("RunService")
	local CAS=game:GetService("ContextActionService");local GS=game:GetService("GuiService")
	local pg=Players.LocalPlayer:WaitForChild("PlayerGui");local gui=options.Gui
	local Palette=require(game.ReplicatedStorage.Scavenger.RarityPresentation)
	local white=Color3.fromRGB(236,240,224);local green=Color3.fromRGB(124,231,175);local muted=Color3.fromRGB(153,174,177)
	local connections={};local data;local previous={};local rows={};local pending;local noticeUntil=0;local noticeKind
	local oldMouse,oldIcon,oldSelection;local setOpen;local refresh
	local function connect(event,fn)table.insert(connections,event:Connect(fn))end
	local function frame(parent,name)
		local f=Instance.new("Frame");f.Name=name;f.BackgroundColor3=Color3.fromRGB(20,29,32);f.BorderSizePixel=0;f.Parent=parent
		local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,8);c.Parent=f;return f
	end
	local function label(parent,name,y,h,size,color)
		local t=Instance.new("TextLabel");t.Name=name;t.Position=UDim2.fromOffset(12,y);t.Size=UDim2.new(1,-24,0,h)
		t.BackgroundTransparency=1;t.Text="";t.TextColor3=color or white;t.TextSize=size;t.Font=Enum.Font.GothamMedium
		t.TextWrapped=true;t.TextXAlignment=Enum.TextXAlignment.Left;t.TextYAlignment=Enum.TextYAlignment.Top;t.Parent=parent;return t
	end
	local function button(parent,name,text,fn)
		local b=Instance.new("TextButton");b.Name=name;b.Text=text;b.TextSize=13;b.Font=Enum.Font.GothamBold;b.TextColor3=white
		b.BackgroundColor3=Color3.fromRGB(43,64,63);b.BorderSizePixel=0;b.TextWrapped=true;b.Parent=parent
		connect(b.Activated,fn);return b
	end
	local panel=frame(gui,"Missions");panel.AnchorPoint=Vector2.new(.5,.5);panel.Position=UDim2.fromScale(.5,.5);panel.Visible=false
	label(panel,"Title",12,28,20,green).Text="GUIDED MISSIONS"
	label(panel,"Subtitle",44,36,12,muted).Text="One-time goals · Rewards add to your Scavenger Cash"
	local close=button(panel,"Close","×",function()setOpen(false)end);close.Position=UDim2.new(1,-56,0,4);close.Size=UDim2.fromOffset(44,44);close.Modal=true
	local list=Instance.new("ScrollingFrame");list.Name="List";list.Position=UDim2.fromOffset(12,84);list.Size=UDim2.new(1,-24,1,-192)
	list.BackgroundTransparency=1;list.BorderSizePixel=0;list.ScrollBarThickness=5;list.AutomaticCanvasSize=Enum.AutomaticSize.Y;list.CanvasSize=UDim2.new();list.Parent=panel
	local layout=Instance.new("UIListLayout");layout.Padding=UDim.new(0,8);layout.SortOrder=Enum.SortOrder.LayoutOrder;layout.Parent=list
	local feedback=label(panel,"Feedback",0,44,12,green);feedback.Position=UDim2.new(0,12,1,-52);feedback.Text="Search, survive, extract — then claim your rewards here."
	local preference=button(panel,"TrackerPreference","Hide tracker",function()
		local missions=data and data.Missions;if missions then options.Request("Track",missions.Tracked,not missions.Hidden) end
	end);preference.Position=UDim2.new(0,12,1,-104);preference.Size=UDim2.new(1,-24,0,44)
	-- Continue the existing bottom navigation after Market and Help. Narrow
	-- phones use a shared compact row with readable text and 44px targets.
	local nav=button(gui,"OpenMissions","Missions [L]",function()setOpen(not panel.Visible)end)
	local tracker=frame(gui,"MissionTracker");tracker.AnchorPoint=Vector2.new(0,1);tracker.Visible=false
	local trackedName=label(tracker,"Name",8,24,14,green);local trackedDetail=label(tracker,"Progress",48,44,12)
	local minimize=button(tracker,"Minimize","−",function()
		if data and data.Missions then options.Request("Track",data.Missions.Tracked,true) end
	end);minimize.Position=UDim2.new(1,-48,0,2);minimize.Size=UDim2.fromOffset(44,44)
	trackedName.Size=UDim2.new(1,-64,0,24)
	local toast=frame(gui,"MissionNotice");toast.Visible=false;local toastText=label(toast,"Text",8,40,12,green)
	local function tell(text)feedback.Text=text;toastText.Text=text;noticeUntil=os.clock()+4;noticeKind="Updated" end
	local function blocked()
		return not gui.Enabled or pg:GetAttribute("ScavengerLobbyOpen") or pg:GetAttribute("ScavengerWeaponShopOpen") or pg:GetAttribute("ScavengerInventoryOpen") or pg:GetAttribute("ScavengerMapOpen") or
			pg:GetAttribute("ScavengerMarketOpen") or pg:GetAttribute("ScavengerHelpOpen") or pg:GetAttribute("ScavengerBoardOpen") or pg:GetAttribute("ScavengerResultsOpen")
	end
	setOpen=function(open)
		if open and blocked() then return end
		if panel.Visible==open then return end
		panel.Visible=open;pg:SetAttribute("ScavengerMissionsOpen",open)
		if open then noticeKind=nil end
		if open then
			oldMouse=UIS.MouseBehavior;oldIcon=UIS.MouseIconEnabled;oldSelection=GS.SelectedObject
			UIS.MouseBehavior=Enum.MouseBehavior.Default;UIS.MouseIconEnabled=true;GS.SelectedObject=close
			CAS:BindActionAtPriority("SOOMissionsBlockFire",function()return Enum.ContextActionResult.Sink end,false,3000,Enum.UserInputType.MouseButton1,Enum.UserInputType.MouseButton2,Enum.KeyCode.ButtonR2,Enum.KeyCode.ButtonL2)
		else
			CAS:UnbindAction("SOOMissionsBlockFire");GS.SelectedObject=oldSelection
			UIS.MouseBehavior=oldMouse or Enum.MouseBehavior.LockCenter;if oldIcon~=nil then UIS.MouseIconEnabled=oldIcon end
		end
	end
	local function row(entry,index)
		local r=rows[entry.Id];if r then return r end
		local card=frame(list,entry.Id);card.Size=UDim2.new(1,-8,0,216);card.LayoutOrder=index
		card.BackgroundColor3=Palette.GetStyle(entry.Rarity).Background
		local stroke=Instance.new("UIStroke");stroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border;stroke.Color=Palette.GetColor(entry.Rarity);stroke.Parent=card
		local name=label(card,"Name",8,24,16);name.Font=Enum.Font.GothamBold
		local rarity=label(card,"Rarity",34,20,12)
		local desc=label(card,"Description",58,48,13)
		local progress=label(card,"Progress",110,22,13)
		local bar=frame(card,"Bar");bar.Position=UDim2.fromOffset(12,138);bar.Size=UDim2.new(1,-24,0,4)
		local fill=frame(bar,"Fill");fill.BackgroundColor3=Palette.GetColor(entry.Rarity)
		local claim
		claim=button(card,"Claim","Claim Reward",function()
			if pending or not claim.Active then return end
			pending={Id=entry.Id,At=os.clock()};feedback.Text="Saving reward claim…";refresh();options.Request("Claim",entry.Id)
		end);claim.Position=UDim2.new(.46,4,1,-56);claim.Size=UDim2.new(.54,-16,0,44)
		local track=button(card,"Track","Track",function()options.Request("Track",entry.Id,false)end)
		track.Position=UDim2.new(0,12,1,-56);track.Size=UDim2.new(.46,-16,0,44)
		r={Card=card,Name=name,Rarity=rarity,Description=desc,Progress=progress,Fill=fill,Claim=claim,Track=track};rows[entry.Id]=r;return r
	end
	refresh=function()
		if panel.Visible and blocked() then setOpen(false) end
		local v=gui.AbsoluteSize;if v.X<=0 or v.Y<=0 then return end
		panel.Size=UDim2.fromOffset(math.min(580,v.X-16),math.min(650,v.Y-12))
		local navLeft=v.X<400 and 216 or 264
		local navWidth=math.max(44,math.min(116,v.X-navLeft-12));nav.Position=UDim2.new(0,navLeft,1,-56);nav.Size=UDim2.fromOffset(navWidth,44)
		nav.TextSize=13;nav.Visible=not blocked() and not panel.Visible
		local missions=data and data.Missions;local tutorial=data and data.Tutorial or {}
		local teaching=tutorial.Reviewing or (not tutorial.Completed and not tutorial.Skipped)
		local tracked
		for i,entry in ipairs(missions and missions.Entries or {}) do
			local r=row(entry,i);r.Name.Text=entry.Name;r.Rarity.Text=string.upper(entry.Rarity).."  ·  $"..entry.Reward.." Cash"
			r.Description.Text=entry.Description
			r.Progress.Text=entry.Progress.." / "..entry.Target.." · "..(entry.Claimed and "REWARD CLAIMED" or entry.Completed and "COMPLETED" or entry.Locked and "LOCKED" or "IN PROGRESS")
			r.Fill.Size=UDim2.fromScale(math.clamp(entry.Progress/entry.Target,0,1),1)
			r.Claim.Active=entry.Completed and not entry.Claimed and not pending and not missions.ClaimPending
			r.Claim.Text=entry.Claimed and "Reward claimed" or pending and pending.Id==entry.Id and "Saving…" or entry.Completed and "Claim Reward" or "In progress"
			r.Claim.AutoButtonColor=r.Claim.Active;r.Claim.TextTransparency=r.Claim.Active and 0 or .45
			r.Track.Text=missions.Tracked==entry.Id and "Tracking" or "Track"
			if missions.Tracked==entry.Id then tracked=entry end
		end
		preference.Text=missions and missions.Hidden and "Show tracker" or "Hide tracker"
		tracker.Visible=not blocked() and not panel.Visible and not teaching and missions~=nil and not missions.Hidden and tracked~=nil and data.Status=="Active" and
			(v.Y>=420 or v.X>=700) and not ((v.X<650 or v.Y<420) and pg:GetAttribute("ScavengerBossVisible"))
		local left=v.Y<420 and v.X>=520 and 316 or 12
		local width=v.Y<420 and math.min(280,v.X-left-180) or math.min(354,v.X-left-12)
		tracker.Position=UDim2.fromOffset(left,v.Y-72);tracker.Size=UDim2.fromOffset(math.max(1,width),100)
		if tracked then trackedName.Text=tracked.Name;trackedDetail.Text=tracked.Progress.." / "..tracked.Target.." · "..(tracked.Claimed and "Reward claimed" or tracked.Completed and "Completed — claim in Missions" or tracked.Description).."\nMissions [L] to change · $"..tracked.Reward.." Cash" end
		pg:SetAttribute("ScavengerMissionTrackerVisible",tracker.Visible);pg:SetAttribute("ScavengerMissionTrackerTop",tracker.Visible and tracker.Position.Y.Offset-100 or -1)
		toast.Position=UDim2.fromOffset(12,244);toast.Size=UDim2.fromOffset(math.min(292,v.X-24),56)
		toast.Visible=not blocked() and not panel.Visible and os.clock()<noticeUntil and (v.X>=650 or not teaching) and v.Y>=550
		nav.Text=noticeKind and os.clock()<noticeUntil and "Missions +" or UIS.TouchEnabled and "Missions" or "Missions [L]"
		if panel.Visible then UIS.MouseBehavior=Enum.MouseBehavior.Default;UIS.MouseIconEnabled=true end
		if pending and os.clock()-pending.At>8 then pending=nil;feedback.Text="Claim still awaiting confirmation. Reopen Missions to check before retrying." end
	end
	local controller={}
	function controller.Open()
		setOpen(true)
		return panel.Visible
	end
	function controller.Apply(d)
		local completed,changed,claimed=0,0,0
		for _,entry in ipairs(d.Missions and d.Missions.Entries or {}) do
			local old=previous[entry.Id]
			if old then
				if entry.Claimed and not old.Claimed then claimed+=1
				elseif entry.Completed and not old.Completed then completed+=1
				elseif entry.Progress>old.Progress then changed+=1 end
			end
			previous[entry.Id]={Claimed=entry.Claimed,Completed=entry.Completed,Progress=entry.Progress}
		end
		data=d
		local result=d.ActionResult and d.ActionResult.Mission
		if result then pending=nil;if result.Message then tell(result.Message) end
		elseif claimed>0 then tell("Mission reward saved.")
		elseif completed>0 then tell(completed.." mission"..(completed>1 and "s" or "").." completed — claim in Missions.")
		elseif changed>0 then tell("Mission progress advanced · open Missions to review.") end
		refresh()
	end
	connect(Run.RenderStepped,refresh)
	connect(UIS.InputBegan,function(input,processed)
		if panel.Visible and (input.KeyCode==Enum.KeyCode.Escape or input.KeyCode==Enum.KeyCode.ButtonB) then setOpen(false);return end
		if not processed and input.KeyCode==Enum.KeyCode.L then setOpen(not panel.Visible) end
	end)
	function controller.Destroy()
		setOpen(false);for _,c in ipairs(connections) do c:Disconnect() end
		pg:SetAttribute("ScavengerMissionTrackerVisible",false);pg:SetAttribute("ScavengerMissionTrackerTop",-1)
		panel:Destroy();tracker:Destroy();toast:Destroy();nav:Destroy()
	end
	refresh();return controller
end
return M
