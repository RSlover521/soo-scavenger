-- Edit-mode furnishing bake. Install beside InteriorAssets and use a fresh
-- ModuleScript when switching between AuditOnly and installation.
assert(not game:GetService("RunService"):IsRunning(), "Run in Studio Edit mode")

local Assets = require(script.Parent.InteriorAssets)
local palette = Assets.palette
local school = workspace["School Reconstruction"]
local fitOut = school["Research Complex V2"]
local legacy = school["Room Furnishings"]
local storage = game:GetService("ServerStorage")
local archiveName = "V7 Interior Archive"
local auditOnly = script:GetAttribute("AuditOnly") == true
local floors = {"Ground Floor", "Second Floor", "Third Floor"}
local expected = {12,20,9}
local plans = {
	{
		["Field methods"]="field", ["Materials seminar"]="samples", ["Survey techniques"]="drafting",
		["Lab orientation"]="samples", ["Design fundamentals"]="drafting", ["Systems demonstrations"]="signal",
		["Technical drawing"]="drafting", ["Applied measurement"]="calibration", ["Records training"]="records",
		["Field logistics"]="field", ["Training hall west"]="samples", ["Training hall east"]="signal",
	},
	{
		["Workshop theory"]="calibration", ["Model studies"]="drafting", ["Technical writing"]="writing",
		["Calibration methods"]="calibration", ["Project planning"]="review", ["Systems seminar"]="signal",
		["Data interpretation"]="analysis", ["Documentation lab"]="records", ["Spatial studies"]="drafting",
		["Research methods"]="analysis", ["Study skills"]="writing", ["Demonstration hall west"]="samples",
		["Demonstration hall east"]="signal", ["Archive methods"]="records", ["Project communications"]="review",
		["Planning tutorial"]="review", ["Process mapping"]="drafting", ["Technical review"]="review",
		["Records practicum"]="records", ["Design tutorial"]="drafting",
	},
	{
		["Design studio"]="drafting", ["Case studies"]="writing", ["Systems review"]="signal",
		["Project documentation"]="records", ["Review tutorial"]="review", ["Logistics seminar"]="field",
		["Applied research"]="samples", ["Project analysis"]="analysis", ["Methods tutorial"]="calibration",
	},
}

local function style(finish, accent, upholstery, light)
	return {finish=finish, accent=accent, upholstery=upholstery or accent,
		light=light or Color3.fromRGB(245,236,220)}
end

local rgb = Color3.fromRGB
local profiles = {
	field={style(palette.steel,palette.amber,palette.navy),"equipment","records","shelves","visitorChair"},
	samples={style(palette.cream,palette.teal),"sampleBench","equipment","samples","chair"},
	drafting={style(palette.oak,palette.rust),"drafting","folios","credenza","visitorChair"},
	signal={style(rgb(155,170,177),rgb(99,155,208),rgb(51,74,104)),"signal","equipment","shelves","chair"},
	calibration={style(palette.cream,palette.amber,palette.navy),"fixture","equipment","samples","chair"},
	records={style(palette.oak,palette.moss),"records","folios","books","visitorChair"},
	writing={style(palette.oak,palette.navy),"reading","folios","books","visitorChair"},
	review={style(palette.oak,palette.teal),"folios","reading","display","visitorChair"},
	analysis={style(rgb(167,180,178),palette.cyan,palette.teal),"analysis","drafting","credenza","chair"},
}

local names = {
	["Shared worktop"]=true, ["Worktop support"]=true, ["Chair seat"]=true, ["Chair back"]=true,
	["Chair pedestal"]=true, ["Teaching board frame"]=true, ["Teaching board"]=true, ["Board stand"]=true,
	["Board foot"]=true, ["Reading table"]=true, ["Reading table support"]=true, ["Reading notebook"]=true,
	["Technical stacks"]=true,
}

local function firstParts(parent, name)
	local parts = {}
	for _, child in parent:GetChildren() do
		if child.Name == name and child:IsA("BasePart") then table.insert(parts,child) end
	end
	table.sort(parts,function(a,b)
		if a.Position.X == b.Position.X then return a.Position.Z < b.Position.Z end
		return a.Position.X < b.Position.X
	end)
	return parts
end

local function floorFrame(part, offset)
	return part.CFrame * CFrame.new(0,-offset,0)
end

local stageList = {}
local function stage(floor, name, parent, newRoom)
	local root = Instance.new("Model")
	root.Name = "V7 Furnishings"
	local entry = {floor=floor, name=name, parent=parent, newRoom=newRoom, root=root, retired={},
		assetFloors={}, issues={}, parts=0, lights=0, colliders=0}
	table.insert(stageList,entry)
	return entry
end

