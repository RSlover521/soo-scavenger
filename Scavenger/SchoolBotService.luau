local Players=game:GetService("Players")
local Paths=game:GetService("PathfindingService")
local C=require(script.Parent.SchoolBotConfig)
local P=require(script.Parent.SchoolBotPolicy)
local W=require(script.Parent.SchoolBotWorld)
local Rig=require(script.Parent.SchoolBotRig)
local Bots={};Bots.__index=Bots
local function home(r)return r.Area.Home+Vector3.new(0,3,0)end
function Bots.New(service,config,world,rig,paths,players,clock,rng)
	return setmetatable({Service=service,Config=config or C,World=world or W,Rig=rig or Rig,Paths=paths or Paths,
		Players=players or Players,Clock=clock or function()return workspace:GetServerTimeNow()end,Rng=rng or Random.new(),
		Records={},ByHumanoid={},Retry={},Spawns={},Connections={},PlayerConnections={},NextSpawn=0,NextPath=0,Running=true,Cursor=0,
		Stats={Spawned=0,Removed=0,PathRequests=0,PathFailures=0,Attacks=0,PeakConcurrentPaths=0}},Bots)
end
function Bots:StopPath(r)
	r.Version+=1
	if r.Blocked then r.Blocked:Disconnect();r.Blocked=nil end
	if r.Path then r.Path:Destroy();r.Path=nil end
	r.Points=nil
	if not r.Removed and r.Root.Parent then r.Humanoid:MoveTo(r.Root.Position) end
end
function Bots:SetState(r,state)
	if r.State==state then return end
	self:StopPath(r);r.Attack=nil;r.State=state;r.Model:SetAttribute("SchoolBotState",state)
	r.Humanoid.WalkSpeed=state=="CHASE" and self.Config.ChaseSpeed or self.Config.PatrolSpeed
end
function Bots:Remove(r)
	if r.Removed then return end
	r.Removed=true;r.Attack=nil;r.Target=nil;self:StopPath(r)
	r.Model:SetAttribute("SchoolBotDamageable",false);self.ByHumanoid[r.Humanoid]=nil
	if r.Job then
		if r.Job.Thread and r.Job.Thread~=coroutine.running() then task.cancel(r.Job.Thread) end
		r.Job.Path:Destroy();if self.Busy==r.Job then self.Busy=nil end;r.Job=nil
	end
	for _,connection in ipairs(r.Connections) do connection:Disconnect() end
	local players={};for player in pairs(r.PassThrough) do table.insert(players,player) end
	for _,player in ipairs(players) do self.World.Unbind(r,player) end
	self.Records[r.Index]=nil;self.Retry[r.Index]=self.Clock()+self.Config.RespawnSeconds
	self.Stats.Removed+=1;r.Model:Destroy()
end
function Bots:Idle(r)
	self:SetState(r,"IDLE");r.Target=nil;r.TargetCharacter=nil
	r.Until=self.Clock()+self.Rng:NextNumber(self.Config.PauseMin,self.Config.PauseMax)
	r.NextScan=self.Clock()+self.Config.ScanSeconds
end
function Bots:Return(r)
	if r.State=="RETURN" then return end
	self:SetState(r,"RETURN");r.Target=nil;r.TargetCharacter=nil;r.ReturnSince=self.Clock();r.NextMove=0
end
function Bots:Failure(r)
	self.Stats.PathFailures+=1;r.Failures+=1;self:StopPath(r)
	if r.Failures>=self.Config.MaxFailures then self:Remove(r);return end
	r.NextMove=self.Clock()+self.Config.RetrySeconds*r.Failures
	if r.Target then self:Return(r);r.NextMove=self.Clock()+self.Config.RetrySeconds*r.Failures end
