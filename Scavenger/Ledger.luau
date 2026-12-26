-- Pure inventory operations. Only required by the server; clients never submit rewards.
local C = require(game.ReplicatedStorage.Scavenger.Config)
local L = {}
local nextInstance=0
function L.ItemId(item) return type(item)=="table" and item.Id or item end
function L.Units(item)
	local def=C.Items[L.ItemId(item)]
	return type(item)=="table" and item.Units or (def and def.Rounds or 1)
end
function L.ItemValue(item)
	local def=C.Items[L.ItemId(item)]
	return def and math.floor(def.Value*L.Units(item)/(def.Rounds or 1)) or 0
end
function L.InventoryValue(state)
	if not state.BackpackItems then return L.Value(state.Unsecured) end
	local total=0;for _,item in pairs(state.BackpackItems) do total+=L.ItemValue(item) end;return total
end
function L.NewItem(id,purchased,units)
	nextInstance+=1
	local def=assert(C.Items[id])
	return "item:"..nextInstance,(purchased or def.Rounds) and {Id=id,Purchased=purchased or nil,Units=units or def.Rounds or 1} or id
end
function L.AddPurchased(state,id,quantity,capacity)
	if L.Count(state.Unsecured)+quantity>capacity then return false end
	local added={}
	for _=1,quantity do local key,item=L.NewItem(id,true);added[key]=item end
	state.BackpackItems=state.BackpackItems or L.Instances(state.Unsecured)
	for key,item in pairs(added) do state.BackpackItems[key]=item end
	state.Unsecured[id]=(state.Unsecured[id] or 0)+quantity
	return true
end
-- Profile serialization is a snapshot of the SAME backpack, never another inventory.
function L.PersistentItems(state)
	local result={}
	for _,item in pairs(state.BackpackItems or {}) do
		if type(item)=="table" and item.Purchased and C.IsPersistentSupply(item.Id) then table.insert(result,table.clone(item)) end
	end
	return result
end
function L.RestoreItems(records)
	local bag,items={},{}
	for _,item in ipairs(records or {}) do
		local key,record=L.NewItem(item.Id,true,item.Units)
		items[key]=record;bag[item.Id]=(bag[item.Id] or 0)+1
	end
	return bag,items
end
-- Counts remain the stash/profile format; transient items also have server-issued identities.
function L.Instances(bag)
	local items={}
	for id,q in pairs(bag) do
		for _=1,q do local key,item=L.NewItem(id);items[key]=item end
	end
	return items
end
function L.DescribeInstances(items)
	local list={}
	for instanceId,item in pairs(items) do
		local id=L.ItemId(item)
		local def=C.Items[id]
		table.insert(list,{InstanceId=instanceId,Id=id,Name=def.Name,Value=L.ItemValue(item),Units=L.Units(item),Purchased=type(item)=="table" and item.Purchased})
	end
	table.sort(list,function(a,b)return a.Id==b.Id and a.InstanceId<b.InstanceId or a.Id<b.Id end)
	return list
end
function L.InstanceCount(items)
	local count=0;for _ in pairs(items) do count+=1 end;return count
end
function L.TakeInstance(source,bag,items,instanceId,capacity)
	local item=source[instanceId];local id=L.ItemId(item)
	if not id or not C.Items[id] or items[instanceId] or L.Count(bag)>=capacity then return false end
	-- No yields: removal and insertion are one server transaction.
	source[instanceId]=nil;items[instanceId]=item;bag[id]=(bag[id] or 0)+1
	return true
end
function L.RemoveInstance(bag,items,instanceId)
	local id=L.ItemId(items[instanceId])
	if not id or not C.Items[id] or (bag[id] or 0)<1 then return false end
	items[instanceId]=nil;bag[id]-=1;if bag[id]==0 then bag[id]=nil end
	return id
end
-- Eligibility belongs to each authoritative record, never its item category or
-- a Roblox Tool's current parent. Tools/loadout and Secured are separate stores.
function L.DeathEligible(item)
	if not C.Items[L.ItemId(item)] then return false end
	return type(item)~="table" or not (item.Purchased or item.Persistent or item.Protected or item.Equipped or item.Secured)
end
function L.DeathItems(state)
	local result={}
	for key,item in pairs(state.BackpackItems or {}) do
		if L.DeathEligible(item) then result[key]=item end
	end
	return result
end
function L.CommitDeathItems(state,items)
	local counts={}
	-- Validate the entire snapshot before mutating either inventory. The caller
	-- creates the world container first and does not yield before this commit.
	for key,item in pairs(items) do
		if state.BackpackItems[key]~=item or not L.DeathEligible(item) then return false end
		local id=L.ItemId(item);counts[id]=(counts[id] or 0)+1
	end
	for id,count in pairs(counts) do if (state.Unsecured[id] or 0)<count then return false end end
	for key in pairs(items) do state.BackpackItems[key]=nil end
	for id,count in pairs(counts) do
		state.Unsecured[id]-=count;if state.Unsecured[id]==0 then state.Unsecured[id]=nil end
	end
	return true
end
function L.Count(bag)
	local n=0; for _,q in pairs(bag) do n+=q end; return n
end
function L.Value(bag)
	local n=0; for id,q in pairs(bag) do if C.Items[id] then n+=C.Items[id].Value*q end end; return n
end
function L.Merge(target, source)
	for id,q in pairs(source) do target[id]=(target[id] or 0)+q end
end
function L.Roll(tableId, rng)
	local t=assert(C.LootTables[tableId],"Unknown loot table")
	local total=0; for _,e in ipairs(t.Entries) do assert(C.Items[e[1]],"Unknown loot item");total+=e[2] end
	local bag={}
	for _=1,t.Rolls do
		local r=rng:NextNumber(0,total)
		for _,e in ipairs(t.Entries) do r-=e[2]; if r<=0 then bag[e[1]]=(bag[e[1]] or 0)+1;break end end
	end
	return bag
end
function L.Secure(state,cashOut)
	local moved=table.clone(state.Unsecured);local retained={};local bag={}
	for key,item in pairs(state.BackpackItems or {}) do
		if type(item)=="table" and item.Purchased then
			local id=item.Id;retained[key]=item;bag[id]=(bag[id] or 0)+1
			moved[id]-=1;if moved[id]==0 then moved[id]=nil end
		end
	end
	state.Unsecured=bag -- detach before any save, UI, or yielding work
	state.BackpackItems=retained
	local count=L.Count(moved)
	-- Extracted weapon IDs unlock permanent ownership, never cash or supply sales.
	for id in pairs(moved) do
		if C.Weapons.Variants[id] then
			state.OwnedWeapons[id]=true
			moved[id]=nil
		end
	end
	if not cashOut then L.Merge(state.Secured,moved) end
	return L.Value(moved),count
end
function L.SaleValue(bag)
	local value=0
	for id,q in pairs(bag) do
		if C.IsMarketItem(id) then value+=C.Items[id].Value*q end
	end
	return value
end
function L.Sell(state)
	local value=L.SaleValue(state.Secured)
	for id in pairs(state.Secured) do
		if C.IsMarketItem(id) then state.Secured[id]=nil end
	end
	return value
end
function L.Take(bag, target, capacity)
	local room=math.max(0,capacity-L.Count(target));local taken=0
	for id,q in pairs(bag) do
		local n=math.min(q,room)
		if n>0 then target[id]=(target[id] or 0)+n;bag[id]=q-n;room-=n;taken+=n;if bag[id]==0 then bag[id]=nil end end
	end
	return taken
end
return L
