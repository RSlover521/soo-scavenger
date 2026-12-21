local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local Paths=game:GetService("PathfindingService")
local Debris=game:GetService("Debris")
local C=require(RS.Scavenger.Config).Boss
local P=require(script.Parent.BossPolicy)
local Rig=require(script.Parent.BossRig)
local B={Encounter=0,State="Idle",Phase=1,Contributions={}}
local rng=Random.new()
local function now() return workspace:GetServerTimeNow() end
local function rootOf(player)
	local ch=player.Character;local h=ch and ch:FindFirstChildOfClass("Humanoid")
	local root=ch and ch:FindFirstChild("HumanoidRootPart")
	return h and h.Health>0 and root,h
end
function B.ValidPlayer(player)
	local s=B.Service and B.Service.States[player]
	local root,h=rootOf(player)
	return player.Parent==Players and s and not s.Closing and not s.SaveFailed and
		s.Status=="Active" and s.SpectatorRound~=B.Service.RoundId and not player:GetAttribute("SOOSpectating") and
		B.Service.Phase=="Active" and now()<B.Service.Deadline and root and h
end
local function inTerritory(position,radius)
	return (position-B.Home).Magnitude<=(radius or C.TerritoryRadius)
end
local function safeHome()
	for _,player in ipairs(Players:GetPlayers()) do
		local root=rootOf(player)
		if root and (root.Position-B.Home).Magnitude<C.SpawnSafetyRadius then return false end
	end
	return true
end
local function stopPath()
	B.PathVersion=(B.PathVersion or 0)+1
	if B.Blocked then B.Blocked:Disconnect();B.Blocked=nil end
	if B.Path then B.Path:Destroy();B.Path=nil end
	B.Waypoints=nil;B.PathGoal=nil
end
local function setState(state,untilTime)
	if B.State~=state then
		B.State=state
		if state=="Chasing" and B.Root then B.ProgressPosition=B.Root.Position;B.ProgressAt=now() end
		if B.Model then B.Model:SetAttribute("BossState",state) end
	end
	B.Until=untilTime
end
local function stopMoving()
	stopPath()
	if B.Humanoid and B.Root then B.Humanoid:MoveTo(B.Root.Position) end
end
local function cancelAttack()
	B.Attack=nil;B.Warning=""
	if B.Highlight then B.Highlight.Enabled=false end
end
local function sight(player)
	local root=rootOf(player);if not root or not B.Root then return false end
	local origin=B.Root.Position+Vector3.new(0,1.2,0)
	local delta=root.Position-origin
	if delta.Magnitude>C.WeaponRange then return false end
	local rp=RaycastParams.new();rp.FilterDescendantsInstances={B.Model,B.Effects};rp.RespectCanCollide=true
	local hit=workspace:Raycast(origin,delta,rp)
	return not hit or hit.Instance:IsDescendantOf(player.Character)
end
local function clearConnections()
	for _,c in ipairs(B.Connections or {}) do c:Disconnect() end
	B.Connections={};stopPath();cancelAttack()
end
local function publish()
	for _,player in ipairs(Players:GetPlayers()) do
		local root=rootOf(player)
		local visible=B.Model and B.Engaged and B.Humanoid.Health>0 and B.State~="Returning" and B.ValidPlayer(player) and
			root and inTerritory(root.Position,C.EncounterRadius)
		if visible then
			B.Remote:FireClient(player,{Id=B.Encounter,Name=C.Name,Health=B.Humanoid.Health,MaxHealth=B.Humanoid.MaxHealth,
				Phase=B.Phase,State=B.State,Warning=B.Warning or ""})
			B.Viewers[player]=true
		elseif B.Viewers[player] then B.Remote:FireClient(player,false);B.Viewers[player]=nil end
	end
