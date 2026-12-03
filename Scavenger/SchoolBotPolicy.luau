-- Geometry/state decisions kept independent of engine services for deterministic tests.
local P={}
function P.Count(config)
	local n=config.Population
	if type(n)~="number" or n~=n or n==math.huge then return 0 end
	return math.clamp(math.floor(n),0,math.min(config.MaxPopulation,#config.Areas,8))
end
function P.InArea(area,point,radius)
	local delta=point-(area.Home+Vector3.new(0,3,0))
	return math.abs(delta.X)<=(radius or area.Radius) and math.abs(delta.Z)<=(radius or area.Radius) and math.abs(delta.Y)<=2
end
function P.InPursuit(area,point,maximum)
	local delta=point-(area.Home+Vector3.new(0,3,0))
	return math.abs(delta.Y)<=2 and delta.X*delta.X+delta.Z*delta.Z<=maximum*maximum
end
function P.SegmentDistance(point,a,b)
	local delta=b-a
	local length=delta.X*delta.X+delta.Y*delta.Y+delta.Z*delta.Z
	local offset=point-a
	local t=length>0 and math.clamp((offset.X*delta.X+offset.Y*delta.Y+offset.Z*delta.Z)/length,0,1) or 0
	return (point-(a+delta*t)).Magnitude
end
function P.SafeSegment(a,b,exclusions)
	for _,zone in ipairs(exclusions) do
		if P.SegmentDistance(zone.Position,a,b)<zone.Radius then return false end
	end
	return true
end
function P.SafePath(area,start,points,exclusions,maximum,pursuit)
	local function inside(point)return pursuit and P.InPursuit(area,point,pursuit) or (not pursuit and P.InArea(area,point)) end
	if not points or #points<2 or #points>maximum or not inside(start) then return false end
	local previous=start
	for _,point in ipairs(points) do
		if not inside(point.Position) or not P.SafeSegment(previous,point.Position,exclusions) then return false end
		previous=point.Position
	end
	return true
end
function P.Eligible(player,service,time)
	local state=service.States[player]
	if player.Parent==nil or service.Phase~="Active" or time>=service.Deadline or not state or state.Closing or state.SaveFailed or
		state.Status~="Active" or state.SpectatorRound==service.RoundId or state.Participated~=service.RoundId or
		player:GetAttribute("SOOSpectating") or player:GetAttribute("ScavengerStatus")~="Active" then return nil end
	local character=player.Character
	local humanoid=character and character:FindFirstChildOfClass("Humanoid")
	local root=character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health<=0 or not root or root.Anchored then return nil end
	local ancestor=character
	while ancestor and ancestor~=workspace do
		if ancestor:FindFirstChildOfClass("ForceField") then return nil end
		ancestor=ancestor.Parent
	end
	if root:FindFirstChildOfClass("ForceField") then return nil end
	return root,humanoid
end
return P
