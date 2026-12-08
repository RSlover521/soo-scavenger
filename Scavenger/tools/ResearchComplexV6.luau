-- Edit-mode bake. Load as a sibling of InteriorCollections and InteriorAssets.
assert(not game:GetService("RunService"):IsRunning(), "Run in Studio Edit mode")

local Collections = require(script.Parent.InteriorCollections)
local fitOut = workspace["School Reconstruction"]["Research Complex V2"]
local storage = game:GetService("ServerStorage")
local v6Name = "V6 Furnishings"
local archiveName = "V6 Interior Archive"
local archive = storage:FindFirstChild(archiveName)
local auditOnly = script:GetAttribute("AuditOnly") == true

local function names(...)
	local set = {}
	for _, name in {...} do set[name] = true end
	return set
end

-- Fit within existing furnishing footprints. All elevations follow the finish surface.
local rooms = {
	{"Ground Floor", "Materials laboratory", "Research", "MaterialsLab", -200, 170,
		names("Lab bench","Chair","File storage","Project whiteboard")},
	{"Ground Floor", "Systems laboratory", "Research", "SystemsLab", 4, 170,
		names("Lab bench","File storage","Project whiteboard"),
		{finish=Color3.fromRGB(171,184,184), accent=Color3.fromRGB(100,164,228), upholstery=Color3.fromRGB(45,79,118)}},
	{"Ground Floor", "Technical library", "Library", "TechnicalLibrary", 103, 294,
		names("Technical stacks","Reading table","Workstation","Chair")},
	{"Ground Floor", "Research administration", "Administration", "ProjectIntake", -257, 353,
		names("Workstation","Chair","File storage","Credenza","Noticeboard")},
	{"Third Floor", "Conference room", "Conference", "DesignReview", -254, 352,
		names("Conference table","Chair","Project whiteboard")},
	{"Ground Floor", "Staff lounge", "Lounge", "StaffCommons", -201, 378,
		names("Upholstered bench","Break table","Chair","Credenza","Planter")},
}

-- Retain the installed housings and suspension hardware. Tune their existing
-- downlights to suit the material finishes and the work taking place below.
local downlights = {
	MaterialsLab={2.2,Color3.fromRGB(241,249,255)},
	SystemsLab={3.4,Color3.fromRGB(220,235,255)},
	TechnicalLibrary={2.5,Color3.fromRGB(255,237,209)},
	ProjectIntake={2.5,Color3.fromRGB(255,241,223)},
	DesignReview={3.4,Color3.fromRGB(255,242,221)},
	StaffCommons={3.1,Color3.fromRGB(255,223,188)},
}

local probe = Instance.new("Part")
probe.Name = "Temporary V6 validation volume"
probe.Anchored = true
probe.Transparency = 1
probe.CanCollide = false
probe.CanQuery = false
probe.CanTouch = false
probe.Parent = workspace

local pending, report, issues = {}, {}, {}
local function issue(message)
	table.insert(issues, message)
end

local function fitProbe(part)
	probe.Shape = part.Shape
	probe.CFrame = part.CFrame
	-- Permit flush contact at assembly seams.
	probe.Size = part.Size - Vector3.new(
		math.min(.016,part.Size.X*.5),math.min(.016,part.Size.Y*.5),math.min(.016,part.Size.Z*.5))
end

