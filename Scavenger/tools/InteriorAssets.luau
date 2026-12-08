-- Native, static decorative assets. Origins are at floor level unless noted.
local Assets = {}
local rgb = Color3.fromRGB
local paint = {
	ink = rgb(29, 42, 46), steel = rgb(115, 132, 137), cream = rgb(226, 220, 201),
	oak = rgb(176, 132, 83), rust = rgb(185, 101, 68), teal = rgb(43, 122, 124),
	moss = rgb(93, 124, 73), amber = rgb(239, 177, 81), cyan = rgb(113, 225, 211),
	paper = rgb(234, 229, 209), glass = rgb(63, 102, 103), navy = rgb(32, 65, 80),
}
Assets.palette = table.freeze(paint)
local metal, plastic = Enum.Material.Metal, Enum.Material.SmoothPlastic
local wood, fabric = Enum.Material.Wood, Enum.Material.Fabric
local glow = Enum.Material.Neon
local v = Vector3.new

local function part(model, name, at, size, color, material, solid, shape)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = solid == true
	p.CanQuery = p.CanCollide
	p.CanTouch = false
	p.CastShadow = p.CanCollide
	p.Material = material or plastic
	p.Color = color
	p.Shape = shape or Enum.PartType.Block
	p.Size = size
	p.CFrame = at
	p.Parent = model
	return p
end

local function block(model, name, x, y, z, w, h, d, color, material, solid)
	return part(model, name, CFrame.new(x,y,z), v(w,h,d), color, material, solid)
end

local function ellipse(model, name, at, size, color, material)
	local body = part(model, name, at, size, color, material)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = body
	return body
end

local function cylinder(model, name, x, y, z, diameter, height, color, material)
	return part(model, name, CFrame.new(x,y,z) * CFrame.Angles(0,0,math.pi/2),
		v(height,diameter,diameter), color, material, false, Enum.PartType.Cylinder)
end

local function rod(model, name, a, b, width, color)
	return part(model, name, CFrame.lookAt((a+b)/2,b) * CFrame.Angles(0,math.pi/2,0),
		v((a-b).Magnitude,width,width), color, metal, false, Enum.PartType.Cylinder)
end

local function screen(face, title, accent, kind)
	local ui = Instance.new("SurfaceGui")
	ui.Name = "Printed or displayed graphics"
	ui.Face = Enum.NormalId.Back
	ui.CanvasSize = Vector2.new(640, 340)
	ui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	ui.MaxDistance = 75
	ui.LightInfluence = kind == "display" and .15 or .55
	ui.Adornee = face
	ui.Parent = face

	local function rect(x,y,w,h,c)
		local item = Instance.new("Frame")
		item.BorderSizePixel = 0
		item.BackgroundColor3 = c
		item.Position = UDim2.fromScale(x,y)
		item.Size = UDim2.fromScale(w,h)
		item.Parent = ui
		return item
	end
	local function label(value,x,y,w,h,c)
		local item = Instance.new("TextLabel")
		item.BackgroundTransparency = 1
		item.Position = UDim2.fromScale(x,y)
		item.Size = UDim2.fromScale(w,h)
		item.Font = Enum.Font.Code
		item.TextScaled = true
		item.TextXAlignment = Enum.TextXAlignment.Left
		item.TextColor3 = c
		item.Text = value
		item.Parent = ui
	end
	rect(.055,.085,.075,.026,accent)
	label(title,.055,.142,.87,.13,paint.paper)
	if kind == "notice" then
		for i, item in {"A    LATTICE GEOMETRY", "B    LOAD TRACE", "C    INSPECTION RECORD"} do
			local y = .33 + (i-1)*.183
			rect(.055,y,.88,.006,paint.steel)
			label(item,.07,y+.022,.85,.102,i == 2 and accent or paint.paper)
		end
	else
		for i = 1, 5 do
			rect(.065,.32+i*.086,.85,.004,paint.glass)
		end
		for i, height in {.12,.19,.15,.26,.23,.36,.29,.38,.31,.43,.37,.42} do
			rect(.075+(i-1)*.071,.80-height,.028,height,i%3 == 0 and paint.steel or accent)
		end
		label("SERIES 07     //     TEST ARRAY",.066,.85,.84,.09,paint.paper)
	end
end

