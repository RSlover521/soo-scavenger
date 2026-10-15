-- Shared camera owner. Participation attributes are written only by the server.
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local UIS=game:GetService("UserInputService")
local StarterGui=game:GetService("StarterGui")
local player=Players.LocalPlayer
local playerGui=player:WaitForChild("PlayerGui")
local cameraEvent=RS:WaitForChild("FirstPersonEvent")
-- A local, noninteractive subject detaches the camera even between characters.
local lobbySubject=Instance.new("Part");lobbySubject.Name="SOOLobbyCameraSubject";lobbySubject.Anchored=true;lobbySubject.CanCollide=false;lobbySubject.CanTouch=false;lobbySubject.CanQuery=false;lobbySubject.Transparency=1;lobbySubject.CFrame=CFrame.new(-0.842,125,84.499);lobbySubject.Parent=workspace
local gui=Instance.new("ScreenGui");gui.Name="SOOSpectatorHUD";gui.ResetOnSpawn=false;gui.DisplayOrder=50;gui.Enabled=false;gui.Parent=playerGui
local panel=Instance.new("Frame");panel.Name="Overlay";panel.AnchorPoint=Vector2.new(0.5,1);panel.Position=UDim2.new(0.5,0,1,-16);panel.Size=UDim2.new(1,-24,0,148);panel.BackgroundColor3=Color3.fromRGB(20,29,32);panel.BackgroundTransparency=0.08;panel.BorderSizePixel=0;panel.Parent=gui
local limit=Instance.new("UISizeConstraint");limit.MaxSize=Vector2.new(440,148);limit.Parent=panel
local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,8);corner.Parent=panel
local function label(name,y,height,value)
 local t=Instance.new("TextLabel");t.Name=name;t.Position=UDim2.fromOffset(12,y);t.Size=UDim2.new(1,-24,0,height);t.BackgroundTransparency=1;t.Font=Enum.Font.GothamMedium;t.TextSize=15;t.TextColor3=Color3.fromRGB(236,240,224);t.TextWrapped=true;t.Text=value;t.Parent=panel;return t
end
local indicator=label("Indicator",6,22,"SPECTATING");indicator.Font=Enum.Font.GothamBold;indicator.TextColor3=Color3.fromRGB(124,231,175)
local name=label("Target",29,32,"No active players remain")
local timer=label("Timer",63,20,"");timer.TextSize=13
local function button(name,x,value)
 local b=Instance.new("TextButton");b.Name=name;b.Position=UDim2.new(x,x==0 and 12 or 4,1,-56);b.Size=UDim2.new(0.5,-16,0,44);b.Text=value;b.Font=Enum.Font.GothamBold;b.TextSize=14;b.TextColor3=Color3.fromRGB(236,240,224);b.BackgroundColor3=Color3.fromRGB(43,64,63);b.BorderSizePixel=0;b.Parent=panel
 local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,6);c.Parent=b;return b
end
local previous=button("Previous",0,"‹ Previous [←]")
local nextButton=button("Next",0.5,"Next [→] ›")
local spectating=false;local target;local targets={};local saved;local controls
local sessionConnections={};local watched={};local hidden={};local revision=0
local focusedTarget
local function firstPerson()
 player.CameraMode=Enum.CameraMode.LockFirstPerson;player.CameraMinZoomDistance=0.5;player.CameraMaxZoomDistance=0.5
end
local function playing()
 local status=RS:GetAttribute("GameMode")=="Scavenger" and player:GetAttribute("ScavengerStatus") or player:GetAttribute("ClassicStatus")
 return status=="Active"
end
local blockedGuis={ScavengerMapHUD=true,ScavengerHUD=true,ScavengerMarketplace=true,WeaponShop=true,WeaponShopToggle=true,CustomMobileHotbar=true,BlasterGui=true,TouchGui=true}
local refresh
local function hide(object)
 if object:IsA("ScreenGui") and blockedGuis[object.Name] then
  if hidden[object]==nil then hidden[object]=object.Enabled end
  object.Enabled=false
 elseif object.Name=="TeamPicker" and object:IsA("GuiObject") then
  if hidden[object]==nil then hidden[object]=object.Visible end
  object.Visible=false
 end
