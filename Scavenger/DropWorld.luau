-- Server-only, synchronous placement adapter. Inventory and prompt handlers belong to Service.
local C=require(game:GetService("ReplicatedStorage").Scavenger.Config)
local W={}
local SIZE=Vector3.new(2.2,1.3,1.6)
local offsets={Vector3.new(0,0,0)}
for _,radius in ipairs({2.5,5}) do
	for step=0,7 do
		local angle=step*math.pi/4
		table.insert(offsets,Vector3.new(math.cos(angle)*radius,0,math.sin(angle)*radius))
	end
end
local supportOffsets={
	Vector3.new(-1.15,0,-0.85),Vector3.new(-1.15,0,0.85),
	Vector3.new(1.15,0,-0.85),Vector3.new(1.15,0,0.85),
}
local function validPosition(position)
	if typeof(position)~="Vector3" then return false end
	for _,n in ipairs({position.X,position.Y,position.Z}) do
		if n~=n or math.abs(n)==math.huge then return false end
	end
	return true
end
local function floorAt(source,offset,rayParams,overlapParams,probe)
	-- A short bounded cast cannot teleport a bag through several stories or down a void.
	local hit=workspace:Raycast(source+offset+Vector3.new(0,2,0),Vector3.new(0,-14,0),rayParams)
	if not hit or hit.Normal.Y<0.9 or hit.Position.Y>source.Y+0.5 then return nil end
	local floor=hit.Position
	-- Require support under the whole bag, rather than balancing it on a rail or ledge.
	for _,edge in ipairs(supportOffsets) do
		local support=workspace:Raycast(floor+edge+Vector3.new(0,1.5,0),Vector3.new(0,-3,0),rayParams)
		if not support or support.Normal.Y<0.9 or math.abs(support.Position.Y-floor.Y)>0.3 then return nil end
	end
	-- Use collision geometry, not mesh bounding boxes. The school's merged MeshParts
	-- can enclose entire accessible rooms/courts within otherwise empty bounds.
	probe.CFrame=CFrame.new(floor+Vector3.new(0,2.55,0))
	if #workspace:GetPartsInPart(probe,overlapParams)>0 then return nil end
	local access=floor+Vector3.new(0,2.5,0)-source
	if access.Magnitude>0.05 and workspace:Raycast(source,access,rayParams) then return nil end
	return floor+Vector3.new(0,SIZE.Y/2+0.05,0)
end
function W.Create(map,position,name,owner,character,lastPosition)
	local drops=map and map:FindFirstChild("Drops")
	if not drops then return nil end
	local excluded={drops}
	if character then table.insert(excluded,character) end
	local rayParams=RaycastParams.new()
	rayParams.FilterType=Enum.RaycastFilterType.Exclude
	rayParams.FilterDescendantsInstances=excluded
	rayParams.RespectCanCollide=true
	local overlapParams=OverlapParams.new()
	overlapParams.FilterType=Enum.RaycastFilterType.Exclude
	overlapParams.FilterDescendantsInstances=excluded
	overlapParams.RespectCanCollide=true
	overlapParams.MaxParts=1
	local sources={}
	if validPosition(position) then table.insert(sources,position) end
	if validPosition(lastPosition) then table.insert(sources,lastPosition) end
	if #sources==0 then return nil end
	-- GetPartsInPart requires its probe in this WorldRoot. It is invisible,
	-- static, non-interactive, excluded with Drops, and removed before returning.
	local probe=Instance.new("Part")
	probe.Name="DropPlacementProbe";probe.Size=Vector3.new(3,5,3);probe.Transparency=1
	probe.Anchored=true;probe.CanCollide=false;probe.CanTouch=false;probe.CanQuery=false
	probe.Parent=drops
	local placed
	local ok=pcall(function()
		for _,source in ipairs(sources) do
			for _,offset in ipairs(offsets) do
				placed=floorAt(source,offset,rayParams,overlapParams,probe)
				if placed then break end
			end
			if placed then break end
		end
	end)
	probe:Destroy()
	if not ok or not placed then return nil end
	local model=Instance.new("Model");model.Name=name
	if owner then model:SetAttribute("BossRewardOwner",owner) end
	local part=Instance.new("Part")
	part.Name="Base";part.Size=SIZE;part.Color=Color3.fromRGB(198,149,68);part.Material=Enum.Material.Fabric
	part.Anchored=true;part.CanCollide=false;part.CanTouch=false;part.Position=placed;part.Parent=model
	model.PrimaryPart=part
	local prompt=Instance.new("ProximityPrompt")
	prompt.Name="Search";prompt.ActionText=owner and "Recover loot" or "Inspect loot";prompt.ObjectText="Player Loot"
	prompt.HoldDuration=C.SearchSeconds;prompt.MaxActivationDistance=C.InteractDistance
	prompt.RequiresLineOfSight=true;prompt.Parent=part
	model.Parent=drops
	return model
end
return W
