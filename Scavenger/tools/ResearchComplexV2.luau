-- Bake onto the integrated December 6 reconstruction in Studio Edit mode.
-- The resulting place contains native geometry and has no runtime generator.
assert(not game:GetService("RunService"):IsRunning(), "Run in Studio Edit mode")

local school = assert(workspace:FindFirstChild("School Reconstruction"), "Integrated reconstruction required")
local lighting = game:GetService("Lighting")
local ground, second, third, roof = -125.2415, -105.8413, -86.4411, -68.7411
local palette = {
	brick = {0x85483D, "Brick"}, warmBrick = {0x794039, "Brick"}, trim = {0xD2CDC0, "Concrete"},
	plinth = {0x85837B, "Concrete"}, wall = {0xD9D8CF, "Plaster"}, teal = {0x315653, "SmoothPlastic"},
	tile = {0x71827D, "CeramicTiles"}, terrazzo = {0x9A9C92, "Concrete"}, roof = {0x3F4549, "Asphalt"},
	metal = {0x303638, "Metal"}, glass = {0x91ADAF, "Glass"}, ceiling = {0xE0DFD7, "SmoothPlastic"},
	oak = {0xA9855B, "Wood"}, walnut = {0x655142, "Wood"}, carpet = {0x536461, "Carpet"},
	white = {0xE8E7DD, "SmoothPlastic"}, ivory = {0xE9E1CF, "SmoothPlastic"},
	ink = {0x20292A, "SmoothPlastic"}, screen = {0x45736F, "SmoothPlastic"}, lamp = {0xFFF3DF, "Neon"},
	rust = {0x99594A, "SmoothPlastic"}, gold = {0xB7965B, "SmoothPlastic"},
	leaf = {0x52705B, "SmoothPlastic"}, leafLight = {0x78906A, "SmoothPlastic"},
}
local function color(hex)
	return Color3.fromRGB(bit32.rshift(hex, 16), bit32.band(bit32.rshift(hex, 8), 255), bit32.band(hex, 255))
end

local function finish(part, key)
	local spec = palette[key]
	part.Color = color(spec[1])
	part.Material = Enum.Material[spec[2]]
end

local function container(class, name, parent)
	local instance = Instance.new(class)
	instance.Name = name
	instance.Parent = parent
	return instance
end

local existing = school:FindFirstChild("Research Complex V2")
if existing then existing:Destroy() end
local design = container("Folder", "Research Complex V2", school)
local exterior = container("Folder", "Exterior details", design)
local groundFloor = container("Folder", "Ground Floor", design)
local secondFloor = container("Folder", "Second Floor", design)
local thirdFloor = container("Folder", "Third Floor", design)

local vector = Vector3.new
local function part(parent, name, frame, size, key, solid, shape)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = frame
	p.Anchored = true
	p.CanCollide = solid == true
	p.CanQuery = solid == true
	p.CanTouch = false
	p.CastShadow = solid == true and size.X*size.Y*size.Z >= 24
	p.Shape = shape or Enum.PartType.Block
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	finish(p, key)
	p.Parent = parent
	return p
end

local function block(parent, name, x, y, z, w, h, d, key, solid)
	return part(parent, name, CFrame.new(x, y, z), vector(w, h, d), key, solid)
end

-- Kit coordinates are relative to their floor origin. The front of furniture faces +Z.
local function kit(parent, name, x, y, z, yaw)
	local model = container("Model", name, parent)
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local origin = CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(yaw or 0), 0)
	return function(label, px, py, pz, w, h, d, key, solid, shape, rotation)
		return part(model, label, origin * CFrame.new(px, py, pz) * (rotation or CFrame.identity),
			vector(w, h, d), key, solid, shape)
	end
end