local function add(entry, asset, at, colors, options, mounted)
	local model = Instance.new("Model")
	model.Name = asset
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model.WorldPivot = CFrame.identity
	Assets[asset](model,colors,options or {})
	model:PivotTo(at)
	model.Parent = entry.root
	if not mounted then entry.assetFloors[model] = at.Position.Y end
end

local function retire(entry, child)
	for _, object in child:GetDescendants() do
		assert(not (object:IsA("LuaSourceContainer") or object:IsA("ProximityPrompt")
			or object:IsA("ClickDetector") or object:IsA("RemoteEvent") or object:IsA("RemoteFunction")),
			"Interactive descendant of " .. child:GetFullName())
	end
	table.insert(entry.retired,child)
end

local function worktop(entry, family, at, colors, width)
	if family == "reading" then
		add(entry,"archiveTable",at,colors,{width=width})
	elseif family == "records" then
		add(entry,"intakeDesk",at,colors,{width=math.max(width,8.6),title="DOCUMENT INDEX"})
	elseif family == "sampleBench" or family == "fixture" then
		add(entry,"bench",at,colors,{width=math.max(width,9.6),prep=true,fixture=family=="fixture",
			lit=entry.name=="Equipment induction"})
	elseif family == "signal" then
		add(entry,"projectTable",at,colors,{width=width,layout="analysis",title="SIGNAL TRACE"})
	else
		add(entry,"projectTable",at,colors,{width=width,layout=family,title="RESEARCH DATA"})
	end
end

local function station(entry, at, width, family, colors, chair)
	worktop(entry,family,at,colors,width)
	if chair == "chair" then
		add(entry,chair,at*CFrame.new(-1.42,0,3.46),colors)
		add(entry,"visitorChair",at*CFrame.new(1.53,0,3.67),colors)
	else
		for _, x in {-1.94,1.94} do
			add(entry,chair,at*CFrame.new(x,0,3.70),colors)
		end
	end
end

local function storageUnit(entry, kind, at, colors)
	if kind == "shelves" or kind == "books" then
		add(entry,"shelves",at,colors,{books=kind=="books",shortRun=true,sparseLabels=true})
	elseif kind == "display" then
		add(entry,"reviewDisplay",at,colors,{title="PROJECT REVIEW"})
	else
		add(entry,"credenza",at,colors,{sampleTrays=kind=="samples"})
	end
end

