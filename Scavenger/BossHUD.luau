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
	local f=UI.make("Frame",gui,"CommanderBar",{
		BackgroundColor3=color.Surface,BackgroundTransparency=.22,BorderSizePixel=0,Visible=false,
	})
	local function label(name,pos,size,fontSize)
		return UI.label(f,name,pos,size,"",color.Text,"mono",fontSize)
	end
	local title=label("BossName",UDim2.fromOffset(8,3),UDim2.new(1,-49,0,24),15)
	title.Font=Enum.Font.GothamBold;title.TextScaled=true
	local limit=Instance.new("UITextSizeConstraint");limit.MinTextSize=9;limit.MaxTextSize=15;limit.Parent=title
	local percent=label("Percentage",UDim2.new(1,-41,0,3),UDim2.fromOffset(33,24),13);percent.TextXAlignment=Enum.TextXAlignment.Right
	local track=Instance.new("Frame");track.Name="HealthTrack";track.Position=UDim2.fromOffset(8,27)
	track.Size=UDim2.new(1,-16,0,4);track.BackgroundColor3=color.Raised;track.BorderSizePixel=0;track.ClipsDescendants=true;track.Parent=f
	local fill=Instance.new("Frame");fill.Name="HealthFill";fill.Size=UDim2.fromScale(1,1);fill.BackgroundColor3=amber;fill.BorderSizePixel=0;fill.Parent=track
	local hp=label("NumericalHP",UDim2.fromOffset(8,33),UDim2.new(1,-61,0,13),11)
	hp.TextScaled=true;hp.TextWrapped=false
	UI.make("UITextSizeConstraint",hp,"TypeLimit",{MinTextSize=8,MaxTextSize=11})
	local phase=label("Phase",UDim2.new(1,-61,0,33),UDim2.fromOffset(53,13),11);phase.TextXAlignment=Enum.TextXAlignment.Right
	local warning=label("Warning",UDim2.fromOffset(8,47),UDim2.new(1,-16,0,13),11);warning.TextColor3=amber
	warning.TextScaled=true
	local warningLimit=Instance.new("UITextSizeConstraint");warningLimit.MinTextSize=9;warningLimit.MaxTextSize=11;warningLimit.Parent=warning
	local function layout()
		local view=gui.AbsoluteSize;if view.X<=0 then return end
		local centered=view.X>=650
		local width=centered and math.min(350,view.X-420) or math.min(258,view.X-180)
		f.Size=UDim2.fromOffset(width,warning.Visible and 62 or 47)
		f.Position=centered and UDim2.new(.5,-width/2,0,12) or UDim2.fromOffset(12,62)
	end
	local modalAttributes={"ScavengerInventoryOpen","ScavengerMapOpen","ScavengerHelpOpen","ScavengerBoardOpen","ScavengerMissionsOpen","ScavengerResultsOpen","ScavengerMarketOpen","ScavengerWeaponShopOpen"}
	local function obscured()
		for _,name in ipairs(modalAttributes) do if pg:GetAttribute(name) then return true end end
		return false
	end
	local lastRatio
	local function hide()
		f.Visible=false;encounter=nil;lastRatio=nil
		if tween then tween:Cancel();tween=nil end
		pg:SetAttribute("ScavengerBossVisible",false)
	end
	local function comma(value)
		local s=tostring(math.floor(value+0.5));local out=s:reverse():gsub("(%d%d%d)","%1,"):reverse()
		return out:gsub("^,","")
	end
	local function receive(data)
		if type(data)~="table" or player:GetAttribute("ScavengerStatus")~="Active" or player:GetAttribute("SOOSpectating") or obscured() then hide();return end
		local maximum=data.MaxHealth;local health=data.Health
		if type(maximum)~="number" or type(health)~="number" or maximum~=maximum or health~=health or maximum<=0 or maximum==math.huge then hide();return end
		health=math.clamp(health,0,maximum);lastUpdate=os.clock()
		if health<=0 then hide();return end
		local fresh=encounter~=data.Id or not f.Visible;encounter=data.Id;f.Visible=true;pg:SetAttribute("ScavengerBossVisible",true)
		local ratio=health/maximum
		title.Text=data.Name or "WASTELAND COMMANDER";hp.Text=comma(health).." / "..comma(maximum).." HP"
		percent.Text=string.format("%d%%",math.floor(ratio*100+0.5));phase.Text="PHASE "..tostring(data.Phase or 1)
		warning.Text=data.Warning or ""
		local warningChanged=warning.Visible~=(warning.Text~="")
		warning.Visible=warning.Text~=""
		fill.BackgroundColor3=data.Phase==2 and red or amber
		if fresh then fill.Size=UDim2.fromScale(ratio,1)
		elseif lastRatio~=ratio then
			if tween then tween:Cancel() end
			tween=UI.tween(fill,UI.Motion.Enter,{Size=UDim2.fromScale(ratio,1)})
		end
		lastRatio=ratio
		if fresh or warningChanged then layout() end
	end
	table.insert(connections,net:WaitForChild("BossUpdate").OnClientEvent:Connect(receive))
	table.insert(connections,gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() task.defer(layout) end))
	for _,attribute in ipairs({"ScavengerStatus","SOOSpectating"}) do
		table.insert(connections,player:GetAttributeChangedSignal(attribute):Connect(function()
			if player:GetAttribute("ScavengerStatus")~="Active" or player:GetAttribute("SOOSpectating") then hide() end
		end))
	end
	table.insert(connections,net:GetAttributeChangedSignal("Phase"):Connect(function() if net:GetAttribute("Phase")~="Active" then hide() end end))
	for _,name in ipairs(modalAttributes) do
		table.insert(connections,pg:GetAttributeChangedSignal(name):Connect(function() if pg:GetAttribute(name) then hide() end end))
	end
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
