-- Executed by run.py with the current source strings, without modifying the modules.
local passed=0
local function check(name, condition)
	assert(condition,name);passed+=1;print('PASS: '..name)
end
local function signal()
	local handlers={}
	return {
		Count=function()local n=0;for _,v in ipairs(handlers) do if v[1].Connected then n+=1 end end;return n end,
		Connect=function(self,fn)
			local c={Connected=true};function c:Disconnect() self.Connected=false end
			table.insert(handlers,{c,fn});return c
		end,
		Fire=function(self,...)
			for _,v in ipairs(table.clone(handlers)) do if v[1].Connected then v[2](...) end end
		end,
	}
end
local now=0;local queue={}
local function enqueue(co,at,args) table.insert(queue,{co=co,at=at,args=args or {}}) end
local function resume(co,args)
	local ok,delay=coroutine.resume(co,table.unpack(args or {}));assert(ok,delay)
	if coroutine.status(co)~='dead' then enqueue(co,now+(delay or 0.01)) end
end
local task={}
function task.spawn(fn,...) resume(coroutine.create(fn),{...}) end
function task.delay(t,fn,...) enqueue(coroutine.create(fn),now+t,{...}) end
function task.defer(fn,...) enqueue(coroutine.create(fn),now+0.0001,{...}) end
function task.wait(t) return coroutine.yield(t or 0.01) end
local function advance(t)
	local target=now+t;local count=0
	while true do
		table.sort(queue,function(a,b) return a.at<b.at end)
		if not queue[1] or queue[1].at>target then break end
		local entry=table.remove(queue,1);now=entry.at;resume(entry.co,entry.args)
		count+=1;assert(count<10000,'Scheduler failed to settle')
	end
	now=target
end
local Vec={};Vec.__index=function(v,k)
	if k=='Magnitude' then return math.sqrt(v.X*v.X+v.Y*v.Y+v.Z*v.Z) end
	return Vec[k]
