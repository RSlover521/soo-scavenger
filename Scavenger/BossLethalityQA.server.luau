-- DISPOSABLE STUDIO PLAY SERVER FIXTURE; never install in Edit or publish.
-- One stationary client with the free pistol; cover test, then natural NPC defeat.
if not game:GetService("RunService"):IsStudio() then return end
local Players=game:GetService("Players")
assert(#Players:GetPlayers()==1,"Lethality QA requires one Studio client")
local B=require(game.ServerScriptService.Scavenger.BossService)
local S=require(game.ServerScriptService.Scavenger.Service)
local C=require(game.ReplicatedStorage.Scavenger.Config).Boss
local p=Players:GetPlayers()[1]
local report={checks={},limitations={"Stationary anchored player at 40 studs; no evasive play or pistol-only clear", "Existing health entitlement and regeneration remain active", "Health reset once after the cover test; no healing or forced damage in the lethal stage"}}
local function publish() workspace:SetAttribute("CommanderLethalityResults",game.HttpService:JSONEncode(report)) end
local function check(name,ok,details)
	table.insert(report.checks,{name=name,pass=not not ok,details=details});publish();assert(ok,name)
end
local function waitFor(fn,seconds)
	local deadline=os.clock()+seconds
	repeat if fn() then return true end;task.wait(0.05) until os.clock()>deadline
	return false
end
local root,h,wall,connection
local ok,err=xpcall(function()
	assert(waitFor(function()return S.Phase=="Active" and B.Model and p.Character and S.States[p] and S.States[p].Status=="Active" end,40),"No active encounter")
	root=p.Character.HumanoidRootPart;h=p.Character:FindFirstChildOfClass("Humanoid")
	check("configured damage is three times the previous rifle",C.Damage==48 and C.Damage==16*3)
	check("telegraph and reload counterplay retained",C.AimSeconds>=0.8 and C.VolleyWarning>=1.8 and C.ReloadSeconds>=3.8)
	local pistol=p.Backpack:FindFirstChild("Deagle") or p.Character:FindFirstChild("Deagle")
	assert(pistol,"Existing free Deagle missing");h:EquipTool(pistol)
	root.Anchored=true;p.Character:PivotTo(CFrame.new(B.Home+Vector3.new(0,0,40)));h.Health=h.MaxHealth
	assert(not p.Character:FindFirstChildOfClass("ForceField"),"Active player unexpectedly protected")
	report.max_health=h.MaxHealth;report.weapon=pistol.Name
	local hits={};local previous=h.Health
	connection=h.HealthChanged:Connect(function(value)
		if value<previous then table.insert(hits,{damage=previous-value,health=value,time=workspace:GetServerTimeNow()}) end
		previous=value
	end)
	workspace:SetAttribute("CommanderLethalityStage","first-hit")
	check("NPC acquires and damages real player",waitFor(function()return #hits>0 end,20))
	check("actual nonlethal engine hit removes forty-eight HP",math.abs(hits[1].damage-48)<0.01,hits[1])
	wall=Instance.new("Part");wall.Name="CommanderLethalityCover";wall.Anchored=true;wall.Size=Vector3.new(120,14,2)
	local delta=root.Position-B.Root.Position;local midpoint=B.Root.Position+delta/2
	wall.CFrame=CFrame.lookAt(midpoint,midpoint+delta);wall.Parent=workspace
	task.wait(0.4);local covered=h.Health;task.wait(2)
	check("cover still blocks the three-times damage rifle",h.Health>=covered and not B.Attack)
	wall:Destroy();wall=nil
	h.Health=h.MaxHealth;previous=h.MaxHealth;hits={}
	local started=workspace:GetServerTimeNow()
	workspace:SetAttribute("CommanderLethalityStage","natural-defeat")
	-- No health changes, shield removal, forced shots or shortened AI timings here.
	local defeated=waitFor(function()return h.Health<=0 end,45)
	report.seconds_to_defeat=workspace:GetServerTimeNow()-started;report.lethal_stage_hits=hits
	check("boss naturally defeats the fully healed stationary player",defeated,{seconds=report.seconds_to_defeat,hits=#hits,maximum=h.MaxHealth})
	check("normal player death ends empty round and removes boss",waitFor(function()return S.Phase~="Active" and not B.Model end,3))
	workspace:SetAttribute("CommanderLethalityStage","complete")
end,debug.traceback)
if wall then wall:Destroy() end
if connection then connection:Disconnect() end
if root and root.Parent then root.Anchored=false end
report.completed=ok;report.error=not ok and tostring(err) or nil;publish()
if not ok then warn("Commander lethality QA failed: "..tostring(err)) end