local function fitIsland(floor, room, profile)
	local entry = stage(floor,room.Name,room)
	local colors, primary, secondary, storageKind, chair = table.unpack(profile)
	local tops = firstParts(room,"Shared worktop")
	assert(#tops == 1 or #tops == 2, "Unexpected worktop count in " .. room.Name)
	for i, top in tops do
		station(entry,floorFrame(top,3.35),top.Size.X,i==1 and primary or secondary,colors,chair)
	end
	local board = assert(room:FindFirstChild("Teaching board frame"),room.Name)
	storageUnit(entry,storageKind,floorFrame(board,5.1),colors)
	for _, child in room:GetChildren() do
		if names[child.Name] then retire(entry,child) end
	end
end

local function partKey(part)
	return tostring(part.CFrame) .. "|" .. tostring(part.Size)
end

local function readingAndBriefing()
	local floor = legacy[floors[1]]
	local reading = stage(floors[1],"Reading room",floor,true)
	local briefing = stage(floors[1],"Project briefing",floor,true)
	local readingStyle = style(palette.oak,palette.moss,rgb(70,111,99))
	local briefingStyle = style(palette.oak,palette.navy,rgb(68,91,117))
	local seen = {}
	for _, tableTop in firstParts(floor,"Reading table") do
		if seen[partKey(tableTop)] then continue end
		seen[partKey(tableTop)] = true
		local at = floorFrame(tableTop,3.35)
		add(reading,"archiveTable",at,readingStyle,{width=tableTop.Size.X})
		for _, side in {-1,1} do
			for _, offset in {-3.15,3.15} do
				local orientation = side == -1 and math.pi or 0
				add(reading,"visitorChair",at*CFrame.new(offset,0,side*4.63)*CFrame.Angles(0,orientation,0),readingStyle)
			end
		end
	end
	for _, child in floor:GetChildren() do
		if child.Name == "Technical stacks" then
			local panel = assert(child:FindFirstChild("Back panel"),"Missing shelving reference")
			-- The original cases straddled the partition. Set the new uprights
			-- on the reading side of the wall.
			local at = floorFrame(panel,4.05)*CFrame.new(0,0,5.5)
			add(reading,"shelves",at,readingStyle,{books=true,shortRun=true,sparseLabels=true})
		end
	end
	local briefingTops = firstParts(floor,"Shared worktop")
	local center = briefingTops[math.ceil(#briefingTops/2)]
	assert(center and next(seen),"Expected loose furniture from the previous bake")
	local at = floorFrame(center,3.35)
	station(briefing,at,center.Size.X,"folios",briefingStyle,"visitorChair")
	for _, top in {briefingTops[1],briefingTops[#briefingTops]} do
		if partKey(top) ~= partKey(center) then
			station(briefing,floorFrame(top,3.35),top.Size.X,"analysis",briefingStyle,"chair")
		end
	end
	local frame = assert(floor:FindFirstChild("Teaching board frame"),"Missing loose briefing board")
	storageUnit(briefing,"display",floorFrame(frame,5.1)*CFrame.new(0,0,-2.6),briefingStyle)

	local seenLamps = {}
	for _, child in floor:GetChildren() do
		if names[child.Name] then
			local entry = briefing
			if child.Name == "Technical stacks" or string.sub(child.Name,1,8) == "Reading " then
				entry = reading
			elseif child:IsA("BasePart") and string.sub(child.Name,1,6) == "Chair " then
				-- Reading furniture has closer association with its tables than the briefing worktops.
				local closest = math.huge
				for _, top in briefingTops do
					closest = math.min(closest,(child.Position-top.Position).Magnitude)
				end
				for _, top in firstParts(floor,"Reading table") do
					if (child.Position-top.Position).Magnitude < closest then entry = reading break end
				end
			end
			retire(entry,child)
		elseif child.Name == "Flush ceiling light" then
			local key = partKey(child)
			if seenLamps[key] then retire(reading,child) end
			seenLamps[key] = true
		end
	end
end

local function equipmentInduction()
	-- Reuse the previously designated island. The shipping place had no
	-- installed props at this anchor.
	local floor = floors[1]
	local entry = stage(floor,"Equipment induction",legacy[floor],true)
	local at = CFrame.new(25,-125.2415,318)*CFrame.Angles(0,-math.pi/2,0)
	local colors = style(palette.steel,palette.amber,palette.navy)
	station(entry,at,9.6,"fixture",colors,"chair")
	add(entry,"shelves",at*CFrame.new(0,0,-5.4),colors)
end

local function onFinish(at, old)
	local ray = RaycastParams.new()
	ray.FilterDescendantsInstances = {old}
	ray.RespectCanCollide = true
	local support = assert(workspace:Raycast(at.Position+Vector3.yAxis*.25,-Vector3.yAxis*.5,ray),
		"Missing public area furniture support")
	return at+Vector3.yAxis*(support.Position.Y-at.Y)
end

local function publicAreas()
	local accents = {palette.teal,palette.rust,palette.navy}
	for i, floor in floors do
		local areas = i == 1 and {"Hall and wayfinding","East gallery"} or {"Hall and wayfinding"}
		for _, name in areas do
			local room = fitOut[floor][name]
			local entry = stage(floor,name,room)
			local colors = style(palette.oak,accents[i])
			if name == "East gallery" then colors = style(palette.oak,palette.moss) end
			local dispensers = {}
			local floorY = floorFrame(room["Upholstered bench"].Plinth,.78).Y
			for _, child in room:GetChildren() do
				if child.Name == "Upholstered bench" then
					local plinth = child.Plinth
					add(entry,"gallerySeat",onFinish(floorFrame(plinth,.78),child),colors,{width=child["Seat pad"].Size.X})
					retire(entry,child)
				elseif child.Name == "Planter" then
					local anchor = child:FindFirstChildWhichIsA("BasePart")
					local at = CFrame.new(anchor.Position.X,floorY,anchor.Position.Z)
					add(entry,"plant",onFinish(at,child),colors)
					retire(entry,child)
				elseif child.Name == "Refreshments dispenser" then
					table.insert(dispensers,child)
				end
			end
			table.sort(dispensers,function(a,b) return a.Housing.Position.X < b.Housing.Position.X end)
			for j, dispenser in dispensers do
				local at = floorFrame(dispenser.Housing,3.52)
				add(entry,j==1 and "refreshments" or "plinth",onFinish(at,dispenser),colors,{lit=true})
				retire(entry,dispenser)
			end
		end
	end
	local wash = fitOut[floors[1]].Restrooms
	local entry = stage(floors[1],"Restrooms",wash)
	add(entry,"vanityHardware",floorFrame(wash["Wash station"].Cabinet,1.5),style(palette.cream,palette.teal),{},true)
end

local function validate()
	local retired = {}
	for _, entry in stageList do
		for _, child in entry.retired do table.insert(retired,child) end
	end
	local probe = Instance.new("Part")
	probe.Name = "Temporary V7 fit probe"
	probe.Anchored, probe.CanCollide, probe.CanTouch, probe.CanQuery = true,false,false,false
	probe.Transparency = 1
	probe.Parent = workspace
	table.insert(retired,probe)
	local overlap = OverlapParams.new()
	overlap.RespectCanCollide = true
	overlap.MaxParts = 10
	local ray = RaycastParams.new()
	ray.RespectCanCollide = true
	local ok, failure = pcall(function()
		for _, entry in stageList do entry.root.Parent = workspace end
		for _, entry in stageList do
			for _, asset in entry.root:GetChildren() do
				local exclude = table.clone(retired)
				table.insert(exclude,asset)
				overlap.FilterDescendantsInstances = exclude
				ray.FilterDescendantsInstances = exclude
				local lowest = math.huge
				local contact
				local level = entry.assetFloors[asset]
				local pivot = asset:GetPivot().Position
				local footSurface = level and workspace:Raycast(pivot+Vector3.yAxis*.12,-Vector3.yAxis*.30,ray)
				for _, part in asset:GetDescendants() do
					if part:IsA("Light") then entry.lights += 1 end
					if not part:IsA("BasePart") then continue end
					assert(part.Anchored and not part.CanTouch,part:GetFullName())
					entry.parts += 1
					if part.CanCollide then entry.colliders += 1 end
					local cf, size = part.CFrame, part.Size
					local bottom = cf.Y - .5*(math.abs(cf.RightVector.Y)*size.X
						+ math.abs(cf.UpVector.Y)*size.Y + math.abs(cf.LookVector.Y)*size.Z)
					if bottom < lowest then lowest, contact = bottom,part.Position end
					probe.Shape, probe.CFrame = part.Shape, cf
					probe.Size = Vector3.new(math.max(size.X-.02,.005),math.max(size.Y-.02,.005),math.max(size.Z-.02,.005))
					for _, hit in workspace:GetPartsInPart(probe,overlap) do
						-- The engine pads the collision shape of very thin floor finishes.
						if footSurface and hit == footSurface.Instance and bottom >= footSurface.Position.Y-.015 then
							continue
						end
						table.insert(entry.issues,asset.Name .. "/" .. part.Name .. " intersects " .. hit:GetFullName())
					end
				end
				if level then
					local support = workspace:Raycast(Vector3.new(contact.X,level+.12,contact.Z),Vector3.new(0,-.30,0),ray)
					if math.abs(lowest-level) > .05 or not support or math.abs(lowest-support.Position.Y) > .08 then
						table.insert(entry.issues,asset.Name .. " has no flush floor support")
					end
				end
			end
		end
	end)
	probe:Destroy()
	for _, entry in stageList do entry.root.Parent = nil end
	if not ok then error(failure) end
end

assert(not storage:FindFirstChild(archiveName),"V7 is already installed. Restore its archive before rebaking.")
local ok, failure = pcall(function()
	for i, floor in floors do
		local count = 0
		for _, room in legacy[floor]:GetChildren() do
			if not room:IsA("Model") or not room:FindFirstChild("Shared worktop") then continue end
			local profile = assert(plans[i][room.Name],"Unclassified furnishing zone " .. room.Name)
			fitIsland(floor,room,profiles[profile])
			count += 1
		end
		assert(count == expected[i],floor .. " furnishing inventory changed")
	end
	readingAndBriefing()
	equipmentInduction()
	publicAreas()
	validate()
end)
if not ok then
	for _, entry in stageList do entry.root:Destroy() end
	error(failure)
end

local report = {}
local passed = true
for _, entry in stageList do
	passed = passed and #entry.issues == 0
	table.insert(report,{floor=entry.floor,name=entry.name,parts=entry.parts,lights=entry.lights,
		colliders=entry.colliders,retired=#entry.retired,issues=entry.issues})
end
if auditOnly or not passed then
	for _, entry in stageList do entry.root:Destroy() end
	return {installed=false,rooms=report}
end

local archive = Instance.new("Folder")
archive.Name = archiveName
for _, floor in floors do
	local group = Instance.new("Folder")
	group.Name, group.Parent = floor,archive
end
archive.Parent = storage
for _, entry in stageList do
	local room = entry.parent
	if entry.newRoom then
		room = Instance.new("Model")
		room.Name, room.Parent = entry.name,entry.parent
	end
	local backup = Instance.new("Folder")
	backup.Name, backup.Parent = entry.name,archive[entry.floor]
	local destination = Instance.new("ObjectValue")
	destination.Name, destination.Value, destination.Parent = "Original container",entry.parent,backup
	for _, child in entry.retired do child.Parent = backup end
	entry.root.Parent = room
end
return {installed=true,rooms=report}
