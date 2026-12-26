
-- Exercise both actual Service startup paths without running a live queue.
do
	local originalLoad,originalSave=moduleValues.Profiles.Load,moduleValues.Profiles.Save
	for _,isMatch in ipairs({false,true}) do
		queue={}
		for _,old in ipairs(Players:GetPlayers()) do old.Parent=nil end
		Players.PlayerAdded=signal();Players.PlayerRemoving=signal()
		local trade=map.Trader.Trade.Triggered
		local combat=SSS.Blaster.Events.Eliminated.Event
		local beforeTrade,beforeCombat=trade.Count(),combat.Count()
		local loads=0
		moduleValues.Profiles.Load=function()
			loads+=1
			return {Secured={},ScavengerCash=1200,OwnedWeapons={["AK-47"]=true,["AK-47:Divine"]=true},SessionOnly=true,
				CarriedItems={{Id="ammo_ak",Units=3},{Id="ammo_ak:Epic",Units=7}},
				WeaponLoadout={["AK-47"]="AK-47:Divine"},WeaponAmmo={["AK-47:Divine"]=9}}
		end
		moduleValues.Profiles.Save=function()return true end
		local mode={IsMatch=isMatch,Init=function()end,Await=function()task.wait(60)end,
			Initial=function()return {State=isMatch and "Arriving" or "Idle"}end,
			Admit=function(p)return not p.denied end,Reject=function(p)p.rejected=true end}
		local api=loadSource('Service.luau',{script=modules.Service})
		api.Init(mode)
		check("role-specific trade and combat listeners, Match="..tostring(isMatch),
			trade.Count()==beforeTrade+(isMatch and 0 or 1) and combat.Count()==beforeCombat+(isMatch and 1 or 0))
		local denied=player();denied.denied=true;Players.PlayerAdded:Fire(denied)
		check("rejection precedes profile load, Match="..tostring(isMatch),denied.rejected and loads==0)
		local admitted=player();Players.PlayerAdded:Fire(admitted)
		assert(loads==1 and api.States[admitted])
		local stacks=api.States[admitted].Unsecured
		check("no automatic backpack on join, Match="..tostring(isMatch),
			api.States[admitted].Equipment.Equipped.Backpack==false and moduleValues.Equipment.Capacity(api.States[admitted].Equipment)==12)
		check("independent ammo stacks restored, Match="..tostring(isMatch),
			stacks.ammo_ak==1 and stacks["ammo_ak:Epic"]==1 and api.ReserveAmmo(admitted,"AK-47")==10)
		local restored=admitted.Backpack:FindFirstChild("AK-47")
		check("selected variant and ammo restored, Match="..tostring(isMatch),restored and restored:GetAttribute("WeaponId")=="AK-47:Divine"
			and restored:GetAttribute("_ammo")==9 and api.SelectWeapon(admitted,"AK-47")==not isMatch)
		if isMatch then
			local tool=admitted.Backpack:FindFirstChild("AK-47")
			check("Match restores owned weapon without shop listener",tool and not tool.CanBeDropped)
			check("Match refuses marketplace and weapon purchases",not api.MarketSnapshot(admitted)
				and not api.MarketTransaction(admitted,{}).Ok and not api.TryPurchase(admitted,"MP5"))
		else
			check("Lobby provides market without starting a round",api.MarketSnapshot(admitted) and api.RoundId==0)
		end
		game.Close()
	end
	queue={}
	moduleValues.Profiles.Load,moduleValues.Profiles.Save=originalLoad,originalSave
end
