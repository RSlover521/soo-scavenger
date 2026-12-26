-- Item presentation contract; fixtures never change production definitions.
do
	local colorMethods={}
	local function color(r,g,b)return setmetatable({R=r,G=g,B=b},{__index=colorMethods})end
	function colorMethods:Lerp(other,t)return color(self.R+(other.R-self.R)*t,self.G+(other.G-self.G)*t,self.B+(other.B-self.B)*t)end
	object('ModuleScript','RarityPresentation',net)
	local rarity=loadSource('RarityPresentation.luau',{Color3={fromRGB=function(r,g,b)return color(r/255,g/255,b/255)end}})
	moduleValues.RarityPresentation=rarity
	local divine=rarity.WeaponColor("Divine")
	check("Divine weapons use #03E8FC",divine.R==3/255 and divine.G==232/255 and divine.B==252/255)
	local expected={Common={116,123,133},Uncommon={67,182,107},Rare={68,142,240},Epic={166,106,241},Legendary={247,112,184},Mythic={243,155,63},Fabled={243,210,108}}
	local _,_,pink=rarity.Rank(moduleValues.Progression.Resolve(68000))
	local _,_,red=rarity.Rank(moduleValues.Progression.Resolve(168000))
	local _,_,orange=rarity.Rank(moduleValues.Progression.Resolve(668000))
	local _,_,gold=rarity.Rank(moduleValues.Progression.Resolve(1668000))
	check("rank colors preserve existing item palette",pink.B>pink.G and red.R>red.B*2
		and orange==rarity.GetColor("Mythic") and gold==rarity.GetColor("Fabled"))
	local function luminance(c)
		local function linear(v)return v<=0.04045 and v/12.92 or ((v+0.055)/1.055)^2.4 end
		return 0.2126*linear(c.R)+0.7152*linear(c.G)+0.0722*linear(c.B)
	end
	for tier,rgb in pairs(expected) do
		local accent=rarity.GetColor(tier)
		check(tier..' uses requested rarity identity',math.abs(accent.R*255-rgb[1])<1e-6 and math.abs(accent.G*255-rgb[2])<1e-6 and math.abs(accent.B*255-rgb[3])<1e-6)
		check(tier..' normalizes capitalization and whitespace',rarity.Normalize('  '..tier:upper()..'  ')==tier:lower())
		local readable=true
		for _,state in ipairs({{},{Selected=true},{Hovered=true},{Pressed=true},{Disabled=true}}) do
			local bg=rarity.GetStyle(tier,state).Background
			for _,text in ipairs({color(236/255,240/255,224/255),color(255/255,196/255,94/255),rarity.MutedText,color(124/255,231/255,175/255)}) do
				readable=readable and (luminance(text)+0.05)/(luminance(bg)+0.05)>=4.5
			end
		end
		check(tier..' backgrounds keep names prices descriptions and ownership readable in every state',readable)
	end
	for _,value in ipairs({'','unknown','Unsupported',false,42,{}}) do
		check('invalid rarity safely falls back: '..tostring(value),rarity.Normalize(value)==nil and rarity.GetColor(value)==rarity.GetColor('Common'))
	end
	check('missing rarity safely falls back without assigning a tier',rarity.Normalize(nil)==nil and rarity.GetColor(nil)==rarity.GetColor('Common'))
	local count=0;for _,def in pairs(C.Items) do if def.Kind=='Weapon' or def.Kind=='Ammo' then continue end;count+=1;assert(def.Rarity==nil,'Existing item assignments changed') end
	check('nine non-weapon, non-ammo items retain neutral styling',count==9)
end