end
local function living(p)
 if p==player or not p.Parent or p:GetAttribute("SOOSpectateEligible")~=true then return end
 local ch=p.Character;local h=ch and ch:FindFirstChildOfClass("Humanoid");local root=ch and ch:FindFirstChild("HumanoidRootPart")
 if h and h.Health>0 and root then return h,root end
end
refresh=function()
 targets={}
 for _,p in ipairs(Players:GetPlayers()) do
  local h=p.Character and p.Character:FindFirstChildOfClass("Humanoid")
  -- Eligibility may replicate before a streamed character. Request its server
  -- focus even while waiting for the root, so streaming cannot deadlock selection.
  if p~=player and p.Parent and p:GetAttribute("SOOSpectateEligible")==true and (not h or h.Health>0) then table.insert(targets,p) end
 end
 table.sort(targets,function(a,b)return a.UserId<b.UserId end)
 if not table.find(targets,target) then target=targets[1] end
 name.Text=target and (living(target) and target.DisplayName or "Loading "..target.DisplayName.."…") or "No active players remain"
 for _,b in ipairs({previous,nextButton}) do b.Active=#targets>1;b.AutoButtonColor=b.Active;b.TextTransparency=b.Active and 0 or 0.5 end
end
local function cycle(direction)
 if not spectating then return end
 refresh();if #targets==0 then return end
 local index=table.find(targets,target) or 1
 target=targets[(index-1+direction)%#targets+1];name.Text=target.DisplayName
end
previous.Activated:Connect(function()cycle(-1)end)
nextButton.Activated:Connect(function()cycle(1)end)
local function watch(p)
 if watched[p] then return end
 local connections={};watched[p]=connections
 table.insert(connections,p:GetAttributeChangedSignal("SOOSpectateEligible"):Connect(refresh))
 table.insert(connections,p.CharacterAdded:Connect(refresh))
 table.insert(connections,p.CharacterRemoving:Connect(function()if target==p then target=nil end end))
end
local function unwatch(p)
 for _,c in ipairs(watched[p] or {}) do c:Disconnect() end
 watched[p]=nil
end
local function ownHumanoid()
 return player.Character and player.Character:FindFirstChildOfClass("Humanoid")
end
local function restoreCamera()
 local camera=workspace.CurrentCamera
 if camera then
  camera.CameraType=Enum.CameraType.Custom
  local h=ownHumanoid()
  if h then camera.CameraSubject=h
  else
   camera.CameraSubject=lobbySubject
   camera.CameraType=Enum.CameraType.Scriptable
   camera.CFrame=CFrame.lookAt(Vector3.new(-0.842,140,104.499),Vector3.new(-0.842,125,84.499));camera.Focus=CFrame.new(-0.842,125,84.499)
  end
 end
end
local function stop()
 if not spectating then return end
 spectating=false;revision+=1
 Run:UnbindFromRenderStep("SOOSpectatorCamera")
 for _,c in ipairs(sessionConnections) do c:Disconnect() end;table.clear(sessionConnections)
 for p in pairs(watched) do unwatch(p) end
 target=nil;targets={};gui.Enabled=false
 focusedTarget=nil
 for object,value in pairs(hidden) do
  if object.Parent then if object:IsA("ScreenGui") then object.Enabled=value else object.Visible=value end end
 end
 table.clear(hidden)
 if controls then controls:Enable() end
 if saved then
  player.CameraMode=saved.Mode;player.CameraMinZoomDistance=saved.Min;player.CameraMaxZoomDistance=saved.Max
  UIS.MouseBehavior=saved.Mouse;UIS.MouseIconEnabled=saved.Icon
  pcall(function()StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack,saved.Backpack)end)
 end
 restoreCamera();saved=nil
 if playing() then firstPerson() end