end
function Bots:Spawn(index)
	local c=self.Config;local area=c.Areas[index]
	if (self.Spawns[index] or 0)>=c.MaxSpawnsPerSlotPerRound then return nil end
	self.Retry[index]=self.Clock()+c.RespawnSeconds
	local at=self.World.Stand(area,area.Home+Vector3.new(0,3,0),self.Exclusions,c,self.Folder,nil,true)
	if not at then return nil end
	for _,other in pairs(self.Records) do if (other.Root.Position-at).Magnitude<8 then return nil end end
	local model,h,root,collider,joints=self.Rig.Create(at,index,c.Health)
	local r={Index=index,Area=area,Model=model,Humanoid=h,Root=root,Collider=collider,Joints=joints,
		Connections={},PassThrough={},Version=0,Failures=0,State="IDLE",Until=self.Clock()+c.SpawnGrace,
		GraceUntil=self.Clock()+c.SpawnGrace,NextPath=0,NextMove=0,NextScan=self.Clock()+c.SpawnGrace,NextAttack=0}
	model:SetAttribute("SOOSchoolBot",true);h:SetAttribute("SOOSchoolBot",true)
	model:SetAttribute("SchoolBotArea",area.Id);model:SetAttribute("SchoolBotState","IDLE")
	model:SetAttribute("SchoolBotDamageable",true)
	model.Parent=self.Folder;root:SetNetworkOwner(nil);h.WalkSpeed=c.PatrolSpeed
	self.Records[index]=r;self.ByHumanoid[h]=r;self.Spawns[index]=(self.Spawns[index] or 0)+1;self.Stats.Spawned+=1
	for _,player in ipairs(self.Players:GetPlayers()) do if player.Character then self.World.Bind(r,player,player.Character) end end
	table.insert(r.Connections,model.Destroying:Connect(function()self:Remove(r)end))
	table.insert(r.Connections,h.Died:Connect(function()self:Remove(r)end))
	return r
end
function Bots:ValidTarget(r,player)
	local root,h=P.Eligible(player,self.Service,self.Clock())
	if not root or not P.InPursuit(r.Area,root.Position,self.Config.PursuitDistance) or
		(root.Position-r.Root.Position).Magnitude>self.Config.PursuitDistance or
		not P.SafeSegment(root.Position,root.Position,self.Exclusions) then return nil end
	return root,h
end
function Bots:Scan(r)
	local c=self.Config;local best,bestDistance
	for _,player in ipairs(self.Players:GetPlayers()) do
		local root=self:ValidTarget(r,player)
		if root then
			local distance=(root.Position-r.Root.Position).Magnitude
			if distance<=c.DetectionRadius and (not bestDistance or distance<bestDistance) and self.World.Sight(r,player.Character,root) then
				best=player;bestDistance=distance
			end
		end
	end
	if best then
		r.Target=best;r.TargetCharacter=best.Character;r.Acquired=self.Clock();r.LastSight=self.Clock()
		self:SetState(r,"ALERT");r.Until=self.Clock()+c.AlertSeconds
	end
end
function Bots:Plan(r,goal,pursuit)
	local time=self.Clock();local c=self.Config
	if r.Job or self.Busy or time<r.NextPath or time<self.NextPath or time<r.NextMove then return false end
	if r.Points and r.PathGoal and (r.PathGoal-goal).Magnitude<4 then return false end
	self:StopPath(r);r.NextPath=time+c.PathInterval;self.NextPath=time+c.GlobalPathInterval
	local path=self.Paths:CreatePath({AgentRadius=c.AgentRadius,AgentHeight=c.AgentHeight,AgentCanJump=false,AgentCanClimb=false,WaypointSpacing=4})
	local job={Path=path,Version=r.Version,Started=time};r.Job=job;self.Busy=job
	self.Stats.PathRequests+=1;self.Stats.PeakConcurrentPaths=1
	local start=r.Root.Position;r.PathGoal=goal
	job.Thread=task.spawn(function()
		local ok=pcall(function()path:ComputeAsync(start,goal)end)
		if self.Busy==job then self.Busy=nil end;if r.Job==job then r.Job=nil end
		if not self.Running or r.Removed or r.Version~=job.Version or not r.Model.Parent then path:Destroy();return end
		local points=ok and path.Status==Enum.PathStatus.Success and path:GetWaypoints()
		points=points and self.World.PathPoints(r.Area,points,c,self.Folder)
		if not P.SafePath(r.Area,start,points,self.Exclusions,c.MaxWaypoints,pursuit and c.PursuitDistance) then
			path:Destroy();self:Failure(r);return
		end
		r.Path=path;r.Points=points;r.Waypoint=2;r.WaypointSince=self.Clock();r.ProgressAt=self.Clock();r.ProgressPosition=r.Root.Position
		r.Blocked=path.Blocked:Connect(function(index)if not r.Removed and index>=r.Waypoint then self:Failure(r) end end)
	end)
	return true
end
function Bots:Follow(r)
	if not r.Points then return false end
	local point=r.Points[r.Waypoint];local time=self.Clock();local c=self.Config
	if not point then r.Failures=0;self:StopPath(r);return true end
	local tolerance=r.Waypoint==#r.Points and 1.25 or 2
	if (r.Root.Position-point.Position).Magnitude<tolerance then
		r.Waypoint+=1;r.WaypointSince=time;r.ProgressAt=time;r.ProgressPosition=r.Root.Position
	elseif time-r.WaypointSince>c.WaypointTimeout or time-r.ProgressAt>c.StuckSeconds then self:Failure(r)
	else
		if (r.Root.Position-r.ProgressPosition).Magnitude>0.7 then r.ProgressPosition=r.Root.Position;r.ProgressAt=time end
		r.Humanoid:MoveTo(point.Position)
	end
	return false
