-- Floor-relative collections. Apply a collection to a surveyed origin and choose
-- a named arrangement. Optional placements are omitted in the low-detail build.
local Assets = require(script.Parent.InteriorAssets)
local p = Assets.palette
local Collections = {}

local function item(asset, x, z, yaw, options, optional, elevation)
	return {asset=asset, offset=CFrame.new(x,elevation or 0,z)*CFrame.Angles(0,math.rad(yaw),0),
		options=options or {}, optional=optional}
end

local profiles = {
	Research = {
		style={finish=p.cream, accent=p.cyan, upholstery=p.teal, light=Color3.fromRGB(227,243,255)},
		arrangements={
			MaterialsAtlas={
				item("mat",1.5,10.9,0,{width=16.2,depth=9.8}),
				item("mat",12.7,22.8,-12,{width=14.4,depth=10.75}),
				item("wallPanel",-.55,0,0,{title="MATERIALS / ATLAS"}),
				item("workstation",.15,8.3,0,nil,false,.052),
				item("chair",.10,12.1,0,nil,false,.052),
				item("credenza",-14.5,1.48,0,{sampleTrays=true},false,-.046),
				item("plant",8.1,2.8,0,nil,false,-.046),
				item("bench",12.1,21.1,-12,{instruments=true},false,.052),
				item("chair",12.6,25.30,-12,nil,false,.052),
				item("light",1,6,0,{height=15.95,length=13,brightness=1.10}),
				item("light",12,22.2,-12,{height=15.95,brightness=1.15}),
				item("bench",17.7,54,179,{prep=true,width=9.6}),
				item("chair",17.5,50.05,179),
				item("shelves",-17.6,25.1,90,nil,false,-.046),
				item("light",15,53.6,0,{height=15.95,length=9,brightness=1.10}),
			},
			Compact={
				item("workstation",-3,4,0),
				item("chair",-3,8,0),
				item("bench",6,6,-90,{width=8.1}),
				item("light",0,5,0),
			},
			MaterialsLab={
				item("mat",-13,-17,0,{width=16,depth=9}),
				item("bench",-13,-18,0,{instruments=true},false,.052),
				item("chair",-13,-14,0,nil,false,.052),
				item("bench",10,-18,0,{prep=true,fixture=true,width=9.6}),
				item("chair",10,-14,0),
				item("workstation",0,9,180),
				item("chair",0,5,180),
				item("credenza",12,16,180,{sampleTrays=true}),
			},
			SystemsLab={
				item("mat",0,-17,0,{width=19,depth=9.2}),
				item("systemsConsole",0,-18,0,nil,false,.052),
				item("chair",-1.8,-14,0,nil,false,.052),
				item("systemsConsole",0,15,180),
				item("chair",1.8,11,180),
				item("shelves",11,19,180),
				item("credenza",-10,17,180),
			},
		},
	},
	Library={
		style={finish=p.oak,accent=p.moss,light=Color3.fromRGB(255,234,192)},
		arrangements={Reference={
			item("shelves",-4,1.25,0,{books=true}),
			item("shelves",3,1.25,0,{books=true}),
			item("roundTable",.5,9,0),
			item("chair",.5,12.8,0),
			item("chair",-3.3,9,-90),
			item("light",.5,9,0,{length=7}),
			item("plant",7.9,2,0,nil,true),
		}, TechnicalLibrary={
			item("shelves",-13,-21,0,{books=true}),
			item("shelves",-4,-21,0,{books=true,shortRun=true,sparseLabels=true}),
			item("shelves",5,-21,0,{books=true}),
			item("shelves",14,-21,0,{books=true,shortRun=true,sparseLabels=true},true),
			item("shelves",-17,-10,0,{books=true,shortRun=true,sparseLabels=true}),
			item("shelves",-8,-10,0,{books=true}),
			item("shelves",1,-10,0,{books=true,shortRun=true,sparseLabels=true},true),
			item("archiveTable",-12,12,0),
			item("visitorChair",-14.7,7.6,180),
			item("visitorChair",-9.3,16.4,0),
			item("archiveTable",14,12,0,{width=10.8}),
			item("visitorChair",11.3,7.6,180),
			item("visitorChair",16.7,16.4,0),
			item("intakeDesk",32,1,-90,{title="REFERENCE INDEX"}),
			item("chair",28,1,-90),
		}},
	},
	Administration={
		style={finish=p.oak,accent=p.navy,light=Color3.fromRGB(255,240,216)},
		arrangements={Office={
			item("wallPanel",0,0,0,{title="PROJECT INTAKE",notice=true}),
			item("credenza",-7,4,90),
			item("workstation",.5,8,180,{office=true}),
			item("chair",.5,4,180),
			item("chair",.5,12.2,0),
			item("light",.5,8,0),
			item("plant",7,2,0,nil,true),
		}, ProjectIntake={
			item("intakeDesk",-6,-7,180),
			item("chair",-7,-11.1,180),
			item("visitorChair",-8,-2.8,0),
			item("visitorChair",-4,-2.8,0),
			item("intakeDesk",-11,9,-90,{title="PROJECT REGISTER"}),
			item("chair",-15.1,8,-90),
			item("credenza",-12,19,180),
			item("credenza",-4,19,180),
			item("plant",15,-12,0,nil,true),
		}},
	},
	Conference={
		style={finish=p.oak,accent=p.teal,light=Color3.fromRGB(255,240,221)},
		arrangements={Review={
			item("wallPanel",0,0,0,{title="DESIGN REVIEW",notice=true}),
			item("roundTable",0,8,0,{diameter=7.8}),
			item("chair",-4.7,8,-90),
			item("chair",4.7,8,90),
			item("chair",-1.5,12,20),
			item("chair",1.5,12,-20),
			item("light",0,8,0,{length=8}),
		}, DesignReview={
			item("reviewTable",0,0,0),
			item("visitorChair",-5.4,-5.3,180,{arms=true}),
			item("visitorChair",0,-5.3,180,{arms=true}),
			item("visitorChair",5.4,-5.3,180,{arms=true}),
			item("visitorChair",-5.4,5.3,0,{arms=true}),
			item("visitorChair",0,5.3,0,{arms=true}),
			item("visitorChair",5.4,5.3,0,{arms=true}),
			item("reviewDisplay",13,0,-90),
		}},
	},
	Lounge={
		style={finish=p.oak,accent=p.rust,light=Color3.fromRGB(255,222,178)},
		arrangements={Conversation={
			item("sofa",-2,2.4,0),
			item("sofa",5,6.4,-90),
			item("roundTable",-1.6,6.4,0,{low=true,diameter=3.6}),
			item("light",0,6.4,0,{length=7}),
			item("plant",-7.2,3,0,nil,true),
		}, StaffCommons={
			item("sofa",-3,10,180),
			item("sofa",5,4,-90,{width=6.35,pillow=p.teal}),
			item("loungeTable",-3,3,0),
			item("loungeLamp",-9,9,0),
			item("refreshments",11,-5,-90),
			item("plant",11,10,0,nil,true),
		}},
	},
	Storage={
		style={finish=p.steel,accent=p.amber,light=Color3.fromRGB(223,236,255)},
		arrangements={Equipment={
			item("shelves",-4,1.25,0),
			item("shelves",3,1.25,0),
			item("credenza",8,6,-90),
			item("light",0,5,0),
		}},
	},
	Exhibition={
		style={finish=p.cream,accent=p.amber,light=Color3.fromRGB(255,244,219)},
		arrangements={Materials={
			item("wallPanel",0,0,0,{title="LATTICE STUDIES"}),
			item("plinth",-5,4.2,0),
			item("plinth",.4,7.3,0),
			item("plinth",5.2,4.6,0),
			item("light",0,6,0),
		}},
	},
}

-- options.finish/accent/light override the shared palette. options.name and
-- options.lowDetail affect the assembled model without modifying any profile.
function Collections.build(collection, arrangement, origin, options)
	options = options or {}
	local profile = assert(profiles[collection], "Unknown interior collection: " .. collection)
	local placements = assert(profile.arrangements[arrangement], "Unknown interior arrangement: " .. arrangement)
	local style = table.clone(profile.style)
	for _, key in {"finish","accent","upholstery","light"} do
		style[key] = options[key] or style[key]
	end
	local room = Instance.new("Model")
	room.Name = options.name or arrangement
	room.WorldPivot = origin
	room.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	for _, placement in placements do
		if options.lowDetail and placement.optional then continue end
		local furniture = Instance.new("Model")
		furniture.Name = placement.asset
		furniture.WorldPivot = CFrame.identity
		Assets[placement.asset](furniture,style,placement.options)
		furniture:PivotTo(origin*placement.offset)
		furniture.Parent = room
	end
	return room
end

return table.freeze(Collections)





