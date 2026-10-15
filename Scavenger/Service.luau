local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local SS=game:GetService("ServerStorage")
local SSS=game:GetService("ServerScriptService")
local Run=game:GetService("RunService")
local C=require(RS.Scavenger.Config)
local L=require(script.Parent.Ledger)
local Profiles=require(script.Parent.Profiles)
local Service={States={},Phase="Waiting",RoundId=0,Deadline=0}
local states=Service.States
local map=workspace:WaitForChild("ScavengerMap")
local remote=RS.Scavenger.Action
local update=RS.Scavenger.Update
local rng=Random.new()
local contents={};local drops={};local holds={};local requestTimes={}
local usedSpawns={};local spawnOrder={};local initialized=false;local closing=false
local resultsDeadline=0
for id,entry in pairs(C.Marketplace.Catalog) do
	local def=assert(C.Items[id],"Marketplace item does not exist")
	assert(type(entry.BuyPrice)=="number" and entry.BuyPrice%1==0 and entry.BuyPrice>def.Value and def.Value>=0 and entry.BuyPrice<=C.Economy.MaxCash/C.Marketplace.MaxQuantity,"Invalid marketplace prices")
	assert(def.Heal or def.Weapon,"Unsupported marketplace supply")
end
local loading={};local releasing={}
local near
local function inventory(s)
	if not s.BackpackItems then s.BackpackItems=L.Instances(s.Unsecured) end
	return s.BackpackItems
end
local storage=Instance.new("Folder");storage.Name="ScavengerLoadouts";storage.Parent=SS
local function alive(player)
	local ch=player.Character;local h=ch and ch:FindFirstChildOfClass("Humanoid");local root=ch and ch:FindFirstChild("HumanoidRootPart")
	return h and h.Health>0 and root,h
end
local function active(player)
	local s=states[player];return s and s.SpectatorRound~=Service.RoundId and not s.Closing and not s.SaveFailed and s.Status=="Active" and Service.Phase=="Active" and workspace:GetServerTimeNow()<Service.Deadline and alive(player)
end
local function audience(player)
	local s=states[player]
	local spectating=s and Service.Phase=="Active" and not s.Closing and not s.SaveFailed and
		(s.Status=="Eliminated" or s.Status=="Extracted" or s.SpectatorRound==Service.RoundId) or false
	player:SetAttribute("SOOSpectating",spectating)
	player:SetAttribute("SOOSpectateEligible",not not (s and s.Participated==Service.RoundId and active(player)))
	if s then
		local target=s.SpectateTarget
		if not spectating or not target or not target.Parent or not active(target) then
			s.SpectateTarget=nil;player.ReplicationFocus=nil
		else player.ReplicationFocus=alive(target) end
	end
end
local function status(player,value)
	local s=states[player];if s then s.Status=value end
	player:SetAttribute("ScavengerStatus",value)
	audience(player)
end
local function describe(bag)
	local list={};for id,q in pairs(bag) do table.insert(list,{Id=id,Count=q}) end
	table.sort(list,function(a,b)return a.Id<b.Id end);return list
end
function Service.Send(player,message,openLoot,actionResult)
	local s=states[player];if not s or not player.Parent then return end
	for _,parent in pairs({player.Character,player:FindFirstChild("Backpack"),s.Loadout}) do
		if parent then for _,tool in ipairs(parent:GetChildren()) do if tool:IsA("Tool") then tool:SetAttribute("SOOReserve",Service.ReserveAmmo(player,tool.Name)) end end end
	end
	local container=s.OpenContainer
	if container and (not active(player) or not contents[container] or not near(player,container:FindFirstChild("Base"),C.InteractDistance,true)) then
		s.OpenContainer=nil;container=nil
	end
	local loot=container and contents[container]
	player:SetAttribute("ScavengerUnsecuredValue",L.InventoryValue(s))
	player:SetAttribute("ScavengerSecuredValue",L.Value(s.Secured))
	update:FireClient(player,{Phase=Service.Phase,Round=Service.RoundId,Deadline=Service.Deadline,
		Status=s.Status,Unsecured=describe(s.Unsecured),Secured=describe(s.Secured),
		UnsecuredValue=L.InventoryValue(s),SecuredValue=L.Value(s.Secured),
		Count=L.Count(s.Unsecured),Capacity=C.CarryLimit,Backpack=L.DescribeInstances(inventory(s)),
		Marketplace=Service.MarketSnapshot(player),
		CanDrop=not not (active(player) and C.DiscardDroppedItems),
		Container=loot and {Id=loot.Id,Name=container:GetAttribute("Area") or container.Name,Items=L.DescribeInstances(loot.Items)} or false,
		OpenLoot=openLoot,ActionResult=actionResult,ScavengerCash=s.ScavengerCash,CurrencyName=C.Economy.CurrencyName,
		SessionOnly=s.SessionOnly,SaveStatus=player:GetAttribute("ScavengerSaveStatus"),Message=message,ExtractUntil=s.ExtractUntil,Spawn=s.SpawnName})
end
local function broadcast()
	RS.Scavenger:SetAttribute("Phase",Service.Phase)
	RS.Scavenger:SetAttribute("Deadline",Service.Deadline)
	for p in pairs(states) do audience(p);Service.Send(p) end
end
local function finishIfEmpty()
	-- A round can open while characters are still loading. Require a deployment first.
	if closing or Service.Phase~="Active" or not next(usedSpawns) then return end
	for p,s in pairs(states) do
		if p.Parent and s.Participated==Service.RoundId and s.Status=="Active" and not s.Closing and not s.SaveFailed and alive(p) then return end
	end
	-- EndRound changes Phase before any cleanup, guarding competing departure/timeout callbacks.
	Service.EndRound()
