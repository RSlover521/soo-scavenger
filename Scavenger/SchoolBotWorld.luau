local Players=game:GetService("Players")
local Physics=game:GetService("PhysicsService")
local Storage=game:GetService("ServerStorage")
local P=require(script.Parent.SchoolBotPolicy)
local W={}
function W.Setup()
	if not Physics:IsCollisionGroupRegistered("SOOSchoolBots") then Physics:RegisterCollisionGroup("SOOSchoolBots") end
	Physics:CollisionGroupSetCollidable("SOOSchoolBots","SOOSchoolBots",false)
end
function W.Exclusions(map,config,deploy,gameConfig)
	local result={}
	local function add(position,radius) table.insert(result,{Position=position+Vector3.new(0,3,0),Radius=radius}) end
	for _,def in ipairs(deploy.Spawns) do
		local legacy=def.LegacyName and (Storage:FindFirstChild(def.LegacyName) or (map:FindFirstChild("Spawns") and map.Spawns:FindFirstChild(def.LegacyName)))
		add(legacy and legacy:IsA("BasePart") and legacy.Position or def.Position,config.SpawnClearance)
	end
	for _,zone in ipairs(map.Extractions:GetChildren()) do
		local pad=zone:FindFirstChild("Pad");if pad then add(pad.Position,config.ExtractionClearance) end
	end
	for _,container in ipairs(map.Containers:GetChildren()) do
		local base=container:FindFirstChild("Base");if base then add(base.Position,config.ChestClearance) end
	end
	for _,part in ipairs(workspace:GetDescendants()) do if part:IsA("SpawnLocation") then add(part.Position,config.SpawnClearance) end end
	local trader=map:FindFirstChild("Trader");if trader and trader:IsA("BasePart") then add(trader.Position,config.ChestClearance) end
	local boss=map:FindFirstChild("BossSpawn")
	add(boss and boss:IsA("BasePart") and boss.Position or gameConfig.Boss.SpawnPosition,gameConfig.Boss.TerritoryRadius+5)
	return result
end
function W.ClearOfPlayers(position,distance)
	for _,player in ipairs(Players:GetPlayers()) do
		local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root and (root.Position-position).Magnitude<distance then return false end
	end
	return true
end
function W.Stand(area,position,exclusions,config,folder,pursuit,spawn,ignore)
	local function inside(point)return pursuit and P.InPursuit(area,point,pursuit) or (not pursuit and P.InArea(area,point)) end
	if not inside(position) or not P.SafeSegment(position,position,exclusions) then return nil end
	local rp=RaycastParams.new();rp.RespectCanCollide=true;rp.FilterDescendantsInstances={folder,ignore}
	local ground=workspace:Raycast(position+Vector3.new(0,2,0),Vector3.new(0,-8,0),rp)
	if not ground or ground.Normal.Y<0.9 or math.abs(ground.Position.Y-(area.Home.Y))>config.GroundTolerance then return nil end
	for _,offset in ipairs({Vector3.new(-1.6,0,-1.6),Vector3.new(-1.6,0,1.6),Vector3.new(1.6,0,-1.6),Vector3.new(1.6,0,1.6)}) do
		local floor=workspace:Raycast(ground.Position+offset+Vector3.new(0,1,0),Vector3.new(0,-2,0),rp)
		if not floor or floor.Normal.Y<0.9 or math.abs(floor.Position.Y-ground.Position.Y)>0.4 then return nil end
	end
	local at=ground.Position+Vector3.new(0,3,0)
	if not inside(at) or not P.SafeSegment(at,at,exclusions) or (spawn and not W.ClearOfPlayers(at,config.PlayerClearance)) then return nil end
	-- Mesh bounding boxes enclose clear rooms in this map. Test actual collision geometry.
	local probe=Instance.new("Part");probe.Name="SchoolBotClearanceProbe";probe.Size=Vector3.new(4,5.6,4)
	probe.CFrame=CFrame.new(at);probe.Anchored=true;probe.Transparency=1
	probe.CanCollide=false;probe.CanTouch=false;probe.CanQuery=false
	local overlap=OverlapParams.new();overlap.RespectCanCollide=true;overlap.MaxParts=1
	overlap.FilterDescendantsInstances={probe,folder,ignore}
	probe.Parent=workspace
	local ok,parts=pcall(function()return workspace:GetPartsInPart(probe,overlap)end);probe:Destroy()
	if not ok or #parts>0 then return nil end
	return at
end
function W.Sight(record,character,root)
	local rp=RaycastParams.new();rp.RespectCanCollide=true;rp.FilterDescendantsInstances={record.Model,character}
	local origin=record.Root.Position+Vector3.new(0,0.5,0)
	return workspace:Raycast(origin,root.Position+Vector3.new(0,0.5,0)-origin,rp)==nil
end
function W.PathPoints(area,points,config,folder)
	if not points or #points>config.MaxWaypoints then return nil end
	local rp=RaycastParams.new();rp.RespectCanCollide=true;rp.FilterDescendantsInstances={folder}
	local result={}
	for _,point in ipairs(points) do
		if math.abs(point.Position.Y-area.Home.Y)>2.5 or point.Action==Enum.PathWaypointAction.Jump then return nil end
		local origin=Vector3.new(point.Position.X,area.Home.Y+5,point.Position.Z)
		local floor=workspace:Raycast(origin,Vector3.new(0,-8,0),rp)
		if not floor or floor.Normal.Y<0.9 or math.abs(floor.Position.Y-area.Home.Y)>config.GroundTolerance then return nil end
		table.insert(result,{Position=floor.Position+Vector3.new(0,3,0)})
	end
	return result
end
function W.Unbind(record,player)
	local binding=record.PassThrough[player];if not binding then return end
	record.PassThrough[player]=nil
	for _,connection in ipairs(binding.Connections) do connection:Disconnect() end
	binding.Folder:Destroy()
end
function W.Bind(record,player,character)
	W.Unbind(record,player)
	local folder=Instance.new("Folder");folder.Name="PlayerPassThrough";folder.Parent=record.Model
	local binding={Folder=folder,Connections={},Parts={}};record.PassThrough[player]=binding
	local function add(part)
		if not part:IsA("BasePart") or binding.Parts[part] then return end
		local constraint=Instance.new("NoCollisionConstraint");constraint.Part0=record.Collider;constraint.Part1=part;constraint.Parent=folder
		binding.Parts[part]=constraint
	end
	for _,part in ipairs(character:GetDescendants()) do add(part) end
	table.insert(binding.Connections,character.DescendantAdded:Connect(add))
	table.insert(binding.Connections,character.DescendantRemoving:Connect(function(part)
		local constraint=binding.Parts[part]
		if constraint then binding.Parts[part]=nil;constraint:Destroy() end
	end))
	table.insert(binding.Connections,character.Destroying:Connect(function()W.Unbind(record,player)end))
end
return W
