-- Engine adapter for the existing map. No spawn state/occupancy is replicated.
local SS=game:GetService("ServerStorage")
local Paths=game:GetService("PathfindingService")
local W={}
function W.HideStarts(map)
	-- Migrate old places too. Saved places store these legacy parts in ServerStorage.
	local folder=map:FindFirstChild("Spawns")
	if folder then for _,part in ipairs(folder:GetChildren()) do part.Parent=SS end end
end
function W.HideExits(map)
	for _,zone in ipairs(map.Extractions:GetChildren()) do
		for _,part in ipairs(zone:GetDescendants()) do
			if part:IsA("BasePart") then part.Transparency=1;part.CanCollide=false end
			if part:IsA("ProximityPrompt") or part:IsA("BillboardGui") or part:IsA("Light") or part:IsA("ParticleEmitter") or part:IsA("Beam") then part.Enabled=false end
		end
	end
end
function W.Exits(map,definitions)
	local result={};local ids={};local zones={}
	for _,def in ipairs(definitions) do
		if type(def.Id)~="string" then continue end
		local zone=map.Extractions:FindFirstChild(def.Id) or (def.LegacyName and map.Extractions:FindFirstChild(def.LegacyName))
		if type(def.Id)=="string" and def.Enabled~=false and not ids[def.Id] and zone and not zones[zone] and zone:GetAttribute("Disabled")~=true and zone:FindFirstChild("Pad") and zone:FindFirstChild("Beacon") then
			ids[def.Id]=true;zones[zone]=true
			local exit=table.clone(def);exit.Zone=zone;exit.Position=zone.Pad.Position;table.insert(result,exit)
		end
	end
	return result
end
function W.Spawn(def,map,settings,containers)
	if def.Enabled==false or type(def.Id)~="string" or type(def.Region)~="string" then return nil end
	local spawn=table.clone(def)
	local legacy=def.LegacyName and (SS:FindFirstChild(def.LegacyName) or map.Spawns:FindFirstChild(def.LegacyName))
	if legacy and not legacy:IsA("BasePart") then return nil end
	spawn.CFrame=legacy and legacy.CFrame or CFrame.new(def.Position)*CFrame.Angles(0,math.rad(def.Yaw or 0),0)
	spawn.Position=spawn.CFrame.Position
	local rp=RaycastParams.new();rp.RespectCanCollide=true
	local floor=workspace:Raycast(spawn.Position+Vector3.new(0,2,0),Vector3.new(0,-4,0),rp)
	if not floor or floor.Normal.Y<0.7 then return nil end
	for _,offset in ipairs({Vector3.new(-2,0,-2),Vector3.new(-2,0,2),Vector3.new(2,0,-2),Vector3.new(2,0,2)}) do
		local support=workspace:Raycast(spawn.Position+offset+Vector3.new(0,2,0),Vector3.new(0,-4,0),rp)
		if not support or support.Normal.Y<0.7 or math.abs(support.Position.Y-floor.Position.Y)>0.5 then return nil end
	end
	local overlap=OverlapParams.new();overlap.RespectCanCollide=true
	local body=CFrame.new(spawn.Position+Vector3.new(0,3.1,0))
	-- The school has merged meshes whose bounds enclose otherwise clear courts
	-- and rooms. Test collision geometry, as death-drop placement already does.
	local probe=Instance.new("Part");probe.Name="SpawnClearanceProbe"
	probe.Size=Vector3.new(4,5,4);probe.CFrame=body;probe.Transparency=1
	probe.Anchored=true;probe.CanCollide=false;probe.CanTouch=false;probe.CanQuery=false
	overlap.FilterType=Enum.RaycastFilterType.Exclude;overlap.FilterDescendantsInstances={probe};overlap.MaxParts=1
	probe.Parent=workspace
	local ok,blocked=pcall(function()return #workspace:GetPartsInPart(probe,overlap)>0 end)
	probe:Destroy()
	if not ok or blocked then return nil end
	if spawn.Interior then
		local modelsById={}
		for _,model in ipairs(map.Containers:GetChildren()) do
			modelsById[model:GetAttribute("ContainerId") or model.Name]=model
		end
		for _,container in ipairs(containers) do
			local model=modelsById[container.Id];local base=model and model:FindFirstChild("Base")
			if ((base and base.Position or container.Position)-spawn.Position).Magnitude<settings.InteriorLootMinDistance then return nil end
		end
		if not def.EscapePosition then return nil end
		local path=Paths:CreatePath({AgentRadius=2,AgentHeight=5,AgentCanJump=true})
		local ok=pcall(function()path:ComputeAsync(spawn.Position+Vector3.new(0,3,0),def.EscapePosition)end)
		local accessible=ok and path.Status==Enum.PathStatus.Success;path:Destroy()
		if not accessible then return nil end
	end
	return spawn
end
return W