end
near=function(player,part,distance,checkSight)
	local root=alive(player);if not root or not part or not part:IsDescendantOf(map) then return false end
	if (root.Position-part.Position).Magnitude>distance then return false end
	if checkSight then
		local rp=RaycastParams.new();rp.FilterDescendantsInstances={player.Character,part.Parent};rp.RespectCanCollide=true
		local delta=part.Position-root.Position
		local hit=workspace:Raycast(root.Position,delta,rp)
		if hit and hit.Distance<delta.Magnitude-0.5 then return false end
	end
	return true
end
local function protect(player)
	local root,h=alive(player);if not root then return end
	local ff=player.Character:FindFirstChild("ScavengerSafe")
	if not ff then ff=Instance.new("ForceField");ff.Name="ScavengerSafe";ff.Visible=false;ff.Parent=player.Character end
	h:UnequipTools();root.Anchored=player:GetAttribute("SOOSpectating")==true;root.AssemblyLinearVelocity=Vector3.zero
	player.Character:PivotTo(CFrame.new(C.WaitingPosition+Vector3.new(rng:NextNumber(-7,7),0,rng:NextNumber(-7,7))))
end
local function cancelExtract(player,message)
	local s=states[player];if not s then return end
	local extracting=s.ExtractToken~=nil
	s.ExtractUntil=nil;s.ExtractToken=nil
	if s.ExtractDamage then s.ExtractDamage:Disconnect();s.ExtractDamage=nil end
	if extracting and message then Service.Send(player,message) end
end
local function saveProfile(player,s)
	if s.Closing or s.SaveFailed then return end
	if not Profiles.Save(player,s,false) and states[player]==s and not s.Closing then
		s.SaveFailed=true;player:SetAttribute("ScavengerDataReady",false)
		cancelExtract(player)
		-- Freeze reward mutations immediately after a failed save/lease loss.
		if s.Status=="Active" then Service.Drop(player) end
		status(player,"SaveFailed");protect(player)
		Service.Send(player,"Scavenger profile saving failed. Rejoin shortly; recent progress may not have saved.")
		finishIfEmpty()
		player:Kick("Scavenger profile saving is unavailable. Rejoin shortly; recent progress may not have saved.")
	end
end
local function publishCash(player,s)
	-- Attributes are display mirrors, never the source for balance or saving.
	player:SetAttribute("ScavengerCash",s.ScavengerCash)
end
function Service.CanSell(player)
	local s=states[player];local root=alive(player)
	return s and not s.Closing and not s.SaveFailed and not player:GetAttribute("SOOSpectating") and s.Status~="Active" and root and (root.Position-C.WaitingPosition).Magnitude<=30
end
local function saleItems(s,id)
	local list={}
	for key,item in pairs(inventory(s)) do
		if L.ItemId(item)==id then table.insert(list,{Key=key,Value=L.ItemValue(item)}) end
	end
	table.sort(list,function(a,b)return a.Value==b.Value and a.Key<b.Key or a.Value>b.Value end)
	return list
end
function Service.MarketSnapshot(player)
	local s=states[player];if not s then return nil end
	if not s.MarketToken then s.MarketToken=game:GetService("HttpService"):GenerateGUID(false);s.MarketSequence=0 end
	local entries={};local free=math.max(0,C.CarryLimit-L.Count(s.Unsecured))
	for id,def in pairs(C.Items) do
		local catalog=C.Marketplace.Catalog[id];local totals={};local total=0
		for i,item in ipairs(saleItems(s,id)) do total+=item.Value;totals[i]=total end
		table.insert(entries,{Id=id,BuyPrice=catalog and catalog.BuyPrice,SellPrice=def.Value,Category=catalog and catalog.Category or "Salvage",
			Reserve=def.Weapon and Service.ReserveAmmo(player,def.Weapon),Loaded=def.Weapon and s.WeaponAmmo and s.WeaponAmmo[def.Weapon] or 0,
			Owned=s.Unsecured[id] or 0,Stash=s.Secured[id] or 0,SaleTotals=totals,
			BuyMax=catalog and math.min(C.Marketplace.MaxQuantity,free,math.floor(s.ScavengerCash/catalog.BuyPrice)) or 0})
	end
	table.sort(entries,function(a,b)return a.Category==b.Category and a.Id<b.Id or a.Category<b.Category end)
	return {Token=s.MarketToken,Sequence=s.MarketSequence,Entries=entries,CanSell=not not Service.CanSell(player),
		CanBuy=not s.Closing and not s.SaveFailed and not player:GetAttribute("SOOSpectating") and not not alive(player),Free=free}
