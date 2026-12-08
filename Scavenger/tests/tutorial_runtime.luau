-- Real pure tutorial and profile modules; no Studio or live DataStore access.
do
	local T=loadSource('Tutorial.luau')
	local s={};T.Init(s,nil);T.Deploy(s)
	check('first deployment starts at finding a chest',T.Snapshot(s).Stage=='Find' and not T.Snapshot(s).Completed)
	check('opening a death drop cannot satisfy finding a chest',not T.Open(s,'PlayerDrop') and s.Tutorial.Stage=='Find')
	check('opening an eligible chest advances to selecting items',T.Open(s,'Chest') and s.Tutorial.Stage=='Collect')
	local opened=T.Persist(s);T.Deploy(s)
	check('opening without collecting persists the collect stage across rounds',opened.Stage=='Collect' and T.Snapshot(s).Stage=='Collect')
	check('invalid pickup cannot advance the tutorial',not T.Collect(s,nil,900) and s.Tutorial.Stage=='Collect')
	check('successful normal pickup records actual item value and extraction stage',T.Collect(s,'copper',900) and T.Snapshot(s).LastItemId=='copper' and T.Snapshot(s).LastItemValue==900 and s.Tutorial.Stage=='Extract')
	T.Failure(s,'death');local resumed={};T.Init(resumed,T.Persist(s));T.Deploy(resumed)
	check('death preserves learned milestones for a later round and session',s.Tutorial.Stage=='Extract' and T.Snapshot(s).Outcome=='death' and T.Snapshot(resumed).Stage=='Extract' and T.Snapshot(resumed).Outcome==nil)
	T.Failure(resumed,'timeout');T.Failure(resumed,'disconnect')
	check('timeout and disconnect never complete an unfinished tutorial',not resumed.Tutorial.Completed and resumed.Tutorial.Stage=='Extract' and T.Snapshot(resumed).Outcome=='disconnect')
	T.Secure(resumed,'extract',0)
	check('empty extraction explains outcome without completing tutorial',not resumed.Tutorial.Completed and T.Snapshot(resumed).Outcome=='extract_empty')
	T.Secure(resumed,'extract',1)
	check('server confirmed extraction with loot completes tutorial',resumed.Tutorial.Completed and resumed.Tutorial.Stage=='Complete' and not resumed.Tutorial.Skipped)
	local returning={};T.Init(returning,T.Persist(resumed));T.Deploy(returning)
	check('completed player is not forced to repeat tutorial',T.Snapshot(returning).Completed and not T.Open(returning,'Chest') and not T.Collect(returning,'gem',18000))
	T.Control(returning,'Replay');T.Open(returning,'Chest');T.Collect(returning,'watch',6200)
	check('replay exposes transient milestones without erasing completion',T.Snapshot(returning).Reviewing and T.Snapshot(returning).Stage=='Extract' and T.Persist(returning).Completed and T.Persist(returning).Stage=='Complete')
	T.Control(returning,'Skip')
	check('closing replay preserves original earned completion',not T.Snapshot(returning).Reviewing and T.Persist(returning).Completed and not T.Persist(returning).Skipped)
	local skipped={};T.Init(skipped,nil);T.Control(skipped,'Skip');local skippedReload={};T.Init(skippedReload,T.Persist(skipped))
	check('experienced player skip persists independently of extraction',T.Snapshot(skippedReload).Completed and T.Snapshot(skippedReload).Skipped)
	T.Control(skippedReload,'Replay');T.Collect(skippedReload,'copper',900);T.Secure(skippedReload,'extract',1)
	check('completing review does not replace durable skip status',T.Snapshot(skippedReload).Completed and T.Persist(skippedReload).Skipped)
	local untouched={};T.Init(untouched,nil)
	for _,command in ipairs({'Complete','Collect','Extract','Claim','Find'}) do T.Control(untouched,command) end
	T.Control(untouched,{Stage='Complete',Completed=true});T.Control(untouched,nil)
	check('client stage and reward claims cannot advance tutorial',T.Snapshot(untouched).Stage=='Find' and not T.Snapshot(untouched).Completed)
	T.Collect(untouched,'copper',900);T.Secure(untouched,'extract',0/0)
	check('nonfinite reward counts cannot complete tutorial',not untouched.Tutorial.Completed)
	local cleaned=T.Clean({Stage='Invented',Completed='yes',Skipped=1,Other=true})
	check('corrupt tutorial fields sanitize to a safe resumable stage',cleaned.Stage=='Find' and not cleaned.Completed and not cleaned.Skipped and cleaned.Other==nil)
	local independent=T.Snapshot(untouched);independent.Stage='Complete'
	check('snapshot mutations cannot alter server milestones',untouched.Tutorial.Stage=='Extract')
	local direct={};T.Init(direct,nil);T.Secure(direct,'extract',1)
	check('real extraction can complete tutorial without trapping missed UI stages',direct.Tutorial.Completed)

	-- A private UpdateAsync double checks the SAME lease/profile transaction used
	-- by cash and inventory, including old fields and replay persistence.
	local objectiveDefinitions=loadSource('ObjectiveConfig.luau')
	local O=loadSource('Objectives.luau',{script={Parent={ObjectiveConfig={Name='ObjectiveConfig'}}},
		require=function(module)return module.Name=='ObjectiveConfig' and objectiveDefinitions or C end})
	local records={};local token=0
	local store={UpdateAsync=function(_,key,transform)
		local result=transform(records[key]);if result~=nil then records[key]=result end;return result
	end}
	local profileGame={JobId='tutorial-test',ReplicatedStorage={Scavenger={Config={Name='Config'}}}}
	local services={DataStoreService={GetDataStore=function()return store end},RunService={IsStudio=function()return false end},
		HttpService={GenerateGUID=function()token+=1;return tostring(token)end}}
	function profileGame:GetService(name)return services[name] end
	local dependencies={Config=C,Tutorial=T,Objectives=O,Missions=moduleValues.Missions,Equipment=moduleValues.Equipment}
	local profileScript={Parent={Tutorial={Name='Tutorial'},Objectives={Name='Objectives'},Missions={Name='Missions'},Equipment={Name='Equipment'}}}
	local Profiles=loadSource('Profiles.luau',{game=profileGame,script=profileScript,require=function(module)return dependencies[module.Name] end})
	local pl={UserId=72001,SetAttribute=function()end}
	records[tostring(pl.UserId)]={Coins=432,OtherProgress={Level=7},Tutorial={Stage='Collect'},Objectives={SearchThree=true}}
	local loaded=Profiles.Load(pl)
	check('legacy profile migrates tutorial and objective fields in existing lease',loaded.Tutorial.Stage=='Collect' and not loaded.Tutorial.Completed and loaded.Objectives.SearchThree and loaded.LeaseToken and loaded.Coins==432 and loaded.OtherProgress.Level==7)
	local state={Secured={},ScavengerCash=900,OwnedWeapons={},LeaseToken=loaded.LeaseToken,Objectives={SearchThree=true}}
	T.Init(state,loaded.Tutorial);T.Collect(state,'copper',900)
	check('milestone save shares cash transaction and retains unrelated profile data',Profiles.Save(pl,state,false) and records[tostring(pl.UserId)].Tutorial.Stage=='Extract' and records[tostring(pl.UserId)].ScavengerCash==900 and records[tostring(pl.UserId)].OtherProgress.Level==7)
	T.Secure(state,'extract',1);T.Control(state,'Replay');T.Open(state,'Chest')
	check('saving mid replay persists earned completion and objective claims only',Profiles.Save(pl,state,true) and records[tostring(pl.UserId)].Tutorial.Stage=='Complete' and records[tostring(pl.UserId)].Tutorial.Completed and records[tostring(pl.UserId)].Objectives.SearchThree and records[tostring(pl.UserId)].TutorialReview==nil)
	local reconnect=Profiles.Load(pl)
	check('reconnect restores tutorial completion using a fresh lease',reconnect.Tutorial.Completed and reconnect.LeaseToken~=loaded.LeaseToken)
	state.Released=nil;state.Tutorial={Stage='Find'}
	local staleResult;task.spawn(function()staleResult=Profiles.Save(pl,state,true)end);advance(7)
	check('stale profile cannot overwrite newer tutorial or objective progress',staleResult==false and records[tostring(pl.UserId)].Tutorial.Completed and records[tostring(pl.UserId)].Objectives.SearchThree)
end
