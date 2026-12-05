-- Client rendering only. No health writes, hit requests or reward decisions.
local HUD={}
function HUD.Start()
	local Players=game:GetService("Players")
	local RS=game:GetService("ReplicatedStorage")
	local player=Players.LocalPlayer;local pg=player:WaitForChild("PlayerGui")
	local net=RS:WaitForChild("Scavenger")
	local old=pg:FindFirstChild("ScavengerBossHUD");if old then old:Destroy() end
	local gui=Instance.new("ScreenGui");gui.Name="ScavengerBossHUD";gui.ResetOnSpawn=false;gui.DisplayOrder=16;gui.Parent=pg
	local connections={};local running=true;local tween;local encounter;local lastUpdate=0
	local UI=require(net:WaitForChild("UI"))
	local color=UI.Color
	local amber,red=color.Warning,color.Error
	local f=UI.panel(gui,"CommanderBar",UDim2.new(),UDim2.new())
	f.Visible=false
	local stroke=f.Outline
	local function label(name,pos,size,fontSize)
		return UI.label(f,name,pos,size,"",color.Text,"mono",fontSize)
	end
	local title=label("BossName",UDim2.fromOffset(12,7),UDim2.new(1,-76,0,23),18)
	title.Font=Enum.Font.GothamBold;title.TextScaled=true
	local limit=Instance.new("UITextSizeConstraint");limit.MinTextSize=11;limit.MaxTextSize=18;limit.Parent=title
	local percent=label("Percentage",UDim2.new(1,-64,0,7),UDim2.fromOffset(52,23),17);percent.TextXAlignment=Enum.TextXAlignment.Right
	local track=Instance.new("Frame");track.Name="HealthTrack";track.Position=UDim2.fromOffset(12,35)
	track.Size=UDim2.new(1,-24,0,12);track.BackgroundColor3=color.Raised;track.BorderSizePixel=0;track.ClipsDescendants=true;track.Parent=f
	local fill=Instance.new("Frame");fill.Name="HealthFill";fill.Size=UDim2.fromScale(1,1);fill.BackgroundColor3=amber;fill.BorderSizePixel=0;fill.Parent=track
	local hp=label("NumericalHP",UDim2.fromOffset(12,50),UDim2.new(0.65,0,0,20),13)
	local phase=label("Phase",UDim2.new(0.65,0,0,50),UDim2.new(0.35,-12,0,20),12);phase.TextXAlignment=Enum.TextXAlignment.Right
	local warning=label("Warning",UDim2.fromOffset(12,72),UDim2.new(1,-24,0,18),11);warning.TextColor3=amber
	warning.TextScaled=true
	local warningLimit=Instance.new("UITextSizeConstraint");warningLimit.MinTextSize=9;warningLimit.MaxTextSize=11;warningLimit.Parent=warning
	local function layout()
		local view=gui.AbsoluteSize;if view.X<=0 then return end
		local beside=view.X>=650 or (view.Y<420 and view.X>=480)
		local width=view.X>=1100 and math.min(600,view.X-650) or beside and view.X-328 or view.X-24
		f.Size=UDim2.fromOffset(math.max(1,width),98)
		f.Position=view.X>=1100 and UDim2.new(0.5,-width/2,0,12) or UDim2.new(1,-width-12,0,12)
	end
	local function hide()
		f.Visible=false;encounter=nil
		if tween then tween:Cancel();tween=nil end
		pg:SetAttribute("ScavengerBossVisible",false)
	end
	local function comma(value)
		local s=tostring(math.floor(value+0.5));local out=s:reverse():gsub("(%d%d%d)","%1,"):reverse()
		return out:gsub("^,","")
	end
	local function receive(data)
		if type(data)~="table" or player:GetAttribute("ScavengerStatus")~="Active" or player:GetAttribute("SOOSpectating") or
			pg:GetAttribute("ScavengerInventoryOpen") or pg:GetAttribute("ScavengerMissionsOpen") then hide();return end
		local maximum=data.MaxHealth;local health=data.Health
		if type(maximum)~="number" or type(health)~="number" or maximum~=maximum or health~=health or maximum<=0 or maximum==math.huge then hide();return end
		health=math.clamp(health,0,maximum);lastUpdate=os.clock()
		if health<=0 then hide();return end
		local fresh=encounter~=data.Id or not f.Visible;encounter=data.Id;f.Visible=true;pg:SetAttribute("ScavengerBossVisible",true)
		local ratio=health/maximum
		title.Text=data.Name or "WASTELAND COMMANDER";hp.Text=comma(health).." / "..comma(maximum).." HP"
		percent.Text=string.format("%d%%",math.floor(ratio*100+0.5));phase.Text="PHASE "..tostring(data.Phase or 1)
		warning.Text=data.Warning~="" and data.Warning or "COMMANDER TERRITORY"
		fill.BackgroundColor3=data.Phase==2 and red or amber;stroke.Color=fill.BackgroundColor3
		if tween then tween:Cancel() end
		if fresh then fill.Size=UDim2.fromScale(ratio,1)
		else tween=UI.tween(fill,UI.Motion.Enter,{Size=UDim2.fromScale(ratio,1)}) end
		if fresh then layout() end
	end
	table.insert(connections,net:WaitForChild("BossUpdate").OnClientEvent:Connect(receive))
	table.insert(connections,gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() task.defer(layout) end))
	for _,attribute in ipairs({"ScavengerStatus","SOOSpectating"}) do
		table.insert(connections,player:GetAttributeChangedSignal(attribute):Connect(function()
			if player:GetAttribute("ScavengerStatus")~="Active" or player:GetAttribute("SOOSpectating") then hide() end
		end))
	end
	table.insert(connections,net:GetAttributeChangedSignal("Phase"):Connect(function() if net:GetAttribute("Phase")~="Active" then hide() end end))
	table.insert(connections,pg:GetAttributeChangedSignal("ScavengerInventoryOpen"):Connect(function() if pg:GetAttribute("ScavengerInventoryOpen") then hide() end end))
	table.insert(connections,pg:GetAttributeChangedSignal("ScavengerMissionsOpen"):Connect(function() if pg:GetAttribute("ScavengerMissionsOpen") then hide() end end))
	gui.Destroying:Connect(function()
		running=false;hide();for _,c in ipairs(connections) do c:Disconnect() end
	end)
	task.spawn(function()
		while running do
			if f.Visible and os.clock()-lastUpdate>3 then hide() end
			task.wait(0.5)
		end
	end)
	layout();return gui
end
return HUD