end
function Service.MarketTransaction(player,request)
	local s=states[player]
	if not s or s.Closing or s.SaveFailed or not player.Parent or not player:GetAttribute("ScavengerDataReady") then return {Ok=false,Message="Your profile is not ready."} end
	if not s.MarketToken or type(request)~="table" or request.Token~=s.MarketToken or type(request.Sequence)~="number" or request.Sequence%1~=0 or request.Sequence<1 or request.Sequence>2147483647 then return {Ok=false,Message="Invalid marketplace request. Reopen the market."} end
	local sequence=request.Sequence
	if sequence<=s.MarketSequence then
		if sequence==s.MarketSequence and s.MarketResult then return s.MarketResult end
		return {Sequence=sequence,Ok=false,Message="This request has already expired. Refresh the market."}
	end
	-- Monotonic session sequence: all replays remain rejected with constant memory.
	s.MarketSequence=sequence
	local function result(ok,message)
		local r={Sequence=sequence,Ok=ok,Message=message};s.MarketResult=r;return r
	end
	local now=os.clock()
	if now-(s.MarketTime or -math.huge)<C.Marketplace.RequestInterval then return result(false,"Please wait a moment before another transaction.") end
	s.MarketTime=now
	if player:GetAttribute("SOOSpectating") or not alive(player) then return result(false,"Wait until you are alive and no longer spectating.") end
	local id=request.Id;local q=request.Quantity;local def=type(id)=="string" and C.Items[id]
	if not def then return result(false,"That item is unavailable.") end
	if type(q)~="number" or q%1~=0 or q<1 or q>C.Marketplace.MaxQuantity then return result(false,"Choose a whole quantity from 1 to "..C.Marketplace.MaxQuantity..".") end
	local amount
	if request.Mode=="Buy" then
		local entry=C.Marketplace.Catalog[id]
		if not entry then return result(false,"This item is not available to buy.") end
		amount=entry.BuyPrice*q
		if s.ScavengerCash<amount then return result(false,"Insufficient "..C.Economy.CurrencyName..". You need "..(amount-s.ScavengerCash).." more.") end
		if not L.AddPurchased(s,id,q,C.CarryLimit) then return result(false,"Backpack full: this purchase needs "..q.." free slots.") end
		s.ScavengerCash-=amount
	elseif request.Mode=="Sell" then
		if not Service.CanSell(player) then return result(false,"Sell at the safe area after your round. Extract your loot first.") end
		if request.Source=="Stash" then
			if (s.Secured[id] or 0)<q then return result(false,"You do not own that many secured items.") end
			amount=def.Value*q
			if s.ScavengerCash>C.Economy.MaxCash-amount then return result(false,"Cash limit reached. Items retained.") end
			s.Secured[id]-=q;if s.Secured[id]==0 then s.Secured[id]=nil end
		elseif request.Source=="Backpack" and C.Marketplace.Catalog[id] then
			local items=saleItems(s,id)
			if #items<q then return result(false,"You do not own that many backpack items.") end
			amount=0;for i=1,q do amount+=items[i].Value end
			if s.ScavengerCash>C.Economy.MaxCash-amount then return result(false,"Cash limit reached. Items retained.") end
			for i=1,q do L.RemoveInstance(s.Unsecured,s.BackpackItems,items[i].Key) end
		else return result(false,"This item cannot be sold from that inventory.") end
		s.ScavengerCash+=amount
	else return result(false,"Choose Buy or Sell.") end
	-- All ownership/cash mutations above are bounded and do not yield. Saving
	-- snapshots both together under the existing profile lease after this commit.
	local r=result(true,(request.Mode=="Buy" and "Purchased " or "Sold ")..q.." × "..def.Name.." for "..amount.." Cash.")
	publishCash(player,s);task.spawn(saveProfile,player,s)
	return r
end
function Service.InitializeAmmo(player,tool)
	local s=states[player];if not s then return end
	for _,def in pairs(C.Items) do
		if def.Weapon==tool.Name then
			s.WeaponAmmo=s.WeaponAmmo or table.clone(C.Marketplace.StarterLoaded)
			tool:SetAttribute("_ammo",s.WeaponAmmo[tool.Name] or 0);tool:SetAttribute("_reloading",false)
			return
		end
	end
end
function Service.RecordAmmo(player,tool)
	local s=states[player];if not s then return end
	s.WeaponAmmo=s.WeaponAmmo or {};s.WeaponAmmo[tool.Name]=tool:GetAttribute("_ammo")
	if not s.AmmoSavePending then
		s.AmmoSavePending=true
		task.delay(2,function()s.AmmoSavePending=nil;if states[player]==s then saveProfile(player,s) end end)
	end
end
function Service.ReserveAmmo(player,weapon)
	local s=states[player];local total=0;if not s then return 0 end
	for _,item in pairs(inventory(s)) do local def=C.Items[L.ItemId(item)];if def and def.Weapon==weapon then total+=L.Units(item) end end
	return total
end
function Service.ReloadAmmo(player,tool)
	if not active(player) or tool.Parent~=player.Character then return false end
	local s=states[player];local id
	for key,def in pairs(C.Items) do if def.Weapon==tool.Name then id=key;break end end
	if not id then return false end
	local def=C.Items[id];local loaded=tool:GetAttribute("_ammo");local need=def.Magazine-loaded
	if need<=0 then return false end
	local transferred=0
	-- Consume partial packs first. A nonempty remainder still occupies its slot.
	local keys={};for key,item in pairs(inventory(s)) do if L.ItemId(item)==id then table.insert(keys,key) end end
	table.sort(keys,function(a,b)return L.Units(s.BackpackItems[a])<L.Units(s.BackpackItems[b]) end)
	for _,key in ipairs(keys) do
		if need==0 then break end
		local item=s.BackpackItems[key];local units=L.Units(item);local take=math.min(units,need)
		need-=take;transferred+=take
		if take==units then L.RemoveInstance(s.Unsecured,s.BackpackItems,key)
		else s.BackpackItems[key]={Id=id,Units=units-take,Purchased=true} end
	end
	if transferred==0 then Service.Send(player,"No reserve ammo for "..tool.Name..". Buy a pack in the marketplace.");return false end
	tool:SetAttribute("_ammo",loaded+transferred);Service.RecordAmmo(player,tool);Service.Send(player)
	return true
end
function Service.TryPurchase(player,weaponName,deliver)
	local s=states[player];local price=C.Economy.WeaponPrices[weaponName]
	if player:GetAttribute("SOOSpectating") then return false,"Purchases are unavailable while spectating." end
	if not s or s.Closing or s.SaveFailed or not player.Parent or not player:GetAttribute("ScavengerDataReady") then return false,"Your Scavenger profile is not ready. Please wait." end
	if not alive(player) then return false,"Wait until you respawn to purchase a weapon." end
	if not price then return false,"That weapon is unavailable." end
	if s.OwnedWeapons[weaponName] then return false,"You already own "..weaponName.."." end
	if s.ScavengerCash<price then return false,"Insufficient Scavenger Cash. You need "..(price-s.ScavengerCash).." more." end
	-- Shop delivery clones a validated template without yielding. Commit ownership
	-- and cash together before UI/save callbacks can run; client only supplies a name.
	if not deliver(player,weaponName) then return false,"Weapon delivery failed. Your cash was not charged." end
	s.OwnedWeapons[weaponName]=true;s.ScavengerCash-=price
	publishCash(player,s);Service.Send(player,"Purchased "..weaponName.." for "..price.." "..C.Economy.CurrencyName..".")
	task.spawn(saveProfile,player,s)
	return true,"Purchased "..weaponName..". Owned across Scavenger rounds."
