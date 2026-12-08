-- Exercises the shipped Service, Ledger and Profiles with the shared API doubles.
do
	queue={}
	for _,old in ipairs(Players:GetPlayers()) do old.Parent=nil end
	moduleValues.Profiles.Save=function()return true end
	S=loadSource('Service.luau',{script=modules.Service});moduleValues.Service=S
	local registry=moduleValues.EquipmentConfig
	local E=moduleValues.Equipment
	local buyer=player();register(buyer)
	local st=S.States[buyer]
	buyer.Character:PivotTo(cf(C.WaitingPosition))
	st.Equipment=E.Clean(nil)
	S.Send(buyer)
	local serial=0
	local function trade(mode,id,extras)
		advance(.35)
		serial+=1
		local request={Token=st.MarketToken,Sequence=serial,Mode=mode,Id=id,Quantity=1}
		for k,v in pairs(extras or {}) do request[k]=v end
		return S.MarketTransaction(buyer,request),request
	end
	check('new players own and equip both tier-one defaults',st.Equipment.Owned.pack_starter and st.Equipment.Owned.gear_basic and snapshot(buyer).Capacity==24 and snapshot(buyer).Equipment.Equipped.Gear=='gear_basic')
	check('equipment purchases reject insufficient funds',not trade('Buy','pack_explorer').Ok and not st.Equipment.Owned.pack_explorer)
	st.ScavengerCash=200000
	check('equipment mutations reject unknown IDs, quantities and unowned equipment',
		not trade('Buy','unknown').Ok and not trade('Buy','pack_explorer',{Quantity=2}).Ok and not trade('Equip','pack_explorer').Ok)
	buyer.Character:PivotTo(cf(C.WaitingPosition+vector(50,0,0)))
	check('equipment purchase requires safe-area access',not trade('Buy','pack_explorer').Ok and st.ScavengerCash==200000)
	buyer.Character:PivotTo(cf(C.WaitingPosition))
	local result,request=trade('Buy','pack_explorer',{Price=1,Capacity=999})
	check('equipment purchase uses server pricing and counts no item slots',result.Ok and st.ScavengerCash==185000 and L.Count(st.Unsecured)==0)
	check('same equipment request is idempotent and fresh duplicates are rejected',S.MarketTransaction(buyer,request)==result and not trade('Buy','pack_explorer').Ok and st.ScavengerCash==185000)
	for _,entry in ipairs({{'pack_explorer',32},{'pack_advanced',40}}) do
		local id,capacity=entry[1],entry[2]
		if not st.Equipment.Owned[id] then assert(trade('Buy',id).Ok) end
		assert(trade('Equip',id).Ok);S.Send(buyer)
		check('inventory and market free slots reflect equipped '..id,snapshot(buyer).Capacity==capacity and snapshot(buyer).Marketplace.Free==capacity)
	end
	setBag(st,{copper=39})
	check('supply purchases reach the equipped limit and cannot exceed it',trade('Buy','bandage').Ok and not trade('Buy','bandage').Ok and L.Count(st.Unsecured)==40)
	local bag=st.BackpackItems
	local refused=trade('Equip','pack_explorer')
	check('downgrade explains exactly how many slots to free and preserves every record',not refused.Ok and refused.Message:find('Free 8 slots') and st.BackpackItems==bag and L.InstanceCount(bag)==40 and st.Equipment.Equipped.Backpack=='pack_advanced')
	check('equipped backpacks cannot be sold or unequipped',not trade('Sell','pack_advanced').Ok and not trade('Unequip','pack_advanced').Ok)
	setBag(st,{copper=24})
	check('starter can be re-equipped at exactly 24 occupied slots',trade('Equip','pack_starter').Ok and E.Capacity(st.Equipment)==24 and L.Count(st.Unsecured)==24)
	local cash=st.ScavengerCash
	result,request=trade('Sell','pack_explorer')
	check('resale pays the configured value exactly once',result.Ok and S.MarketTransaction(buyer,request)==result and st.ScavengerCash==cash+7500 and not st.Equipment.Owned.pack_explorer)
	S.Phase='Active';S.Deadline=now+100;st.Status='Active'
	check('loadout changes cannot be made mid-raid',not trade('Equip','pack_advanced').Ok and E.Capacity(st.Equipment)==24)
	S.Phase='Waiting';st.Status='Waiting'
	local hum=buyer.Character.Humanoid
	E.ApplyHealth(st,hum);hum.Health=52.5
	for _,entry in ipairs({{'gear_reinforced',115},{'gear_advanced',130}}) do
		local id,maxHealth=entry[1],entry[2]
		assert(trade('Buy',id).Ok and trade('Equip',id,{BonusHealth=999}).Ok)
		check('server applies configured health and preserves health fraction for '..id,hum.MaxHealth==maxHealth and hum.Health==maxHealth/2)
	end
	check('gear can be unequipped without healing or selling the starter gear',trade('Unequip','gear_advanced').Ok and hum.MaxHealth==100 and hum.Health==50 and not trade('Sell','gear_basic').Ok)
	check('basic gear can be re-equipped',trade('Equip','gear_basic').Ok and hum.MaxHealth==105)
	assert(trade('Equip','gear_advanced').Ok and trade('Equip','pack_advanced').Ok)
	assert(S.StartRound())
	setBag(st,{copper=39})
	local chest=map.Containers.C03
	buyer.Character:PivotTo(cf(chest.Base.Position))
	assert(S.Loot(buyer,chest))
	local loot=snapshot(buyer).Container
	assert(#loot.Items>=2)
	check('raid loot uses the equipped forty-slot limit and leaves the rejected item in the chest',
		S.TakeItem(buyer,loot.Id,loot.Items[1].InstanceId) and not S.TakeItem(buyer,loot.Id,loot.Items[2].InstanceId)
		and L.Count(st.Unsecured)==40 and #snapshot(buyer).Container.Items==#loot.Items-1)
	S.EndRound();st.Status='Waiting';buyer.Character:PivotTo(cf(C.WaitingPosition))
	local returning=player();local key=tostring(returning.UserId)
	local supplies={}
	for i=1,30 do supplies[i]={Id='bandage',Units=1} end
	data[key]={Version=3,Secured={gem=2},ScavengerCash=7000,OwnedWeapons={MP5=true},CarriedItems=supplies,Legacy='retained'}
	local old=P.Load(returning)
	check('legacy migration keeps saved supplies above fallback capacity, stash, cash and weapons',
		data[key].Version==4 and #old.CarriedItems==30 and old.Secured.gem==2 and old.ScavengerCash==7000 and old.OwnedWeapons.MP5 and old.Legacy=='retained' and E.Capacity(old.Equipment)==24)
	st.Secured=old.Secured;st.LeaseToken=old.LeaseToken
	st.Unsecured,st.BackpackItems=L.RestoreItems(old.CarriedItems)
	assert(P.Save(returning,st,true))
	local restored=P.Load(returning)
	check('rejoin under a fresh lease restores both owned upgrades and equipped slots alongside supplies',
		restored.LeaseToken~=old.LeaseToken and #restored.CarriedItems==30 and restored.Equipment.Owned.gear_reinforced and restored.Equipment.Owned.gear_advanced and restored.Equipment.Owned.pack_advanced and restored.Equipment.Equipped.Gear=='gear_advanced' and E.Capacity(restored.Equipment)==40)
	local migrated=E.Clean({Owned={obsolete_pack=true,gear_advanced=true},Equipped={Backpack='obsolete_pack',Gear='pack_starter'}})
	check('obsolete and wrong-slot equipped IDs fall back without removing entitlements',migrated.Owned.obsolete_pack and migrated.Owned.gear_advanced and migrated.Equipped.Backpack=='pack_starter' and migrated.Equipped.Gear=='gear_basic')
	local naked=E.Clean({Equipped={Gear=false}})
	check('explicitly unequipped gear survives normalization',naked.Equipped.Gear==false)
	registry.Items.pack_test_four=table.clone(registry.Items.pack_advanced)
	registry.Items.pack_test_four.Tier=4;registry.Items.pack_test_four.Capacity=48
	local extended=loadSource('Equipment.luau')
	check('registering a temporary fourth tier works with the same transaction and capacity paths',
		trade('Buy','pack_test_four').Ok and trade('Equip','pack_test_four').Ok and extended.Capacity(st.Equipment)==48
		and extended.Clean(st.Equipment).Equipped.Backpack=='pack_test_four')
	registry.Items.pack_test_four=nil
end