local function tableFrame(model, finish, width, depth)
	block(model,"Worktop",0,3.31,0,width,.30,depth,finish,finish == paint.oak and wood or plastic,true)
	block(model,"Recessed apron",0,3.01,0,width-.36,.30,depth-.34,paint.ink,metal)
	for _, side in {-1,1} do
		for _, edge in {-1,1} do
			local x, z = side*(width/2-.64), edge*(depth/2-.60)
			rod(model,"Tubular leg",v(x,.14,z),v(x,2.92,z),.29,paint.ink)
			cylinder(model,"Leveling foot",x,.07,z,.39,.14,paint.ink)
		end
		local x = side*(width/2-.64)
		rod(model,"Side brace",v(x,1.28,-depth/2+.60),v(x,1.28,depth/2-.60),.18,paint.steel)
	end
end

local function monitor(model, x, y, z, title, accent, yaw)
	local station = Instance.new("Model")
	station.Name = title
	block(station,"Stand foot",0,.07,0,1.05,.14,.77,paint.ink,metal)
	rod(station,"Display arm",v(0,.12,0),v(0,.91,0),.19,paint.steel)
	block(station,"Monitor shell",0,1.40,0,2.58,1.55,.19,paint.ink,metal)
	local face = block(station,"Display",0,1.42,.105,2.41,1.36,.021,paint.navy)
	screen(face,title,accent,"display")
	station.WorldPivot = CFrame.identity
	station:PivotTo(CFrame.new(x,y,z)*CFrame.Angles(0,yaw,0))
	station.Parent = model
end

function Assets.workstation(model, style, options)
	tableFrame(model,style.finish,9.8,4.25)
	if options.office then
		monitor(model,0,3.46,-.83,"PROJECT INTAKE",paint.cyan,0)
		block(model,"Correspondence tray",-3.18,3.55,-.18,1.88,.18,1.48,paint.ink)
		block(model,"Correspondence",-3.18,3.69,-.18,1.55,.10,1.17,paint.paper)
	else
		monitor(model,-1.34,3.46,-.83,"LATTICE / LOAD",style.accent,.13)
		monitor(model,1.34,3.46,-.83,"ARRAY / QC",paint.amber,-.13)
	end
	block(model,"Keyboard",-1,3.52,.63,1.65,.12,.63,paint.ink)
	ellipse(model,"Mouse",CFrame.new(.40,3.51,.68),v(.32,.15,.48),paint.ink)
	block(model,"Test log",3.15,3.53,.53,1.21,.14,.90,paint.paper)
	cylinder(model,"Sample cup",-3.70,3.66,-.12,.43,.40,style.accent)
end

function Assets.chair(model, style)
	for i = 1, 5 do
		local theta = i*math.pi*2/5
		local x,z = math.cos(theta)*.86, math.sin(theta)*.86
		rod(model,"Star base spoke",v(0,.27,0),v(x,.20,z),.14,paint.ink)
		cylinder(model,"Caster",x,.09,z,.24,.18,paint.ink)
	end
	cylinder(model,"Gas lift",0,.98,0,.31,1.55,paint.steel,metal)
	ellipse(model,"Contoured seat",CFrame.new(0,1.84,0),v(2.02,.49,1.94),(style.upholstery or style.accent),fabric)
	rod(model,"Back support",v(0,1.63,.54),v(0,2.88,.93),.21,paint.ink)
	ellipse(model,"Backrest",CFrame.new(0,2.88,.87)*CFrame.Angles(-.12,0,0),
		v(1.96,1.61,.48),(style.upholstery or style.accent),fabric)
end

local function specimen(model, x, y, z, accent)
	cylinder(model,"Turntable",x,y+.10,z,2.17,.20,paint.ink,metal)
	cylinder(model,"Specimen mount",x,y+.24,z,1.61,.08,accent,metal)
	local bottom, top = {}, {}
	for i = 1, 6 do
		local angle = i*math.pi/3
		bottom[i] = v(x+math.cos(angle)*.73,y+.28,z+math.sin(angle)*.73)
		top[i] = v(x+math.cos(angle+.37)*.54,y+1.43,z+math.sin(angle+.37)*.54)
	end
	for i = 1, 6 do
		local nextIndex = i%6+1
		rod(model,"Lattice lower rim",bottom[i],bottom[nextIndex],.11,paint.steel)
		rod(model,"Lattice upper rim",top[i],top[nextIndex],.11,paint.steel)
		rod(model,"Lattice strut",bottom[i],top[i],.11,accent)
		rod(model,"Lattice diagonal",bottom[i],top[nextIndex],.11,accent)
	end
