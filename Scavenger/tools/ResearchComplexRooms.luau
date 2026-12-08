-- Bake the reading room and training interiors into the existing Studio place.
assert(not game:GetService("RunService"):IsRunning(), "Run in Studio Edit mode")
local school = workspace["School Reconstruction"]
local fitOut = school["Research Complex V2"]
assert(not school:FindFirstChild("Room Furnishings"), "Room furnishings are already installed")

local names = {"Ground Floor", "Second Floor", "Third Floor"}
local heights = {-125.2415, -105.8413, -86.4411}
local rgb = Color3.fromRGB
local library = fitOut["Ground Floor"]["Technical library"]
local chair = library.Chair
local tableModel = library["Reading table"]
local support = tableModel.Support
local bench = fitOut["Second Floor"]["Project workshop"]["Lab bench"]
local palettes = {
	seminar = {top = rgb(167, 135, 97), seat = rgb(68, 101, 96)},
	practical = {top = rgb(221, 216, 205), seat = rgb(69, 89, 92)},
	review = {top = rgb(134, 108, 84), seat = rgb(132, 82, 68)},
}

-- Entries are furniture islands. Several large open rooms have two islands.
-- The coordinates are independent of the door and wall geometry.
local plans = {
	{
		{"Field methods", -246, 105, 180, "practical"},
		{"Materials seminar", -197, 105, 180, "seminar"},
		{"Survey techniques", -32, 104, 180, "review"},
		{"Lab orientation", 57, 104, 180, "practical"},
		{"Design fundamentals", -255, 168, 0, "seminar"},
		{"Systems demonstrations", 72, 177, 0, "practical"},
		{"Technical drawing", 149, 174, 0, "review", true},
		{"Applied measurement", 242, 175, 0, "practical"},
		{"Records training", -199, 316, 90, "seminar"},
		{"Field logistics", -44, 309, 90, "review", true},
		{"Equipment induction", 25, 318, -90, "practical"},
		{"Project briefing", 22, 382, 180, "seminar", true},
		{"Training hall west", 194, 301, 90, "practical"},
		{"Training hall east", 244, 301, -90, "review"},
	},
	{
		{"Workshop theory", -246, 104, 180, "review"},
		{"Model studies", -196, 104, 180, "practical"},
		{"Technical writing", -32, 104, 180, "seminar"},
		{"Calibration methods", 56, 103, 180, "practical"},
		{"Project planning", -255, 169, 0, "seminar"},
		{"Systems seminar", 10, 168, 0, "practical"},
		{"Data interpretation", 77, 170, 180, "seminar"},
		{"Documentation lab", 149, 173, 0, "review", true},
		{"Spatial studies", 241, 175, 0, "seminar"},
		{"Research methods", 108, 291, 180, "review"},
		{"Study skills", 103, 350, 180, "seminar"},
		{"Demonstration hall west", 194, 303, 90, "practical"},
		{"Demonstration hall east", 242, 340, -90, "practical"},
		{"Archive methods", -201, 312, 90, "review"},
		{"Project communications", -255, 367, 180, "seminar"},
		{"Planning tutorial", -202, 380, 90, "review", true},
		{"Process mapping", -42, 311, 90, "practical", true},
		{"Technical review", 25, 321, -90, "review"},
		{"Records practicum", -40, 369, 180, "seminar"},
		{"Design tutorial", 24, 383, 180, "practical", true},
	},
	{
		{"Design studio", -255, 167, 0, "practical"},
		{"Case studies", -198, 170, 0, "seminar"},
		{"Systems review", 10, 170, 0, "review"},
		{"Project documentation", -201, 311, 90, "seminar"},
		{"Review tutorial", -202, 380, 90, "review", true},
		{"Logistics seminar", -43, 311, 90, "seminar", true},
		{"Applied research", 25, 322, -90, "practical"},
		{"Project analysis", -40, 367, 180, "review"},
		{"Methods tutorial", 24, 383, 180, "seminar", true},
	},
}

local folder = Instance.new("Folder")
folder.Name = "Room Furnishings"
local rootOverlap = OverlapParams.new()
rootOverlap.FilterType = Enum.RaycastFilterType.Include
rootOverlap.FilterDescendantsInstances = {school, workspace.ScavengerMap}
rootOverlap.RespectCanCollide = true

