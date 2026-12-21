-- Actual regular-bot modules. Engine APIs/physics are deterministic doubles.
do
	queue={}
	function task.spawn(fn,...)local co=coroutine.create(fn);resume(co,{...});return co end
	function task.cancel(co)for i=#queue,1,-1 do if queue[i].co==co then table.remove(queue,i) end end end
	env.Enum.SurfaceType={Smooth="Smooth"};env.Enum.HumanoidRigType={R6="R6"};env.Enum.HumanoidDisplayDistanceType={None="None"}
	for _,name in ipairs({"SchoolBotConfig","SchoolBotPolicy","SchoolBotWorld","SchoolBotRig","SchoolBotService"}) do object("ModuleScript",name,modules) end
	local config=loadSource("SchoolBotConfig.luau");moduleValues.SchoolBotConfig=config
	local policy=loadSource("SchoolBotPolicy.luau");moduleValues.SchoolBotPolicy=policy
	services.PhysicsService={IsCollisionGroupRegistered=function()return false end,RegisterCollisionGroup=function()end,CollisionGroupSetCollidable=function()end}
	local world=loadSource("SchoolBotWorld.luau",{script=modules.SchoolBotWorld});moduleValues.SchoolBotWorld=world
	local rig=loadSource("SchoolBotRig.luau");moduleValues.SchoolBotRig=rig
	local Bots=loadSource("SchoolBotService.luau",{script=modules.SchoolBotService})
	check("regular bot starting balance matches requested values",config.Health==80 and config.Damage==5 and config.AttackCooldown==1.8 and config.DetectionRadius==30 and config.PursuitDistance==50)
	check("regular bots are substantially weaker than commander",config.Health<C.Boss.BaseHealth/10 and config.Damage<C.Boss.Damage/5)
	check("six bots by default with a hard eight-bot cap",policy.Count(config)==6 and #config.Areas==8)
	local c=table.clone(config);c.Population=100;check("population cannot exceed eight areas",policy.Count(c)==8)
	c.Population=0/0;check("invalid population fails closed",policy.Count(c)==0);c.Population=-5;check("negative population disables bots",policy.Count(c)==0)
	local area={Id="test",Home=vector(),Radius=16}
	check("pursuit uses a 50-stud home leash rather than unlimited target following",policy.InPursuit(area,vector(49,3,0),50) and not policy.InPursuit(area,vector(40,3,40),50))
	check("bots remain on their assigned school floor",not policy.InPursuit(area,vector(0,10,0),50))
	local zones={{Position=vector(0,3,0),Radius=13}}
	check("route segments cannot cut through protected chest/spawn/extraction anchors",not policy.SafeSegment(vector(-20,3,0),vector(20,3,0),zones))
	check("pursuit paths may leave small patrol area but never home leash",policy.SafePath(area,vector(0,3,0),{{Position=vector(0,3,0)},{Position=vector(40,3,0)}},{},80,50) and not policy.SafePath(area,vector(0,3,0),{{Position=vector(0,3,0)},{Position=vector(51,3,0)}},{},80,50))
	for _,old in ipairs(Players:GetPlayers()) do old.Parent=nil end
	local a,b=player(),player()
	a.Character.DescendantRemoving=signal();b.Character.DescendantRemoving=signal()
	local credited={}
	local service={BotDefeated=function(p,h,k)table.insert(credited,{p,h,k})end,Phase="Active",Deadline=now+10000,RoundId=17,States={}}
	for _,pl in ipairs({a,b}) do
		service.States[pl]={Status="Active",Participated=17};pl:SetAttribute("ScavengerStatus","Active");pl:SetAttribute("SOOSpectating",false)
		pl.Character:PivotTo(cf(300,3,0))
	end
	check("active living participants are eligible",policy.Eligible(a,service,now)~=nil)
	a:SetAttribute("SOOSpectating",true);check("spectators are never eligible targets",not policy.Eligible(a,service,now));a:SetAttribute("SOOSpectating",false)
	service.States[a].Status="Eliminated";check("authoritative eliminated state overrides forged active attribute",not policy.Eligible(a,service,now));service.States[a].Status="Active"
	service.States[a].SpectatorRound=17;check("same-round spectator latch is enforced",not policy.Eligible(a,service,now));service.States[a].SpectatorRound=nil
	service.States[a].SaveFailed=true;check("failed profile is not attackable",not policy.Eligible(a,service,now));service.States[a].SaveFailed=nil
	local ff=object("ForceField","Safe",a.Character);check("forcefield-protected player is not targetable",not policy.Eligible(a,service,now));ff:Destroy()
	ff=object("ForceField","Safe",a.Character.HumanoidRootPart);check("root forcefield also protects player",not policy.Eligible(a,service,now));ff:Destroy()
	a.Character.HumanoidRootPart.Anchored=true;check("contained invulnerable character is not targeted",not policy.Eligible(a,service,now));a.Character.HumanoidRootPart.Anchored=false
	check("expired rounds cannot grant targets",not policy.Eligible(a,service,service.Deadline))
	local ray=workspace.Raycast;local overlap=workspace.GetPartsInPart
	local floor=true;local collision=false;local steep=false
	workspace.Raycast=function(_,origin)return floor and {Position=vector(origin.X,0,origin.Z),Normal=vector(0,steep and .5 or 1,0)} or nil end
	workspace.GetPartsInPart=function()return collision and {object("Part")} or {}end
	local probeFolder=object("Folder","ProbeFixture",map)
	check("bot home requires open supported floor",world.Stand(area,vector(0,3,0),{},config,probeFolder,nil,true)~=nil)
	floor=false;check("missing floor rejects spawn",not world.Stand(area,vector(0,3,0),{},config,probeFolder,nil,true));floor=true
	steep=true;check("steep floor rejects spawn",not world.Stand(area,vector(0,3,0),{},config,probeFolder,nil,true));steep=false
	collision=true;check("exact collision detects walls/furniture and destroys probe",not world.Stand(area,vector(0,3,0),{},config,probeFolder,nil,true) and not workspace:FindFirstChild("SchoolBotClearanceProbe"));collision=false
	a.Character:PivotTo(cf(10,3,0));check("bots cannot spawn within 32 studs of players",not world.Stand(area,vector(0,3,0),{},config,probeFolder,nil,true));a.Character:PivotTo(cf(300,3,0))
	check("protected chest anchors reject bot homes",not world.Stand(area,vector(0,3,0),zones,config,probeFolder,nil,true))
	local points=world.PathPoints(area,{{Position=vector(0,-1.2,0)},{Position=vector(5,-.9,0)}},config,probeFolder)
	check("real floor-height waypoints normalize to root-height arrival points",points and points[1].Position.Y==3 and points[2].Position.Y==3)
	check("different-floor paths cannot normalize into valid routes",not world.PathPoints(area,{{Position=vector(0,10,0)}},config,probeFolder))
	local sightParams
	workspace.Raycast=function(_,_,_,params)sightParams=params;return nil end
	check("actual sight adapter accepts unobstructed player",world.Sight({Root=a.Character.HumanoidRootPart,Model=probeFolder},b.Character,b.Character.HumanoidRootPart))
	workspace.Raycast=function()return {Instance=object("Part","Wall")}end
	check("actual sight adapter rejects collidable walls",not world.Sight({Root=a.Character.HumanoidRootPart,Model=probeFolder},b.Character,b.Character.HumanoidRootPart) and sightParams.RespectCanCollide)
	workspace.Raycast=ray;workspace.GetPartsInPart=overlap;probeFolder:Destroy()
	c=table.clone(config);c.Population=2;c.Areas={area,{Id="second",Home=vector(100,0,0),Radius=16}}
	local visible=true;local open=true;local blocked=false
	local adapter={Stand=function(region,position,exclusions,_,_,pursuit)
		return open and (pursuit and policy.InPursuit(region,position,pursuit) or not pursuit and policy.InArea(region,position)) and policy.SafeSegment(position,position,exclusions) and position or nil
	end,PathPoints=function(_,p)return p end,ClearOfPlayers=world.ClearOfPlayers,Sight=function()return visible end,Bind=world.Bind,Unbind=world.Unbind}
	local requests=0;local latest;local delay=false;local noPath=false;local custom
	local solver={CreatePath=function(_,parameters)
		requests+=1;local path=object("Path");path.Blocked=signal();path.Parameters=parameters;latest=path
		function path:ComputeAsync(start,goal)self.Start=start;self.Goal=goal;if delay then task.wait(10) end;self.Status=noPath and "NoPath" or "Success" end
		function path:GetWaypoints()return custom or {{Position=self.Start},{Position=self.Goal}}end
		return path
	end}
	local sys=Bots.New(service,c,adapter,rig,solver,Players,function()return now end,env.Random.new())
	sys.Folder=object("Folder","SchoolBotFixture",map);sys.Exclusions={}
	sys:Step();check("round grace prevents immediate deployment ambush",next(sys.Records)==nil)
	now+=c.RoundGrace;sys:Step();local r=sys.Records[1]
	check("only one bot spawns per spawn interval",r~=nil and sys.Records[2]==nil)
	now+=c.SpawnInterval;sys:Step();local second=sys.Records[2]
	check("population fills separate configured school areas",second~=nil and r.Root.Position.X==0 and second.Root.Position.X==100)
	check("bot rig is shootable server-owned 80 HP without ambient immunity",r.Humanoid.Health==80 and r.Root.ServerOwned and r.Root.CanQuery and not r.Model:FindFirstChildOfClass("ForceField") and r.Model:GetAttribute("SOOSchoolBot") and not r.Model:GetAttribute("SOOAmbient"))
	check("bots never use touch damage or carry loot/weapons",not r.Collider.CanTouch and not r.Model:FindFirstChildOfClass("Tool"))
	check("two concurrent players receive nonblocking constraints",r.PassThrough[a] and r.PassThrough[b])
	local accessory=object("Part","Accessory",a.Character)
	check("new player parts receive pass-through constraints",r.PassThrough[a].Parts[accessory]~=nil)
	a.Character.DescendantRemoving:Fire(accessory);accessory:Destroy()
	check("removed player parts release constraints immediately",r.PassThrough[a].Parts[accessory]==nil)
	a.Character:PivotTo(cf(20,3,0));now=r.GraceUntil-.01;sys:Update(r)
	check("new bot cannot attack during spawn grace",r.Target==nil and a.Character.Humanoid.Health==100)
	now+=.02;sys:Update(r);check("visible nearby player transitions IDLE to ALERT",r.State=="ALERT" and r.Target==a)
	sys:Update(r);check("alert reaction window prevents instant attacks",r.State=="ALERT" and not r.Attack)
	now+=c.AlertSeconds+.01;sys:Update(r);check("alert transitions to CHASE",r.State=="CHASE")
	sys:Update(r);check("chase uses bounded pathfinding",r.Points and latest.Parameters.AgentCanJump==false and latest.Goal.X<20)
	local requested=requests;sys:Plan(second,vector(110,3,0),false)
	check("all bots share a global path request throttle",requests==requested)
	sys:Update(r);check("chase follows waypoints with Humanoid MoveTo",r.Humanoid.MoveGoal~=nil)
	a.Character:PivotTo(cf(3,3,0));sys:Update(r)
	check("melee enters ATTACK with a windup before damage",r.State=="ATTACK" and r.Attack and a.Character.Humanoid.Health==100)
	now+=c.AttackWindup-.01;sys:Update(r);check("attack cannot hit before windup completes",a.Character.Humanoid.Health==100)
	now+=.02;sys:Update(r);check("server melee applies exactly five damage",a.Character.Humanoid.Health==95 and sys.Stats.Attacks==1)
	sys:Update(r);sys:ResolveAttack(r);check("same swing cannot apply damage twice",a.Character.Humanoid.Health==95 and sys.Stats.Attacks==1)
	check("cooldown blocks overlapping attacks",not r.Attack)
	now=r.NextAttack+.01;sys:Update(r);visible=false;now+=c.AttackWindup+.01;sys:Update(r)
	check("wall appearing during windup prevents damage",a.Character.Humanoid.Health==95 and sys.Stats.Attacks==1);visible=true
	now=r.NextAttack+.01;sys:Update(r);local safe=object("ForceField","Safe",a.Character);now+=c.AttackWindup+.01;sys:Update(r)
	check("forcefield gained during windup cancels swing and disengages",a.Character.Humanoid.Health==95 and r.State=="RETURN" and not r.Attack);safe:Destroy()
	sys:Update(r);check("returned bot pauses instead of immediately reacquiring",r.State=="IDLE" and not r.Target)
	a.Character.Humanoid.MaxHealth=200;a.Character.Humanoid.Health=200
	now+=c.ScanSeconds+.01;sys:Update(r);now+=c.AlertSeconds+.01;sys:Update(r);sys:Update(r);now+=c.AttackWindup+.01;sys:Update(r)
	check("existing health boosts remain intact under normal damage API",a.Character.Humanoid.MaxHealth==200 and a.Character.Humanoid.Health==195)
	a.Character:PivotTo(cf(60,3,0));sys:Update(r)
	check("escaped player beyond pursuit leash triggers RETURN",r.State=="RETURN" and not r.Target)
	sys:Update(r);a.Character:PivotTo(cf(20,3,0));visible=false;now+=c.ScanSeconds+.01;sys:Update(r)
	check("walls prevent initial detection",not r.Target);visible=true
	a:SetAttribute("SOOSpectating",true);now+=c.ScanSeconds+.01;sys:Update(r)
	check("spectator inside detection range is ignored",not r.Target);a:SetAttribute("SOOSpectating",false)
	b.Character:PivotTo(cf(10,3,0));now+=c.ScanSeconds+.01;sys:Update(r)
	check("two-player scan picks nearest eligible target",r.Target==b)
	b.Character.Humanoid.Health=0;sys:Update(r);check("dead target immediately cancels chase",r.State=="RETURN" and not r.Target);b.Character.Humanoid.Health=100;b.Character:PivotTo(cf(300,3,0))
	sys:Update(r);a.Character:PivotTo(cf(300,3,0));r.Until=0;r.NextMove=0;r.NextPath=0;sys.NextPath=0
	sys:Update(r);check("no target causes PATROL within assigned room",r.State=="PATROL" and r.Points)
	local path=latest;path.Blocked:Fire(1);check("blocked waypoint behind NPC does not restart navigation",r.Path==path)
	path.Blocked:Fire(2);check("forward obstacle clears path and applies retry backoff",r.Points==nil and r.Failures==1 and r.NextMove>now and path.Destroyed)
	check("blocked listener is disconnected when path discarded",path.Blocked:Count()==0)
	now+=c.RetrySeconds+6;r.NextPath=0;sys.NextPath=0;sys:Plan(r,vector(10,3,0),false)
	now+=c.StuckSeconds+.01;sys:Follow(r);check("stationary NPC does not push into geometry forever",r.Failures==2 and not r.Points)
	noPath=true;now+=20;r.NextMove=0;r.NextPath=0;sys.NextPath=0;sys:Plan(r,vector(10,3,0),false)
	check("three navigation failures remove bot and delay respawn",r.Removed and not sys.Records[1] and sys.Retry[1]==now+c.RespawnSeconds);noPath=false
	check("dead/removed bot releases target lookup and character listeners",not sys.ByHumanoid[r.Humanoid] and next(r.PassThrough)==nil and r.Humanoid.Died:Count()==0)
	open=false;sys:Spawn(1);check("invalid spawn is skipped safely",not sys.Records[1]);open=true
	r=sys:Spawn(1);delay=true;r.NextMove=0;r.NextPath=0;sys.NextPath=0;sys:Plan(r,vector(10,3,0),false);local pending=latest
	now+=c.PathTimeout+.01;sys:Update(r);requested=requests
	check("solver timeout stops route while preserving one outstanding request",r.Failures==1 and sys.Busy and requests==requested)
	advance(11);check("late solver result cannot attach after timeout",pending.Destroyed and not r.Points and not sys.Busy)
	delay=true;r.NextMove=0;r.NextPath=0;sys.NextPath=0;sys:Plan(r,vector(10,3,0),false);pending=latest
	service.Phase="Results";sys:Step()
	check("round end clears bots and cancels pending path work",next(sys.Records)==nil and not sys.Busy and pending.Destroyed)
	advance(11);check("canceled path callback cannot resurrect a bot",next(sys.Records)==nil);delay=false
	service.Phase="Active";service.RoundId+=1;for _,s in pairs(service.States) do s.Participated=service.RoundId end
	sys:Step();now+=c.RoundGrace;sys:Step();r=sys.Records[1]
	check("new round resets bounded spawn budgets",r~=nil and sys.Spawns[1]==1)
	a.Character:PivotTo(cf(20,3,0));r.GraceUntil=0
	check("validated player weapon damage can hurt regular bot",sys:DamageBot(a,r.Humanoid,35) and r.Humanoid.Health==45)
	check("invalid numeric weapon damage is rejected",not sys:DamageBot(a,r.Humanoid,0/0) and not sys:DamageBot(a,r.Humanoid,-5))
	a:SetAttribute("SOOSpectating",true);check("spectator cannot damage regular bots",not sys:DamageBot(a,r.Humanoid,35));a:SetAttribute("SOOSpectating",false)
	local stale=r.Humanoid;sys:DamageBot(a,stale,100)
	check("only lethal regular bot damage credits XP once",#credited==1 and credited[1][1]==a and credited[1][2]==stale and credited[1][3]=="Regular")
	check("lethal weapon damage cleans model without loot",r.Removed and not sys.ByHumanoid[stale] and not sys:DamageBot(a,stale,100))
	while sys.Spawns[1]<c.MaxSpawnsPerSlotPerRound do r=sys:Spawn(1);sys:Remove(r) end
	check("per-slot round respawn budget cannot grow unbounded",sys.Spawns[1]==c.MaxSpawnsPerSlotPerRound and not sys:Spawn(1))
	local displaced=sys:Spawn(2);sys.Exclusions={{Position=displaced.Root.Position,Radius=4}};sys:Update(displaced)
	check("bot forced into protected extraction/start area is removed before attacking",displaced.Removed)
	sys:Destroy();sys:Destroy();check("shutdown is idempotent with no remaining models or paths",not sys.Running and sys.Folder.Destroyed and not sys.Busy)
	-- Exercise real combat eligibility and reward handlers; ordinary enemies remain unchanged.
	RS:SetAttribute("GameMode","Scavenger");net:SetAttribute("Phase","Active");net:SetAttribute("Deadline",now+100)
	a:SetAttribute("ScavengerStatus","Active");a.Neutral=true
	local model=object("Model","SchoolBotRewardFixture",map);local hum=object("Humanoid","Humanoid",model)
	model:SetAttribute("SOOSchoolBot",true);model:SetAttribute("SchoolBotDamageable",true)
	local damage=loadSource("integrations/ReplicatedStorage.Blaster.Utility.canPlayerDamageHumanoid.luau")
	check("client/server weapon eligibility permits living regular bots",damage(a,hum))
	model:SetAttribute("SchoolBotDamageable",false);check("removed regular bots are not damage candidates",not damage(a,hum));model:SetAttribute("SchoolBotDamageable",true)
	RS:SetAttribute("GameMode","Classic");check("regular bots cannot enter Classic combat",not damage(a,hum));RS:SetAttribute("GameMode","Scavenger")
	for _,pl in ipairs(Players:GetPlayers()) do pl.Parent=nil end
	local fresh=loadSource("Service.luau",{script=modules.Service});fresh.Init();a.Parent=Players;fresh.States[a]={Status="Active"};a:SetAttribute("Kills",0)
	SSS.Blaster.Events.Eliminated:Fire(a,hum);check("forged regular-bot elimination grants no Scavenger kill count",a:GetAttribute("Kills")==0)
	model:SetAttribute("SOOSchoolBot",false);hum:SetAttribute("ScavengerCounted",nil);SSS.Blaster.Events.Eliminated:Fire(a,hum)
	check("ordinary PvP elimination still counts normally",a:GetAttribute("Kills")==1)
	local oldEvent=SSS.Blaster.Events.Eliminated.Event;local oldPhase=SSS.Shop.RoundPhase.Event
	SSS.Blaster.Events.Eliminated.Event=signal();SSS.Shop.RoundPhase.Event=signal();RS:SetAttribute("GameMode","Classic")
	loadSource("integrations/ServerScriptService.Shop.ShopServer.luau");SSS.Shop.RoundPhase:Fire("start");a:SetAttribute("Coins",100)
	model:SetAttribute("SOOSchoolBot",true);SSS.Blaster.Events.Eliminated:Fire(a,hum)
	check("forged regular-bot kill cannot farm Classic Coins",a:GetAttribute("Coins")==100)
	model:SetAttribute("SOOSchoolBot",false);SSS.Blaster.Events.Eliminated:Fire(a,hum);check("ordinary Classic kill retains 25-Coin reward",a:GetAttribute("Coins")==125)
	local cache={};local studio=Run.IsStudio;Run.IsStudio=function()return false end
	services.DataStoreService.GetOrderedDataStore=function()return {GetAsync=function()return 0 end,SetAsync=function(_,key,value)cache[key]=value end}end
	SSS.Blaster.Events.Eliminated.Event=signal();loadSource("integrations/ServerScriptService.SubPlaceKillTracker.luau")
	model:SetAttribute("SOOSchoolBot",true);SSS.Blaster.Events.Eliminated:Fire(a,hum)
	check("forged regular-bot kill cannot farm global leaderboard points",not cache[tostring(a.UserId)])
	model:SetAttribute("SOOSchoolBot",false);SSS.Blaster.Events.Eliminated:Fire(a,hum);check("ordinary global kill retains one point",cache[tostring(a.UserId)]==1)
	Run.IsStudio=studio;SSS.Blaster.Events.Eliminated.Event=oldEvent;SSS.Shop.RoundPhase.Event=oldPhase;RS:SetAttribute("GameMode","Scavenger");model:Destroy();queue={}
end
print("TOTAL INCLUDING SCHOOL BOTS: "..passed.." checks passed (deterministic APIs; no Studio gameplay).")