end
local function die()
	if B.Dead or not B.Model then return end
	B.Dead=true;B.Model:SetAttribute("BossDamageable",false)
	stopMoving();cancelAttack();setState("Dead")
	B.NextSpawn=now()+C.RespawnSeconds
	-- Mark defeat before any reward/UI work. A lethal hit records credit BEFORE TakeDamage.
	local token="commander:"..B.Encounter
	local position=B.Root.Position
	for _,player in ipairs(Players:GetPlayers()) do
		local root=rootOf(player)
		if P.Eligible(C,B.Contributions[player],B.Humanoid.MaxHealth,now(),B.ValidPlayer(player),
			root and (root.Position-B.Home).Magnitude or math.huge) then
			B.Service.GrantBossLoot(player,token,position)
		end
	end
	publish()
end
-- Called only from Blaster AFTER validateShot + validateTag. Never exposed through a RemoteEvent.
function B.ApplyPlayerDamage(player,humanoid,damage)
	if humanoid~=B.Humanoid or not B.Model or not B.Model:GetAttribute("BossDamageable") or B.Dead then return false end
	if type(damage)~="number" or damage~=damage or damage<=0 or damage==math.huge then return false end
	local root=rootOf(player)
	if not B.ValidPlayer(player) or not root or not inTerritory(root.Position) then return false end
	if B.Model:FindFirstChildOfClass("ForceField") then return false end
	B.Engage()
	local applied=math.min(damage,humanoid.Health)
	if applied<=0 then return false end
	local entry=B.Contributions[player] or {Damage=0}
	entry.Damage+=applied;entry.LastHit=now();B.Contributions[player]=entry;B.LastCombat=now()
	humanoid:TakeDamage(damage)
	if humanoid.Health<=0 then B.Service.BotDefeated(player,humanoid,"Boss") end
	return true
end
function B.Engage()
	if B.Engaged then return end
	B.Engaged=true;B.LastCombat=now()
	local count=0
	for _,p in ipairs(Players:GetPlayers()) do
		local root=rootOf(p)
		if B.ValidPlayer(p) and root and inTerritory(root.Position,C.EncounterRadius) then count+=1 end
	end
	B.Humanoid.MaxHealth=P.MaxHealth(C,count);B.Humanoid.Health=B.Humanoid.MaxHealth
end
local function resetAttempt()
	B.Resetting=true
	B.Encounter+=1;B.Contributions={};B.Rejected={};B.Engaged=false;B.Target=nil;B.Phase=1
	B.Model:SetAttribute("BossEncounter",B.Encounter);B.Model:SetAttribute("BossPhase",1)
	B.Humanoid.MaxHealth=C.BaseHealth;B.Humanoid.Health=C.BaseHealth;B.Humanoid.WalkSpeed=C.WalkSpeed
	B.Ammo=C.MagazineSize;B.NextAttack=now()+C.ReactionSeconds;B.NextVolley=now()+C.VolleyCooldown
	B.ReloadUntil=nil
	B.PhaseUntil=0;B.Dead=false;B.LastCombat=now();B.Model:SetAttribute("BossDamageable",true)
	setState("Idle")
	B.Resetting=false
end
local function spawnBoss()
	if B.Model or not safeHome() then return end
	local model,h,root,muzzle,joints=Rig.Create(B.Home-Vector3.new(0,3,0),C.SpawnYaw,C.BaseHealth)
	B.Model=model;B.Humanoid=h;B.Root=root;B.Muzzle=muzzle;B.Joints=joints
	model:SetAttribute("SOOBoss",true);model:SetAttribute("BossWeapon",C.WeaponName);model.Parent=B.Folder
	root:SetNetworkOwner(nil);h.WalkSpeed=C.WalkSpeed
	local highlight=Instance.new("Highlight");highlight.Name="AttackWarning";highlight.Adornee=model
	highlight.FillColor=Color3.fromRGB(255,196,94);highlight.OutlineColor=highlight.FillColor
	highlight.FillTransparency=0.5;highlight.DepthMode=Enum.HighlightDepthMode.Occluded;highlight.Enabled=false;highlight.Parent=model
	B.Highlight=highlight;B.Connections={};B.NextPath=0;B.PathBusy=false
	resetAttempt()
	table.insert(B.Connections,h.Died:Connect(function() if B.Model==model then die() end end))
	table.insert(B.Connections,h.HealthChanged:Connect(function(health)
		if B.Model~=model or B.Dead or B.Resetting or B.State=="Returning" then return end
		local phase=P.Phase(C,h.Health,h.MaxHealth,B.Phase)
		if phase~=B.Phase then
			B.Phase=phase;model:SetAttribute("BossPhase",phase);h.WalkSpeed=C.Phase2Speed
			stopMoving();cancelAttack();B.PhaseUntil=now()+C.PhaseTransitionSeconds
			B.Warning="PHASE 2 — COMMANDER ADVANCING";highlight.FillColor=Color3.fromRGB(255,151,140)
			highlight.Enabled=true;setState("Repositioning",B.PhaseUntil)
		end
	end))