end

function Assets.bench(model, style, options)
	tableFrame(model,style.finish,options.width or 10.8,4.75)
	block(model,"Rubber work mat",0,3.49,0,4.1,.06,2.85,paint.navy,Enum.Material.Rubber)
	if not options.fixture then specimen(model,0,3.52,0,style.accent) end
	if options.instruments then
		block(model,"Analyzer housing",-3.4,4.07,-.40,2.05,1.22,1.80,paint.ink,metal)
		local face = block(model,"Analyzer readout",-3.4,4.20,.51,1.73,.71,.025,paint.navy)
		screen(face,"SPECTRUM",style.accent,"display")
		for i = 1,3 do
			block(model,"Status indicator",-3.82+(i-1)*.40,3.79,.52,.13,.09,.04,i==1 and paint.amber or paint.cyan,glow)
		end
	end
	if options.prep then
		local trayX = -(options.width or 10.8)/2+1.32
		block(model,"Fitting tray",trayX,3.52,.38,2.4,.12,1.42,paint.ink)
		for i = 1, 4 do
			cylinder(model,"Calibration collar",trayX-.69+(i-1)*.45,3.68,.36,.32,.20,paint.steel,metal)
		end
		block(model,"Assembly notes",1.95,3.58,.83,1.29,.08,.82,paint.paper)
	end
	if options.fixture then
		block(model,"Jig plate",0,3.61,-.35,3.35,.18,1.95,paint.steel,metal)
		for _, x in {-1.14,1.14} do
			block(model,"Caliper jaw",x,3.92,-.35,.27,.45,1.35,paint.ink,metal)
			cylinder(model,"Adjustment knob",x,4.21,-.35,.49,.15,style.accent,metal)
		end
		cylinder(model,"Test fitting",0,3.93,-.35,.91,.46,paint.cream,metal)
	end
	local x = (options.width or 10.8)/2 - 1.27
	rod(model,"Lamp riser",v(x,3.46,-1.37),v(x,5.64,-1.37),.14,paint.steel)
	rod(model,"Lamp arm",v(x,5.64,-1.37),v(x-.55,5.84,.34),.14,paint.steel)
	cylinder(model,"Task lamp",x-.55,5.75,.34,1.14,.20,paint.ink,metal)
	local lens = cylinder(model,"Lamp diffuser",x-.55,5.635,.34,.90,.04,paint.paper,glow)
	if options.lit then
		local light = Instance.new("SurfaceLight")
		light.Face = Enum.NormalId.Left
		light.Color, light.Brightness, light.Range, light.Angle = style.light,1.35,12,132
		light.Parent = lens
	end
end

function Assets.credenza(model, style, options)
	block(model,"Cabinet case",0,1.70,0,6.35,2.70,2.25,paint.ink,metal,true)
	block(model,"Recessed plinth",0,.175,0,5.90,.35,1.91,paint.ink,metal)
	block(model,"Cabinet cap",0,3.16,0,6.50,.22,2.34,style.finish,wood)
	for i = 1, 3 do
		local x = (i-2)*2.05
		block(model,"Door",x,1.71,1.16,1.97,2.58,.13,i==2 and paint.navy or (style.upholstery or style.accent),metal)
		local a,b = v(x-.54,2.42,1.22),v(x+.54,2.42,1.22)
		rod(model,"Left pull mount",a,a+v(0,0,.13),.09,paint.steel)
		rod(model,"Right pull mount",b,b+v(0,0,.13),.09,paint.steel)
		rod(model,"Door pull",a+v(0,0,.13),b+v(0,0,.13),.12,paint.steel)
	end
	if options.sampleTrays then
		for i = 1, 2 do
			local x = (i-1.5)*2.45
			block(model,"Sample tray",x,3.38,.16,2.02,.22,1.40,paint.ink)
			for j = 1, 3 do
				cylinder(model,"Capped sample canister",x+(j-2)*.48,3.68,.16,.32,.38,paint.steel,metal)
				cylinder(model,"Canister lid",x+(j-2)*.48,3.90,.16,.35,.08,i==1 and paint.rust or style.accent)
			end
		end
	end
