-- Integrate the walkability edits from School Reconstruction QA.rbxl with V3.
assert(not game:GetService("RunService"):IsRunning(), "Run in Studio Edit mode")
local school = workspace["School Reconstruction"]
assert(school:GetAttribute("SouthEntryClearance"), "The V3 south-entry correction is required")
if school:GetAttribute("QAWalkwaysMerged") then return "QA walkways already merged" end

local entrances = school.Entrances
local eastLanding = workspace.AlderbankCampus.PavementAndSiteWalls.EastWalkCacheLanding
local containers = workspace.ScavengerMap.Containers
local eastCache = containers.C06
local southAid = containers.M02
local eastCacheX, southAidX = 351, -168
assert(math.abs(eastCache:GetPivot().Position.X - 330) < .02, "Unexpected C06 position")
assert(math.abs(southAid:GetPivot().Position.X + 170) < .02, "Unexpected M02 position")

local northwest = {}
for _, part in entrances:GetChildren() do
	if part.Name == "Approach step" and math.abs(part.Position.X + 227) < .01
		and part.Position.Z >= 65 and part.Position.Z <= 73 then
		table.insert(northwest, part)
	end
end
assert(#northwest == 5, "Expected the five original northwest treads")

-- Reuse the installed treads at the donor width and finish, leaving the
-- working northwest entrance connected to them.
local concrete = Color3.fromRGB(210, 205, 192)
for _, step in northwest do
	step.Size = Vector3.new(12, step.Size.Y, step.Size.Z)
	step.Color = concrete
	step.Material = Enum.Material.Concrete
end

local infill = Instance.new("Part")
infill.Name = "Medical ledge infill"
infill.CFrame = CFrame.new(-173.1, -128.42, 355)
infill.Size = Vector3.new(3.8, .98, 12)
infill.Color = concrete
infill.Material = Enum.Material.Concrete
infill.Anchored = true
infill.CanCollide = true
infill.CanQuery = true
infill.CanTouch = false
infill.Parent = entrances

-- Keep the target's east landing and span the exposed gaps beside its edges.
-- Its inner edge still meets the steps and its outer edge meets the paving.
local west, east, north, south = 324.675, 336.5, 220.5, 241.5
eastLanding.Size = Vector3.new(east-west, eastLanding.Size.Y, south-north)
eastLanding.Position = Vector3.new((west+east)/2, eastLanding.Position.Y, (north+south)/2)

for _, placement in {{eastCache,eastCacheX}, {southAid,southAidX}} do
	local model, x = table.unpack(placement)
	local pose = model:GetPivot()
	model:PivotTo(pose + Vector3.xAxis * (x - pose.Position.X))
end
-- The QA move kept the old landing elevation. Seat the chest on the paving.
local cacheBottom = eastCache.Bottom
local eastPavingY = -130.6681
local drop = eastPavingY - (cacheBottom.Position.Y - cacheBottom.Size.Y/2)
eastCache:PivotTo(eastCache:GetPivot() + Vector3.yAxis * drop)

school:SetAttribute("QAWalkwaysMerged", true)
return "Merged QA treads, medical ledge, and cache positions with the V3 east landing"
