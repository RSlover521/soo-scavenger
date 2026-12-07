-- Bake the geometry correction into the installed Research Complex V2 in Studio Edit.
-- Architecture is adjusted in place. New Parts use the existing native finishes.
assert(not game:GetService("RunService"):IsRunning(), "Run in Studio Edit mode")
local school = workspace["School Reconstruction"]
local fitOut = school["Research Complex V2"]
local stairs = school.Stairwells
local levels = {-125.2415, -105.8413, -86.4411, -68.7411}
local floorNames = {"Ground Floor", "Second Floor", "Third Floor"}
local halfWall = .575
local newParts = 0
local near = function(a, b) return math.abs(a - b) < .012 end

if school:GetAttribute("ArchitectureRevision") == 3 then
	return "V3 architecture is already installed"
end

local function strip(part, acrossX, fixed, first, last, bottom, top, thickness)
	assert(last > first and top > bottom, part.Name)
	local along, height = (first + last) / 2, (top + bottom) / 2
	part.Size = acrossX and Vector3.new(last-first, top-bottom, thickness)
		or Vector3.new(thickness, top-bottom, last-first)
	part.CFrame = acrossX and CFrame.new(along, height, fixed) or CFrame.new(fixed, height, along)
end

local function addStrip(template, parent, name, ...)
	local part = template:Clone()
	part.Name = name
	strip(part, ...)
	part.Parent = parent
	newParts += 1
	return part
end

local function dimensions(part, acrossX)
	local p, s = part.Position, part.Size
	local center, length, thickness = p.Z, s.Z, s.X
	if acrossX then center, length, thickness = p.X, s.X, s.Z end
	return center-length/2, center+length/2, p.Y-s.Y/2, p.Y+s.Y/2, thickness
end

local function reviseWall(parent, acrossX, fixed, edges, newFixed)
	local matched = 0
	for _, part in parent:GetChildren() do
		if part.Name ~= "Wall" then continue end
		local pos = acrossX and part.Position.Z or part.Position.X
		if not near(pos, fixed) then continue end
		local a, b, lo, hi, thickness = dimensions(part, acrossX)
		local first, last = a, b
		for _, change in edges do
			local old, new = table.unpack(change)
			if near(a, old) then first = new end
			if near(b, old) then last = new end
		end
		if newFixed or first ~= a or last ~= b then
			strip(part, acrossX, newFixed or fixed, first, last, lo, hi, thickness)
			matched += 1
		end
	end
	assert(matched > 0, string.format("No V2 wall matched at %.3f", fixed))
end

local function reviseFrame(parent, center, width, newCenter, newWidth)
	local jambs, headers = 0, 0
	for _, part in parent:GetChildren() do
		if not near(part.Position.Z, 251) then continue end
		if string.match(part.Name, " jamb$") then
			for _, side in {-1, 1} do
				if near(part.Position.X, center + side * (width/2 - .16)) then
					part.CFrame += Vector3.xAxis * (newCenter + side * (newWidth/2 - .16) - part.Position.X)
					jambs += 1
					break
				end
			end
		elseif string.match(part.Name, " header$") and near(part.Position.X, center) then
			part.CFrame += Vector3.xAxis * (newCenter - center)
			part.Size = Vector3.new(newWidth - .64, part.Size.Y, part.Size.Z)
			headers += 1
		end
	end
	assert(jambs == 2 and headers == 1, "V2 hall frame did not match")
end

local function frame(template, parent, label, acrossX, fixed, center, width, base, height)
	local a, b, head = center-width/2, center+width/2, base+height
	for _, interval in {{a, a+.32}, {b-.32, b}} do
		addStrip(template, parent, label.." jamb", acrossX, fixed, interval[1], interval[2], base, head, 1.21)
	end
	addStrip(template, parent, label.." header", acrossX, fixed, a+.32, b-.32, head-.32, head, 1.24)
end

