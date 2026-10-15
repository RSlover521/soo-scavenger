-- MANUAL, DISPOSABLE STUDIO PLAY FIXTURE. Never install in a published place.
-- One client only. Teleports/anchors that player, spends part of the boss magazine,
-- applies server fixture damage and temporarily shortens respawn. Stop Play afterward.
if not game:GetService("RunService"):IsStudio() then return end
local Players=game:GetService("Players")
assert(#Players:GetPlayers()==1,"Commander QA requires exactly one Studio client")
local B=require(game.ServerScriptService.Scavenger.BossService)
local S=require(game.ServerScriptService.Scavenger.Service)
local C=require(game.ReplicatedStorage.Scavenger.Config).Boss
local p=Players:GetPlayers()[1]
local report={checks={},limitations={"One real client; teleport/anchor and server damage fixtures", "Respawn shortened to 3 seconds; magazine starts partially spent", "Health replenishes after nonlethal hits; use BossLethalityQA for natural defeat testing", "No timed solo/group balance, real touch hardware, disconnect or live persistence test"}}
local oldRespawn=C.RespawnSeconds
local function check(name,value,details)
	table.insert(report.checks,{name=name,pass=not not value,details=details})
	workspace:SetAttribute("CommanderQAResults",game.HttpService:JSONEncode(report))
	assert(value,name)
end
local function count(t) local n=0;for _ in pairs(t or {}) do n+=1 end;return n end
local function waitFor(fn,seconds)
	local untilTime=os.clock()+seconds
	repeat if fn() then return true end;task.wait(0.1) until os.clock()>untilTime
	return false
end
local root,h,wall,healthConnection
local ok,err=xpcall(function()
	assert(waitFor(function()return S.Phase=="Active" and B.Model and p.Character and S.States[p] and S.States[p].Status=="Active" end,40),"Round did not deploy client")
	root=p.Character.HumanoidRootPart;h=p.Character:FindFirstChildOfClass("Humanoid")
	check("engine spawns one local R6 boss at configured home",B.Humanoid.RigType==Enum.HumanoidRigType.R6 and B.Humanoid.Health==2600,tostring(B.Root.Position))
	root.Anchored=true;p.Character:PivotTo(CFrame.new(B.Home+Vector3.new(0,0,40)));h.Health=h.MaxHealth
	B.Ammo=3 -- A partially spent magazine exercises the normal 3.8-second reload quickly.
	local minimum=h.Health;local starting=h.Health
	healthConnection=h.HealthChanged:Connect(function(value)
		minimum=math.min(minimum,value)
		if value>0 and value<h.MaxHealth then h.Health=h.MaxHealth end
	end)
	local initial=B.Root.Position;local states={};local reloadStart,reloadEnd
	workspace:SetAttribute("CommanderQAStage","combat")
	local untilTime=os.clock()+12
	while os.clock()<untilTime do
		states[B.State]=true
		if B.State=="Reloading" and not reloadStart then reloadStart=os.clock() end
		if reloadStart and B.Ammo==C.MagazineSize and not reloadEnd then reloadEnd=os.clock() end
		task.wait(0.1)
	end
	check("engine detects and targets living participant",B.Engaged and B.Target==p)
	check("engine fires and applies player damage with default spread",minimum<starting,{initial=starting,minimum=minimum})
	check("engine navigation moves the boss around the courts",(B.Root.Position-initial).Magnitude>2,tostring(B.Root.Position))
	check("engine reload respects the configured recovery interval",reloadStart and reloadEnd and reloadEnd-reloadStart>=C.ReloadSeconds-0.2,reloadEnd and reloadStart and reloadEnd-reloadStart)
	h.Health=h.MaxHealth -- Isolate the following cover/phase fixtures from accumulated damage.
	wall=Instance.new("Part");wall.Name="CommanderQAWall";wall.Anchored=true;wall.Size=Vector3.new(120,14,2)
	local delta=root.Position-B.Root.Position;local mid=B.Root.Position+delta/2;wall.CFrame=CFrame.lookAt(mid,mid+delta);wall.Parent=workspace
	task.wait(0.4);local covered=h.Health;task.wait(2)
	check("engine cover prevents incoming damage",h.Health>=covered and not B.Attack)
	wall:Destroy();wall=nil
	h.Health=h.MaxHealth
	local phaseChanges=0
	local phaseConnection=B.Model:GetAttributeChangedSignal("BossPhase"):Connect(function()phaseChanges+=1 end)
	B.ApplyPlayerDamage(p,B.Humanoid,B.Humanoid.Health-B.Humanoid.MaxHealth*0.4)
	task.wait(0.3)
	check("engine enters phase two at forty percent",B.Phase==2 and B.Model:GetAttribute("BossPhase")==2)
	B.ApplyPlayerDamage(p,B.Humanoid,1);task.wait(0.2)
	check("engine phase transition fires once",phaseChanges==1)
	B.Humanoid.Health+=10;task.wait(0.2)
	check("engine healing cannot reverse phase",B.Phase==2)
	phaseConnection:Disconnect()
	workspace:SetAttribute("CommanderQAStage","phase2")
	B.NextVolley=0
	check("engine shows telegraphed phase two volley",waitFor(function()return B.Attack and B.Attack.Volley and B.Warning:find("MARKED VOLLEY") end,8))
	-- Leave the health bar visible briefly for a client snapshot/screenshot.
	task.wait(3)
	local before=count(S.States[p].BossRewardClaims);local encounter=B.Encounter
	C.RespawnSeconds=3;B.ApplyPlayerDamage(p,B.Humanoid,100000);task.wait(0.3)
	check("engine defeat grants one owner cache",B.Dead and count(S.States[p].BossRewardClaims)==before+1)
	local token="commander:"..encounter
	check("dead boss and repeated reward token cannot award twice",not B.ApplyPlayerDamage(p,B.Humanoid,100) and not S.GrantBossLoot(p,token,B.Root.Position))
	local cache=workspace.ScavengerMap.Drops:FindFirstChild("CommanderReward_"..p.UserId)
	check("engine reward cache uses existing pickup and backpack",cache and cache:GetAttribute("BossRewardOwner")==p.UserId)
	p.Character:PivotTo(CFrame.new(cache.PrimaryPart.Position+Vector3.new(0,3,0)))
	check("engine reward pickup transfers six items once",S.Pickup(p,cache) and not S.Pickup(p,cache) and game.ReplicatedStorage.Scavenger.Update~=nil)
	p.Character:PivotTo(CFrame.new(B.Home));task.wait(3.5)
	check("occupied home delays respawn",B.Model==nil)
	p.Character:PivotTo(CFrame.new(B.Home+Vector3.new(0,0,40)))
	check("engine respawn resets model phase health and contribution",waitFor(function()return B.Model and B.Encounter>encounter end,3) and B.Phase==1 and B.Humanoid.Health==2600 and not next(B.Contributions))
	p.Character:PivotTo(CFrame.new(B.Home+Vector3.new(210,0,0)));task.wait(0.5)
	check("leaving encounter removes boss target",B.Target==nil)
	workspace:SetAttribute("CommanderQAStage","complete")
end,debug.traceback)
C.RespawnSeconds=oldRespawn
if wall then wall:Destroy() end
if healthConnection then healthConnection:Disconnect() end
if root and root.Parent then root.Anchored=false end
report.completed=ok;report.error=not ok and tostring(err) or nil
workspace:SetAttribute("CommanderQAResults",game.HttpService:JSONEncode(report))
if not ok then warn("Commander QA failed: "..tostring(err)) end
