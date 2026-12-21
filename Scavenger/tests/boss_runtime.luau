-- Actual boss modules, deterministic APIs. Does not prove engine navigation/rendering.
do
	queue={}
	local c=C.Boss
	local policy=loadSource('BossPolicy.luau')
	check('boss has exactly triple previous damage without a single hit killing full ordinary health',c.Damage==16*3 and c.Damage<100 and math.ceil(100/c.Damage)==3 and math.ceil(200/c.Damage)==5)
	check('heavy rifle retains meaningful warning and healing windows',c.AimSeconds>=0.75 and c.VolleyWarning>=1.8 and c.ReloadSeconds>=3.8 and c.SpreadDegrees>0)
	check('boss solo health is derived base and scaling caps at four players',policy.MaxHealth(c,1)==2600 and policy.MaxHealth(c,2)==3770 and policy.MaxHealth(c,99)==6110)
	check('phase boundary enters at exactly forty percent and never reverses',policy.Phase(c,1041,2600,1)==1 and policy.Phase(c,1040,2600,1)==2 and policy.Phase(c,2500,2600,2)==2)
	check('health ratios clamp over-heal negative and invalid maximum',policy.Ratio(4000,2600)==1 and policy.Ratio(-1,2600)==0 and policy.Ratio(1,0)==0)
	local entry={Damage=26,LastHit=now}
	check('eligibility requires meaningful contribution active state proximity and freshness',policy.Eligible(c,entry,2600,now,true,100) and not policy.Eligible(c,{Damage=25,LastHit=now},2600,now,true,100) and not policy.Eligible(c,entry,2600,now,false,100) and not policy.Eligible(c,entry,2600,now,true,166) and not policy.Eligible(c,entry,2600,now+46,true,100))
	for _,p in ipairs(Players:GetPlayers()) do p.Parent=nil end
	local a,b=player(),player()
	register(a);register(b)
	S.Phase='Active';S.Deadline=now+600;S.RoundId+=1
	local home=c.SpawnPosition+vector(0,3,0)
	local function activate(p,offset)
		local s=S.States[p];s.Status='Active';s.SaveFailed=nil;s.Closing=nil;s.SpectatorRound=nil;s.Unsecured={};s.BackpackItems={}
		p:SetAttribute('SOOSpectating',false);p:SetAttribute('ScavengerStatus','Active')
		p.Character.Humanoid.Health=100;p.Character:PivotTo(cf(home+offset))
	end
	activate(a,vector(40,0,0));activate(b,vector(400,0,0))
	Vec.__mul=function(a,b) if type(a)=='number' then return vector(b.X*a,b.Y*a,b.Z*a) end;return vector(a.X*b,a.Y*b,a.Z*b) end
	CF.__index=function(v,k) if k=='RightVector' then return vector(1,0,0) elseif k=='LookVector' then return vector(0,0,-1) end;return CF[k] end
	env.CFrame.lookAt=function(origin) return cf(origin) end
	env.Enum.PathStatus={Success='Success'};env.Enum.PathWaypointAction={Jump='Jump'};env.Enum.Material.Neon='Neon'
	env.Enum.HighlightDepthMode={Occluded='Occluded'}
	function methods:MoveTo(pos) self.MoveGoal=pos end
	function methods:SetNetworkOwner(owner) self.NetworkOwner=owner;self.ServerOwned=true end
	function methods:FindFirstAncestorOfClass(class) local p=self.Parent;while p do if p.ClassName==class then return p end;p=p.Parent end end
	local pathCount=0;local failPath=false;local delayPath=false;local latestPath
	services.PathfindingService={CreatePath=function()
		pathCount+=1;local path=object('Path');path.Blocked=signal();path.Status='Success';latestPath=path
		function path:ComputeAsync(start,goal) self.Start=start;self.Goal=goal;if delayPath then task.wait(1) end;if failPath then self.Status='NoPath' end end
		function path:GetWaypoints() return {{Position=self.Start},{Position=self.Goal}} end
		return path
	end}
	local tracers=0;services.Debris={AddItem=function() tracers+=1 end}
	object('ModuleScript','BossPolicy',modules);object('ModuleScript','BossRig',modules);object('ModuleScript','BossService',modules)
	moduleValues.BossPolicy=policy
	moduleValues.BossRig={Create=function(position,yaw,maximum)
		local model=object('Model','WastelandCommander');local h=object('Humanoid','Humanoid',model)
		h.MaxHealth=maximum;h.Health=maximum;local root=object('Part','HumanoidRootPart',model);root.Position=position+vector(0,3,0);root.CFrame=cf(root.Position)
		return model,h,root,{WorldPosition=root.Position},{ }
	end}
	local boss=loadSource('BossService.luau',{script=modules.BossService})
	moduleValues.BossService=boss
	boss.Service=S;boss.Home=home;boss.Folder=object('Folder','TestBoss',map);boss.Effects=object('Folder','Effects',boss.Folder)
	boss.Remote=object('RemoteEvent');boss.Viewers={};boss.Connections={};boss.NextSpawn=0
	boss.Step()
	check('active round spawns one server owned full-health Humanoid',boss.Model and boss.Humanoid.Health==2600 and boss.Root.ServerOwned)
	check('boss identifies its heavy rifle loadout for server inspection',boss.Model:GetAttribute('BossWeapon')=='Commander Heavy Rifle')
	local first=boss.Model;boss.Step()
	check('detection locks solo scaling and starts reaction telegraph without duplication',boss.Model==first and boss.State=='Detecting' and boss.Humanoid.MaxHealth==2600 and boss.Engaged)
	boss.Step();check('reaction window prevents immediate shots',boss.Attack==nil and tracers==0)
	now+=c.ReactionSeconds+0.01;boss.Step()
	check('boss begins visible aiming before rifle damage',boss.State=='Attacking' and boss.Highlight.Enabled and boss.Attack and tracers==0)
	now+=c.AimSeconds+0.01;boss.Step()
	check('server fires one rifle ray and consumes one round',tracers==1 and boss.Ammo==c.MagazineSize-1)
	local ray=workspace.Raycast
	a.Character:PivotTo(cf(home+vector(45,0,0)))
	workspace.Raycast=function(self,origin,delta)
		if math.abs(delta.Magnitude-c.WeaponRange)<0.01 then return {Instance=a.Character.HumanoidRootPart,Position=a.Character.HumanoidRootPart.Position} end
		return nil
	end
	now+=c.ShotInterval+0.01;boss.Step()
	check('NPC rifle applies forty-eight damage through Humanoid TakeDamage',a.Character.Humanoid.Health==52)
	local observed=boss.Attack.Aim
	check('normal burst corrects aim to last observed position after a shot',observed==a.Character.HumanoidRootPart.Position)
	a.Character:PivotTo(cf(home+vector(50,0,0)))
	check('next normal round retains delayed aim instead of tracking instantly',boss.Attack.Aim==observed and boss.Attack.Aim~=a.Character.HumanoidRootPart.Position)
	workspace.Raycast=function() return {Instance=object('Part','Wall',map)} end
	local shots=tracers;now+=0.3;boss.Step()
	check('cover cancels firing rather than shooting through walls',tracers==shots and not boss.Attack)
	workspace.Raycast=ray
	local hp=boss.Humanoid.Health
	check('existing combat hook applies validated server damage and records exact contribution',boss.ApplyPlayerDamage(a,boss.Humanoid,35) and boss.Humanoid.Health==hp-35 and boss.Contributions[a].Damage==35)
	check('boss rejects arbitrary humanoid nonfinite and negative damage',not boss.ApplyPlayerDamage(a,a.Character.Humanoid,35) and not boss.ApplyPlayerDamage(a,boss.Humanoid,0/0) and not boss.ApplyPlayerDamage(a,boss.Humanoid,-10))
	a.Character:PivotTo(cf(home+vector(200,0,0)))
	check('territory blocks distant damage even through server hook',not boss.ApplyPlayerDamage(a,boss.Humanoid,35))
	activate(a,vector(40,0,0));S.States[a].SaveFailed=true
	check('save failed participant cannot damage boss',not boss.ApplyPlayerDamage(a,boss.Humanoid,35));S.States[a].SaveFailed=nil
	boss.Humanoid.Health=1040
	check('phase two starts exactly once with a recovery warning and modest speed increase',boss.Phase==2 and boss.Humanoid.WalkSpeed==14 and boss.Warning=='PHASE 2 — COMMANDER ADVANCING')
	local transition=boss.PhaseUntil;boss.Humanoid.Health=1030
	check('repeated threshold damage does not restart phase transition',boss.PhaseUntil==transition)
	boss.Humanoid.Health=1500;check('healing updates health without reversing phase',boss.Phase==2 and boss.Humanoid.Health==1500)
	now=transition+0.01;boss.NextVolley=0;boss.Step();now+=1;boss.Step()
	check('phase two exposes a distinct marked volley warning',boss.Attack and boss.Attack.Volley and boss.Attack.Remaining==5 and boss.Warning=='MARKED VOLLEY — MOVE OR TAKE COVER')
	local aim=boss.Attack.Aim;a.Character:PivotTo(cf(home+vector(50,0,0)))
	check('telegraphed volley locks its aim instead of perfectly tracking movement',boss.Attack.Aim==aim)
	boss.Attack=nil;boss.Ammo=0;boss.ReloadUntil=nil;boss.Step()
	local reload=boss.ReloadUntil;shots=tracers;now+=1;boss.Step()
	check('empty magazine enforces full server reload without shots',boss.State=='Reloading' and boss.ReloadUntil==reload and tracers==shots and boss.Ammo==0)
	now=reload+0.01;boss.Step()
	check('reload refills magazine only after configured duration',boss.Ammo==c.MagazineSize and boss.ReloadUntil==nil)
	activate(b,vector(60,0,0));boss.ApplyPlayerDamage(b,boss.Humanoid,50)
	check('late contributor does not inflate locked boss maximum',boss.Humanoid.MaxHealth==2600 and boss.Contributions[b].Damage==50)
	local ok,cache=S.GrantBossLoot(a,'test-cache',home)
	check('personal boss reward contains six existing items via current loot tables',ok and cache:GetAttribute('BossRewardOwner')==a.UserId and cache.PrimaryPart.Search.ObjectText=='Commander reward: 6 items')
	check('same defeat token cannot create a second reward',not S.GrantBossLoot(a,'test-cache',home))
	a.Character:PivotTo(cf(cache.PrimaryPart.Position));b.Character:PivotTo(cf(cache.PrimaryPart.Position))
	check('other contributor cannot steal owner reward cache',not S.Pickup(b,cache))
	setBag(S.States[a],{copper=C.CarryLimit})
	local prompt=cache.PrimaryPart.Search
	prompt.PromptButtonHoldBegan:Fire(a)
	now+=prompt.HoldDuration+0.01
	prompt.Triggered:Fire(a)
	local view=snapshot(a).Container
	check('completed Commander prompt opens private selection even with full pack',snapshot(a).OpenLoot and view and view.Private and #view.Items==6)
	local id=view.Items[1].InstanceId
	check('full backpack preserves entire boss cache',not S.TakeItem(a,view.Id,id) and #snapshot(a).Container.Items==6)
	S.States[b].OpenContainer=cache
	check('forged viewer cannot take another player reward',not S.TakeItem(b,view.Id,id) and not snapshot(b).Container)
	setBag(S.States[a],{copper=C.CarryLimit-1})
	check('partial boss cache collection respects inventory capacity',S.TakeItem(a,view.Id,id) and L.Count(S.States[a].Unsecured)==C.CarryLimit and cache.Parent~=nil)
	S.CloseLoot(a)
	setBag(S.States[a],{})
	check('reopen preserves unselected boss items',S.Pickup(a,cache) and #snapshot(a).Container.Items==5)
	for _,item in ipairs(snapshot(a).Container.Items) do assert(S.TakeItem(a,view.Id,item.InstanceId)) end
	check('remaining boss cache transfers once and replay fails',cache.Parent==nil and L.Count(S.States[a].Unsecured)==5 and not S.Pickup(a,cache))
	activate(a,vector(40,0,0));activate(b,vector(50,0,0))
	for _,pl in ipairs({a,b}) do
		S.States[pl].Participated=S.RoundId
		moduleValues.Progression.Begin(S.States[pl],"boss")
	end
	local rewards=0;local grant=S.GrantBossLoot
	S.GrantBossLoot=function(p,token,pos) rewards+=1;return grant(p,token,pos) end
	boss.ApplyPlayerDamage(a,boss.Humanoid,100000)
	check('lethal contribution is recorded before synchronous death awards every eligible player',boss.Dead and boss.Humanoid.Health==0 and rewards==2)
	boss.Humanoid.Died:Fire();boss.Step()
	check('boss XP goes only to lethal hitter once despite shared loot',S.States[a].MatchXP.Boss==1 and S.States[a].MatchXP.Regular==0 and S.States[b].MatchXP.Boss==0)
	check('duplicate death notifications cannot duplicate reward grants',rewards==2)
	local defeated=boss.Model;now=boss.NextSpawn-0.01;boss.Step()
	check('respawn cannot precede configured cooldown',boss.Model==defeated)
	a.Character:PivotTo(cf(home));now=boss.NextSpawn+0.01;boss.Step()
	check('occupied spawn delays respawn instead of spawning on player',boss.Model==nil)
	a.Character:PivotTo(cf(home+vector(40,0,0)));boss.Step()
	check('respawn resets phase health magazine target contributions and model identity',boss.Model~=defeated and boss.Phase==1 and boss.Humanoid.Health==2600 and boss.Ammo==c.MagazineSize and boss.Target==nil and next(boss.Contributions)==nil)
	boss.Step();check('two nearby active players scale new encounter once',boss.Humanoid.MaxHealth==3770)
	a.Character:PivotTo(cf(home+vector(300,0,0)));b.Character:PivotTo(cf(home+vector(300,0,0)));now+=1;boss.Step()
	check('leaving territory removes target promptly',boss.Target==nil)
	now+=c.DisengageSeconds+1;boss.Step()
	check('combat timeout starts protected return to spawn',boss.State=='Returning' and not boss.Model:GetAttribute('BossDamageable'))
	boss.Step();check('arrival resets attempt and phase before next fight',boss.State=='Idle' and not boss.Engaged and boss.Humanoid.Health==2600)
	activate(a,vector(40,0,0));boss.Step();now+=1;boss.Step()
	workspace.Raycast=function() return {Instance=object('Part','Blocked',map)} end
	boss.Attack=nil;boss.State='Chasing';boss.LastSight=now;boss.ProgressPosition=nil;failPath=true
	local calls=pathCount;boss.Step();boss.Step();boss.Step()
	check('failed navigation is throttled rather than recomputed every tick',pathCount==calls+1)
	now+=c.UnreachableSeconds+0.1;boss.LastSight=now;boss.Step()
	check('stalled unreachable target is temporarily rejected without an infinite chase',boss.Target==nil and boss.Rejected[a]>now)
	failPath=false;workspace.Raycast=ray
	now+=c.DisengageSeconds+1;boss.Step();boss.Step()
	activate(a,vector(40,0,0));boss.Rejected={};boss.NextScan=0;boss.Step();now+=1;boss.Step()
	workspace.Raycast=function() return {Instance=object('Part','Blocked',map)} end
	boss.Attack=nil;boss.State='Chasing';boss.NextPath=0;delayPath=true;boss.Step()
	local pendingPath=latestPath
	S.Phase='Results';boss.Step();advance(1.1)
	check('round cleanup discards pending asynchronous path and destroys encounter',not boss.Model and pendingPath.Destroyed and boss.Waypoints==nil)
	workspace.Raycast=ray;S.GrantBossLoot=grant;queue={}
end
print('TOTAL INCLUDING BOSS: '..passed..' checks passed (deterministic APIs; no Studio gameplay).')
