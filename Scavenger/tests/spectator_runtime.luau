-- Spectator lifecycle, hostile requests and shared camera regressions. Uses actual
-- managers/client sources; isolated scheduler fixtures shorten Classic timings.
do
 function methods:GetDescendants()
  local result={}
  local function visit(o) for _,child in ipairs(o:GetChildren()) do table.insert(result,child);visit(child) end end
  visit(self);return result
 end
 function methods:LoadCharacter() return self:LoadCharacterAsync() end
 function methods:FireAllClients(...) self.Last={false,...} end
 function Players:GetPlayerByUserId(id)for _,p in ipairs(self:GetPlayers()) do if p.UserId==id then return p end end end
 local function resetPlayers()
  queue={}
  for _,p in ipairs(Players:GetPlayers()) do p.Parent=nil end
  Players.PlayerAdded=signal();Players.PlayerRemoving=signal()
  SSS.Shop.RoundPhase.Event=signal();SSS.Blaster.Events.Eliminated.Event=signal()
  net.Action.OnServerEvent=signal();RS.TDM.LeaveRoom.OnServerEvent=signal()
  RS.FirstPersonEvent.OnServerEvent=signal()
 end
 local originalTimings={C.RoundSeconds,C.ResultsSeconds,C.IntermissionSeconds,C.LateJoinCutoff}
 C.RoundSeconds=40;C.ResultsSeconds=1;C.IntermissionSeconds=1;C.LateJoinCutoff=10
 local function scavFixture(n)
  resetPlayers();RS:SetAttribute('GameMode','Scavenger')
  moduleValues.Profiles.Load=function()return {Secured={},ScavengerCash=0,OwnedWeapons={['AK-47']=true},SessionOnly=true}end
  moduleValues.Profiles.Save=function()return true end
  S=loadSource('Service.luau',{script=modules.Service});moduleValues.Service=S;S.Init()
  local list={};for i=1,n do local p=player();Players.PlayerAdded:Fire(p);table.insert(list,p) end
  advance(1.1);return list
 end
 local list=scavFixture(4);local dead=list[1];local extracted=list[2];local survivor=list[3]
 dead.Character.Humanoid.Health=0
 check('Scavenger death enters spectator and removes target eligibility immediately',dead:GetAttribute('SOOSpectating') and not dead:GetAttribute('SOOSpectateEligible') and S.Phase=='Active')
 advance(3.1)
 RS.FirstPersonEvent.OnServerEvent:Fire(dead,survivor.UserId)
 check('Scavenger spectator streaming focus follows server-validated living participant',dead.ReplicationFocus==survivor.Character.HumanoidRootPart)
 RS.FirstPersonEvent.OnServerEvent:Fire(survivor,dead.UserId);RS.FirstPersonEvent.OnServerEvent:Fire(dead,dead.UserId);RS.FirstPersonEvent.OnServerEvent:Fire(dead,{});RS.FirstPersonEvent.OnServerEvent:Fire(dead,-999)
 check('active players and arbitrary spectator targets cannot change streaming focus',not survivor.ReplicationFocus and dead.ReplicationFocus==survivor.Character.HumanoidRootPart)
 check('dead spectator respawns protected and anchored on the safe platform',S.States[dead].Status=='Eliminated' and dead.Character.HumanoidRootPart.Anchored and dead.Character:FindFirstChild('ScavengerSafe')~=nil and (dead.Character.HumanoidRootPart.Position-C.WaitingPosition).Magnitude<12)
 local chest=map.Containers.C03;dead.Character:PivotTo(cf(chest.Base.Position))
 local fakeId=next(S.States[dead].BackpackItems or {}) or 'invented'
 check('spectator server rejects loot pickups healing extraction and inventory requests',not S.Loot(dead,chest) and not S.Pickup(dead,map.Drops:FindFirstChild('ScavengedLoot_'..dead.UserId)) and not S.Heal(dead,'bandage') and not S.StartExtract(dead,map.Extractions.Exit1) and not S.TakeItem(dead,'invented','invented') and not S.DropItem(dead,fakeId))
 local dState=S.States[dead];dState.ScavengerCash=200000;local deliveries=0
 check('spectator direct purchase and sale cannot change cash or weapon ownership',not S.TryPurchase(dead,'MP5',function()deliveries+=1;return true end) and not S.Sell(dead) and deliveries==0 and dState.ScavengerCash==200000 and not dState.OwnedWeapons.MP5)
 shop.BuyWeapon.OnServerEvent=signal();loadSource('integrations/ServerScriptService.Shop.ShopServer.luau');shop.BuyWeapon.OnServerEvent:Fire(dead,'MP5','spectator:buy')
 check('spectator forged shop remote returns failure without debit ownership or delivery',not shop.UpdateShop.Last[4].Ok and dState.ScavengerCash==200000 and not dState.OwnedWeapons.MP5 and not dead.Backpack:FindFirstChild('MP5'))
 net.Action.OnServerEvent:Fire(dead,'Take','invented','invented','spectator:loot');advance(0.3);net.Action.OnServerEvent:Fire(dead,'Sell',nil,nil,'spectator:sell')
 check('spectator forged inventory remotes cannot collect or reward',L.Count(dState.Unsecured)==0 and dState.ScavengerCash==200000 and not snapshot(dead).ActionResult.Ok)
 advance(0.6)
 check('server recontains a spectator moved onto battlefield', (dead.Character.HumanoidRootPart.Position-C.WaitingPosition).Magnitude<12 and S.States[dead].Status=='Eliminated')
 local zone=map.Extractions.Exit1
 S.States[extracted].Unsecured={copper=1};S.States[extracted].BackpackItems=L.Instances(S.States[extracted].Unsecured)
 extracted.Character:PivotTo(cf(zone.Pad.Position));S.StartExtract(extracted,zone);advance(C.ExtractSeconds+0.2)
 check('extraction pays legitimate reward once and enters protected spectator',extracted:GetAttribute('SOOSpectating') and not extracted:GetAttribute('SOOSpectateEligible') and S.States[extracted].ScavengerCash==900 and extracted.Character.HumanoidRootPart.Anchored and S.Phase=='Active')
 check('spectator cannot secure again or receive timer reward during active round',not S.Secure(extracted,'extract') and not S.Secure(extracted,'timer') and S.States[extracted].ScavengerCash==900)
 local late=player();Players.PlayerAdded:Fire(late);advance(0.1)
 check('join during full Scavenger round spectates with existing Waiting queue status',late:GetAttribute('SOOSpectating') and not late:GetAttribute('SOOSpectateEligible') and S.States[late].Status=='Waiting')
 Players.PlayerRemoving:Fire(list[4]);list[4].Parent=nil;advance(0.6)
 check('spectator cannot fill a vacated consumed start in same round',S.States[late].Status=='Waiting' and late:GetAttribute('SOOSpectating') and S.Phase=='Active')
 Players.PlayerRemoving:Fire(dead);dead.Parent=nil
 check('spectator departure leaves surviving round intact',S.Phase=='Active' and survivor:GetAttribute('SOOSpectateEligible'))
 survivor.Character.Humanoid.Health=0
 check('last Scavenger death ends round and clears all spectator flags',S.Phase=='Results' and not extracted:GetAttribute('SOOSpectating') and not late:GetAttribute('SOOSpectating') and not survivor:GetAttribute('SOOSpectateEligible'))
 check('Scavenger round cleanup clears spectator streaming focus',not extracted.ReplicationFocus and not late.ReplicationFocus)
 check('spectating preserved earned extraction Cash and owned weapons',S.States[extracted].ScavengerCash==900 and S.States[extracted].OwnedWeapons['AK-47'] and S.States[survivor].ScavengerCash==0)
 advance(3.3)
 check('next Scavenger round clears spectator lock and deploys waiting players',S.Phase=='Active' and S.States[late].Status=='Active' and not late:GetAttribute('SOOSpectating') and not late.Character.HumanoidRootPart.Anchored)
 list=scavFixture(1);advance(30)
 local cutoff=player();Players.PlayerAdded:Fire(cutoff);advance(0.1)
 check('Scavenger late-cutoff join spectates even with unconsumed starts',cutoff:GetAttribute('SOOSpectating') and S.States[cutoff].Status=='Waiting' and S.Phase=='Active')
 S.EndRound()
 check('round end unlocks safe spectator body and leaves economy intact',not cutoff:GetAttribute('SOOSpectating') and not cutoff.Character.HumanoidRootPart.Anchored and S.States[cutoff].ScavengerCash==0)
 C.RoundSeconds,C.ResultsSeconds,C.IntermissionSeconds,C.LateJoinCutoff=table.unpack(originalTimings)
 -- Classic manager and existing Coins shop, actual event ordering.
 resetPlayers();RS:SetAttribute('GameMode','Classic')
 local teams=object('Teams');services.Teams=teams
 for _,t in ipairs({'Blue','Red'}) do local team=object('Team',t,teams);team.TeamColor={Color=t} end
 for _,r in ipairs({'UpdateScores','RoundEnd','RoundStart','KillFeed','TeamJoinFeed','SelectTeam'}) do if not RS.TDM:FindFirstChild(r) then object('RemoteEvent',r,RS.TDM) end end
 RS.TDM.SelectTeam.OnServerEvent=signal()
 local raw=Sources['integrations/ServerScriptService.TDM.TDMServer.luau']
 local timed=raw:gsub('ROUND_TIME=600','ROUND_TIME=12'):gsub('INTERMISSION_TIME=5','INTERMISSION_TIME=1'):gsub('RESULTS_TIME=10','RESULTS_TIME=1'):gsub('RESPAWN_DELAY=5','RESPAWN_DELAY=0.5')
 local chunk=assert(loadstring(timed));setfenv(chunk,env);chunk()
 local first=player();Players.PlayerAdded:Fire(first);local second=player();Players.PlayerAdded:Fire(second)
 RS.TDM.SelectTeam.OnServerEvent:Fire(first,'Blue');RS.TDM.SelectTeam.OnServerEvent:Fire(second,'Red');advance(1.1)
 check('Classic deploys chosen teams at round start with authoritative eligibility',first:GetAttribute('ClassicStatus')=='Active' and second:GetAttribute('SOOSpectateEligible') and not first:GetAttribute('SOOSpectating'))
 loadSource('integrations/ServerScriptService.Shop.ShopServer.luau');SSS.Shop.RoundPhase:Fire('start')
 first:SetAttribute('Coins',500);first:SetAttribute('ScavengerCash',7654)
 second.Character.Humanoid.Health=0;SSS.Blaster.Events.Eliminated:Fire(first,second.Character.Humanoid,100);advance(0.6)
 check('Classic death follows once and respawns in protected lobby until next round',second:GetAttribute('SOOSpectating') and second:GetAttribute('ClassicStatus')=='Eliminated' and not second:GetAttribute('SOOSpectateEligible') and second:GetAttribute('Deaths')==1 and second.Character.HumanoidRootPart.Anchored and RS.TDM:GetAttribute('Phase')=='Active')
 check('Classic legitimate kill still awards original score and 25 Coins',first:GetAttribute('Kills')==1 and first:GetAttribute('Coins')==525 and RS.TDM.UpdateScores.Last[2]==1 and first:GetAttribute('ScavengerCash')==7654)
 second:SetAttribute('Coins',500);shop.BuyWeapon.OnServerEvent:Fire(second,'MP5');RS.TDM.SelectTeam.OnServerEvent:Fire(second,'Blue')
 check('Classic spectator cannot buy or select a team to reenter combat',second.Team.Name=='Red' and second:GetAttribute('Coins')==500 and not second.Backpack:FindFirstChild('MP5') and second:GetAttribute('ClassicStatus')=='Eliminated')
 local damage=loadSource('integrations/ReplicatedStorage.Blaster.Utility.canPlayerDamageHumanoid.luau')
 check('Classic spectator cannot deal or receive Blaster damage',not damage(second,first.Character.Humanoid) and not damage(first,second.Character.Humanoid))
 local blaster=RS:FindFirstChild('Blaster') or object('Folder','Blaster',RS)
 if not blaster:FindFirstChild('Constants') then object('ModuleScript','Constants',blaster) end
 moduleValues.Constants={RELOADING_ATTRIBUTE='_reloading',AMMO_ATTRIBUTE='_ammo'}
 services.Workspace=workspace
 local shot=loadSource('integrations/ServerScriptService.Blaster.Scripts.Blaster.validateShot.luau')
 local reload=loadSource('integrations/ServerScriptService.Blaster.Scripts.Blaster.validateReload.luau')
 local tool=object('Tool','ForgedSpectatorWeapon',second.Character);tool:SetAttribute('_ammo',30)
 check('spectator cannot shoot or reload even with equipped weapon and forged remote arguments',not shot(second,now,tool,cf(second.Character.HumanoidRootPart.Position)) and not reload(second,tool))
 RS.FirstPersonEvent.OnServerEvent:Fire(second,first.UserId);RS.FirstPersonEvent.OnServerEvent:Fire(second,second.UserId)
 check('Classic validates spectator streaming target against manager participation',second.ReplicationFocus==first.Character.HumanoidRootPart)
 loadSource('integrations/ServerScriptService.FallDmg.luau');RS.FallDamageEvent.OnServerEvent:Fire(second,200)
 check('Classic spectator ignores forged fall damage reports',second.Character.Humanoid.Health==100)
 local join=player();Players.PlayerAdded:Fire(join);RS.TDM.SelectTeam.OnServerEvent:Fire(join,'Blue')
 check('Classic preserves existing first team pick join-in-progress rule',join:GetAttribute('ClassicStatus')=='Active' and join:GetAttribute('SOOSpectateEligible'))
 Players.PlayerRemoving:Fire(second);second.Parent=nil
 check('Classic spectator departure does not end surviving round',RS.TDM:GetAttribute('Phase')=='Active')
 Players.PlayerRemoving:Fire(join);join.Parent=nil
 first.Character.Humanoid.Health=0;advance(0.001)
 check('final Classic death ends round without spectator count blocking',RS.TDM:GetAttribute('Phase')=='Results' and not first:GetAttribute('SOOSpectating') and not first:GetAttribute('SOOSpectateEligible') and RS.TDM:GetAttribute('Deadline')==0)
 advance(3.1)
 check('next Classic round returns normal deployment and unanchors character',RS.TDM:GetAttribute('Phase')=='Active' and first:GetAttribute('ClassicStatus')=='Active' and not first:GetAttribute('SOOSpectating') and not first.Character.HumanoidRootPart.Anchored)
 Players.PlayerRemoving:Fire(first);first.Parent=nil
 check('final Classic participant disconnect also ends round',RS.TDM:GetAttribute('Phase')=='Results')
 -- Shared camera runs under each gamemode with actual UI/input callbacks.
 resetPlayers();RS:SetAttribute('GameMode','Scavenger')
 local function dim(a,b,c,d)return {X={Scale=a,Offset=b},Y={Scale=c,Offset=d}}end
 local enums=env.Enum
 enums.CameraMode={Classic='Classic',LockFirstPerson='FirstPerson'};enums.CameraType={Custom='Custom',Scriptable='Scriptable'}
 enums.RenderPriority={Camera={Value=200}};enums.CoreGuiType={Backpack='Backpack'};enums.KeyCode.Left='Left';enums.KeyCode.Right='Right'
 local input=object('UserInputService');input.InputBegan=signal();input.MouseBehavior='LockCenter';input.MouseIconEnabled=false
 function input:GetFocusedTextBox()return self.Focused end
 services.UserInputService=input
 local starter={Enabled=true};services.StarterGui=starter
 function starter:GetCoreGuiEnabled()return self.Enabled end
 function starter:SetCoreGuiEnabled(_,value)self.Enabled=value end
 local binds={};local bindCalls=0;local enabled=true
 function Run:BindToRenderStep(key,_,fn) binds[key]=fn;bindCalls+=1 end
 function Run:UnbindFromRenderStep(key) binds[key]=nil end
 local controls={Disable=function()enabled=false end,Enable=function()enabled=true end}
 local me=player();Players.LocalPlayer=me;local pg=object('PlayerGui','PlayerGui',me);pg.DescendantAdded=signal()
 me.CameraMode='FirstPerson';me.CameraMinZoomDistance=0.5;me.CameraMaxZoomDistance=0.5
 object('PlayerScripts','PlayerScripts',me);object('ModuleScript','PlayerModule',me.PlayerScripts)
 local ui=object('ScreenGui','ScavengerHUD',pg);ui.Enabled=true
 local hotbar=object('ScreenGui','CustomMobileHotbar',pg);hotbar.Enabled=false
 workspace.CurrentCamera=object('Camera');workspace.CurrentCamera.CameraType='Custom';workspace.CurrentCamera.CameraSubject=me.Character.Humanoid
 local a=player();local b=player();a.DisplayName='Alpha';b.DisplayName='Bravo';a:SetAttribute('SOOSpectateEligible',true);b:SetAttribute('SOOSpectateEligible',true)
 local rogue=player();rogue.DisplayName='Ineligible';rogue:SetAttribute('SOOSpectateEligible',false)
 local cameraCF={new=cf,lookAt=function(pos)return cf(pos)end}
 RS.FirstPersonEvent.OnClientEvent=signal()
 loadSource('integrations/StarterPlayer.StarterPlayerScripts.FirstPersonCameraClient.luau',{
  require=function()return {GetControls=function()return controls end}end,
  Instance={new=function(class)local o=object(class);o.Activated=signal();o.Enabled=true;return o end},
  UDim2={new=dim,fromOffset=function(x,y)return dim(0,x,0,y)end},UDim={new=function(s,o)return {Scale=s,Offset=o}end},Vector2={new=function(x,y)return {X=x,Y=y}end},CFrame=cameraCF})
 local overlay=pg.SOOSpectatorHUD
 check('active players camera and controls are untouched by spectator initialization',workspace.CurrentCamera.CameraSubject==me.Character.Humanoid and enabled and not overlay.Enabled and bindCalls==0)
 me:SetAttribute('SOOSpectating',true);advance(0.001);binds.SOOSpectatorCamera()
 check('spectator starts third person on first server-eligible living target',overlay.Enabled and overlay.Overlay.Target.Text=='Alpha' and workspace.CurrentCamera.CameraSubject==a.Character.Humanoid and workspace.CurrentCamera.CameraType=='Custom' and me.CameraMinZoomDistance==14 and not enabled)
 check('spectator hides gameplay HUD and releases cursor for touch desktop buttons',not ui.Enabled and not hotbar.Enabled and input.MouseBehavior=='Default' and input.MouseIconEnabled and not starter.Enabled)
 overlay.Overlay.Next.Activated:Fire();binds.SOOSpectatorCamera()
 check('touch Next cycles to second eligible display name',overlay.Overlay.Target.Text=='Bravo' and workspace.CurrentCamera.CameraSubject==b.Character.Humanoid)
 check('camera cycling requests only selected server target ID for streaming',RS.FirstPersonEvent.Requests[#RS.FirstPersonEvent.Requests][1]==b.UserId)
 overlay.Overlay.Previous.Activated:Fire();binds.SOOSpectatorCamera()
 check('touch Previous wraps and never selects ineligible players',overlay.Overlay.Target.Text=='Alpha')
 input.InputBegan:Fire({KeyCode='Right'},false);binds.SOOSpectatorCamera()
 check('arrow shortcut switches targets',overlay.Overlay.Target.Text=='Bravo')
 input.Focused=true;input.InputBegan:Fire({KeyCode='Left'},false);input.Focused=nil
 check('typing in chat cannot accidentally switch targets',overlay.Overlay.Target.Text=='Bravo')
 b:SetAttribute('SOOSpectateEligible',false);binds.SOOSpectatorCamera()
 check('target extraction immediately skips removed server eligibility',overlay.Overlay.Target.Text=='Alpha' and workspace.CurrentCamera.CameraSubject==a.Character.Humanoid)
 a.Character.Humanoid.Health=0;binds.SOOSpectatorCamera()
 check('zero living targets shows neutral lobby camera and disabled switching',overlay.Overlay.Target.Text=='No active players remain' and workspace.CurrentCamera.CameraType=='Scriptable' and not overlay.Overlay.Next.Active)
 b:SetAttribute('SOOSpectateEligible',true);binds.SOOSpectatorCamera();b.Parent=nil;Players.PlayerRemoving:Fire(b);binds.SOOSpectatorCamera()
 check('target disconnect gracefully returns to zero-target view',overlay.Overlay.Target.Text=='No active players remain')
 a:LoadCharacterAsync();binds.SOOSpectatorCamera()
 check('new eligible character is reacquired without spectator initialization duplication',workspace.CurrentCamera.CameraSubject==a.Character.Humanoid and bindCalls==1)
 local streamed=a.Character;a.Character=nil;binds.SOOSpectatorCamera()
 check('eligible target with missing streamed character shows loading without losing selection',string.find(overlay.Overlay.Target.Text,'Loading Alpha',1,true) and workspace.CurrentCamera.CameraType=='Scriptable')
 a.Character=streamed;binds.SOOSpectatorCamera()
 me:LoadCharacterAsync();binds.SOOSpectatorCamera();RS.FirstPersonEvent.OnClientEvent:Fire()
 check('local respawn and delayed first-person event cannot steal spectator camera',workspace.CurrentCamera.CameraSubject==a.Character.Humanoid and me.CameraMode=='Classic' and not enabled)
 me:SetAttribute('SOOSpectating',true);advance(0.001)
 check('duplicate spectator state creates no extra render/input listeners',bindCalls==1 and input.InputBegan:Count()==1)
 me:SetAttribute('SOOSpectating',false)
 check('round end restores local camera mode zoom mouse controls and HUD',workspace.CurrentCamera.CameraSubject==me.Character.Humanoid and workspace.CurrentCamera.CameraType=='Custom' and me.CameraMode=='FirstPerson' and me.CameraMinZoomDistance==0.5 and enabled and ui.Enabled and not hotbar.Enabled and input.MouseBehavior=='LockCenter' and not overlay.Enabled)
 check('round end disconnects all session target input and render listeners',not binds.SOOSpectatorCamera and input.InputBegan:Count()==0 and a:GetAttributeChangedSignal('SOOSpectateEligible'):Count()==0 and Players.PlayerAdded:Count()==0 and Players.PlayerRemoving:Count()==0)
 me:SetAttribute('SOOSpectating',true);me:SetAttribute('SOOSpectating',false);advance(0.001)
 check('rapid enter exit before deferred initialization leaves no stale camera session',not overlay.Enabled and bindCalls==1 and enabled)
 RS:SetAttribute('GameMode','Classic');RS.TDM:SetAttribute('Deadline',now+31);me:SetAttribute('SOOSpectating',true);advance(0.001);binds.SOOSpectatorCamera()
 check('shared Classic spectator overlay uses existing Classic server timer',string.find(overlay.Overlay.Timer.Text,'0:31',1,true)~=nil)
 me.Character=nil;me:SetAttribute('SOOSpectating',false)
 check('spectator exit between characters detaches target to neutral local subject',workspace.CurrentCamera.CameraSubject==workspace.SOOLobbyCameraSubject and workspace.CurrentCamera.CameraType=='Scriptable')
 me:LoadCharacterAsync()
 check('normal respawn after spectator exit restores own new humanoid',workspace.CurrentCamera.CameraSubject==me.Character.Humanoid and enabled)
 RS:SetAttribute('GameMode','Scavenger');me:SetAttribute('ScavengerStatus','Waiting');me.CameraMode='Classic';me.CameraMaxZoomDistance=128
 me:SetAttribute('SOOSpectating',true);advance(0.001);binds.SOOSpectatorCamera();RS.FirstPersonEvent.OnClientEvent:Fire()
 me:SetAttribute('SOOSpectating',false);me:SetAttribute('ScavengerStatus','Active');advance(0.001)
 check('waiting spectator next deployment restores first person despite reversed attribute event ordering',me.CameraMode=='FirstPerson' and me.CameraMinZoomDistance==0.5 and me.CameraMaxZoomDistance==0.5 and enabled)
end
print('TOTAL: '..passed..' checks passed (mocked Roblox APIs; no Studio, physics, network, or live DataStore validation).')
