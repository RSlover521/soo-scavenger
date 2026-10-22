-- Real Service hooks plus existing deterministic Roblox API doubles.
do
	queue={}
	for _,old in ipairs(Players:GetPlayers()) do old.Parent=nil end
	Players.PlayerAdded=signal();Players.PlayerRemoving=signal()
	net.Action.OnServerEvent=signal();RS.FirstPersonEvent.OnServerEvent=signal();RS.TDM.LeaveRoom.OnServerEvent=signal()
	SSS.Blaster.Events.Eliminated.Event=signal();SSS.Shop.RoundPhase.Event=signal()
	moduleValues.Profiles.Load=function()return {Secured={},ScavengerCash=0,OwnedWeapons={},SessionOnly=true}end
	moduleValues.Profiles.Save=function(pl,st,release)table.insert(saves,{p=pl,s=st,release=release});return true end
	S=loadSource('Service.luau',{script=modules.Service});moduleValues.Service=S;S.Init()
	local a,b=player(),player();Players.PlayerAdded:Fire(a);Players.PlayerAdded:Fire(b)
	assert(S.StartRound())
	local st=S.States[a]
	check('onboarding first round receives one private Find objective',snapshot(a).Tutorial.Stage=='Find' and not snapshot(a).Tutorial.Completed and snapshot(a).Extraction.Id==st.Extraction.Id)
	local cash=st.ScavengerCash
	net.Action.OnServerEvent:Fire(a,'Tutorial',{Stage='Complete',Completed=true,RewardCash=999999})
	advance(0.6);net.Action.OnServerEvent:Fire(a,'Tutorial','Complete')
	advance(0.6);net.Action.OnServerEvent:Fire(a,'Claim','ExtractLoot')
	check('remote forged tutorial stages and reward claims cannot change progress or Cash',st.Tutorial.Stage=='Find' and st.ScavengerCash==cash and next(st.Objectives)==nil)
	local chest=map.Containers.C01;a.Character:PivotTo(cf(chest.Base.Position));assert(S.Loot(a,chest))
	local loot=snapshot(a).Container
	check('validated chest open teaches selection without awarding loot',snapshot(a).Tutorial.Stage=='Collect' and L.Count(st.Unsecured)==0)
	S.CloseLoot(a);assert(S.Loot(a,chest))
	check('reopening same chest does not farm optional search objective',snapshot(a).Objectives[1].Progress==1)
	check('stale item cannot teach collection',not S.TakeItem(a,loot.Id,'made-up') and st.Tutorial.Stage=='Collect')
	local first=loot.Items[1];assert(S.TakeItem(a,loot.Id,first.InstanceId))
	check('real pickup updates risk objective and exact collected value',snapshot(a).Tutorial.Stage=='Extract' and snapshot(a).Tutorial.LastItemValue==first.Value and snapshot(a).UnsecuredValue==first.Value)
	check('duplicate pickup cannot advance optional collection',not S.TakeItem(a,loot.Id,first.InstanceId) and snapshot(a).Objectives[2].Progress==1)
	for _,id in ipairs({'C02','C03'}) do
		local c=map.Containers:FindFirstChild(id);a.Character:PivotTo(cf(c.Base.Position));assert(S.Loot(a,c))
		local v=snapshot(a).Container;assert(S.TakeItem(a,v.Id,v.Items[1].InstanceId))
	end
	check('real distinct search and pickup hooks complete optional milestones once without inflation',st.Objectives.SearchThree and st.Objectives.CollectThree and st.ScavengerCash==cash)
	local value=L.InventoryValue(st);local count=L.Count(st.Unsecured);local own=st.Extraction
	a.Character:PivotTo(own.Zone.Pad.CFrame);assert(S.StartExtract(a,own.Zone));advance(C.ExtractSeconds+0.2)
	local results=snapshot(a).Results
	check('assigned extraction completes tutorial and optional loot extraction',st.Status=='Extracted' and st.Tutorial.Completed and st.Objectives.ExtractLoot)
	check('results match exact ledger Cash payout with no duplicate grant',results.LootValue==value and results.CashEarned==value and results.LootCount==count and results.ItemsRetained==0 and results.ObjectiveCash==0 and st.ScavengerCash==cash+value)
	check('replaying extraction cannot duplicate payout or results',not S.Secure(a,'extract') and st.ScavengerCash==cash+value and snapshot(a).Results.Id==results.Id)
	check('results do not expose opponent extraction or spawn assignment',snapshot(a).Extraction==false and results.Extraction==nil and results.Spawn==nil and snapshot(a).Tutorial.Position==nil)
	S.EndRound();assert(S.StartRound())
	check('returning completed player keeps concise completion state next round',snapshot(a).Tutorial.Completed and snapshot(a).Results==false)
	advance(0.6);net.Action.OnServerEvent:Fire(a,'Tutorial','Replay')
	check('replay starts fresh guidance while preserving earned completion',snapshot(a).Tutorial.Stage=='Find' and snapshot(a).Tutorial.Reviewing and st.Tutorial.Completed)
	local reviewSaves=#saves
	for _=1,5 do advance(0.6);net.Action.OnServerEvent:Fire(a,'Tutorial','Replay') end
	check('transient replay requests do not enqueue persistent profile writes',#saves==reviewSaves)
	advance(0.6);net.Action.OnServerEvent:Fire(a,'Tutorial','Skip')
	check('skip review restores persisted completed guidance',snapshot(a).Tutorial.Completed and not snapshot(a).Tutorial.Reviewing)
	local bs=S.States[b];moduleValues.Tutorial.Init(bs,nil)
	advance(0.6);net.Action.OnServerEvent:Fire(b,'Tutorial','Skip')
	check('experienced player can skip without blocking normal participation',bs.Tutorial.Skipped and bs.Status=='Active')
	moduleValues.Tutorial.Init(bs,nil)
	b.Character.Humanoid.Health=0
	check('death before first chest preserves first objective and existing spectator behavior',bs.Tutorial.Stage=='Find' and bs.TutorialOutcome=='death' and bs.Status=='Eliminated' and b:GetAttribute('SOOSpectating'))
	S.EndRound();advance(0.1);assert(S.StartRound())
	moduleValues.Tutorial.Init(st,nil);a.Character:PivotTo(cf(map.Containers.C01.Base.Position));assert(S.Loot(a,map.Containers.C01))
	S.EndRound()
	check('round ending without pickup preserves learned Collect milestone',st.Tutorial.Stage=='Collect' and not st.Tutorial.Completed)
	assert(S.StartRound());local exit=st.Extraction
	a.Character:PivotTo(exit.Zone.Pad.CFrame);assert(S.StartExtract(a,exit.Zone));advance(C.ExtractSeconds+0.2)
	check('empty extraction gives zero confirmed reward and keeps tutorial resumable',not st.Tutorial.Completed and snapshot(a).Tutorial.Outcome=='extract_empty' and snapshot(a).Results.CashEarned==0 and snapshot(a).Results.LootCount==0)
	local late=player();Players.PlayerAdded:Fire(late)
	check('late join receives waiting guidance without an extraction assignment',S.States[late].Status=='Waiting' and snapshot(late).Extraction==false and snapshot(late).Tutorial.Stage=='Find')
	local before=#saves;Players.PlayerRemoving:Fire(late)
	check('disconnect releases tutorial in existing profile final save',S.States[late]==nil and #saves>before and saves[#saves].release and saves[#saves].s.Tutorial.Stage=='Find')
end
