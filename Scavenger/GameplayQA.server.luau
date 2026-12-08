-- Studio-only, manually inserted during Play; never installed in the saved game.
assert(game:GetService("RunService"):IsStudio())
local S=require(game.ServerScriptService.Scavenger.Service)
local L=require(game.ServerScriptService.Scavenger.Ledger)
local C=require(game.ReplicatedStorage.Scavenger.Config)
assert(#game.Players:GetPlayers()==1,"Run this destructive harness in a dedicated single-client Studio session; use TESTING.md for real multiplayer QA.")
local p=game.Players:GetPlayers()[1]
local s=S.States[p]
local originalCash=s and s.ScavengerCash or 0
local classicCoins=p:GetAttribute("Coins")
assert(s,"Wait for your profile and character to load before running QA.")
game.ReplicatedStorage.Scavenger:SetAttribute("QAComplete",false)
game.ReplicatedStorage.Scavenger:SetAttribute("QAError",nil)
local results={}
local function check(name,condition)
	table.insert(results,{name=name,pass=not not condition})
	game.ReplicatedStorage.Scavenger:SetAttribute("QAResults",game.HttpService:JSONEncode(results))
	assert(condition,name)
end
local function go(pos)
	p.Character:PivotTo(CFrame.new(pos));p.Character.HumanoidRootPart.AssemblyLinearVelocity=Vector3.zero
end
local containersById={}
for _,model in ipairs(workspace.ScavengerMap.Containers:GetChildren()) do
	containersById[model:GetAttribute("ContainerId") or model.Name]=model
end
local oldResults,oldIntermission=C.ResultsSeconds,C.IntermissionSeconds
C.ResultsSeconds=600;C.IntermissionSeconds=600
local ok,err=xpcall(function()
	check("Player deployed into existing map",s.Status=="Active" and p.Character:GetPivot().Position.Y<0)
	local chest=containersById.C03
	local before=L.Count(s.Unsecured)
	check("Manual selection collected all C03 loot",before>0 and chest:GetAttribute("Looted"))
	check("Reopening empty chest cannot duplicate items",S.Loot(p,chest) and L.Count(s.Unsecured)==before)
	check("Distant container request rejected",not S.Loot(p,containersById.C10))
	check("Unsecured loot cannot be sold",not S.Sell(p) and s.ScavengerCash==originalCash)
	check("Unknown medical item rejected",not S.Heal(p,"invented_item"))
	local tools={};for _,parent in ipairs({p.Backpack,p.Character}) do for _,v in ipairs(parent:GetChildren()) do if v:IsA("Tool") then tools[v.Name]=true end end end
	go(chest.Base.Position+Vector3.new(0,2,-5));task.wait(0.2)
	p.Character.Humanoid.Health=0
	task.wait(4.5)
	local drop=workspace.ScavengerMap.Drops:GetChildren()[1]
	check("Final participant death forfeits ordinary loot and cleans round drops",s.Status=="Eliminated" and L.Count(s.Unsecured)==0 and drop==nil and S.Phase=="Results")
	local kept=true;for name in pairs(tools) do if not p.Backpack:FindFirstChild(name) and not p.Character:FindFirstChild(name) then kept=false end end
	check("Normal loadout restored after death",kept)
	check("Eliminated player cannot recover loot",not S.Pickup(p,drop))
	-- A single participant leaves no surviving looter; test real shared death UI
	-- with multiple clients using TESTING.md. Resume through the normal lifecycle.
	check("Next round deploys normally after final death",S.StartRound() and s.Status=="Active")
	s.Unsecured={copper=1};s.BackpackItems=L.Instances(s.Unsecured)
	local high=containersById.C11
	go(high.Base.Position+Vector3.new(0,2,5))
	check("Upper hall high-value chest opens for selection",S.Loot(p,high))
	local zone=assert(S.States[p].Extraction,"Fixture needs a deployed player").Zone
	go(zone.Pad.Position+Vector3.new(0,3,3))
	check("Extraction starts",S.StartExtract(p,zone))
	check("Overlapping extraction rejected",not S.StartExtract(p,zone))
	task.wait(0.3);p.Character.Humanoid:TakeDamage(5);task.wait(0.3)
	check("Damage cancels extraction without securing",not s.ExtractToken and s.Status=="Active" and L.Count(s.Secured)==0)
	check("Extraction can restart",S.StartExtract(p,zone))
	task.wait(0.3);go(zone.Pad.Position+Vector3.new(20,3,0));task.wait(0.3)
	check("Leaving zone cancels extraction",not s.ExtractToken and s.Status=="Active")
	go(zone.Pad.Position+Vector3.new(0,3,3));local expected=L.Value(s.Unsecured)
	S.StartExtract(p,zone);task.wait(C.ExtractSeconds+0.7)
	check("Completed extraction pays exact cash once",s.Status=="Extracted" and L.Count(s.Unsecured)==0 and s.ScavengerCash==originalCash+expected)
	check("Extraction replay cannot duplicate rewards",not S.Secure(p,"extract") and s.ScavengerCash==originalCash+expected)
	check("Automatic payout cannot be sold again",not S.Sell(p) and s.ScavengerCash==originalCash+expected and L.Count(s.Secured)==0)
	check("Scavenging never changes Classic Coins",p:GetAttribute("Coins")==classicCoins)
	local damage=require(game.ReplicatedStorage.Blaster.Utility.canPlayerDamageHumanoid)
	check("Extracted player cannot deal PvP damage",not damage(p,p.Character.Humanoid))
	S.EndRound();S.StartRound()
	task.wait(0.6) -- RoundPhase listeners are asynchronous in Roblox.
	check("Delayed round-start callbacks preserve Scavenger Cash",s.ScavengerCash==originalCash+expected)
	local c=containersById.C07;go(c.Base.Position+Vector3.new(0,2,-5))
	check("Containers reset for manual selection next round",S.Loot(p,c) and not c:GetAttribute("Looted") and L.Count(s.Unsecured)==0)
	-- Isolated timer fixture; actual selection is exercised before running this harness.
	s.Unsecured={copper=1};s.BackpackItems=L.Instances(s.Unsecured)
	S.Deadline=workspace:GetServerTimeNow()
	S.EndRound()
	check("Toxic gas eliminates and forfeits remaining loot",s.Status=="Eliminated" and L.Count(s.Unsecured)==0 and s.ScavengerCash==originalCash+expected)
	S.EndRound();check("Round-end replay is idempotent",s.ScavengerCash==originalCash+expected)
	task.wait(0.6)
	check("Shop currency survives delayed round-end callbacks",s.ScavengerCash==originalCash+expected and p:GetAttribute("Coins")==classicCoins)
	-- Pure two-inventory ownership test complements the single connected client.
	local a={Unsecured={gem=2},Secured={watch=1}};local b={Unsecured={},Secured={},BackpackItems={}}
	a.BackpackItems=L.Instances(a.Unsecured);local shared=L.DeathItems(a)
	check("Two-inventory death detach conserves ownership",L.CommitDeathItems(a,shared) and L.Count(a.Unsecured)==0 and L.Count(a.Secured)==1 and L.InstanceCount(shared)==2)
	local selected=next(shared)
	check("Death selection transfers only the chosen instance",L.TakeInstance(shared,b.Unsecured,b.BackpackItems,selected,C.CarryLimit) and b.Unsecured.gem==1 and L.InstanceCount(shared)==1 and not L.TakeInstance(shared,b.Unsecured,b.BackpackItems,selected,C.CarryLimit))
	L.Secure(b);L.Secure(b);check("Two-inventory secure replay does not duplicate",b.Secured.gem==1)
	game.ReplicatedStorage.Scavenger:SetAttribute("QAComplete",true)
end,debug.traceback)
if not ok then game.ReplicatedStorage.Scavenger:SetAttribute("QAError",tostring(err));warn(err) end

C.ResultsSeconds=oldResults;C.IntermissionSeconds=oldIntermission
-- Stop Play after this harness: it deliberately mutates round and player state.