end
local function removeBoss()
	clearConnections()
	if B.Model then B.Model:Destroy() end
	B.Model=nil;B.Root=nil;B.Humanoid=nil;B.Target=nil;B.Contributions={};B.Rejected={}
	B.Engaged=false;B.Dead=false;setState("Idle")
end
local function rejectTarget()
	if B.Target then B.Rejected[B.Target]=now()+C.RetryTargetSeconds end
	B.Target=nil;B.TargetSince=nil;B.LastSight=nil;stopMoving();cancelAttack()
end
local function scan()
	local best,score
	for _,p in ipairs(Players:GetPlayers()) do
		local root=rootOf(p)
		if B.ValidPlayer(p) and root and inTerritory(root.Position) and (B.Rejected[p] or 0)<=now() then
			local distance=(root.Position-B.Root.Position).Magnitude
			local visible=distance<=C.DetectionRadius and sight(p)
			local known=B.Contributions[p] and now()-B.Contributions[p].LastHit<C.LoseSightSeconds
			if distance<=C.DetectionRadius and (visible or known) then
				local value=distance+(visible and 0 or 80)-(p==B.Target and 18 or 0)
				if not score or value<score then best=p;score=value end
			end
		end
	end
	if B.Target and B.ValidPlayer(B.Target) then
		local root=rootOf(B.Target)
		if inTerritory(root.Position) and now()-(B.LastSight or B.TargetSince or 0)<C.LoseSightSeconds and not best then best=B.Target end
	end
	if best~=B.Target then
		stopMoving();cancelAttack();B.Target=best;B.TargetSince=now();B.LastSight=now()
		B.ProgressPosition=B.Root.Position;B.ProgressAt=now();B.FailedSince=nil
		if best then B.Engage();setState("Detecting",now()+C.ReactionSeconds) end
	end
end
local function navigate(goal)
	local time=now()
	if B.Target and B.State=="Chasing" then
		if not B.ProgressPosition or (B.Root.Position-B.ProgressPosition).Magnitude>3 then
			B.ProgressPosition=B.Root.Position;B.ProgressAt=time
		elseif time-(B.ProgressAt or time)>C.UnreachableSeconds then rejectTarget();return end
	end
	if B.Waypoints then
		local point=B.Waypoints[B.Waypoint]
		if not point then stopPath()
		elseif (B.Root.Position-point.Position).Magnitude<3 then
			B.Waypoint+=1;B.WaypointSince=time
		elseif time-B.WaypointSince>C.WaypointTimeout then
			stopPath() -- A blocked/stalled path can retry only after the normal throttle.
		else
			B.Humanoid.Jump=point.Action==Enum.PathWaypointAction.Jump
			B.Humanoid:MoveTo(point.Position)
		end
	end
	if B.PathBusy or time<(B.NextPath or 0) then return end
	if B.PathGoal and (B.PathGoal-goal).Magnitude<8 and B.Waypoints then return end
	stopPath();B.PathBusy=true;B.NextPath=time+C.PathInterval
	local job={};B.PathJob=job
	local version=B.PathVersion;local model=B.Model;local start=B.Root.Position;local target=B.Target
	task.spawn(function()
		local path=Paths:CreatePath({AgentRadius=2,AgentHeight=5,AgentCanJump=true,WaypointSpacing=4})
		local ok=pcall(function() path:ComputeAsync(start,goal) end)
		-- ComputeAsync yields. Never attach an old result after target/reset/death/respawn.
		if B.PathJob==job then B.PathBusy=false end
		if B.Model~=model or version~=B.PathVersion then path:Destroy();return end
		local points=ok and path.Status==Enum.PathStatus.Success and path:GetWaypoints()
		if points then
			for _,p in ipairs(points) do if not inTerritory(p.Position,C.TerritoryRadius) then points=nil;break end end
		end
		if not points or #points<2 then
			path:Destroy()
			B.FailedSince=B.FailedSince or now()
			if target and now()-B.FailedSince>=C.UnreachableSeconds then rejectTarget();B.FailedSince=nil end
			return
		end
		B.FailedSince=nil;B.Path=path;B.PathGoal=goal;B.Waypoints=points;B.Waypoint=2;B.WaypointSince=now()
		B.Blocked=path.Blocked:Connect(function(index) if index>=B.Waypoint then stopPath() end end)
	end)
