-- Real deployment policy/engine adapter/service and personal-presentation module.
-- Deterministic doubles validate logic; no physics/render/network claims.
do
	local function seeded(seed)
		local r={Value=seed}
		function r:NextNumber(a,b)self.Value=(self.Value*48271)%2147483647;return a+(b-a)*(self.Value/2147483647)end
		function r:NextInteger(a,b)return math.min(b,math.floor(self:NextNumber(a,b+1)))end
		return r
	end
	local function fixed(value)
		return {NextNumber=function(self,a,b)return a+(b-a)*value end,NextInteger=function(self,a,b)return a end}
	end
	check('deployment defaults are exactly 5/20/50/25 with independent five percent interior chance',defaultWeights[1]==5 and defaultWeights[2]==20 and defaultWeights[3]==50 and defaultWeights[4]==25 and C.SpawnSettings.InteriorSpawnChance==0.05)
	local tally={0,0,0,0};local r=seeded(521)
	for _=1,100000 do local count=Deployment.Count(20,4,defaultWeights,r);tally[count]+=1 end
	for count,expected in ipairs({0.05,0.20,0.50,0.25}) do
		check('seeded weighted count '..count..' is within one percent of '..expected,math.abs(tally[count]/100000-expected)<0.01)
	end
	check('three players most common then four then two then one',tally[3]>tally[4] and tally[4]>tally[2] and tally[2]>tally[1])
	for _,case in ipairs({{0,1},{0.0499,1},{0.05,2},{0.2499,2},{0.25,3},{0.7499,3},{0.75,4},{0.9999,4}}) do
		check('weighted interval '..case[1]..' selects '..case[2],Deployment.Count(4,4,defaultWeights,fixed(case[1]))==case[2])
	end
	check('zero eligible or zero spawn capacity produces zero deployments',Deployment.Count(0,4,defaultWeights,r)==0 and Deployment.Count(5,0,defaultWeights,r)==0)
	check('one eligible player normalizes to one playable participant',Deployment.Count(1,4,defaultWeights,r)==1)
	check('two-player feasibility normalizes one weight to twenty percent',Deployment.Count(2,4,defaultWeights,fixed(0.1999))==1 and Deployment.Count(2,4,defaultWeights,fixed(0.20))==2)
	check('three-player feasibility normalizes to seventy-five total weight',Deployment.Count(3,4,defaultWeights,fixed(24.99/75))==2 and Deployment.Count(3,4,defaultWeights,fixed(25/75))==3)
	check('round capacity and spawn capacity cap the count',Deployment.Count(50,2,defaultWeights,fixed(0.99))==2)
	check('disabled absent invalid weights fail closed without invented participants',Deployment.Count(4,4,{[1]=0,[2]=-2,[3]=math.huge,[4]=0/0},r)==0 and Deployment.Count(2,4,{[4]=25},r)==0)
	local outside,inside={},{}
	for _,def in ipairs(Locations.Spawns) do table.insert(def.Interior and inside or outside,def) end
	local five=Deployment.Allocate(5,Locations.Spawns,{},0,seeded(12),65)
	local used={}
	for _,spawn in ipairs(five) do
		assert(not used[spawn.Id])
		used[spawn.Id]=true
		assert(#Deployment.Exits(spawn,Locations.Extractions,Locations.OppositeRegions,C.SpawnSettings.InteriorExtractionMinDistance)>0)
	end
	check("five distinct starts including hall have extraction routes by configuration",#five==5 and used["school-hall"])
	check("five cannot deploy without hall",not Deployment.Allocate(5,outside,{},0,seeded(12),65))
	local same,opposite,west,east=false,false,false,false
	for seed=1,240 do
		local starts=Deployment.Allocate(2,outside,inside,0,seeded(seed*917),65)
		assert(#starts==2 and starts[1].Id~=starts[2].Id)
		if starts[1].Region==starts[2].Region then same=true else opposite=true end
		west=west or (starts[1].Region=='West' and starts[2].Region=='West')
		east=east or (starts[1].Region=='East' and starts[2].Region=='East')
	end
	check('random pairs include same-side opposite-side west-only and east-only deployment',same and opposite and west and east)
	for count=1,4 do
		local starts=Deployment.Allocate(count,outside,inside,0,seeded(count*51),65);local seen={}
		for _,spawn in ipairs(starts) do assert(not seen[spawn.Id]);seen[spawn.Id]=true end
		check(count..'-player allocation occupies exactly distinct exterior locations',#starts==count)
	end
	check('insufficient locations and overlapping starts cannot double-assign',Deployment.Allocate(5,outside,{},0,r,65)==nil and Deployment.Allocate(2,{outside[1],outside[1]}, {},0,r,65)==nil)
	local extra=table.clone(outside);table.insert(extra,{Id='future-north',Region='North',Position=vector(0,-130,-150)})
	check('spawn expansion does not rely on four position indices',#Deployment.Allocate(5,extra,{},0,r,65)==5)
	for count=1,4 do
		local starts=Deployment.Allocate(count,outside,inside,1,r,65);local interiors=0
		for _,spawn in ipairs(starts) do if spawn.Interior then interiors+=1 end end
		check('interior replaces one exterior without increasing '..count..'-player count',#starts==count and interiors==1)
	end
	check('interior threshold activates below five percent',Deployment.Allocate(1,outside,inside,0.05,fixed(0.049),65)[1].Interior==true)
	check('interior threshold stays exterior at five percent',not Deployment.Allocate(1,outside,inside,0.05,fixed(0.05),65)[1].Interior)
	check('no valid interior keeps exterior assignments even with activation',not Deployment.Allocate(1,outside,{},1,r,65)[1].Interior)
	local byCount={{0,0},{0,0},{0,0},{0,0}};local independent=seeded(97531)
	for _=1,40000 do
		local count=Deployment.Count(4,4,defaultWeights,independent)
		local starts=Deployment.Allocate(count,outside,inside,0.05,independent,65)
		byCount[count][1]+=1
		for _,spawn in ipairs(starts) do if spawn.Interior then byCount[count][2]+=1 end end
	end
	for count,values in ipairs(byCount) do
		check('interior probability remains five percent independently for count '..count,math.abs(values[2]/values[1]-0.05)<0.015)
	end
	for _,spawn in ipairs(outside) do
		local exits=Deployment.Exits(spawn,Locations.Extractions,Locations.OppositeRegions,180)
		check(spawn.Id..' has only opposite-region extraction',#exits==1 and exits[1].Region==Locations.OppositeRegions[spawn.Region])
	end
	local meaningful=Deployment.Exits(inside[1],Locations.Extractions,Locations.OppositeRegions,180)
	check('interior can use either distant exterior extraction',#meaningful==2)
	local nearExit={Id='near',Region='West',Enabled=true,Position=inside[1].Position}
	check('interior cannot immediately extract nearby or at another interior exit',#Deployment.Exits(inside[1],{nearExit,{Id='inside',Interior=true,Position=vector(500,0,0)}},Locations.OppositeRegions,180)==0)
	local candidates={{Id='a'},{Id='b'},{Id='c'}};local usage={};local choices={}
	for _=1,300 do local exit=Deployment.Extraction(candidates,usage,r);usage[exit.Id]=(usage[exit.Id] or 0)+1;choices[exit.Id]=true end
	check('balanced random extraction allocation never differs by more than one',usage.a==100 and usage.b==100 and usage.c==100)
	local fakePlayers={'a','b','c','d','e','f'};local fairStates={};local last={};local maxWait=0
	for _,p in ipairs(fakePlayers) do fairStates[p]={Participated=-1};last[p]=0 end
	for round=1,100 do
		local line=Deployment.Queue(fakePlayers,fairStates,r);local count=Deployment.Count(6,4,defaultWeights,r)
		for i=1,count do local p=line[i];maxWait=math.max(maxWait,round-last[p]);last[p]=round;fairStates[p].Participated=round end
	end
	check('oldest participation priority prevents starvation with more players than capacity',maxWait<=6)
	fairStates.a.Participated=-1;fairStates.b.Participated=4;fairStates.c.Participated=5
	check('random tie-breaking never bypasses a longer-waiting player',Deployment.Queue({'c','b','a'},fairStates,r)[1]=='a')
	-- Adapter: fail closed on missing support, obstruction, loot proximity and no route.
	check('authored interior passes configured logical floor clearance loot and route checks',World.Spawn(inside[1],map,C.SpawnSettings,C.Containers)~=nil)
	floorValid=false;check('missing supporting floor excludes deployment',World.Spawn(outside[1],map,C.SpawnSettings,C.Containers)==nil);floorValid=true
	clearanceBlocked=true;check('occupied or obstructed character volume excludes deployment',World.Spawn(inside[1],map,C.SpawnSettings,C.Containers)==nil);clearanceBlocked=false
	local originalBounds,originalParts=workspace.GetPartBoundsInBox,workspace.GetPartsInPart
	function workspace:GetPartBoundsInBox()return {object('Part')}end
	check('merged mesh bounds do not reject a clear exact spawn volume',World.Spawn(outside[1],map,C.SpawnSettings,C.Containers)~=nil and not workspace:FindFirstChild('SpawnClearanceProbe'))
	function workspace:GetPartsInPart()error('simulated exact query failure')end
	check('spawn clearance query failure rejects candidate and removes temporary probe',World.Spawn(outside[1],map,C.SpawnSettings,C.Containers)==nil and not workspace:FindFirstChild('SpawnClearanceProbe'))
	workspace.GetPartBoundsInBox,workspace.GetPartsInPart=originalBounds,originalParts
	pathValid=false;check('inaccessible school candidate is excluded',World.Spawn(inside[1],map,C.SpawnSettings,C.Containers)==nil);pathValid=true
	local unsafe=table.clone(inside[1]);unsafe.Position=C.Containers[9].Position
	check('interior cannot start beside valuable loot',World.Spawn(unsafe,map,C.SpawnSettings,C.Containers)==nil)
	local disabled=table.clone(outside[1]);disabled.Enabled=false
	check('disabled start is unavailable',World.Spawn(disabled,map,C.SpawnSettings,C.Containers)==nil)
	local weights=C.SpawnSettings.PlayerCountWeights;local timings={C.RoundSeconds,C.IntermissionSeconds,C.ResultsSeconds}
	C.RoundSeconds=60;C.IntermissionSeconds=100;C.ResultsSeconds=1
	local function fixture(n,count)
		queue={};for _,p in ipairs(Players:GetPlayers()) do p.Parent=nil end
		Players.PlayerAdded=signal();Players.PlayerRemoving=signal();net.Action.OnServerEvent=signal();RS.FirstPersonEvent.OnServerEvent=signal()
		SSS.Shop.RoundPhase.Event=signal();SSS.Blaster.Events.Eliminated.Event=signal()
		moduleValues.Profiles.Load=function()return {Secured={},ScavengerCash=0,OwnedWeapons={},SessionOnly=true}end
		moduleValues.Profiles.Save=function()return true end
		C.SpawnSettings.PlayerCountWeights={[count]=1}
		S=loadSource('Service.luau',{script=modules.Service});moduleValues.Service=S;S.Init()
		local list={};for _=1,n do local p=player();joinQueue(p);table.insert(list,p) end
		return list
	end
	local function activeCount()local count=0;for _,s in pairs(S.States) do if s.Status=='Active' then count+=1 end end;return count end
	for count=1,4 do
		local list=fixture(7,count);check('server round deploys exactly configured '..count..' participants',S.StartRound() and activeCount()==count)
		local unique={};local activePlayer
		for p,s in pairs(S.States) do
			local d=snapshot(p)
			assert(d.Spawn==nil and d.Spawns==nil and d.PlayerCount==nil and d.Participants==nil and s.SpawnName==nil)
			if s.Status=='Active' then
				activePlayer=p;local key=s.LastPosition.X..':'..s.LastPosition.Z;assert(not unique[key]);unique[key]=true
				assert(d.Extraction.Id==s.Extraction.Id and d.Extraction.Zone==nil and d.Extraction.Round==S.RoundId)
				assert(d.GuaranteedExtraction.Id=='roof-exit' and d.GuaranteedExtraction.Zone==nil and d.GuaranteedExtraction.Round==S.RoundId)
			else assert(d.Extraction==false and d.GuaranteedExtraction==false and s.Extraction==nil and s.Participated==-1) end
		end
		check('round '..count..' offers the roof and each participant’s own exit without exposing spawn data',activePlayer~=nil)
		check('one surviving participant never ends the round early '..count,S.Phase=='Active')
		if count==1 then
			local p=activePlayer;local st=S.States[p];local assigned=st.Extraction.Zone
			local other=assigned==map.Extractions.Exit1 and map.Extractions.Exit2 or map.Extractions.Exit1
			p.Character:PivotTo(cf(other.Pad.Position))
			check('unassigned exit rejects extraction even with valid proximity',not S.StartExtract(p,other) and st.ExtractToken==nil)
			check('nil malformed and invented exit requests are rejected',not S.StartExtract(p,nil) and not S.StartExtract(p,'Exit1') and not S.StartExtract(p,{}) )
			p.Character:PivotTo(cf(assigned.Pad.Position+vector(25,0,0)))
			check('assigned exit still rejects distant participants',not S.StartExtract(p,assigned))
			p.Character:PivotTo(cf(assigned.Pad.Position));local participated=st.Participated;st.Participated-=1
			check('stale prior-round extraction assignment cannot authorize a new round',not S.StartExtract(p,assigned))
			st.Participated=participated
			p.Character:PivotTo(cf(assigned.Pad.Position));st.Unsecured={watch=1};st.BackpackItems=L.Instances(st.Unsecured)
			net.Action.OnServerEvent:Fire(p,'Extract',other,{Position=other.Pad.Position})
			check('remote rejects a destination outside the player’s allowed exits',st.ExtractZone==nil)
			advance(0.3)
			net.Action.OnServerEvent:Fire(p,'Extract','roof-exit')
			check('roof request still needs proximity to the roof pad',st.ExtractZone==nil)
			advance(0.3)
			local roof=map.Extractions:FindFirstChild('roof-exit')
			p.Character:PivotTo(cf(roof.Pad.Position))
			net.Action.OnServerEvent:Fire(p,'Extract','roof-exit')
			check('roof prompt begins the normal server countdown',st.ExtractZone==roof)
			advance(C.ExtractSeconds+0.2)
			check('solo round extracts and pays once without opponents',S.Phase=='Results' and st.Status=='Extracted' and st.ScavengerCash==1600)
			check('round completion clears all private assignment channel and marker state',st.Extraction==nil and st.ExtractToken==nil and st.ExtractZone==nil and snapshot(p).Extraction==false)
		else
			local p=activePlayer;local assigned=S.States[p].Extraction.Zone;p.Character:PivotTo(cf(assigned.Pad.Position))
			S.StartExtract(p,assigned);assigned:SetAttribute('Disabled',true);advance(0.2)
			check('assignment invalidation cancels an in-flight extraction '..count,S.States[p].ExtractToken==nil)
			assigned:SetAttribute('Disabled',nil);S.EndRound()
			for _,st in pairs(S.States) do assert(st.Extraction==nil and st.ExtractToken==nil) end
		end
	end
	fixture(0,1);check('zero eligible players never enter Active or consume a round id',not S.StartRound() and S.Phase~='Active' and S.RoundId==0)
	do
		local p=player();Players.PlayerAdded:Fire(p)
		local st=S.States[p]
		check('new player can prepare in the same-place lobby indefinitely',snapshot(p).Queued==false and not S.StartRound() and not p:GetAttribute('SOOSpectating'))
		net.Action.OnServerEvent:Fire(p,'Queue',true)
		check('lobby queue action deploys through the normal allocator',snapshot(p).Queued and S.StartRound() and st.Status=='Active')
		st.Unsecured={gem=1,bandage=1};st.BackpackItems=L.Instances({gem=1})
		st.BackpackItems.supply={Id='bandage',Units=1,Purchased=true}
		p.Character:PivotTo(st.Extraction.Zone.Pad.CFrame);assert(S.StartExtract(p,st.Extraction.Zone))
		RS.TDM.LeaveRoom.OnServerEvent:Fire(p,S.RoundId-1)
		check('delayed return from an earlier round leaves current extraction alone',st.Status=='Active' and st.ExtractToken~=nil)
		RS.TDM.LeaveRoom.OnServerEvent:Fire(p,S.RoundId)
		check('return cancels extraction and takes the player to the protected lobby',st.Queued==false and st.Status=='Waiting' and st.ExtractToken==nil and not p:GetAttribute('SOOSpectating') and (p.Character.HumanoidRootPart.Position-C.WaitingPosition).Magnitude<12)
		check('forfeiting a round pays nothing and preserves purchased supplies',st.ScavengerCash==0 and st.Unsecured.gem==nil and st.Unsecured.bandage==1 and not S.StartRound())
		advance(0.6);net.Action.OnServerEvent:Fire(p,'Queue',true)
		floorValid=false;check('unavailable deployment retains the queue and safe lobby',not S.StartRound() and st.Queued and st.Status=='Waiting')
		floorValid=true;check('queue retries successfully after spawn recovery',S.StartRound() and st.Status=='Active');S.EndRound()
	end
	fixture(7,2);local oldCapacity=C.MaxPlayersPerRound;C.MaxPlayersPerRound=2
	check('more waiting players cannot exceed configured round capacity',S.StartRound() and activeCount()==2);S.EndRound();C.MaxPlayersPerRound=oldCapacity
	fixture(7,1);floorValid=false
	check('no valid available starts prevents an active round',not S.StartRound() and S.RoundId==0);floorValid=true
	local list=fixture(2,1);local planned
	planningHook=function()planningHook=nil;task.wait(0.2)end
	task.spawn(function()planned=S.StartRound()end)
	check('concurrent round start is rejected while pathfinding yields',not S.StartRound() and S.Phase~='Active')
	Players.PlayerRemoving:Fire(list[1]);list[1].Parent=nil;advance(0.3)
	check('departure during yielding planning refreshes eligibility safely',planned and S.States[list[1]]==nil and S.States[list[2]].Status=='Active')
	list=fixture(1,1);local removedState=S.States[list[1]]
	SSS.Shop.RoundPhase.Event:Connect(function(phase)if phase=='start' then Players.PlayerRemoving:Fire(list[1]);list[1].Parent=nil end end)
	check('departure during deployment leaves no active phantom participant',S.StartRound() and activeCount()==0 and S.Phase=='Results' and S.States[list[1]]==nil and removedState.Extraction==nil)
	list=fixture(4,4);S.StartRound();local p=list[1];local old=S.States[p]
	Players.PlayerRemoving:Fire(p);p.Parent=nil
	check('departure removes private extraction immediately and preserves surviving round',old.Extraction==nil and old.ExtractToken==nil and S.States[p]==nil and S.Phase=='Active')
	S.EndRound();C.SpawnSettings.PlayerCountWeights=weights
	C.RoundSeconds,C.IntermissionSeconds,C.ResultsSeconds=table.unpack(timings);queue={}
	-- Existing map renderer shares this filter for its minimap and full map canvas.
	local coords=loadSource('MapCoordinates.luau',{script={Parent={MapConfig={}}},require=function()return {} end})
	check('both maps categorically reject spawn markers and public exit markers',not coords.AllowedMarker('Spawn',true) and not coords.AllowedMarker('Extraction',false) and coords.AllowedMarker('Extraction',true) and coords.AllowedMarker('Medical',false))
	check('replicated configuration contains no spawn or exit coordinate lists',C.Spawns==nil and C.Extractions==nil)
	check('legacy starts are absent from the replicated map',#map.Spawns:GetChildren()==0 and SS:FindFirstChild('Start1')~=nil)
	local public=map.Extractions.Exit1
	local publicLight=object('PointLight','PrivacyTestLight',public.Beacon);publicLight.Enabled=true
	local publicLabel=object('BillboardGui','PrivacyTestLabel',public.Beacon);publicLabel.Enabled=true
	public.Beacon.Transparency=0;public.Beacon.Extract.Enabled=true;World.HideExits(map)
	check('public extraction geometry has no shared activation prompt beacon light or label',public.Beacon.Transparency==1 and public.Pad.Transparency==1 and not public.Beacon.Extract.Enabled and not publicLight.Enabled and not publicLabel.Enabled)
	publicLight:Destroy();publicLabel:Destroy()
	check('server registry does not register spawn or extraction folders',not Sources['integrations/ServerScriptService.Scavenger.MapRegistry.luau']:find('watchFolder(map:WaitForChild("Spawns")',1,true) and not Sources['integrations/ServerScriptService.Scavenger.MapRegistry.luau']:find('watchFolder(map:WaitForChild("Extractions")',1,true))
	check('round HUD contains no spawn names or fixed participant count',not Sources['Client.client.luau']:find('4 scavengers',1,true) and not Sources['Service.luau']:find('Start: ',1,true))
	-- Execute the actual streaming-independent registry, including hostile old tags.
	local cs={GetTagged=function()return {map.Extractions.Exit1,SS.Start1} end}
	local tagAdded,tagRemoved=signal(),signal()
	function cs:GetInstanceAddedSignal()return tagAdded end
	function cs:GetInstanceRemovedSignal()return tagRemoved end
	services.CollectionService=cs
	local originalFullName=methods.GetFullName
	function methods:GetFullName()return self.Name end
	object('ModuleScript','MapConfig',net);moduleValues.MapConfig={Enabled=true,MarkerTag='SOOMapMarker',RegistryUpdateSeconds=0.5}
	local registryScript=object('Script','RegistryTest')
	task.spawn(function()loadSource('integrations/ServerScriptService.Scavenger.MapRegistry.luau',{script=registryScript})end)
	local sharedRegistry=net.MapMarkers
	local function noPrivateMarkers()
		for _,proxy in ipairs(sharedRegistry:GetChildren()) do if proxy:GetAttribute('Kind')=='Spawn' or proxy:GetAttribute('Kind')=='Extraction' then return false end end
		return true
	end
	check('actual registry publishes no private starts or extraction destinations',noPrivateMarkers() and #sharedRegistry:GetChildren()==#map.Containers:GetChildren())
	local tagged=object('Part','TaggedPrivateStart',map);tagged:SetAttribute('MapKind','Spawn');tagged:SetAttribute('MapVisibility','Public')
	local proxyCount=#sharedRegistry:GetChildren();tagAdded:Fire(tagged);advance(0.6)
	check('old public spawn tags cannot bypass registry privacy',#sharedRegistry:GetChildren()==proxyCount and noPrivateMarkers())
	tagged:SetAttribute('MapKind','Landmark');tagAdded:Fire(tagged);advance(0.6)
	check('ordinary tagged landmarks still use existing map registry',#sharedRegistry:GetChildren()==proxyCount+1)
	tagged:SetAttribute('MapKind','Extraction');advance(0.6)
	check('changing a public landmark to a private extraction removes its proxy',#sharedRegistry:GetChildren()==proxyCount and noPrivateMarkers())
	registryScript.Destroying:Fire();tagged:Destroy();methods.GetFullName=originalFullName;queue={}
	-- Real personal presentation creates only local markers/geometry from one snapshot.
	local registry=object('Folder','MapMarkers',net);local me=player();Players.LocalPlayer=me
	me:SetAttribute('ScavengerStatus','Active');me:SetAttribute('SOOSpectating',false)
	local enums=env.Enum;local oldMaterial=enums.Material;enums.Material={Fabric='Fabric',Neon='Neon'};enums.Font={GothamBold='Bold'}
	local unit={fromOffset=function(x,y)return {X=x,Y=y}end,fromScale=function(x,y)return {X=x,Y=y}end}
	local presentation=loadSource('ExtractionPresentation.luau',{UDim2=unit}).Start()
	local function personal(id,round,status)
		return {Phase='Active',Status=status or 'Active',Round=round,Extraction={Id=id,Round=round,Name='Assigned Exit',Position=vector(300,-130,265)}}
	end
	presentation.Apply(personal('a',1))
	check('own assignment creates exactly one private map marker and beacon',#registry:GetChildren()==1 and registry.PersonalExtraction:GetAttribute('Id')=='a' and workspace:FindFirstChild('PersonalExtraction')~=nil)
	local oldFireServer=methods.FireServer
	function methods:FireServer(...)self.PrivacyRequest={...}end
	workspace.PersonalExtraction.Beacon.Extract.Triggered:Fire()
	check('personal extraction prompt sends only its exit ID',#net.Action.PrivacyRequest==2 and net.Action.PrivacyRequest[1]=='Extract' and net.Action.PrivacyRequest[2]=='a')
	local both=personal('a',1)
	both.GuaranteedExtraction={Id='roof-exit',Round=1,Name='ROOF EXIT',Position=vector(-230,-68.7411,237)}
	presentation.Apply(both)
	check('roof gets a second map marker without replacing the assigned exit',#registry:GetChildren()==2 and registry.GuaranteedExtraction:GetAttribute('Id')=='roof-exit' and registry.PersonalExtraction:GetAttribute('Id')=='a')
	workspace.GuaranteedExtraction.Beacon.Extract.Triggered:Fire()
	check('roof prompt sends the roof ID',net.Action.PrivacyRequest[2]=='roof-exit')
	methods.FireServer=oldFireServer
	presentation.Apply(personal('b',2))
	check('new assignment removes obsolete local extraction markers',#registry:GetChildren()==1 and registry.PersonalExtraction:GetAttribute('Id')=='b' and not workspace:FindFirstChild('GuaranteedExtraction'))
	presentation.Apply(personal('a',1))
	check('stale prior-round assignment cannot replace current marker',registry.PersonalExtraction:GetAttribute('Id')=='b')
	presentation.Apply({Phase='Results',Status='Survived',Round=2,Extraction=false})
	check('round results remove map marker local prompt and world effects',#registry:GetChildren()==0 and workspace:FindFirstChild('PersonalExtraction')==nil)
	me:SetAttribute('SOOSpectating',true);presentation.Apply(personal('target-exit',3))
	check('spectator never renders another players destination',#registry:GetChildren()==0)
	me:SetAttribute('SOOSpectating',false);presentation.Apply(personal('own',4));me:SetAttribute('ScavengerStatus','Eliminated')
	check('elimination removes marker immediately before next network snapshot',#registry:GetChildren()==0)
	me:SetAttribute('ScavengerStatus','Active');presentation.Apply(personal('own',5));me.CharacterRemoving:Fire()
	check('character removal removes personal extraction presentation',#registry:GetChildren()==0)
	presentation.Destroy();registry:Destroy()
	local withoutMap=loadSource('ExtractionPresentation.luau',{UDim2=unit}).Start()
	withoutMap.Apply(personal('own',6))
	check('disabling or delaying the map registry never blocks the physical extraction UI',workspace:FindFirstChild('PersonalExtraction')~=nil)
	local lateRegistry=object('Folder','MapMarkers',net)
	check('late map registry receives the current personal assignment',lateRegistry.PersonalExtraction and lateRegistry.PersonalExtraction:GetAttribute('Id')=='own')
	withoutMap.Destroy();lateRegistry:Destroy();enums.Material=oldMaterial
end
