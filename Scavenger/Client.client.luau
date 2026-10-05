local RS=game:GetService("ReplicatedStorage")
if RS:GetAttribute("GameMode")~="Scavenger" then return end
local Players=game:GetService("Players")
local UIS=game:GetService("UserInputService")
local Run=game:GetService("RunService")
local player=Players.LocalPlayer
local net=RS:WaitForChild("Scavenger")
local C=require(net.Config)
local gui=Instance.new("ScreenGui");gui.Name="ScavengerHUD";gui.ResetOnSpawn=false;gui.DisplayOrder=15;gui.Parent=player:WaitForChild("PlayerGui")
local bg=Color3.fromRGB(20,29,32);local text=Color3.fromRGB(236,240,224);local amber=Color3.fromRGB(255,196,94);local green=Color3.fromRGB(124,231,175)
local function label(parent,name,pos,size,value,color)
	local t=Instance.new("TextLabel");t.Name=name;t.Position=pos;t.Size=size;t.BackgroundTransparency=1;t.Text=value;t.TextColor3=color or text;t.TextSize=15;t.Font=Enum.Font.GothamMedium;t.TextWrapped=true;t.TextXAlignment=Enum.TextXAlignment.Left;t.Parent=parent;return t
end
local function panel(name,pos,size)
	local f=Instance.new("Frame");f.Name=name;f.Position=pos;f.Size=size;f.BackgroundColor3=bg;f.BackgroundTransparency=0.08;f.BorderSizePixel=0;f.Parent=gui
	local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,8);corner.Parent=f;return f
end
local function button(parent,name,pos,size,value,callback)
	local b=Instance.new("TextButton");b.Name=name;b.Position=pos;b.Size=size;b.Text=value;b.TextColor3=text;b.BackgroundColor3=Color3.fromRGB(43,64,63);b.Font=Enum.Font.GothamBold;b.TextSize=14;b.Parent=parent;b.Activated:Connect(callback);return b
end
local hud=panel("Summary",UDim2.new(0,12,0,65),UDim2.fromOffset(258,158))
local title=label(hud,"Title",UDim2.fromOffset(12,8),UDim2.new(1,-24,0,24),"SCAVENGER",green);title.Font=Enum.Font.GothamBold
local timer=label(hud,"Timer",UDim2.fromOffset(12,34),UDim2.new(1,-24,0,24),"Connecting…")
local carried=label(hud,"Carried",UDim2.fromOffset(12,61),UDim2.new(1,-24,0,21),"UNSECURED  0 / 24  ·  0 coins",amber)
local secured=label(hud,"Secured",UDim2.fromOffset(12,84),UDim2.new(1,-24,0,21),"SECURED  0 coins",green)
local hint=label(hud,"Hint",UDim2.fromOffset(12,107),UDim2.new(1,-24,0,18),"Green beacons = extraction");hint.TextSize=12
local bag=panel("Inventory",UDim2.fromScale(0.5,0.5),UDim2.fromOffset(470,470));bag.AnchorPoint=Vector2.new(0.5,0.5);bag.Visible=false
local bagScale=Instance.new("UIScale");bagScale.Parent=bag
local summaryScale=Instance.new("UIScale");summaryScale.Parent=hud
local function resize()
	local view=workspace.CurrentCamera.ViewportSize
	bagScale.Scale=math.min(1,(view.X-24)/470,(view.Y-70)/470)
	summaryScale.Scale=view.X<700 and 0.78 or 1
end
resize();workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(resize)
local previousMouse,previousIcon
local function toggle()
	if not gui.Enabled then return end
	bag.Visible=not bag.Visible
	if bag.Visible then
		previousMouse=UIS.MouseBehavior;previousIcon=UIS.MouseIconEnabled
	else
		UIS.MouseBehavior=previousMouse or Enum.MouseBehavior.LockCenter
		if previousIcon~=nil then UIS.MouseIconEnabled=previousIcon end
	end