end
function Bots:PatrolGoal(r)
	for _=1,4 do
		local radius=r.Area.Radius
		local goal=home(r)+Vector3.new(self.Rng:NextNumber(-radius,radius),0,self.Rng:NextNumber(-radius,radius))
		if (goal-r.Root.Position).Magnitude>=4 then
			local at=self.World.Stand(r.Area,goal,self.Exclusions,self.Config,self.Folder)
			if at then return at end
		end
	end
	return nil
end
function Bots:BeginAttack(r,humanoid)
	local time=self.Clock()
	if r.Attack or time<r.NextAttack then return false end
	self:SetState(r,"ATTACK")
	r.NextAttack=time+self.Config.AttackCooldown
	r.Attack={Due=time+self.Config.AttackWindup,Player=r.Target,Character=r.Target.Character,Humanoid=humanoid}
	return true
end
function Bots:ResolveAttack(r)
	local swing=r.Attack
	if not swing or self.Clock()<swing.Due then return end
	-- Consume before TakeDamage: synchronous health/death listeners cannot replay a swing.
	r.Attack=nil
	local root,h=self:ValidTarget(r,swing.Player)
	if r.Target==swing.Player and swing.Player.Character==swing.Character and h==swing.Humanoid and root and
		(r.Root.Position-root.Position).Magnitude<=self.Config.AttackRange and self.World.Sight(r,swing.Character,root) then
		h:TakeDamage(self.Config.Damage);self.Stats.Attacks+=1
	end
	self:SetState(r,"CHASE")
end
function Bots:Update(r)
	local c=self.Config;local time=self.Clock()
	if not r.Model.Parent or r.Humanoid.Health<=0 or not P.InPursuit(r.Area,r.Root.Position,c.PursuitDistance) or
		not P.SafeSegment(r.Root.Position,r.Root.Position,self.Exclusions) then self:Remove(r);return end
	if r.Job and time-r.Job.Started>c.PathTimeout and r.Version==r.Job.Version then self:Failure(r);return end
	if r.Target then
		local root,h=self:ValidTarget(r,r.Target)
		if not root or r.Target.Character~=r.TargetCharacter or time-r.Acquired>c.MaxChaseSeconds then self:Return(r)
		else
			local sight=self.World.Sight(r,r.Target.Character,root)
			if sight then r.LastSight=time end
			if time-r.LastSight>c.LoseSightSeconds then self:Return(r)
			elseif r.State=="ALERT" then if time>=r.Until then self:SetState(r,"CHASE") end
			elseif r.State=="ATTACK" then self:ResolveAttack(r)
			elseif r.State=="CHASE" then
				if (root.Position-r.Root.Position).Magnitude<=c.AttackRange and sight then
					self:StopPath(r);self:BeginAttack(r,h)
				else
					self:Follow(r)
					if not r.Removed and r.State=="CHASE" and not r.Job and not self.Busy and time>=r.NextPath and time>=self.NextPath and time>=r.NextMove then
						local delta=r.Root.Position-root.Position
						local desired=root.Position+delta*(c.AttackRange*0.6/delta.Magnitude)
						local goal=self.World.Stand(r.Area,desired,self.Exclusions,c,self.Folder,c.PursuitDistance,false,r.Target.Character)
						if goal then self:Plan(r,goal,true) else self:Return(r) end
					end
				end
			end
		end
	elseif r.State=="RETURN" then
		if (r.Root.Position-home(r)).Magnitude<2 then r.Failures=0;self:Idle(r)
		elseif time-r.ReturnSince>c.ReturnTimeout then self:Remove(r)
		else self:Follow(r);if not r.Removed then self:Plan(r,home(r),true) end end
	else
		if time>=r.GraceUntil and time>=r.NextScan then r.NextScan=time+c.ScanSeconds;self:Scan(r) end
		if not r.Target then
			if r.State=="PATROL" then if self:Follow(r) then self:Idle(r) elseif not r.Points and not r.Job and time>=r.NextMove then self:Idle(r) end
			elseif time>=r.Until then
				local goal=self:PatrolGoal(r)
				if goal then self:SetState(r,"PATROL");if not self:Plan(r,goal,false) then self:Idle(r) end
				else r.Until=time+c.RetrySeconds end
			end
		end
	end
	if not r.Removed then self.Rig.Pose(r.Joints,time,r.Points~=nil,r.State=="ATTACK" or r.State=="ALERT") end
