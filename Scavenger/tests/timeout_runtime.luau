-- Actual server modules with deterministic time/events. Positions exercise the
-- absence of a spatial gas test; real map geometry/replication still need Studio.
do
	check('production round duration remains ten minutes',C.RoundSeconds==600)
	local timings={C.RoundSeconds,C.ResultsSeconds,C.IntermissionSeconds}
	local fireClient=methods.FireClient
	local messages={};local ends=0
	methods.FireClient=function(self,pl,d,...)
		if self==net.Update and d.Message then messages[pl]=messages[pl] or {};table.insert(messages[pl],d.Message) end
		fireClient(self,pl,d,...)
	end
	local function fixture(count,duration)
		queue={};messages={};ends=0
		for _,old in ipairs(Players:GetPlayers()) do old.Parent=nil end
		Players.PlayerAdded=signal();Players.PlayerRemoving=signal()
		net.Action.OnServerEvent=signal();RS.FirstPersonEvent.OnServerEvent=signal();RS.TDM.LeaveRoom.OnServerEvent=signal()
		SSS.Shop.RoundPhase.Event=signal();SSS.Blaster.Events.Eliminated.Event=signal()
		SSS.Shop.RoundPhase.Event:Connect(function(phase)if phase=='end' then ends+=1 end end)
		moduleValues.Profiles.Load=function()return {Secured={},ScavengerCash=0,OwnedWeapons={},SessionOnly=true}end
		moduleValues.Profiles.Save=function()return true end
		C.RoundSeconds=duration or 20;C.ResultsSeconds=5;C.IntermissionSeconds=1
		S=loadSource('Service.luau',{script=modules.Service});moduleValues.Service=S;S.Init()
		local players={}
		for _=1,count do local pl=player();joinQueue(pl);table.insert(players,pl) end
		advance(1.1);assert(S.Phase=='Active')
		return table.unpack(players)
	end
	local function expire()advance(S.Deadline-now+0.3)end
	local function atExit(pl)
		local zone=S.States[pl].Extraction.Zone;pl.Character:PivotTo(zone.Pad.CFrame);return zone
	end
	local function hasMessage(pl,part)
		for _,message in ipairs(messages[pl] or {})do if message:find(part,1,true) then return true end end
		return false
	end
	local school,underground,outdoors,pad=fixture(4)
	local characters={school.Character,underground.Character,outdoors.Character,pad.Character}
	school.Character:PivotTo(cf(0,-120,200));underground.Character:PivotTo(cf(0,-200,200));outdoors.Character:PivotTo(cf(250,-120,50));atExit(pad)
	local loadout=object('Tool','AK-47',school.Character);local ss=S.States[school]
	ss.OwnedWeapons['AK-47']=true;ss.Secured={watch=2};ss.ScavengerCash=1234
	for _,pl in ipairs({school,underground,outdoors,pad}) do
		setBag(S.States[pl],{gem=1,bandage=1});assert(L.AddPurchased(S.States[pl],'bandage',1,C.CarryLimit))
	end
	local originalRay=workspace.Raycast
	workspace.Raycast=function()error('timeout must not query world geometry')end
	expire();workspace.Raycast=originalRay
	for i,pl in ipairs({school,underground,outdoors,pad}) do
		local st=S.States[pl]
		check('global timeout eliminates '..({'school','underground','outdoor','assigned-exit'})[i]..' scavenger',st.Status=='Eliminated' and characters[i].Humanoid.Health==0 and pl:GetAttribute('Deaths')==1)
		check('timeout forfeits only unsecured records for location '..i,not st.Unsecured.gem and st.Unsecured.bandage==1 and #L.PersistentItems(st)==1 and st.Results==nil)
		check('timeout communicates failure and clears extraction at location '..i,hasMessage(pl,'TOXIC GAS —') and snapshot(pl).Tutorial.Outcome=='timeout' and snapshot(pl).Extraction==false and not st.ExtractToken)
	end
	check('timeout protects loadout ownership stash and prior Cash',(loadout.Parent==ss.Loadout or loadout.Parent==school.Backpack) and ss.OwnedWeapons['AK-47'] and ss.Secured.watch==2 and ss.ScavengerCash==1234)
	check('timeout freezes round once without inaccessible drops',S.Phase=='Results' and S.Deadline==0 and ends==1 and #map.Drops:GetChildren()==0)
	school.Character.Humanoid.Died:Fire();school.CharacterRemoving:Fire(school.Character);S.EndRound()
	check('late death and round callbacks cannot eliminate timeout victim twice',school:GetAttribute('Deaths')==1 and ends==1 and ss.ScavengerCash==1234)
	local early,dead,late=fixture(3)
	setBag(S.States[early],{copper=1});assert(S.StartExtract(early,atExit(early)));advance(C.ExtractSeconds+.2)
	local receipt=S.States[early].Results
	check('extraction validated before deadline pays exactly once',S.States[early].Status=='Extracted' and receipt.CashEarned==900 and S.States[early].ScavengerCash==900)
	setBag(S.States[dead],{watch=1});dead.Character.Humanoid.Health=0
	advance(S.Deadline-now-2);setBag(S.States[late],{gem=1});assert(S.StartExtract(late,atExit(late)))
	local lateCharacter=late.Character
	check('countdown can start before deadline without securing loot',S.States[late].ExtractUntil>S.Deadline and S.States[late].Status=='Active')
	expire()
	check('unfinished extraction is interrupted by timeout',S.States[late].Status=='Eliminated' and not S.States[late].ExtractToken and not S.States[late].ExtractUntil and lateCharacter.Humanoid.Health==0 and S.States[late].ScavengerCash==0)
	check('previous extraction stays safe with original legitimate rewards',early.Character.Humanoid.Health>0 and S.States[early].Status=='Extracted' and early:GetAttribute('Deaths')==0 and S.States[early].Results==receipt and S.States[early].ScavengerCash==900)
	check('earlier death is not counted again and its drop is cleaned',dead:GetAttribute('Deaths')==1 and S.States[dead].TutorialOutcome=='death' and #map.Drops:GetChildren()==0)
	check('late completion after Results cannot pay or revive',not S.Secure(late,'extract') and not S.Secure(late,'timer') and S.States[late].ScavengerCash==0)
	-- Stall the scheduler while retaining an elapsed extraction token, then call
	-- the actual completion entrypoint before the manager has processed timeout.
	for _,offset in ipairs({0,.5}) do
		local delayed=fixture(1);local st=S.States[delayed];setBag(st,{gem=1})
		assert(S.StartExtract(delayed,atExit(delayed)));queue={};now=S.Deadline+offset
		check('completion rejects elapsed callback at deadline plus '..offset,not S.Secure(delayed,'extract') and st.Status=='Active' and st.ScavengerCash==0 and st.Unsecured.gem==1 and st.Results==nil)
		S.EndRound();advance(.1)
		check('manager eliminates delayed completion once at plus '..offset,st.Status=='Eliminated' and delayed:GetAttribute('Deaths')==1 and st.ScavengerCash==0 and not st.ExtractToken)
	end
	local justInTime=fixture(1);local st=S.States[justInTime];setBag(st,{copper=1})
	assert(S.StartExtract(justInTime,atExit(justInTime)));queue={};now=S.Deadline-.001
	check('completion strictly before deadline succeeds despite delayed polling',S.Secure(justInTime,'extract') and st.Status=='Extracted' and st.ScavengerCash==900 and not S.Secure(justInTime,'extract'))
	local leaving,remaining=fixture(2);setBag(S.States[leaving],{gem=1});assert(S.StartExtract(leaving,atExit(leaving)))
	S.BotDefeated(leaving,{Health=0},"Regular")
	local leftState=S.States[leaving];Players.PlayerRemoving:Fire(leaving);leaving.Parent=nil;expire()
	check('disconnect cancels extraction without rewards or duplicate death',S.States[leaving]==nil and leftState.Status=='Left' and leftState.ScavengerCash==0 and not leftState.ExtractToken and leaving:GetAttribute('Deaths')==0)
	check('disconnect settles combat once and forfeits cash',leftState.LifetimeXP==5 and leftState.XPResult.Experience.Cash==0)
	check('remaining participant still times out after disconnect',S.States[remaining].Status=='Eliminated' and remaining:GetAttribute('Deaths')==1)
	local fighter,target=fixture(2)
	net.Action.OnServerEvent:Fire(fighter,"AwardXP",{LifetimeXP=999999,CashEarned=999999,Player=50})
	local attack=S.States[fighter]
	check("client cannot submit earnings, eliminations or XP",attack.LifetimeXP==0 and attack.MatchXP.Player==0)
	local victim=target.Character.Humanoid
	victim.Health=0
	SSS.Blaster.Events.Eliminated:Fire(fighter,victim,100)
	SSS.Blaster.Events.Eliminated:Fire(fighter,victim,100)
	SSS.Blaster.Events.Eliminated:Fire(fighter,fighter.Character.Humanoid,100)
	setBag(attack,{gem=2})
	expire()
	check("PvP event after death credits one defeat through timeout",attack.LifetimeXP==50
		and snapshot(fighter).Progression.LifetimeXP==50 and snapshot(fighter).Results.Experience.Player==50)
	local winner=fixture(1)
	local winning=S.States[winner]
	winning.ScavengerCash=500000
	setBag(winning,{gem=2})
	assert(L.AddPurchased(winning,'bandage',1,C.CarryLimit))
	assert(S.StartExtract(winner,atExit(winner)))
	advance(C.ExtractSeconds+.2)
	local paid=2*C.Items.gem.Value
	check('only extracted loot cash yields XP once, excluding balance and purchased supplies',
		winning.Results.CashEarned==paid and winning.Results.Experience.Cash==math.floor(paid/1000)
		and not S.Secure(winner,'extract') and winning.LifetimeXP==math.floor(paid/1000))
	local capped=fixture(1)
	S.States[capped].ScavengerCash=C.Economy.MaxCash
	setBag(S.States[capped],{gem=2})
	assert(S.StartExtract(capped,atExit(capped)))
	advance(C.ExtractSeconds+.2)
	check('unpaid stash overflow awards zero XP',S.States[capped].Results.StashValue==paid and S.States[capped].LifetimeXP==0)
	local canceled=fixture(1);setBag(S.States[canceled],{gem=1});assert(S.StartExtract(canceled,atExit(canceled)))
	S.EndRound();advance(C.ExtractSeconds+.2)
	check('early round end cancels pending extraction without reward',S.States[canceled].ScavengerCash==0 and not S.States[canceled].ExtractToken and S.States[canceled].Status~='Extracted')
	local warned=fixture(1,600);advance(S.Deadline-now-59.7)
	check('server sends approaching gas warning before deadline',S.Phase=='Active' and hasMessage(warned,'TOXIC GAS APPROACHING') and S.States[warned].Status=='Active')
	advance(1);local warningCount=0
	for _,message in ipairs(messages[warned])do if message:find('TOXIC GAS APPROACHING',1,true) then warningCount+=1 end end
	check('approaching gas warning is sent once per round',warningCount==1)
	expire();advance(5.5)
	check('timeout respawns at safety and progresses through Results',S.Phase=='Intermission' and warned.Character.Humanoid.Health>0 and #map.Drops:GetChildren()==0)
	queue={};methods.FireClient=fireClient
	C.RoundSeconds,C.ResultsSeconds,C.IntermissionSeconds=table.unpack(timings)
end
