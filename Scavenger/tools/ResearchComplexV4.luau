-- Bake the finish pass into the installed place in Studio Edit mode.
-- The room profiles dress copies of the existing V2 furniture models in place.
assert(not game:GetService("RunService"):IsRunning(), "Run in Studio Edit mode")

local school = assert(workspace:FindFirstChild("School Reconstruction"), "Reconstruction required")
local fitOut = school["Research Complex V2"]
local ground, upper, third = fitOut["Ground Floor"], fitOut["Second Floor"], fitOut["Third Floor"]
local library = ground["Technical library"]
local workshop = upper["Project workshop"]
local administration = ground["Research administration"]
local rgb = Color3.fromRGB
local palette = {
	cream = rgb(225, 220, 208),
	graphite = rgb(57, 65, 65),
	teal = rgb(68, 101, 96),
	oak = rgb(167, 135, 97),
	walnut = rgb(128, 104, 83),
	rust = rgb(132, 82, 68),
	ink = rgb(40, 49, 50),
	ivory = rgb(231, 225, 212),
}

-- Project the decorative band ends slightly beyond any coplanar slab end.
-- The continuous façade face and the structural slab keep their original positions.
local function fitSlabBands(facade, structure)
	for _, band in facade:GetChildren() do
		if band.Name ~= "Concrete slab edge" then continue end
		local alongX = band.Size.X > band.Size.Z
		local axis = alongX and "X" or "Z"
		local cross = alongX and "Z" or "X"
		local direction = alongX and Vector3.xAxis or Vector3.zAxis
		local start = band.Position[axis] - band.Size[axis] / 2
		local finish = band.Position[axis] + band.Size[axis] / 2
		local extendStart, extendFinish = 0, 0
		for _, slab in structure:GetChildren() do
			if not slab:IsA("Part") or not string.find(string.lower(slab.Name), "slab", 1, true) then continue end
			if math.abs(band.Position.Y - slab.Position.Y) > .05 then continue end
			local crossOverlap = math.min(band.Position[cross] + band.Size[cross] / 2, slab.Position[cross] + slab.Size[cross] / 2)
				- math.max(band.Position[cross] - band.Size[cross] / 2, slab.Position[cross] - slab.Size[cross] / 2)
			if crossOverlap < .04 then continue end
			if math.abs(start - (slab.Position[axis] - slab.Size[axis] / 2)) < .004 then extendStart = .035 end
			if math.abs(finish - (slab.Position[axis] + slab.Size[axis] / 2)) < .004 then extendFinish = .035 end
		end
		if extendStart + extendFinish > 0 then
			band.Size += direction * (extendStart + extendFinish)
			band.CFrame += direction * ((extendFinish - extendStart) / 2)
		end
	end
end

fitSlabBands(school["Ground Floor"].Exterior, school["Second Floor"].Structure)
fitSlabBands(school["Second Floor"].Exterior, school["Third Floor"].Structure)
fitSlabBands(school["Third Floor"].Exterior, school.Roofs)

local wallRay = RaycastParams.new()
wallRay.FilterType = Enum.RaycastFilterType.Exclude
wallRay.FilterDescendantsInstances = {fitOut}
wallRay.RespectCanCollide = true

local function mountToWall(item, backing)
	local back = backing.CFrame.LookVector
	local edge = backing.Position + back * (backing.Size.Z / 2 - .005)
	local hit = workspace:Raycast(edge, back * .55, wallRay)
	assert(hit and hit.Instance.Name == "Wall", "Missing backing wall for " .. item:GetFullName())
	-- A few thousandths of overlap hide light leaks behind the mounting face.
	item:PivotTo(item:GetPivot() + back * math.max(0, hit.Distance - .003))
end

for _, level in {ground, upper, third} do
	for _, room in level:GetChildren() do
		for _, item in room:GetChildren() do
			if item.Name == "Project whiteboard" or item.Name == "Noticeboard" then
				mountToWall(item, item.Frame)
			elseif item.Name == "Teal lintel" and item.Size.Z < 1.36 then
				-- Seat the cap against the upright faces with a shallow projecting edge.
				item.Size += Vector3.new(0, .034, .045)
				item.CFrame -= Vector3.yAxis * .017
			end
		end
	end
end
for _, sign in {library["TECHNICAL LIBRARY"], library["READING ROOM"], administration.ADMINISTRATION,
	third["Conference room"].CONFERENCE} do
	mountToWall(sign, sign)
end

local function detail(model, name, anchor, offset, size, color)
	local p = model:FindFirstChild(name) or Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.Color = color
	p.Size = size
	p.CFrame = anchor * CFrame.new(offset)
	p.Parent = model
	return p
end

local function placeCopy(template, name, room, anchor, target)
	local existing = room:FindFirstChild(name)
	if existing then return existing end
	local copy = template:Clone()
	copy.Name = name
	copy:PivotTo(target * anchor.CFrame:ToObjectSpace(template:GetPivot()))
	copy.Parent = room
	return copy
end