end
local function vector(x,y,z) return setmetatable({X=x or 0,Y=y or 0,Z=z or 0},Vec) end
Vec.__add=function(a,b)return vector(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
Vec.__sub=function(a,b)return vector(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
Vec.__mul=function(a,b)return vector(a.X*b,a.Y*b,a.Z*b) end
local CF={};CF.__index=CF
local function cf(x,y,z) return setmetatable({Position=type(x)=='table' and x or vector(x,y,z),LookVector=vector(0,0,-1)},CF) end
CF.__add=function(a,b) return cf(a.Position+b) end
CF.__mul=function(a,b) return cf(a.Position+b.Position) end
function CF:PointToObjectSpace(p) return p-self.Position end
local methods={};local mt={}
mt.__index=function(o,k)
	if methods[k] then return methods[k] end
	if o.props[k]~=nil then return o.props[k] end
	for _,child in ipairs(o.children) do if child.Name==k then return child end end
end
mt.__newindex=function(o,k,v)
	local old=o.props[k]
	if k=='Parent' and old~=v then
		if old then for i,c in ipairs(old.children) do if c==o then table.remove(old.children,i);break end end end
		o.props[k]=v
		if v then
			table.insert(v.children,o);v.ChildAdded:Fire(o)
			local ancestor=v;while ancestor do ancestor.DescendantAdded:Fire(o);ancestor=ancestor.Parent end
		end
	elseif k=='Health' then o.props[k]=v;o.HealthChanged:Fire(v);if v<=0 and old and old>0 then o.Died:Fire() end
	elseif k=='CFrame' then o.props[k]=v;o.props.Position=v.Position
	else o.props[k]=v end
end
local function object(class,name,parent)
	local o=setmetatable({props={ClassName=class,Name=name or class},children={},attrs={},signals={}},mt)
	o.ChildAdded=signal();o.DescendantAdded=signal();o.CharacterAdded=signal();o.CharacterRemoving=signal();o.Destroying=signal()
	o.Event=signal();o.OnServerEvent=signal();o.Triggered=signal();o.PromptButtonHoldBegan=signal();o.PromptButtonHoldEnded=signal()
	o.HealthChanged=signal();o.Died=signal()
	if class=='Tool' then o.Activated=signal() end
	if class=='Humanoid' then o.MaxHealth=100;o.Health=100 end
	if class=='Part' or class=='SpawnLocation' then o.CFrame=cf() end
	if parent then o.Parent=parent end
	return o
end
function methods:GetChildren() return table.clone(self.children) end
function methods:FindFirstChild(name) for _,v in ipairs(self.children) do if v.Name==name then return v end end end
function methods:WaitForChild(name) local child=self:FindFirstChild(name);assert(child,name);return child end
function methods:FindFirstChildOfClass(class) for _,v in ipairs(self.children) do if v.ClassName==class then return v end end end
function methods:FindFirstAncestorOfClass(class) local p=self.Parent;while p do if p:IsA(class) then return p end;p=p.Parent end end
function methods:IsA(class) return self.ClassName==class or (class=='BasePart' and (self.ClassName=='Part' or self.ClassName=='SpawnLocation')) or (class=='Light' and self.ClassName=='PointLight') end
function methods:GetDescendants()
	local result={};local function visit(o)for _,child in ipairs(o:GetChildren()) do table.insert(result,child);visit(child) end end
	visit(self);return result
end
function methods:IsDescendantOf(parent) local p=self.Parent;while p do if p==parent then return true end;p=p.Parent end;return false end
function methods:SetAttribute(k,v) self.attrs[k]=v;if self.signals[k] then self.signals[k]:Fire() end end
function methods:GetAttribute(k) return self.attrs[k] end
function methods:GetAttributeChangedSignal(k) self.signals[k]=self.signals[k] or signal();return self.signals[k] end
function methods:Destroy() if self.Destroyed then return end;self.Destroying:Fire();self.Parent=nil;self.Destroyed=true end
function methods:Clone() local c=object(self.ClassName,self.Name);c.attrs=table.clone(self.attrs);return c end
function methods:Fire(...) self.Event:Fire(...) end
function methods:FireClient(player,...)
	self.Last={player,...};self.Updates=self.Updates or {};self.Updates[player]=self.Last[2]
end
function methods:PivotTo(value) self.HumanoidRootPart.CFrame=value end
function methods:UnequipTools() end
function methods:TakeDamage(value) self.Health=math.max(0,self.Health-value) end
function methods:Kick(message) self.Kicked=message end
local Players=object('Players');Players.PlayerAdded=signal();Players.PlayerRemoving=signal()
function Players:GetPlayers() return self:GetChildren() end
function Players:GetPlayerFromCharacter(ch) for _,p in ipairs(self.children) do if p.Character==ch then return p end end end
local RS=object('ReplicatedStorage');RS:SetAttribute('GameMode','Scavenger')
local SSS=object('ServerScriptService');local SS=object('ServerStorage')
local starterPack=object('StarterPack')
object('Tool','Deagle',starterPack):SetAttribute('damage',35)
local blaster=object('Folder','Blaster',RS)
object('ModuleScript','Constants',blaster)
object('ModuleScript','canPlayerDamageHumanoid',object('Folder','Utility',blaster))
local workspace=object('Workspace')
function workspace:GetServerTimeNow() return now end
local floorValid=true;local clearanceBlocked=false;local pathValid=true;local planningHook
local deathFloorValid=true;local deathClearanceBlocked=false
function workspace:Raycast(origin,direction)
	if direction.X==0 and direction.Y==-4 and direction.Z==0 and floorValid then return {Normal=vector(0,1,0),Position=origin+vector(0,-2,0)} end
	if direction.X==0 and direction.Y==-14 and direction.Z==0 and deathFloorValid then return {Normal=vector(0,1,0),Position=origin+vector(0,-4,0)} end
	if direction.X==0 and direction.Y==-3 and direction.Z==0 and deathFloorValid then return {Normal=vector(0,1,0),Position=origin+vector(0,-1.5,0)} end
	return nil
end
function workspace:GetPartBoundsInBox(_,size) return (clearanceBlocked or (deathClearanceBlocked and size.Y==5)) and {object('Part')} or {} end
function workspace:GetPartsInPart(probe) return (probe.Name=='SpawnClearanceProbe' and clearanceBlocked or probe.Name~='SpawnClearanceProbe' and deathClearanceBlocked) and {object('Part')} or {} end
local map=object('Folder','ScavengerMap',workspace)
for _,name in ipairs({'Spawns','Containers','Extractions','Drops'}) do object('Folder',name,map) end
object('SpawnLocation','BlueSpawn',workspace);object('SpawnLocation','RedSpawn',workspace)
local trader=object('Part','Trader',map);object('ProximityPrompt','Trade',trader)
local net=object('Folder','Scavenger',RS)
object('ModuleScript','Config',net);object('RemoteEvent','Action',net);object('RemoteEvent','Update',net)
object('RemoteEvent','FirstPersonEvent',RS)
object('Folder','TDM',RS);object('RemoteEvent','LeaveRoom',RS.TDM)
object('Folder','Shop',SSS);object('BindableEvent','RoundPhase',SSS.Shop)
object('Folder','Blaster',SSS);object('Folder','Events',SSS.Blaster);object('BindableEvent','Eliminated',SSS.Blaster.Events)
object('BindableEvent','Tagged',SSS.Blaster.Events)
local modules=object('Folder','Scavenger',SSS)
for _,name in ipairs({'Service','Ledger','Profiles','Deployment','DeploymentConfig','DeploymentWorld','DropWorld','SpectatorBody','Tutorial','Objectives','ObjectiveConfig','Missions','MissionConfig','Equipment','Dagger','BossService','SchoolBotService'}) do object('ModuleScript',name,modules) end
local Run={IsStudio=function() return true end}
local services={Players=Players,ReplicatedStorage=RS,ServerScriptService=SSS,ServerStorage=SS,StarterPack=starterPack,Workspace=workspace,RunService=Run,DataStoreService={}}
services.PathfindingService={CreatePath=function()
	return {ComputeAsync=function(self)if planningHook then planningHook() end;self.Status=pathValid and 'Success' or 'NoPath' end,Destroy=function()end}
end}
services.HttpService={GenerateGUID=function() return 'test' end}
services.TeleportService={TeleportAsync=function() end,TeleportInitFailed=signal()}
local game={JobId='test-job',ReplicatedStorage=RS}
function game:GetService(name) return assert(services[name],name) end
function game:BindToClose(fn) self.Close=fn end
local env=setmetatable({game=game,workspace=workspace,task=task,os={clock=function()return now end,time=function()return math.floor(now)end},
	Vector3={new=vector,zero=vector()},CFrame={new=cf,Angles=function()return cf()end},
	Instance={new=object},RaycastParams={new=function()return {} end},OverlapParams={new=function()return {} end},
	Color3={fromRGB=function(...)return {...}end,new=function(...)return {...}end},
	ColorSequence={new=function(...)return {...}end},
	NumberSequence={new=function(value)return value end},NumberSequenceKeypoint={new=function(...)return {...}end},
	Enum={Material={Fabric='Fabric',SmoothPlastic='SmoothPlastic',Metal='Metal'},HighlightDepthMode={Occluded='Occluded'},PathStatus={Success='Success'},RaycastFilterType={Exclude='Exclude'},GuiState={Idle='Idle',Hover='Hover',Press='Press'}},
	Random={new=function()return {NextNumber=function(self,a,b)return a+(b-a)*0.25 end,NextInteger=function(self,a,b)return a end}end},
	warn=function()end,typeof=function(v)return getmetatable(v)==Vec and 'Vector3' or type(v)end}, {__index=getfenv()})
local function loadSource(name,overrides)
	local scope=setmetatable(overrides or {},{__index=env})
	local chunk=assert(loadstring(Sources[name],name));setfenv(chunk,scope);return chunk()
end
local C=loadSource('Config.luau');local L
local moduleValues={Config=C}
env.require=function(module) return assert(moduleValues[module.Name],module.Name) end
for _,name in ipairs({"RankConfig","Progression"}) do
	object("ModuleScript",name,modules)
	moduleValues[name]=loadSource(name..".luau",{script=modules[name]})
end
moduleValues.Constants={DAMAGE_ATTRIBUTE='damage',AMMO_ATTRIBUTE='_ammo',RELOADING_ATTRIBUTE='_reloading'}
moduleValues.canPlayerDamageHumanoid=loadSource('integrations/ReplicatedStorage.Blaster.Utility.canPlayerDamageHumanoid.luau')
moduleValues.Dagger=loadSource('Dagger.luau',{script=modules.Dagger})
object('ModuleScript','EquipmentConfig',net);moduleValues.EquipmentConfig=loadSource('EquipmentConfig.luau')
moduleValues.Equipment=loadSource('Equipment.luau')
moduleValues.Tutorial=loadSource('Tutorial.luau')
moduleValues.ObjectiveConfig=loadSource('ObjectiveConfig.luau')
moduleValues.Objectives=loadSource('Objectives.luau',{script=modules.Objectives})
moduleValues.MissionConfig=loadSource('MissionConfig.luau')
moduleValues.Missions=loadSource('Missions.luau',{script=modules.Missions})
local Locations=loadSource('DeploymentConfig.luau');moduleValues.DeploymentConfig=Locations
local Deployment=loadSource('Deployment.luau');moduleValues.Deployment=Deployment
local World=loadSource('DeploymentWorld.luau');moduleValues.DeploymentWorld=World
if Sources['DropWorld.luau'] then moduleValues.DropWorld=loadSource('DropWorld.luau') end
if Sources['SpectatorBody.luau'] then moduleValues.SpectatorBody=loadSource('SpectatorBody.luau') end
local defaultWeights=table.clone(C.SpawnSettings.PlayerCountWeights)
-- Existing gameplay fixtures need every available seat, independently of the
-- production distribution tested explicitly in deployment_runtime.luau.
C.SpawnSettings.PlayerCountWeights={[1]=1,[2]=100,[3]=10000,[4]=1000000}
L=loadSource('Ledger.luau');moduleValues.Ledger=L
local saves={}
moduleValues.Profiles={Load=function()return {Secured={},ScavengerCash=0,OwnedWeapons={},SessionOnly=true}end,
	Save=function(p,s,release) table.insert(saves,{p=p,s=s,release=release});return true end}
for _,spawn in ipairs(Locations.Spawns) do if spawn.LegacyName then object('SpawnLocation',spawn.LegacyName,map.Spawns).CFrame=cf(spawn.Position) end end
for _,d in ipairs(C.Containers) do
	local model=object('Model',d.Id,map.Containers);model:SetAttribute('LootTable',d.Table)
	model:SetAttribute('Area',d.Area)
	local base=object('Part','Base',model);base.CFrame=cf(d.Position+vector(0,1.25,0));model.PrimaryPart=base
	object('Part','Lid',model);object('ProximityPrompt','Search',base)
	object('BillboardGui','Label',base);object('TextLabel','TextLabel',base.Label)
end
for _,d in ipairs(Locations.Extractions) do
	local z=object('Model',d.LegacyName or d.Id,map.Extractions)
	object('Part','Pad',z).CFrame=cf(d.Position)
	object('Part','Beacon',z).CFrame=cf(d.Position+vector(0,3,0));object('ProximityPrompt','Extract',z.Beacon)
end
local nextId=0
local function player()
	nextId+=1;local p=object('Player','Player'..nextId,Players);p.UserId=nextId
	object('Backpack','Backpack',p);p:SetAttribute('Coins',0)
	function p:LoadCharacterAsync()
		if self.Character then self.CharacterRemoving:Fire(self.Character);self.Character:Destroy() end
		self.Character=object('Model','Character'..self.UserId,workspace)
		object('Humanoid','Humanoid',self.Character);object('Part','HumanoidRootPart',self.Character)
		self.CharacterAdded:Fire(self.Character)
	end
	p:LoadCharacterAsync();return p
end
local function joinQueue(p)
	Players.PlayerAdded:Fire(p)
	net.Action.OnServerEvent:Fire(p,'Queue',true)
end
local S=loadSource('Service.luau',{script=modules.Service})
moduleValues.Service=S
local function register(p)
	local stash=object('Folder',p.Name,SS)
	S.States[p]={Status='Waiting',Unsecured={},Secured={},ScavengerCash=0,OwnedWeapons={},Participated=-1,Loadout=stash,SessionOnly=true}
	p:SetAttribute('ScavengerDataReady',true)
end
local p=player();register(p)
local others={};for i=1,4 do local q=player();register(q);table.insert(others,q) end
check('round starts',S.StartRound())
local seen={};local participants=0;local waiting
for q,s in pairs(S.States) do
	if s.Status=='Active' then local key=s.LastPosition.X..':'..s.LastPosition.Z;assert(not seen[key]);seen[key]=true;participants+=1 else waiting=q end
end
check('four distinct starts with a fifth player waiting',participants==4 and waiting~=nil)
check('active round cannot reset loot or participation',not S.StartRound())
-- Use an actual participant regardless of shuffled order.
for q,s in pairs(S.States) do if s.Status=='Active' then p=q;break end end
local q;for other,s in pairs(S.States) do if other~=p and s.Status=='Active' then q=other;break end end
local state=S.States[p];local chest=map.Containers.C03
local function setBag(s,bag) s.Unsecured=bag;s.BackpackItems=L.Instances(bag) end
local function snapshot(pl) return net.Update.Updates[pl] end
p.Character:PivotTo(cf(chest.Base.Position));q.Character:PivotTo(cf(chest.Base.Position))
check('opening chest displays loot without awarding any items',S.Loot(p,chest) and L.Count(state.Unsecured)==0 and #snapshot(p).Container.Items==2)
check('perimeter chest shows a generic title in the loot window',snapshot(p).Container.Title=='Loot Chest')
check('supplied chest keeps a gold light after opening',chest.Base.LootGlow:IsA('PointLight') and chest.Base.LootGlow.Enabled)
local first=snapshot(p).Container.Items[1];local second=snapshot(p).Container.Items[2];local containerId=snapshot(p).Container.Id
check('duplicate definitions have unique instance IDs and authoritative display values',first.Id==second.Id and first.InstanceId~=second.InstanceId and first.Name==C.Items[first.Id].Name and first.Value==C.Items[first.Id].Value)
check('another player can inspect the same shared chest',S.Loot(q,chest) and #snapshot(q).Container.Items==2)
check('selected item alone transfers and unselected item remains',S.TakeItem(p,containerId,first.InstanceId) and L.Count(state.Unsecured)==1 and #snapshot(p).Container.Items==1)
check('all chest viewers receive the remaining shared contents',#snapshot(q).Container.Items==1 and snapshot(q).Container.Items[1].InstanceId==second.InstanceId)
check('another player cannot replay the claimed instance',not S.TakeItem(q,containerId,first.InstanceId) and L.Count(S.States[q].Unsecured)==0)
check('remaining instance can be taken by another player',S.TakeItem(q,containerId,second.InstanceId) and L.Count(S.States[q].Unsecured)==1 and #snapshot(p).Container.Items==0)
check('empty chest is inspectable and cannot duplicate items',S.Loot(p,chest) and chest:GetAttribute('Looted') and chest.Base.Search.Enabled and #snapshot(p).Container.Items==0 and not S.TakeItem(p,containerId,second.InstanceId))
check('empty chest turns off its light',not chest.Base.LootGlow.Enabled)
check('distant chest rejected',not S.Loot(p,map.Containers.C10))
setBag(state,{gem=C.CarryLimit});p.Character:PivotTo(cf(map.Containers.C04.Base.Position))
check('full backpack can inspect a chest',S.Loot(p,map.Containers.C04) and snapshot(p).Count==C.CarryLimit and snapshot(p).Capacity==C.CarryLimit)
local fullLoot=snapshot(p).Container;local chosen=fullLoot.Items[1]
check('capacity rejection leaves item inside chest',not S.TakeItem(p,fullLoot.Id,chosen.InstanceId) and #snapshot(p).Container.Items==2 and not map.Containers.C04:GetAttribute('Looted'))
local discard=snapshot(p).Backpack[1].InstanceId
check('cross-player drop cannot remove another inventory item',not S.DropItem(q,discard) and L.Count(state.Unsecured)==C.CarryLimit)
check('drop immediately frees exactly one slot',S.DropItem(p,discard) and L.Count(state.Unsecured)==C.CarryLimit-1 and snapshot(p).Count==C.CarryLimit-1)
check('discard replay and arbitrary item IDs are rejected',not S.DropItem(p,discard) and not S.DropItem(p,'gem') and not S.DropItem(p,{}))
local successes=0
for _,item in ipairs(fullLoot.Items) do task.spawn(function()if S.TakeItem(p,fullLoot.Id,item.InstanceId) then successes+=1 end end) end
check('simultaneous requests for last slot cannot exceed capacity',successes==1 and L.Count(state.Unsecured)==C.CarryLimit and #snapshot(p).Container.Items==1)
local remaining=snapshot(p).Container.Items[1].InstanceId
check('wrong container ID and malformed item requests rejected',not S.TakeItem(p,'invented',remaining) and not S.TakeItem(p,fullLoot.Id,{Value=9999}) and not S.TakeItem(p,{},remaining))
p.Character:PivotTo(cf(C.WaitingPosition))
check('moving out of range blocks an already-open chest and clears view',not S.TakeItem(p,fullLoot.Id,remaining) and snapshot(p).Container==false)
p.Character:PivotTo(cf(map.Containers.C04.Base.Position));S.Loot(p,map.Containers.C04)
local savedRaycast=workspace.Raycast;workspace.Raycast=function()return {Distance=0} end
p.Character:PivotTo(cf(map.Containers.C04.Base.Position+vector(3,0,0)))
check('obstruction blocks taking through a wall',not S.TakeItem(p,fullLoot.Id,remaining))
workspace.Raycast=savedRaycast
p.Character:PivotTo(cf(map.Containers.C04.Base.Position));S.Loot(p,map.Containers.C04)
state.SaveFailed=true
check('save-failed state blocks take and drop',not S.TakeItem(p,fullLoot.Id,remaining) and not S.DropItem(p,next(state.BackpackItems)))
state.SaveFailed=nil;state.Closing=true
check('closing state blocks take and drop',not S.TakeItem(p,fullLoot.Id,remaining) and not S.DropItem(p,next(state.BackpackItems)))
state.Closing=nil;state.Status='Extracted'
check('extracted state cannot mutate backpack',not S.TakeItem(p,fullLoot.Id,remaining) and not S.DropItem(p,next(state.BackpackItems)))
state.Status='Active'
C.DiscardDroppedItems=false
check('disabling discard never silently deletes an item',not S.DropItem(p,next(state.BackpackItems)) and L.Count(state.Unsecured)==C.CarryLimit)
C.DiscardDroppedItems=true
local contested=map.Containers.C05
setBag(state,{});setBag(S.States[q],{})
p.Character:PivotTo(cf(contested.Base.Position));q.Character:PivotTo(cf(contested.Base.Position))
S.Loot(p,contested);S.Loot(q,contested)
local contestedLoot=snapshot(p).Container;local winners=0
for _,looter in ipairs({p,q}) do task.spawn(function()if S.TakeItem(looter,contestedLoot.Id,contestedLoot.Items[1].InstanceId) then winners+=1 end end) end
check('simultaneous players cannot duplicate a shared item',winners==1 and L.Count(state.Unsecured)+L.Count(S.States[q].Unsecured)==1 and #snapshot(p).Container.Items==1 and #snapshot(q).Container.Items==1)
local ownToken=next(state.BackpackItems) or next(S.States[q].BackpackItems)
local deadline=S.Deadline;S.Deadline=now
check('exact round deadline rejects take and discard',not S.TakeItem(p,contestedLoot.Id,contestedLoot.Items[2].InstanceId) and not S.DropItem(p,ownToken))
S.Deadline=deadline
S.CloseLoot(p)
check('closing chest clears server session and rejects stale take',snapshot(p).Container==false and not S.TakeItem(p,contestedLoot.Id,contestedLoot.Items[2].InstanceId))
S.Loot(p,contested);local removedBase=contested.Base;removedBase.Parent=nil
local missingOK,missingResult=pcall(S.TakeItem,p,contestedLoot.Id,contestedLoot.Items[2].InstanceId)
check('removed container interaction part rejects safely and clears view',missingOK and missingResult==false and snapshot(p).Container==false)
removedBase.Parent=contested
setBag(S.States[q],{})
setBag(state,{gem=2,bandage=1});state.Secured={watch=1}
local tool=object('Tool','AK-47',p.Backpack)
local drop=S.Drop(p)
check('death bag contains only unsecured loot',L.Count(state.Unsecured)==0 and state.Secured.watch==1 and tool.Parent==p.Backpack and drop.PrimaryPart.Search~=nil)
q.Character:PivotTo(cf(drop.PrimaryPart.Position))
check('death pickup opens the existing selection payload without awarding anything',S.Pickup(q,drop) and snapshot(q).OpenLoot and #snapshot(q).Container.Items==3 and L.Count(S.States[q].Unsecured)==0)
local deathLoot=snapshot(q).Container
for _,item in ipairs(deathLoot.Items) do assert(S.TakeItem(q,deathLoot.Id,item.InstanceId)) end
check('death selection takes each instance once and destroys the empty bag',S.States[q].Unsecured.gem==2 and drop.Destroyed and snapshot(q).Container==false and not S.Pickup(q,drop))
setBag(state,{watch=2,copper=1});local droppedIds=table.clone(state.BackpackItems)
setBag(S.States[q],{gem=C.CarryLimit})
local partialDrop=S.Drop(p);q.Character:PivotTo(cf(partialDrop.PrimaryPart.Position))
check('full backpack opens death bag without deleting it',S.Pickup(q,partialDrop) and not partialDrop.Destroyed and L.Count(S.States[q].Unsecured)==C.CarryLimit)
local partialLoot=snapshot(q).Container
check('death selection capacity rejection retains selected instance',not S.TakeItem(q,partialLoot.Id,partialLoot.Items[1].InstanceId) and #snapshot(q).Container.Items==3)
S.DropItem(q,next(S.States[q].BackpackItems))
check('partial death recovery respects capacity and leaves remainder',S.TakeItem(q,partialLoot.Id,partialLoot.Items[1].InstanceId) and L.Count(S.States[q].Unsecured)==C.CarryLimit and not partialDrop.Destroyed and #snapshot(q).Container.Items==2)
local preserved=0;for instanceId in pairs(droppedIds) do if S.States[q].BackpackItems[instanceId] then preserved+=1 end end
check('death recovery preserves the transferred item identity',preserved==1)
setBag(S.States[q],{})
local remainder=table.clone(snapshot(q).Container.Items)
for _,item in ipairs(remainder) do assert(S.TakeItem(q,partialLoot.Id,item.InstanceId)) end
check('remaining death loot stays recoverable without duplication',L.Count(S.States[q].Unsecured)==2 and not S.Pickup(q,partialDrop))
setBag(state,{bandage=1});p.Character.Humanoid.Health=50
local healedId=next(state.BackpackItems)
check('medical item consumed once and heals',S.Heal(p,'bandage') and p.Character.Humanoid.Health==80 and not S.Heal(p,'bandage'))
check('healing removes the medical instance and frees a slot',L.Count(state.Unsecured)==0 and not S.DropItem(p,healedId) and #snapshot(p).Backpack==0)
check('arbitrary medical reward rejected',not S.Heal(p,'gem'))
setBag(state,{gem=2,camera=1});local cameraId
for instanceId,id in pairs(state.BackpackItems) do if id=='camera' then cameraId=instanceId end end
check('discarded valuable is excluded from carried reward value',S.DropItem(p,cameraId) and L.Value(state.Unsecured)==48000)
local zone=state.Extraction.Zone;p.Character:PivotTo(cf(zone.Pad.Position))
check('premature direct extraction cannot secure',not S.Secure(p,'extract') and not S.Secure(p,'timer'))
check('extraction starts once',S.StartExtract(p,zone) and not S.StartExtract(p,zone))
p.Character.Humanoid.Health=70;p.Character.Humanoid.Health=80
advance(0.2)
check('damage then healing between polling ticks still cancels',state.ExtractToken==nil and state.Unsecured.gem==2)
check('extraction restarts',S.StartExtract(p,zone));p.Character:PivotTo(cf(zone.Pad.Position+vector(20,0,0)));advance(0.2)
check('moving out cancels extraction',state.ExtractToken==nil)
p.Character:PivotTo(cf(zone.Pad.Position));S.StartExtract(p,zone);advance(C.ExtractSeconds+0.2)
check('completed extraction pays cash once and retains legacy stash',state.Status=='Extracted' and state.ScavengerCash==48000 and state.Secured.watch==1 and state.Secured.gem==nil and L.Count(state.Unsecured)==0)
check('extraction clears transient identities and excludes discarded loot',next(state.BackpackItems)==nil and state.Secured.camera==nil)
check('secure replay rejected',not S.Secure(p,'extract') and state.ScavengerCash==48000)
check('extracted spectator cannot sell during the active round',not S.Sell(p) and state.ScavengerCash==48000)
local prior=S.States[q].ScavengerCash
setBag(S.States[q],{gem=1});S.EndRound();local worth=S.States[q].ScavengerCash;S.EndRound()
check('safe-area legacy sale after round credits only Scavenger Cash once',S.Sell(p) and state.ScavengerCash==49600 and p:GetAttribute('Coins')==0 and not S.Sell(p))
check('ending a round never pays remaining scavengers',worth==prior and S.States[q].ScavengerCash==worth and S.States[q].Status=='Eliminated' and L.Count(S.States[q].Unsecured)==0)
check('waiting player receives priority next round',S.StartRound() and S.States[waiting].Status=='Active')
check('old round container and item IDs cannot replay after refill',not S.TakeItem(p,fullLoot.Id,remaining))
S.EndRound()
-- Existing shop code and real remote callbacks.
local shop=object('Folder','Shop',RS);local weapons=object('Folder','Weapons',shop)
for _,name in ipairs({'BuyWeapon','UpdateShop','SendCatalog'}) do object('RemoteEvent',name,shop) end
local template=object('Tool','AK-47',weapons);template:SetAttribute('magazineSize',30)
loadSource('integrations/ServerScriptService.Shop.ShopServer.luau')
p:SetAttribute('Coins',385);state.ScavengerCash=196667;p:SetAttribute('ScavengerCash',196667);p.Character.Humanoid.Health=100
shop.BuyWeapon.OnServerEvent:Fire(p,'AK-47')
check('Scavenger Cash buys AK-47 without touching Classic Coins',state.ScavengerCash==30000 and p:GetAttribute('Coins')==385 and p.Backpack:FindFirstChild('AK-47')~=nil and state.OwnedWeapons['AK-47'])
shop.BuyWeapon.OnServerEvent:Fire(p,'AK-47')
check('purchase replay cannot debit twice',state.ScavengerCash==30000)
state.ScavengerCash=90000
shop.BuyWeapon.OnServerEvent:Fire(p,'MP5:Rare')
check('missing weapon template cannot debit cash',state.ScavengerCash==90000 and not state.OwnedWeapons.MP5)
check('missing weapon template reports delivery failure without charging',not shop.UpdateShop.Last[4].Ok and string.find(shop.UpdateShop.Last[4].Message,'delivery failed',1,true))
SSS.Shop.RoundPhase:Fire('end');task.delay(0.1,function()SSS.Shop.RoundPhase:Fire('start')end);advance(0.6)
check('delayed round callbacks retain Cash and ownership',state.ScavengerCash==90000 and p:GetAttribute('Coins')==385)
shop.BuyWeapon.OnServerEvent:Fire(p,'AK-47');check('ownership survives round transitions',state.ScavengerCash==90000)
local qCoins=q:GetAttribute('Coins');q:SetAttribute('Coins',200);q.Character.Humanoid.Health=0
shop.BuyWeapon.OnServerEvent:Fire(q,'AK-47');check('dead character cannot purchase and lose a weapon',q:GetAttribute('Coins')==200)
check('dead-player purchase reports respawn requirement',not shop.UpdateShop.Last[4].Ok and string.find(shop.UpdateShop.Last[4].Message,'respawn',1,true))
shop.SendCatalog.OnServerEvent:Fire(p);check('late client can request catalog',#shop.SendCatalog.Last[2]==13)
-- Profile persistence uses the real Profiles module and an isolated UpdateAsync fake.
local data={};local serial=0;local fail=false;local duringSave
services.HttpService.GenerateGUID=function()serial+=1;return tostring(serial)end
local store={UpdateAsync=function(self,key,transform)
	if fail then error('simulated outage') end
	if duringSave then local f=duringSave;duringSave=nil;f() end
	local value=transform(data[key]);if value~=nil then data[key]=value end;return value
end}
services.DataStoreService.GetDataStore=function()return store end
Run.IsStudio=function()return false end
local P=loadSource('Profiles.luau',{script=modules.Profiles});local profile=P.Load(p)
check('fresh profile acquires lease',profile and profile.LeaseToken and profile.ScavengerCash==0 and next(profile.OwnedWeapons)==nil)
check('missing lifetime XP defaults to zero',profile.LifetimeXP==0)
local state1={LifetimeXP=195,LastXPMatch='first',Secured={gem=1},ScavengerCash=18000,OwnedWeapons={['AK-47']=true},LeaseToken=profile.LeaseToken};p:SetAttribute('Coins',180)
check('profile save persists stash cash and owned weapons together',P.Save(p,state1,false) and data[tostring(p.UserId)].ScavengerCash==18000 and data[tostring(p.UserId)].OwnedWeapons['AK-47'] and data[tostring(p.UserId)].Coins==nil)
local blocked
 task.spawn(function()blocked=P.Load(p)end);advance(7)
check('second same-server join cannot steal live lease',blocked==nil)
local finalSaved
state1.Secured.gem=2;duringSave=function()task.wait(0.5)end
 task.spawn(function()P.Save(p,state1,false)end)
state1.LifetimeXP=695;state1.LastXPMatch='second'
state1.Secured.gem=3;state1.ScavengerCash=30000;p:SetAttribute('Coins',300)
 task.spawn(function()finalSaved=P.Save(p,state1,true)end);advance(1)
check('final save waits then snapshots newest state',finalSaved and data[tostring(p.UserId)].Secured.gem==3 and data[tostring(p.UserId)].ScavengerCash==30000 and not data[tostring(p.UserId)].Lease)
local rejoined=loadSource('Profiles.luau',{script=modules.Profiles}).Load(p)
check('overlapping saves and cross-server handoff preserve XP and receipt',rejoined.LifetimeXP==695 and rejoined.LastXPMatch=='second')
check('released profile can reconnect with unique token',rejoined and rejoined.LeaseToken~=profile.LeaseToken)
do
	local replay={LifetimeXP=rejoined.LifetimeXP,LastXPMatch=rejoined.LastXPMatch,Participated=1}
	moduleValues.Progression.Begin(replay,'second')
	check('persisted match blocks settlement after reconnect',not moduleValues.Progression.Settle(replay,1) and replay.LifetimeXP==695)
end
check('released state cannot overwrite newer session',P.Save(p,state1,true) and data[tostring(p.UserId)].Lease.Token==rejoined.LeaseToken)
local stale={LifetimeXP=9000,Secured={gem=99},ScavengerCash=999999,OwnedWeapons={},LeaseToken=profile.LeaseToken};local staleResult
 task.spawn(function()staleResult=P.Save(p,stale,false)end);advance(7)
check('stale lease cannot overwrite another session',staleResult==false and data[tostring(p.UserId)].LifetimeXP==695 and data[tostring(p.UserId)].Secured.gem==3)
fail=true;local unavailable
 task.spawn(function()unavailable=P.Load(q)end);advance(7)
check('DataStore outage never loads defaults',unavailable==nil)
fail=false
Run.IsStudio=function()return true end
-- Start actual Service.Init for lifecycle and death/loadout paths; isolate prior players.
for _,old in ipairs(Players:GetPlayers()) do old.Parent=nil end
queue={};S.States={}; -- The module closes over its original table; load a fresh module instead.
S=loadSource('Service.luau',{script=modules.Service});S.Init()
check('service removes old overhead signs when it binds chest prompts',not chest.Base:FindFirstChild('Label') and not map.Containers.M01.Base:FindFirstChild('Label'))
local a=player();joinQueue(a);advance(0.6)
check('loaded waiting player publishes Waiting instead of Loading',S.States[a].Status=='Waiting' and a:GetAttribute('ScavengerStatus')=='Waiting' and a:GetAttribute('ScavengerDataReady')==true)
local safeTool=object('Tool','SafeAreaLoadout',a.Backpack)
a.Character.Humanoid.Health=0;advance(3.6)
check('safe-area reset preserves normal loadout too',a.Backpack:FindFirstChild('SafeAreaLoadout')==safeTool)
advance(C.IntermissionSeconds)
local sa=S.States[a]
local requestChest=map.Containers.C03
local promptsUseGenericLabel=true
for _,container in ipairs(map.Containers:GetChildren()) do
	promptsUseGenericLabel=promptsUseGenericLabel and container.Base.Search.ObjectText=='Loot Chest'
	assert(container.Base.Search.HoldDuration==4,container.Name)
end
check('all chest prompts use a generic label after service initialization',promptsUseGenericLabel)
local search=requestChest.Base.Search
a.Character:PivotTo(cf(map.Containers.C10.Base.Position))
search.PromptButtonHoldBegan:Fire(a)
advance(4)
search.Triggered:Fire(a)
check('chest search rejects a hold started out of range',sa.OpenContainer==nil)
a.Character:PivotTo(cf(requestChest.Base.Position))
search.PromptButtonHoldBegan:Fire(a)
advance(1)
search.PromptButtonHoldEnded:Fire(a)
advance(3)
search.Triggered:Fire(a)
check('releasing a chest hold early cancels the search',sa.OpenContainer==nil)
search.PromptButtonHoldBegan:Fire(a)
advance(4)
search.PromptButtonHoldEnded:Fire(a)
check('releasing a completed chest hold alone does not open loot',sa.OpenContainer==nil)
advance(.05)
search.Triggered:Fire(a)
check('chest opens when native completion arrives just after release',snapshot(a).OpenLoot and sa.OpenContainer==requestChest)
S.CloseLoot(a)
search.PromptButtonHoldBegan:Fire(a)
advance(4)
search.PromptButtonHoldEnded:Fire(a)
advance(.3)
search.Triggered:Fire(a)
check('late completion cannot reuse an expired chest hold',sa.OpenContainer==nil)
search.PromptButtonHoldBegan:Fire(a)
advance(3.95)
search.Triggered:Fire(a)
check('chest stays closed before four seconds',sa.OpenContainer==nil)
advance(0.05)
check('four-second chest search opens selection without collecting',snapshot(a).OpenLoot and #snapshot(a).Container.Items==2 and L.Count(sa.Unsecured)==0)
local requestLoot=snapshot(a).Container
net.Action.OnServerEvent:Fire(a,'Take',requestLoot.Id,requestLoot.Items[1].InstanceId,'take:one',{Value=999999,Count=999})
check('take remote ignores forged values and uses server definition',L.Count(sa.Unsecured)==1 and L.Value(sa.Unsecured)==C.Items[requestLoot.Items[1].Id].Value)
check('inventory success acknowledges matching token with confirmed snapshot',snapshot(a).ActionResult.Id=='take:one' and snapshot(a).ActionResult.Ok and snapshot(a).Count==1)
net.Action.OnServerEvent:Fire(a,'Take',requestLoot.Id,requestLoot.Items[2].InstanceId,'take:two')
check('throttled request cannot mutate inventory',L.Count(sa.Unsecured)==1 and snapshot(a).Count==1 and #snapshot(a).Container.Items==1)
check('throttled inventory request returns an explicit rejection',snapshot(a).ActionResult.Id=='take:two' and not snapshot(a).ActionResult.Ok and string.find(snapshot(a).ActionResult.Message,'wait',1,true))
net.Action.OnServerEvent:Fire(a,'CloseLoot')
check('close remote is honored even immediately after taking',sa.OpenContainer==nil and snapshot(a).Container==false)
advance(0.3);net.Action.OnServerEvent:Fire(a,'Drop',requestLoot.Items[1].InstanceId,nil,'drop:one')
check('drop remote removes only the owned instance',L.Count(sa.Unsecured)==0 and #snapshot(a).Backpack==0)
check('drop success acknowledgement includes zero confirmed capacity usage',snapshot(a).ActionResult.Id=='drop:one' and snapshot(a).ActionResult.Ok and snapshot(a).Count==0)
advance(0.3);net.Action.OnServerEvent:Fire(a,'Drop',requestLoot.Items[1].InstanceId,nil,'drop:stale')
check('stale drop returns failure reason and refreshed inventory',not snapshot(a).ActionResult.Ok and string.find(snapshot(a).ActionResult.Message,'no longer',1,true) and snapshot(a).Count==0)
advance(0.3);net.Action.OnServerEvent:Fire(a,'Take',{Items={gem=999}},'gem')
check('malformed remote container cannot inject inventory',L.Count(sa.Unsecured)==0)
local b=player();joinQueue(b);advance(0.6)
check('late join cannot expand the chosen round population',S.States[b].Status=='Waiting' and b:GetAttribute('SOOSpectating'))
S.EndRound();S.StartRound()
check('waiting late join participates next round with preserved queue priority',S.States[b].Status=='Active')
object('Tool','Deagle',a.Backpack);local ak=object('Tool','AK-47',a.Character)
setBag(sa,{gem=2});a.Character.Humanoid.Health=0;advance(3.6)
check('actual death callback preserves equipped loadout during spectator respawn',sa.Status=='Eliminated' and (a.Backpack:FindFirstChild('AK-47')==ak or sa.Loadout:FindFirstChild('AK-47')==ak) and (a.Backpack:FindFirstChild('Deagle')~=nil or sa.Loadout:FindFirstChild('Deagle')~=nil))
check('normal tools cannot be manually dropped',not ak.CanBeDropped)
local actualDrop=map.Drops:FindFirstChild('ScavengedLoot_'..a.UserId)
b.Character:PivotTo(cf(actualDrop.PrimaryPart.Position))
check('actual death drop opens the same selection interface for another survivor',S.Pickup(b,actualDrop) and #snapshot(b).Container.Items==2 and L.Count(S.States[b].Unsecured)==0)
local actualLoot=snapshot(b).Container
check('actual death drop allows an individual selection',S.TakeItem(b,actualLoot.Id,actualLoot.Items[1].InstanceId) and S.States[b].Unsecured.gem==1 and #snapshot(b).Container.Items==1)
-- Disconnect during an in-flight final save.
moduleValues.Profiles.Save=function(pl,st,release) if release then task.wait(0.5) end;return true end
 task.spawn(function()Players.PlayerRemoving:Fire(b)end)
check('disconnect detaches state and open loot session before final save yields',S.States[b]==nil and b:GetAttribute('ScavengerDataReady')==false and not S.TakeItem(b,actualLoot.Id,actualLoot.Items[2].InstanceId))
check('disconnect blocks further rewards',not S.Sell(b) and not S.Loot(b,map.Containers.C03))
advance(0.6)
-- Immediate save failure closes the economy rather than waiting for the autosave loop.
advance(C.ResultsSeconds+C.IntermissionSeconds+1)
check('automatic next round deploys surviving session',sa.Status=='Active')
check('protected loadout is returned for next active deployment',a.Backpack:FindFirstChild('AK-47')==ak and a.Backpack:FindFirstChild('Deagle')~=nil)
zone=sa.Extraction.Zone;setBag(sa,{gem=1});a.Character:PivotTo(cf(zone.Pad.Position))
moduleValues.Profiles.Save=function()return false end
S.StartExtract(a,zone);advance(C.ExtractSeconds+0.2)
check('extraction save failure freezes gameplay and shop access',sa.SaveFailed and a:GetAttribute('ScavengerDataReady')==false and a.Kicked~=nil and not S.Sell(a))
advance(0.5)
check('round finishes early when all deployed players are done',S.Phase~='Active')
local damage=loadSource('integrations/ReplicatedStorage.Blaster.Utility.canPlayerDamageHumanoid.luau')
net:SetAttribute('Phase','Active');net:SetAttribute('Deadline',now+10)
a:SetAttribute('ScavengerStatus','Active');b:SetAttribute('ScavengerStatus','Active')
a.Neutral=true;b.Neutral=true;b.Character.Humanoid.Health=100
check('active neutral survivors can fight',damage(a,b.Character.Humanoid))
b:SetAttribute('ScavengerStatus','Extracted');check('extracted players cannot be damaged',not damage(a,b.Character.Humanoid))
b:SetAttribute('ScavengerStatus','Active');a:SetAttribute('ScavengerStatus','Extracted')
check('extracted players cannot attack',not damage(a,b.Character.Humanoid))
a:SetAttribute('ScavengerStatus','Active');net:SetAttribute('Deadline',now)
check('damage stops at exact round deadline',not damage(a,b.Character.Humanoid))
loadSource('integrations/ServerScriptService.FallDmg.luau')
a:SetAttribute('ScavengerStatus','Extracted');a.Character.Humanoid.Health=100
RS.FallDamageEvent.OnServerEvent:Fire(a,200)
check('stale fall report cannot kill extracted player',a.Character.Humanoid.Health==100)
a:SetAttribute('ScavengerStatus','Active');RS.FallDamageEvent.OnServerEvent:Fire(a,0/0)
check('nonfinite fall reports rejected',a.Character.Humanoid.Health==100)
local touchedLiveStore=false
services.DataStoreService.GetOrderedDataStore=function() touchedLiveStore=true;error('Live store must not be used in Studio') end
local trackerOK=pcall(loadSource,'integrations/ServerScriptService.SubPlaceKillTracker.luau')
check('Studio kill tracker avoids live DataStore access',trackerOK and not touchedLiveStore)

-- Isolated, real Init/callback/scheduler regressions for the battlefield lifecycle.
do
	local timings={C.RoundSeconds,C.ResultsSeconds,C.IntermissionSeconds,C.LateJoinCutoff}
	C.RoundSeconds=8;C.ResultsSeconds=1;C.IntermissionSeconds=1;C.LateJoinCutoff=0
	local ends
	local function fixture(count)
		queue={}
		for _,old in ipairs(Players:GetPlayers()) do old.Parent=nil end
		Players.PlayerAdded=signal();Players.PlayerRemoving=signal()
		SSS.Shop.RoundPhase.Event=signal();ends=0
		SSS.Shop.RoundPhase.Event:Connect(function(phase) if phase=='end' then ends+=1 end end)
		moduleValues.Profiles.Save=function()return true end
		S=loadSource('Service.luau',{script=modules.Service});S.Init()
		local players={}
		for _=1,count do local pl=player();joinQueue(pl);table.insert(players,pl) end
		advance(1.1)
		if count>0 then assert(S.Phase=='Active','Fixture did not start') end
		return table.unpack(players)
	end
	local function zeroTimer(pl)
		local d=net.Update.Updates[pl]
		return S.Phase=='Results' and S.Deadline==0 and net:GetAttribute('Phase')=='Results'
			and net:GetAttribute('Deadline')==0 and d.Phase=='Results' and d.Deadline==0
	end
	local one,two=fixture(2)
	local saved={}
	moduleValues.Profiles.Save=function(pl,_,release)
		if release then saved[pl]=(saved[pl] or 0)+1 end
		return true
	end
	game.Close()
	Players.PlayerRemoving:Fire(one)
	check("shutdown detaches and releases both profiles exactly once",not next(S.States) and saved[one]==1 and saved[two]==1)
	local last=fixture(1);setBag(S.States[last],{gem=1})
	local deathDeadline=S.Deadline;last.Character.Humanoid.Health=0
	check('last death immediately completes battlefield and broadcasts zero timer',zeroTimer(last) and now<deathDeadline and ends==1)
	check('last death records elimination once and round completion removes its bag',S.States[last].Status=='Eliminated' and last:GetAttribute('Deaths')==1 and #map.Drops:GetChildren()==0)
	last.Character.Humanoid.Died:Fire();last.CharacterRemoving:Fire(last.Character);S.EndRound()
	advance(0.3)
	check('repeated death and timer-loop wakeup cannot complete Results twice',ends==1 and zeroTimer(last) and last:GetAttribute('Deaths')==1)
	advance(0.95)
	check('zero battlefield timer preserves Results pause then Intermission',S.Phase=='Intermission' and ends==1)
	advance(2.7) -- Includes the three-second respawn and next eligibility retry.
	check('existing lifecycle starts next round and removes old death bags',S.Phase=='Active' and S.RoundId==2 and #map.Drops:GetChildren()==0)
	local first,second=fixture(2);local remainingDeadline=S.Deadline
	first.Character.Humanoid.Health=0
	check('death leaves timer running while another participant is alive',S.Phase=='Active' and S.Deadline==remainingDeadline and ends==0)
	second.Character.Humanoid.Health=0
	check('two deaths in same tick complete once and update every player',ends==1 and zeroTimer(first) and zeroTimer(second))
	local extracted,other=fixture(2)
	zone=S.States[extracted].Extraction.Zone;setBag(S.States[extracted],{gem=1});extracted.Character:PivotTo(cf(zone.Pad.Position))
	S.StartExtract(extracted,zone);advance(C.ExtractSeconds+0.15)
	check('successful extraction preserves round while another participant remains',S.States[extracted].Status=='Extracted' and S.States[extracted].ScavengerCash==24000 and S.Phase=='Active' and ends==0)
	other.Character.Humanoid.Health=0
	check('extracted player is excluded when final battlefield participant dies',ends==1 and zeroTimer(extracted) and zeroTimer(other))
	local solo=fixture(1);zone=S.States[solo].Extraction.Zone;setBag(S.States[solo],{watch=1});solo.Character:PivotTo(cf(zone.Pad.Position))
	S.StartExtract(solo,zone);advance(C.ExtractSeconds+0.15)
	check('final extraction ends battlefield and retains reward exactly once',ends==1 and zeroTimer(solo) and S.States[solo].ScavengerCash==1600 and not S.Secure(solo,'extract'))
	local departing,observer=fixture(2)
	observer.Character.Humanoid.Health=0
	moduleValues.Profiles.Save=function(pl,st,release) if release then task.wait(0.5) end;return true end
	task.spawn(function()Players.PlayerRemoving:Fire(departing)end)
	check('final disconnect ends before yielding profile release and updates observers',S.States[departing]==nil and ends==1 and zeroTimer(observer))
	local leaving,remaining=fixture(2);local connectedDeadline=S.Deadline
	Players.PlayerRemoving:Fire(leaving)
	check('disconnect preserves countdown while another participant remains',S.Phase=='Active' and S.Deadline==connectedDeadline and ends==0 and S.States[remaining].Status=='Active')
	local resetting=fixture(1);resetting:LoadCharacterAsync()
	check('character removal ends battlefield without redeploying same-round player',ends==1 and zeroTimer(resetting) and S.States[resetting].Status=='Eliminated')
	local survivor=fixture(1);setBag(S.States[survivor],{gem=2});local expiry=S.Deadline
	advance(expiry-now-0.1)
	check('normal timer stays active until deadline with a living participant',S.Phase=='Active' and ends==0 and S.States[survivor].Status=='Active')
	advance(0.4)
	check('normal timer expiration eliminates without rewards and completes once',zeroTimer(survivor) and ends==1 and S.States[survivor].Status=='Eliminated' and S.States[survivor].ScavengerCash==0 and L.Count(S.States[survivor].Unsecured)==0)
	survivor.Character.Humanoid.Health=0;S.EndRound()
	check('death after timer expiration cannot repeat rewards or transition',ends==1 and S.States[survivor].ScavengerCash==0 and survivor:GetAttribute('Deaths')==1)
	local racing=fixture(1);setBag(S.States[racing],{gem=1})
	L.AddPurchased(S.States[racing],'bandage',1,C.CarryLimit)
	task.delay(S.Deadline-now,function()racing.Character.Humanoid.Health=0 end)
	advance(S.Deadline-now+0.4);S.EndRound()
	local securedGem=S.States[racing].ScavengerCash/C.Items.gem.Value
	local droppedGem=map.Drops:FindFirstChild('ScavengedLoot_'..racing.UserId) and 1 or 0
	check('death racing timer expiration completes once with no duplicated reward or orphan bag',ends==1 and zeroTimer(racing) and securedGem==0 and droppedGem==0 and racing:GetAttribute('Deaths')==1 and S.States[racing].Unsecured.gem==nil)
	check('death racing timer expiration retains purchased supply protection',S.States[racing].Unsecured.bandage==1 and #L.PersistentItems(S.States[racing])==1)
	local stale=fixture(1)
	stale.Character.Humanoid.Died=signal();stale.Character.Humanoid.Health=0
	advance(0.3)
	check('fallback ignores stale Active status on a dead character and runs elimination',ends==1 and zeroTimer(stale) and S.States[stale].Status=='Eliminated' and stale:GetAttribute('Deaths')==1)
	-- No eligible character: stay in Intermission until a deployment is possible.
	fixture(0)
	local pending=player();local loadCharacter=pending.LoadCharacterAsync
	pending.Character:Destroy();pending.Character=nil;pending.LoadCharacterAsync=function()end
	joinQueue(pending);advance(0.6)
	check('no ready characters cannot start an empty active round',S.Phase~='Active' and ends==0 and S.States[pending].Status=='Waiting')
	pending.LoadCharacterAsync=loadCharacter;pending:LoadCharacterAsync();advance(1.1);pending.Character.Humanoid.Health=0
	check('first delayed deployment then death completes battlefield immediately',ends==1 and zeroTimer(pending))
	C.RoundSeconds=120
	local frozen=fixture(1);setBag(S.States[frozen],{gem=1})
	moduleValues.Profiles.Save=function()return false end
	advance(59)
	check('autosave failure removes final participant and completes battlefield',S.States[frozen].SaveFailed and zeroTimer(frozen) and ends==1 and L.Count(S.States[frozen].Unsecured)==0)
	queue={};C.RoundSeconds,C.ResultsSeconds,C.IntermissionSeconds,C.LateJoinCutoff=table.unpack(timings)
end