local function splitWindow(floor, acrossX, fixed, divider)
	local glazing
	for _, candidate in floor.Exterior:GetChildren() do
		if candidate.Name ~= "Glazing" then continue end
		local p = candidate.Position
		local a, b = dimensions(candidate, acrossX)
		if acrossX == (candidate.Size.X > candidate.Size.Z)
			and near(acrossX and p.Z or p.X, fixed) and a < divider and divider < b then
			glazing = candidate
			break
		end
	end
	assert(glazing, "Partition glazing did not match")
	local a, b, lo, hi, thickness = dimensions(glazing, acrossX)
	for _, mullion in fitOut["Exterior details"]:GetChildren() do
		if mullion.Name == "Window mullion" and (mullion.Position - glazing.Position).Magnitude < .01 then
			-- Reuse the mullion as a full-depth partition closure between the panes.
			local left, right = divider-halfWall, divider+halfWall
			-- An existing jamb can already occupy part of the divider width.
			strip(mullion, acrossX, fixed, math.max(a, left), math.min(b, right), lo, hi, 2.4)
			if left <= a then
				strip(glazing, acrossX, fixed, right, b, lo, hi, thickness)
			elseif right >= b then
				strip(glazing, acrossX, fixed, a, left, lo, hi, thickness)
			else
				strip(glazing, acrossX, fixed, a, left, lo, hi, thickness)
				addStrip(glazing, floor.Exterior, "Glazing", acrossX, fixed, right, b, lo, hi, thickness)
			end
			return
		end
	end
	error("Missing V2 mullion for partition glazing")
end

-- The wide openings at the north wing seams are existing circulation.
-- A bulkhead ties the offset room ends into the exterior returns above them.
for index, name in floorNames do
	local floor = school[name]
	local interior = floor["Interior walls"]
	local wall = interior.Wall
	local metal = interior["North classroom jamb"]
	local base, ceiling = levels[index], levels[index+1] - 1.35
	local lowerWing = index < 3
	local eastFirst = lowerWing and 11.4 or 21.4
	local eastLast = 31.6
	local doorway = {
		{-257, 13, -260.5, 20.2},
		{-10, 11, -17, 11},
		{25, 14, (eastFirst+eastLast)/2, eastLast-eastFirst},
	}
	for _, entry in doorway do reviseFrame(interior, table.unpack(entry)) end

	-- Meet the actual faces of the concrete piers, and keep the central spine open.
	reviseWall(interior, true, 210, {{-146,-145}, {-78,-77}, {45.6,lowerWing and 46.225 or 45.6}})
	reviseWall(interior, true, 251, {
		{-147,-145}, {-75,-77}, {45.6,lowerWing and 46.225 or 45.6},
		{-263.5,-270.6}, {-250.5,-250.4}, {-15.5,-22.5}, {-4.5,-11.5},
		{18,eastFirst}, {32,eastLast},
	})
	-- This opening used to straddle the perpendicular partition at z=331.
	reviseWall(interior, false, -8, {{327,332.5}, {339,344.5}})
	local wayfinding = fitOut[name]["Hall and wayfinding"]
	for _, p in wayfinding:GetChildren() do
		if p.Name == "Acoustic wall panel" then
			p.CFrame = CFrame.new(p.Position.X < -100 and -144 or -78, p.Position.Y,
				p.Position.Z < 230 and 210.10 or 249.90)
		elseif p:IsA("BasePart") and near(p.Position.Z, 250.26) then
			local center = p.Position.X < 0 and -260.5 or (eastFirst+eastLast)/2
			p.CFrame += Vector3.xAxis * (center - p.Position.X)
		end
	end

	if lowerWing then
		reviseWall(interior, true, 200, {{48,47.375}})
		reviseWall(interior, true, 256, {{48,47.375}})
		for _, span in {{199.425,210.575}, {250.425,256.575}} do
			addStrip(wall, interior, "East gallery wall return", false, 46.8, span[1], span[2], base, ceiling, 1.15)
		end
		for _, span in {{-269.6,-177.4}, {-61.6,91.6}} do
			addStrip(wall, interior, "North wing bulkhead", true, 135.2,
				span[1], span[2], base+10.5, ceiling, 1.15)
		end
		reviseWall(interior, false, -228, {{138.4,135.775}})
		reviseWall(interior, false, -26, {{138.4,135.775}})
		-- Clear the northwest exterior entry jamb while retaining the same wing doorway.
		reviseWall(interior, false, -222, {{138.4,134.625}}, -219.5)
		reviseWall(interior, false, 19, {{138.4,134.625}})
	end

	-- Both ground-floor partitions meet the south façade above the entry head.
	-- Keep the cross-passage below each header clear of the exterior door swing.
	if index == 1 then
		for _, x in {-225, -8} do
			addStrip(wall, interior, "South entry passage header", false, x, 391.6, 399.6, base+11.6, ceiling, 1.15)
		end
		splitWindow(floor, false, -282.8, 210)
		splitWindow(floor, false, -282.8, 251)
	else
		for _, x in {-225, -8} do splitWindow(floor, true, 400.8, x) end
		if index == 3 then splitWindow(floor, true, 137.2, -228) end
	end

	-- Reuse the V2 door surrounds in the library, administration and conference.
	local openings = {
		{false,-228,167,9}, {false,-172,168,10}, {false,-26,174,9},
		{false,-225,274,10}, {false,-225,330,11}, {false,-225,380,10},
		{false,-8,289,10}, {false,-8,338.5,12}, {false,-8,374,10},
		{true,358,-192,10}, {true,331,-40,10}, {true,358,24,11},
	}
	if index == 2 then table.insert(openings, {true,326,-255,11}) end
	if lowerWing then
		for _, entry in {
			{false,-219.5,105,10}, {false,19,112,11},
			{true,200,76,12}, {true,200,170,14}, {true,200,223,11},
			{true,256,228,16}, {false,127,176,10}, {false,195,176,10},
			{false,165,278,13}, {false,165,339,13},
		} do table.insert(openings, entry) end
		if index == 2 then
			for _, entry in {{true,256,80,12}, {true,256,142,13}, {true,328,113,13}} do
				table.insert(openings, entry)
			end
		end
	end
	for _, entry in openings do
		local acrossX, fixed, center, width = table.unpack(entry)
		frame(metal, interior, "Room door", acrossX, fixed, center, width, base, 10.5)
	end