end
local function keepLoadout(player)
	local s=states[player];if not s then return end
	for _,parent in pairs({player.Character,player:FindFirstChild("Backpack")}) do
		if parent then for _,v in ipairs(parent:GetChildren()) do if v:IsA("Tool") then v.Parent=s.Loadout end end end
	end
end
local function restoreLoadout(player)
	local s=states[player];local bag=player:FindFirstChild("Backpack");if not s or not bag then return end
	for _,v in ipairs(s.Loadout:GetChildren()) do
		local duplicate=bag:FindFirstChild(v.Name) or (player.Character and player.Character:FindFirstChild(v.Name))
		if duplicate and duplicate:IsA("Tool") then duplicate:Destroy() end
		v.CanBeDropped=false;v.Parent=bag
	end
end
local function bindSearch(prompt,callback)
	holds[prompt]={}
	prompt.PromptButtonHoldBegan:Connect(function(p)
		if active(p) and prompt.Enabled and near(p,prompt.Parent,C.InteractDistance,true) then holds[prompt][p]=os.clock() end
	end)
	prompt.Triggered:Connect(function(p)
		local began=holds[prompt] and holds[prompt][p]
		if holds[prompt] then holds[prompt][p]=nil end
		if not began or os.clock()-began<C.SearchSeconds-0.1 or os.clock()-began>20 then return end
		callback(p)
	end)
end
local function renderContainer(model,empty)
	model:SetAttribute("Looted",empty)
	model.Base.Search.Enabled=Service.Phase=="Active"
	model.Base.Search.MaxActivationDistance=C.InteractDistance
	model.Base.Search.HoldDuration=C.SearchSeconds
	model.Base.Search.ActionText="Inspect loot"
	model.Lid.CFrame=model.Base.CFrame * ((empty or contents[model].Opened) and CFrame.new(0,2.3,1.7)*CFrame.Angles(math.rad(-105),0,0) or CFrame.new(0,1.25,0))
	model.Base.Label.TextLabel.Text=empty and "SEARCHED / EMPTY" or (model:GetAttribute("ContainerType")=="Medical" and "MEDICAL SUPPLIES" or "SCAVENGED VALUABLES")
end
function Service.Loot(player,model)
	if not active(player) or not contents[model] then return false end
	if not near(player,model:FindFirstChild("Base"),C.InteractDistance,true) then return false end
	states[player].OpenContainer=model;contents[model].Opened=true
	renderContainer(model,L.InstanceCount(contents[model].Items)==0)
	Service.Send(player,nil,true)
	return true
end
function Service.CloseLoot(player)
	local s=states[player];if not s or not s.OpenContainer then return end
	s.OpenContainer=nil;Service.Send(player)
end
function Service.TakeItem(player,containerId,instanceId)
	if type(containerId)~="string" or type(instanceId)~="string" then return false,"Invalid item request. Search the chest again." end
	if not active(player) then return false,"Loot can only be taken while you are alive in an active round." end
	local s=states[player];local model=s.OpenContainer;local loot=model and contents[model]
	if not loot or loot.Id~=containerId or not near(player,model:FindFirstChild("Base"),C.InteractDistance,true) then
		Service.Send(player,"Search a nearby container to take its loot.");return false,"Search a nearby container to take its loot."
	end
	if not loot.Items[instanceId] then Service.Send(player,"That item has already been taken.");return false,"That item has already been taken. Chest refreshed." end
	if not L.TakeInstance(loot.Items,s.Unsecured,inventory(s),instanceId,C.CarryLimit) then
		Service.Send(player,"Backpack full. Drop an item to free a slot.");return false,"Backpack full. Drop an item to free a slot."
	end
	renderContainer(model,L.InstanceCount(loot.Items)==0)
	-- Notify every viewer after the atomic transfer, including other players at this chest.
	for p,other in pairs(states) do if p==player or other.OpenContainer==model then Service.Send(p) end end
	return true,"Taken "..C.Items[L.ItemId(s.BackpackItems[instanceId])].Name.."."
end
function Service.DropItem(player,instanceId)
	if type(instanceId)~="string" then return false,"Invalid item request. Reopen your backpack." end
	if not active(player) or not C.DiscardDroppedItems then return false,"Manual dropping is unavailable right now." end
	local s=states[player];local id=L.RemoveInstance(s.Unsecured,inventory(s),instanceId)
	if not id then Service.Send(player,"That item is no longer in your backpack.");return false,"That item is no longer in your backpack. List refreshed." end
	Service.Send(player,"Discarded "..C.Items[id].Name..". One backpack slot freed.")
	task.spawn(saveProfile,player,s)
	return true,"Discarded "..C.Items[id].Name..". One backpack slot freed."
end
function Service.Pickup(player,model)
	local items=drops[model]
	if not items or not active(player) or not near(player,model.PrimaryPart,C.InteractDistance,true) then return false end
	local owner=model:GetAttribute("BossRewardOwner")
	if owner and owner~=player.UserId then Service.Send(player,"This Commander cache belongs to another contributor.");return false end
	local s=states[player];local taken=0
	for instanceId in pairs(items) do
		if L.TakeInstance(items,s.Unsecured,inventory(s),instanceId,C.CarryLimit) then taken+=1 end
	end
	if taken==0 then Service.Send(player,"Bag full.");return false end
	if L.InstanceCount(items)==0 then
		drops[model]=nil;holds[model.PrimaryPart.Search]=nil;model:Destroy()
	else model.PrimaryPart.Search.ObjectText="Dropped loot: "..L.InstanceCount(items).." items" end
	Service.Send(player,"Recovered "..taken.." unsecured items.");return true