end
button(hud,"OpenBag",UDim2.fromOffset(12,130),UDim2.new(1,-24,0,22),"Bag [V]  ·  Heal [J]",toggle)
label(bag,"Title",UDim2.fromOffset(18,10),UDim2.new(1,-70,0,30),"SCAVENGER / YOUR STASH",green)
local close=button(bag,"Close",UDim2.new(1,-48,0,10),UDim2.fromOffset(32,30),"×",toggle);close.Modal=true
label(bag,"Rules",UDim2.fromOffset(18,48),UDim2.new(1,-36,0,48),"Find → Survive → Extract\nDeath drops your unsecured bag. Weapons stay yours.")
local scroll=Instance.new("ScrollingFrame");scroll.Name="Items";scroll.Position=UDim2.fromOffset(18,104);scroll.Size=UDim2.new(1,-36,0,228);scroll.BackgroundTransparency=1;scroll.BorderSizePixel=0;scroll.ScrollBarThickness=4;scroll.AutomaticCanvasSize=Enum.AutomaticSize.Y;scroll.CanvasSize=UDim2.new();scroll.Parent=bag
local items=label(scroll,"List",UDim2.new(),UDim2.new(1,-10,0,0),"");items.AutomaticSize=Enum.AutomaticSize.Y;items.TextYAlignment=Enum.TextYAlignment.Top;items.TextSize=14
local sell=button(bag,"Sell",UDim2.fromOffset(18,344),UDim2.new(1,-36,0,34),"Sell secured loot [Y]",function()net.Action:FireServer("Sell")end)
local data
local function heal()
	if not data then return end
	for _,id in ipairs({"bandage","medkit"}) do for _,item in ipairs(data.Unsecured) do if item.Id==id then net.Action:FireServer("Heal",id);return end end end
end
button(bag,"Heal",UDim2.fromOffset(18,385),UDim2.new(1,-36,0,30),"Use unsecured medical item [J]",heal)
local save=label(bag,"Save",UDim2.fromOffset(18,423),UDim2.new(1,-36,0,35),"");save.TextSize=12
local notice=panel("Notice",UDim2.new(0.5,0,1,-140),UDim2.new(0.7,0,0,64));notice.AnchorPoint=Vector2.new(0.5,1);notice.Visible=false
local msg=label(notice,"Message",UDim2.fromOffset(12,6),UDim2.new(1,-24,1,-12),"");msg.TextXAlignment=Enum.TextXAlignment.Center
local noticeUntil=0
local function render(d)
	data=d
	carried.Text=string.format("UNSECURED  %d / %d  ·  %d coins",d.Count,C.CarryLimit,d.UnsecuredValue)
	secured.Text="SECURED  "..d.SecuredValue.." coins"
	local lines={"UNSECURED — at risk"}
	for _,v in ipairs(d.Unsecured) do local def=C.Items[v.Id];table.insert(lines,string.format("%s ×%d  ·  %d coins",def.Name,v.Count,def.Value*v.Count)) end
	if #d.Unsecured==0 then table.insert(lines,"Empty — search a chest or medical case.") end
	table.insert(lines,"\nSECURED — safe between rounds")
	for _,v in ipairs(d.Secured) do local def=C.Items[v.Id];table.insert(lines,string.format("%s ×%d  ·  %d coins",def.Name,v.Count,def.Value*v.Count)) end
	if #d.Secured==0 then table.insert(lines,"Empty — extract or survive the timer.") end
	items.Text=table.concat(lines,"\n")
	sell.Text=d.Status=="Active" and "Extract before selling secured loot" or "Sell all secured loot: "..d.SecuredValue.." coins [Y]"
	save.Text=d.SessionOnly and "Studio test: stash and shop coins last for this play session." or
		(d.SaveStatus=="Save failed" and "SAVE FAILED — recent progress may not have saved." or
		(d.SaveStatus=="Saving" and "Saving stash and shop coins…" or "Stash and shop coins save to your Scavenger profile."))
	if d.Message then msg.Text=d.Message;notice.Visible=true;noticeUntil=os.clock()+7 end
end
net.Update.OnClientEvent:Connect(render)
UIS.InputBegan:Connect(function(input,processed)
	if processed then return end
	if input.KeyCode==Enum.KeyCode.V then toggle()
	elseif input.KeyCode==Enum.KeyCode.J then heal()
	elseif input.KeyCode==Enum.KeyCode.Y then net.Action:FireServer("Sell") end
end)
Run.RenderStepped:Connect(function()
	if bag.Visible and gui.Enabled then UIS.MouseBehavior=Enum.MouseBehavior.Default;UIS.MouseIconEnabled=true end
	if notice.Visible and os.clock()>noticeUntil then notice.Visible=false end
	if not data then return end
	local remaining=math.max(0,math.ceil(data.Deadline-workspace:GetServerTimeNow()))
	timer.Text=string.format("%s · %d:%02d",data.Phase,math.floor(remaining/60),remaining%60)
	if data.ExtractUntil then
		hint.Text="EXTRACTING: "..math.max(0,math.ceil(data.ExtractUntil-workspace:GetServerTimeNow())).."s — stay here"
	elseif data.Status=="Active" then hint.Text="Green beacons = extraction · one life"
	elseif data.Status=="Waiting" then hint.Text="Waiting for a start · 4 scavengers per round"
	else hint.Text=data.Status.." · next round soon" end
end)
-- Reliable initial snapshot even if the first server update preceded this LocalScript.
net.Action:FireServer("Sync")
task.delay(2,function()net.Action:FireServer("Sync")end)
