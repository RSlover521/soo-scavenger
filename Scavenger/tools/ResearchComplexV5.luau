-- One Edit-mode bake. Load beside InteriorCollections and InteriorAssets.
-- Previous workshop furniture is retained in ServerStorage for rollback.
assert(not game:GetService("RunService"):IsRunning(), "Run in Studio Edit mode")

local Collections = require(script.Parent.InteriorCollections)
local school = workspace["School Reconstruction"]
local floor = school["Research Complex V2"]["Second Floor"]
local workshop = floor["Project workshop"]
local storage = game:GetService("ServerStorage")
local name = "V5 Materials Atlas"
local archiveName = "V5 Project Workshop Archive"
local previous = workshop:FindFirstChild(name)
local archive = storage:FindFirstChild(archiveName)
assert((previous ~= nil) == (archive ~= nil), "Workshop prototype and archive disagree")

local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Include
ray.FilterDescendantsInstances = {school["Second Floor"].Structure}
local hit = assert(workspace:Raycast(Vector3.new(-194,-104,190),Vector3.new(0,-3,0),ray), "Missing workshop slab")
local surface = workshop["Inset floor finish"]
local floorY = surface.Position.Y + surface.Size.Y/2
assert(math.abs(floorY-hit.Position.Y)<.06, "Workshop finish sits above its slab")
local wallRay = RaycastParams.new()
wallRay.FilterType = Enum.RaycastFilterType.Include
wallRay.FilterDescendantsInstances = {school["Second Floor"]["Interior walls"]}
local wall = assert(workspace:Raycast(Vector3.new(-194,floorY+5,207),Vector3.new(0,0,4),wallRay), "Missing workshop backing wall")

local origin = CFrame.new(-194,floorY,wall.Position.Z)*CFrame.Angles(0,math.pi,0)
local room = Collections.build("Research","MaterialsAtlas",origin,{name=name})
local excluded = OverlapParams.new()
excluded.FilterType = Enum.RaycastFilterType.Exclude
excluded.FilterDescendantsInstances = {workshop}
excluded.RespectCanCollide = true
local doorZones = OverlapParams.new()
doorZones.FilterType = Enum.RaycastFilterType.Include
doorZones.FilterDescendantsInstances = {room}
doorZones.RespectCanCollide = true

local probe = Instance.new("Part")
probe.Name = "Temporary clearance probe"
probe.Anchored = true
probe.CanCollide = false
probe.CanTouch = false
probe.CanQuery = false
probe.Transparency = 1
probe.Parent = workshop
local obstruction
for _, p in room:GetDescendants() do
	if not p:IsA("BasePart") then continue end
	-- The existing broad mesh bounds cover most of the building. Use collision
	-- geometry here and allow flush mounting and floor contact within .007 studs.
	probe.CFrame = p.CFrame
	probe.Size = p.Size - Vector3.one*.014
	local obstacle = workspace:GetPartsInPart(probe,excluded)[1]
	if obstacle then
		obstruction = p.Parent.Name.."/"..p.Name.." intersects "..obstacle:GetFullName()
		break
	end
end
probe:Destroy()
if obstruction then
	room:Destroy()
	error(obstruction)
end

room.Parent = workshop
local doorFrames = {
	{CFrame.new(-228,floorY+3,167),Vector3.new(19,5.8,8.3)},
	{CFrame.new(-172,floorY+3,168),Vector3.new(19,5.8,9.3)},
	{CFrame.new(-209,floorY+3,210),Vector3.new(10.2,5.8,20)},
}
for _, door in doorFrames do
	if #workspace:GetPartBoundsInBox(door[1],door[2],doorZones)>0 then
		room:Destroy()
		error("Workshop door approach is obstructed")
	end
end

if previous then
	previous:Destroy()
else
	archive = Instance.new("Folder")
	archive.Name = archiveName
	archive.Parent = storage
	local replace = {
		["Lab bench"]=true, Chair=true, Workstation=true, ["Review chair"]=true,
		["File storage"]=true, ["Project whiteboard"]=true, ["Workshop waste bin"]=true,
	}
	for _, item in workshop:GetChildren() do
		if replace[item.Name] then item.Parent = archive end
	end
end

return room

