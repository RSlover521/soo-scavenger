-- Contract tests for actual Service/Ledger/Profiles, with existing deterministic doubles.
do
	queue={};RS:SetAttribute('GameMode','Scavenger')
	for _,old in ipairs(Players:GetPlayers()) do old.Parent=nil end
	moduleValues.Profiles.Save=function(pl,st,release)table.insert(saves,{p=pl,s=st,release=release});return true end
	S=loadSource('Service.luau',{script=modules.Service});moduleValues.Service=S
	local buyer=player();register(buyer);local st=S.States[buyer];st.ScavengerCash=100000
	buyer.Character:PivotTo(cf(C.WaitingPosition));S.Send(buyer)
	local serial=0
	local function trade(mode,id,q,source,delay)
		if delay~=false then advance(0.31) end
		serial+=1
		local request={Token=st.MarketToken,Sequence=serial,Mode=mode,Id=id,Quantity=q,Source=source or 'Backpack'}
		return S.MarketTransaction(buyer,request),request
	end
	for id,e in pairs(C.Marketplace.Catalog) do check('buy/sell spread is strictly positive: '..id,e.BuyPrice>C.Items[id].Value and C.Items[id].Value/e.BuyPrice==0.4) end
	for _,id in ipairs({"MP5:Mythic","Sniper:Divine","AK-47:Eternal","Deagle:Legendary","Sniper:Common","MP5"}) do
		check("supply transaction cannot bypass weapon sales "..id,not trade("Buy",id,1).Ok and st.ScavengerCash==100000)
	end
	check("starter is available without a purchase and cannot be cashed out",
		C.Weapons.Loadout({}).Deagle=="Deagle" and C.Items.Deagle.Value==0
		and not trade("Sell","Deagle",1,"Backpack").Ok and not trade("Sell","Deagle",1,"Stash").Ok
		and st.ScavengerCash==100000)
	do
		local names={"Corroded","Normal","Enhanced","Augmented","Superior"}
		local offers={}
		for _,entry in ipairs(S.MarketSnapshot(buyer).Entries) do offers[entry.Id]=entry.BuyPrice end
		local count=0
		for id,pack in pairs(C.Ammo.Variants) do
			count+=1
			local base=C.Items[pack.Base]
			local price=C.Marketplace.Catalog[pack.Base].BuyPrice
			assert(pack.Rounds==base.Rounds and pack.Magazine==base.Magazine and pack.Value==base.Value)
			assert(string.find(pack.Name,names[pack.Order],1,true)==1 and pack.Weapon==base.Weapon)
			if pack.Rarity=="Legendary" then
				st.Secured[id]=1
				check("Superior excluded from offers, purchases and stash sales "..id,
					not offers[id] and not trade("Buy",id,1).Ok and not trade("Sell",id,1,"Stash").Ok and st.Secured[id]==1)
				st.Secured[id]=nil
			else
				check("unchanged buy and sale prices "..id,offers[id]==price and trade("Buy",id,1).Ok
					and st.Unsecured[id]==1 and st.ScavengerCash==100000-price and trade("Sell",id,1).Ok
					and not st.Unsecured[id] and st.ScavengerCash==100000-price+base.Value)
				st.ScavengerCash=100000
			end
		end
		check("four families with five independent tiers",count==20 and #C.Ammo.Tiers==5)
		for _,tier in ipairs({"Mythic","Divine","Eternal"}) do
			local id="ammo_ak:"..tier
			check("unsupported ammo denied "..id,not C.Items[id] and not trade("Buy",id,1).Ok)
		end
		local rare,superior="ammo_deagle:Rare","ammo_deagle:Legendary"
		local source={[rare]=3}
		local split={ammo_deagle=1}
		assert(L.Take(source,split,2)==1 and source[rare]==2 and split[rare]==1)
		L.Merge(split,source)
		local state={Unsecured=split,Secured={[rare]=1,[superior]=2},BackpackItems=L.Instances(split)}
		L.Secure(state,false)
		check("split, merge and stash only combine matching tiers",
			state.Secured[rare]==4 and state.Secured.ammo_deagle==1 and state.Secured[superior]==2)
		check("bulk sale retains Superior",L.Sell(state)==1200 and L.Count(state.Secured)==2 and state.Secured[superior]==2)
	end
	local r,req=trade('Buy','bandage',1)
	check('one medical purchase debits real Cash and occupies one existing backpack slot',r.Ok and st.ScavengerCash==99250 and st.Unsecured.bandage==1 and L.InstanceCount(st.BackpackItems)==1)
	local replay=S.MarketTransaction(buyer,req)
	check('same transaction replay returns original result without another grant or debit',replay==r and st.ScavengerCash==99250 and st.Unsecured.bandage==1)
	r=trade('Buy','medkit',2)
	check('multi-buy grants physical medical items and deducts server prices',r.Ok and st.ScavengerCash==90250 and st.Unsecured.medkit==2 and L.Count(st.Unsecured)==3)
	local before=st.ScavengerCash
	for _,q in ipairs({0,-1,0.5,math.huge,0/0,2147483648,'2',{},25}) do
		r=trade('Buy','bandage',q);check('invalid quantity cannot mutate Cash or inventory: '..tostring(q),not r.Ok and st.ScavengerCash==before and L.Count(st.Unsecured)==3)
	end
	r=trade('Buy','imaginary',1);check('unknown item rejected',not r.Ok and st.ScavengerCash==before)
	r=trade('Buy','gem',1);check('existing salvage cannot be purchased',not r.Ok and st.ScavengerCash==before)
	st.ScavengerCash=0;r=trade('Buy','bandage',1)
	check('insufficient funds leaves all items unchanged',not r.Ok and st.ScavengerCash==0 and L.Count(st.Unsecured)==3)
	st.ScavengerCash=100000;setBag(st,{copper=C.CarryLimit-1})
	r=trade('Buy','ammo_deagle',2)
	check('nearly full backpack rejects bundle quantity without a partial grant or charge',not r.Ok and st.ScavengerCash==100000 and L.Count(st.Unsecured)==C.CarryLimit-1)
	r=trade('Buy','ammo_deagle',1)
	check('last slot can hold exactly one purchased ammo pack',r.Ok and L.Count(st.Unsecured)==C.CarryLimit)
	before=st.ScavengerCash;r=trade('Buy','bandage',1)
	check('completely full backpack never charges or grants',not r.Ok and st.ScavengerCash==before and not st.Unsecured.bandage)
	local market=S.MarketSnapshot(buyer);local max
	for _,e in ipairs(market.Entries) do if e.Id=='bandage' then max=e.BuyMax end end
	check('Buy Max respects actual backpack capacity',max==0 and market.Free==0)
	setBag(st,{});r=trade('Buy','ammo_deagle',2)
	local ammoTool=object('Tool','Deagle',buyer.Backpack);S.InitializeAmmo(buyer,ammoTool)
	check('starter ammo is finite and new weapons use the saved loaded amount',ammoTool:GetAttribute('_ammo')==7)
	st.Status='Active';S.Phase='Active';S.Deadline=now+100;ammoTool.Parent=buyer.Character;ammoTool:SetAttribute('_ammo',0)
	check('reload transfers seven real rounds and preserves remaining pack space',S.ReloadAmmo(buyer,ammoTool) and ammoTool:GetAttribute('_ammo')==7 and S.ReserveAmmo(buyer,'Deagle')==21 and L.Count(st.Unsecured)==2)
	local partial=false;for _,item in pairs(st.BackpackItems) do if L.Units(item)==7 then partial=true end end
	check('partially used ammo pack retains its actual rounds and one slot',partial and L.InstanceCount(st.BackpackItems)==2)
	ammoTool:SetAttribute('_ammo',0);S.ReloadAmmo(buyer,ammoTool)
	check('consuming last rounds in partial pack frees one slot without double-counting loaded rounds',L.Count(st.Unsecured)==1 and S.ReserveAmmo(buyer,'Deagle')==14 and ammoTool:GetAttribute('_ammo')==7)
	local cash=st.ScavengerCash;r=trade('Buy','ammo_deagle',1)
	check('purchases with loaded ammo still consume backpack space',r.Ok and L.Count(st.Unsecured)==2 and S.ReserveAmmo(buyer,'Deagle')==28 and ammoTool:GetAttribute('_ammo')==7)
	check('weapon compatibility never lets Deagle consume AK ammunition',S.ReserveAmmo(buyer,'AK-47')==0)
	setBag(st,{})
	check('empty reserve cannot refill a weapon for free',not S.ReloadAmmo(buyer,ammoTool) and ammoTool:GetAttribute('_ammo')==7)
	st.Status='Waiting';S.Phase='Intermission';buyer.Character:PivotTo(cf(C.WaitingPosition))
	r=trade('Buy','bandage',2);before=st.ScavengerCash
	r=trade('Sell','bandage',1)
	check('single supply sale removes a physical item frees space and credits Cash',r.Ok and st.Unsecured.bandage==1 and st.ScavengerCash==before+300)
	r=trade('Sell','bandage',2);check('overselling cannot grant Cash or remove the owned remainder',not r.Ok and st.Unsecured.bandage==1 and st.ScavengerCash==before+300)
	r=trade('Sell','bandage',1);check('Buy then Sell loop strictly loses currency',r.Ok and not st.Unsecured.bandage and st.ScavengerCash==before+600)
	st.Secured={copper=3};before=st.ScavengerCash;r=trade('Sell','copper',2,'Stash')
	check('selective stash sale preserves original salvage prices',r.Ok and st.Secured.copper==1 and st.ScavengerCash==before+1800)
	r=trade('Buy','ammo_deagle',1);ammoTool.Parent=buyer.Character;ammoTool:SetAttribute('_ammo',0);st.Status='Active';S.Phase='Active';S.Deadline=now+100
	S.ReloadAmmo(buyer,ammoTool);st.Status='Waiting';S.Phase='Intermission';before=st.ScavengerCash;r=trade('Sell','ammo_deagle',1)
	check('partial pack sale pays only remaining rounds never full-pack price',r.Ok and st.ScavengerCash==before+120 and S.ReserveAmmo(buyer,'Deagle')==0)
	r=trade('Buy','bandage',2);r=trade('Sell','bandage',1,nil,false)
	check('rapid distinct transactions are throttled without mutating inventory',not r.Ok and st.Unsecured.bandage==2)
	advance(0.4);serial+=1;r=S.MarketTransaction(buyer,{Token='other-session',Sequence=serial,Mode='Buy',Id='bandage',Quantity=1})
	check('foreign session token rejected',not r.Ok and st.Unsecured.bandage==2)
	r=S.MarketTransaction(buyer,{Token=st.MarketToken,Sequence=1,Mode='Buy',Id='bandage',Quantity=1})
	check('older sequence remains rejected after many later transactions',not r.Ok and st.Unsecured.bandage==2)
	st.Status='Active';S.Phase='Active';S.Deadline=now+100;buyer.Character.Humanoid.Health=20
	check('purchased medical item uses existing healing and frees a physical slot',S.Heal(buyer,'bandage') and buyer.Character.Humanoid.Health==50 and st.Unsecured.bandage==1 and L.Count(st.Unsecured)==1)
	S.EndRound();assert(S.StartRound())
	local exit=st.Extraction.Zone;buyer.Character:PivotTo(exit.Pad.CFrame);assert(S.StartExtract(buyer,exit));advance(C.ExtractSeconds+0.2)
	check('completed extraction retains purchased supply without automatically reselling it',st.Status=='Extracted' and st.Unsecured.bandage==1 and L.PersistentItems(st)[1].Id=='bandage')
	local other=player();register(other);local otherState=S.States[other];otherState.ScavengerCash=750;other.Character:PivotTo(cf(C.WaitingPosition));S.Send(other)
	advance(0.4);local r2=S.MarketTransaction(other,{Token=otherState.MarketToken,Sequence=1,Mode='Buy',Id='bandage',Quantity=1})
	r=trade('Buy','bandage',1)
	check('two players can purchase independently without shared balances or inventory',r2.Ok and r.Ok and otherState.ScavengerCash==0 and otherState.Unsecured.bandage==1 and st.Unsecured.bandage==2)
	st.SaveFailed=true;before=st.ScavengerCash;r=trade('Buy','bandage',1)
	check('save-failed state blocks marketplace',not r.Ok and st.ScavengerCash==before);st.SaveFailed=nil
	st.ScavengerCash=C.Economy.MaxCash;r=trade('Sell','bandage',1)
	check('sale overflow retains the physical item',not r.Ok and st.Unsecured.bandage==2 and st.ScavengerCash==C.Economy.MaxCash)
	do
		local user=player()
		local rare,superior="ammo_ak:Rare","ammo_ak:Legendary"
		local d=P.Load(user)
		d.Secured={ammo_ak=5,[rare]=3,[superior]=2}
		d.Unsecured,d.BackpackItems=L.RestoreItems({{Id="ammo_ak",Units=11},{Id=rare,Units=2},{Id=superior,Units=7}})
		for pass=1,2 do
			assert(P.Save(user,d,true))
			d=P.Load(user)
			d.Unsecured,d.BackpackItems=L.RestoreItems(d.CarriedItems)
			local rounds={}
			for _,item in pairs(d.BackpackItems) do rounds[item.Id]=item.Units end
			check("legacy Normal and tiered partial packs survive save cycle "..pass,
				C.Items.ammo_ak.Rarity=="Uncommon" and L.Count(d.Unsecured)==3
				and rounds.ammo_ak==11 and rounds[rare]==2 and rounds[superior]==7
				and d.Secured.ammo_ak==5 and d.Secured[rare]==3 and d.Secured[superior]==2)
		end
	end
	-- Real profile round-trip under the existing lease and UpdateAsync double.
	local persistPlayer=player();local profile=P.Load(persistPlayer)
	local persisted={Secured={},ScavengerCash=12345,OwnedWeapons={},LeaseToken=profile.LeaseToken,Unsecured={},BackpackItems={},WeaponAmmo={Deagle=3}}
	L.AddPurchased(persisted,'ammo_deagle',1,C.CarryLimit);local key=next(persisted.BackpackItems);persisted.BackpackItems[key].Units=4
	check('profile saves Cash partial packs and loaded ammo together',P.Save(persistPlayer,persisted,true))
	local loaded=P.Load(persistPlayer);local bag,items=L.RestoreItems(loaded.CarriedItems)
	check('profile reconnect restores exact purchased quantity partial rounds and loaded ammo',loaded.ScavengerCash==12345 and loaded.WeaponAmmo.Deagle==3 and bag.ammo_deagle==1 and L.Units(items[next(items)])==4)
	st.WeaponAmmo={Deagle=2};S.InitializeAmmo(buyer,ammoTool);S.InitializeAmmo(buyer,ammoTool)
	check('repeated tool initialization restores only saved loaded rounds',ammoTool:GetAttribute('_ammo')==2)
	-- Purchased packs keep their exact records and partial rounds on death.
	setBag(st,{});L.AddPurchased(st,"ammo_deagle:Epic",1,C.CarryLimit);local partialKey=next(st.BackpackItems);st.BackpackItems[partialKey].Units=4
	st.Status='Active';otherState.Status='Active';S.Phase='Active';S.Deadline=now+100;st.Participated=S.RoundId;otherState.Participated=S.RoundId
	local deathBag=S.Drop(buyer)
	check('purchased supply never creates a death bag and retains original ownership',deathBag==nil and L.Count(st.Unsecured)==1 and #L.PersistentItems(st)==1 and st.BackpackItems[partialKey].Units==4)
	-- An ordinary pack of the same type is eligible, preserving partial units.
	local eligibleKey,eligible=L.NewItem("ammo_deagle:Epic",false,4);st.BackpackItems[eligibleKey]=eligible;st.Unsecured["ammo_deagle:Epic"]+=1
	deathBag=S.Drop(buyer);other.Character:PivotTo(cf(deathBag.PrimaryPart.Position));setBag(otherState,{copper=C.CarryLimit-1})
	check('same-type purchased pack remains protected while ordinary ammo drops',st.BackpackItems[partialKey]~=nil and st.BackpackItems[eligibleKey]==nil and st.Unsecured["ammo_deagle:Epic"]==1)
	assert(S.Pickup(other,deathBag));local loot=snapshot(other).Container
	check('selected recovery preserves partial rounds and consumes actual remaining capacity',S.TakeItem(other,loot.Id,eligibleKey) and otherState.Unsecured['ammo_deagle:Epic']==1 and L.Count(otherState.Unsecured)==C.CarryLimit and S.ReserveAmmo(other,'Deagle')==4)
	local recoveredTool=object('Tool','Deagle',other.Character);recoveredTool:SetAttribute('_ammo',0)
	check('partial reserve can load less than a magazine and frees only the emptied pack',S.ReloadAmmo(other,recoveredTool) and recoveredTool:GetAttribute('_ammo')==4 and S.ReserveAmmo(other,'Deagle')==0 and L.Count(otherState.Unsecured)==C.CarryLimit-1)
	setBag(otherState,{ammo_deagle=1});local scavengedKey=next(otherState.BackpackItems);recoveredTool:SetAttribute('_ammo',0)
	assert(S.ReloadAmmo(other,recoveredTool))
	check('partial scavenged ammunition keeps ordinary death eligibility after reloading',otherState.BackpackItems[scavengedKey].Units==7 and not otherState.BackpackItems[scavengedKey].Purchased and L.DeathEligible(otherState.BackpackItems[scavengedKey]))
	do
		local epic="ammo_deagle:Epic"
		otherState.Unsecured,otherState.BackpackItems=L.RestoreItems({{Id=epic,Units=14},{Id="ammo_deagle",Units=2}})
		recoveredTool:SetAttribute("_ammo",0)
		assert(S.ReloadAmmo(other,recoveredTool))
		local remaining=L.PersistentItems(otherState)
		check("mixed reload consumes partial first and preserves the other tier",
			#remaining==1 and remaining[1].Id==epic and remaining[1].Units==9
			and otherState.Unsecured[epic]==1 and not otherState.Unsecured.ammo_deagle)
	end
	for id,def in pairs(C.Items) do
		if def.Weapon then
			setBag(st,{});L.AddPurchased(st,id,1,C.CarryLimit)
			local tool=object('Tool',def.Weapon,buyer.Character);tool:SetAttribute('_ammo',0)
			check('configured ammo reloads only its supported weapon: '..def.Weapon,S.ReloadAmmo(buyer,tool) and tool:GetAttribute('_ammo')==def.Magazine and S.ReserveAmmo(buyer,def.Weapon)==def.Rounds-def.Magazine)
		end
	end
	setBag(st,{});st.ScavengerCash=100000
	local oldCapacity=C.CarryLimit;C.CarryLimit=2
	r=trade('Buy','bandage',2);local paid=st.ScavengerCash
	check('server uses current configured backpack limit',r.Ok and L.Count(st.Unsecured)==2)
	r=trade('Buy','bandage',1);check('capacity configuration cannot be bypassed',not r.Ok and st.ScavengerCash==paid)
	C.CarryLimit=4;r=trade('Buy','bandage',2)
	check('capacity increase is reflected immediately by purchase and snapshot',r.Ok and L.Count(st.Unsecured)==4 and S.MarketSnapshot(buyer).Free==0)
	C.CarryLimit=oldCapacity
end
