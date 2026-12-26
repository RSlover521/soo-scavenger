local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local SS=game:GetService("ServerStorage")
local SSS=game:GetService("ServerScriptService")
local C=require(RS.Scavenger.Config)
local W=C.Weapons
local L=require(script.Parent.Ledger)
local Profiles=require(script.Parent.Profiles)
local Progression=require(script.Parent.Progression)
local Deployment=require(script.Parent.Deployment)
local Locations=require(script.Parent.DeploymentConfig)
local World=require(script.Parent.DeploymentWorld)
local DropWorld=require(script.Parent.DropWorld)
local SpectatorBody=require(script.Parent.SpectatorBody)
local Tutorial=require(script.Parent.Tutorial)
local Objectives=require(script.Parent.Objectives)
local Missions=require(script.Parent.Missions)
local EquipmentConfig=require(RS.Scavenger.EquipmentConfig)
local Equipment=require(script.Parent.Equipment)
local Dagger=require(script.Parent.Dagger)
local Service={States={},Phase="Waiting",RoundId=0,Deadline=0}
local states=Service.States
local multiplayer
local map=workspace:WaitForChild("ScavengerMap")
local remote=RS.Scavenger.Action
local update=RS.Scavenger.Update
local rng=Random.new()
local contents={};local drops={};local holds={};local requestTimes={}
local nextDrop=0
local usedSpawns={};local reservations={};local extractionUsage={}
local guaranteedExit
local planning=false;local deploying=false;local initialized=false;local closing=false
local resultsDeadline=0
for id,entry in pairs(C.Marketplace.Catalog) do
	local def=assert(C.Items[id],"Marketplace item does not exist")
	assert(type(entry.BuyPrice)=="number" and entry.BuyPrice%1==0 and entry.BuyPrice>def.Value and def.Value>=0 and entry.BuyPrice<=C.Economy.MaxCash/C.Marketplace.MaxQuantity,"Invalid marketplace prices")
	assert(def.Heal or def.Weapon,"Unsupported marketplace supply")
end
local loading={};local releasing={}
local near
local function containerValid(player,model,loot)
	return loot and (not loot.Owner or loot.Owner==player.UserId) and loot.Round==Service.RoundId and model:IsDescendantOf(map) and
		(loot.Kind~="PlayerDrop" or model:IsDescendantOf(map.Drops))
end
local function inventory(s)
	if not s.BackpackItems then s.BackpackItems=L.Instances(s.Unsecured) end
	return s.BackpackItems
end
local function payableLoot(s)
	local bag=table.clone(s.Unsecured)
	for _,item in pairs(inventory(s)) do
		if type(item)=="table" and item.Purchased then bag[item.Id]-=1;if bag[item.Id]==0 then bag[item.Id]=nil end end
	end
	return bag
end
local storage=Instance.new("Folder");storage.Name="ScavengerLoadouts";storage.Parent=SS
local function alive(player)
	local ch=player.Character;local h=ch and ch:FindFirstChildOfClass("Humanoid");local root=ch and ch:FindFirstChild("HumanoidRootPart")
	return h and h.Health>0 and root,h
end
local function active(player)
	local s=states[player];return not closing and s and s.SpectatorRound~=Service.RoundId and not s.Closing and not s.SaveFailed and s.Status=="Active" and Service.Phase=="Active" and workspace:GetServerTimeNow()<Service.Deadline and alive(player)
end
local function audience(player)
	local s=states[player]
	local spectating=s and Service.Phase=="Active" and not s.Closing and not s.SaveFailed and
		(s.Status=="Eliminated" or s.Status=="Extracted" or s.SpectatorRound==Service.RoundId) or false
	player:SetAttribute("SOOSpectating",spectating)
	player:SetAttribute("SOOSpectateEligible",not not (s and s.Participated==Service.RoundId and active(player)))
	SpectatorBody.Set(player,spectating)
	if s then
		local target=s.SpectateTarget
		if not spectating or not target or not target.Parent or not active(target) then
			s.SpectateTarget=nil;player.ReplicationFocus=nil
		else player.ReplicationFocus=alive(target) end
	end
end
local function status(player,value)
	local s=states[player];if s then s.Status=value;if value~="Active" then s.Extraction=nil end end
	player:SetAttribute("ScavengerStatus",value)
	audience(player)
end
local function describe(bag)
	local list={};for id,q in pairs(bag) do table.insert(list,{Id=id,Count=q}) end
	table.sort(list,function(a,b)return a.Id<b.Id end);return list
end
local function exitSnapshot(exit)
	return exit and {Id=exit.Id,Name=exit.Name,Position=exit.Position,Round=Service.RoundId} or false
end
function Service.Send(player,message,openLoot,actionResult)
	local s=states[player];if not s or not player.Parent then return end
	for _,parent in pairs({player.Character,player:FindFirstChild("Backpack"),s.Loadout}) do
		if parent then for _,tool in ipairs(parent:GetChildren()) do if tool:IsA("Tool") then tool:SetAttribute("SOOReserve",Service.ReserveAmmo(player,tool.Name)) end end end
	end
	local container=s.OpenContainer
	if container and (not active(player) or not containerValid(player,container,contents[container]) or not near(player,container:FindFirstChild("Base"),C.InteractDistance,true)) then
		s.OpenContainer=nil;container=nil
	end
	local loot=container and contents[container]
	local chestTitle=loot and loot.Kind=="Chest" and "Loot Chest" or nil
	local ownedWeapons, knownWeapons = {}, {}
	for name in pairs(C.Marketplace.StarterLoaded) do knownWeapons[name] = true end
	for name in pairs(s.OwnedWeapons) do if W.Owns(s.OwnedWeapons,name) then knownWeapons[name]=true end end
	for name in pairs(knownWeapons) do table.insert(ownedWeapons, name) end
	table.sort(ownedWeapons,function(a,b)
		local x,y=W.Variants[a],W.Variants[b]
		if x.Base==y.Base then return x.Order<y.Order end
		return x.Base<y.Base
	end)
	player:SetAttribute("ScavengerUnsecuredValue",L.InventoryValue(s))
	player:SetAttribute("ScavengerSecuredValue",L.SaleValue(s.Secured))
	local inRound=active(player)
	update:FireClient(player,{Phase=Service.Phase,Round=Service.RoundId,Deadline=Service.Deadline,
		Matchmaking=s.Matchmaking,Status=s.Status,Queued=s.Queued~=false,Unsecured=describe(s.Unsecured),Secured=describe(s.Secured),
		UnsecuredValue=L.InventoryValue(s),SecuredValue=L.SaleValue(s.Secured),
		CarriedLootValue=L.Value(payableLoot(s)),
		Count=L.Count(s.Unsecured),Capacity=Equipment.Capacity(s.Equipment),Backpack=L.DescribeInstances(inventory(s)),
		OwnedWeapons=ownedWeapons,WeaponLoadout=W.Loadout(s.OwnedWeapons,s.WeaponLoadout),CanSelectWeapon=not multiplayer or not multiplayer.IsMatch,
		Equipment=Equipment.Snapshot(s.Equipment or Equipment.Clean(nil),not closing and not not Service.CanSell(player)),
		Marketplace=Service.MarketSnapshot(player),
		Tutorial=Tutorial.Snapshot(s),Objectives=Objectives.Snapshot(s),Results=s.Results or s.XPResult or false,
		Progression=Progression.Resolve(s.LifetimeXP or 0),
		Missions=Missions.Snapshot(s),
		CanDrop=not not (active(player) and C.DiscardDroppedItems),
		Container=loot and {Id=loot.Id,Kind=loot.Kind,Private=loot.Owner~=nil,Name=container:GetAttribute("Area") or container.Name,Title=chestTitle,Items=L.DescribeInstances(loot.Items)} or false,
		OpenLoot=openLoot,ActionResult=actionResult,ScavengerCash=s.ScavengerCash,CurrencyName=C.Economy.CurrencyName,
		SessionOnly=s.SessionOnly,SaveStatus=player:GetAttribute("ScavengerSaveStatus"),Message=message,ExtractUntil=s.ExtractUntil,
		Extraction=inRound and exitSnapshot(s.Extraction),
		GuaranteedExtraction=inRound and exitSnapshot(guaranteedExit)})
