-- Pure inventory operations. Only required by the server; clients never submit rewards.
local C = require(game.ReplicatedStorage.Scavenger.Config)
local L = {}
local nextInstance=0
-- Counts remain the stash/profile format; transient items also have server-issued identities.
function L.Instances(bag)
	local items={}
	for id,q in pairs(bag) do
		for _=1,q do nextInstance+=1;items["item:"..nextInstance]=id end
	end
	return items
end
function L.DescribeInstances(items)
	local list={}
	for instanceId,id in pairs(items) do
		local def=C.Items[id]
		table.insert(list,{InstanceId=instanceId,Id=id,Name=def.Name,Value=def.Value})
	end
	table.sort(list,function(a,b)return a.Id==b.Id and a.InstanceId<b.InstanceId or a.Id<b.Id end)
	return list
end
function L.InstanceCount(items)
	local count=0;for _ in pairs(items) do count+=1 end;return count
end
function L.TakeInstance(source,bag,items,instanceId,capacity)
	local id=source[instanceId]
	if not id or not C.Items[id] or items[instanceId] or L.Count(bag)>=capacity then return false end
	-- No yields: removal and insertion are one server transaction.
	source[instanceId]=nil;items[instanceId]=id;bag[id]=(bag[id] or 0)+1
	return true
end
function L.RemoveInstance(bag,items,instanceId)
	local id=items[instanceId]
	if not id or not C.Items[id] or (bag[id] or 0)<1 then return false end
	items[instanceId]=nil;bag[id]-=1;if bag[id]==0 then bag[id]=nil end
	return id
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
	local total=0; for _,e in ipairs(t.Entries) do total+=e[2] end
	local bag={}
	for _=1,t.Rolls do
		local r=rng:NextNumber(0,total)
		for _,e in ipairs(t.Entries) do r-=e[2]; if r<=0 then bag[e[1]]=(bag[e[1]] or 0)+1;break end end
	end
	return bag
end
function L.Secure(state,cashOut)
	local moved=state.Unsecured
	state.Unsecured={} -- detach before any save, UI, or yielding work
	state.BackpackItems={}
	if not cashOut then L.Merge(state.Secured,moved) end
	return L.Value(moved),L.Count(moved)
end
function L.Sell(state)
	local value=L.Value(state.Secured)
	state.Secured={}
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