end
local function createDrop(bag,pos,name,owner,ch)
	local rp=RaycastParams.new();rp.FilterDescendantsInstances={ch or map.Drops,map.Drops};rp.RespectCanCollide=true
	local hit=workspace:Raycast(pos+Vector3.new(0,2,0),Vector3.new(0,-12,0),rp)
	if hit then pos=hit.Position+Vector3.new(0,0.65,0) end
	local model=Instance.new("Model");model.Name=name
	if owner then model:SetAttribute("BossRewardOwner",owner) end
	local part=Instance.new("Part");part.Name="Bag";part.Size=Vector3.new(2.2,1.3,1.6);part.Color=Color3.fromRGB(198,149,68);part.Material=Enum.Material.Fabric;part.Anchored=true;part.CanCollide=false;part.Position=pos;part.Parent=model;model.PrimaryPart=part
	local prompt=Instance.new("ProximityPrompt");prompt.Name="Search";prompt.ActionText="Recover loot";prompt.ObjectText=(owner and "Commander reward: " or "Dropped loot: ")..L.InstanceCount(bag).." items";prompt.HoldDuration=C.SearchSeconds;prompt.MaxActivationDistance=C.InteractDistance;prompt.Parent=part
	model.Parent=map.Drops;drops[model]=bag
	bindSearch(prompt,function(p)Service.Pickup(p,model)end)
	return model
end
function Service.Drop(player)
	local s=states[player];if not s or L.Count(s.Unsecured)==0 then return nil end
	local bag=inventory(s);s.Unsecured={};s.BackpackItems={};s.OpenContainer=nil
	task.spawn(saveProfile,player,s)
	local ch=player.Character;local root=ch and ch:FindFirstChild("HumanoidRootPart")
	local pos=root and root.Position or s.LastPosition or C.WaitingPosition
	-- Use the most recent valid in-map position for void/disconnect deaths.
	if pos.Y < -140 or pos.Y > 0 then pos=s.LastPosition or C.Spawns[1].Position+Vector3.new(0,3,0) end
	return createDrop(bag,pos,"ScavengedLoot_"..player.UserId,nil,ch)
end
-- Server-only reward entrypoint; not dispatched by the inventory Action remote.
function Service.GrantBossLoot(player,token,position)
	if not active(player) then return false end
	local s=states[player];s.BossRewardClaims=s.BossRewardClaims or {}
	if s.BossRewardClaims[token] then return false end
	local bag=table.clone(C.Boss.RewardBaseline);L.Merge(bag,L.Roll(C.Boss.RewardTable,rng))
	-- Each owner gets a separate cache beside the corpse. Full bags retain unclaimed items.
	local angle=(player.UserId%8)*math.pi/4
	local pos=position+Vector3.new(math.cos(angle)*4,0,math.sin(angle)*4)
	local model=createDrop(L.Instances(bag),pos,"CommanderReward_"..player.UserId,player.UserId)
	s.BossRewardClaims[token]=model
	Service.Send(player,"Commander defeated! Your personal reward cache is beside the boss. Collect and extract to cash out.")
	return true,model
end
local function eliminate(player)
	local s=states[player];if not s or s.Status~="Active" then return end
	status(player,"Eliminated");cancelExtract(player)
	Service.Drop(player);keepLoadout(player)
	player:SetAttribute("Deaths",(player:GetAttribute("Deaths") or 0)+1)
	Service.Send(player,"ELIMINATED — unsecured loot dropped. Your loadout and secured stash are safe.")
	finishIfEmpty()
end
function Service.Secure(player,reason)
	local s=states[player]
	if not s or s.Closing or s.SaveFailed or s.Status~="Active" or not alive(player) then return false end
	if reason=="timer" then
		if Service.Phase~="Results" then return false end
	elseif reason=="extract" then
		if not active(player) or not s.ExtractToken or workspace:GetServerTimeNow()<s.ExtractUntil then return false end
	else return false end
	status(player,reason=="timer" and "Survived" or "Extracted")
	cancelExtract(player)
	local payable=table.clone(s.Unsecured)
	for _,item in pairs(inventory(s)) do if type(item)=="table" and item.Purchased then payable[item.Id]-=1 end end
	local expected=L.Value(payable)
	-- At the integer limit retain the loot in stash instead of losing any value.
	local paid=s.ScavengerCash<=C.Economy.MaxCash-expected
	local value,count=L.Secure(s,paid)
	if paid then s.ScavengerCash+=value;publishCash(player,s) end
	protect(player)
	Service.Send(player,(reason=="timer" and "SURVIVED" or "EXTRACTED").." — "..count.." loot / "..value.." "..C.Economy.CurrencyName..(paid and " awarded. Purchased supplies retained." or " secured in stash; cash balance limit reached."))
	finishIfEmpty()
	task.spawn(saveProfile,player,s)
	return true
end
function Service.StartExtract(player,zone)
	local s=states[player]
	if not active(player) or s.ExtractToken or zone.Parent~=map.Extractions or not near(player,zone.Beacon,11,true) then return false end
	local token={};s.ExtractToken=token;s.ExtractUntil=workspace:GetServerTimeNow()+C.ExtractSeconds
	local _,hum=alive(player);local previousHealth=hum.Health
	s.ExtractDamage=hum.HealthChanged:Connect(function(health)
		if health<previousHealth and s.ExtractToken==token then
			cancelExtract(player,"Extraction cancelled by damage.")
		end
		previousHealth=health
	end)
	Service.Send(player,"Extracting — stay inside the green zone. Taking damage cancels extraction.")
	task.spawn(function()
		while s.ExtractToken==token do
			local root,h=alive(player)
			local offset=root and zone.Pad.CFrame:PointToObjectSpace(root.Position)
			if not active(player) or not root or math.abs(offset.X)>8 or math.abs(offset.Z)>8 or math.abs(offset.Y)>7 or h.Health<previousHealth then
				cancelExtract(player,"Extraction cancelled. Stay in the zone and avoid damage.");return
			end
			previousHealth=h.Health
			if workspace:GetServerTimeNow()>=s.ExtractUntil then Service.Secure(player,"extract");return end
			task.wait(0.1)
		end
	end)
	return true
