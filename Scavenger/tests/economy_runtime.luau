-- Economy regressions using real modules and isolated remote / datastore doubles.
do
	queue={}
	moduleValues.Profiles.Save=function(pl,st,release) table.insert(saves,{p=pl,s=st,release=release});return true end
	for _,old in ipairs(Players:GetPlayers()) do old.Parent=nil end
	S=loadSource('Service.luau',{script=modules.Service});moduleValues.Service=S
	local buyer=player();register(buyer);local st=S.States[buyer]
	local function freshShop(mode)
		RS:SetAttribute('GameMode',mode)
		shop.BuyWeapon.OnServerEvent=signal();shop.SendCatalog.OnServerEvent=signal()
		SSS.Shop.RoundPhase.Event=signal();SSS.Blaster.Events.Eliminated.Event=signal()
		Players.PlayerAdded=signal();Players.PlayerRemoving=signal()
		loadSource('integrations/ServerScriptService.Shop.ShopServer.luau')
	end
	local mp5=object('Tool','MP5',weapons);mp5:SetAttribute('magazineSize',30)
	mp5:SetAttribute('damage',3);mp5:SetAttribute('rateOfFire',800);mp5:SetAttribute('raysPerShot',4)
	local sniper=object('Tool','Sniper',weapons);sniper:SetAttribute('magazineSize',1)
	freshShop('Scavenger');advance(1.1)
	local prices={};for _,w in ipairs(shop.SendCatalog.Last[2]) do prices[w.name]=w.price end
	check('Scavenger catalog uses central differentiated weapon prices',prices['AK-47']==50000 and prices.MP5==65000 and prices.Sniper==150000)
	check('Scavenger shop describes actual MP5 multi-ray damage and fire rate',shop.SendCatalog.Last[2][2].statsText=='DMG: 3 x 4 | RPM: 800 | Mag: 30')
	buyer:SetAttribute('Coins',999999);buyer:SetAttribute('ScavengerCash',999999)
	shop.BuyWeapon.OnServerEvent:Fire(buyer,'AK-47','purchase:poor')
	check('Classic balance and forged display cannot fund Scavenger purchase',st.ScavengerCash==0 and not st.OwnedWeapons['AK-47'] and not buyer.Backpack:FindFirstChild('AK-47'))
	check('shop insufficient cash returns correlated failure and authoritative balance',shop.UpdateShop.Last[4].Id=='purchase:poor' and not shop.UpdateShop.Last[4].Ok and string.find(shop.UpdateShop.Last[4].Message,'Insufficient',1,true) and shop.UpdateShop.Last[2]==0)
	st.ScavengerCash=50000
	shop.BuyWeapon.OnServerEvent:Fire(buyer,{},-999);shop.BuyWeapon.OnServerEvent:Fire(buyer,'Deagle');shop.BuyWeapon.OnServerEvent:Fire(buyer,'invented')
	check('malformed unknown and starting-weapon purchases cannot debit cash',st.ScavengerCash==50000 and next(st.OwnedWeapons)==nil)
	buyer:SetAttribute('ScavengerDataReady',false);shop.BuyWeapon.OnServerEvent:Fire(buyer,'AK-47')
	st.SaveFailed=true;buyer:SetAttribute('ScavengerDataReady',true);shop.BuyWeapon.OnServerEvent:Fire(buyer,'AK-47')
	st.SaveFailed=nil;st.Closing=true;shop.BuyWeapon.OnServerEvent:Fire(buyer,'AK-47');st.Closing=nil
	check('loading failed-save and closing states cannot purchase',st.ScavengerCash==50000 and not buyer.Backpack:FindFirstChild('AK-47'))
	shop.BuyWeapon.OnServerEvent:Fire(buyer,'AK-47','purchase:success')
	check('shop success includes ownership even at exact zero balance',shop.UpdateShop.Last[4].Id=='purchase:success' and shop.UpdateShop.Last[4].Ok and shop.UpdateShop.Last[2]==0 and shop.UpdateShop.Last[3][1]=='AK-47')
	shop.BuyWeapon.OnServerEvent:Fire(buyer,'AK-47','purchase:duplicate')
	check('duplicate purchase returns owned failure and retained ownership',not shop.UpdateShop.Last[4].Ok and string.find(shop.UpdateShop.Last[4].Message,'already own',1,true) and shop.UpdateShop.Last[3][1]=='AK-47')
	check('exact-balance purchase reaches zero once and schedules persistence',st.ScavengerCash==0 and st.OwnedWeapons['AK-47'] and buyer:GetAttribute('ScavengerCash')==0 and buyer:GetAttribute('Coins')==999999 and saves[#saves].s==st)
	local ownedTool=buyer.Backpack['AK-47'];ownedTool:Destroy();buyer:LoadCharacterAsync();advance(0.6)
	check('loaded ownership restores weapon once on respawn',buyer.Backpack:FindFirstChild('AK-47')~=nil and st.ScavengerCash==0)
	SSS.Shop.RoundPhase:Fire('start');SSS.Blaster.Events.Eliminated:Fire(buyer,buyer.Character.Humanoid,100)
	check('Scavenger kills award neither economy currency',st.ScavengerCash==0 and buyer:GetAttribute('Coins')==999999)
	st.ScavengerCash=64999;shop.BuyWeapon.OnServerEvent:Fire(buyer,'MP5')
	check('MP5 rejects a balance one below its price',st.ScavengerCash==64999 and not st.OwnedWeapons.MP5)
	st.ScavengerCash=65000;shop.BuyWeapon.OnServerEvent:Fire(buyer,'MP5')
	st.ScavengerCash=149999;shop.BuyWeapon.OnServerEvent:Fire(buyer,'Sniper')
	check('MP5 charges its own price and Sniper enforces high-tier price',st.ScavengerCash==149999 and st.OwnedWeapons.MP5 and not st.OwnedWeapons.Sniper)
	st.ScavengerCash=150000;shop.BuyWeapon.OnServerEvent:Fire(buyer,'Sniper')
	check('Sniper exact-balance purchase charges 150000 Cash only',st.ScavengerCash==0 and st.OwnedWeapons.Sniper and buyer:GetAttribute('Coins')==999999)
	-- Server computes medical/drop opportunity cost and payout from definitions.
	S.StartRound();st.Unsecured={copper=1,gem=1,bandage=1};st.BackpackItems=L.Instances(st.Unsecured)
	buyer.Character.Humanoid.Health=50
	S.Heal(buyer,'bandage');local discarded
	for instanceId,id in pairs(st.BackpackItems) do if id=='gem' then discarded=instanceId end end
	S.DropItem(buyer,discarded)
	local exit=st.Extraction.Zone;buyer.Character:PivotTo(exit.Pad.CFrame);assert(S.StartExtract(buyer,exit));advance(C.ExtractSeconds+0.2)
	check('healed and discarded items earn nothing while carried copper pays 900',st.ScavengerCash==900 and L.Count(st.Secured)==0 and L.Count(st.Unsecured)==0)
	local cashAfter=st.ScavengerCash;S.EndRound();S.Sell(buyer)
	check('automatic payout cannot be resold or repeated',st.ScavengerCash==cashAfter)
	st.Secured={gem=1};st.ScavengerCash=C.Economy.MaxCash;buyer.Character:PivotTo(cf(C.WaitingPosition))
	check('balance overflow retains legacy stash and cannot wrap negative',not S.Sell(buyer) and st.Secured.gem==1 and st.ScavengerCash==C.Economy.MaxCash)
	S.StartRound();st.Unsecured={copper=1};st.BackpackItems=L.Instances(st.Unsecured)
	exit=st.Extraction.Zone;buyer.Character:PivotTo(exit.Pad.CFrame);assert(S.StartExtract(buyer,exit));advance(C.ExtractSeconds+0.2)
	check('extraction at cash limit preserves unpaid loot in stash',st.ScavengerCash==C.Economy.MaxCash and st.Secured.copper==1 and st.Secured.gem==1 and L.Count(st.Unsecured)==0)
	-- Existing v1 mixed coins are retained verbatim, never converted or overwritten.
	local legacy=player();local key=tostring(legacy.UserId)
	data[key]={Version=1,Coins=987654321,Secured={watch=2,copper=100001},OtherProgress={Level=7}}
	local loaded=P.Load(legacy)
	check('v1 migration adds zero cash while preserving legacy coins stash and unknown fields',loaded.ScavengerCash==0 and loaded.Coins==987654321 and loaded.Secured.watch==2 and loaded.OtherProgress.Level==7 and data[key].Version==4)
	legacy:SetAttribute('Coins',1);legacy:SetAttribute('ScavengerCash',999999)
	local migrated={LeaseToken=loaded.LeaseToken,Secured=loaded.Secured,ScavengerCash=32100,OwnedWeapons={MP5=true}}
	check('migration save preserves original coins and ignores both display attributes',P.Save(legacy,migrated,true) and data[key].Coins==987654321 and data[key].ScavengerCash==32100 and data[key].OtherProgress.Level==7)
	local reconnect=P.Load(legacy)
	check('reconnect restores independent cash and purchased ownership under new lease',reconnect.ScavengerCash==32100 and reconnect.OwnedWeapons.MP5 and reconnect.Secured.watch==2 and reconnect.LeaseToken~=loaded.LeaseToken)
	check('large secured stash retains every item across migration save and rejoin',reconnect.Secured.copper==100001)
	local restored={Status='Waiting',Unsecured={},Secured=reconnect.Secured,ScavengerCash=reconnect.ScavengerCash,OwnedWeapons=reconnect.OwnedWeapons,Loadout=object('Folder','Restored',SS),LeaseToken=reconnect.LeaseToken}
	S.States[legacy]=restored;legacy:SetAttribute('ScavengerDataReady',true)
	freshShop('Scavenger');advance(1.1);shop.BuyWeapon.OnServerEvent:Fire(legacy,'MP5')
	local count=0;for _,t in ipairs(legacy.Backpack:GetChildren()) do if t.Name=='MP5' then count+=1 end end
	check('reconnected profile ownership is delivered once without charging again',count==1 and restored.ScavengerCash==32100)
	local corrupt=player();local corruptKey=tostring(corrupt.UserId)
	data[corruptKey]={Coins=234,ScavengerCash=-1,Secured={gem=2}}
	local bad;task.spawn(function()bad=P.Load(corrupt)end);advance(7)
	check('corrupt new balance fails closed without resetting stored data',bad==nil and data[corruptKey].ScavengerCash==-1 and data[corruptKey].Coins==234 and data[corruptKey].Secured.gem==2)
	-- Replay an old owner's release after a reconnect: both cash and ownership fenced.
	migrated.Released=nil;migrated.ScavengerCash=0;migrated.OwnedWeapons={}
	local stale;task.spawn(function()stale=P.Save(legacy,migrated,true)end);advance(7)
	check('stale session cannot overwrite cash or ownership after reconnect',stale==false and data[key].ScavengerCash==32100 and data[key].OwnedWeapons.MP5)
	-- A new shop invocation in Classic takes the original branch end to end.
	for _,old in ipairs(Players:GetPlayers()) do old.Parent=nil end
	local classic=player();classic:SetAttribute('ScavengerCash',123456)
	freshShop('Classic');advance(1.1)
	local classicPrices={};for _,w in ipairs(shop.SendCatalog.Last[2]) do classicPrices[w.name]=w.price end
	check('Classic catalog and starting balance remain unchanged',classicPrices['AK-47']==75 and classicPrices.MP5==125 and classicPrices.Sniper==225 and classic:GetAttribute('Coins')==0 and classic:GetAttribute('ScavengerCash')==123456)
	check('Classic catalog retains original stats presentation',shop.SendCatalog.Last[2][2].statsText=='DMG: 3 | Rate: 8 | Mag size: 30')
	SSS.Shop.RoundPhase:Fire('start');classic:SetAttribute('Coins',500)
	shop.BuyWeapon.OnServerEvent:Fire(classic,'AK-47');shop.BuyWeapon.OnServerEvent:Fire(classic,'AK-47')
	check('Classic purchase deducts original 75 Coins once and never Scavenger Cash',classic:GetAttribute('Coins')==425 and classic:GetAttribute('ScavengerCash')==123456 and classic.Backpack:FindFirstChild('AK-47')~=nil)
	SSS.Blaster.Events.Eliminated:Fire(classic,classic.Character.Humanoid,100)
	check('Classic kill reward remains 25 Coins only',classic:GetAttribute('Coins')==450 and classic:GetAttribute('ScavengerCash')==123456)
	SSS.Shop.RoundPhase:Fire('end');SSS.Shop.RoundPhase:Fire('start')
	check('Classic round resets preserve original behavior and independent cash',classic:GetAttribute('Coins')==0 and classic:GetAttribute('ScavengerCash')==123456)
	RS:SetAttribute('GameMode','Scavenger');queue={}
end