end

local roofs = school.Roofs
local roof = levels[4]
local roofMetal = school["Third Floor"]["Interior walls"]["North classroom jamb"]
reviseWall(roofs, true, 254.75, {{-271,-271.5}, {-259.4,-260.32}, {-250.9,-250.68}, {-250,-249.5}})
for _, part in roofs:GetChildren() do
	if part.Name ~= "Roof stair enclosure" then continue end
	if part.Size.X > part.Size.Z then
		strip(part, true, 290.25, -271.5, -249.5, roof, roof+11.9, 1.5)
	else
		local x = part.Position.X < -260 and -270.75 or -250.25
		strip(part, false, x, 255.5, 289.5, roof, roof+11.9, 1.5)
	end
end
frame(roofMetal, roofs, "Roof stair door", true, 254.75, -255.5, 9.64, roof, 10.2)

-- Keep the verified treads and slab cutouts. Fit the guard joints and add a
-- lower rail along each flight where the original had just a top rail.
for _, part in stairs:GetChildren() do
	if part.Name == "Sloped stair railing" then
		local lower = part:Clone()
		lower.Name = "Sloped stair midrail"
		lower.Size = Vector3.new(.26, .30, part.Size.Z)
		lower.CFrame -= Vector3.yAxis * 1.70
		lower.Parent = stairs
		newParts += 1
	elseif (part.Name == "Solid guard" or part.Name == "Guardrail cap") and part.Size.Z > 8 then
		local z = part.Position.Z
		local endZ = z + part.Size.Z / 2
		local backFace = near(endZ, 288.8) and 288.8 or 288.85
		local setback = part.Name == "Solid guard" and .17 or .24
		local trim = endZ - (backFace - setback)
		part.Size -= Vector3.zAxis * trim
		part.CFrame -= Vector3.zAxis * (trim/2)
	end
end

school:SetAttribute("ArchitectureRevision", 3)
return string.format("Corrected all three floors and five stair pairs. Added %d fitted parts.", newParts)