end
local function start()
 if spectating then return end
 spectating=true;revision+=1
 local backpack=false;pcall(function()backpack=StarterGui:GetCoreGuiEnabled(Enum.CoreGuiType.Backpack)end)
 saved={Mode=player.CameraMode,Min=player.CameraMinZoomDistance,Max=player.CameraMaxZoomDistance,Mouse=UIS.MouseBehavior,Icon=UIS.MouseIconEnabled,Backpack=backpack}
 if controls then controls:Disable() end
 pcall(function()StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack,false)end)
 for _,object in ipairs(playerGui:GetDescendants()) do hide(object) end
 table.insert(sessionConnections,playerGui.DescendantAdded:Connect(hide))
 table.insert(sessionConnections,Players.PlayerAdded:Connect(function(p)watch(p);refresh()end))
 table.insert(sessionConnections,Players.PlayerRemoving:Connect(function(p)unwatch(p);if target==p then target=nil end end))
 table.insert(sessionConnections,UIS.InputBegan:Connect(function(input,processed)
  if processed or UIS:GetFocusedTextBox() then return end
  if input.KeyCode==Enum.KeyCode.Left then cycle(-1) elseif input.KeyCode==Enum.KeyCode.Right then cycle(1) end
 end))
 for _,p in ipairs(Players:GetPlayers()) do watch(p) end
 refresh();gui.Enabled=true
 Run:BindToRenderStep("SOOSpectatorCamera",Enum.RenderPriority.Camera.Value+1,function()
  if not spectating then return end
  refresh()
  player.CameraMode=Enum.CameraMode.Classic;player.CameraMaxZoomDistance=14;player.CameraMinZoomDistance=14
  UIS.MouseBehavior=Enum.MouseBehavior.Default;UIS.MouseIconEnabled=true
  local h=ownHumanoid();if h then h:UnequipTools() end
  for object in pairs(hidden) do if object.Parent then hide(object) end end
  local camera=workspace.CurrentCamera
  local subject;if target then subject=living(target) end
  if focusedTarget~=target then
   focusedTarget=target;cameraEvent:FireServer(target and target.UserId or nil)
  end
  if camera then
   if subject then camera.CameraType=Enum.CameraType.Custom;camera.CameraSubject=subject
   else
    camera.CameraType=Enum.CameraType.Scriptable
    camera.CameraSubject=h or lobbySubject
    camera.CFrame=CFrame.lookAt(Vector3.new(-0.842,140,104.499),Vector3.new(-0.842,125,84.499));camera.Focus=CFrame.new(-0.842,125,84.499)
   end
  end
  local round=RS:GetAttribute("GameMode")=="Scavenger" and RS:FindFirstChild("Scavenger") or RS:FindFirstChild("TDM")
  local remaining=math.max(0,math.ceil((round and round:GetAttribute("Deadline") or 0)-workspace:GetServerTimeNow()))
  timer.Text=string.format("Round remaining  %d:%02d",math.floor(remaining/60),remaining%60)
 end)
end
local function sync()
 if player:GetAttribute("SOOSpectating")==true then
  task.defer(function()if player:GetAttribute("SOOSpectating")==true then start() end end)
 else stop() end
end
player:GetAttributeChangedSignal("SOOSpectating"):Connect(sync)
-- Either participation or spectator attributes may arrive first on deployment.
for _,attribute in ipairs({"ScavengerStatus","ClassicStatus"}) do
 player:GetAttributeChangedSignal(attribute):Connect(function()
  if not spectating and not player:GetAttribute("SOOSpectating") and playing() then firstPerson() end
 end)
end
-- A permanent local lifecycle hook also restores the subject if a round ended
-- while the character was absent. Target/input/render hooks exist only in-session.
player.CharacterAdded:Connect(function(ch)
 local token=revision
 task.spawn(function()
  local h=ch:WaitForChild("Humanoid",10)
  if h and player.Character==ch and token==revision and not spectating then restoreCamera() end
 end)
end)
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()if not spectating then restoreCamera() end end)
cameraEvent.OnClientEvent:Connect(function()
 if spectating or player:GetAttribute("SOOSpectating") then
  -- Round deployment can replicate its event just before the spectator flag.
  task.defer(function()if not spectating and not player:GetAttribute("SOOSpectating") and playing() then firstPerson() end end)
  return
 end
 firstPerson()
end)
task.spawn(function()
 local module=player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule",10)
 if module then
  local ok,result=pcall(function()return require(module):GetControls()end)
  if ok then controls=result;if spectating then controls:Disable() end end
 end
end)
sync()