end
function Bots:Clear()
	local records={};for _,r in pairs(self.Records) do table.insert(records,r) end
	for _,r in ipairs(records) do self:Remove(r) end
end
function Bots:Step()
	if not self.Running then return end
	local service=self.Service;local time=self.Clock();local c=self.Config
	if not c.Enabled or service.Phase~="Active" or time>=service.Deadline then self:Clear();self.ActiveRound=nil;return end
	if self.ActiveRound~=service.RoundId then
		self:Clear();self.ActiveRound=service.RoundId;self.RoundReady=time+c.RoundGrace;self.Retry={};self.Spawns={};self.NextSpawn=self.RoundReady
	end
	local count=P.Count(c)
	-- Rotate priority so one blocked or busy bot cannot monopolize the global solver.
	self.Cursor=self.Cursor%math.max(count,1)+1
	for n=0,count-1 do local index=(self.Cursor+n-1)%count+1;local r=self.Records[index];if r then self:Update(r) end end
	for index,r in pairs(self.Records) do if index>count then self:Remove(r) end end
	if time<self.NextSpawn then return end
	for index=1,count do
		if not self.Records[index] and (self.Spawns[index] or 0)<c.MaxSpawnsPerSlotPerRound and time>=(self.Retry[index] or 0) then
			self.NextSpawn=time+c.SpawnInterval;self:Spawn(index);break
		end
	end
end
function Bots:DamageBot(player,humanoid,damage)
	local r=self.ByHumanoid[humanoid]
	if not self.Running or not r or r.Removed or not r.Model.Parent or humanoid.Health<=0 or not r.Model:GetAttribute("SchoolBotDamageable") or
		self.Service.Phase~="Active" or self.Clock()>=self.Service.Deadline or not P.Eligible(player,self.Service,self.Clock()) or
		type(damage)~="number" or damage~=damage or damage<=0 or damage==math.huge then return false end
	if r.Model:FindFirstChildOfClass("ForceField") then return false end
	humanoid:TakeDamage(damage)
	if humanoid.Health<=0 then self.Service.BotDefeated(player,humanoid,"Regular") end
	return true
end
-- Only called after existing server weapon argument, ammo, shot and hit validation.
function Bots.ApplyPlayerDamage(player,humanoid,damage)
	return Bots.Instance and Bots.Instance:DamageBot(player,humanoid,damage) or false
end
function Bots:Destroy()
	if not self.Running then return end
	self.Running=false;self:Clear()
	for _,connection in ipairs(self.Connections) do connection:Disconnect() end
	for _,connections in pairs(self.PlayerConnections) do for _,connection in ipairs(connections) do connection:Disconnect() end end
	self.Connections={};self.PlayerConnections={}
	if self.Thread and self.Thread~=coroutine.running() then task.cancel(self.Thread) end
	if self.Folder then self.Folder:Destroy() end
end
function Bots.Init(service)
	if Bots.Instance and Bots.Instance.Running then return Bots.Instance end
	local self=Bots.New(service);Bots.Instance=self;self.World.Setup()
	assert(not workspace.ScavengerMap:FindFirstChild("SchoolBots"),"SchoolBots already exists")
	self.Folder=Instance.new("Folder");self.Folder.Name="SchoolBots";self.Folder.Parent=workspace.ScavengerMap
	self.Exclusions=self.World.Exclusions(workspace.ScavengerMap,self.Config,require(script.Parent.DeploymentConfig),require(game.ReplicatedStorage.Scavenger.Config))
	local function added(player)
		self.PlayerConnections[player]={player.CharacterAdded:Connect(function(character)
			for _,r in pairs(self.Records) do self.World.Bind(r,player,character) end
		end)}
	end
	for _,player in ipairs(Players:GetPlayers()) do added(player) end
	table.insert(self.Connections,Players.PlayerAdded:Connect(added))
	table.insert(self.Connections,Players.PlayerRemoving:Connect(function(player)
		for _,r in pairs(self.Records) do self.World.Unbind(r,player);if r.Target==player then self:Return(r) end end
		for _,connection in ipairs(self.PlayerConnections[player] or {}) do connection:Disconnect() end
		self.PlayerConnections[player]=nil
	end))
	table.insert(self.Connections,script.Destroying:Connect(function()self:Destroy()end))
	table.insert(self.Connections,self.Folder.Destroying:Connect(function()self:Destroy()end))
	game:BindToClose(function()self:Destroy()end)
	self.Thread=task.spawn(function()
		while self.Running do self:Step();task.wait(self.Config.TickSeconds) end
	end)
	return self
end
return Bots