local function textOn(p, title, subtitle, lightInk, face)
	local sign = container("SurfaceGui", "Printed graphics", p)
	sign.Face = face or Enum.NormalId.Back
	sign.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	sign.CanvasSize = Vector2.new(640, 220)
	sign.LightInfluence = .25
	sign.MaxDistance = 105
	local ink = color(lightInk and palette.ivory[1] or palette.ink[1])
	local function line(value, upper, height, font)
		local label = container("TextLabel", "Lettering", sign)
		label.BackgroundTransparency = 1
		label.Position = UDim2.fromScale(.06, upper)
		label.Size = UDim2.fromScale(.88, height)
		label.Text = value
		label.TextScaled = true
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.Font = font
		label.TextColor3 = ink
	end
	line(title, subtitle and .12 or .16, subtitle and .48 or .68, Enum.Font.GothamBold)
	if subtitle then line(subtitle, .64, .22, Enum.Font.GothamMedium) end
end

-- Later fit-out passes address these signs by their original instance names.
local signTitles = {
	["TECHNICAL LIBRARY"] = "TECHNICAL ARCHIVES",
	["READING ROOM"] = "REFERENCE ROOM",
	["STAFF LOUNGE"] = "EMPLOYEE LOUNGE",
	["LIBRARY"] = "TECHNICAL ARCHIVES",
}

local function sign(parent, title, sub, x, y, z, w, h, yaw)
	local p = part(parent, title, CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(yaw or 0), 0),
		vector(w, h, .2), "teal")
	textOn(p, signTitles[title] or title, sub, true)
	return p
end

local function chair(parent, x, y, z, yaw, upholstery)
	local b = kit(parent, "Chair", x, y, z, yaw)
	b("Pedestal", 0, .84, 0, .44, 1.68, .44, "metal")
	b("Base", 0, .10, 0, 2.04, .20, 1.88, "metal")
	b("Seat", 0, 1.87, 0, 2.18, .38, 2.05, upholstery or "teal", true)
	b("Back", 0, 2.83, -1, 2.04, 1.98, .32, upholstery or "teal", true)
end

local function monitor(b, x, y, z)
	b("Monitor stand", x, y + .46, z, .70, .92, .65, "metal")
	b("Monitor", x, y + 1.84, z, 2.75, 1.85, .34, "ink")
	b("Display", x, y + 1.89, z + .183, 2.51, 1.52, .026, "screen")
	b("Keyboard", x, y + .07, z + 1.16, 1.75, .14, .60, "ink")
end

local function tableKit(parent, x, y, z, w, d, yaw, style)
	local b = kit(parent, style, x, y, z, yaw)
	b("Worktop", 0, 3.35, 0, w, .38, d, style == "Lab bench" and "white" or "oak", true)
	local support = style == "Lab bench" and 2.25 or .54
	for _, side in {-1, 1} do
		b("Support", side*(w/2 - support/2 - .48), 1.58, 0, support, 3.16, d - .7,
			style == "Lab bench" and "teal" or "metal", true)
	end
	if style == "Workstation" then
		monitor(b, 0, 3.54, -.60)
	elseif style == "Lab bench" then
		monitor(b, -w*.22, 3.54, -.74)
		b("Instrument housing", w*.23, 4.39, -.55, 2.68, 1.7, 1.74, "ink")
		b("Instrument face", w*.23, 4.51, .334, 2.22, 1.12, .028, "screen")
		b("Sample tray", w*.06, 3.68, 1.05, 2.15, .28, 1.29, "gold")
	end
end