local doors = table.create(#names)
local floorRay = table.create(#names)
local ceilingRay = RaycastParams.new()
ceilingRay.FilterType = Enum.RaycastFilterType.Include
ceilingRay.FilterDescendantsInstances = {school["Second Floor"].Structure, school["Third Floor"].Structure, school.Roofs}
ceilingRay.RespectCanCollide = true
for index, level in names do
	doors[index] = {}
	for _, p in school[level]["Interior walls"]:GetChildren() do
		if not p.Name:match(" header$") then continue end
		local acrossX = p.Size.X > p.Size.Z
		doors[index][#doors[index]+1] = {
			frame = p.CFrame,
			size = acrossX and Vector3.new(p.Size.X + 2, 1, 24)
				or Vector3.new(24, 1, p.Size.Z + 2),
		}
	end
	local ray = RaycastParams.new()
	ray.FilterType = Enum.RaycastFilterType.Include
	ray.FilterDescendantsInstances = {school[level].Structure}
	ray.RespectCanCollide = true
	floorRay[index] = ray
end

local function footprintClear(frame, size, floorIndex)
	local hx = (math.abs(frame.RightVector.X) * size.X + math.abs(frame.LookVector.X) * size.Z) / 2
	local hz = (math.abs(frame.RightVector.Z) * size.X + math.abs(frame.LookVector.Z) * size.Z) / 2
	local x, z = frame.Position.X, frame.Position.Z
	for _, door in doors[floorIndex] do
		local p = door.frame.Position
		if math.abs(x-p.X) < hx+door.size.X/2 and math.abs(z-p.Z) < hz+door.size.Z/2 then return false end
	end
	if #workspace:GetPartBoundsInBox(frame + Vector3.yAxis*2.75, Vector3.new(size.X, 5, size.Z), rootOverlap) > 0 then
		return false
	end
	for _, offset in {Vector3.zero, Vector3.new(hx-.2,0,hz-.2), Vector3.new(-hx+.2,0,hz-.2),
		Vector3.new(hx-.2,0,-hz+.2), Vector3.new(-hx+.2,0,-hz+.2)} do
		local hit = workspace:Raycast(frame.Position + offset + Vector3.yAxis, -Vector3.yAxis*1.25, floorRay[floorIndex])
		if not hit or math.abs(hit.Position.Y-frame.Position.Y) > .05 then return false end
	end
	return true
end

local function copyPart(parent, template, name, frame, size, color)
	local part = template:Clone()
	part:ClearAllChildren()
	part.Name = name
	part.CFrame = frame
	part.Size = size
	part.Color = color
	part.CastShadow = false
	part.Parent = parent
	return part
end

local function seat(room, at, color, stool)
	local base = stool and Vector3.new(.82,1.68,.82) or Vector3.new(1.02,1.68,1.02)
	copyPart(room, chair.Pedestal, "Chair pedestal", at*CFrame.new(0,.84,0), base, chair.Pedestal.Color)
	copyPart(room, chair.Seat, "Chair seat", at*CFrame.new(0,1.87,0), chair.Seat.Size, color)
	if not stool then
		copyPart(room, chair.Back, "Chair back", at*CFrame.new(0,2.83,-1), chair.Back.Size, color)
	end
end

local function desk(room, at, width, style)
	local top = style == "practical" and bench.Worktop or tableModel.Worktop
	local palette = palettes[style]
	copyPart(room, top, "Shared worktop", at*CFrame.new(0,3.35,0), Vector3.new(width,.38,3.8), palette.top)
	for _, side in {-1,1} do
		copyPart(room, support, "Worktop support", at*CFrame.new(side*(width/2-.75),1.58,0),
			Vector3.new(.52,3.16,3.08), support.Color)
		seat(room, at*CFrame.new(side*2.05,0,3.55)*CFrame.Angles(0,math.pi,0), palette.seat, style == "practical")
	end
end

local boardTemplate = fitOut["Second Floor"]["Project workshop"]["Project whiteboard"]
local function teachingBoard(room, at, title)
	local back = copyPart(room, boardTemplate.Frame, "Teaching board frame", at*CFrame.new(0,5.1,0),
		Vector3.new(9.2,3.45,.26), rgb(57, 65, 65))
	local board = copyPart(room, boardTemplate.Inlay, "Teaching board", at*CFrame.new(0,5.1,.16),
		Vector3.new(8.83,3.10,.075), rgb(225,220,208))
	local stand = copyPart(room, chair.Pedestal, "Board stand", at*CFrame.new(0,1.74,0),
		Vector3.new(.68,3.48,.49), back.Color)
	copyPart(room, chair.Base, "Board foot", at*CFrame.new(0,.08,0),
		Vector3.new(3.3,.16,1.4), stand.Color)
	local graphics = boardTemplate.Inlay["Printed graphics"]:Clone()
	graphics.MaxDistance = 48
	for _, line in graphics:GetChildren() do
		if line.Font == Enum.Font.GothamBold then
			line.Text = title
			line.Position = UDim2.fromScale(.09,.26)
			line.Size = UDim2.fromScale(.82,.48)
		else
			line:Destroy()
		end
	end
	graphics.Parent = board
end

local lightTemplate = school["Ground Floor"].Lighting["Ceiling luminaire"]
local lensSize = Vector3.new(7.8,.32,1.8)
local function fixtureCenter(level, point)
	for _, offset in {Vector3.zero, Vector3.zAxis*4, -Vector3.zAxis*4, Vector3.xAxis*4, -Vector3.xAxis*4} do
		local hit = workspace:Raycast(point + offset + Vector3.yAxis*6, Vector3.yAxis*20, ceilingRay)
		if not hit or hit.Position.Y-point.Y <= 12 then continue end
		local center = hit.Position - Vector3.yAxis*lensSize.Y/2
		local blocked = false
		for _, fixture in school[level].Lighting:GetChildren() do
			if not fixture:IsA("BasePart") then continue end
			local delta = center - fixture.Position
			local half = (lensSize + fixture.Size)/2
			if math.abs(delta.X) < half.X+.1 and math.abs(delta.Y) < half.Y
				and math.abs(delta.Z) < half.Z+.1 then
				blocked = true
				break
			end
		end
		if not blocked then return center end
	end
end

local function lightRoom(room, level, point, force)
	for _, p in school[level].Lighting:GetChildren() do
		if force or not p:IsA("BasePart") or (Vector3.new(p.Position.X,point.Y,p.Position.Z)-point).Magnitude > 19 then continue end
		local light = p:FindFirstChildWhichIsA("Light")
		if light and light.Enabled then return end
	end
	local center = assert(fixtureCenter(level, point), "Missing open ceiling for " .. room.Name)
	local lens = copyPart(room, lightTemplate, "Flush ceiling light", CFrame.new(center), lensSize, rgb(255,243,224))
	local light = Instance.new("SurfaceLight")
	light.Name = "Warm classroom fill"
	light.Color = rgb(255,246,230)
	light.Brightness = force and 1.7 or 1.05
	light.Range = 36
	light.Angle = 140
	light.Face = Enum.NormalId.Bottom
	light.Shadows = false
	light.Parent = lens
end

local roomCount = 0
for index, level in names do
	local floor = Instance.new("Folder")
	floor.Name = level
	floor.Parent = folder
	for _, spec in plans[index] do
		local title, x, z, yaw, style, compact = table.unpack(spec)
		local origin = CFrame.new(x,heights[index],z)*CFrame.Angles(0,math.rad(yaw),0)
		local chosen
		for _, offset in {Vector3.zero, Vector3.new(0,0,4), Vector3.new(0,0,-4),
			Vector3.new(4,0,0), Vector3.new(-4,0,0), Vector3.new(0,0,8), Vector3.new(0,0,-8)} do
			local probe = origin*CFrame.new(offset)
			local tableSpan = compact and 8.8 or 19.8
			if footprintClear(probe*CFrame.new(0,0,1.35), Vector3.new(tableSpan,1,8), index)
				and footprintClear(probe*CFrame.new(0,0,-7.25), Vector3.new(9.3,1,1.45), index) then
				chosen = probe
				break
			end
		end
		assert(chosen, "No clear classroom furniture island for " .. title)
		local room = Instance.new("Model")
		room.Name = title
		for _, offset in (compact and {0} or {-5.75,5.75}) do
			desk(room, chosen*CFrame.new(offset,0,0), compact and 8.6 or 8.1, style)
		end
		teachingBoard(room, chosen*CFrame.new(0,0,-7.25), title)
		lightRoom(room, level, chosen.Position, false)
		room:SetAttribute("Aisle", (chosen*CFrame.new(0,0,-4.4)).Position)
		room.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		room.Parent = floor
		roomCount += 1
	end
end

local room = Instance.new("Model")
room.Name = "Reading Room"
local y = heights[1]
for _, x in {86, 139} do
	local at = CFrame.new(x,y,352)
	assert(footprintClear(at,Vector3.new(16,1,14),1), "Reading table zone is obstructed")
	copyPart(room, tableModel.Worktop, "Reading table", at*CFrame.new(0,3.35,0),
		tableModel.Worktop.Size, tableModel.Worktop.Color)
	for _, side in {-1,1} do
		copyPart(room, support, "Reading table support", at*CFrame.new(side*6.25,1.58,0), support.Size, support.Color)
		for _, column in {-3.8,3.8} do
			local angle = side > 0 and math.pi or 0
			seat(room, at*CFrame.new(column,0,side*5.1)*CFrame.Angles(0,angle,0), palettes.seminar.seat)
		end
	end
	local notebook = tableModel["Reference notebook"]
	copyPart(room, notebook, "Reading notebook", at*CFrame.new(2.3,3.585,-.5), notebook.Size, notebook.Color)
	lightRoom(room, names[1], at.Position, true)
end
local shelves = library["Technical stacks"]
local back = shelves["Back panel"]
for _, x in {84, 138} do
	local at = CFrame.new(x,y,333.1)
	assert(footprintClear(at,Vector3.new(8.7,1,2.2),1), "Reading shelf zone is obstructed")
	local stack = shelves:Clone()
	stack:PivotTo(at*CFrame.new(0,4.05,-.92)*back.CFrame:ToObjectSpace(shelves:GetPivot()))
	stack.Parent = room
end
room:SetAttribute("Aisle", Vector3.new(113,y,350))
room.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
room.Parent = folder[names[1]]

folder.Parent = school
return {classroomIslands = roomCount, totalInstances = #folder:GetDescendants()}
