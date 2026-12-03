-- StarterPlayer.StarterPlayerScripts.MapClient
local RS=game:GetService("ReplicatedStorage")
if RS:GetAttribute("GameMode")~="Scavenger" then return end
local Players=game:GetService("Players")
local UIS=game:GetService("UserInputService")
local Run=game:GetService("RunService")
local GS=game:GetService("GuiService")
local CAS=game:GetService("ContextActionService")
local Tween=game:GetService("TweenService")
local player=Players.LocalPlayer
local pg=player:WaitForChild("PlayerGui")
local package=RS:WaitForChild("Scavenger")
local C=require(package:WaitForChild("MapConfig"))
local M=require(package:WaitForChild("MapCoordinates"))
if not C.Enabled then return end
local registry=package:WaitForChild("MapMarkers")
local connections={};local markers={};local open=false;local zoom=1
local center=(C.Min+C.Max)/2;local span=C.Max-C.Min
local previousMouse,previousIcon,previousSelection;local drag
local gamepadPan=Vector2.zero;local deathConnection,characterConnection
local bg=Color3.fromRGB(20,29,32);local text=Color3.fromRGB(236,240,224)
local green=Color3.fromRGB(124,231,175);local muted=Color3.fromRGB(153,174,177)
local function connect(signal,callback)
	local connection=signal:Connect(callback);table.insert(connections,connection);return connection
end
local function make(class,parent,name,props)
	local o=Instance.new(class);o.Name=name
	for key,value in props or {} do o[key]=value end
	o.Parent=parent;return o
end
local function label(parent,name,value,pos,size,color)
	return make("TextLabel",parent,name,{Text=value,Position=pos,Size=size,BackgroundTransparency=1,Font=Enum.Font.GothamMedium,TextSize=12,TextColor3=color or text,TextWrapped=true})
end
local function style(frame)
	make("UICorner",frame,"Corners",{CornerRadius=UDim.new(0,8)})
	make("UIStroke",frame,"Border",{Color=Color3.fromRGB(63,89,85),Thickness=1})
end
local function button(parent,name,value,pos,size,callback)
	local b=make("TextButton",parent,name,{Text=value,Position=pos,Size=size,BackgroundColor3=Color3.fromRGB(43,64,63),BorderSizePixel=0,TextColor3=text,TextSize=14,Font=Enum.Font.GothamBold,Selectable=true})
	style(b);connect(b.Activated,callback);return b