end
local function broadcast()
	RS.Scavenger:SetAttribute("Phase",Service.Phase)
	RS.Scavenger:SetAttribute("Round",Service.RoundId)
	RS.Scavenger:SetAttribute("Deadline",Service.Deadline)
	for p in pairs(states) do audience(p);Service.Send(p) end
end
local function finishIfEmpty()
	-- A round can open while characters are still loading. Require a deployment first.
	if closing or deploying or Service.Phase~="Active" or not next(usedSpawns) then return end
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
	s.ExtractUntil=nil;s.ExtractToken=nil;s.ExtractZone=nil
	if s.ExtractDamage then s.ExtractDamage:Disconnect();s.ExtractDamage=nil end
	if extracting and message then Service.Send(player,message) end
end
local function saveProfile(player,s)
	if s.Closing or s.SaveFailed then return false end
	local saved=Profiles.Save(player,s,false)
	if not saved and states[player]==s and not s.Closing then
		s.SaveFailed=true;player:SetAttribute("ScavengerDataReady",false)
		cancelExtract(player)
		-- Freeze reward mutations immediately after a failed save/lease loss.
		if s.Status=="Active" then
			-- Retain combat credit if final release can recover from this outage.
			Progression.Settle(s,Service.RoundId)
			Service.Drop(player)
		end
		status(player,"SaveFailed");protect(player)
		Service.Send(player,"STASH profile saving failed. Rejoin shortly; recent progress may not have saved.")
		finishIfEmpty()
		player:Kick("STASH profile saving is unavailable. Rejoin shortly; recent progress may not have saved.")
	end
	return saved
end
local function publishCash(player,s)
	-- Attributes are display mirrors, never the source for balance or saving.
	player:SetAttribute("ScavengerCash",s.ScavengerCash)
end
function Service.MissionAction(player,mode,id,hidden)
	local s=states[player]
	if not s or s.Closing or s.SaveFailed or not player.Parent or not player:GetAttribute("ScavengerDataReady") then return false,"Your profile is not ready." end
	if s.MissionClaimBusy then return false,"A reward claim is being saved." end
	if mode=="Track" then
		if Missions.Preference(s,id,hidden) and not s.MissionPreferenceSavePending then
			s.MissionPreferenceSavePending=true
			task.delay(2,function()
				s.MissionPreferenceSavePending=nil
				if states[player]==s then saveProfile(player,s) end
			end)
		end
		return true
	end
	if mode~="Claim" then return false,"Invalid mission action." end
	-- Lock and commit before the first yield. Every retry sees the claimed flag.
	s.MissionClaimBusy=true
	s.MissionClaimId=id
	local ok,message=Missions.Claim(s,id)
	if ok then
		-- Cash and claim flag share one atomic UpdateAsync snapshot and lease.
		-- On an ambiguous failure do not roll back/retry a second payout: the
		-- existing save-failure path freezes this session; rejoin reads the pair.
		ok=saveProfile(player,s)
		if ok then publishCash(player,s) else message="Claim could not be confirmed. Rejoin to reload your saved balance and mission." end
	end
	s.MissionClaimBusy=nil;s.MissionClaimId=nil
	return ok,message
