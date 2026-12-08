-- Install the surveyed ground repairs in the baked Scavenger place from Studio Edit mode.
assert(not game:GetService("RunService"):IsRunning(), "Run in Studio Edit mode")
local school = workspace["School Reconstruction"]
local entrances = school.Entrances
local repairName = "Ground slab repairs"
if entrances:FindFirstChild(repairName) then
	return "Ground slab repairs already installed"
end

-- Bounds meet the retained paving, curb bases, building foundations and treads.
-- Seat the curb-side tops 0.005 stud below the retained curb undersides.
local pavingTop = -129.3165
local pavingBottom = -130.6681
local stepFinish = Color3.fromRGB(210, 205, 192)
local foundationFinish = Color3.fromRGB(154, 156, 146)
local serviceRoadFinish = Color3.fromRGB(68, 73, 73)
local patches = {
	-- East wing recesses are L-shaped at the pavilion foundation.
	{"East wing north recess", 233.777, 270, 133.564, 154},
	{"East wing north recess return", 270, 293.47, 133.564, 200.041},
	{"East wing south recess", 270, 293.47, 260, 335.435},

	-- Cut around the existing stairs and cache landing.
	{"East entrance north apron", 315, 335.526, 200.041, 220.5, stepFinish},
	{"East entrance north tread edge", 315, 324.675, 220.5, 221, stepFinish},
	{"East entrance north apron return", 321.96, 335.526, 197.02, 200.041, stepFinish},
	{"East entrance outer curb edge", 334.577, 335.526, 189.187, 197.02, stepFinish},
	{"East entrance south tread edge", 315, 324.675, 241, 241.5, stepFinish},
	{"East entrance south apron", 315, 335.526, 241.5, 256.749, stepFinish},

	-- The old approach on the north side leaves a step-shaped perimeter.
	{"Northeast wing front curb seam", 48.8638, 97.7036, 72.6503, 74.0069},
	{"Northeast wing side seam", 94, 97.7036, 74.0069, 133.564},
	{"Northeast wing stair edge", 94, 95.6686, 133.564, 146.453},
	{"Northeast wing recess", 138.81, 179.51, 134.921, 154},
	{"Northeast wing recess return", 94, 138.81, 146.453, 154},

	-- Keep the front infill on either side of the northwest stairs.
	{"Northwest wing front west seam", -272, -233, 72.7859, 74},
	{"Northwest wing front east seam", -221, -184.211, 72.7859, 74},
	{"Northwest wing front return", -283.925, -272, 72.7859, 78.2125},
	{"Northwest wing stair edge", -274.428, -272, 78.2125, 102.632},
	{"Northwest wing side recess", -282.568, -272, 102.632, 136},
	{"West wall threshold", -289.352, -284, 164.767, 170.194},
	{"South lobby threshold", -93.4499, -86.6666, 320, 323.904, stepFinish},

	-- The west pavement stops at the pavilion footprint at road grade.
	{"West pavilion foundation", -369.395, -312.415, 35.4777, 138.448, serviceRoadFinish, -130.6681},
}

local group = Instance.new("Folder")
group.Name = repairName
for _, patch in patches do
	local name, west, east, north, south, color, elevation = table.unpack(patch)
	local top = elevation or pavingTop
	local thickness = pavingTop - pavingBottom
	local slab = Instance.new("Part")
	slab.Name = name
	slab.Size = Vector3.new(east - west, thickness, south - north)
	slab.Position = Vector3.new((west + east) / 2, top - thickness / 2, (north + south) / 2)
	slab.Material = Enum.Material.Concrete
	slab.Color = color or foundationFinish
	slab.Anchored = true
	slab.CanCollide = true
	slab.CanTouch = false
	slab.CanQuery = true
	slab.Parent = group
end
group.Parent = entrances
return #patches
