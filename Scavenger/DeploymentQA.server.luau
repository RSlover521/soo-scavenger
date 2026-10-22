-- Disposable Studio-only geometry probe. Do NOT install in the saved/published place.
-- Run as a temporary server Script during Play after loading the current root RBXL.
assert(game:GetService("RunService"):IsStudio(),"Deployment QA is Studio-only")
local root=game.ServerScriptService.Scavenger
local C=require(game.ReplicatedStorage.Scavenger.Config)
local Locations=require(root.DeploymentConfig)
local World=require(root.DeploymentWorld)
local Policy=require(root.Deployment)
local map=workspace:WaitForChild("ScavengerMap")
local exits=World.Exits(map,Locations.Extractions)
local report={Exterior=0,Interior=0,Checks={}}
for _,def in ipairs(Locations.Spawns) do
	local candidate=World.Spawn(def,map,C.SpawnSettings,C.Containers)
	local eligible=candidate and #Policy.Exits(candidate,exits,Locations.OppositeRegions,C.SpawnSettings.InteriorExtractionMinDistance)>0
	table.insert(report.Checks,{Id=def.Id,GeometryAndRouteValid=not not eligible})
	if eligible then if def.Interior then report.Interior+=1 else report.Exterior+=1 end end
end
assert(report.Exterior>=C.MaxPlayersPerRound,"Insufficient validated exterior spawn capacity")
assert(report.Interior>=1,"No interior candidate passed real geometry/path checks; adjust server DeploymentConfig before release")
assert(#map.Spawns:GetChildren()==0,"Spawn geometry is still replicated")
-- Server output only; never send this diagnostic report to clients.
print("DEPLOYMENT_GEOMETRY_QA "..game:GetService("HttpService"):JSONEncode(report))
