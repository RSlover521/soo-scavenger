-- Low-poly Supply Exchange models and matching viewport icons.
local Assets = {}
local palette = {
	Canvas={87,105,81}, Frame={37,45,49}, Trim={150,161,154},
	Rust={188,129,77}, Teal={75,162,153}, Ember={233,175,94}, Mint={138,235,215},
}
-- Each part defines material/color, dimensions, position and optional Z rotation.
local designs = {
	pack_starter = {
		{"Canvas",1.46,1.62,.64,0,0,0}, {"Frame",1.5,.34,.8,0,.65,.06},
		{"Canvas",.98,.55,.26,0,-.27,.39}, {"Rust",.20,.22,.12,0,.11,.46},
		{"Frame",.20,.53,.15,-.40,.1,.39}, {"Frame",.20,.53,.15,.40,.1,.39},
	},
	pack_explorer = {
		{"Teal",1.35,1.9,.70,0,-.12,0}, {"Frame",1.52,.39,.75,0,.92,.02},
		{"Rust",.40,1.04,.57,-.83,-.15,.03}, {"Rust",.40,1.04,.57,.83,-.15,.03},
		{"Frame",1.27,.59,.37,0,-.59,.39}, {"Ember",.50,.12,.08,0,.26,.40},
		{"Trim",.14,1.72,.12,-.40,-.06,.40}, {"Trim",.14,1.72,.12,.40,-.06,.40},
	},
	pack_advanced = {
		{"Frame",1.92,1.62,.67,0,0,0}, {"Trim",.20,2.0,.67,-.95,0,.05},
		{"Trim",.20,2.0,.67,.95,0,.05}, {"Teal",1.43,.71,.46,0,.44,.4},
		{"Teal",.67,.57,.40,-.38,-.29,.41}, {"Teal",.67,.57,.40,.38,-.29,.41},
		{"Mint",1.38,.08,.07,0,.50,.66}, {"Mint",.40,.08,.07,-.38,-.31,.64},
		{"Mint",.40,.08,.07,.38,-.31,.64}, {"Frame",.8,.18,.29,0,.94,0},
	},
	gear_basic = {
		{"Frame",1.19,.96,.40,0,-.22,0}, {"Canvas",.32,.99,.51,-.46,.24,0,-16},
		{"Canvas",.32,.99,.51,.46,.24,0,16}, {"Rust",1.34,.24,.50,0,-.58,0},
		{"Trim",.50,.50,.20,0,-.10,.23,45}, {"Ember",.21,.21,.12,0,-.10,.36,45},
	},
	gear_reinforced = {
		{"Frame",1.47,1.22,.53,0,-.09,0}, {"Teal",.67,.43,.71,-.78,.39,0,-17},
		{"Teal",.67,.43,.71,.78,.39,0,17}, {"Trim",1.23,.29,.24,0,.22,.32},
		{"Trim",1.08,.27,.21,0,-.13,.33}, {"Teal",.90,.24,.19,0,-.44,.30},
		{"Ember",.32,.32,.12,0,.20,.49,45},
	},
	gear_advanced = {
		{"Frame",1.55,1.14,.58,0,-.12,0}, {"Trim",.64,.43,.71,-.92,.49,.02,27},
		{"Trim",.64,.43,.71,.92,.49,.02,-27}, {"Teal",.64,.94,.27,-.30,.05,.34,-17},
		{"Teal",.64,.94,.27,.30,.05,.34,17}, {"Trim",.73,.25,.31,0,-.57,.19},
		{"Mint",.35,.35,.12,0,.03,.52,45}, {"Mint",.15,.38,.12,-.73,.05,.43,-12},
		{"Mint",.15,.38,.12,.73,.05,.43,12},
	},
}

function Assets.CreateModel(reference)
	local design=designs[reference]
	if not design then return nil end
	local model=Instance.new("Model")
	model.Name=reference
	for _,piece in ipairs(design) do
		local part=Instance.new("Part")
		part.Name=piece[1]
		part.Size=Vector3.new(piece[2],piece[3],piece[4])
		part.CFrame=CFrame.new(piece[5],piece[6],piece[7])*CFrame.Angles(0,0,math.rad(piece[8] or 0))
		part.Color=Color3.fromRGB(table.unpack(palette[piece[1]]))
		part.Material=Enum.Material.SmoothPlastic
		part.Anchored=true
		part.CanCollide=false
		part.CanTouch=false
		part.CanQuery=false
		part.Parent=model
	end
	return model
end

function Assets.Icon(reference, parent, position, size)
	local model=Assets.CreateModel(reference)
	if not model then return end
	local frame=Instance.new("ViewportFrame")
	frame.Name="EquipmentIcon"
	frame.Size=size
	frame.Position=position
	frame.BackgroundTransparency=1
	frame.Ambient=Color3.fromRGB(174,187,185)
	frame.LightColor=Color3.fromRGB(255,240,216)
	frame.LightDirection=Vector3.new(-1,-2,-2)
	local camera=Instance.new("Camera")
	camera.FieldOfView=32
	camera.CFrame=CFrame.lookAt(Vector3.new(1.8,1.0,4.8),Vector3.zero)
	camera.Parent=frame
	frame.CurrentCamera=camera
	model.Parent=frame
	frame.Parent=parent
end

return Assets
