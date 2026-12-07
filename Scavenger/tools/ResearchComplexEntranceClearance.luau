-- Apply to the baked Research Complex V3 in Studio Edit.
assert(not game:GetService("RunService"):IsRunning(), "Run in Studio Edit mode")
local school = workspace["School Reconstruction"]
assert(school:GetAttribute("ArchitectureRevision") == 3, "The V3 architecture is required")
if school:GetAttribute("SouthEntryClearance") then return "South entry clearance is already installed" end

local interior = school["Ground Floor"]["Interior walls"]
local wash = school["Research Complex V2"]["Ground Floor"].Restrooms
local crossing = 358
local halfWall = .575
local function near(a, b)
	return math.abs(a-b) < .012
end

local function match(name, filter)
	local part
	for _, candidate in interior:GetChildren() do
		if candidate.Name == name and filter(candidate.Position, candidate.Size) then
			assert(not part, "Duplicate wall or trim at "..tostring(candidate.Position))
			part = candidate
		end
	end
	assert(part, "Missing V3 part: "..name)
	return part
end

local function spanZ(part, x, startZ, endZ)
	local p, s = part.Position, part.Size
	part.Size = Vector3.new(s.X, s.Y, endZ-startZ)
	part.CFrame += Vector3.new(x-p.X, 0, (startZ+endZ)/2-p.Z)
end

-- Each displaced run meets the brick beside the opening. A short offset
-- at the existing cross-wall lets the adjacent room keep its original door.
local entrances = {}
for _, layout in {{-225, -219.25, 335.5, 380}, {-8, -16, 344.5, 374}} do
	local oldX, newX, startZ, door = table.unpack(layout)
	local function findRun(name, first, last)
		return match(name, function(p, s)
			return near(p.X, oldX) and near(p.Z-s.Z/2, first) and near(p.Z+s.Z/2, last)
		end)
	end
	local function findTrim(name, z)
		return match(name, function(p) return near(p.X, oldX) and near(p.Z, z) end)
	end
	local returns = {}
	for _, candidate in interior:GetChildren() do
		local p, s = candidate.Position, candidate.Size
		if candidate.Name == "Wall" and near(p.Z, crossing) and near(p.X-s.X/2, oldX+halfWall) then
			table.insert(returns, candidate)
		end
	end
	assert(#returns == 2, "Missing south wing cross-wall bands")
	table.insert(entrances, {
		oldX = oldX, newX = newX, startZ = startZ, door = door,
		north = findRun("Wall", startZ, door-5),
		tail = findRun("Wall", door+5, 391.6),
		upper = findRun("Wall", 251.575, 391.6),
		endPart = findRun("South entry passage header", 391.6, 399.6),
		trim = {findTrim("Room door jamb", door-4.84), findTrim("Room door jamb", door+4.84),
			findTrim("Room door header", door)},
		returns = returns,
	})
end
local washSign = wash.RESTROOMS
local washTile = wash["Inset floor finish"]

for _, entry in entrances do
	local oldX, newX, door = entry.oldX, entry.newX, entry.door
	local lowerSouth, upperSouth = entry.north:Clone(), entry.upper:Clone()
	spanZ(entry.north, oldX, entry.startZ, crossing-halfWall)
	spanZ(entry.upper, oldX, 251.575, crossing-halfWall)
	spanZ(lowerSouth, newX, crossing+halfWall, door-5)
	spanZ(upperSouth, newX, crossing+halfWall, 391.6)
	lowerSouth.Parent = interior
	upperSouth.Parent = interior
	spanZ(entry.tail, newX, door+5, 391.6)
	spanZ(entry.endPart, newX, 391.6, 399.6)
	local underside = entry.north.Position.Y - entry.north.Size.Y/2
	local top = entry.upper.Position.Y + entry.upper.Size.Y/2
	entry.endPart.Size = Vector3.new(entry.endPart.Size.X, top-underside, entry.endPart.Size.Z)
	entry.endPart.Position = Vector3.new(newX, (underside+top)/2, entry.endPart.Position.Z)
	entry.endPart.Name = "South entry wall end"
	for _, part in entry.trim do
		part.CFrame += Vector3.xAxis * (newX-oldX)
	end
	for _, part in entry.returns do
		local p, s = part.Position, part.Size
		local first, last = math.min(oldX, newX)-halfWall, p.X+s.X/2
		part.Size = Vector3.new(last-first, s.Y, s.Z)
		part.CFrame += Vector3.xAxis * ((first+last)/2-p.X)
	end
end

washSign.CFrame -= Vector3.xAxis * 8
local tileStart = washTile.Position.X - washTile.Size.X/2
local tileEnd = -16-halfWall
washTile.Size = Vector3.new(tileEnd-tileStart, washTile.Size.Y, washTile.Size.Z)
washTile.Position = Vector3.new((tileStart+tileEnd)/2, washTile.Position.Y, washTile.Position.Z)
school:SetAttribute("SouthEntryClearance", true)
return "Cleared both south-wing exterior approaches"
