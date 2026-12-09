-- Studio Edit-mode recipe for the authored SOO Scavenger place.
-- The saved place contains the baked result. This is never installed as a runtime script.
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")

assert(not RunService:IsRunning(), "Run the campus build in Studio Edit mode")
assert(Workspace:FindFirstChild("ScavengerMap"), "Missing authored Scavenger map")
assert(not Workspace:FindFirstChild("AlderbankCampus"), "The campus remaster is already installed")

local original = Workspace:FindFirstChild("Model")
assert(original and original:IsA("Model"), "Missing authored campus meshes")
local roof = original:FindFirstChild("Mesh_25")
local road = original:FindFirstChild("Mesh_0.014")
local bust = original:FindFirstChild("Mesh_261")
local statue = original:FindFirstChild("Mesh_262")
local dedication = original:FindFirstChild("Mesh_263")
assert(roof and roof:IsA("MeshPart") and roof.TextureID:find("132496942879179", 1, true), "Unexpected roof mesh")
assert(road and road:IsA("MeshPart") and road.TextureID:find("133851429845366", 1, true), "Unexpected road mesh")
assert(bust and bust:IsA("MeshPart") and bust.TextureID:find("134264449947663", 1, true), "Unexpected bust mesh")
assert(statue and statue:IsA("MeshPart") and statue.TextureID:find("71318751890878", 1, true), "Unexpected statue mesh")
assert(dedication and dedication:IsA("MeshPart") and dedication.TextureID:find("91989212694905", 1, true), "Unexpected dedication mesh")

local function finish(material, r, g, b)
	return {Material = material, Color = Color3.fromRGB(r, g, b)}
end

local concrete = finish(Enum.Material.Concrete, 180, 166, 144)
local stone = finish(Enum.Material.Limestone, 208, 190, 159)
local brick = finish(Enum.Material.Brick, 127, 80, 62)
local paving = finish(Enum.Material.Pavement, 139, 137, 124)
local asphalt = finish(Enum.Material.Asphalt, 68, 73, 73)
local membrane = finish(Enum.Material.Asphalt, 83, 87, 84)
local zinc = finish(Enum.Material.Metal, 73, 94, 91)
local graphite = finish(Enum.Material.Metal, 43, 55, 56)
local enamel = finish(Enum.Material.SmoothPlastic, 40, 72, 68)
local wood = finish(Enum.Material.WoodPlanks, 153, 114, 79)
local diffuser = finish(Enum.Material.SmoothPlastic, 239, 218, 173)
local leaf = finish(Enum.Material.LeafyGrass, 85, 105, 57)
local newLeaf = finish(Enum.Material.LeafyGrass, 108, 124, 68)
local bark = finish(Enum.Material.Wood, 102, 85, 65)
local soil = finish(Enum.Material.Ground, 79, 69, 49)
local paint = finish(Enum.Material.SmoothPlastic, 207, 194, 153)

local campus = Instance.new("Folder")
campus.Name = "AlderbankCampus"

local function section(name)
	local model = Instance.new("Model")
	model.Name = name
	model.Parent = campus
	return model
end

