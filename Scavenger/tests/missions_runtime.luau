-- Actual mission, Service and leased profile modules against deterministic APIs.
do
	local M=moduleValues.Missions;local MC=moduleValues.MissionConfig
	local s={ScavengerCash=0};M.Init(s,nil);M.Deploy(s,1)
	local function entry(id)return s.Missions.Entries[id] end
	local total=0;for _,def in ipairs(MC.Definitions) do total+=def.Reward end
	check('five one-time starter missions total exactly 7750 Cash',#MC.Definitions==5 and total==7750)
	for _,case in ipairs({{100,'Common'},{999,'Common'},{1000,'Uncommon'},{4999,'Uncommon'},{5000,'Rare'},{19999,'Rare'},{20000,'Epic'},{99999,'Epic'},{100000,'Mythic'},{1000000,'Mythic'}}) do
		check('mission amount tier boundary '..case[1],MC.Rarity(case[1])==case[2])
	end
	check('Fabled and out-of-range mission rewards remain unavailable',not pcall(MC.Rarity,1000001) and not pcall(MC.Rarity,99))
	check('claims before completion reject without Cash',not M.Claim(s,'first_discovery') and s.ScavengerCash==0)
	check('invented and malformed mission claims reject',not M.Claim(s,'admin') and not M.Claim(s,{Reward=999999}))
	assert(M.Search(s,1,'C01','Chest'))
	check('first validated search advances concurrent missions and completes discovery',entry('first_discovery').Completed and entry('treasure_hunter').Progress==1)
	check('same chest event cannot count twice',not M.Search(s,1,'C01','Chest') and entry('treasure_hunter').Progress==1)
	check('death bags boss caches and stale rounds do not count as chest searches',not M.Search(s,1,'drop','PlayerDrop') and not M.Search(s,1,'boss','BossReward') and not M.Search(s,0,'C02','Chest'))
	M.Search(s,1,'C02','Chest');M.Search(s,1,'C03','Chest')
	check('three distinct validated searches complete treasure hunter',entry('treasure_hunter').Completed and entry('treasure_hunter').Progress==3)
	check('mission completion alone pays nothing',s.ScavengerCash==0 and not entry('first_discovery').Claimed)
	assert(M.Claim(s,'first_discovery'));for _=1,50 do M.Claim(s,'first_discovery') end
	check('rapid repeated claims credit configured reward exactly once',s.ScavengerCash==500 and entry('first_discovery').Claimed)
	check('failed cancelled timer and unconfirmed extractions do not count',not M.Extract(s,1,'failed',1,5000) and not M.Extract(s,1,'timer',1,5000) and entry('experienced_explorer').Progress==0)
	check('nonfinite or malformed extraction values are rejected',not M.Extract(s,1,'extract',1,math.huge) and not M.Extract(s,1,'extract',1,0/0) and not M.Extract(s,1,'extract',-1,5000))
	assert(M.Extract(s,1,'extract',1,2500))
	check('confirmed extraction with loot completes first payday',entry('first_payday').Completed)
	check('one small extraction does not meet value threshold',not entry('careful_scavenger').Completed)
	check('duplicate extraction event rejected',not M.Extract(s,1,'extract',1,9000) and entry('experienced_explorer').Progress==1)
	M.Deploy(s,2);M.Extract(s,2,'extract',1,2500)
	check('smaller extractions never accumulate toward single extraction threshold',not entry('careful_scavenger').Completed and entry('careful_scavenger').Progress==0)
	M.Deploy(s,3);M.Extract(s,3,'extract',0,0)
	check('three successful extractions including empty run complete explorer',entry('experienced_explorer').Completed and entry('experienced_explorer').Progress==3)
	M.Deploy(s,4);M.Extract(s,4,'extract',1,5000)
	check('exact 5000 server loot value completes careful scavenger',entry('careful_scavenger').Completed)
	s.ScavengerCash=C.Economy.MaxCash
	check('cash overflow retains eligible reward unclaimed',not M.Claim(s,'first_payday') and not entry('first_payday').Claimed)
	s.ScavengerCash=500
	for _,def in ipairs(MC.Definitions) do M.Claim(s,def.Id) end
	check('all five starter rewards pay exactly 7750 once',s.ScavengerCash==7750)
	local clean=M.Clean({Tracked='unknown',Entries={first_discovery={Progress=0/0,Claimed=true},treasure_hunter={Progress=99,Claimed=true}}})
	check('older and malformed mission records normalize safely',clean.Tracked=='first_discovery' and clean.Entries.first_discovery.Progress==0 and not clean.Entries.first_discovery.Claimed and clean.Entries.treasure_hunter.Progress==3)
	local future=M.Clean({Entries={future_event={Progress=4,Completed=true,Claimed=true}}})
	local futureState={ScavengerCash=0,Missions=future}
	check('unknown mission receipts survive registry changes without becoming claimable',future.Entries.future_event.Claimed and not M.Claim(futureState,'future_event') and #M.Snapshot(futureState).Entries==5)
	M.Preference(s,'treasure_hunter',true);local persisted=M.Clean(s.Missions);M.Init(s,persisted)
	check('mission progress claims and tracker preference restore without reset',entry('careful_scavenger').Completed and entry('first_discovery').Claimed and s.Missions.Hidden and s.Missions.Tracked=='treasure_hunter')
	-- Exercise actual profile UpdateAsync pairing, including commit-then-error.
	local me=player();local key=tostring(me.UserId);local profile=P.Load(me)
	local record={Secured={gem=1},ScavengerCash=100,OwnedWeapons={},LeaseToken=profile.LeaseToken,Tutorial={Stage='Collect'},Objectives={SearchThree=true}}
	M.Init(record,nil);M.Deploy(record,1);M.Search(record,1,'C01','Chest');M.Preference(record,'treasure_hunter',true)
	data[key].Unrelated={Keep=42}
	assert(M.Claim(record,'first_discovery'));assert(P.Save(me,record,true));local rejoin=P.Load(me)
	check('real leased profile reconnect restores reward and claim atomically',rejoin.ScavengerCash==600 and rejoin.Missions.Entries.first_discovery.Claimed and rejoin.Missions.Entries.treasure_hunter.Progress==1)
	check('mission serialization preserves tutorial inventory objective and unknown fields',rejoin.Tutorial.Stage=='Collect' and rejoin.Objectives.SearchThree and rejoin.Secured.gem==1 and data[key].Unrelated.Keep==42 and rejoin.Missions.Hidden)
	local resumed={Secured=rejoin.Secured,ScavengerCash=rejoin.ScavengerCash,OwnedWeapons={},LeaseToken=rejoin.LeaseToken};M.Init(resumed,rejoin.Missions)
	check('rejoined claimed mission cannot pay again',not M.Claim(resumed,'first_discovery') and resumed.ScavengerCash==600)
	local original=store.UpdateAsync;local ambiguities=0
	store.UpdateAsync=function(self,k,transform)
		local result=original(self,k,transform);ambiguities+=1;if ambiguities==1 then error('lost response after commit') end;return result
	end
	M.Deploy(resumed,2);M.Search(resumed,2,'C02','Chest');M.Search(resumed,2,'C03','Chest');assert(M.Claim(resumed,'treasure_hunter'))
	local saved;task.spawn(function()saved=P.Save(me,resumed,false)end);advance(7);store.UpdateAsync=original
	check('commit then lost response retries one snapshot without duplicate reward',saved and data[key].ScavengerCash==1350 and data[key].Missions.Entries.treasure_hunter.Claimed)
	-- Model a server crash after all writes fail: stored pair remains unclaimed.
	assert(P.Save(me,resumed,true));local beforeFailure=P.Load(me)
	local crashed={Secured=beforeFailure.Secured,ScavengerCash=beforeFailure.ScavengerCash,OwnedWeapons={},LeaseToken=beforeFailure.LeaseToken}
	M.Init(crashed,beforeFailure.Missions);M.Deploy(crashed,3);M.Extract(crashed,3,'extract',1,6000)
	assert(P.Save(me,crashed,false));assert(M.Claim(crashed,'first_payday'))
	fail=true;local failedWrite;task.spawn(function()failedWrite=P.Save(me,crashed,false)end);advance(7);fail=false
	check('failed writes cannot persist just cash or just a claim flag',failedWrite==false and data[key].ScavengerCash==1350 and not data[key].Missions.Entries.first_payday.Claimed)
	local expired=data[key].Lease;expired.Expires=now-1;local recovered=P.Load(me)
	local retry={Secured=recovered.Secured,ScavengerCash=recovered.ScavengerCash,OwnedWeapons={},LeaseToken=recovered.LeaseToken};M.Init(retry,recovered.Missions)
	assert(M.Claim(retry,'first_payday'));assert(P.Save(me,retry,true))
	check('reconnect after failed writes retries exactly one durable reward',data[key].ScavengerCash==2850 and data[key].Missions.Entries.first_payday.Claimed)
	-- Model a committed claim whose success responses are all lost, then crash.
	local joined=P.Load(me);local uncertain={Secured=joined.Secured,ScavengerCash=joined.ScavengerCash,OwnedWeapons={},LeaseToken=joined.LeaseToken};M.Init(uncertain,joined.Missions)
	assert(M.Claim(uncertain,'careful_scavenger'));store.UpdateAsync=function(self,k,transform)original(self,k,transform);error('every response lost')end
	local uncertainSave;task.spawn(function()uncertainSave=P.Save(me,uncertain,false)end);advance(7);store.UpdateAsync=original
	data[key].Lease.Expires=now-1;local afterCrash=P.Load(me);local after={ScavengerCash=afterCrash.ScavengerCash};M.Init(after,afterCrash.Missions)
	check('ambiguous committed claim reconnects paid and rejects duplicate payout',uncertainSave==false and after.ScavengerCash==4850 and not M.Claim(after,'careful_scavenger'))
	-- Fresh Service run: real chest hook, tutorial review, extraction and claims.
	queue={};for _,old in ipairs(Players:GetPlayers())do old.Parent=nil end
	Players.PlayerAdded=signal();Players.PlayerRemoving=signal();net.Action.OnServerEvent=signal()
	RS.FirstPersonEvent.OnServerEvent=signal();RS.TDM.LeaveRoom.OnServerEvent=signal();SSS.Blaster.Events.Eliminated.Event=signal();SSS.Shop.RoundPhase.Event=signal()
	moduleValues.Profiles.Load=function()return {Secured={},ScavengerCash=0,OwnedWeapons={},SessionOnly=true}end
	moduleValues.Profiles.Save=function()return true end
	S=loadSource('Service.luau',{script=modules.Service});moduleValues.Service=S;S.Init()
	local a,b=player(),player();Players.PlayerAdded:Fire(a);Players.PlayerAdded:Fire(b);assert(S.StartRound())
	local st=S.States[a];local chest=map.Containers.C01;a.Character:PivotTo(cf(chest.Base.Position));assert(S.Loot(a,chest))
	check('canonical chest hook advances tutorial and both missions once',st.Tutorial.Stage=='Collect' and st.Missions.Entries.first_discovery.Completed and st.Missions.Entries.treasure_hunter.Progress==1)
	net.Action.OnServerEvent:Fire(a,'Tutorial','Replay');S.Loot(a,chest)
	check('tutorial replay and chest reopen cannot farm mission progress',st.Missions.Entries.treasure_hunter.Progress==1 and st.ScavengerCash==0)
	local slowSaved=false;moduleValues.Profiles.Save=function()task.wait(.5);slowSaved=true;return true end
	local claimOk;task.spawn(function()claimOk=S.MissionAction(a,'Claim','first_discovery')end)
	S.Send(a)
	check('claim locks before save and hides unconfirmed claimed status',st.MissionClaimBusy and not snapshot(a).Missions.Entries[1].Claimed and not slowSaved)
	for _=1,25 do S.MissionAction(a,'Claim','first_discovery') end
	check('simultaneous claim requests cannot double credit',st.ScavengerCash==500 and st.MissionClaimBusy)
	advance(.6);S.Send(a)
	check('successful claim acknowledged after persistence and publishes Cash',claimOk and slowSaved and snapshot(a).Missions.Entries[1].Claimed and a:GetAttribute('ScavengerCash')==500)
	local amount=st.ScavengerCash;net.Action.OnServerEvent:Fire(a,'Mission','Claim','first_discovery',{Reward=999999})
	check('remote reward data ignored and duplicate ID cannot pay again',st.ScavengerCash==amount)
	moduleValues.Profiles.Save=function()return true end
	st.Unsecured={gem=1};st.BackpackItems=L.Instances(st.Unsecured);local value=L.Value(st.Unsecured)
	a.Character:PivotTo(st.Extraction.Zone.Pad.CFrame);assert(S.StartExtract(a,st.Extraction.Zone));advance(C.ExtractSeconds+.2)
	check('real successful extraction uses actual ledger value for missions',st.Missions.Entries.first_payday.Completed and st.Missions.Entries.careful_scavenger.Completed and st.Missions.Entries.experienced_explorer.Progress==1 and snapshot(a).Results.LootValue==value)
	S.Secure(a,'extract');check('repeated secure cannot duplicate mission extraction count',st.Missions.Entries.experienced_explorer.Progress==1)
	-- Uncertain saves freeze, never roll back a potentially committed pair.
	moduleValues.Profiles.Save=function()return false end
	local ok=S.MissionAction(a,'Claim','first_payday')
	check('failed claim save freezes session without acknowledging payout',not ok and st.SaveFailed and a.Kicked and st.Missions.Entries.first_payday.Claimed)
	check('failed session cannot retry another mission payout',not S.MissionAction(a,'Claim','careful_scavenger') and not st.Missions.Entries.careful_scavenger.Claimed)
	moduleValues.Profiles.Save=function()return true end;queue={}
end
