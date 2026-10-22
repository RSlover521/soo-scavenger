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
 local deadCharacter=dead.Character;dead.Character.Humanoid.Health=0
 check('Scavenger death enters spectator and removes target eligibility immediately',dead:GetAttribute('SOOSpectating') and not dead:GetAttribute('SOOSpectateEligible') and S.Phase=='Active')
 advance(3.1)
 RS.FirstPersonEvent.OnServerEvent:Fire(dead,survivor.UserId)
 check('Scavenger spectator streaming focus follows server-validated living participant',dead.ReplicationFocus==survivor.Character.HumanoidRootPart)
 RS.FirstPersonEvent.OnServerEvent:Fire(survivor,dead.UserId);RS.FirstPersonEvent.OnServerEvent:Fire(dead,dead.UserId);RS.FirstPersonEvent.OnServerEvent:Fire(dead,{});RS.FirstPersonEvent.OnServerEvent:Fire(dead,-999)
 check('active players and arbitrary spectator targets cannot change streaming focus',not survivor.ReplicationFocus and dead.ReplicationFocus==survivor.Character.HumanoidRootPart)
 check('dead spectator never respawns during active round and retained body is inert',S.States[dead].Status=='Eliminated' and dead.Character==deadCharacter and dead.Character.Humanoid.Health==0 and dead.Character.HumanoidRootPart.Anchored and dead.Character.HumanoidRootPart.Transparency==1 and not dead.Character.HumanoidRootPart.CanCollide)
 dead:LoadCharacterAsync()
 check('unexpected external spectator respawn remains contained and cannot rejoin',S.States[dead].Status=='Eliminated' and dead:GetAttribute('SOOSpectating') and dead.Character.HumanoidRootPart.Anchored and (dead.Character.HumanoidRootPart.Position-C.WaitingPosition).Magnitude<12)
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
 local zone=S.States[extracted].Extraction.Zone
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
 list=scavFixture(2)
 local deployingPlayer=player()
 -- Simulate a character that dies before the manager's CharacterAdded callback
 -- finishes. A survivor keeps the round active so the no-respawn latch is tested.
 deployingPlayer.CharacterAdded:Connect(function(ch)ch.Humanoid.Health=0 end)
 Players.PlayerAdded:Fire(deployingPlayer);advance(3.2)
 check('death before deployment callback completes enters spectator without active respawn',deployingPlayer:GetAttribute('SOOSpectating') and not deployingPlayer:GetAttribute('SOOSpectateEligible') and S.States[deployingPlayer].Status=='Waiting' and deployingPlayer.Character.Humanoid.Health==0 and S.Phase=='Active')
 S.EndRound();advance(0.001)
 check('deployment death spectator lock clears at round end',not deployingPlayer:GetAttribute('SOOSpectating') and not deployingPlayer:GetAttribute('SOOSpectateEligible'))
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
 local classicDeadCharacter=second.Character
 second.Character.Humanoid.Health=0;SSS.Blaster.Events.Eliminated:Fire(first,second.Character.Humanoid,100);advance(0.6)
 check('Classic death follows once without respawn during active round',second:GetAttribute('SOOSpectating') and second:GetAttribute('ClassicStatus')=='Eliminated' and not second:GetAttribute('SOOSpectateEligible') and second:GetAttribute('Deaths')==1 and second.Character==classicDeadCharacter and second.Character.Humanoid.Health==0 and second.Character.HumanoidRootPart.Anchored and RS.TDM:GetAttribute('Phase')=='Active')
 second:LoadCharacterAsync()
 check('Classic unexpected external respawn stays invisible and eliminated',second:GetAttribute('SOOSpectating') and second:GetAttribute('ClassicStatus')=='Eliminated' and second.Character.HumanoidRootPart.Transparency==1 and not second.Character.HumanoidRootPart.CanCollide)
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
end
print('TOTAL: '..passed..' checks passed (mocked Roblox APIs; engine validation pending).')