end

function Assets.shelves(model, style, options)
	local books = options.books
	for _, x in {-3.2,3.2} do
		for _, z in {-1.06,1.06} do
			block(model,"Upright",x,3.79,z,.18,7.58,.18,paint.ink,metal,true)
		end
	end
	local finishes = {style.accent,paint.cream,paint.navy,paint.rust,paint.steel}
	for row, y in {.34,2.65,5.04,7.45} do
		block(model,"Shelf",0,y,0,6.43,.22,2.27,style.finish,books and wood or metal,true)
		if row == 4 then break end
		if books then
			for index = 1, options.shortRun and (row == 2 and 5 or 7) or 10 do
				local height = 1.04 + (index*row%5)*.12
				local x = -2.77 + (index-1)*.59
				block(model,"Reference volume",x,y+.11+height/2,.30,.48,height,1.28,
					finishes[(row+index)%#finishes+1])
				if not options.sparseLabels or index%3 ~= 0 then
					block(model,"Spine lettering",x,y+height*.74,.95,.27,.073,.022,paint.paper)
				end
			end
		else
			for index = 1, 2 do
				local x = (index-1.5)*2.82
				local color = finishes[(row+index)%#finishes+1]
				block(model,"Transit case",x,y+.60,.10,2.40,.98,1.72,color)
				block(model,"Case lid",x,y+1.12,.10,2.44,.12,1.76,paint.ink)
				block(model,"Label slot",x,y+.71,.969,.76,.22,.035,paint.paper)
			end
		end
	end
end

function Assets.plant(model, style)
	cylinder(model,"Planter foot",0,.13,0,1.81,.26,paint.ink)
	cylinder(model,"Planter",0,.83,0,2.14,1.40,(style.upholstery or style.accent),Enum.Material.Concrete)
	cylinder(model,"Potting soil",0,1.55,0,1.93,.08,paint.ink)
	for i = 1, 7 do
		local angle = i*2.4
		local x,z = math.cos(angle), math.sin(angle)
		local terminal = v(x*.74,2.54+i*.18,z*.74)
		rod(model,"Plant stalk",v(0,1.57,0),terminal,.07,paint.moss)
		ellipse(model,"Leaf",CFrame.lookAt(terminal,terminal+v(x,.52,z)),
			v(.42,.17,1.31),i%2 == 0 and paint.moss or rgb(52,99,76),plastic)
	end
end

function Assets.wallPanel(model, style, options)
	block(model,"Wall-mounted acoustic backing",0,5.15,.19,14.8,7.76,.38,paint.navy,fabric)
	block(model,"Oak bottom trim",0,1.29,.41,14.8,.13,.15,paint.oak,wood)
	block(model,"Oak top trim",0,9.01,.41,14.8,.13,.15,paint.oak,wood)
	local title = options.title or "MATERIALS / ATLAS"
	local face = block(model,"Project board",.95,5.45,.43,9.2,4.90,.10,paint.ink)
	screen(face,title,style.accent,options.notice and "notice" or "display")
	for i = 1, 6 do
		local y = 3.25+i*.62
		block(model,"Material coupon",-5.55,y,.46,1.72,.36,.16,
			({paint.steel,paint.cream,paint.glass,paint.oak,paint.rust,style.accent})[i],
			i == 4 and wood or metal)
	end
end

function Assets.light(model, style, options)
	local height = options.height or 12
	local length = options.length or 11
	for _, x in {-length*.35,length*.35} do
		rod(model,"Suspension",v(x,height,0),v(x,height+2.05,0),.10,paint.ink)
	end
	block(model,"Linear housing",0,height,0,length,.23,1.17,paint.ink,metal)
	local lens = block(model,"Diffuser",0,height-.137,0,length-.24,.06,.95,paint.paper,glow)
	local light = Instance.new("SurfaceLight")
	light.Face = Enum.NormalId.Bottom
	light.Brightness = options.brightness or 1.8
	light.Color = style.light
	light.Range = 28
	light.Angle = 152
	light.Shadows = false
	light.Parent = lens
end

function Assets.sofa(model, style, options)
	local width = options.width or 8.2
	local body = style.accent:Lerp(paint.ink,.22)
	block(model,"Upholstered base",0,.82,0,width,1.07,2.98,body,fabric,true)
	for _, x in {-width/2+.61,width/2-.61} do
		for _, z in {-1,1} do
			cylinder(model,"Sofa foot",x,.15,z,.28,.30,paint.ink,metal)
		end
		ellipse(model,"Rolled arm",CFrame.new(x,1.72,0),v(1.11,1.18,3.04),(style.upholstery or style.accent),fabric)
	end
	local seats = options.width and 2 or 3
	local seatWidth = (width-1.04)/seats
	for i=1,seats do
		local x = (i-(seats+1)/2)*seatWidth
		local upholstery = style.upholstery or style.accent:Lerp(paint.cream,.17)
		ellipse(model,"Seat cushion",CFrame.new(x,1.45,.21),v(seatWidth+.08,.61,2.68),upholstery,fabric)
		ellipse(model,"Back cushion",CFrame.new(x,2.16,-1.02)*CFrame.Angles(.18,0,0),
			v(seatWidth+.20,1.86,1.03),upholstery,fabric)
	end
	ellipse(model,"Throw cushion",CFrame.new(width/2-1.39,2.06,-.51)*CFrame.Angles(.18,.20,-.28),
		v(1.22,1.25,.48),options.pillow or paint.cream,fabric)
end

function Assets.mat(model, style, options)
	local width, depth = options.width, options.depth
	block(model,"Resilient mat",0,.026,0,width,.052,depth,paint.navy,Enum.Material.Rubber)
	for _, x in {-width/2+.15,width/2-.15} do
		block(model,"Mat edge stripe",x,.053,0,.11,.014,depth-.35,style.upholstery or style.accent)
	end
end

function Assets.roundTable(model, style, options)
	local height, diameter = options.low and 1.6 or 3.33, options.diameter or 6
	cylinder(model,"Pedestal base",0,.085,0,diameter*.52,.17,paint.ink,metal)
	cylinder(model,"Pedestal",0,height/2,0,.55,height,paint.ink,metal)
	cylinder(model,"Round worktop",0,height,0,diameter,.26,style.finish,wood)
end

function Assets.plinth(model, style, options)
	cylinder(model,"Gallery base",0,.14,0,3.7,.28,paint.ink,metal)
	local body = cylinder(model,"Gallery pedestal",0,1.59,0,3.4,2.62,style.finish)
	body.CanQuery = true
	body.CanCollide = true
	cylinder(model,"Gallery cap",0,3.00,0,3.5,.20,paint.ink,metal)
	specimen(model,0,3.10,0,style.accent)
	if options and options.lit then
		local lens = cylinder(model,"Specimen wash light",0,3.101,0,2.65,.022,paint.paper,glow)
		local light = Instance.new("SurfaceLight")
		light.Face = Enum.NormalId.Right
		light.Color, light.Brightness, light.Range = style.light,1.25,7
		light.Parent = lens
	end
end

local function folio(model, x, y, z, accent)
	block(model,"Bound cover",x,y+.037,z,1.48,.074,1.06,accent,fabric)
	block(model,"Paper block",x+.035,y+.112,z,1.36,.076,.96,paint.paper)
	block(model,"Cover label",x-.35,y+.156,z-.13,.35,.016,.29,paint.cream)
end

function Assets.visitorChair(model, style, options)
	local color = style.upholstery or style.accent
	for _, x in {-.85,.85} do
		local rear, front = v(x,.09,.78), v(x,.09,-.78)
		rod(model,"Sled runner",rear,front,.18,paint.ink)
		rod(model,"Forward rake",front,v(x,1.70,-.62),.18,paint.ink)
		rod(model,"Back upright",rear,v(x,2.93,.91),.18,paint.ink)
		rod(model,"Seat rail",v(x,1.64,-.68),v(x,1.64,.86),.18,paint.steel)
		if options.arms then
			rod(model,"Arm riser",v(x,1.65,-.49),v(x,2.26,-.46),.13,paint.steel)
			block(model,"Arm pad",x,2.27,.12,.24,.15,1.37,paint.ink)
		end
	end
	ellipse(model,"Upholstered seat",CFrame.new(0,1.81,0),v(1.99,.44,1.93),color,fabric)
	ellipse(model,"Upholstered back",CFrame.new(0,2.83,.87)*CFrame.Angles(-.13,0,0),
		v(1.89,1.45,.52),color,fabric)
end

function Assets.archiveTable(model, style, options)
	tableFrame(model,style.finish,options.width or 12,5.2)
	block(model,"Inset reading surface",0,3.47,0,7,.02,2.25,paint.navy,Enum.Material.Leather)
	folio(model,-2.25,3.48,.42,style.accent)
	folio(model,2.4,3.48,-.30,paint.rust)
	cylinder(model,"Task light base",0,3.53,0,.92,.10,paint.ink,metal)
	rod(model,"Brass lamp stem",v(0,3.58,0),v(0,5.06,0),.17,paint.amber)
	block(model,"Reading lamp shade",0,5.13,0,2.65,.29,.68,style.accent,metal)
	local diffuser = block(model,"Reading lamp diffuser",0,4.973,0,2.4,.025,.47,paint.cream,glow)
	local light = Instance.new("SurfaceLight")
	light.Face = Enum.NormalId.Bottom
	light.Color, light.Brightness, light.Range = style.light, .7, 9
	light.Parent = diffuser
end

function Assets.intakeDesk(model, style, options)
	tableFrame(model,style.finish,options.width or 10.4,4.7)
	block(model,"Visitor modesty panel",0,1.78,-1.85,8.55,2.03,.16,style.accent,fabric)
	block(model,"Oak panel rail",0,2.78,-1.96,8.55,.17,.08,style.finish,wood)
	block(model,"Drawer pedestal",3.11,1.55,.08,2.4,2.85,3.55,paint.ink,metal,true)
	for i = 1, 3 do
		local y = .61+(i-1)*.88
		block(model,"Drawer front",3.11,y,1.88,2.28,.81,.09,style.finish,wood)
		rod(model,"Recessed finger pull",v(2.75,y+.21,1.96),v(3.47,y+.21,1.96),.10,paint.ink)
	end
	monitor(model,-.75,3.46,-.88,options.title or "INTAKE QUEUE",paint.cyan,.12)
	block(model,"Keyboard",-1,3.52,.66,1.66,.12,.63,paint.ink)
	folio(model,2.91,3.46,.48,style.accent)
	for _, z in {-.85,.35} do
		block(model,"Letter tray",-3.58,3.52,z,1.61,.12,1.08,paint.steel,metal)
		block(model,"Queued correspondence",-3.55,3.63,z,1.21,.10,.78,paint.paper)
	end
end

function Assets.reviewTable(model, style)
	for _, x in {-5.7,5.7} do
		block(model,"Trestle foot",x,.16,0,1.06,.32,4.8,paint.ink,metal)
		for _, z in {-1.36,1.36} do
			rod(model,"Raked support",v(x,.32,z),v(x*.87,3.05,z*.67),.38,paint.steel)
		end
	end
	block(model,"Recessed cable spine",0,2.94,0,13.7,.44,1.32,paint.ink,metal)
	block(model,"Veneer worktop",0,3.29,0,18,.22,7.5,style.finish,wood,true)
	block(model,"Recessed edge band",0,3.14,0,17.78,.10,7.26,paint.ink,wood)
	block(model,"Cable slot",0,3.42,0,6.1,.04,.39,paint.ink,metal)
	for _, x in {-3.9,3.9} do
		folio(model,x,3.40,1.55,style.accent)
		cylinder(model,"Water glass",x+.75,3.61,-1.44,.31,.42,paint.glass)
	end
	cylinder(model,"Conference speaker",0,3.51,-1.32,1.18,.22,paint.ink,metal)
	cylinder(model,"Microphone status ring",0,3.63,-1.32,.36,.02,style.accent,glow)
end

function Assets.reviewDisplay(model, style, options)
	options = options or {}
	for _, x in {-3.65,3.65} do
		block(model,"Display foot",x,.14,0,.85,.28,2.4,paint.ink,metal)
		rod(model,"Display upright",v(x,.28,0),v(x,6.28,0),.34,paint.steel)
	end
	block(model,"Display housing",0,5.43,0,9.9,5.39,.47,paint.ink,metal,true)
	local face = block(model,"Review screen",0,5.45,.25,9.46,4.95,.04,paint.navy)
	screen(face,options.title or "LOAD CASE REVIEW",style.accent,"display")
	block(model,"Marker tray",0,2.90,.43,6.3,.12,.40,paint.steel,metal)
end

function Assets.refreshments(model, style, options)
	Assets.credenza(model,style,{})
	local x, y = -1.75, 3.27
	block(model,"Coffee machine housing",x,y+1.03,-.13,1.83,2.06,1.53,paint.ink,metal)
	block(model,"Machine head",x,y+1.55,.75,1.70,.71,.46,paint.steel,metal)
	block(model,"Drip tray",x,y+.10,.76,1.61,.20,.60,paint.steel,metal)
	cylinder(model,"Spout",x,y+1.10,.65,.28,.25,paint.ink,metal)
	if options and options.lit then
		block(model,"Machine status strip",x,y+1.58,.985,.78,.09,.018,style.accent,glow)
		local lens = block(model,"Coffee service light",x,y+1.188,.80,1.12,.018,.30,paint.paper,glow)
		local light = Instance.new("SurfaceLight")
		light.Face = Enum.NormalId.Bottom
		light.Color, light.Brightness, light.Range = style.light,1.5,8
		light.Parent = lens
	end
	for i = 1, 3 do
		local cup = .05+i*.55
		cylinder(model,"Stoneware cup",cup,y+.24,.43,.37,.48,({
			paint.cream,style.accent,paint.teal
		})[i],Enum.Material.CeramicTiles)
		cylinder(model,"Cup inset",cup,y+.486,.43,.27,.014,paint.ink)
	end
end

function Assets.loungeTable(model, style)
	Assets.roundTable(model,style,{low=true,diameter=4.7})
	local top = model["Round worktop"]
	top.CanCollide = true
	top.CanQuery = true
	top.CastShadow = true
	folio(model,-.81,1.73,.53,style.accent)
	cylinder(model,"Ceramic dish",.63,1.79,-.59,.86,.12,paint.cream,Enum.Material.CeramicTiles)
end

function Assets.loungeLamp(model, style)
	cylinder(model,"Weighted lamp base",0,.12,0,1.48,.24,paint.ink,metal)
	rod(model,"Floor lamp stem",v(0,.24,0),v(0,5.7,0),.17,paint.steel)
	cylinder(model,"Fabric drum shade",0,5.81,0,1.84,1.03,paint.cream,fabric)
	local lens = cylinder(model,"Warm lamp diffuser",0,5.28,0,1.58,.04,paint.cream,glow)
	local light = Instance.new("PointLight")
	light.Color, light.Brightness, light.Range = style.light, 1.8, 18
	light.Parent = lens
end

function Assets.systemsConsole(model, style)
	tableFrame(model,style.finish,13,4.75)
	monitor(model,-2.0,3.46,-.91,"TIMING / SYNC",style.accent,.14)
	monitor(model,.75,3.46,-.91,"SIGNAL TRACE",paint.amber,-.09)
	block(model,"Control surface",-1.7,3.55,.64,3.77,.18,1.15,paint.ink)
	for i = 1, 5 do
		local x = -3.10+(i-1)*.69
		block(model,"Fader track",x,3.654,.64,.10,.026,.69,paint.steel)
		block(model,"Fader cap",x,3.72,.31+(i*3%5)*.14,.26,.11,.21,style.accent)
	end
	block(model,"Signal chassis",4.64,3.98,-.27,2.64,1.04,2.21,paint.ink,metal)
	for i = 1, 4 do
		local x = 3.78+(i-1)*.52
		block(model,"Port",x,3.88,.86,.28,.20,.06,paint.steel,metal)
		block(model,"Link light",x,4.21,.86,.13,.07,.06,style.accent,glow)
	end
	folio(model,3.15,3.46,1.32,paint.navy)
end

function Assets.projectTable(model, style, options)
	local width = options.width
	tableFrame(model,style.finish,width,3.9)
	folio(model,width/2-1.28,3.46,.54,style.accent)
	if options.layout == "drafting" then
		block(model,"Aluminum drawing frame",-.55,3.59,-.22,4.25,.26,2.52,paint.steel,metal)
		block(model,"Drawing sheet",-.55,3.73,-.22,3.98,.02,2.28,paint.paper)
		for i = 1, 3 do
			block(model,"Drawing rule",-.86,3.746,-.85+i*.32,2.9-i*.29,.012,.035,paint.navy)
		end
		block(model,"Parallel straightedge",-.55,3.79,.61,4.1,.11,.29,paint.ink,metal)
		cylinder(model,"Drawing roll",-width/2+1.09,3.70,.72,.42,.48,paint.cream)
	elseif options.layout == "equipment" then
		block(model,"Ceramic inspection tray",-.64,3.52,-.27,3.5,.12,2.3,paint.ink,Enum.Material.Rubber)
		for i = 1,3 do
			local x = -1.68+(i-1)*1.08
			cylinder(model,"Sample holder",x,3.73,-.30,.73,.30,paint.steel,metal)
			cylinder(model,"Color coded sample",x,4.04,-.30,.54,.32,({style.accent,paint.cream,paint.amber})[i])
		end
		cylinder(model,"Indicator",width/2-1.27,3.70,-1.01,.61,.48,style.accent,metal)
	elseif options.layout == "analysis" then
		monitor(model,-.81,3.46,-.75,options.title,style.accent,.08)
		block(model,"Compact keyboard",-.88,3.52,.60,1.51,.12,.49,paint.ink)
		block(model,"Data reader",-width/2+1.08,3.69,.40,1.04,.46,1.40,paint.steel,metal)
		block(model,"Reader status light",-width/2+1.08,3.74,1.11,.44,.07,.02,style.accent,glow)
	else
		block(model,"Detailing pad",-.83,3.48,-.24,3.65,.04,2.55,paint.navy,Enum.Material.Leather)
		folio(model,-1.55,3.5,-.43,paint.rust)
		folio(model,.06,3.5,.29,paint.cream)
		cylinder(model,"Pencil cup",-width/2+.86,3.70,-.78,.42,.48,paint.steel,metal)
	end
end

function Assets.gallerySeat(model, style, options)
	local width = options.width
	for _, x in {-.37*width,.37*width} do
		block(model,"Cast sled foot",x,.12,0,.42,.24,2.17,paint.ink,metal)
		rod(model,"Rear support",v(x,.24,-.75),v(x,2.7,-1),.23,paint.steel)
		rod(model,"Front support",v(x,.24,.75),v(x,1.54,.63),.23,paint.steel)
	end
	block(model,"Veneer seat frame",0,1.55,0,width,.22,2.26,style.finish,wood,true)
	block(model,"Veneer back rail",0,2.66,-.96,width,.77,.20,style.finish,wood)
	local count = width > 10 and 3 or 2
	local span = (width-.85)/count
	for i = 1,count do
		local x = (i-(count+1)/2)*span
		block(model,"Upholstered seat pad",x,1.80,.06,span-.12,.28,1.90,style.accent,fabric)
		block(model,"Upholstered lumbar pad",x,2.66,-.80,span-.14,.65,.17,style.accent,fabric)
	end
end

function Assets.vanityHardware(model, style)
	local ceramic = Enum.Material.CeramicTiles
	for _, x in {-2.07,2.07} do
		block(model,"Inset cabinet panel",x,1.48,1.25,3.83,2.37,.060,style.accent,metal)
		for _, dx in {-.48,.48} do
			rod(model,"Pull standoff",v(x+dx,2.26,1.257),v(x+dx,2.26,1.41),.09,paint.steel)
		end
		rod(model,"Cabinet pull",v(x-.48,2.26,1.41),v(x+.48,2.26,1.41),.11,paint.ink)
		ellipse(model,"Glazed basin rim",CFrame.new(x,3.36,.24),v(2.18,.16,1.54),paint.cream,ceramic)
		ellipse(model,"Basin interior",CFrame.new(x,3.43,.24),v(1.86,.05,1.28),rgb(147,173,173),ceramic)
		cylinder(model,"Drain cover",x,3.463,.24,.23,.018,paint.steel,metal)
	end
	cylinder(model,"Soap bottle",0,3.51,-.49,.52,.46,style.accent)
	cylinder(model,"Soap cap",0,3.78,-.49,.28,.08,paint.steel,metal)
	block(model,"Soap pump",0,3.86,-.41,.15,.08,.36,paint.ink)
end

return table.freeze(Assets)