local function shelf(parent, x, y, z, yaw, variant)
	local b = kit(parent, "Technical stacks", x, y, z, yaw)
	b("Back panel", 0, 4.05, -.92, 8.6, 8.1, .24, "walnut", true)
	for _, side in {-1, 1} do b("Side", side*4.17, 4.05, .08, .26, 8.1, 1.76, "oak", true) end
	local bindings = {"teal", "rust", "gold", "ivory", "ink"}
	for i = 0, 3 do
		local level = .31 + i*2.51
		b("Shelf", 0, level, .08, 8.08, .25, 1.76, "oak")
		if i < 3 then
			for j = 0, 4 do
				local high = 1.22 + ((j*3 + i + variant)%5)*.18
				local wide = .52 + ((j+i+variant)%3)*.16
				b("Volume", -3.3 + j*.94 + (j > 2 and .92 or 0), level+.125+high/2, .28,
					wide, high, 1.24, bindings[(j*2+i+variant)%#bindings+1])
			end
			b("Archive box", 3.14, level+.78, .20, 1.17, 1.31, 1.47, i == 1 and "teal" or "ivory")
		end
	end
end

local function cabinet(parent, x, y, z, yaw, tall)
	local b = kit(parent, tall and "File storage" or "Credenza", x, y, z, yaw)
	local height, width = tall and 6.2 or 3.05, tall and 3.8 or 7.6
	b("Case", 0, height/2, 0, width, height, 2.32, tall and "metal" or "teal", true)
	local drawers = tall and 4 or 2
	for i = 1, drawers do
		local cy = height*(i - .5)/drawers
		b("Drawer", 0, cy, 1.205, width-.30, height/drawers-.15, .09, tall and "teal" or "oak")
		b("Pull", 0, cy+.16, 1.31, .90, .13, .11, "metal")
	end
end

local function board(parent, x, y, z, yaw, notice)
	local b = kit(parent, notice and "Noticeboard" or "Project whiteboard", x, y, z, yaw)
	b("Frame", 0, 6.1, 0, 10.8, 4.4, .25, "metal")
	local face = b("Inlay", 0, 6.1, .172, 10.42, 4.02, .094, notice and "oak" or "white")
	textOn(face, notice and "Staff notices" or "Materials trials",
		notice and "INDUCTION  /  FACILITIES  /  BOOKINGS" or "01  BASELINE      02  VALIDATION", false)
	b("Tray", 0, 4.02, .38, 9.9, .13, .58, "metal")
end

local function plant(parent, x, y, z, scale)
	local b = kit(parent, "Planter", x, y, z)
	local round = CFrame.Angles(0, 0, math.pi/2)
	b("Ceramic pot", 0, .9*scale, 0, 1.8*scale, 2.1*scale, 2.1*scale, "plinth", true, Enum.PartType.Cylinder, round)
	b("Soil", 0, 1.81*scale, 0, .04, 1.82*scale, 1.82*scale, "walnut", false, Enum.PartType.Cylinder, round)
	b("Stalk", 0, 2.32*scale, 0, .16, 1.05*scale, .16, "leaf")
	for i = 0, 4 do
		local angle = i*math.pi*.4
		b("Leaf", math.sin(angle)*.50*scale, (2.65+i*.24)*scale, math.cos(angle)*.50*scale,
			.65*scale, 1.7*scale, .31*scale, i%2 == 0 and "leaf" or "leafLight", false,
			Enum.PartType.Ball, CFrame.Angles(0, angle, 0) * CFrame.Angles(-.64, 0, .25))
	end
end

local function bench(parent, x, y, z, yaw, w)
	local b = kit(parent, "Upholstered bench", x, y, z, yaw)
	b("Plinth", 0, .78, 0, w-.7, 1.56, 2.12, "walnut", true)
	b("Seat pad", 0, 1.76, 0, w, .4, 2.55, "teal", true)
	b("Back pad", 0, 2.57, -1.10, w, 1.37, .35, "teal", true)
end

local function bin(parent, x, y, z)
	local b = kit(parent, "Waste bin", x, y, z)
	b("Body", 0, 1.18, 0, 1.6, 2.36, 1.6, "metal", true)
	b("Lid", 0, 2.45, 0, 1.72, .18, 1.72, "plinth")
	b("Inset", 0, 2.548, 0, .95, .016, .60, "ink")
end

local function vending(parent, x, y, z, yaw)
	local b = kit(parent, "Refreshments dispenser", x, y, z, yaw)
	b("Housing", 0, 3.52, 0, 4.25, 7.04, 2.9, "teal", true)
	local header = b("Header", 0, 6.46, 1.49, 3.93, .85, .08, "ink")
	textOn(header, "REFRESHMENTS", nil, true)
	b("Merchandise bay", -.50, 4.10, 1.47, 2.74, 3.40, .045, "ink")
	for i = 0, 2 do
		for j = 0, 2 do
			b("Drink", -1.38+j*.88, 3.05+i*1.04, 1.56, .57, .67, .14,
				({"gold", "ivory", "rust"})[(i+j)%3+1])
		end
	end
	b("Reader", 1.36, 4, 1.52, .58, .70, .14, "screen")
	b("Collection slot", 0, 1.21, 1.52, 2.55, .57, .14, "ink")
end

local function toilet(parent, x, y, z)
	local b = kit(parent, "Restroom stall", x, y, z, 180)
	b("Floor mount", 0, .72, .17, 1.26, 1.44, 1.49, "white", true)
	b("Bowl", 0, 1.52, .24, 1.88, .58, 2.32, "white", true, Enum.PartType.Ball)
	b("Seat inset", 0, 1.79, .36, 1.30, .12, 1.64, "plinth", false, Enum.PartType.Ball)
	b("Cistern", 0, 2.17, -.87, 1.7, 2.01, .67, "white", true)
	b("Divider", 2.55, 3.65, .5, .25, 6.4, 5.2, "teal", true)
	b("Divider foot", 2.55, .24, 2.39, .30, .48, .30, "metal")
	b("Open stall door", 1.76, 3.65, 3.46, 1.88, 6.0, .16, "teal", true, nil,
		CFrame.Angles(0, math.rad(30), 0))
end

local function vanity(parent, x, y, z, yaw)
	local b = kit(parent, "Wash station", x, y, z, yaw)
	b("Cabinet", 0, 1.50, 0, 8.2, 3, 2.44, "teal", true)
	b("Counter", 0, 3.14, 0, 8.4, .28, 2.54, "white", true)
	b("Vanity backsplash", 0, 5.05, -1.12, 8.2, 3.54, .21, "white", true)
	b("Mirror", 0, 5.37, -.97, 7.6, 2.95, .17, "glass")
	for _, dx in {-2.07, 2.07} do
		b("Basin", dx, 3.289, .12, 2.30, .018, 1.58, "plinth", false, Enum.PartType.Ball)
		b("Tap stem", dx, 3.61, -.69, .14, .65, .14, "metal")
		b("Tap spout", dx, 3.87, -.47, .16, .13, .44, "metal")
	end
end

local function downlight(p, brightness, range)
	local source = container("SurfaceLight", "Warm white downlight", p)
	source.Face = Enum.NormalId.Bottom
	source.Angle = 133
	source.Range = range
	source.Brightness = brightness
	source.Color = color(0xFFF2DF)
	source.Shadows = false
end

local function pendant(parent, x, ceilingY, z, w, drop, power)
	local b = kit(parent, "Suspended linear fixture", x, ceilingY, z)
	for _, side in {-1, 1} do
		b("Suspension", side*w*.37, -drop/2, 0, .09, drop, .09, "metal")
	end
	b("Shade", 0, -drop-.18, 0, w, .36, 1.46, "metal")
	local lens = b("Diffuser", 0, -drop-.405, 0, w-.24, .09, 1.25, "lamp")
	if power then downlight(lens, power, 42) end
end

local function zone(parent, name, y, x, z, w, d, key)
	local group = container("Folder", name, parent)
	block(group, "Inset floor finish", x, y+.023, z, w, .046, d, key or "carpet")
	return group
end

local function doorTrim(parent, x, y, z, width)
	for _, side in {-1, 1} do
		block(parent, "Teal door jamb", x+side*(width/2+.18), y+5.21, z, .52, 10.42, 1.34, "teal")
	end
	block(parent, "Teal lintel", x, y+10.68, z, width+.88, .52, 1.34, "teal")
end

local function wallPanels(parent, y, xs, z)
	for i, x in xs do
		block(parent, "Acoustic backing", x, y+5.0, z, 5, 7.7, .20, i%2 == 0 and "teal" or "carpet")
		for _, dx in {-1.52, 0, 1.52} do
			block(parent, "Oak acoustic batten", x+dx, y+5.0, z+.13, .22, 7.35, .10, "oak")
		end
	end
end

-- Preserve the installed cutover and its hand-fitted details. Only the old
-- placeholder furniture is replaced. The mapping recognizes V1 finishes; names
-- take priority where a V2 finish was changed to a different native material.
local shellFinishes = {
	[0x7E493D]="brick", [0x666863]="plinth", [0xB2AC99]="trim", [0xD3D1BD]="wall",
	[0x4D6F68]="teal", [0xA2A496]="terrazzo", [0x82958F]="tile", [0x414749]="roof",
	[0x313F40]="metal", [0x7D9EA6]="glass", [0xEFE9CB]="lamp",
}
local byName = {["Concrete slab edge"]="trim", ["Concrete sill"]="trim",
	["Foundation slab"]="terrazzo", ["Glazing"]="glass", ["Ceiling luminaire"]="lamp"}
for _, entry in school:GetChildren() do
	if entry == design then continue end
	for _, p in entry:GetDescendants() do
		if not p:IsA("BasePart") then continue end
		if p.Parent.Name == "Furnishings" then continue end
		local c = p.Color
		local hex = math.round(c.R*255)*65536 + math.round(c.G*255)*256 + math.round(c.B*255)
		local key = byName[p.Name] or shellFinishes[hex]
		if key then finish(p, key) end
		if p.Name == "Concrete slab edge" then
			-- Pull each decorative band clear of the slab's coplanar top and
			-- underside while retaining its bearing against the façade.
			p.Size = vector(p.Size.X, 1.21, p.Size.Z)
		elseif p.Name == "South lobby flooring" and entry.Name == "Third Floor" then
			-- The third level stops before the lower south lobby projection.
			p.Size = vector(p.Size.X, p.Size.Y, 38.6)
			p.CFrame = CFrame.new(p.Position.X, p.Position.Y, 269.30)
		elseif p.Name == "North court landing" or p.Name == "South court landing"
				or p.Name == "North aid landing" then
			-- The original paving supplies the visible surface. Keep the
			-- support volume below it for approaches and cache placement.
			p.Transparency = 1
			p.CastShadow = false
		elseif p.Name == "Ceiling luminaire" then
			local x, z = p.Position.X, p.Position.Z
			local libraryStrip = entry.Name == "Ground Floor" and math.abs(x-103)<.2 and math.abs(z-292)<.2
			local hallStrip = math.abs(x+115)<.2 and math.abs(z-231)<.2
			if libraryStrip or hallStrip then
				p:Destroy() -- replaced by the suspended room or hall fixture
				continue
			end
			p.CastShadow = false
			for _, source in p:GetChildren() do
				if source:IsA("SurfaceLight") then
					source.Color = color(0xFFF2DF)
					source.Brightness = 1.08
					source.Range = 36
					source.Angle = 130
					source.Shadows = false
				end
			end
		elseif p.Name == "Glazing" then
			p.Transparency = .43
			p.CastShadow = false
			local acrossX = p.Size.X > p.Size.Z
			local size = acrossX and vector(.23, p.Size.Y, .42) or vector(.42, p.Size.Y, .23)
			part(exterior, "Window mullion", p.CFrame, size, "metal")
			-- Hood breaks the brick plane and shades the inset ribbon glazing.
			local x, z = p.Position.X, p.Position.Z
			local facesCourt = (z >= 73 and z <= 138 and x < 94) or (z >= 290 and x < 48)
			if facesCourt then
				local sizeHood = acrossX and vector(p.Size.X + 1.65, .33, 2.96)
					or vector(2.96, .33, p.Size.Z + 1.65)
				part(exterior, "Precast window hood", p.CFrame + vector(0, p.Size.Y/2 + .61, 0),
					sizeHood, "trim")
			end
		end
	end
	local old = entry:FindFirstChild("Furnishings")
	if old then old:Destroy() end
end

-- Shared visual language at both court entries, above the existing canopy and doors.
sign(exterior, "ALDERBANK", "RESEARCH & TECHNOLOGY", -112, ground+15.15, 320.18, 28, 3.05, 0)
local campus = workspace:FindFirstChild("AlderbankCampus")
local arcade = campus and campus:FindFirstChild("CentralCourtArcade")
if arcade then
	for _, label in arcade:GetDescendants() do
		if label:IsA("TextLabel") and label.Text == "ALDERBANK COMMONS" then
			label.Text = "ALDERBANK RESEARCH & TECHNOLOGY"
		end
	end
end
for _, entry in {{-115, 136, -1}, {-112, 320, 1}} do
	local x, z, side = table.unpack(entry)
	for _, dx in {-18, 18} do
		block(exterior, "Precast portal surround", x+dx, ground+6, z+side*.20, 1.5, 12, .58, "trim")
	end
end
for _, bay in {{-174, 136, 16}, {-55, 136, 15}, {-136, 320, 14}, {-88, 320, 14}} do
	local x, z, h = table.unpack(bay)
	local facing = z == 136 and -1 or 1
	block(exterior, "Masonry reveal", x, ground+19.55+h/2, z+facing*.15, 1.18, h, .48, "warmBrick")
end

-- Library. Leave the existing z=256 and z=328 door runs and the x=165
-- crossovers clear. The circulation spine separates the stacks from reading.
local library = zone(groundFloor, "Technical library", ground, 103, 294, 87, 58)
sign(library, "TECHNICAL LIBRARY", "01  /  RECORDS & REFERENCE", 142, ground+12, 255.29, 14, 2.20, 180)
sign(library, "READING ROOM", "TECHNICAL COLLECTION", 113, ground+12.0, 327.29, 13, 2.05, 180)
doorTrim(library, 80, ground, 256, 12)
doorTrim(library, 142, ground, 256, 13)
doorTrim(library, 113, ground, 328, 13)
wallPanels(library, ground, {93, 99, 105, 111, 117, 123}, 256.70)
block(library, "Reading ceiling raft", 106, second-1.48, 305, 52, .26, 14.5, "ceiling")
for index, x in {90, 103, 116, 129} do shelf(library, x, ground, 264, 0, index) end
for index, x in {86, 99, 112} do shelf(library, x, ground, 279, 0, index+4) end
for _, pair in {{91, 306}, {120, 306}} do
	local x, z = table.unpack(pair)
	tableKit(library, x, ground, z, 14, 6.6, 0, "Reading table")
	for _, dx in {-3.9, 3.9} do
		chair(library, x+dx, ground, z-5.2, 0)
		chair(library, x+dx, ground, z+5.2, 180)
	end
	pendant(library, x, second-1.61, z, 11, 4.59, 1.50)
end
for _, z in {286, 300, 314} do
	tableKit(library, 150, ground, z, 7.4, 4.0, -90, "Workstation")
	chair(library, 145.6, ground, z, 90)
end
pendant(library, 104, second-1.35, 274, 14, 3.2, 1.30)
plant(library, 66, ground, 317, 1.2)
bench(library, 64, ground, 294, 90, 8)

-- West lab retains the chest and the cross-room aisle at z=170. The east lab
-- uses a paired bench layout, with the bot home around x=20/z=170 kept clear.
local westLab = zone(groundFloor, "Materials laboratory", ground, -200, 173, 51, 63, "terrazzo")
sign(westLab, "MATERIALS LAB", "01  /  CHARACTERIZATION", -209, ground+12.0, 210.70, 12.5, 2, 0)
for _, x in {-214, -188} do
	tableKit(westLab, x, ground, 149, 14, 5.6, 0, "Lab bench")
	chair(westLab, x, ground, 153.8, 180)
end
tableKit(westLab, -199, ground, 191, 15, 7.0, 180, "Lab bench")
cabinet(westLab, -183, ground, 204, 180, true)
board(westLab, -190, ground, 208.95, 180, false)
pendant(westLab, -202, second-1.35, 150, 16, 3.4, 1.45)
pendant(westLab, -200, second-1.35, 190, 13, 4.1, 1.42)
local systems = zone(groundFloor, "Systems laboratory", ground, 12, 174, 53, 65, "terrazzo")
sign(systems, "SYSTEMS LAB", "01  /  INSTRUMENTATION", 28, ground+12, 210.70, 12, 2, 0)
for _, z in {149, 191} do
	tableKit(systems, 4, ground, z, 17, 5.6, z == 149 and 0 or 180, "Lab bench")
	pendant(systems, 4, second-1.35, z, 13, 3.65, 1.42)
end
cabinet(systems, 37, ground, 201, -90, true)
board(systems, -24.97, ground, 190, 90, false)

local followUp = zone(secondFloor, "Project workshop", second, -203, 174, 43, 59, "terrazzo")
sign(followUp, "PROJECT WORKSHOP", "02  /  PROTOTYPE DEVELOPMENT", -209, second+12, 210.70, 17, 2.10, 0)
for _, x in {-215, -189} do
	tableKit(followUp, x, second, 151, 13, 6, 0, "Lab bench")
	chair(followUp, x, second, 156, 180)
end
tableKit(followUp, -200, second, 189, 13, 5.8, 180, "Workstation")
cabinet(followUp, -181, second, 200, 180, true)
board(followUp, -190, second, 208.95, 180, false)
pendant(followUp, -202, third-1.35, 151, 15, 3.4, 1.42)
pendant(followUp, -200, third-1.35, 189, 12, 3.55, 1.32)

-- Enclosed office, conference and lounge layouts are kept in separate bays.
local office = zone(groundFloor, "Research administration", ground, -255, 355, 47, 55)
sign(office, "ADMINISTRATION", "01  /  RECEPTION & RECORDS", -255, ground+12, 325.29, 17, 2.1, 180)
doorTrim(office, -255, ground, 326, 11)
wallPanels(office, ground, {-277, -271, -265}, 326.70)
tableKit(office, -263, ground, 346, 11.4, 4.6, 180, "Workstation")
chair(office, -263, ground, 341, 0)
tableKit(office, -269, ground, 365, 8.4, 4.3, 90, "Workstation")
chair(office, -264.2, ground, 365, -90)
for _, x in {-270, -264, -258} do cabinet(office, x, ground, 381, 180, true) end
cabinet(office, -239, ground, 341, 0, false)
board(office, -226.05, ground, 352, -90, true)
plant(office, -236, ground, 389, 1.15)
pendant(office, -253, second-1.35, 353, 14, 4, 1.38)

local conference = zone(thirdFloor, "Conference room", third, -255, 356, 46, 53)
sign(conference, "CONFERENCE", "03  /  PROJECT REVIEW", -255, third+12, 325.29, 15, 2.1, 180)
doorTrim(conference, -255, third, 326, 11)
wallPanels(conference, third, {-277, -271, -265}, 326.70)
tableKit(conference, -254, third, 352, 19, 8, 0, "Conference table")
for _, x in {-260, -254, -248} do
	chair(conference, x, third, 346.2, 0)
	chair(conference, x, third, 357.8, 180)
end
board(conference, -226.05, third, 352, -90, false)
cabinet(conference, -273, third, 374, 90, false)
plant(conference, -236, third, 383, 1.15)
pendant(conference, -254, roof-1.35, 352, 16, 4.15, 1.52)

local lounge = zone(groundFloor, "Staff lounge", ground, -201, 378, 34, 31)
sign(lounge, "STAFF LOUNGE", "01  /  BREAK AREA", -192, ground+12, 357.29, 13, 2, 180)
bench(lounge, -204, ground, 388, 180, 9)
bench(lounge, -188, ground, 379, -90, 8)
tableKit(lounge, -204, ground, 374, 8.2, 4.5, 0, "Break table")
chair(lounge, -204, ground, 378.5, 180, "rust")
cabinet(lounge, -184, ground, 367, -90, false)
bin(lounge, -216, ground, 386)
plant(lounge, -184, ground, 386, 1.12)
pendant(lounge, -201, second-1.35, 375, 9, 4.2, 1.35)

local wash = zone(groundFloor, "Restrooms", ground, -37, 372, 47, 37, "tile")
sign(wash, "RESTROOMS", "01  /  FACILITIES", -7.28, ground+12, 374, 11, 2, 90)
for _, x in {-48, -40, -32} do toilet(wash, x, ground, 385.0) end
block(wash, "Privacy return", -54, ground+3.55, 375, .25, 7.1, 12, "teal", true)
block(wash, "Stall service wall", -40, ground+3.75, 387.0, 25.0, 7.5, .42, "wall", true)
vanity(wash, -56, ground, 363, 90)
bin(wash, -57, ground, 369)
pendant(wash, -39, second-1.35, 372, 9, 3.15, 1.52)

-- Common rooms use shallow side pockets. Cache line-of-sight and the middle
-- of each hall are left clear on all three levels.
for _, level in {{groundFloor, ground, second, "01"}, {secondFloor, second, third, "02"},
		{thirdFloor, third, roof, "03"}} do
	local parent, y, nextY, number = table.unpack(level)
	local commons = container("Folder", "Hall and wayfinding", parent)
	block(commons, "Ceiling light trough", -114, nextY-1.43, 231, 56, .16, 9, "ceiling")
	-- Keep the trough and lens vertically separate.
	pendant(commons, -114, nextY-1.51, 232, 17, 2.28, 1.10)
	for _, spec in {{-132, 215, 0}, {-89, 215, 0}, {-132, 246, 180}} do
		bench(commons, spec[1], y+.035, spec[2], spec[3], 9.4)
	end
	plant(commons, -141, y+.035, 218, 1.12)
	plant(commons, -84, y+.035, 245, 1.14)
	bin(commons, -140, y+.035, 245)
	sign(commons, number .. "  |  ALDERBANK", "RESEARCH & TECHNOLOGY", -97.8, y+12, 220, 15, 2.35, 0)
	local rodTop, rodBottom = nextY-1.35, y+13.175
	for _, dx in {-6.15, 6.15} do
		block(commons, "Wayfinding suspension", -97.8+dx, (rodTop+rodBottom)/2, 220,
			.12, rodTop-rodBottom, .12, "metal")
	end
	sign(commons, "WEST STAIR", number .. "  /  CENTRAL HALL", -273, y+12.0, 250.26, 11, 2, 180)
	sign(commons, "EAST STAIR", number .. "  /  CENTRAL HALL", 15.3, y+12.0, 250.26, 11, 2, 180)
	for _, square in {{-142, 210.75}, {-80.8, 210.75}, {-143, 250.25}, {-80.8, 250.25}} do
		block(commons, "Acoustic wall panel", square[1], y+6.2, square[2], 1.15, 4.8, .20, "teal")
	end
end
local eastCommon = container("Folder", "East gallery", groundFloor)
vending(eastCommon, 196, ground+.035, 252.0, 180)
vending(eastCommon, 202, ground+.035, 252.0, 180)
bin(eastCommon, 207.4, ground+.035, 252)
bench(eastCommon, 248, ground+.035, 252, 180, 12)
plant(eastCommon, 258, ground+.035, 251, 1.2)
sign(eastCommon, "EAST GALLERY", "ARCHIVES  /  COLLABORATION", 198, ground+10.7, 255.25, 18, 2.7, 180)
sign(eastCommon, "LIBRARY", "01  /  EAST ANNEX", 80, ground+12, 255.29, 13, 2.05, 180)

-- Global diffuse fill supports dark corners and lower quality levels, while
-- local downlights add definition without multiplying dynamic shadow maps.
lighting.ClockTime = 14.35
lighting.Brightness = 2.12
lighting.ExposureCompensation = -.035
lighting.Ambient = color(0x858483)
lighting.OutdoorAmbient = color(0x969A9F)
lighting.EnvironmentDiffuseScale = .40
lighting.EnvironmentSpecularScale = .27
lighting.ShadowSoftness = .32
for _, name in {"Bloom", "DepthOfField", "SunRays"} do
	local effect = lighting:FindFirstChild(name)
	if effect then effect.Enabled = false end
end
local air = lighting:FindFirstChild("AlderbankAir")
if air and air:IsA("Atmosphere") then
	air.Density = .17
	air.Haze = .36
	air.Glare = 0
end
local grade = lighting:FindFirstChild("AlderbankGrade")
if grade and grade:IsA("ColorCorrectionEffect") then
	grade.Brightness = .012
	grade.Contrast = .02
	grade.Saturation = -.045
	grade.TintColor = color(0xFFF8EF)
end

return string.format("Baked %d native instances into %s", #design:GetDescendants(), design:GetFullName())