end
local function tracer(origin,finish)
	local distance=(finish-origin).Magnitude;if distance<0.01 then return end
	local p=Instance.new("Part");p.Name="CommanderTracer";p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
	p.Material=Enum.Material.Neon;p.Color=Color3.fromRGB(255,196,94);p.Size=Vector3.new(0.07,0.07,distance)
	p.CFrame=CFrame.lookAt(origin,finish)*CFrame.new(0,0,-distance/2);p.Parent=B.Effects;Debris:AddItem(p,0.1)
end
local function fireShot(attack)
	if not B.Target or not B.ValidPlayer(B.Target) or not sight(B.Target) then return end
	local origin=B.Muzzle.WorldPosition
	local delta=attack.Aim-origin;if delta.Magnitude<0.1 then return end
	local angle=math.rad(attack.Volley and C.VolleySpreadDegrees or C.SpreadDegrees)
	local aim=CFrame.lookAt(origin,attack.Aim)*CFrame.Angles(rng:NextNumber(-angle,angle),rng:NextNumber(-angle,angle),0)
	local direction=aim.LookVector*C.WeaponRange
	local rp=RaycastParams.new();rp.FilterDescendantsInstances={B.Model,B.Effects};rp.RespectCanCollide=true
	local hit=workspace:Raycast(origin,direction,rp)
	tracer(origin,hit and hit.Position or origin+direction)
	if not hit then return end
	local character=hit.Instance:FindFirstAncestorOfClass("Model")
	local player=character and Players:GetPlayerFromCharacter(character)
	if player and B.ValidPlayer(player) then
		local root,h=rootOf(player)
		if root and inTerritory(root.Position) then h:TakeDamage(C.Damage) end
	end
end
local function beginAttack()
	local root=rootOf(B.Target);if not root then return end
	local volley=B.Phase==2 and now()>=B.NextVolley and B.Ammo>=C.VolleyShots
	if volley then B.NextVolley=now()+C.VolleyCooldown end
	stopMoving();B.Humanoid.AutoRotate=false
	local look=Vector3.new(root.Position.X,B.Root.Position.Y,root.Position.Z)
	if (look-B.Root.Position).Magnitude>0.1 then B.Root.CFrame=CFrame.lookAt(B.Root.Position,look) end
	B.Attack={Aim=root.Position,Volley=volley,Remaining=volley and C.VolleyShots or C.BurstShots,
		NextShot=now()+(volley and C.VolleyWarning or C.AimSeconds)}
	B.Warning=volley and "MARKED VOLLEY — MOVE OR TAKE COVER" or "HEAVY RIFLE AIMING — TAKE COVER"
	B.Highlight.Enabled=true;setState("Attacking")
