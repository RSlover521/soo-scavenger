-- Actual Service/Ledger/DropWorld sources; deterministic ownership and lifecycle cases.
do
	queue={}
	for _,old in ipairs(Players:GetPlayers()) do old.Parent=nil end
	moduleValues.Profiles.Save=function()return true end
	S=loadSource('Service.luau',{script=modules.Service});moduleValues.Service=S
	local dead,left,right=player(),player(),player()
	for _,pl in ipairs({dead,left,right}) do register(pl) end
	assert(S.StartRound())
	local ds,ls,rs=S.States[dead],S.States[left],S.States[right]
	local function stand(pl,bag) pl.Character:PivotTo(cf(bag.PrimaryPart.Position)) end
	local function add(id,flag)
		local key,item=L.NewItem(id)
		if flag then item={Id=id,Units=1};item[flag]=true end
		ds.BackpackItems[key]=item;ds.Unsecured[id]=(ds.Unsecured[id] or 0)+1
		return key,item
	end
	setBag(ds,{})
	local before=#map.Drops:GetChildren()
	check('death empty backpack creates no empty world object',S.Drop(dead)==nil and #map.Drops:GetChildren()==before)
	local excluded={}
	for _,flag in ipairs({'Purchased','Persistent','Protected','Equipped','Secured'}) do
		local key,item=add('bandage',flag);excluded[key]=item
	end
	ds.Secured={watch=2};ds.OwnedWeapons={['AK-47']=true};ds.WeaponAmmo={['AK-47']=17}
	local weapon=object('Tool','AK-47',dead.Character)
	local armor=object('Accessory','Armor',dead.Character)
	local packedTool=object('Tool','Deagle',dead.Backpack)
	check('protected-only death retains every record and creates no bag',S.Drop(dead)==nil and L.Count(ds.Unsecured)==5 and ds.Secured.watch==2)
	local ordinary=add('bandage')
	local drop=S.Drop(dead)
	check('same-type unequipped instance drops while protected equipment records remain',drop~=nil and ds.BackpackItems[ordinary]==nil and L.Count(ds.Unsecured)==5)
	local kept=true;for key,item in pairs(excluded) do if ds.BackpackItems[key]~=item then kept=false end end
	check('death preserves purchased persistent equipped armor and secured state',kept and ds.Secured.watch==2 and ds.OwnedWeapons['AK-47'] and ds.WeaponAmmo['AK-47']==17 and weapon.Parent==dead.Character and armor.Parent==dead.Character and packedTool.Parent==dead.Backpack)
	check('repeated death cannot transfer a protected record or duplicate a bag',S.Drop(dead)==nil and #map.Drops:GetChildren()==before+1)
	stand(left,drop);stand(right,drop)
	assert(S.Loot(left,drop));assert(S.Pickup(right,drop))
	local view=snapshot(left).Container
	check('death loot uses authoritative shared container metadata',view.Name=="Fallen Player's Backpack" and #view.Items==1 and view.Items[1].InstanceId==ordinary and view.Items[1].Value==C.Items.bandage.Value and view.Items[1].Name==C.Items.bandage.Name)
	check('two death viewers inspect without an automatic grant',#snapshot(right).Container.Items==1 and L.Count(ls.Unsecured)==0 and L.Count(rs.Unsecured)==0)
	local wins=0
	for _,pl in ipairs({left,right}) do task.spawn(function()if S.TakeItem(pl,view.Id,ordinary) then wins+=1 end end) end
	check('concurrent death requests award selected instance to exactly one owner',wins==1 and L.Count(ls.Unsecured)+L.Count(rs.Unsecured)==1 and (ls.BackpackItems[ordinary]~=nil)~=(rs.BackpackItems[ordinary]~=nil))
	check('empty death bag closes every viewer and removes prompt state',drop.Destroyed and not drop.PrimaryPart.Search.Enabled and snapshot(left).Container==false and snapshot(right).Container==false)
	check('removed death bag rejects stale viewing and replay requests',not S.Loot(left,drop) and not S.Pickup(right,drop) and not S.TakeItem(left,view.Id,ordinary))
	setBag(ds,{gem=1,medkit=1,ammo_deagle=1});setBag(ls,{});setBag(rs,{})
	local original=table.clone(ds.BackpackItems);drop=assert(S.Drop(dead));stand(left,drop);stand(right,drop)
	assert(S.Loot(left,drop));assert(S.Loot(right,drop));view=snapshot(left).Container
	local chosen=view.Items[2].InstanceId
	check('multiple eligible backpack contents move ownership once with original identities',L.Count(ds.Unsecured)==0 and #view.Items==3 and original[chosen]~=nil and not S.Drop(dead))
	assert(S.TakeItem(left,view.Id,chosen))
	check('individual death selection leaves all unselected instances for other viewers',ls.BackpackItems[chosen]==original[chosen] and L.Count(ls.Unsecured)==1 and #snapshot(left).Container.Items==2 and #snapshot(right).Container.Items==2)
	local remaining=snapshot(right).Container.Items[1].InstanceId
	setBag(rs,{copper=C.CarryLimit})
	check('death bag enforces server capacity without consuming selected item',not S.TakeItem(right,view.Id,remaining) and #snapshot(left).Container.Items==2 and L.Count(rs.Unsecured)==C.CarryLimit)
	setBag(rs,{})
	local oldHealth=right.Character.Humanoid.Health;right.Character.Humanoid.Health=0
	check('dead viewer cannot take or reopen a death container',not S.TakeItem(right,view.Id,remaining) and not S.Loot(right,drop))
	right.Character.Humanoid.Health=oldHealth;rs.Status='Eliminated'
	check('spectator or eliminated status blocks death looting with a living character',not S.Loot(right,drop) and not S.TakeItem(right,view.Id,remaining))
	rs.Status='Active';right.Character:PivotTo(cf(C.WaitingPosition))
	check('distant death container request cannot transfer an item',not S.Loot(right,drop) and not S.TakeItem(right,view.Id,remaining))
	stand(right,drop);assert(S.Loot(right,drop))
	check('forged death container or item identity cannot transfer',not S.TakeItem(right,'forged',remaining) and not S.TakeItem(right,view.Id,'gem') and not S.TakeItem(right,view.Id,{Id=remaining,Value=999999}))
	local oldRound=S.RoundId;S.RoundId+=1
	check('stale round death bag is rejected',not S.Loot(right,drop) and not S.TakeItem(right,view.Id,remaining))
	S.RoundId=oldRound;assert(S.Loot(right,drop));S.EndRound()
	check('round end destroys partially looted drops and closes every viewer',#map.Drops:GetChildren()==0 and drop.Destroyed and snapshot(left).Container==false and snapshot(right).Container==false)
	check('post-round requests cannot transfer removed death loot',not S.Loot(right,drop) and not S.TakeItem(right,view.Id,remaining))
	setBag(ds,{gem=1});local retained=next(ds.BackpackItems)
	check('nonactive round never creates a death bag or clears inventory',S.Drop(dead)==nil and ds.BackpackItems[retained]~=nil)
	assert(S.StartRound());setBag(ds,{gem=1});retained=next(ds.BackpackItems)
	local participant=ds.Participated;ds.Participated=-1
	check('nonparticipant never generates a death drop',S.Drop(dead)==nil and ds.BackpackItems[retained]~=nil);ds.Participated=participant
	deathFloorValid=false
	check('failed safe placement preserves original owner and inventory record',S.Drop(dead)==nil and ds.BackpackItems[retained]~=nil and ds.Unsecured.gem==1 and #map.Drops:GetChildren()==0)
	deathFloorValid=true;deathClearanceBlocked=true
	check('inaccessible geometry never consumes a death inventory',S.Drop(dead)==nil and ds.BackpackItems[retained]~=nil)
	deathClearanceBlocked=false;drop=assert(S.Drop(dead));stand(left,drop);assert(S.Loot(left,drop))
	drop:Destroy()
	check('external world removal closes viewers and invalidates inventory records',snapshot(left).Container==false and not S.Loot(left,drop) and not S.TakeItem(left,view.Id,retained))
	-- A malformed commit cannot remove a subset of the original records.
	local atomic={Unsecured={gem=1,watch=1},BackpackItems={good='gem',bad='watch'}}
	check('death commit validates every record before any ownership mutation',not L.CommitDeathItems(atomic,{good='gem',bad='gem'}) and atomic.Unsecured.gem==1 and atomic.Unsecured.watch==1 and atomic.BackpackItems.good=='gem')
	-- Medical and ordinary treasure chests retain their original individual item workflow.
	for _,id in ipairs({'M01','C03'}) do
		local chest=map.Containers:FindFirstChild(id);stand(left,chest);setBag(ls,{})
		assert(S.Loot(left,chest));local chestView=snapshot(left).Container;local item=chestView.Items[1]
		check('existing chest selection remains intact: '..id,S.TakeItem(left,chestView.Id,item.InstanceId) and L.Count(ls.Unsecured)==1 and #snapshot(left).Container.Items==1 and chest.Parent==map.Containers)
	end
	S.EndRound();queue={}
end

-- Bounded placement behavior uses the actual adapter with controlled geometry.
do
	local create=moduleValues.DropWorld.Create
	local originalRay,originalBounds,originalParts=workspace.Raycast,workspace.GetPartBoundsInBox,workspace.GetPartsInPart
	local floor=vector(10,-125,10);local source=floor+vector(0,3,0)
	local mode='normal';local calls=0
	function workspace:Raycast(origin,direction)
		calls+=1
		if direction.Y==-14 then
			return {Position=vector(origin.X,floor.Y,origin.Z),Normal=vector(0,mode=='steep' and 0.5 or 1,0)}
		elseif direction.Y==-3 then
			if mode=='unsupported' then return nil end
			return {Position=vector(origin.X,floor.Y,origin.Z),Normal=vector(0,1,0)}
		end
		return mode=='wall' and {Position=origin,Normal=vector(1,0,0)} or nil
	end
	function workspace:GetPartBoundsInBox(frame)
		if mode=='broad' then return {object('Part')} end
		return (mode=='blocked' or (mode=='offset' and (frame.Position-floor).X==0 and (frame.Position-floor).Z==0)) and {object('Part')} or {}
	end
	function workspace:GetPartsInPart(probe)
		if mode=='error' then error('simulated spatial query failure') end
		if mode=='broad' then return {} end
		return self:GetPartBoundsInBox(probe.CFrame)
	end
	for _,case in ipairs({'steep','unsupported','wall','blocked','error'}) do
		mode=case;calls=0
		check('death placement rejects '..case..' geometry with bounded casts and no orphan probe',create(map,source,'placement-test')==nil and calls<120 and map.Drops:FindFirstChild('DropPlacementProbe')==nil)
	end
	mode='offset';local bag=assert(create(map,source,'placement-offset'))
	check('death placement tries nearby clear ground when center is blocked',(bag.PrimaryPart.Position-floor).X~=0 and bag.PrimaryPart.Anchored and not bag.PrimaryPart.CanCollide and not bag.PrimaryPart.CanTouch and #bag:GetDescendants()==2)
	bag:Destroy();mode='normal';bag=assert(create(map,vector(0/0,0,0),'placement-fallback',nil,nil,source))
	check('invalid death position falls back to validated last position',bag.PrimaryPart.Position.X==floor.X and bag.PrimaryPart.Search.RequiresLineOfSight and bag.PrimaryPart.Search.MaxActivationDistance==C.InteractDistance)
	bag:Destroy()
	mode='broad';bag=assert(create(map,source,'placement-school-mesh'))
	check('broad school mesh bounds do not reject a clear collision volume',bag~=nil and map.Drops:FindFirstChild('DropPlacementProbe')==nil)
	bag:Destroy()
	workspace.Raycast,workspace.GetPartBoundsInBox,workspace.GetPartsInPart=originalRay,originalBounds,originalParts
end

-- Real player-removal callbacks while two players share a live death container.
do
	queue={};for _,old in ipairs(Players:GetPlayers()) do old.Parent=nil end
	Players.PlayerAdded=signal();Players.PlayerRemoving=signal()
	net.Action.OnServerEvent=signal();SSS.Shop.RoundPhase.Event=signal();SSS.Blaster.Events.Eliminated.Event=signal()
	moduleValues.Profiles.Save=function()return true end
	S=loadSource('Service.luau',{script=modules.Service});moduleValues.Service=S;S.Init()
	local donor,departing,viewer=player(),player(),player()
	for _,pl in ipairs({donor,departing,viewer}) do Players.PlayerAdded:Fire(pl) end
	advance(C.IntermissionSeconds+0.2)
	setBag(S.States[donor],{gem=2});donor.Character.Humanoid.Health=0
	local bag=assert(map.Drops:FindFirstChild('ScavengedLoot_'..donor.UserId))
	for _,pl in ipairs({departing,viewer}) do pl.Character:PivotTo(cf(bag.PrimaryPart.Position));assert(S.Loot(pl,bag)) end
	local loot=snapshot(viewer).Container
	Players.PlayerRemoving:Fire(departing);departing.Parent=nil
	check('departing viewer loses its session without destroying shared death contents',S.States[departing]==nil and not S.TakeItem(departing,loot.Id,loot.Items[1].InstanceId) and not bag.Destroyed and #snapshot(viewer).Container.Items==2)
	check('remaining viewer can individually loot after another viewer departs',S.TakeItem(viewer,loot.Id,loot.Items[1].InstanceId) and #snapshot(viewer).Container.Items==1 and S.States[viewer].Unsecured.gem==1)
	S.EndRound();queue={}
end