end
local function progressChanged(player,s,changed,bonus,completed)
	if bonus and bonus>0 then
		s.RoundObjectiveCash=(s.RoundObjectiveCash or 0)+bonus;publishCash(player,s)
	end
	if changed or (completed and #completed>0) then task.spawn(saveProfile,player,s) end
end
local function tutorialVersion(s)
	local t=Tutorial.Persist(s)
	return t.Stage..":"..tostring(t.Completed)..":"..tostring(t.Skipped)
end
function Service.CanSell(player)
	if multiplayer and multiplayer.IsMatch then return false end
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
	if multiplayer and multiplayer.IsMatch then return nil end
	local s=states[player];if not s then return nil end
	if not s.MarketToken then s.MarketToken=game:GetService("HttpService"):GenerateGUID(false);s.MarketSequence=0 end
	local entries={};local free=math.max(0,Equipment.Capacity(s.Equipment)-L.Count(s.Unsecured))
	for id,def in pairs(C.Items) do
		if not C.IsMarketItem(id) then continue end
		local catalog=C.Marketplace.Catalog[id];local totals={};local total=0
		for i,item in ipairs(saleItems(s,id)) do total+=item.Value;totals[i]=total end
		table.insert(entries,{Id=id,BuyPrice=catalog and catalog.BuyPrice,SellPrice=def.Value,Category=catalog and catalog.Category or "Salvage",
			Reserve=def.Weapon and Service.ReserveAmmo(player,def.Weapon),Loaded=def.Weapon and s.WeaponAmmo and s.WeaponAmmo[(s.WeaponLoadout or {})[def.Weapon] or def.Weapon] or 0,
			Owned=s.Unsecured[id] or 0,Stash=s.Secured[id] or 0,SaleTotals=totals,
			BuyMax=catalog and math.min(C.Marketplace.MaxQuantity,free,math.floor(s.ScavengerCash/catalog.BuyPrice)) or 0})
	end
	table.sort(entries,function(a,b)
		if a.Category~=b.Category then return a.Category<b.Category end
		local left,right=C.Ammo.Variants[a.Id],C.Ammo.Variants[b.Id]
		if left and right and left.Base==right.Base then return left.Order<right.Order end
		return a.Id<b.Id
	end)
	return {Token=s.MarketToken,Sequence=s.MarketSequence,Entries=entries,CanSell=not not Service.CanSell(player),
		CanBuy=not s.Closing and not s.SaveFailed and not player:GetAttribute("SOOSpectating") and not not alive(player),Free=free}
end
function Service.MarketTransaction(player,request)
	if multiplayer and multiplayer.IsMatch then return {Ok=false,Message="Trade in the lobby."} end
	local s=states[player]
	if closing or not s or s.Closing or s.SaveFailed or not player.Parent or not player:GetAttribute("ScavengerDataReady") then return {Ok=false,Message="Your profile is not ready."} end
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
	local id=request.Id;local q=request.Quantity
	local item=type(id)=="string" and EquipmentConfig.Items[id]
	if item then
		if not item.Available then return result(false,"That equipment is unavailable.") end
		if q~=1 then return result(false,"Choose one piece of equipment.") end
		if not Service.CanSell(player) then return result(false,"Manage equipment at the safe-area Supply Exchange between deployments.") end
		s.Equipment=s.Equipment or Equipment.Clean(nil)
		local ok,message=Equipment.Change(s,item,id,request.Mode,L.Count(s.Unsecured))
		local response=result(ok,message)
		if ok then
			if item.Slot=="Gear" and (request.Mode=="Equip" or request.Mode=="Unequip") then
				local _,humanoid=alive(player)
				Equipment.ApplyHealth(s,humanoid)
			end
			publishCash(player,s);task.spawn(saveProfile,player,s)
		end
		return response
	end
	local def=type(id)=="string" and C.Items[id]
	if not def or not C.IsMarketItem(id) then return result(false,"That item is unavailable.") end
	if type(q)~="number" or q%1~=0 or q<1 or q>C.Marketplace.MaxQuantity then return result(false,"Choose a whole quantity from 1 to "..C.Marketplace.MaxQuantity..".") end
	local amount
	if request.Mode=="Buy" then
		local entry=C.Marketplace.Catalog[id]
		if not entry then return result(false,"This item is not available to buy.") end
		amount=entry.BuyPrice*q
		if s.ScavengerCash<amount then return result(false,"Insufficient "..C.Economy.CurrencyName..". You need "..(amount-s.ScavengerCash).." more.") end
		if not L.AddPurchased(s,id,q,Equipment.Capacity(s.Equipment)) then return result(false,"Backpack full: this purchase needs "..q.." free slots.") end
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
function Service.InitializeAmmo(player,tool,variantId)
	local s=states[player];if not s then return end
	local id=variantId or (s.WeaponLoadout or {})[tool.Name] or tool.Name
	if not W.Configure(tool,id) then return false end
	s.WeaponAmmo=s.WeaponAmmo or table.clone(C.Marketplace.StarterLoaded)
	tool:SetAttribute("_ammo",s.WeaponAmmo[id] or 0)
	tool:SetAttribute("_reloading",false)
	return true
end
function Service.RecordAmmo(player,tool)
	local s=states[player];if not s then return end
	local id=tool:GetAttribute("WeaponId") or tool.Name
	if not W.Variants[id] or W.Variants[id].Base~=tool.Name then return end
	s.WeaponAmmo=s.WeaponAmmo or {};s.WeaponAmmo[id]=tool:GetAttribute("_ammo")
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
	local s=states[player]
	local variant=W.Variants[tool:GetAttribute("WeaponId") or tool.Name]
	if not variant or variant.Base~=tool.Name then return false end
	local loaded=tool:GetAttribute("_ammo")
	local need=variant.Magazine-loaded
	if need<=0 then return false end
	local transferred=0
	-- Consume partial packs first. A nonempty remainder still occupies its slot.
	local keys={}
	for key,item in pairs(inventory(s)) do
		local pack=C.Ammo.Variants[L.ItemId(item)]
		if pack and pack.Weapon==tool.Name then table.insert(keys,key) end
	end
	table.sort(keys,function(a,b)
		local left,right=s.BackpackItems[a],s.BackpackItems[b]
		if L.Units(left)~=L.Units(right) then return L.Units(left)<L.Units(right) end
		return C.Items[L.ItemId(left)].Order<C.Items[L.ItemId(right)].Order
	end)
	for _,key in ipairs(keys) do
		if need==0 then break end
		local item=s.BackpackItems[key];local units=L.Units(item);local take=math.min(units,need)
		need-=take;transferred+=take
		if take==units then L.RemoveInstance(s.Unsecured,s.BackpackItems,key)
		else
			local remaining=type(item)=="table" and table.clone(item) or {Id=L.ItemId(item)}
			remaining.Units=units-take;s.BackpackItems[key]=remaining
		end
	end
	if transferred==0 then Service.Send(player,"No reserve ammo for "..tool.Name..". Buy a pack in the marketplace.");return false end
	tool:SetAttribute("_ammo",loaded+transferred);Service.RecordAmmo(player,tool);Service.Send(player)
	return true
end
-- Clone only the family template. Keep Tool.Name stable for the hotbar,
-- animations, ammo packs and fire validation. Replace one slot atomically.
local function installWeapon(player,id)
	local s=states[player]
	local v=W.Variants[id]
	local bag=player:FindFirstChild("Backpack")
	if not s or not v or not bag then return false end
	local source=if v.Base=="Deagle" then game:GetService("StarterPack") else RS.Shop.Weapons
	local template=source:FindFirstChild(v.Base)
	if not template or not template:IsA("Tool") then return false end
	local tool=template:Clone()
	tool.CanBeDropped=false
	if not Service.InitializeAmmo(player,tool,id) then tool:Destroy();return false end
	s.WeaponLoadout=s.WeaponLoadout or {}
	s.WeaponLoadout[v.Base]=id
	for _,parent in pairs({bag,player.Character,s.Loadout}) do
		local old=parent:FindFirstChild(v.Base)
		if old and old:IsA("Tool") then old:Destroy() end
	end
	tool.Parent=bag
	return true
end

function Service.RestoreWeapons(player)
	local s=states[player]
	local bag=player:FindFirstChild("Backpack")
	if not s or not bag then return end
	s.WeaponLoadout=W.Loadout(s.OwnedWeapons,s.WeaponLoadout)
	for base,id in pairs(s.WeaponLoadout) do
		local existing=bag:FindFirstChild(base) or (player.Character and player.Character:FindFirstChild(base))
		if existing then Service.InitializeAmmo(player,existing,id)
		elseif base~="Deagle" then installWeapon(player,id) end
	end
end

function Service.SelectWeapon(player,id)
	local s=states[player]
	if closing or (multiplayer and multiplayer.IsMatch) or not s or s.Closing or s.SaveFailed or s.Returning
		or not player:GetAttribute("ScavengerDataReady")
		or s.Status=="Active" or not alive(player) or player:GetAttribute("SOOSpectating")
		or not W.Owns(s.OwnedWeapons,id) then return false,"Select an owned weapon in the lobby." end
	local v=W.Variants[id]
	if s.WeaponLoadout and s.WeaponLoadout[v.Base]==id then return false,"Already equipped." end
	if not installWeapon(player,id) then return false,"Weapon unavailable." end
	task.spawn(saveProfile,player,s)
	return true,"Selected "..W.Variants[id].Label
end

function Service.TryPurchase(player,weaponName)
	if multiplayer and multiplayer.IsMatch then return false,"Purchase weapons in the lobby." end
	local s=states[player];local price=W.Price(weaponName)
	if player:GetAttribute("SOOSpectating") then return false,"Purchases are unavailable while spectating." end
	if not s or s.Closing or s.SaveFailed or not player.Parent or not player:GetAttribute("ScavengerDataReady") then return false,"Your STASH profile is not ready. Please wait." end
	if not alive(player) then return false,"Wait until you respawn to purchase a weapon." end
	if not price then return false,"That weapon is unavailable." end
	if s.OwnedWeapons[weaponName] then return false,"You already own "..W.Variants[weaponName].Label.."." end
	if s.ScavengerCash<price then return false,"Insufficient STASH Cash. You need "..(price-s.ScavengerCash).." more." end
	-- Shop delivery clones a validated template without yielding. Commit ownership
	-- and cash together before UI/save callbacks can run; client only supplies a name.
	if not installWeapon(player,weaponName) then return false,"Weapon delivery failed. Your cash was not charged." end
	s.OwnedWeapons[weaponName]=true;s.ScavengerCash-=price
	publishCash(player,s);Service.Send(player,"Purchased "..W.Variants[weaponName].Label.." for "..price.." "..C.Economy.CurrencyName..".")
	task.spawn(saveProfile,player,s)
	return true,"Purchased "..W.Variants[weaponName].Label..". Owned across STASH rounds."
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
	-- Both roles use the same selected variants, including late profile loads.
	Service.RestoreWeapons(player)
	if not multiplayer or multiplayer.IsMatch then Dagger.Give(player,bag,active) end
end
local function bindSearch(prompt,callback)
	local timingTolerance=0.1
	local completionGrace=0.25
	holds[prompt]={}
	prompt.PromptButtonHoldBegan:Connect(function(p)
		local pending=holds[prompt]
		if not pending then return end
		pending[p]=nil
		if active(p) and prompt.Enabled and near(p,prompt.Parent,C.InteractDistance,true) then
			pending[p]={Began=os.clock(),Round=Service.RoundId}
		end
	end)
	prompt.PromptButtonHoldEnded:Connect(function(p)
		local pending=holds[prompt]
		local hold=pending and pending[p]
		if not hold then return end
		local ended=os.clock()
		if ended-hold.Began<prompt.HoldDuration-timingTolerance then
			pending[p]=nil
			return
		end
		-- A completed hold can release before its Triggered event reaches this handler.
		hold.Ended=ended
		task.delay(completionGrace,function()
			if pending[p]==hold then pending[p]=nil end
		end)
	end)
	prompt.Triggered:Connect(function(p)
		local pending=holds[prompt]
		local hold=pending and pending[p]
		if not hold then return end
		pending[p]=nil
		local now=os.clock()
		if not prompt.Enabled or hold.Round~=Service.RoundId or (hold.Ended and now-hold.Ended>completionGrace) then return end
		local elapsed=(hold.Ended or now)-hold.Began
		local remaining=prompt.HoldDuration-elapsed
		if remaining>timingTolerance or elapsed>20 then return end
		if remaining<=0 then callback(p);return end
		-- A completed prompt can reach the server slightly early due to network timing.
		task.delay(remaining,function()
			if holds[prompt]==pending and prompt.Enabled and Service.RoundId==hold.Round then callback(p) end
		end)
	end)
end
local function renderContainer(model,empty)
	model:SetAttribute("Looted",empty)
	model.Base.Search.Enabled=Service.Phase=="Active"
	model.Base.Search.MaxActivationDistance=C.InteractDistance
	model.Base.Search.ActionText="Inspect loot"
	if contents[model].Kind=="PlayerDrop" then
		local drop=contents[model]
		model.Base.Search.ObjectText=(drop.Owner and "Commander reward: " or "Player Loot: ")..L.InstanceCount(drop.Items).." items"
		return
	end
	model.Lid.CFrame=model.Base.CFrame * ((empty or contents[model].Opened) and CFrame.new(0,2.3,1.7)*CFrame.Angles(math.rad(-105),0,0) or CFrame.new(0,1.25,0))
	local glow=model.Base:FindFirstChild("LootGlow")
	if not glow then
		glow=Instance.new("PointLight")
		glow.Name="LootGlow"
		glow.Color=Color3.fromRGB(255,205,106)
		glow.Range=7
		glow.Brightness=0.65
		glow.Enabled=false
		glow.Parent=model.Base
	end
	glow.Enabled=model.Base.Search.Enabled and not empty
end
local function detachDrop(model,message)
	local base=model:FindFirstChild("Base") or model.PrimaryPart
	local prompt=base and base:FindFirstChild("Search")
	if prompt then prompt.Enabled=false;holds[prompt]=nil end
	drops[model]=nil;contents[model]=nil
	for p,s in pairs(states) do
		if s.OpenContainer==model then s.OpenContainer=nil;Service.Send(p,message) end
	end
end
local function removeDrop(model,message)
	detachDrop(model,message);model:Destroy()
end
local function clearDrops()
	for model in pairs(drops) do removeDrop(model,"Loot is no longer available.") end
end
function Service.Loot(player,model)
	if not active(player) then return false end
	local loot=contents[model]
	if not containerValid(player,model,loot) then
		if loot and loot.Owner and loot.Owner~=player.UserId then
			Service.Send(player,"This Commander cache belongs to another contributor.")
		end
		return false
	end
	if not near(player,model:FindFirstChild("Base"),C.InteractDistance,true) then return false end
	states[player].OpenContainer=model;contents[model].Opened=true
	local s=states[player]
	local before=tutorialVersion(s);Tutorial.Open(s,loot.Kind)
	local bonus,completed=Objectives.Open(s,loot.Id,loot.Kind)
	local missionChanged=Missions.Search(s,Service.RoundId,loot.Id,loot.Kind)
	progressChanged(player,s,missionChanged or before~=tutorialVersion(s),bonus,completed)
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
	if not containerValid(player,model,loot) or loot.Id~=containerId or not near(player,model:FindFirstChild("Base"),C.InteractDistance,true) then
		Service.Send(player,"Search a nearby container to take its loot.");return false,"Search a nearby container to take its loot."
	end
	if not loot.Items[instanceId] then Service.Send(player,"That item has already been taken.");return false,"That item has already been taken. Loot refreshed." end
	if not L.TakeInstance(loot.Items,s.Unsecured,inventory(s),instanceId,Equipment.Capacity(s.Equipment)) then
		Service.Send(player,"Backpack full. Drop an item to free a slot.");return false,"Backpack full. Drop an item to free a slot."
	end
	local item=s.BackpackItems[instanceId]
	local before=tutorialVersion(s);Tutorial.Collect(s,L.ItemId(item),L.ItemValue(item))
	local bonus,completed=Objectives.Collect(s,instanceId,loot.Kind)
	progressChanged(player,s,before~=tutorialVersion(s),bonus,completed)
	local empty=L.InstanceCount(loot.Items)==0
	if empty and loot.Kind=="PlayerDrop" then removeDrop(model,loot.Owner and "Commander reward is empty." or "Player loot is empty.") else renderContainer(model,empty) end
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
	-- Legacy callers may inspect a drop, never transfer the whole bag.
	if not drops[model] then return false end
	return Service.Loot(player,model)
end
local function createDrop(bag,pos,name,owner,ch,lastPosition)
	local model=DropWorld.Create(map,pos,name,owner,ch,lastPosition)
	if not model then return nil end
	drops[model]=bag
	nextDrop+=1
	model:SetAttribute("Area",owner and "Commander Reward" or "Fallen Player's Backpack")
	-- Both bags use PlayerDrop interaction rules. The caller supplies the rolled items.
	contents[model]={Id=Service.RoundId..":drop:"..nextDrop,Round=Service.RoundId,
		Kind="PlayerDrop",Owner=owner,Items=bag,Opened=false}
	renderContainer(model,false)
	bindSearch(model.Base.Search,function(p)Service.Loot(p,model)end)
	model.Destroying:Connect(function()detachDrop(model,"Loot is no longer available.")end)
	return model
end
function Service.Drop(player)
	local s=states[player]
	if closing or not s or Service.Phase~="Active" or s.Participated~=Service.RoundId then return nil end
	inventory(s);s.OpenContainer=nil
	local bag=L.DeathItems(s);if not next(bag) then return nil end
	local ch=player.Character;local root=ch and ch:FindFirstChild("HumanoidRootPart")
	local pos=root and root.Position or s.LastPosition or C.WaitingPosition
	-- Use the most recent valid in-map position for void/disconnect deaths.
	if pos.Y < -140 or pos.Y > 0 then pos=s.LastPosition or C.WaitingPosition end
	local model=createDrop(bag,pos,"ScavengedLoot_"..player.UserId,nil,ch,s.LastPosition)
	if not model then return nil end -- Failed placement must never erase the inventory.
	if not L.CommitDeathItems(s,bag) then removeDrop(model);return nil end
	task.spawn(saveProfile,player,s)
	return model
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
	if not model then return false end
	s.BossRewardClaims[token]=model
	Service.Send(player,"Commander defeated! Your personal reward cache is beside the boss. Collect and extract to cash out.")
	return true,model
end
-- Bot services call this only for a lethal hit on their own registered NPC.
function Service.BotDefeated(player,humanoid,kind)
	if active(player) and states[player].Participated==Service.RoundId then
		Progression.Defeat(states[player],humanoid,kind)
	end
end
local function eliminate(player,reason)
	local s=states[player];if not s then return end
	if s.Status~="Active" then
		-- A reset/death before deployment must not get another life from a delayed
		-- CharacterAdded callback or consume somebody else's vacated start.
		if Service.Phase=="Active" and s.Status=="Waiting" and s.Queued~=false then
			reservations[player]=nil;s.SpectatorRound=Service.RoundId
			cancelExtract(player);audience(player);Service.Send(player)
		end
		return
	end
	status(player,"Eliminated");cancelExtract(player)
	local settled=Progression.Settle(s,Service.RoundId)
	Tutorial.Failure(s,reason=="timeout" and "timeout" or "death")
	local drop
	if Service.Phase=="Active" then drop=Service.Drop(player)
	else
		-- EndRound freezes transfers before processing a not-yet-observed death.
		-- Forfeit the same eligible records without spawning an inaccessible bag
		-- during Results; protected records remain in the original inventory.
		inventory(s);L.CommitDeathItems(s,L.DeathItems(s))
	end
	if settled and not drop then task.spawn(saveProfile,player,s) end
	keepLoadout(player)
	player:SetAttribute("Deaths",(player:GetAttribute("Deaths") or 0)+1)
	if reason=="timeout" then
		-- Finalize state and inventory before Died can re-enter elimination. Gas is
		-- global: health is set directly, independent of cover or ForceFields.
		local _,hum=alive(player);if hum then hum.Health=0 end
		Service.Send(player,"TOXIC GAS — the entire map is overrun. Extraction failed. Unsecured loot lost; your loadout, purchased supplies and secured stash are safe.")
	else
		Service.Send(player,"ELIMINATED — eligible backpack loot dropped. Your loadout, purchased supplies and secured stash are safe.")
	end
	finishIfEmpty()
end
local function extractionValid(player,zone)
	local s=states[player];local root=alive(player)
	if not active(player) or s.Participated~=Service.RoundId or not zone then return false end
	local assigned=s.Extraction and s.Extraction.Zone
	local shared=guaranteedExit and guaranteedExit.Zone
	if zone~=assigned and zone~=shared then return false end
	if zone.Parent~=map.Extractions or zone:GetAttribute("Disabled")==true then return false end
	local pad=zone:FindFirstChild("Pad");local beacon=zone:FindFirstChild("Beacon")
	if not root or not pad or not beacon or not near(player,beacon,11,true) then return false end
	local offset=pad.CFrame:PointToObjectSpace(root.Position)
	return math.abs(offset.X)<=8 and math.abs(offset.Z)<=8 and math.abs(offset.Y)<=7
end
function Service.Secure(player,reason)
	local s=states[player]
	if not s or s.Closing or s.SaveFailed or s.Status~="Active" or not alive(player) then return false end
	-- Only a completed, currently valid extraction can secure loot. Validation
	-- includes the strict server deadline; no yielding occurs before finalization.
	if reason~="extract" or not s.ExtractToken or not s.ExtractUntil or workspace:GetServerTimeNow()<s.ExtractUntil or not extractionValid(player,s.ExtractZone) then return false end
	status(player,"Extracted")
	cancelExtract(player)
	local occupied=L.Count(s.Unsecured)
	local payable=payableLoot(s)
	local expected=L.Value(payable)
	-- At the integer limit retain the loot in stash instead of losing any value.
	local paid=s.ScavengerCash<=C.Economy.MaxCash-expected
	local value,count=L.Secure(s,paid)
	if paid then s.ScavengerCash+=value;publishCash(player,s) end
	Tutorial.Secure(s,reason,count)
	local bonus,completed=Objectives.Secure(s,reason,count,occupied)
	Missions.Extract(s,Service.RoundId,reason,count,value)
	if bonus>0 then s.RoundObjectiveCash=(s.RoundObjectiveCash or 0)+bonus;publishCash(player,s) end
	s.Results={Id=tostring(Service.RoundId)..":"..reason,Round=Service.RoundId,Reason=reason,
		LootValue=value,CashEarned=paid and value or 0,LootCount=count,ItemsRetained=L.Count(s.Unsecured),
		StashValue=paid and 0 or value,ObjectiveCash=s.RoundObjectiveCash or 0}
	Progression.Settle(s,Service.RoundId)
	protect(player)
	Service.Send(player,"EXTRACTED — "..count.." loot / "..value.." "..C.Economy.CurrencyName..(paid and " awarded. Purchased supplies retained." or " secured in stash; cash balance limit reached."))
	finishIfEmpty()
	task.spawn(saveProfile,player,s)
	return true
end
function Service.StartExtract(player,zone)
	local s=states[player]
	if not extractionValid(player,zone) or s.ExtractToken then return false end
	local token={};s.ExtractToken=token;s.ExtractZone=zone;s.ExtractUntil=workspace:GetServerTimeNow()+C.ExtractSeconds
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
			if not extractionValid(player,zone) or not root or h.Health<previousHealth then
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
	if multiplayer and multiplayer.IsMatch then return false,"Sell in the lobby." end
	local s=states[player];local root=alive(player)
	if player:GetAttribute("SOOSpectating") then return false,"Sell secured stash after the round ends." end
	if not s or s.Closing or s.SaveFailed or s.Status=="Active" or not root or (root.Position-C.WaitingPosition).Magnitude>30 then return false,"Sell secured stash at the safe area after your round." end
	local value=L.SaleValue(s.Secured);if value==0 then Service.Send(player,"No secured items to sell.");return false,"No secured items to sell." end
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
local function deploy(player)
	local s=states[player];local assignment=reservations[player]
	if not s or s.Queued==false or Service.Phase~="Active" or s.Participated==Service.RoundId then return false end
	if not assignment then
		s.SpectatorRound=Service.RoundId;audience(player);protect(player);return false
	end
	if s.SpectatorRound==Service.RoundId or s.Closing or s.SaveFailed or not player.Parent or not alive(player) then reservations[player]=nil;return false end
	local spawn=assignment.Spawn;local exit=assignment.Extraction
	reservations[player]=nil;usedSpawns[spawn.Id]=true;s.Participated=Service.RoundId;s.Extraction=exit
	extractionUsage[exit.Id]=(extractionUsage[exit.Id] or 0)+1
	s.Unsecured,s.BackpackItems=L.RestoreItems(L.PersistentItems(s));s.OpenContainer=nil
	Progression.Begin(s,Service.MatchId)
	s.Results=nil;s.RoundObjectiveCash=0;Tutorial.Deploy(s);Objectives.Deploy(s,Service.RoundId)
	Missions.Deploy(s,Service.RoundId)
	status(player,"Active");player.Character.HumanoidRootPart.Anchored=false;restoreLoadout(player)
	player.Neutral=true;player.Team=nil
	local ff=player.Character:FindFirstChild("ScavengerSafe");if ff then ff:Destroy() end
	local initial=player.Character:FindFirstChildOfClass("ForceField");if initial then initial:Destroy() end
	player.Character:PivotTo(spawn.CFrame+Vector3.new(0,3,0));s.LastPosition=spawn.Position+Vector3.new(0,3,0)
	local _,hum=alive(player);s.DeployedHumanoid=hum;hum.Health=hum.MaxHealth
	RS.FirstPersonEvent:FireClient(player)
	Service.Send(player,"FIND → SURVIVE → EXTRACT. One life. Finish extraction within 10 minutes or toxic gas eliminates you anywhere on the map.")
	return true
end
local function onCharacter(player,ch)
	local hum=ch:WaitForChild("Humanoid",10);local root=ch:WaitForChild("HumanoidRootPart",10)
	local backpack=player:WaitForChild("Backpack",10)
	if not hum or not root or not backpack or not states[player] or states[player].Closing or player.Character~=ch then return end
	Equipment.ApplyHealth(states[player],hum)
	restoreLoadout(player);protect(player)
	-- Preserve normal tools: manual dropping would otherwise bypass death protection.
	local function retain(tool)
		local s=states[player];if not s or s.Closing then return end
		if tool:IsA("Tool") then
			tool.CanBeDropped=false
			Service.InitializeAmmo(player,tool)
			if player:GetAttribute("SOOSpectating") and tool.Parent==ch then tool.Parent=s.Loadout end
		end
	end
	for _,parent in ipairs({ch,backpack}) do
		for _,tool in ipairs(parent:GetChildren()) do retain(tool) end
		parent.ChildAdded:Connect(retain)
	end
	local function died()
		if player.Character~=ch then return end
		eliminate(player);keepLoadout(player);audience(player)
		task.delay(3,function()
			local s=states[player]
			if player.Parent and not closing and s and not s.Closing and player.Character==ch and not player:GetAttribute("SOOSpectating") then player:LoadCharacterAsync() end
		end)
	end
	hum.Died:Connect(died)
	-- Death can precede these callbacks while Humanoid/root are still loading.
	if hum.Health<=0 then died();return end
	if Service.Phase=="Active" then deploy(player) end
	audience(player)
end
local function addPlayer(player)
	if closing or loading[player] or states[player] then return end
	loading[player]=true
	if multiplayer then
		local ok,allowed=pcall(multiplayer.Admit,player)
		if not ok or not allowed or player.Parent~=Players then
			loading[player]=nil
			multiplayer.Reject(player)
			return
		end
	end
	player.Neutral=true;player.Team=nil;player:SetAttribute("ScavengerStatus","Loading")
	player:SetAttribute("Kills",0);player:SetAttribute("Deaths",0)
	local profile=Profiles.Load(player)
	-- A destination join can race the source PlayerRemoving save.
	if multiplayer and not profile and player.Parent==Players and not closing then profile=Profiles.Load(player) end
	if not profile then loading[player]=nil; player:Kick("Your STASH inventory could not be safely loaded. Please rejoin shortly.");return end
	local folder=Instance.new("Folder");folder.Name=tostring(player.UserId);folder.Parent=storage
	local carried,items=L.RestoreItems(profile.CarriedItems)
	local s={Status="Waiting",Queued=false,Unsecured=carried,BackpackItems=items,WeaponAmmo=profile.WeaponAmmo or table.clone(C.Marketplace.StarterLoaded),Secured=profile.Secured,ScavengerCash=profile.ScavengerCash,OwnedWeapons=profile.OwnedWeapons,WeaponLoadout=W.Loadout(profile.OwnedWeapons,profile.WeaponLoadout),SessionOnly=profile.SessionOnly,Loadout=folder,Participated=-1,LeaseToken=profile.LeaseToken}
	s.Equipment=profile.Equipment or Equipment.Clean(nil)
	Tutorial.Init(s,profile.Tutorial);Objectives.Init(s,profile.Objectives)
	s.LifetimeXP=profile.LifetimeXP or 0
	s.LastXPMatch=profile.LastXPMatch
	Missions.Init(s,profile.Missions)
	if multiplayer then s.Matchmaking=multiplayer.Initial(player) end
	states[player]=s;status(player,"Waiting");publishCash(player,s);player:SetAttribute("ScavengerDataReady",true)
	if not player.Parent or closing then s.Closing=true;player:SetAttribute("ScavengerDataReady",false);states[player]=nil;Profiles.Save(player,s,true);folder:Destroy();loading[player]=nil;return end
	loading[player]=nil
	player.CharacterAdded:Connect(function(ch)onCharacter(player,ch)end)
	player.CharacterRemoving:Connect(function()
		eliminate(player)
		keepLoadout(player)
		SpectatorBody.Clear(player)
	end)
	player:GetAttributeChangedSignal("ScavengerCash"):Connect(function()Service.Send(player)end)
	player:GetAttributeChangedSignal("ScavengerSaveStatus"):Connect(function()Service.Send(player)end)
	player:LoadCharacterAsync()
	Service.Send(player,"Inspect shared containers. Eligible backpack loot drops on death; your loadout and purchased supplies stay protected.")
end
function Service.StartRound()
	if closing or planning or Service.Phase=="Active" then return false end
	local ready=false
	for _,p in ipairs(Players:GetPlayers()) do
		local s=states[p]
		if s and s.Queued~=false and p.Parent and not s.Closing and not s.SaveFailed and alive(p) then ready=true;break end
	end
	if not ready then return false end
	planning=true
	-- Geometry/path checks may yield. Re-read eligibility afterwards; no slots are
	-- consumed and no priority is changed for players who leave while planning.
	local ok,exterior,interior,exits=pcall(function()
		local out,inside,ids={},{},{};local availableExits=World.Exits(map,Locations.Extractions)
		for _,def in ipairs(Deployment.Shuffle(Locations.Spawns,rng)) do
			if type(def.Id)~="string" or ids[def.Id] then continue end;ids[def.Id]=true
			local spawn=World.Spawn(def,map,C.SpawnSettings,C.Containers)
			if not spawn or #Deployment.Exits(spawn,availableExits,Locations.OppositeRegions,C.SpawnSettings.InteriorExtractionMinDistance)==0 then continue end
			if spawn.Interior then table.insert(inside,spawn) else
				local safe=true
				for _,other in ipairs(out) do if (spawn.Position-other.Position).Magnitude<C.SpawnSafetyDistance then safe=false;break end end
				if safe then table.insert(out,spawn) end
			end
		end
		return out,inside,availableExits
	end)
	planning=false
	if not ok then warn("Scavenger deployment planning failed: "..tostring(exterior));return false end
	if closing or Service.Phase=="Active" then return false end
	local eligible={}
	for _,p in ipairs(Players:GetPlayers()) do
		local s=states[p]
		if s and s.Queued~=false and p.Parent and not s.Closing and not s.SaveFailed and alive(p) then table.insert(eligible,p) end
	end
	if multiplayer then
		if not multiplayer.Ready(#eligible) or Service.RoundId~=0 then return false end
		-- Four perimeter starts. Use the validated hall as the fifth only when needed.
		if #eligible>#exterior and #interior>0 then
			table.insert(exterior,table.remove(interior))
		end
	end
	local count=multiplayer and #eligible or Deployment.Count(#eligible,math.min(#exterior,C.MaxPlayersPerRound),C.SpawnSettings.PlayerCountWeights,rng)
	if count==0 then return false end
	local queue=Deployment.Queue(eligible,states,rng)
	local starts=Deployment.Allocate(count,exterior,interior,C.SpawnSettings.InteriorSpawnChance,rng,C.SpawnSafetyDistance)
	if not starts then return false end
	reservations={};local usage=table.clone(extractionUsage)
	for i=1,count do
		local spawn=starts[i]
		local exit=Deployment.Extraction(Deployment.Exits(spawn,exits,Locations.OppositeRegions,C.SpawnSettings.InteriorExtractionMinDistance),usage,rng)
		if not exit then reservations={};return false end
		usage[exit.Id]=(usage[exit.Id] or 0)+1;reservations[queue[i]]={Spawn=spawn,Extraction=exit}
	end
	guaranteedExit=nil
	for _,exit in ipairs(exits) do
		if exit.Guaranteed then guaranteedExit=exit;break end
	end
	if multiplayer then
		for _,p in ipairs(eligible) do states[p].Matchmaking={State="InMatch"} end
	end
	Service.MatchId=(multiplayer and multiplayer.MatchId and multiplayer.MatchId())
		or (game.JobId..":"..tostring(Service.RoundId+1)..":"..game:GetService("HttpService"):GenerateGUID(false))
	Service.RoundId+=1;Service.Phase="Active";Service.Deadline=workspace:GetServerTimeNow()+C.RoundSeconds
	usedSpawns={};deploying=true
	clearDrops()
	contents={}
	for _,s in pairs(states) do s.OpenContainer=nil;s.BossRewardClaims={} end
	for _,model in ipairs(map.Containers:GetChildren()) do
		local containerId=model:GetAttribute("ContainerId") or model.Name
		contents[model]={Id=Service.RoundId..":"..containerId,Round=Service.RoundId,Kind="Chest",Items=L.Instances(L.Roll(model:GetAttribute("LootTable"),rng)),Opened=false}
		renderContainer(model,false)
	end
	SSS.Shop.RoundPhase:Fire("start")
	for _,p in ipairs(Players:GetPlayers()) do
		if states[p] and states[p].Queued~=false and not states[p].Closing and not states[p].SaveFailed then states[p].SpectatorRound=nil;cancelExtract(p);status(p,"Waiting");p:SetAttribute("Kills",0);p:SetAttribute("Deaths",0);deploy(p) end
	end
	reservations={};deploying=false
	if not next(usedSpawns) then Service.EndRound() else finishIfEmpty() end
	broadcast();return true
end
function Service.EndRound()
	if Service.Phase~="Active" then return end
	local timedOut=workspace:GetServerTimeNow()>=Service.Deadline
	-- Freeze extraction/loot transfers before eliminating anyone. The existing
	-- Results elimination path forfeits death-eligible records without new bags.
	Service.Phase="Results";Service.Deadline=0
	for p in pairs(states) do audience(p);local root=alive(p);if root then root.Anchored=false end end
	-- Keep the Results pause without restarting the clients' battlefield countdown.
	resultsDeadline=workspace:GetServerTimeNow()+C.ResultsSeconds
	for p,s in pairs(states) do
		if s.Status=="Active" then eliminate(p,timedOut and "timeout" or nil) end
		s.Extraction=nil;cancelExtract(p)
	end
	reservations={};usedSpawns={}
	clearDrops()
	for _,s in pairs(states) do s.OpenContainer=nil end
	for _,m in ipairs(map.Containers:GetChildren()) do
		m.Base.Search.Enabled=false
		local glow=m.Base:FindFirstChild("LootGlow")
		if glow then glow.Enabled=false end
	end
	SSS.Shop.RoundPhase:Fire("end");broadcast()
	-- Eliminated players retain their original dead character during the match;
	-- create their next character only after spectator state has been cleared.
	for p,s in pairs(states) do
		if p.Parent and not s.Returning and not s.Closing and not s.SaveFailed and not alive(p) then
			task.defer(function()
				if states[p]==s and not s.Returning and p.Parent and Service.Phase~="Active" and not alive(p) then p:LoadCharacterAsync() end
			end)
		end
	end
end
local function returnToLobby(player)
	if multiplayer then multiplayer.Leave(player);return end
	local s=states[player]
	if closing or not s or s.Closing or s.SaveFailed or s.Returning then return end
	s.Returning=true
	local wasActive=s.Status=="Active"
	s.Queued=false
	s.SpectatorRound=nil
	reservations[player]=nil
	cancelExtract(player)
	s.OpenContainer=nil
	status(player,"Waiting")
	if wasActive then
		Progression.Settle(s,Service.RoundId)
		local bag=Service.Drop(player)
		-- A voluntary departure still forfeits unsecured loot if no bag can be placed.
		if not bag then
			L.CommitDeathItems(s,L.DeathItems(s))
			task.spawn(saveProfile,player,s)
		end
		Tutorial.Failure(s,"death")
	end
	if alive(player) then
		protect(player)
		restoreLoadout(player)
	else
		local ok=pcall(function()player:LoadCharacterAsync()end)
		if not ok then Service.Send(player,"Character could not load. Select Return to lobby again to retry.") end
	end
	s.Returning=nil
	finishIfEmpty()
	Service.Send(player)
end
function Service.Init(mode)
	if not initialized then multiplayer=mode end
	if initialized then return end;initialized=true
	assert(C.SpawnSettings.HideSpawnMarkers and C.SpawnSettings.PersonalExtractionMarkers,"Scavenger requires private deployment and extraction")
	World.HideStarts(map);World.HideExits(map)
	Players.CharacterAutoLoads=false
	-- Standalone fixtures retain both sets of interactions.
	local field=not multiplayer or multiplayer.IsMatch
	local lobby=not multiplayer or not multiplayer.IsMatch
	-- Existing camera event doubles as a streaming-focus request. It grants no
	-- participation or rewards; target eligibility comes from this manager.
	if field then
		RS.FirstPersonEvent.OnServerEvent:Connect(function(p,userId)
			local s=states[p]
			if not s or not p:GetAttribute("SOOSpectating") then return end
			if userId==nil then s.SpectateTarget=nil;p.ReplicationFocus=nil;return end
			if type(userId)~="number" or userId~=userId or userId%1~=0 or math.abs(userId)>9007199254740991 then return end
			local target=Players:GetPlayerByUserId(userId)
			if target==p or not target or not active(target) or states[target].Participated~=Service.RoundId then return end
			s.SpectateTarget=target;p.ReplicationFocus=alive(target)
		end)
	end
	workspace.BlueSpawn.Enabled=false;workspace.RedSpawn.Enabled=false
	if lobby then
		-- Update the existing map sign at runtime; preserve authored geometry/properties.
		local traderLabel=map.Trader:FindFirstChild("Label")
		local traderText=traderLabel and traderLabel:FindFirstChildOfClass("TextLabel")
		if traderText then traderText.Text="SAFE AREA / SUPPLY MARKET\nSUPPLIES · EQUIPMENT · SECURED LOOT" end
		map.Trader.Trade.ActionText="Open marketplace";map.Trader.Trade.ObjectText="Supplies, equipment & salvage"
	else
		map.Trader.Trade.Enabled=false
	end
	if field then
		for _,m in ipairs(map.Containers:GetChildren()) do
			local sign=m.Base:FindFirstChild("Label")
			if sign and sign:IsA("BillboardGui") then sign:Destroy() end
			local prompt=m.Base.Search
			prompt.ObjectText="Loot Chest"
			prompt.HoldDuration=C.ChestSearchSeconds
			bindSearch(prompt,function(p)Service.Loot(p,m)end)
		end
		for _,z in ipairs(map.Extractions:GetChildren()) do z.Beacon.Extract.Triggered:Connect(function(p)Service.StartExtract(p,z)end) end
	else
		for _,m in ipairs(map.Containers:GetChildren()) do m.Base.Search.Enabled=false end
		for _,z in ipairs(map.Extractions:GetChildren()) do z.Beacon.Extract.Enabled=false end
	end
	if lobby then
		map.Trader.Trade.Triggered:Connect(function(p)
			if not p:GetAttribute("SOOSpectating") and alive(p) and near(p,map.Trader,C.InteractDistance,true) then Service.Send(p,nil,nil,{OpenMarket=true}) end
		end)
	end
	remote.OnServerEvent:Connect(function(p,action,id,itemId,requestId)
		if type(action)~="string" or not states[p] then return end
		if action=="Queue" then
			if not lobby then return end
			local s=states[p]
			if type(id)~="boolean" or s.Status=="Active" or s.Returning or s.Closing or s.SaveFailed or closing then return end
			if (id or not multiplayer) and os.clock()-(s.QueueRequestAt or -math.huge)<0.25 then return end
			s.QueueRequestAt=os.clock()
			if multiplayer then multiplayer.Request(p,id);return end
			if id then
				s.Queued=true
				if s.Status=="Waiting" and Service.Phase=="Active" then deploy(p) end
				Service.Send(p)
			else
				returnToLobby(p)
			end
			return
		end
		if action=="Mission" then
			local s=states[p];local at=os.clock()
			if at-(s.MissionRemoteAt or -math.huge)<0.3 then return end
			s.MissionRemoteAt=at
			local ok,message=Service.MissionAction(p,id,itemId,requestId)
			Service.Send(p,nil,nil,{Mission={Ok=ok,Mode=id,Id=itemId,Message=message}});return
		end
		if action=="Market" then
			if not lobby then return end
			local st=states[p];local at=os.clock()
			if at-(st.MarketRemoteAt or -math.huge)<0.1 then return end
			st.MarketRemoteAt=at
			local r=Service.MarketTransaction(p,id)
			Service.Send(p,nil,nil,{Market=r});return
		end
		local now=os.clock()
		if action=="Tutorial" then
			local s=states[p]
			if s.Closing or s.SaveFailed or now-(s.TutorialRequestAt or -math.huge)<0.5 then return end
			s.TutorialRequestAt=now
			local before=tutorialVersion(s)
			if Tutorial.Control(s,id) then
				Service.Send(p)
				if before~=tutorialVersion(s) then task.spawn(saveProfile,p,s) end
			end
			return
		end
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
		elseif action=="Extract" then
			local assigned=states[p].Extraction
			if guaranteedExit and id==guaranteedExit.Id then
				Service.StartExtract(p,guaranteedExit.Zone)
			elseif assigned and (id==nil or id==assigned.Id) then
				Service.StartExtract(p,assigned.Zone)
			end
			return
		elseif action=="SelectWeapon" and lobby then ok,message=Service.SelectWeapon(p,id)
		elseif action=="Sell" then ok,message=Service.Sell(p)
		elseif action=="Heal" then ok,message=Service.Heal(p,id)
		elseif action=="Take" then ok,message=Service.TakeItem(p,id,itemId)
		elseif action=="Drop" then ok,message=Service.DropItem(p,id)
		else ok=false;message="Unknown inventory action. Reopen your backpack." end
		if correlated then Service.Send(p,nil,nil,{Id=requestId,Ok=ok==true,Message=message or "Action could not be completed. Please try again."}) end
	end)
	if field then
		SSS.Blaster.Events.Eliminated.Event:Connect(function(killer,hum)
			if not hum or hum:GetAttribute("SOOSchoolBot") or (hum.Parent and hum.Parent:GetAttribute("SOOSchoolBot")) then return end
			if not killer or not states[killer] or states[killer].Status~="Active" then return end
			if hum:GetAttribute("ScavengerCounted") then return end;hum:SetAttribute("ScavengerCounted",true)
			killer:SetAttribute("Kills",(killer:GetAttribute("Kills") or 0)+1)
			-- Died may run before this server BindableEvent. Require the same
			-- deployed character even when its elimination has already settled.
			if hum.Health>0 or not hum.Parent or hum.Parent:GetAttribute("SOOBoss") then return end
			local victim=Players:GetPlayerFromCharacter(hum.Parent)
			local target=states[victim]
			if victim~=killer and target and target.Participated==Service.RoundId
				and (target.Status=="Active" or target.Status=="Eliminated")
				and hum==target.DeployedHumanoid and hum.Parent==victim.Character
				and active(killer) and states[killer].Participated==Service.RoundId then
				Progression.Defeat(states[killer],hum,"Player")
			end
		end)
	end
	RS.TDM.LeaveRoom.OnServerEvent:Connect(function(p,roundId)
		local s=states[p]
		if not s or roundId~=Service.RoundId or os.clock()-(s.LobbyRequestAt or -math.huge)<0.5 then return end
		if multiplayer and multiplayer.IsMatch and Service.RoundId==0 then return end
		s.LobbyRequestAt=os.clock()
		returnToLobby(p)
	end)
	Players.PlayerAdded:Connect(function(p)task.spawn(addPlayer,p)end)
	local function releasePlayer(p,s)
		if releasing[p] then return end
		releasing[p]=s
		s.Closing=true;p:SetAttribute("ScavengerDataReady",false)
		s.Extraction=nil;reservations[p]=nil
		cancelExtract(p)
		if s.Status=="Active" then
			status(p,"Left")
			Progression.Settle(s,Service.RoundId)
			Service.Drop(p)
		end
		-- Detach before UpdateAsync yields: round/remote callbacks cannot mutate a final snapshot.
		states[p]=nil;requestTimes[p]=nil
		for model in pairs(drops) do
			if model:GetAttribute("BossRewardOwner")==p.UserId then
				removeDrop(model)
			end
		end
		p.ReplicationFocus=nil;s.SpectateTarget=nil
		SpectatorBody.Clear(p)
		p:SetAttribute("SOOSpectating",false);p:SetAttribute("SOOSpectateEligible",false)
		for _,h in pairs(holds) do h[p]=nil end
		finishIfEmpty()
		local saved=Profiles.Save(p,s,true)
		if not saved then warn("Scavenger final profile save failed for user "..p.UserId) end
		s.Loadout:Destroy();releasing[p]=nil
		return saved
	end
	if multiplayer then
		multiplayer.Init(Service,function(p)
			local s=states[p]
			if s then return releasePlayer(p,s) end
			return not loading[p] and not releasing[p]
		end)
	end
	Players.PlayerRemoving:Connect(function(p)
		local s=states[p];if s then releasePlayer(p,s) end
	end)
	for _,p in ipairs(Players:GetPlayers()) do task.spawn(addPlayer,p) end
	game:BindToClose(function()
		closing=true
		clearDrops()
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
			if multiplayer then
				if not multiplayer.IsMatch then return end
				if not multiplayer.Await() or not Service.StartRound() then
					multiplayer.Finish("Match incomplete. Press Play to search again.")
					return
				end
			else
				Service.Phase="Intermission";Service.Deadline=workspace:GetServerTimeNow()+C.IntermissionSeconds;broadcast()
				while not closing and (workspace:GetServerTimeNow()<Service.Deadline or next(states)==nil) do task.wait(0.5) end
				if closing then return end
				while not closing and not Service.StartRound() do task.wait(0.5) end
			end
			if closing then return end
			local deadlineWarned=false
			while Service.Phase=="Active" and workspace:GetServerTimeNow()<Service.Deadline do
				if not deadlineWarned and Service.Deadline-workspace:GetServerTimeNow()<=60 then
					deadlineWarned=true
					for p in pairs(states) do
						if active(p) then Service.Send(p,"TOXIC GAS APPROACHING — less than a minute remains. Finish extraction before 00:00. No location is safe.") end
					end
				end
				finishIfEmpty() -- Fallback for stale character/state callbacks; departures also check immediately.
				task.wait(0.25)
			end
			Service.EndRound()
			while workspace:GetServerTimeNow()<resultsDeadline do task.wait(0.25) end
			if multiplayer then multiplayer.Finish("Match complete.");return end
		end
	end)
end
return Service