end
local function returnHome()
	stopMoving();cancelAttack();B.Target=nil;B.Humanoid.AutoRotate=true
	B.Model:SetAttribute("BossDamageable",false);B.ReturnSince=now();setState("Returning")
end
function B.Step()
	local time=now()
	if B.Service.Phase~="Active" or time>=B.Service.Deadline then
		if B.Model then removeBoss();publish() end
		return
	end
	if not B.Model then if time>=(B.NextSpawn or 0) then spawnBoss() end;return end
	if not B.Model.Parent or B.Root.Position.Y<B.Home.Y-35 then
		removeBoss();B.NextSpawn=time+C.RespawnSeconds;publish();return
	end
	if B.Dead then
		if time>=B.NextSpawn then removeBoss();spawnBoss() end
		return
	end
	if B.Humanoid.Health<=0 then die();return end
	if B.State=="Returning" then
		if (B.Root.Position-B.Home).Magnitude<4 then stopMoving();resetAttempt()
		elseif time-B.ReturnSince>C.ReturnTimeout and safeHome() then
			B.Model:PivotTo(CFrame.new(B.Home));B.Root.AssemblyLinearVelocity=Vector3.zero;stopMoving();resetAttempt()
		else navigate(B.Home) end
		return
	end
	if not inTerritory(B.Root.Position) then returnHome();return end
	if time<(B.PhaseUntil or 0) then return end
	if B.PhaseUntil and B.PhaseUntil>0 then B.PhaseUntil=0;cancelAttack();B.NextAttack=time+C.ReactionSeconds;setState("Idle") end
	-- Reload is independent of target switches, so an empty magazine never fires.
	if B.Ammo<=0 then
		if not B.ReloadUntil then B.ReloadUntil=time+C.ReloadSeconds;stopMoving();cancelAttack() end
		if time<B.ReloadUntil then B.Warning="RELOADING — PUSH OR HEAL";setState("Reloading",B.ReloadUntil);return end
		B.Ammo=C.MagazineSize;B.ReloadUntil=nil;B.NextAttack=time+C.ReactionSeconds;B.Warning="";setState("Idle")
	end
	if time>=(B.NextScan or 0) then B.NextScan=time+C.ScanSeconds;scan() end
	if B.Target then
		local root=rootOf(B.Target)
		if not B.ValidPlayer(B.Target) or not root or not inTerritory(root.Position) then rejectTarget() end
	end
	if not B.Target then
		if B.Engaged and time-(B.LastCombat or time)>C.DisengageSeconds then returnHome()
		else setState("Idle") end
		return
	end
	local visible=sight(B.Target)
	if visible then B.LastSight=time;B.LastCombat=time end
	if time-(B.LastSight or time)>C.LoseSightSeconds then rejectTarget();return end
	if B.State=="Detecting" and time<(B.Until or 0) then return end
	if B.State=="Repositioning" then
		if time<(B.Until or 0) then navigate(B.RepositionGoal);return end
		stopMoving();setState("Idle")
	end
	if B.Attack then
		local a=B.Attack
		if not visible then cancelAttack();B.NextAttack=time+C.BurstPause;B.Humanoid.AutoRotate=true;setState("Chasing")
		elseif time>=a.NextShot then
			B.Warning=a.Volley and "MARKED VOLLEY — KEEP MOVING" or "RIFLE BURST"
			fireShot(a);B.Ammo-=1;a.Remaining-=1;a.NextShot=time+C.ShotInterval
			-- Normal bursts adjust to the last observed position for the NEXT round,
			-- leaving a full shot interval to dodge. The marked volley stays locked.
			if not a.Volley and a.Remaining>0 and B.Ammo>0 then
				local observed=rootOf(B.Target)
				if observed then
					a.Aim=observed.Position
					B.Warning="RIFLE TRACKING — BREAK SIGHT"
					local look=Vector3.new(a.Aim.X,B.Root.Position.Y,a.Aim.Z)
					if (look-B.Root.Position).Magnitude>0.1 then B.Root.CFrame=CFrame.lookAt(B.Root.Position,look) end
				end
			end
			if a.Remaining<=0 or B.Ammo<=0 then
				cancelAttack();B.Humanoid.AutoRotate=true
				B.NextAttack=time+(B.Phase==2 and C.Phase2Pause or C.BurstPause)
				if B.Ammo<=0 then stopMoving();B.ReloadUntil=time+C.ReloadSeconds;B.Warning="RELOADING — PUSH OR HEAL";setState("Reloading",B.ReloadUntil)
				else
					local side=B.Root.CFrame.RightVector*(rng:NextNumber()<0.5 and -1 or 1)
					local goal=B.Root.Position+side*C.RepositionDistance
					B.RepositionGoal=inTerritory(goal,C.TerritoryRadius-4) and goal or B.Home
					setState("Repositioning",time+C.RepositionSeconds)
				end
			end
		end
		return
	end
	local root=rootOf(B.Target)
	if visible and time>=B.NextAttack then beginAttack()
	elseif not visible or (root.Position-B.Root.Position).Magnitude>C.PreferredRange then
		B.Humanoid.AutoRotate=true;setState("Chasing");navigate(root.Position)
	end
