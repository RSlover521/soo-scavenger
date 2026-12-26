local C = require(game.ReplicatedStorage.Scavenger.Config)
local Config = require(game.ReplicatedStorage.Scavenger.EquipmentConfig)
local E = {}

local function integer(value, minimum, maximum)
	return type(value)=="number" and value%1==0 and value>=minimum and value<=maximum
end

for _,slot in ipairs(Config.Slots) do
	if not Config.Default[slot] then continue end
	local def=assert(Config.Items[Config.Default[slot]],"Missing default equipment")
	assert(def.Slot==slot and def.Available and def.BuyPrice==0 and def.SellValue==0,"Invalid default equipment")
end
for id,def in pairs(Config.Items) do
	assert(#id<=64 and id:match("^[a-z][a-z0-9_]*$") and not C.Items[id],"Invalid or conflicting equipment ID")
	assert(Config.Default[def.Slot]~=nil and integer(def.Tier,1,C.Economy.MaxCash),"Invalid equipment slot or tier")
	assert(type(def.Available)=="boolean","Invalid equipment availability")
	for _,field in ipairs({"Name","Category","Description","Rarity","Icon","Model"}) do
		assert(type(def[field])=="string" and def[field]~="","Missing equipment "..field.." for "..id)
	end
	assert((def.Slot=="Backpack" and def.BuyPrice==nil and def.SellValue==0) or integer(def.BuyPrice,0,C.Economy.MaxCash) and integer(def.SellValue,0,def.BuyPrice)
		and (def.SellValue==0 or def.SellValue<def.BuyPrice),"Invalid equipment prices")
	assert(def.Slot~="Backpack" or (integer(def.AdditionalCapacity,1,C.Economy.MaxCash) and def.Capacity==C.CarryLimit+def.AdditionalCapacity),"Invalid backpack capacity")
	assert(type(def.Stats)=="table" and integer(def.Stats.BonusHealth or 0,0,C.Economy.MaxCash),"Invalid equipment health bonus")
end

function E.Clean(raw)
	raw=type(raw)=="table" and raw or {}
	local owned, equipped={}, {}
	for id,value in pairs(type(raw.Owned)=="table" and raw.Owned or {}) do
		-- Keep retired entitlements if their definition returns in a later release.
		if type(id)=="string" and #id<=64 and id:match("^[a-z][a-z0-9_]*$") and value==true then owned[id]=true end
	end
	local saved=type(raw.Equipped)=="table" and raw.Equipped or {}
	for _,slot in ipairs(Config.Slots) do
		local default=Config.Default[slot]
		if default then owned[default]=true end
		local id=saved[slot]
		local def=type(id)=="string" and Config.Items[id]
		if id==false then
			equipped[slot]=false
		else
			equipped[slot]=(def and def.Available and def.Slot==slot and owned[id]) and id or default
		end
	end
	return {Owned=owned,Equipped=equipped}
end

function E.Capacity(equipment)
	local id=equipment and equipment.Equipped.Backpack
	return id and Config.Items[id].Capacity or C.CarryLimit
end

function E.Snapshot(equipment, canManage)
	local owned={}
	for id in pairs(equipment.Owned) do
		if Config.Items[id] and Config.Items[id].Available then owned[id]=true end
	end
	local pack=Config.Items[equipment.Equipped.Backpack]
	local gear=equipment.Equipped.Gear
	return {
		Owned=owned,Equipped=table.clone(equipment.Equipped),CanManage=canManage,
		BackpackName=pack and pack.Name or "No backpack",
		BackpackRarity=pack and pack.Rarity,
		BackpackSummary=pack and string.format("%s +%d · %d total",pack.Rarity,pack.AdditionalCapacity,pack.Capacity)
			or string.format("No backpack · %d base slots",C.CarryLimit),
		GearName=gear and Config.Items[gear].Name or false,
	}
end

function E.Change(state, def, id, mode, count)
	local equipment=state.Equipment
	local owned, equipped=equipment.Owned, equipment.Equipped
	if mode=="Buy" then
		if owned[id] then return false,"You already own "..def.Name.."." end
		local price=def.BuyPrice
		if not price then return false,"This backpack is unavailable for direct purchase." end
		if state.ScavengerCash<price then
			return false,"Insufficient Cash. You need "..(price-state.ScavengerCash).." more."
		end
		state.ScavengerCash-=price
		owned[id]=true
		return true,"Purchased "..def.Name.." for "..price.." Cash."
	elseif mode=="Sell" then
		if not owned[id] then return false,"You do not own "..def.Name.."." end
		if def.SellValue==0 then return false,def.Name.." cannot be sold." end
		if equipped[def.Slot]==id then return false,"Change your equipped "..string.lower(def.Slot).." before selling." end
		if state.ScavengerCash>C.Economy.MaxCash-def.SellValue then return false,"Cash limit reached. Equipment retained." end
		owned[id]=nil
		state.ScavengerCash+=def.SellValue
		return true,"Sold "..def.Name.." for "..def.SellValue.." Cash."
	elseif mode=="Equip" then
		if not owned[id] then return false,"You do not own "..def.Name.."." end
		if equipped[def.Slot]==id then return false,def.Name.." is already equipped." end
		if def.Capacity and count>def.Capacity then
			return false,string.format("%s holds %d slots. Free %d slots before switching.",def.Name,def.Capacity,count-def.Capacity)
		end
		equipped[def.Slot]=id
		return true,"Equipped "..def.Name.."."
	elseif mode=="Unequip" then
		if equipped[def.Slot]~=id then return false,def.Name.." is not equipped." end
		if def.Slot=="Backpack" and count>C.CarryLimit then
			return false,string.format("Without a backpack you have %d slots. Free %d before unequipping.",C.CarryLimit,count-C.CarryLimit)
		end
		equipped[def.Slot]=false
		return true,"Unequipped "..def.Name.."."
	end
	return false,"Choose Buy, Sell, Equip or Unequip."
end

function E.ApplyHealth(state, humanoid)
	local gear=state.Equipment.Equipped.Gear
	local bonus=gear and Config.Items[gear].Stats.BonusHealth or 0
	local previous=state.EquipmentHumanoid==humanoid and state.EquipmentHealthBonus or 0
	state.EquipmentHumanoid=humanoid
	state.EquipmentHealthBonus=bonus
	if bonus==previous then return end
	-- Health percentage survives a swap, including repeated upgrades/downgrades.
	local ratio=humanoid.Health/humanoid.MaxHealth
	humanoid.MaxHealth+=bonus-previous
	humanoid.Health=humanoid.MaxHealth*ratio
end

return E
