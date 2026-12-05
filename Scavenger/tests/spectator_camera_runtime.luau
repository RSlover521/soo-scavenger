-- Actual shared camera owner, isolated flight dependency (its math/input is
-- exercised separately by flight_runtime). No rendering/network claims.
do
 queue={}
 for _,p in ipairs(Players:GetPlayers()) do p.Parent=nil end
 Players.PlayerAdded=signal();Players.PlayerRemoving=signal()
 RS:SetAttribute('GameMode','Scavenger')
 local function dim(a,b,c,d)return {X={Scale=a,Offset=b},Y={Scale=c,Offset=d}}end
 local enums=env.Enum
 enums.CameraMode={Classic='Classic',LockFirstPerson='FirstPerson'}
 enums.CameraType={Custom='Custom',Scriptable='Scriptable'}
 enums.RenderPriority={Camera={Value=200}};enums.CoreGuiType={Backpack='Backpack'}
 enums.ContextActionResult={Sink='Sink',Pass='Pass'}
 enums.UserInputState={Begin='Begin',End='End',Cancel='Cancel'}
 enums.ContextActionPriority={High={Value=3000}}
 for _,key in ipairs({'Left','Right','F','DPadLeft','DPadRight','DPadUp'})do enums.KeyCode[key]=key end
 local input=object('UserInputService');input.InputBegan=signal();input.MouseBehavior='LockCenter';input.MouseIconEnabled=false
 function input:GetFocusedTextBox()return self.Focused end
 services.UserInputService=input
 local prompts={Enabled=true};services.ProximityPromptService=prompts
 local actions={};local cas={}
 function cas:BindActionAtPriority(key,fn,_,_,...)actions[key]={Callback=fn,Keys={...}}end
 function cas:UnbindAction(key)actions[key]=nil end
 services.ContextActionService=cas
 local function pad(key)
  for action,binding in pairs(actions)do
   if table.find(binding.Keys,key)then binding.Callback(action,'Begin',{KeyCode=key});return end
  end
  error('Unbound controller control '..key)
 end
 local starter={Enabled=true};services.StarterGui=starter
 function starter:GetCoreGuiEnabled()return self.Enabled end
 function starter:SetCoreGuiEnabled(_,value)self.Enabled=value end
 local binds={};local bindCalls=0;local enabled=true
 function Run:BindToRenderStep(key,_,fn)binds[key]=fn;bindCalls+=1 end
 function Run:UnbindFromRenderStep(key)binds[key]=nil end
 local controls={Disable=function()enabled=false end,Enable=function()enabled=true end}
 local me=player();Players.LocalPlayer=me;local pg=object('PlayerGui','PlayerGui',me)
 me.CameraMode='FirstPerson';me.CameraMinZoomDistance=0.5;me.CameraMaxZoomDistance=0.5
 object('PlayerScripts','PlayerScripts',me);object('ModuleScript','PlayerModule',me.PlayerScripts)
 local ui=object('ScreenGui','ScavengerHUD',pg);ui.Enabled=true
 local hotbar=object('ScreenGui','CustomMobileHotbar',pg);hotbar.Enabled=false
 local camera=object('Camera');camera.CameraType='Custom';camera.CameraSubject=me.Character.Humanoid
 camera.CFrame=cf(10,20,30);camera.FieldOfView=45;camera.ViewportSize={X=1280,Y=720};workspace.CurrentCamera=camera
 local a=player();local b=player();a.DisplayName='Alpha';b.DisplayName='Bravo'
 a:SetAttribute('SOOSpectateEligible',true);b:SetAttribute('SOOSpectateEligible',true)
 local head=object('Part','Head',a.Character);head.CFrame=cf(100,50,20);head.LocalTransparencyModifier=0.25
 local accessory=object('Accessory','Hat',a.Character);local handle=object('Part','Handle',accessory);handle.LocalTransparencyModifier=0
 local rogue=player();rogue.DisplayName='Ineligible';rogue:SetAttribute('SOOSpectateEligible',false)
 function methods:FindFirstAncestorOfClass(class)
  local parent=self.Parent;while parent do if parent:IsA(class)then return parent end;parent=parent.Parent end
 end
 local flight={Starts=0,Stops=0,Active=false}
 function flight:Start(frame)self.Starts+=1;self.Active=true;self.Frame=frame;input.MouseBehavior='Default';input.MouseIconEnabled=true end
 function flight:Stop()if self.Active then self.Stops+=1;self.Active=false end end
 function flight:Step()return self.Frame end
 function flight:GetSpeed()return 40 end
 local flightModule=net:FindFirstChild('SpectatorFlight')or object('ModuleScript','SpectatorFlight',net)
 RS.FirstPersonEvent.Requests={};RS.FirstPersonEvent.OnClientEvent=signal()
 workspace.StreamingEnabled=true;me.StreamRequests={}
 function me:RequestStreamAroundAsync(position,timeout)table.insert(self.StreamRequests,{Position=position,Timeout=timeout})end
 loadSource('integrations/StarterPlayer.StarterPlayerScripts.FirstPersonCameraClient.luau',{
  require=function(module)
   if module==net.UI then return moduleValues.UI end
   if module==flightModule then return {new=function()return flight end}end
   return {GetControls=function()return controls end}
  end,
  Instance={new=function(class)local o=object(class);o.Activated=signal();o.Enabled=true
   for _,name in ipairs({"MouseEnter","MouseLeave","SelectionGained","SelectionLost"}) do o[name]=signal() end
   return o end},
  UDim2={new=dim,fromOffset=function(x,y)return dim(0,x,0,y)end},UDim={new=function(s,o)return {Scale=s,Offset=o}end},
  Vector2={new=function(x,y)return {X=x,Y=y}end},CFrame={new=cf,lookAt=function(pos)return cf(pos)end}})
 local overlay=pg.SOOSpectatorHUD;local panel=overlay.Overlay
 local function render()binds.SOOSpectatorCamera(1/60)end
 check('normal player camera controls and HUD untouched by spectator initialization',camera.CameraSubject==me.Character.Humanoid and enabled and prompts.Enabled and not overlay.Enabled and bindCalls==0)
 me:SetAttribute('SOOSpectating',true);advance(0.001);render()
 check('spectator defaults to detached Free-Roam with exact indicator and no target name',overlay.Enabled and panel.Indicator.Text=='SPECTATOR MODE' and panel.Target.Text=='Free-Roam' and camera.CameraType=='Scriptable' and camera.CFrame.Position.X==10 and flight.Active)
 check('spectator hides gameplay HUD disables movement prompts backpack and normalizes FOV',not ui.Enabled and not hotbar.Enabled and not enabled and not prompts.Enabled and not starter.Enabled and camera.FieldOfView==70)
 render();check('free streaming requests are local bounded and do not repeat every frame',#me.StreamRequests==1 and me.StreamRequests[1].Timeout==2)
 panel.Mode.Activated:Fire();render()
 check('watch button enters head-based first person and displays Watching DisplayName immediately',panel.Target.Text=='Watching Alpha' and camera.CameraType=='Scriptable' and math.abs(camera.CFrame.Position.Y-50.15)<0.001 and not flight.Active)
 check('perspective hides target head and accessories locally to prevent clipping',head.LocalTransparencyModifier==1 and handle.LocalTransparencyModifier==1)
 panel.Next.Activated:Fire()
 check('Next immediately updates Watching name and restores previous target visibility',panel.Target.Text=='Watching Bravo' and head.LocalTransparencyModifier==0.25 and handle.LocalTransparencyModifier==0)
 render()
 check('perspective missing head uses root fallback and sends only selected target UserId',camera.CFrame.Position.Y==b.Character.HumanoidRootPart.Position.Y+1.5 and RS.FirstPersonEvent.Requests[#RS.FirstPersonEvent.Requests][1]==b.UserId)
 panel.Previous.Activated:Fire();render()
 check('Previous wraps to server-eligible participant',panel.Target.Text=='Watching Alpha')
 pad('DPadRight');check('controller next target is functional',panel.Target.Text=='Watching Bravo')
 pad('DPadLeft');check('controller previous target is functional',panel.Target.Text=='Watching Alpha')
 input.InputBegan:Fire({KeyCode='Right'},false);render()
 check('keyboard arrow cycles living target',panel.Target.Text=='Watching Bravo')
 input.Focused=true;input.InputBegan:Fire({KeyCode='Left'},false);input.Focused=nil
 input.InputBegan:Fire({KeyCode='F'},true)
 check('chat and processed keyboard input cannot change spectator target or mode',panel.Target.Text=='Watching Bravo')
 b.DisplayName='';render()
 check('empty DisplayName falls back to Roblox username',panel.Target.Text=='Watching '..b.Name)
 b:SetAttribute('SOOSpectateEligible',false)
 check('target elimination or extraction updates label synchronously',panel.Target.Text=='Watching Alpha')
 render();a.Character.Humanoid.Health=0;render()
 check('no living targets returns to free flight and clears watched name',panel.Target.Text=='Free-Roam' and flight.Active and not panel.Next.Active and not panel.Mode.Active)
 b:SetAttribute('SOOSpectateEligible',true);b.DisplayName='Bravo';pad('DPadUp');render()
 check('controller mode action enters player perspective',panel.Target.Text=='Watching Bravo')
 Players.PlayerRemoving:Fire(b)
 check('departing target name clears before Player leaves hierarchy',panel.Target.Text=='Free-Roam' and flight.Active)
 b.Parent=nil
 a:LoadCharacterAsync();render()
 check('new target availability does not forcibly switch free mode',panel.Target.Text=='Free-Roam' and bindCalls==1)
 panel.Next.Activated:Fire();render()
 local streamed=a.Character;a.Character=nil;render()
 check('eligible streamed-out player keeps selection and displays loading without stale camera target',panel.Target.Text=='Watching Alpha' and string.find(panel.Controls.Text,'stream',1,true) and camera.CameraType=='Scriptable')
 a.Character=streamed;render();me:LoadCharacterAsync();RS.FirstPersonEvent.OnClientEvent:Fire();render()
 check('unexpected local respawn and delayed first-person event cannot steal spectator camera',panel.Target.Text=='Watching Alpha' and camera.CameraType=='Scriptable' and me.CameraMode=='Classic' and not enabled)
 local position=camera.CFrame.Position;input.InputBegan:Fire({KeyCode='F'},false);render()
 check('return to free clears name and preserves last perspective camera position',panel.Target.Text=='Free-Roam' and camera.CFrame.Position.X==position.X and camera.CFrame.Position.Y==position.Y and flight.Active)
 check('return free clears server streaming focus with nil target only',#RS.FirstPersonEvent.Requests[#RS.FirstPersonEvent.Requests]==0)
 local replacement=object('Camera');replacement.CFrame=cf();replacement.FieldOfView=25;replacement.ViewportSize={X=1280,Y=720}
 workspace.CurrentCamera=replacement;render()
 check('replacement camera inherits current spectator frame and neutral FOV',replacement.CameraType=='Scriptable' and replacement.FieldOfView==70 and replacement.CFrame.Position.Y==position.Y)
 workspace.CurrentCamera=camera
 camera.ViewportSize={X=640,Y=360};render()
 check('short landscape uses compact unobstructed spectator HUD',panel.Size.Y.Offset==132 and not panel.Controls.Visible)
 camera.ViewportSize={X=360,Y=780};render()
 check('portrait uses responsive width and readable target text bounds',panel.Size.X.Scale==1 and panel.Size.X.Offset==-24 and panel.Target.TextScaled and panel.Target.UITextSizeConstraint.MinTextSize>=11)
 me:SetAttribute('SOOSpectating',true);advance(0.001)
 check('duplicate spectator flag creates no duplicate render session',bindCalls==1)
 me:SetAttribute('SOOSpectating',false)
 check('round exit restores own camera FOV mouse controls prompts and prior HUD states',camera.CameraSubject==me.Character.Humanoid and camera.CameraType=='Custom' and camera.FieldOfView==45 and me.CameraMode=='FirstPerson' and enabled and prompts.Enabled and ui.Enabled and not hotbar.Enabled and input.MouseBehavior=='LockCenter' and not overlay.Enabled)
 check('round exit clears flight render controller target and input listeners',not flight.Active and not binds.SOOSpectatorCamera and not next(actions) and input.InputBegan:Count()==0 and a:GetAttributeChangedSignal('SOOSpectateEligible'):Count()==0 and Players.PlayerAdded:Count()==0 and Players.PlayerRemoving:Count()==0)
 me:SetAttribute('SOOSpectating',true);me:SetAttribute('SOOSpectating',false);advance(0.001)
 check('rapid enter exit cancels deferred initialization',not overlay.Enabled and bindCalls==1 and enabled)
 RS:SetAttribute('GameMode','Classic');RS.TDM:SetAttribute('Deadline',now+31);me:SetAttribute('SOOSpectating',true);advance(0.001);render()
 check('Classic reuses shared spectator and existing round timer',string.find(panel.Timer.Text,'0:31',1,true)~=nil)
 me.Character=nil;me:SetAttribute('SOOSpectating',false)
 check('exit between characters detaches stale perspective camera to local neutral subject',camera.CameraSubject==workspace.SOOLobbyCameraSubject and camera.CameraType=='Scriptable')
 me:LoadCharacterAsync()
 check('normal respawn after exit restores own new humanoid',camera.CameraSubject==me.Character.Humanoid and enabled)
 RS:SetAttribute('GameMode','Scavenger');me:SetAttribute('ScavengerStatus','Waiting');me.CameraMode='Classic';me.CameraMaxZoomDistance=128
 me:SetAttribute('SOOSpectating',true);advance(0.001);render();RS.FirstPersonEvent.OnClientEvent:Fire()
 me:SetAttribute('SOOSpectating',false);me:SetAttribute('ScavengerStatus','Active');advance(0.001)
 check('next deployment restores first person despite reversed replication ordering',me.CameraMode=='FirstPerson' and me.CameraMinZoomDistance==0.5 and me.CameraMaxZoomDistance==0.5 and enabled)
end
