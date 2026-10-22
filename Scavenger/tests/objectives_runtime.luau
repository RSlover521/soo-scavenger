-- Deterministic server-only policy tests; Service integration uses the same
-- exported module and authoritative gameplay hooks.
do
	local config=moduleValues.ObjectiveConfig or loadSource('ObjectiveConfig.luau')
	moduleValues.ObjectiveConfig=config
	local O=moduleValues.Objectives or loadSource('Objectives.luau',{script={Parent={ObjectiveConfig={Name='ObjectiveConfig'}}}})
	local function state(raw)
		local s={ScavengerCash=1234};O.Init(s,raw);O.Deploy(s,9001);return s
	end
	local function entry(s,id)
		for _,v in ipairs(O.Snapshot(s)) do if v.Id==id then return v end end
	end
	local s=state()
	check('objectives begin as three distinct zero-progress milestones',#O.Snapshot(s)==3 and entry(s,'SearchThree').Progress==0 and entry(s,'CollectThree').Progress==0 and not entry(s,'ExtractLoot').Completed)
	local noRound={ScavengerCash=0};O.Init(noRound)
	O.Open(noRound,'C01','Chest');O.Collect(noRound,'item:1','Chest');O.Secure(noRound,'extract',1)
	check('objectives cannot progress before server deployment',next(noRound.Objectives)==nil and entry(noRound,'SearchThree').Progress==0)
	for _=1,10 do O.Open(s,'C01','Chest') end
	O.Open(s,'drop:1','PlayerDrop');O.Open(s,'boss:1','Boss');O.Open(s,{},'Chest');O.Open(s,'','Chest')
	check('search counts each normal chest once and excludes drops boss and invalid identifiers',entry(s,'SearchThree').Progress==1 and not s.Objectives.SearchThree)
	O.Open(s,'C02','Chest');local cash,earned=O.Open(s,'C03','Chest')
	check('third distinct chest earns recognition once without creating Cash',cash==0 and #earned==1 and earned[1]=='SearchThree' and s.Objectives.SearchThree and s.ScavengerCash==1234)
	local again,duplicate=O.Open(s,'C03','Chest')
	check('completed objective never grants duplicate rewards',again==0 and #duplicate==0)
	for _=1,10 do O.Collect(s,'item:1','Chest') end
	O.Collect(s,'item:2','PlayerDrop');O.Collect(s,'item:2','Boss');O.Collect(s,nil,'Chest')
	check('collect counts distinct server item IDs and cannot farm reloot bags',entry(s,'CollectThree').Progress==1 and not s.Objectives.CollectThree)
	O.Collect(s,'item:2','Chest');O.Collect(s,'item:3','Chest')
	check('three actual chest item collections earn milestone without extra loot',s.Objectives.CollectThree and s.Unsecured==nil and s.ScavengerCash==1234)
	for _,reason in ipairs({'timer','death','disconnect','extract_claim'}) do O.Secure(s,reason,1) end
	for _,count in ipairs({0,-1,1.5,0/0,math.huge,C.CarryLimit+1}) do O.Secure(s,'extract',count) end
	O.Secure(s,'extract','1')
	check('empty extraction timer death and forged count cannot earn extraction milestone',not s.Objectives.ExtractLoot)
	O.Secure(s,'extract',1)
	check('successful extraction with real scavenged loot earns one-time milestone',s.Objectives.ExtractLoot and entry(s,'ExtractLoot').Progress==1 and s.ScavengerCash==1234)
	local saved=O.Clean(s.Objectives);local returned=state(saved)
	O.Open(returned,'C01','Chest');O.Collect(returned,'item:1','Chest');O.Secure(returned,'extract',1)
	check('reconnect restores completed milestones without another payout',returned.Objectives.SearchThree and returned.Objectives.CollectThree and returned.Objectives.ExtractLoot and returned.ScavengerCash==1234)
	local clean=O.Clean({SearchThree=true,CollectThree=1,ExtractLoot='true',Fake=true})
	check('objective persistence accepts only known exact true completion flags',clean.SearchThree and clean.CollectThree==nil and clean.ExtractLoot==nil and clean.Fake==nil and next(O.Clean('bad'))==nil)
	clean.SearchThree=nil
	check('clean persisted objective map is detached from live state',s.Objectives.SearchThree)
	local reset=state();O.Open(reset,'C01','Chest');O.Collect(reset,'item:1','Chest');O.Deploy(reset,9002)
	check('new round resets partial counters while earned milestones survive',entry(reset,'SearchThree').Progress==0 and entry(reset,'CollectThree').Progress==0)
	O.Deploy(s,9002)
	check('earned objectives survive failed and subsequent rounds',entry(s,'SearchThree').Completed and entry(s,'SearchThree').Progress==3 and entry(s,'CollectThree').Completed)
	local view=O.Snapshot(s);view[1].Completed=false;view[1].Progress=0
	check('objective UI snapshots cannot mutate authoritative completion',entry(s,'SearchThree').Completed and entry(s,'SearchThree').Progress==3)
	-- Configured bonuses use the same Cash field and claim map, without a
	-- separate remote reward request or second persistence ledger.
	local definition=config.Definitions[1];local previous=definition.RewardCash;definition.RewardCash=750
	local paid=state();O.Open(paid,'C01','Chest');O.Open(paid,'C02','Chest')
	local delta,ids=O.Open(paid,'C03','Chest');local final=paid.ScavengerCash
	O.Open(paid,'C04','Chest')
	check('configured modest Cash commits with claim flag exactly once',delta==750 and #ids==1 and final==1984 and paid.ScavengerCash==final and paid.Objectives.SearchThree)
	local full=state();full.ScavengerCash=C.Economy.MaxCash
	O.Open(full,'C01','Chest');O.Open(full,'C02','Chest');local blocked=O.Open(full,'C03','Chest')
	check('bonus overflow neither truncates Cash nor consumes one-time reward',blocked==0 and full.ScavengerCash==C.Economy.MaxCash and not full.Objectives.SearchThree)
	full.ScavengerCash=0;local retry=O.Open(full,'C03','Chest')
	check('valid action retries a pending bonus after Cash space becomes available',retry==750 and full.ScavengerCash==750 and full.Objectives.SearchThree)
	local resumed=state(O.Clean(paid.Objectives));resumed.ScavengerCash=final
	O.Open(resumed,'C01','Chest');O.Open(resumed,'C02','Chest');local replay=O.Open(resumed,'C03','Chest')
	check('persisted configured reward claim prevents reconnect farming',replay==0 and resumed.ScavengerCash==final)
	definition.RewardCash=751
	local valid=pcall(loadSource,'Objectives.luau',{script={Parent={ObjectiveConfig={Name='ObjectiveConfig'}}}})
	definition.RewardCash=previous
	check('objective reward configuration rejects values beyond modest cap',not valid)
end
