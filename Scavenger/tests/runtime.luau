-- Executed by run.py with the current source strings, without modifying the modules.
local passed=0
local function check(name, condition)
	assert(condition,name);passed+=1;print('PASS: '..name)
end
local function signal()
	local handlers={}
	return {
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
local CF={};CF.__index=CF
local function cf(x,y,z) return setmetatable({Position=type(x)=='table' and x or vector(x,y,z)},CF) end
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
		if v then table.insert(v.children,o);v.ChildAdded:Fire(o) end
	elseif k=='Health' then o.props[k]=v;o.HealthChanged:Fire(v);if v<=0 and old and old>0 then o.Died:Fire() end
	elseif k=='CFrame' then o.props[k]=v;o.props.Position=v.Position
	else o.props[k]=v end
end
local function object(class,name,parent)
	local o=setmetatable({props={ClassName=class,Name=name or class},children={},attrs={},signals={}},mt)
	o.ChildAdded=signal();o.CharacterAdded=signal();o.CharacterRemoving=signal()
	o.Event=signal();o.OnServerEvent=signal();o.Triggered=signal();o.PromptButtonHoldBegan=signal()
	o.HealthChanged=signal();o.Died=signal()
	if class=='Humanoid' then o.MaxHealth=100;o.Health=100 end
	if class=='Part' or class=='SpawnLocation' then o.CFrame=cf() end
	if parent then o.Parent=parent end
	return o
end
function methods:GetChildren() return table.clone(self.children) end
function methods:FindFirstChild(name) for _,v in ipairs(self.children) do if v.Name==name then return v end end end
function methods:WaitForChild(name) local child=self:FindFirstChild(name);assert(child,name);return child end
function methods:FindFirstChildOfClass(class) for _,v in ipairs(self.children) do if v.ClassName==class then return v end end end
function methods:IsA(class) return self.ClassName==class end
function methods:IsDescendantOf(parent) local p=self.Parent;while p do if p==parent then return true end;p=p.Parent end;return false end
function methods:SetAttribute(k,v) self.attrs[k]=v;if self.signals[k] then self.signals[k]:Fire() end end
function methods:GetAttribute(k) return self.attrs[k] end
function methods:GetAttributeChangedSignal(k) self.signals[k]=self.signals[k] or signal();return self.signals[k] end
function methods:Destroy() self.Parent=nil;self.Destroyed=true end
function methods:Clone() local c=object(self.ClassName,self.Name);c.attrs=table.clone(self.attrs);return c end
function methods:Fire(...) self.Event:Fire(...) end
function methods:FireClient(player,data,owned) self.Last={player,data,owned} end
function methods:PivotTo(value) self.HumanoidRootPart.CFrame=value end
function methods:UnequipTools() end
function methods:TakeDamage(value) self.Health=math.max(0,self.Health-value) end
function methods:Kick(message) self.Kicked=message end
local Players=object('Players');Players.PlayerAdded=signal();Players.PlayerRemoving=signal()
function Players:GetPlayers() return self:GetChildren() end
function Players:GetPlayerFromCharacter(ch) for _,p in ipairs(self.children) do if p.Character==ch then return p end end end
local RS=object('ReplicatedStorage');RS:SetAttribute('GameMode','Scavenger')
local SSS=object('ServerScriptService');local SS=object('ServerStorage')
local workspace=object('Workspace')
function workspace:GetServerTimeNow() return now end
function workspace:Raycast() return nil end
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
local modules=object('Folder','Scavenger',SSS)
for _,name in ipairs({'Service','Ledger','Profiles'}) do object('ModuleScript',name,modules) end
local Run={IsStudio=function() return true end}
local services={Players=Players,ReplicatedStorage=RS,ServerScriptService=SSS,ServerStorage=SS,RunService=Run,DataStoreService={}}
services.HttpService={GenerateGUID=function() return 'test' end}
services.TeleportService={TeleportAsync=function() end,TeleportInitFailed=signal()}
local game={JobId='test-job',ReplicatedStorage=RS}
function game:GetService(name) return assert(services[name],name) end
function game:BindToClose(fn) self.Close=fn end
local env=setmetatable({game=game,workspace=workspace,task=task,os={clock=function()return now end,time=function()return math.floor(now)end},
	Vector3={new=vector,zero=vector()},CFrame={new=cf,Angles=function()return cf()end},
	Instance={new=object},RaycastParams={new=function()return {} end},
	Color3={fromRGB=function(...)return {...}end},Enum={Material={Fabric='Fabric'}},
	Random={new=function()return {NextNumber=function(self,a,b)return a+(b-a)*0.25 end,NextInteger=function(self,a,b)return a end}end},
	warn=function()end,typeof=function(v)return type(v)end}, {__index=getfenv()})
local function loadSource(name,overrides)
	local scope=setmetatable(overrides or {},{__index=env})
	local chunk=assert(loadstring(Sources[name],name));setfenv(chunk,scope);return chunk()
end
local C=loadSource('Config.luau');local L
local moduleValues={Config=C}
env.require=function(module) return assert(moduleValues[module.Name],module.Name) end
L=loadSource('Ledger.luau');moduleValues.Ledger=L
local saves={}
moduleValues.Profiles={Load=function()return {Secured={},Coins=0,SessionOnly=true}end,
	Save=function(p,s,release) table.insert(saves,{p=p,s=s,release=release});return true end}
for i,spawn in ipairs(C.Spawns) do object('SpawnLocation','Start'..i,map.Spawns).CFrame=cf(spawn.Position) end
for _,d in ipairs(C.Containers) do
	local model=object('Model',d.Id,map.Containers);model:SetAttribute('LootTable',d.Table)
	local base=object('Part','Base',model);base.CFrame=cf(d.Position+vector(0,1.25,0));model.PrimaryPart=base
	object('Part','Lid',model);object('ProximityPrompt','Search',base)
	object('BillboardGui','Label',base);object('TextLabel','TextLabel',base.Label)
end
for i,d in ipairs(C.Extractions) do
	local z=object('Model','Exit'..i,map.Extractions)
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
local S=loadSource('Service.luau',{script=modules.Service})
local function register(p)
	local stash=object('Folder',p.Name,SS)
	S.States[p]={Status='Waiting',Unsecured={},Secured={},Participated=-1,Loadout=stash,SessionOnly=true}
	p:SetAttribute('ScavengerDataReady',true)
end
local p=player();register(p)
local others={};for i=1,4 do local q=player();register(q);table.insert(others,q) end
check('round starts',S.StartRound())
local seen={};local participants=0;local waiting
for q,s in pairs(S.States) do
	if s.Status=='Active' then assert(not seen[s.SpawnName]);seen[s.SpawnName]=true;participants+=1 else waiting=q end
end
check('four distinct starts with a fifth player waiting',participants==4 and waiting~=nil)
check('active round cannot reset loot or participation',not S.StartRound())
-- Use an actual participant regardless of shuffled order.
for q,s in pairs(S.States) do if s.Status=='Active' then p=q;break end end
local q;for other,s in pairs(S.States) do if other~=p and s.Status=='Active' then q=other;break end end
local state=S.States[p];local chest=map.Containers.C03
p.Character:PivotTo(cf(chest.Base.Position));q.Character:PivotTo(cf(chest.Base.Position))
check('global chest awards unsecured loot',S.Loot(p,chest) and L.Count(state.Unsecured)==2)
check('second player cannot claim searched chest',not S.Loot(q,chest) and chest:GetAttribute('Looted') and not chest.Base.Search.Enabled)
check('distant chest rejected',not S.Loot(p,map.Containers.C10))
state.Unsecured={gem=C.CarryLimit};p.Character:PivotTo(cf(map.Containers.C04.Base.Position))
check('full bag does not consume global container',not S.Loot(p,map.Containers.C04) and not map.Containers.C04:GetAttribute('Looted'))
state.Unsecured={gem=2,bandage=1};state.Secured={watch=1}
local tool=object('Tool','AK-47',p.Backpack)
local drop=S.Drop(p)
check('death bag contains only unsecured loot',L.Count(state.Unsecured)==0 and state.Secured.watch==1 and tool.Parent==p.Backpack and #drop:GetChildren()==1)
q.Character:PivotTo(cf(drop.PrimaryPart.Position))
check('another player recovers shared bag',S.Pickup(q,drop) and S.States[q].Unsecured.gem==2)
check('recovery cannot replay',not S.Pickup(q,drop))
state.Unsecured={bandage=1};p.Character.Humanoid.Health=50
check('medical item consumed once and heals',S.Heal(p,'bandage') and p.Character.Humanoid.Health==80 and not S.Heal(p,'bandage'))
check('arbitrary medical reward rejected',not S.Heal(p,'gem'))
state.Unsecured={gem=2};local zone=map.Extractions.Exit2;p.Character:PivotTo(cf(zone.Pad.Position))
check('premature direct extraction cannot secure',not S.Secure(p,'extract') and not S.Secure(p,'timer'))
check('extraction starts once',S.StartExtract(p,zone) and not S.StartExtract(p,zone))
p.Character.Humanoid.Health=70;p.Character.Humanoid.Health=80
advance(0.2)
check('damage then healing between polling ticks still cancels',state.ExtractToken==nil and state.Unsecured.gem==2)
check('extraction restarts',S.StartExtract(p,zone));p.Character:PivotTo(cf(zone.Pad.Position+vector(20,0,0)));advance(0.2)
check('moving out cancels extraction',state.ExtractToken==nil)
p.Character:PivotTo(cf(zone.Pad.Position));S.StartExtract(p,zone);advance(C.ExtractSeconds+0.2)
check('completed extraction secures once',state.Status=='Extracted' and state.Secured.gem==2 and L.Count(state.Unsecured)==0)
check('secure replay rejected',not S.Secure(p,'extract') and state.Secured.gem==2)
check('safe-area sale credits existing Coins once',S.Sell(p) and p:GetAttribute('Coins')==385 and not S.Sell(p))
S.States[q].Unsecured={gem=1};S.EndRound();local worth=L.Value(S.States[q].Secured);S.EndRound()
check('timer secures living survivors exactly once',worth>=180 and L.Value(S.States[q].Secured)==worth)
check('waiting player receives priority next round',S.StartRound() and S.States[waiting].Status=='Active')
S.EndRound()
-- Existing shop code and real remote callbacks.
local shop=object('Folder','Shop',RS);local weapons=object('Folder','Weapons',shop)
for _,name in ipairs({'BuyWeapon','UpdateShop','SendCatalog'}) do object('RemoteEvent',name,shop) end
local template=object('Tool','AK-47',weapons);template:SetAttribute('magazineSize',30)
loadSource('integrations/ServerScriptService.Shop.ShopServer.luau')
p:SetAttribute('Coins',385);p.Character.Humanoid.Health=100
shop.BuyWeapon.OnServerEvent:Fire(p,'AK-47')
check('sale coins buy existing AK-47',p:GetAttribute('Coins')==310 and p.Backpack:FindFirstChild('AK-47')~=nil)
shop.BuyWeapon.OnServerEvent:Fire(p,'AK-47')
check('purchase replay cannot debit twice',p:GetAttribute('Coins')==310)
shop.BuyWeapon.OnServerEvent:Fire(p,'MP5')
check('missing weapon template cannot debit coins',p:GetAttribute('Coins')==310)
SSS.Shop.RoundPhase:Fire('end');task.delay(0.1,function()SSS.Shop.RoundPhase:Fire('start')end);advance(0.6)
check('delayed round callbacks retain Coins and ownership',p:GetAttribute('Coins')==310)
shop.BuyWeapon.OnServerEvent:Fire(p,'AK-47');check('ownership survives round transitions',p:GetAttribute('Coins')==310)
local qCoins=q:GetAttribute('Coins');q:SetAttribute('Coins',200);q.Character.Humanoid.Health=0
shop.BuyWeapon.OnServerEvent:Fire(q,'AK-47');check('dead character cannot purchase and lose a weapon',q:GetAttribute('Coins')==200)
shop.SendCatalog.OnServerEvent:Fire(p);check('late client can request catalog',#shop.SendCatalog.Last[2]==3)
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
local P=loadSource('Profiles.luau');local profile=P.Load(p)
check('fresh profile acquires lease',profile and profile.LeaseToken and profile.Coins==0)
local state1={Secured={gem=1},LeaseToken=profile.LeaseToken};p:SetAttribute('Coins',180)
check('profile save persists stash and coins together',P.Save(p,state1,false) and data[tostring(p.UserId)].Coins==180)
local blocked
 task.spawn(function()blocked=P.Load(p)end);advance(7)
check('second same-server join cannot steal live lease',blocked==nil)
local finalSaved
state1.Secured.gem=2;duringSave=function()task.wait(0.5)end
 task.spawn(function()P.Save(p,state1,false)end)
state1.Secured.gem=3;p:SetAttribute('Coins',300)
 task.spawn(function()finalSaved=P.Save(p,state1,true)end);advance(1)
check('final save waits then snapshots newest state',finalSaved and data[tostring(p.UserId)].Secured.gem==3 and data[tostring(p.UserId)].Coins==300 and not data[tostring(p.UserId)].Lease)
local rejoined=P.Load(p);check('released profile can reconnect with unique token',rejoined and rejoined.LeaseToken~=profile.LeaseToken)
check('released state cannot overwrite newer session',P.Save(p,state1,true) and data[tostring(p.UserId)].Lease.Token==rejoined.LeaseToken)
local stale={Secured={gem=99},LeaseToken=profile.LeaseToken};local staleResult
 task.spawn(function()staleResult=P.Save(p,stale,false)end);advance(7)
check('stale lease cannot overwrite another session',staleResult==false and data[tostring(p.UserId)].Secured.gem==3)
fail=true;local unavailable
 task.spawn(function()unavailable=P.Load(q)end);advance(7)
check('DataStore outage never loads defaults',unavailable==nil)
fail=false
Run.IsStudio=function()return true end
-- Start actual Service.Init for lifecycle and death/loadout paths; isolate prior players.
for _,old in ipairs(Players:GetPlayers()) do old.Parent=nil end
queue={};S.States={}; -- The module closes over its original table; load a fresh module instead.
S=loadSource('Service.luau',{script=modules.Service});S.Init()
local a=player();Players.PlayerAdded:Fire(a);advance(0.6)
check('loaded waiting player publishes Waiting instead of Loading',S.States[a].Status=='Waiting' and a:GetAttribute('ScavengerStatus')=='Waiting' and a:GetAttribute('ScavengerDataReady')==true)
local safeTool=object('Tool','SafeAreaLoadout',a.Backpack)
a.Character.Humanoid.Health=0;advance(3.6)
check('safe-area reset preserves normal loadout too',a.Backpack:FindFirstChild('SafeAreaLoadout')==safeTool)
advance(C.IntermissionSeconds)
local sa=S.States[a]
a.Character:PivotTo(cf(map.Spawns.Start3.Position))
local b=player();Players.PlayerAdded:Fire(b);advance(0.6)
check('late join selects another start when first unused start is occupied',S.States[b].Status=='Active' and S.States[b].SpawnName==C.Spawns[4].Name)
object('Tool','Deagle',a.Backpack);local ak=object('Tool','AK-47',a.Character)
sa.Unsecured={gem=2};a.Character.Humanoid.Health=0;advance(3.6)
check('actual death callback preserves equipped loadout on respawn',sa.Status=='Eliminated' and a.Backpack:FindFirstChild('AK-47')==ak and a.Backpack:FindFirstChild('Deagle')~=nil)
check('normal tools cannot be manually dropped',not ak.CanBeDropped)
local actualDrop=map.Drops:FindFirstChild('ScavengedLoot_'..a.UserId)
b.Character:PivotTo(cf(actualDrop.PrimaryPart.Position))
check('actual death drop is recoverable by another survivor',S.Pickup(b,actualDrop) and S.States[b].Unsecured.gem==2)
-- Disconnect during an in-flight final save.
moduleValues.Profiles.Save=function(pl,st,release) if release then task.wait(0.5) end;return true end
 task.spawn(function()Players.PlayerRemoving:Fire(b)end)
check('disconnect detaches state before final save yields',S.States[b]==nil and b:GetAttribute('ScavengerDataReady')==false)
check('disconnect blocks further rewards',not S.Sell(b) and not S.Loot(b,map.Containers.C03))
advance(0.6)
-- Immediate save failure closes the economy rather than waiting for the autosave loop.
advance(C.ResultsSeconds+C.IntermissionSeconds+1)
check('automatic next round deploys surviving session',sa.Status=='Active')
sa.Unsecured={gem=1};a.Character:PivotTo(cf(zone.Pad.Position))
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
print('TOTAL: '..passed..' checks passed (mocked Roblox APIs; no Studio, physics, network, or live DataStore validation).')