local function part(parent, name, size, cf, surface, properties)
	local p = Instance.new(properties and properties.ClassName or "Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Material = surface.Material
	p.Color = surface.Color
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanTouch = false
	p.CanCollide = properties ~= nil and properties.Collidable == true
	p.CanQuery = p.CanCollide
	p.CastShadow = properties == nil or properties.CastShadow ~= false
	if properties and properties.Shape then p.Shape = properties.Shape end
	p.Parent = parent
	return p
end

local function box(parent, name, x, y, z, length, height, width, surface, properties)
	return part(parent, name, Vector3.new(length, height, width), CFrame.new(x, y, z), surface, properties)
end

local function line(parent, name, x1, z1, x2, z2, y, height, depth, surface, properties)
	local a, b = Vector3.new(x1, y, z1), Vector3.new(x2, y, z2)
	return part(parent, name, Vector3.new(depth, height, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), surface, properties)
end

local function sign(parent, title, position, normal, width, height, secondary)
	local plaque = part(parent, "EnamelSign", Vector3.new(width, height, .34), CFrame.lookAt(position, position + normal), enamel)
	local surface = Instance.new("SurfaceGui")
	surface.Name = "CampusWayfinding"
	surface.Face = Enum.NormalId.Front
	surface.Adornee = plaque
	surface.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	surface.CanvasSize = Vector2.new(900, math.round(900 * height / width))
	surface.MaxDistance = 220
	surface.LightInfluence = .55
	surface.Parent = plaque
	local function label(copy, top, size, color, font)
		local text = Instance.new("TextLabel")
		text.BackgroundTransparency = 1
		text.Size = UDim2.fromScale(.94, size)
		text.Position = UDim2.fromScale(.03, top)
		text.Font = font
		text.Text = copy
		text.TextColor3 = color
		text.TextScaled = true
		text.Parent = surface
	end
	local cream, brass = Color3.fromRGB(249, 239, 216), Color3.fromRGB(229, 195, 132)
	label(title, secondary and .12 or .15, secondary and .49 or .7, cream, Enum.Font.GothamBold)
	if secondary then label(secondary, .64, .21, brass, Enum.Font.GothamMedium) end
end

local survey = RaycastParams.new()
survey.FilterType = Enum.RaycastFilterType.Include
survey.FilterDescendantsInstances = {original}

local function lightStrip(parent, x, expectedCeiling, z, alongX, illuminated)
	local hit = Workspace:Raycast(Vector3.new(x, expectedCeiling - 2.5, z), Vector3.new(0, 5, 0), survey)
	if not hit or hit.Normal.Y > -.75 then return end
	local y = hit.Position.Y - .12
	box(parent, "LinearFixture", x, y, z, alongX and 5.8 or .85, .24, alongX and .85 or 5.8, graphite)
	local lens = box(parent, "FrostedLens", x, y - .14, z, alongX and 5.35 or .62, .1, alongX and .62 or 5.35, diffuser, {CastShadow = false})
	if illuminated then
		local lamp = Instance.new("SurfaceLight")
		lamp.Face = Enum.NormalId.Bottom
		lamp.Range = 21
		lamp.Angle = 130
		lamp.Brightness = .65
		lamp.Color = Color3.fromRGB(248, 221, 182)
		lamp.Shadows = false
		lamp.Parent = lens
	end
end

-- Main block. Follow the roof returns and leave the existing ladder crossing open.
local main = section("MainBlock")
local perimeter = {
	{-282.55,136.3,-247,136.3}, {-239,136.3,-171.35,136.3},
	{-171.35,136.3,-171.35,230.2}, {-171.35,230.2,-61.75,230.2},
	{-61.75,230.2,-61.75,136.3}, {-61.75,136.3,49.52,136.3},
	{49.52,136.3,49.52,232.6}, {49.52,232.6,42.81,232.6},
	{42.81,232.6,42.81,289.9}, {42.81,289.9,49.52,289.9},
	{49.52,289.9,49.52,403.38}, {49.52,403.38,-61.75,403.38},
	{-61.75,403.38,-61.75,291.7}, {-61.75,291.7,-171.35,291.7},
	{-171.35,291.7,-171.35,403.38}, {-171.35,403.38,-282.55,403.38},
	{-282.55,403.38,-282.55,290}, {-282.55,290,-275.8,290},
	{-275.8,290,-275.8,232.7}, {-275.8,232.7,-282.55,232.7}, {-282.55,232.7,-282.55,136.3},
}
for _, edge in perimeter do
	local x1, z1, x2, z2 = table.unpack(edge)
	local edgeDirection = Vector3.new(x2 - x1, 0, z2 - z1).Unit
	local outward = Vector3.new(edgeDirection.Z, 0, -edgeDirection.X)
	line(main, "ParapetCoping", x1, z1, x2, z2, -64.65, .72, 2.1, zinc)
	line(main, "Cornice", x1 + outward.X * .52, z1 + outward.Z * .52,
		x2 + outward.X * .52, z2 + outward.Z * .52, -68.65, 1.32, 1.4, stone)
end

-- Solid front returns receive taller masonry piers, with the original windows and threshold positions preserved.
for _, x in {-273.5, -253.5, -218, -196, -51, -29, 13, 40.5} do
	local y = -85.75
	box(main, "MasonryPier", x, y, 135.72, 3.35, 32.5, 2, brick)
	box(main, "PierFoot", x, -102.5, 135.72, 4.2, 1.25, 2.55, concrete)
end

local jambs = {
	{-282.8,136.2,-282.8,222.5}, {-282.8,294,-282.8,403.5},
	{49.75,137,49.75,222.5}, {49.75,294,49.75,403.5},
	{-171.1,140,-171.1,227.5}, {-61.98,140,-61.98,227.5},
	{-171.1,294,-171.1,402}, {-61.98,294,-61.98,402},
}
for _, span in jambs do
	local x1, z1, x2, z2 = table.unpack(span)
	for _, y in {-101.1,-81.95} do
		line(main, "ContinuousWindowSill", x1,z1,x2,z2,y,.42,1.64,zinc)
	end
end

-- The low wings get a deeper roofline and contrasting trim at their exposed ends.
local annex = section("AnnexAndPavilion")
for _, edge in {
	{96,135,150,135}, {235.5,135,291.9,135}, {292.1,135,292.1,199.9},
	{292.1,200,334.2,200}, {334.2,200,334.2,255.5}, {334.2,255.5,292.1,261.5},
	{292.1,261.5,292.1,334.2}, {292.1,334.2,242.5,334.2},
	{-315.6,105,-315.6,196},
} do
	line(annex, "WingFascia", edge[1],edge[2],edge[3],edge[4],-105,2.75,1.17,zinc)
end
for _, z in {141.5,191,204,250,266,312,331} do
	local x = z >= 204 and z <= 250 and 334.15 or 292.12
	box(annex, "BrickPier", x, -115.2, z, 1.6, 18.2, 3.1, brick)
end
line(annex,"FieldHouseEave",108,373.7,238.6,373.7,-97.5,1.05,1.8,zinc)
sign(annex, "OPERATIONS ANNEX", Vector3.new(225,-103.65,374.45), Vector3.zAxis, 16, 2.7)
sign(annex, "EAST PAVILION", Vector3.new(334.9,-108.5,229), Vector3.xAxis, 18, 2.55)

local court = section("CentralCourtArcade")
local canopy = {{-169.6,166.41},{-117.25,175.63},{-63.55,166.32}}
for index = 1, #canopy - 1 do
	local a, b = canopy[index], canopy[index + 1]
	line(court,"FoldedCanopyFascia",a[1],a[2]-.24,b[1],b[2]-.24,-106.1,2.25,1.25,zinc)
	line(court,"CanopyDripEdge",a[1],a[2]-.73,b[1],b[2]-.73,-107.13,.26,.62,graphite)
end
for _, z in {111,126,145} do
	lightStrip(court, -268.5, -108.15, z, false, z == 111)
	lightStrip(court, 23.5, -108.15, z, false, z == 111)
end
for _, position in {{-145.4,174.13},{-88,174.13}} do
	box(court,"PrecastColumn",position[1],-116.55,position[2],3.15,17.5,3.15,concrete)
	box(court,"ColumnShoe",position[1],-124.4,position[2],3.45,1.65,3.45,graphite)
end
for _, x in {-145.5,-121,-96.5} do lightStrip(court, x, -109.3, 178.1, true, x ~= -121) end
for _, x in {-132,-101} do box(court,"SignMount",x,-105.9,172.8,1.25,2,2.2,graphite) end
sign(court,"ALDERBANK COMMONS",Vector3.new(-116.45,-105.9,171.68),-Vector3.zAxis,34,4.4,"CENTRAL COURT")
-- Replace the inherited dedication art on its existing plinth with an abstract folded-metal sculpture.
box(court,"SculptureBase",-116.51,-121.2,173.32,3.57,4.1,3.54,stone)
box(court,"SculptureSpine",-116.51,-114.67,173.10,3.2,9.24,.75,graphite)
for _, fold in {{-.66, 16, -117.5, 4.4},{.61, -19, -117.95, 3.47}} do
	local x, angle, y, height = table.unpack(fold)
	part(court,"SculptureFold",Vector3.new(.65,height,2.33),CFrame.new(-116.51+x,y,173.32)*CFrame.Angles(0,0,math.rad(angle)),zinc)
end
local stair = section("WestStairLanding")
sign(stair,"GROUND FLOOR  ←",Vector3.new(-173.2,-98.7,254.02),-Vector3.zAxis,4.1,1.55,"STAIR")

local garden = section("GardenCourt")
line(garden,"GardenEntryFascia",-145.7,323.6,-87.45,323.6,-105.8,2.5,1.45,zinc)
sign(garden,"GARDEN COURT",Vector3.new(-116.5,-106,324.41),Vector3.zAxis,23,2.7)
for _, x in {-136.5,-116.5,-96.5} do lightStrip(garden, x, -110.8, 315, true, x == -116.5) end
box(garden,"PrecastMonument",-115.903,-106.35,372.065,8.12,46.88,7.98,concrete)
box(garden,"MonumentCap",-115.903,-82.72,372.065,8.6,.64,8.44,zinc)
box(garden,"MonumentBase",-115.903,-127.92,372.065,8.6,3.48,8.44,graphite)
sign(garden,"ALDERBANK",Vector3.new(-115.903,-115.8,376.25),Vector3.zAxis,7.6,3.2)

local ground = section("PavementAndSiteWalls")
-- Surveyed voids under the north arcade. All remaining finish pieces are non-queryable.
local slab = {Collidable = true}
box(ground,"WestArcadeFloor",-250,-125.61,120.23,61.4,.7,35.1,paving,slab)
box(ground,"EastArcadeFloor",53,-126.97,111.18,12.2,.7,46.68,paving,slab)
local infill = CFrame.fromMatrix(Vector3.new(76.83,-126.97,111.18),-Vector3.yAxis,Vector3.xAxis,Vector3.zAxis)
part(ground,"EastArcadeAngledFloor",Vector3.new(.7,35.26,46.68),infill,paving,{ClassName = "WedgePart", Collidable = true})
-- Preserve the East Walk cache transform while supporting the broken edge of its existing landing.
box(ground,"EastWalkCacheLanding",329.35,-129.63,229.95,9.35,.72,11.55,paving,slab)
-- Back the visible cut edges inside the sealed shells without opening these areas to players.
box(ground,"WestShellBacking",-248.7,-126.17,180.0,60,1.8,84.5,paving)
box(ground,"EastShellBacking",72.6,-127.46,144.55,49.25,1.65,20.1,paving)

local flat = {CastShadow = false}
for _, x in {-270,-252,-234} do
	box(ground,"PavementJoint",x,-125.217,119.5,.14,.032,33.28,graphite,flat)
end
for _, z in {114,126} do
	box(ground,"PavementJoint",-250,-125.197,z,61.1,.032,.14,graphite,flat)
end
for _, x in {-132,-100} do
	box(ground,"PromenadeInlay",x,-129.294,126,.32,.052,24,stone,flat)
end
for _, x in {-129.5,-103.5} do
	box(ground,"PlazaDrain",x,-129.294,151.5,6.8,.065,.43,graphite,flat)
end
-- These are visual nosings on the measured risers. The original treads and ramps carry collision.
for _, tread in {{169.68,-127.952},{172.16,-126.597},{174.66,-125.241}} do
	for _, x in {-140,-93} do
		box(ground,"PrecastStairNosing",x,tread[2] + .03,tread[1],34,.07,.35,stone,flat)
	end
end
for _, z in {164,181,198,215,232,249,266,283,300,317,334,351,368,385} do
	box(ground,"ServiceLaneEdge",-320,-130.643,z,.43,.043,9.5,paint,flat)
end
for _, gate in {
	{-579.6, -52, -579.6, 438}, {-574, -56.7, 219, -56.7},
	{-574, 443.35, 227, 443.35}, {386.4, 17, 386.4, 384}, {245, 397.15, 378, 397.15},
} do
	line(ground,"CappedBoundaryWall",gate[1],gate[2],gate[3],gate[4],-123.2,.52,1.38,stone)
end

local landscape = section("PlantedCourts")
local function tree(x, floor, z, scale)
	box(landscape,"Trunk",x,floor + 4.4 * scale,z,1.02 * scale,8.8 * scale,1.01 * scale,bark)
	for _, crown in {{0,10,0,10,8,8},{-2.25,8.7,.5,7,6,6},{1.8,8.3,-.8,7.5,6.4,6},{.65,12.35,.8,7.6,6.6,7.2}} do
		box(landscape,"Crown",x + crown[1] * scale,floor + crown[2] * scale,z + crown[3] * scale,
			crown[4] * scale,crown[5] * scale,crown[6] * scale,crown[2] > 10 and newLeaf or leaf,{Shape = Enum.PartType.Ball})
	end
end

for _, plot in {{-157,-129.31,144},{-75,-129.31,144},{-130,-129.719,370},{-102.5,-129.719,370}} do
	local x, y, z = table.unpack(plot)
	box(landscape,"PlanterPlinth",x,y + .32,z,7,.66,7,concrete)
	box(landscape,"PlantingBed",x,y + .665,z,6.2,.11,6.2,soil)
	tree(x,y + .7,z,.76)
end

-- Imported pylons share one collision mesh with other scenery. Dress selected lawn pylons
-- as mature trees by wrapping their original silhouettes and keeping the inherited collision.
for _, grove in {
	{-270,28.5,-68.8,7.4}, {-239.5,-.5,-98.38,6.15}, {-208,32,-79.93,3.5},
	{-181,0,-95.67,3.5}, {-55.5,-.5,-95.67,4.45}, {-24,32,-79.93,3.54},
	{3.5,0,-98.38,4.5}, {33,28.5,-68.8,7.6}, {32,87.5,-81.01,7.8},
	{-270,-31.5,-78.57,3.35}, {-208.5,-31.5,-99.87,2.9}, {-24.5,-31.5,-99.87,2.9},
	{-24,0,-95.94,3.45}, {33.5,-30.5,-78.57,4.55},
} do
	local x, z, top, shaft = table.unpack(grove)
	local hit = Workspace:Raycast(Vector3.new(x,-123,z), Vector3.new(0,-12,0), survey)
	local groundY = hit and hit.Position.Y or -129.31
	local span = top - groundY + 1
	local diameter = shaft * math.sqrt(2) + .6
	part(landscape,"BarkCladding",Vector3.new(span,diameter,diameter),
		CFrame.new(x,groundY + span/2,z) * CFrame.Angles(0,0,math.pi/2),bark,{Shape = Enum.PartType.Cylinder})
	local size = shaft * .9 + 12
	for _, crown in {{-.32,-.10,0,.92},{.29,-.04,-.22,.9},{0,.18,.21,1.02}} do
		box(landscape,"Canopy",x + size*crown[1],top + size*crown[2],z + size*crown[3],size*crown[4],size*.72,size*crown[4],
			crown[2] > 0 and newLeaf or leaf,{Shape = Enum.PartType.Ball})
	end
end
for _, x in {-163,-70} do
	box(landscape,"Seat",x,-127.5,130,7,.45,2.1,wood)
	for _, side in {-2.65,2.65} do box(landscape,"SeatSupport",x + side,-128.49,130,.63,1.74,1.6,concrete) end
end

local services = section("RoofServices")
for _, unit in {{-219,-67.038,212},{-21,-67.038,323},{-239,-67.038,357},{177,-105.84,258},{255,-105.84,184}} do
	local x, y, z = table.unpack(unit)
	box(services,"EquipmentCurb",x,y+.42,z,14.2,.84,8.8,concrete)
	box(services,"VentCabinet",x,y+2.02,z,12.5,2.4,7.3,zinc)
	box(services,"StandingSeamLid",x,y+3.37,z,13.1,.3,7.8,graphite)
	for _, side in {-1,1} do
		box(services,"LouvrePanel",x,y+1.95,z+side*3.7,10.4,1.3,.19,graphite)
	end
end
for _, run in {{-219,-67.038,201,26},{-21,-67.038,310,29},{-239,-67.038,346,26},{177,-105.84,246,27}} do
	local x, y, z, size = table.unpack(run)
	box(services,"RoofServiceStrip",x,y+.045,z,3.4,.09,size,graphite,flat)
end

-- The retained texture atlas covers shared walls, glass, doors and markings. Only isolated finish layers change.
roof.TextureID = ""
roof.Material = membrane.Material
roof.Color = membrane.Color
road.TextureID = ""
road.Material = asphalt.Material
road.Color = asphalt.Color
bust.Transparency = 1
statue.Transparency = 1
dedication.Transparency = 1

campus.Parent = Workspace

Lighting.LightingStyle = Enum.LightingStyle.Realistic
Lighting.ClockTime = 15.1
Lighting.GeographicLatitude = 29
Lighting.Brightness = 2.05
Lighting.ExposureCompensation = -.11
Lighting.Ambient = Color3.fromRGB(109, 110, 114)
Lighting.OutdoorAmbient = Color3.fromRGB(130, 134, 140)
Lighting.EnvironmentDiffuseScale = .38
Lighting.EnvironmentSpecularScale = .29
Lighting.ShadowSoftness = .32

local depthOfField = Lighting:FindFirstChildOfClass("DepthOfFieldEffect")
if depthOfField then depthOfField.Enabled = false end
local bloom = Lighting:FindFirstChildOfClass("BloomEffect")
if bloom then bloom.Intensity = .13 end
local sunRays = Lighting:FindFirstChildOfClass("SunRaysEffect")
if sunRays then sunRays.Intensity = .024 end

local atmosphere = Instance.new("Atmosphere")
atmosphere.Name = "AlderbankAir"
atmosphere.Density = .23
atmosphere.Offset = .08
atmosphere.Color = Color3.fromRGB(218, 228, 230)
atmosphere.Decay = Color3.fromRGB(143, 155, 162)
atmosphere.Haze = .85
atmosphere.Parent = Lighting

local color = Instance.new("ColorCorrectionEffect")
color.Name = "AlderbankGrade"
color.Saturation = -.13
color.Contrast = .045
color.TintColor = Color3.fromRGB(255, 249, 236)
color.Parent = Lighting

return ("Baked %d campus instances in %d sections"):format(#campus:GetDescendants(), #campus:GetChildren())