end
local function buildArena(map)
	local folder=Instance.new("Folder");folder.Name="BossEncounter";folder.Parent=map;B.Folder=folder
	B.Effects=Instance.new("Folder");B.Effects.Name="Effects";B.Effects.Parent=folder
	local marker=map:FindFirstChild("BossSpawn")
	B.Home=(marker and marker:IsA("BasePart") and marker.Position or C.SpawnPosition)+Vector3.new(0,3,0)
	-- Four low barricades provide cover in the otherwise open courts. Runtime only.
	for i,offset in ipairs(C.CoverEnabled and C.CoverOffsets or {}) do
		local rp=RaycastParams.new();rp.FilterDescendantsInstances={folder};rp.RespectCanCollide=true
		local hit=workspace:Raycast(B.Home+offset+Vector3.new(0,8,0),Vector3.new(0,-24,0),rp)
		if hit then
			local p=Instance.new("Part");p.Name="CommanderCover"..i;p.Anchored=true
			p.Size=C.CoverSize;p.Position=hit.Position+Vector3.new(0,C.CoverSize.Y/2,0)
			p.Material=Enum.Material.Concrete;p.Color=Color3.fromRGB(99,104,88);p.Parent=folder
		end
	end
end
function B.Init(service)
	if B.Initialized or not C.Enabled then return end
	B.Initialized=true;B.Service=service;B.Viewers={};B.Connections={};B.NextSpawn=0
	local existing=workspace.ScavengerMap:FindFirstChild("BossEncounter")
	assert(not existing,"BossEncounter already exists; refusing duplicate manager")
	B.Remote=RS.Scavenger:FindFirstChild("BossUpdate") or Instance.new("RemoteEvent")
	B.Remote.Name="BossUpdate";B.Remote.Parent=RS.Scavenger
	buildArena(workspace.ScavengerMap)
	B.Removing=Players.PlayerRemoving:Connect(function(p)
		B.Contributions[p]=nil;B.Viewers[p]=nil;if B.Rejected then B.Rejected[p]=nil end
		if B.Target==p then rejectTarget() end
	end)
	game:BindToClose(function() B.Stopped=true;removeBoss();B.Removing:Disconnect() end)
	task.spawn(function()
		while not B.Stopped do
			local ok,err=xpcall(function()
				B.Step()
				if B.Model and not B.Dead then
					local moving=B.Root.AssemblyLinearVelocity.Magnitude>1
					Rig.Pose(B.Joints,now(),moving,B.Attack~=nil,B.State=="Reloading")
				end
				if now()>=(B.NextPublish or 0) then B.NextPublish=now()+0.3;publish() end
			end,debug.traceback)
			if not ok then
				warn("Commander encounter recovered from error: "..tostring(err));removeBoss();B.NextSpawn=now()+C.RespawnSeconds
			end
			task.wait(C.TickSeconds)
		end
	end)
end
return B