end
local gui=make("ScreenGui",pg,"ScavengerMapHUD",{ResetOnSpawn=false,DisplayOrder=18,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
local mini=make("Frame",gui,"Minimap",{BackgroundColor3=bg,BorderSizePixel=0,AnchorPoint=Vector2.new(1,0)})
style(mini)
local miniTitle=label(mini,"Title","FIELD MAP  ·  N ↑",UDim2.fromOffset(6,2),UDim2.new(1,-12,0,22),green)
local miniSlot=make("Frame",mini,"MapSlot",{Position=UDim2.fromOffset(6,26),BackgroundTransparency=1})
-- Only the small map is circular; keep its labels and the full map outside this mask.
local miniMask=make("CanvasGroup",miniSlot,"CircularMask",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1})
make("UICorner",miniMask,"Circle",{CornerRadius=UDim.new(0.5,0)})
local setOpen,refreshView,layout
local access=button(mini,"OpenMap","Map [M]",UDim2.new(0,6,1,-50),UDim2.new(1,-12,0,44),function()setOpen(not open)end)
local overlay=make("Frame",gui,"WorldMap",{Size=UDim2.fromScale(1,1),BackgroundColor3=bg,BackgroundTransparency=0.02,BorderSizePixel=0,Visible=false,Active=true,ZIndex=5})
local title=label(overlay,"Title","SOO / FIELD MAP",UDim2.fromOffset(16,6),UDim2.new(1,-84,0,44),green);title.Font=Enum.Font.GothamBold;title.TextSize=18;title.TextXAlignment=Enum.TextXAlignment.Left
local close=button(overlay,"Close","×",UDim2.new(1,-60,0,6),UDim2.fromOffset(44,44),function()setOpen(false)end);close.Modal=true
local fullSlot=make("Frame",overlay,"MapSlot",{Position=UDim2.fromOffset(12,56),Size=UDim2.new(1,-24,1,-172),BackgroundColor3=Color3.fromRGB(11,18,20),BorderSizePixel=0,ClipsDescendants=true})
style(fullSlot)
local status=label(overlay,"Coordinates","",UDim2.new(0,16,1,-112),UDim2.new(1,-32,0,24),muted)
local legend=label(overlay,"Legend","▲ You   E Your exit   + Medical   X Excavation   ◆ Landmark   ! Boss   L Cache",UDim2.new(0,16,1,-86),UDim2.new(1,-32,0,32));legend.TextSize=12
local minus=button(overlay,"ZoomOut","−",UDim2.new(0.5,-146,1,-50),UDim2.fromOffset(44,44),function()zoom=math.max(1,zoom/1.4);refreshView()end)
local reset=button(overlay,"Reset","Fit world",UDim2.new(0.5,-94,1,-50),UDim2.fromOffset(136,44),function()zoom=1;center=(C.Min+C.Max)/2;refreshView()end)
local plus=button(overlay,"ZoomIn","+",UDim2.new(0.5,50,1,-50),UDim2.fromOffset(44,44),function()zoom=math.min(C.MaxZoom,zoom*1.4);refreshView()end)
local recenter=button(overlay,"Locate","You",UDim2.new(0.5,102,1,-50),UDim2.fromOffset(44,44),function()
	local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if root then center=Vector2.new(root.Position.X,root.Position.Z);zoom=math.max(2,zoom);refreshView() end
end)
local buttons={close,minus,reset,plus,recenter}
for i,b in buttons do b.NextSelectionLeft=buttons[(i-2)%#buttons+1];b.NextSelectionRight=buttons[i%#buttons+1];b.NextSelectionUp=close;b.NextSelectionDown=reset end
-- One renderer is moved between views; geometry and markers are never rebuilt on toggle.
local canvas=make("Frame",miniMask,"Canvas",{Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.fromRGB(11,18,20),BorderSizePixel=0,ClipsDescendants=true})
local viewport=make("ViewportFrame",canvas,"WorldGeometry",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Ambient=Color3.fromRGB(180,190,180),LightColor=Color3.fromRGB(190,190,175),LightDirection=Vector3.new(0,-1,0)})
local camera=make("Camera",viewport,"MapCamera",{FieldOfView=1,FieldOfViewMode=Enum.FieldOfViewMode.Vertical});viewport.CurrentCamera=camera
local artwork=make("ImageLabel",canvas,"Artwork",{BackgroundTransparency=1,Image=C.Image,Visible=C.Image~="",ZIndex=1})
if C.Image=="" then
	local geometry=package:WaitForChild("MapGeometry",15)
	if geometry then geometry:Clone().Parent=viewport else label(canvas,"MissingArt","Map artwork unavailable",UDim2.new(),UDim2.fromScale(1,1),muted) end
else viewport.Visible=false end
for i=1,3 do
	make("Frame",canvas,"GridX"..i,{Position=UDim2.fromScale(i/4,0),Size=UDim2.new(0,1,1,0),BackgroundColor3=muted,BackgroundTransparency=0.9,BorderSizePixel=0,ZIndex=2})
	make("Frame",canvas,"GridZ"..i,{Position=UDim2.fromScale(0,i/4),Size=UDim2.new(1,0,0,1),BackgroundColor3=muted,BackgroundTransparency=0.9,BorderSizePixel=0,ZIndex=2})
end
local north=label(miniSlot,"North","N ↑",UDim2.new(1,-36,0,4),UDim2.fromOffset(32,22),green);north.ZIndex=4
local scale=label(miniSlot,"Scale","",UDim2.new(0,6,1,-22),UDim2.fromOffset(110,20),muted);scale.TextXAlignment=Enum.TextXAlignment.Left;scale.ZIndex=4
local you=label(canvas,"Player","▲",UDim2.new(),UDim2.fromOffset(24,24),green);you.TextSize=23;you.Font=Enum.Font.GothamBold;you.AnchorPoint=Vector2.new(0.5,0.5);you.ZIndex=6
you.TextStrokeColor3=bg;you.TextStrokeTransparency=0
local tip=label(canvas,"Tooltip","",UDim2.fromOffset(8,28),UDim2.new(1,-16,0,26),text);tip.BackgroundColor3=bg;tip.BackgroundTransparency=0.12;tip.Visible=false;tip.ZIndex=7
local function blocked()
	return not gui.Enabled or player:GetAttribute("SOOSpectating")==true or pg:GetAttribute("ScavengerLobbyOpen")==true or pg:GetAttribute("ScavengerWeaponShopOpen")==true or pg:GetAttribute("ScavengerMissionsOpen")==true or pg:GetAttribute("ScavengerInventoryOpen")==true or pg:GetAttribute("ScavengerHelpOpen")==true or pg:GetAttribute("ScavengerBoardOpen")==true or pg:GetAttribute("ScavengerResultsOpen")==true or GS.MenuIsOpen
end
local function playingRoot()
	local ch=player.Character;local root=ch and ch:FindFirstChild("HumanoidRootPart");local h=ch and ch:FindFirstChildOfClass("Humanoid")
	return root and h and h.Health>0 and root or nil
end
refreshView=function()
	if open then
		span=M.FitSpan(fullSlot.AbsoluteSize,zoom);center=M.ClampCenter(center,span)
	else
		span=Vector2.new(C.MinimapSpan,C.MinimapSpan)
		local root=playingRoot()
		if root and root.Position.Y>=C.PlayableY.X and root.Position.Y<=C.PlayableY.Y then center=Vector2.new(root.Position.X,root.Position.Z)
		else span=M.FitSpan(miniSlot.AbsoluteSize,1);center=(C.Min+C.Max)/2 end
	end
	camera.CFrame=M.ViewCamera(center,span)
	local topLeft=M.WorldToView(M.NormalizedToWorld(Vector2.zero),center,span)
	artwork.Position=UDim2.fromScale(topLeft.X,topLeft.Y)
	artwork.Size=UDim2.fromScale((C.Max.X-C.Min.X)/span.X,(C.Max.Y-C.Min.Y)/span.Y)
	scale.Text=string.format("%d studs across",math.floor(span.X+0.5))
end
setOpen=function(value)
	if value==open or (value and blocked()) then return end
	open=value;drag=nil;tip.Visible=false
	pg:SetAttribute("ScavengerMapOpen",open)
	if open then
		previousMouse=UIS.MouseBehavior;previousIcon=UIS.MouseIconEnabled;previousSelection=GS.SelectedObject
		zoom=1;center=(C.Min+C.Max)/2;overlay.Visible=true
		canvas.Parent=fullSlot;north.Parent=canvas;scale.Parent=canvas;mini.Visible=false
		if UIS:GetLastInputType().Name:find("Gamepad") then GS.SelectedObject=close end
		if not GS.ReducedMotionEnabled then overlay.BackgroundTransparency=0.35;Tween:Create(overlay,TweenInfo.new(0.14),{BackgroundTransparency=0.02}):Play() end
		CAS:BindActionAtPriority("SOOMapBlockFire",function()return Enum.ContextActionResult.Sink end,false,3000,Enum.UserInputType.MouseButton1,Enum.UserInputType.MouseButton2,Enum.KeyCode.ButtonR2,Enum.KeyCode.ButtonL2)
		CAS:BindActionAtPriority("SOOMapPan",function(_,state,input)
			gamepadPan=state==Enum.UserInputState.End and Vector2.zero or Vector2.new(input.Position.X,-input.Position.Y)
			return Enum.ContextActionResult.Sink
		end,false,3000,Enum.KeyCode.Thumbstick2)
	else
		overlay.Visible=false;canvas.Parent=miniMask;north.Parent=miniSlot;scale.Parent=miniSlot;mini.Visible=not blocked()
		CAS:UnbindAction("SOOMapBlockFire")
		CAS:UnbindAction("SOOMapPan");gamepadPan=Vector2.zero
		if GS.SelectedObject and GS.SelectedObject:IsDescendantOf(overlay) then GS.SelectedObject=previousSelection and previousSelection.Parent and previousSelection or nil end
		if not player:GetAttribute("SOOSpectating") and not pg:GetAttribute("ScavengerInventoryOpen") and gui.Enabled then
			UIS.MouseBehavior=previousMouse or Enum.MouseBehavior.Default
			if previousIcon~=nil then UIS.MouseIconEnabled=previousIcon end
		end
	end
	refreshView()
end
layout=function()
	local size=gui.AbsoluteSize;if size.X<=0 or size.Y<=0 then return end
	fullSlot.Size=UDim2.new(1,-24,1,size.Y<420 and -144 or -172)
	status.Visible=size.Y>=420
	local compact=size.X<650 or size.Y<420
	local side=compact and 124 or 164
	local y=12
	local hud=pg:FindFirstChild("ScavengerHUD")
	local notice=hud and hud:FindFirstChild("Notice")
	local crowded=(notice and notice.Visible and size.Y<420) or (pg:GetAttribute("ScavengerBossVisible") and size.X<1100)
	local collapsed=crowded and size.Y<420
	if crowded and size.X>=520 then y=122 end
	if size.X<520 then
		local summary=hud and hud:FindFirstChild("Summary")
		y=summary and summary.Position.Y.Offset+summary.Size.Y.Offset+12 or 248
		if notice and notice.Visible then y=math.max(y,notice.Position.Y.Offset+notice.Size.Y.Offset+12) end
	end
	mini.Size=UDim2.fromOffset(side+12,side+82);mini.Position=UDim2.new(1,-12,0,y)
	miniSlot.Size=UDim2.fromOffset(side,side)
	miniSlot.Visible=not collapsed;miniTitle.Visible=not collapsed
	if collapsed then
		mini.Size=UDim2.fromOffset(side+12,56)
		access.Position=UDim2.fromOffset(6,6)
	else access.Position=UDim2.new(0,6,1,-50) end
	-- On very small screens, use a smaller map while keeping the 44px access control.
	local bottom=size.Y-100
	local docked=false
	local objectiveTop=pg:GetAttribute("ScavengerObjectiveTop")
	if size.X<520 and type(objectiveTop)=="number" and objectiveTop>=0 then bottom=math.min(bottom,objectiveTop-12) end
	if not collapsed and y+side+82>bottom then
		if bottom-y<146 then
			miniSlot.Visible=false;miniTitle.Visible=false;mini.Size=UDim2.fromOffset(side+12,56);access.Position=UDim2.fromOffset(6,6)
			if size.X<520 then
				docked=true;mini.Position=UDim2.new(1,-12,1,-56);mini.Size=UDim2.fromOffset(44,44);access.Position=UDim2.fromOffset(0,0);access.Size=UDim2.fromOffset(44,44)
			end
		else side=math.max(64,bottom-y-82);mini.Size=UDim2.fromOffset(side+12,side+82);miniSlot.Size=UDim2.fromOffset(side,side) end
	end
	if not docked then access.Size=UDim2.new(1,-12,0,44) end
	local binding=UIS:GetLastInputType().Name:find("Gamepad") and C.GamepadKey.Name:gsub("Button","") or C.ToggleKey.Name
	access.Text=docked and "Map" or (UIS.TouchEnabled and not UIS:GetLastInputType().Name:find("Gamepad") and "Map" or ("Map ["..binding.."]"))
	refreshView()
end
local function addMarker(proxy)
	local kind=proxy:GetAttribute("Kind")
	if not M.AllowedMarker(kind,proxy:GetAttribute("Personal")) then return end
	if markers[proxy] then return end
	local icon=make("TextButton",canvas,proxy.Name,{Size=UDim2.fromOffset(24,24),AnchorPoint=Vector2.new(0.5,0.5),BackgroundColor3=bg,BackgroundTransparency=0.12,BorderSizePixel=0,TextSize=16,Font=Enum.Font.GothamBold,ZIndex=5,Selectable=false,Visible=false,AutoButtonColor=false})
	style(icon)
	local own={}
	local function hint() if open and icon.Visible then tip.Text=proxy:GetAttribute("Label") or "Landmark";tip.Visible=true end end
	table.insert(own,icon.MouseEnter:Connect(hint));table.insert(own,icon.MouseLeave:Connect(function()tip.Visible=false end));table.insert(own,icon.Activated:Connect(hint))
	markers[proxy]={Icon=icon,Connections=own}
end
local function removeMarker(proxy)
	local record=markers[proxy];if not record then return end
	for _,c in record.Connections do c:Disconnect() end
	record.Icon:Destroy();markers[proxy]=nil;tip.Visible=false
end
for _,proxy in registry:GetChildren() do addMarker(proxy) end
connect(registry.ChildAdded,addMarker);connect(registry.ChildRemoved,removeMarker)
connect(UIS.InputBegan,function(input,processed)
	if processed or UIS:GetFocusedTextBox() then return end
	if input.KeyCode==C.ToggleKey or input.KeyCode==C.GamepadKey then setOpen(not open)
	elseif open and (input.KeyCode==C.CloseGamepadKey or input.KeyCode==Enum.KeyCode.Escape) then setOpen(false) end
end)
-- Dragging works with one finger or mouse; the same zoom buttons work on all devices.
connect(canvas.InputBegan,function(input)
	if not open then return end
	if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
		drag={Input=input,Position=Vector2.new(input.Position.X,input.Position.Y),Center=center}
	end
end)
connect(UIS.InputChanged,function(input,processed)
	if not open then return end
	if input.UserInputType==Enum.UserInputType.MouseWheel and not processed then
		local point=UIS:GetMouseLocation();local inset=GS:GetGuiInset();local pos=fullSlot.AbsolutePosition
		point-=inset
		if point.X>=pos.X and point.Y>=pos.Y and point.X<=pos.X+fullSlot.AbsoluteSize.X and point.Y<=pos.Y+fullSlot.AbsoluteSize.Y then zoom=math.clamp(zoom*1.2^input.Position.Z,1,C.MaxZoom);refreshView() end
	end
	if drag and (input==drag.Input or (drag.Input.UserInputType==Enum.UserInputType.MouseButton1 and input.UserInputType==Enum.UserInputType.MouseMovement)) then
		local delta=Vector2.new(input.Position.X,input.Position.Y)-drag.Position
		local size=fullSlot.AbsoluteSize
		center=drag.Center-Vector2.new(delta.X/math.max(size.X,1)*span.X,delta.Y/math.max(size.Y,1)*span.Y);refreshView()
	end
end)
connect(UIS.InputEnded,function(input)if drag and input==drag.Input then drag=nil end end)
connect(UIS.WindowFocusReleased,function()drag=nil end)
connect(UIS.LastInputTypeChanged,function(kind)layout();if open and kind.Name:find("Gamepad") then GS.SelectedObject=close end end)
connect(gui:GetPropertyChangedSignal("AbsoluteSize"),layout)
connect(gui:GetPropertyChangedSignal("Enabled"),function()if not gui.Enabled then setOpen(false)end end)
connect(player:GetAttributeChangedSignal("SOOSpectating"),function()if blocked()then setOpen(false)end;mini.Visible=not blocked() and not open end)
connect(pg:GetAttributeChangedSignal("ScavengerInventoryOpen"),function()if blocked()then setOpen(false)end;mini.Visible=not blocked() and not open end)
connect(pg:GetAttributeChangedSignal("ScavengerMapRequested"),function()setOpen(true)end)
local function watchCharacter(ch)
	if deathConnection then deathConnection:Disconnect();deathConnection=nil end
	if characterConnection then characterConnection:Disconnect();characterConnection=nil end
	local function bind(h)
		if not h:IsA("Humanoid") then return end
		if characterConnection then characterConnection:Disconnect();characterConnection=nil end
		deathConnection=h.Died:Connect(function()you.Visible=false;setOpen(false)end)
	end
	local h=ch:FindFirstChildOfClass("Humanoid")
	if h then bind(h) else characterConnection=ch.ChildAdded:Connect(bind) end
	refreshView()
end
connect(player.CharacterRemoving,function()
	if deathConnection then deathConnection:Disconnect();deathConnection=nil end
	if characterConnection then characterConnection:Disconnect();characterConnection=nil end
	you.Visible=false;setOpen(false)
end)
connect(player.CharacterAdded,watchCharacter)
if player.Character then watchCharacter(player.Character) end
connect(GS.MenuOpened,function()setOpen(false)end)
local elapsed,markerElapsed,layoutElapsed=0,0,0
connect(Run.Heartbeat,function(dt)
	elapsed+=dt;markerElapsed+=dt;layoutElapsed+=dt
	if blocked() then if open then setOpen(false)end;mini.Visible=false;return end
	mini.Visible=not open
	if open and gamepadPan.Magnitude>0.15 then center+=gamepadPan*span.Y*dt*0.6;refreshView() end
	if layoutElapsed>=0.5 then layoutElapsed=0;layout() end
	if elapsed<C.PlayerUpdateSeconds then return end;elapsed=0
	local root=playingRoot();refreshView()
	local valid=root and root.Position.Y>=C.PlayableY.X and root.Position.Y<=C.PlayableY.Y
	you.Visible=false
	if valid then
		local uv=M.WorldToView(root.Position,center,span);local _,inside=M.WorldToNormalized(root.Position,false)
		-- Out-of-region positions are reported explicitly instead of showing a false location.
		you.Visible=inside and uv.X>=0 and uv.X<=1 and uv.Y>=0 and uv.Y<=1
		you.Position=UDim2.fromScale(uv.X,uv.Y);you.Rotation=M.FacingDegrees(root.CFrame.LookVector)
		status.Text=string.format("NORTH UP  ·  X %.0f / Z %.0f  ·  %s",root.Position.X,root.Position.Z,inside and ("Zoom "..string.format("%.1f×",zoom)) or "Outside mapped grounds")
		miniTitle.Text=inside and "FIELD MAP  ·  N ↑" or "OUTSIDE MAP"
	else status.Text="SAFE AREA / NO FIELD POSITION  ·  NORTH UP";miniTitle.Text="FIELD OVERVIEW" end
	if markerElapsed<C.MarkerUpdateSeconds then return end;markerElapsed=0
	for proxy,record in markers do
		local p=proxy:GetAttribute("Position");local kind=C.Kinds[proxy:GetAttribute("Kind")]
		local discovered=pg:GetAttribute("MapDiscovered_"..(proxy:GetAttribute("Id") or ""))==true or player:GetAttribute("MapDiscovered_"..(proxy:GetAttribute("Id") or ""))==true
		local visible=p and kind and M.AllowedMarker(proxy:GetAttribute("Kind"),proxy:GetAttribute("Personal")) and M.ShouldShow(proxy:GetAttribute("Visibility"),discovered,proxy:GetAttribute("Enabled"))
		if visible then
			local uv=M.WorldToView(p,center,span);local _,inside=M.WorldToNormalized(p,false)
			visible=inside and uv.X>0.03 and uv.X<0.97 and uv.Y>0.04 and uv.Y<0.96
			record.Icon.Position=UDim2.fromScale(uv.X,uv.Y);record.Icon.Text=kind.Symbol;record.Icon.TextColor3=kind.Color
		end
		record.Icon.Visible=visible==true
	end
end)
-- The Roblox first-person camera may relock the cursor after an input frame.
Run:BindToRenderStep("SOOMapCursor",Enum.RenderPriority.Camera.Value+2,function()
	if open then UIS.MouseBehavior=Enum.MouseBehavior.Default;UIS.MouseIconEnabled=true end
end)
local cleaned=false
local function cleanup()
	if cleaned then return end;cleaned=true;setOpen(false)
	Run:UnbindFromRenderStep("SOOMapCursor");CAS:UnbindAction("SOOMapBlockFire")
	CAS:UnbindAction("SOOMapPan")
	if deathConnection then deathConnection:Disconnect() end
	if characterConnection then characterConnection:Disconnect() end
	for _,c in connections do c:Disconnect()end
	for proxy in markers do removeMarker(proxy) end
	pg:SetAttribute("ScavengerMapOpen",false)
	if gui.Parent then gui:Destroy()end
end
connect(script.Destroying,cleanup);connect(gui.Destroying,cleanup)
layout();refreshView()