end
function Service.Sell(player)
	local s=states[player];local root=alive(player)
	if player:GetAttribute("SOOSpectating") then return false,"Sell secured stash after the round ends." end
	if not s or s.Closing or s.SaveFailed or s.Status=="Active" or not root or (root.Position-C.WaitingPosition).Magnitude>30 then return false,"Sell secured stash at the safe area after your round." end
	local value=L.Value(s.Secured);if value==0 then Service.Send(player,"No secured items to sell.");return false,"No secured items to sell." end
	if s.ScavengerCash>C.Economy.MaxCash-value then Service.Send(player,"Cash balance limit reached; stash retained.");return false,"Cash balance limit reached; stash retained." end
	L.Sell(s);s.ScavengerCash+=value;publishCash(player,s)
	Service.Send(player,"Sold secured loot for "..value.." "..C.Economy.CurrencyName..".")
	task.spawn(saveProfile,player,s);return true,"Sold secured loot for "..value.." "..C.Economy.CurrencyName.."."
end
function Service.Heal(player,id)
	if not active(player) or type(id)~="string" then return false,"Healing is available while alive in an active round." end
	local s=states[player];local def=C.Items[id];local _,hum=alive(player)
	if not def or not def.Heal or (s.Unsecured[id] or 0)<1 then return false,"No medical item available in your backpack." end
	if hum.Health>=hum.MaxHealth then return false,"Health is already full. Medical item retained." end
	local consumed=false
	for instanceId,itemId in pairs(inventory(s)) do
		if L.ItemId(itemId)==id then consumed=L.RemoveInstance(s.Unsecured,s.BackpackItems,instanceId);break end
	end
	if not consumed then return false,"Medical item is no longer available. Backpack refreshed." end
	hum.Health=math.min(hum.MaxHealth,hum.Health+def.Heal);Service.Send(player,"Used "..def.Name..".");task.spawn(saveProfile,player,s);return true,"Used "..def.Name.."."