local ok, failure = pcall(function()
	for _, spec in rooms do
		local floor, roomName, collection, arrangement, x, z, replace, options = table.unpack(spec)
		local room = fitOut[floor][roomName]
		local prior = room:FindFirstChild(v6Name)
		assert((prior ~= nil) == (archive ~= nil and archive:FindFirstChild(roomName) ~= nil),
			roomName .. " archive and installation disagree")

		local finish = room["Inset floor finish"]
		local level = finish.Position.Y + finish.Size.Y/2
		local model = Collections.build(collection,arrangement,CFrame.new(x,level,z),
			options and table.clone(options) or {})
		model.Name = v6Name
		model:SetAttribute("Collection", arrangement)
		model.ModelStreamingMode = Enum.ModelStreamingMode.Default
		for _, asset in model:GetChildren() do
			asset.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		end
		local retired = {}
		for _, child in room:GetChildren() do
			if replace[child.Name] then
				for _, descendant in child:GetDescendants() do
					assert(not descendant:IsA("LuaSourceContainer") and not descendant:IsA("ProximityPrompt"),
						"Interactive object selected for replacement: " .. descendant:GetFullName())
				end
				table.insert(retired,child)
			end
		end
		table.insert(pending,{room=room,model=model,prior=prior,retired=retired})

		local exclude = {probe}
		for _, child in retired do table.insert(exclude,child) end
		if prior then table.insert(exclude,prior) end
		local overlap = OverlapParams.new()
		overlap.FilterType = Enum.RaycastFilterType.Exclude
		overlap.FilterDescendantsInstances = exclude
		overlap.RespectCanCollide = true
		overlap.MaxParts = 4
		local count = {parts=0, colliders=0, lights=0, surfaces=0, retired=#retired}
		report[roomName] = count
		for _, asset in model:GetChildren() do
			for _, part in asset:GetDescendants() do
				if part:IsA("Light") then count.lights += 1 end
				if part:IsA("SurfaceGui") then count.surfaces += 1 end
				if not part:IsA("BasePart") then continue end
				count.parts += 1
				if part.CanCollide then count.colliders += 1 end
				fitProbe(part)
				for _, hit in workspace:GetPartsInPart(probe,overlap) do
					issue(roomName .. ": " .. asset.Name .. "/" .. part.Name .. " intersects " .. hit:GetFullName())
				end
			end
		end

		-- Temporarily stage the collection so overlaps between separate assets can be tested.
		model.Parent = room
		local internal = OverlapParams.new()
		internal.FilterType = Enum.RaycastFilterType.Include
		internal.RespectCanCollide = true
		for _, asset in model:GetChildren() do
			local others = {}
			for _, other in model:GetChildren() do
				if other ~= asset then table.insert(others,other) end
			end
			internal.FilterDescendantsInstances = others
			for _, part in asset:GetDescendants() do
				if not part:IsA("BasePart") then continue end
				fitProbe(part)
				for _, hit in workspace:GetPartsInPart(probe,internal) do
					issue(roomName .. ": " .. asset.Name .. "/" .. part.Name ..
						" intersects " .. hit.Parent.Name .. "/" .. hit.Name)
				end
			end
		end
		model.Parent = nil
	end
end)
probe:Destroy()

if not ok or auditOnly or #issues > 0 then
	for _, stage in pending do stage.model:Destroy() end
	if not ok then error(failure) end
	if #issues > 0 and not auditOnly then error(table.concat(issues,"\n")) end
	return {rooms=report, issues=issues}
end

if not archive then
	archive = Instance.new("Folder")
	archive.Name = archiveName
	archive.Parent = storage
end
for _, stage in pending do
	if stage.prior then
		stage.prior:Destroy()
	else
		local backup = Instance.new("Folder")
		backup.Name = stage.room.Name
		backup.Parent = archive
		for _, old in stage.retired do old.Parent = backup end
	end
	stage.model.Parent = stage.room
	local brightness, color = table.unpack(downlights[stage.model:GetAttribute("Collection")])
	for _, child in stage.room:GetChildren() do
		if child.Name ~= "Suspended linear fixture" then continue end
		local fixture = child:FindFirstChildWhichIsA("SurfaceLight",true)
		if not fixture then continue end
		if fixture:GetAttribute("PreV6Brightness") == nil then
			fixture:SetAttribute("PreV6Brightness",fixture.Brightness)
			fixture:SetAttribute("PreV6Color",fixture.Color)
		end
		fixture.Brightness, fixture.Color = brightness, color
	end
end

return {rooms=report, issues=issues}