local top = workshop.Workstation.Worktop
local sourceChair = workshop.Chair
local seatHeight = sourceChair.Seat.Position.Y - sourceChair.Base.Position.Y + sourceChair.Base.Size.Y / 2
local seatOffset = seatHeight - 3.35 + workshop["Inset floor finish"].Size.Y
placeCopy(sourceChair, "Review chair", workshop, sourceChair.Seat,
	top.CFrame * CFrame.new(0, seatOffset, top.Size.Z / 2 + 1.8) * CFrame.Angles(0, math.pi, 0))

local storage = workshop["File storage"].Case
local hallBin = ground["Hall and wayfinding"]["Waste bin"]
-- The source bin is 2.36 studs high and stands beside the existing cabinet.
placeCopy(hallBin, "Workshop waste bin", workshop, hallBin.Body,
	storage.CFrame * CFrame.new(-3.08, (hallBin.Body.Size.Y - storage.Size.Y) / 2, 0))

local function seatCabinetPulls(cabinet)
	local children = cabinet:GetChildren()
	for _, pull in children do
		if pull.Name ~= "Pull" then continue end
		for _, drawer in children do
			if drawer.Name ~= "Drawer" or math.abs(drawer.Position.Y - pull.Position.Y) > .2 then continue end
			local front = -drawer.CFrame.LookVector
			local target = drawer.Position:Dot(front) + (drawer.Size.Z + pull.Size.Z) / 2 - .008
			pull.CFrame += front * (target - pull.Position:Dot(front))
			break
		end
	end
end

-- Each collection shares the native parts, finishes, and model proportions.
-- The profile pairs task-specific upholstery and worktops with a few desktop props.
local function finishCollection(room, upholstery, woodTone, notice, lightPower)
	for _, model in room:GetChildren() do
		if not model:IsA("Model") then continue end
		local worktop = model:FindFirstChild("Worktop")
		if worktop then
			worktop.Color = model.Name == "Lab bench" and palette.ivory or woodTone
			for _, p in model:GetChildren() do
				if p.Name == "Support" then
					p.Color = model.Name == "Lab bench" and palette.teal or palette.graphite
				end
			end
		end
		if model.Name == "Chair" or model.Name == "Review chair" then
			for _, upholsteryPart in {model.Seat, model.Back} do
				upholsteryPart.Material = Enum.Material.Fabric
				upholsteryPart.Color = upholstery
			end
		elseif model.Name == "Workstation" or model.Name == "Lab bench" then
			local keyboard = model.Keyboard
			detail(model, "Mouse", keyboard.CFrame, Vector3.new(1.19, -.014, .03), Vector3.new(.35, .11, .47), palette.ink)
		elseif model.Name == "Reading table" then
			detail(model, "Reference notebook", worktop.CFrame,
				Vector3.new(2.3, worktop.Size.Y / 2 + .045, -.5), Vector3.new(1.05, .09, 1.38), palette.teal)
		elseif model.Name == "File storage" or model.Name == "Credenza" then
			seatCabinetPulls(model)
			for _, p in model:GetChildren() do
				if p.Name == "Drawer" then p.Color = model.Name == "File storage" and palette.teal or woodTone end
			end
		elseif model.Name == "Technical stacks" then
			for _, p in model:GetChildren() do
				if p.Name == "Shelf" or p.Name == "Side" then p.Color = woodTone end
			end
		elseif model.Name == "Project whiteboard" or model.Name == "Noticeboard" then
			model.Inlay.Color = model.Name == "Noticeboard" and woodTone or palette.cream
			for _, line in model.Inlay["Printed graphics"]:GetChildren() do
				if line.Font == Enum.Font.GothamBold then line.Text = notice end
			end
		elseif model.Name == "Suspended linear fixture" then
			local lamp = model.Diffuser
			lamp.Color = rgb(255, 243, 224)
			model.Shade.Color = palette.graphite
			local light = lamp["Warm white downlight"]
			light.Color = rgb(255, 247, 233)
			light.Brightness = lightPower
			light.Angle = 147
		end
	end
end

finishCollection(library, palette.teal, palette.oak, "Reference collection", 2.30)
finishCollection(workshop, palette.rust, palette.oak, "Prototype review", 1.72)
finishCollection(administration, palette.teal, palette.walnut, "Staff notices", 1.62)
finishCollection(ground["Materials laboratory"], palette.teal, palette.oak, "Materials trials", 1.63)
finishCollection(ground["Systems laboratory"], palette.teal, palette.oak, "System calibration", 1.63)
finishCollection(third["Conference room"], palette.teal, palette.walnut, "Project review", 1.65)

-- Share the library's flush ceiling finish above the workshop work areas.
local raft = workshop:FindFirstChild("Workshop ceiling raft") or library["Reading ceiling raft"]:Clone()
raft.Name = "Workshop ceiling raft"
raft.Size = Vector3.new(26, .24, 43)
local workshopLamp = workshop["Suspended linear fixture"].Suspension
local ceilingY = workshopLamp.Position.Y + workshopLamp.Size.Y / 2
raft.CFrame = CFrame.new(-202, ceilingY - raft.Size.Y / 2, 170.5)
raft.Color = library["Reading ceiling raft"].Color
raft.Parent = workshop