end
local function nextSpawn()
	local used=0;for _ in pairs(usedSpawns) do used+=1 end
	if used>=math.min(C.MaxPlayersPerRound,#C.Spawns) then return nil end
	for _,index in ipairs(spawnOrder) do
		if usedSpawns[index] then continue end
		local spawn=map.Spawns:FindFirstChild("Start"..index)
		if not spawn then continue end
		local safe=true
		for p,other in pairs(states) do
			local root=alive(p)
			if other.Status=="Active" and root and (root.Position-spawn.Position).Magnitude<C.SpawnSafetyDistance then safe=false;break end
		end
		if safe then return index end
	end
	return nil
end
local function deploy(player)
	local s=states[player];local index=nextSpawn()
	if s and s.SpectatorRound==Service.RoundId then return false end
	if s and Service.Phase=="Active" and s.Status=="Waiting" and s.Participated~=Service.RoundId then
		local used=0;for _ in pairs(usedSpawns) do used+=1 end
		if used>=math.min(C.MaxPlayersPerRound,#C.Spawns) or Service.Deadline-workspace:GetServerTimeNow()<=C.LateJoinCutoff then
			s.SpectatorRound=Service.RoundId;audience(player);protect(player);return false
		end
	end
	if not s or s.SpectatorRound==Service.RoundId or s.Closing or s.SaveFailed or not player.Parent or Service.Phase~="Active" or not index or s.Participated==Service.RoundId or not alive(player) then return false end
	local spawn=map.Spawns:FindFirstChild("Start"..index)
	usedSpawns[index]=true;s.Participated=Service.RoundId;s.SpawnName=C.Spawns[index].Name
	s.Unsecured,s.BackpackItems=L.RestoreItems(L.PersistentItems(s));s.OpenContainer=nil
	status(player,"Active");player.Character.HumanoidRootPart.Anchored=false;restoreLoadout(player)
	player.Neutral=true;player.Team=nil
	local ff=player.Character:FindFirstChild("ScavengerSafe");if ff then ff:Destroy() end
	local initial=player.Character:FindFirstChildOfClass("ForceField");if initial then initial:Destroy() end
	player.Character:PivotTo(spawn.CFrame+Vector3.new(0,3,0));s.LastPosition=spawn.Position+Vector3.new(0,3,0)
	local _,hum=alive(player);hum.Health=hum.MaxHealth
	RS.FirstPersonEvent:FireClient(player)
	Service.Send(player,"FIND → SURVIVE → EXTRACT. One life. Start: "..s.SpawnName)
	return true
end
local function onCharacter(player,ch)
	local hum=ch:WaitForChild("Humanoid",10);local root=ch:WaitForChild("HumanoidRootPart",10)
	if not hum or not root or not states[player] or states[player].Closing or player.Character~=ch then return end
	restoreLoadout(player);protect(player)
	-- Preserve normal tools: manual dropping would otherwise bypass death protection.
	local function retain(tool)
		if tool:IsA("Tool") then
			tool.CanBeDropped=false
			Service.InitializeAmmo(player,tool)
			if player:GetAttribute("SOOSpectating") and tool.Parent==ch then tool.Parent=player:FindFirstChild("Backpack") end
		end
	end
	for _,parent in ipairs({ch,player:WaitForChild("Backpack")}) do
		for _,tool in ipairs(parent:GetChildren()) do retain(tool) end
		parent.ChildAdded:Connect(retain)
	end
	hum.Died:Connect(function()
		eliminate(player);keepLoadout(player)
		task.delay(3,function()if player.Parent and not closing and states[player] and not states[player].Closing and player.Character==ch then player:LoadCharacterAsync() end end)
	end)
	if Service.Phase=="Active" then deploy(player) end
	audience(player)
end
local function addPlayer(player)
	if closing or loading[player] or states[player] then return end
	loading[player]=true
	player.Neutral=true;player.Team=nil;player:SetAttribute("ScavengerStatus","Loading")
	player:SetAttribute("Kills",0);player:SetAttribute("Deaths",0)
	local profile=Profiles.Load(player)
	if not profile then loading[player]=nil; player:Kick("Your Scavenger stash could not be safely loaded. Please rejoin shortly.");return end
	local folder=Instance.new("Folder");folder.Name=tostring(player.UserId);folder.Parent=storage
	local carried,items=L.RestoreItems(profile.CarriedItems)
	local s={Status="Waiting",Unsecured=carried,BackpackItems=items,WeaponAmmo=profile.WeaponAmmo or table.clone(C.Marketplace.StarterLoaded),Secured=profile.Secured,ScavengerCash=profile.ScavengerCash,OwnedWeapons=profile.OwnedWeapons,SessionOnly=profile.SessionOnly,Loadout=folder,Participated=-1,LeaseToken=profile.LeaseToken}
	states[player]=s;status(player,"Waiting");publishCash(player,s);player:SetAttribute("ScavengerDataReady",true)
	if not player.Parent or closing then s.Closing=true;player:SetAttribute("ScavengerDataReady",false);states[player]=nil;Profiles.Save(player,s,true);folder:Destroy();loading[player]=nil;return end
	loading[player]=nil
	player.CharacterAdded:Connect(function(ch)onCharacter(player,ch)end)
	player.CharacterRemoving:Connect(function()
		if s.Status=="Active" then eliminate(player) end
		keepLoadout(player)
	end)
	player:GetAttributeChangedSignal("ScavengerCash"):Connect(function()Service.Send(player)end)
	player:GetAttributeChangedSignal("ScavengerSaveStatus"):Connect(function()Service.Send(player)end)
	player:LoadCharacterAsync()
	Service.Send(player,"Find shared containers. Unsecured loot drops on death; survive or extract to secure it.")
end
function Service.StartRound()
	if closing or Service.Phase=="Active" then return false end
	Service.RoundId+=1;Service.Phase="Active";Service.Deadline=workspace:GetServerTimeNow()+C.RoundSeconds
	usedSpawns={};spawnOrder={}
	for i=1,#C.Spawns do spawnOrder[i]=i end
	for i=#spawnOrder,2,-1 do local j=rng:NextInteger(1,i);spawnOrder[i],spawnOrder[j]=spawnOrder[j],spawnOrder[i] end
	for model in pairs(drops) do holds[model.PrimaryPart.Search]=nil;model:Destroy() end;drops={}
	contents={}
	for _,s in pairs(states) do s.OpenContainer=nil;s.BossRewardClaims={} end
	for _,model in ipairs(map.Containers:GetChildren()) do
		contents[model]={Id=Service.RoundId..":"..model.Name,Items=L.Instances(L.Roll(model:GetAttribute("LootTable"),rng)),Opened=false}
		renderContainer(model,false)
	end
	SSS.Shop.RoundPhase:Fire("start")
	local queue=Players:GetPlayers()
	-- Longest waiting players go first; ties shuffle so join order cannot dominate.
	for i=#queue,2,-1 do local j=rng:NextInteger(1,i);queue[i],queue[j]=queue[j],queue[i] end
	table.sort(queue,function(a,b)return (states[a] and states[a].Participated or 0)<(states[b] and states[b].Participated or 0)end)
	for _,p in ipairs(queue) do
		if states[p] and not states[p].Closing and not states[p].SaveFailed then states[p].SpectatorRound=nil;cancelExtract(p);status(p,"Waiting");p:SetAttribute("Kills",0);p:SetAttribute("Deaths",0);deploy(p) end
	end
	broadcast();return true
end
function Service.EndRound()
	if Service.Phase~="Active" then return end
	Service.Phase="Results";Service.Deadline=0
	for p in pairs(states) do audience(p);local root=alive(p);if root then root.Anchored=false end end
	-- Keep the Results pause without restarting the clients' battlefield countdown.
	resultsDeadline=workspace:GetServerTimeNow()+C.ResultsSeconds
	for p,s in pairs(states) do
		if s.Status=="Active" then if alive(p) then Service.Secure(p,"timer") else eliminate(p) end end
	end
	for _,m in ipairs(map.Containers:GetChildren()) do m.Base.Search.Enabled=false end
	SSS.Shop.RoundPhase:Fire("end");broadcast()
end
function Service.Init()
	if initialized then return end;initialized=true
	Players.CharacterAutoLoads=false
	-- Existing camera event doubles as a streaming-focus request. It grants no
	-- participation or rewards; target eligibility comes from this manager.
	RS.FirstPersonEvent.OnServerEvent:Connect(function(p,userId)
		local s=states[p]
		if not s or not p:GetAttribute("SOOSpectating") then return end
		if userId==nil then s.SpectateTarget=nil;p.ReplicationFocus=nil;return end
		if type(userId)~="number" or userId~=userId or userId%1~=0 or math.abs(userId)>9007199254740991 then return end
		local target=Players:GetPlayerByUserId(userId)
		if target==p or not target or not active(target) or states[target].Participated~=Service.RoundId then return end
		s.SpectateTarget=target;p.ReplicationFocus=alive(target)
	end)
	workspace.BlueSpawn.Enabled=false;workspace.RedSpawn.Enabled=false
	-- Update the existing map sign at runtime; preserve authored geometry/properties.
	local traderLabel=map.Trader:FindFirstChild("Label")
	local traderText=traderLabel and traderLabel:FindFirstChildOfClass("TextLabel")
	if traderText then traderText.Text="SAFE AREA / SUPPLY MARKET\nBUY SUPPLIES · SELL SECURED LOOT" end
	map.Trader.Trade.ActionText="Open marketplace";map.Trader.Trade.ObjectText="Supplies & secured loot"
	for _,m in ipairs(map.Containers:GetChildren()) do bindSearch(m.Base.Search,function(p)Service.Loot(p,m)end) end
	for _,z in ipairs(map.Extractions:GetChildren()) do z.Beacon.Extract.Triggered:Connect(function(p)Service.StartExtract(p,z)end) end
	map.Trader.Trade.Triggered:Connect(function(p)Service.Send(p,nil,nil,{OpenMarket=true})end)
	remote.OnServerEvent:Connect(function(p,action,id,itemId,requestId)
		if type(action)~="string" or not states[p] then return end
		if action=="Market" then
			local st=states[p];local at=os.clock()
			if at-(st.MarketRemoteAt or -math.huge)<0.1 then return end
			st.MarketRemoteAt=at
			local r=Service.MarketTransaction(p,id)
			Service.Send(p,nil,nil,{Market=r});return
		end
		local now=os.clock()
		-- Closing a window must not be lost to the pickup throttle.
		if action=="CloseLoot" then Service.CloseLoot(p);return end
		-- Optional correlation metadata preserves the old remote argument contract.
		local correlated=type(requestId)=="string" and #requestId<=64
		if now-(requestTimes[p] or 0)<0.25 then
			if correlated then Service.Send(p,nil,nil,{Id=requestId,Ok=false,Message="Please wait a moment before another action."}) end
			return
		end
		requestTimes[p]=now
		local ok,message
		if action=="Sync" then Service.Send(p);return
		elseif action=="Sell" then ok,message=Service.Sell(p)
		elseif action=="Heal" then ok,message=Service.Heal(p,id)
		elseif action=="Take" then ok,message=Service.TakeItem(p,id,itemId)
		elseif action=="Drop" then ok,message=Service.DropItem(p,id)
		else ok=false;message="Unknown inventory action. Reopen your backpack." end
		if correlated then Service.Send(p,nil,nil,{Id=requestId,Ok=ok==true,Message=message or "Action could not be completed. Please try again."}) end
	end)
	SSS.Blaster.Events.Eliminated.Event:Connect(function(killer,hum)
		if not killer or not states[killer] or states[killer].Status~="Active" then return end
		if hum:GetAttribute("ScavengerCounted") then return end;hum:SetAttribute("ScavengerCounted",true)
		killer:SetAttribute("Kills",(killer:GetAttribute("Kills") or 0)+1)
	end)
	RS.TDM.LeaveRoom.OnServerEvent:Connect(function(p)
		if Run:IsStudio() then Service.Send(p,"Return to lobby is available in the published experience.");return end
		local s=states[p];if not s or s.Leaving then return end;s.Leaving=true
		-- Leaving forfeits unsecured loot through PlayerRemoving after teleport succeeds.
		local ok=pcall(function()game:GetService("TeleportService"):TeleportAsync(C.LobbyPlaceId,{p})end)
		if not ok then s.Leaving=false;Service.Send(p,"Could not return to lobby. Please try again.") end
	end)
	game:GetService("TeleportService").TeleportInitFailed:Connect(function(p)
		local s=states[p]
		if s and s.Leaving then s.Leaving=false;Service.Send(p,"Could not return to lobby. Please try again.") end
	end)
	Players.PlayerAdded:Connect(function(p)task.spawn(addPlayer,p)end)
	local function releasePlayer(p,s)
		if releasing[p] then return end
		releasing[p]=s
		s.Closing=true;p:SetAttribute("ScavengerDataReady",false)
		cancelExtract(p)
		if s.Status=="Active" then status(p,"Left");Service.Drop(p) end
		-- Detach before UpdateAsync yields: round/remote callbacks cannot mutate a final snapshot.
		states[p]=nil;requestTimes[p]=nil
		for model in pairs(drops) do
			if model:GetAttribute("BossRewardOwner")==p.UserId then
				holds[model.PrimaryPart.Search]=nil;drops[model]=nil;model:Destroy()
			end
		end
		p.ReplicationFocus=nil;s.SpectateTarget=nil
		p:SetAttribute("SOOSpectating",false);p:SetAttribute("SOOSpectateEligible",false)
		for _,h in pairs(holds) do h[p]=nil end
		finishIfEmpty()
		local saved=Profiles.Save(p,s,true)
		if not saved then warn("Scavenger final profile save failed for user "..p.UserId) end
		s.Loadout:Destroy();releasing[p]=nil
	end
	Players.PlayerRemoving:Connect(function(p)
		local s=states[p];if s then releasePlayer(p,s) end
	end)
	for _,p in ipairs(Players:GetPlayers()) do task.spawn(addPlayer,p) end
	game:BindToClose(function()
		closing=true
		for p,s in pairs(states) do task.spawn(releasePlayer,p,s) end
		local untilTime=os.clock()+25
		while (next(releasing) or next(loading)) and os.clock()<untilTime do task.wait(0.1) end
	end)
	task.spawn(function()
		while not closing do
			task.wait(60)
			for p,s in pairs(states) do task.spawn(saveProfile,p,s) end
		end
	end)
	task.spawn(function()
		while not closing do
			for p,s in pairs(states) do
				local root=alive(p)
				if s.OpenContainer and (not active(p) or not near(p,s.OpenContainer:FindFirstChild("Base"),C.InteractDistance,true)) then
					s.OpenContainer=nil;Service.Send(p)
				end
				if root then
					if s.Status=="Active" and root.Position.Y>-137 and root.Position.Y<0 then s.LastPosition=root.Position
					elseif s.Status~="Active" and (root.Position-C.WaitingPosition).Magnitude>25 then protect(p) end
					if s.Status=="Waiting" and Service.Phase=="Active" then deploy(p) end
				end
				audience(p)
			end
			task.wait(0.5)
		end
	end)
	task.spawn(function()
		while not closing do
			Service.Phase="Intermission";Service.Deadline=workspace:GetServerTimeNow()+C.IntermissionSeconds;broadcast()
			while not closing and (workspace:GetServerTimeNow()<Service.Deadline or next(states)==nil) do task.wait(0.5) end
			if closing then return end
			Service.StartRound()
			while Service.Phase=="Active" and workspace:GetServerTimeNow()<Service.Deadline do
				finishIfEmpty() -- Fallback for stale character/state callbacks; departures also check immediately.
				task.wait(0.25)
			end
			Service.EndRound()
			while workspace:GetServerTimeNow()<resultsDeadline do task.wait(0.25) end
		end
	end)
end
return Service
