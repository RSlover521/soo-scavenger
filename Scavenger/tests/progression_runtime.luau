do
	local xp = moduleValues.Progression
	local boundaries = {
		{0,1,"Rookie I"}, {100,2,"Rookie II"}, {500,6,"Scout I"},
		{3000,11,"Specialist I"}, {18000,21,"Veteran I"}, {68000,31,"Elite I"},
		{168000,41,"Hero I"}, {668000,61,"Legend I"}, {1668000,81,"Godly I"},
		{3568000,100,"Godly XX"},
	}
	for _,row in ipairs(boundaries) do
		local r=xp.Resolve(row[1])
		check("XP threshold "..row[3], r.Name==row[3] and r.Level==row[2] and r.Current==0
			and r.Remaining==r.Required and (row[1]==0 or xp.Resolve(row[1]-1).Level==row[2]-1))
	end
	local total=0
	for level=1,100 do
		local rank=xp.Resolve(total)
		assert(rank.Level==level and rank.Threshold==total and rank.MaxLevel==(level==100))
		total+=rank.Required
		assert(xp.Resolve(total-1).Remaining==1)
	end
	local beyond=xp.Resolve(total+123456)
	check("100 levels include a distinct final requirement and uncapped lifetime XP",total==3668000
		and not xp.Resolve(total-1).Complete and xp.Resolve(total).Complete and beyond.Level==100
		and beyond.LifetimeXP==3791456 and beyond.Current==100000 and beyond.Remaining==0)
	local function begin(id, cash, initial)
		local state={LifetimeXP=initial or 0,Participated=7,Status="Extracted",
			Results={CashEarned=cash,Reason="extract",Round=7,ObjectiveCash=500000},ScavengerCash=9999999}
		xp.Begin(state,id)
		return state
	end
	local empty=begin("empty",0)
	check("no participation, objective or account balance XP",xp.Settle(empty,7) and empty.LifetimeXP==0)
	local s=begin("example",50999)
	local boss={Health=0}
	assert(xp.Defeat(s,boss,"Boss"))
	check("no duplicate, cross-category or living target credit",not xp.Defeat(s,boss,"Regular")
		and not xp.Defeat(s,boss,"Boss") and not xp.Defeat(s,{Health=1},"Player"))
	for _=1,5 do assert(xp.Defeat(s,{Health=0},"Regular")) end
	for _=1,2 do assert(xp.Defeat(s,{Health=0},"Player")) end
	assert(not xp.Settle(s,6) and xp.Settle(s,7))
	local reward=s.Results.Experience
	check("195 XP example with cash remainder and a single level-up",reward.Cash==50 and reward.Regular==25
		and reward.Boss==20 and reward.Player==100 and reward.Total==195 and reward.Notification=="LEVEL UP"
		and xp.Resolve(s.LifetimeXP).Current==95)
	assert(not xp.Settle(s,7) and not xp.Defeat(s,{Health=0},"Boss"))
	xp.Begin(s,"example")
	check("consumed match cannot settle twice",not xp.Settle(s,7) and s.LifetimeXP==195)
	local jump=begin("promotion",6750000)
	assert(xp.Settle(jump,7))
	local r=xp.Resolve(jump.LifetimeXP)
	check("single promotion summarizes multi-tier carry",jump.Results.Experience.Notification=="RANK PROMOTION"
		and r.Name=="Specialist III" and r.Level==13 and r.Current==750 and r.Remaining==750)
	local large=begin("uncapped",4000000000)
	check("large match reward can pass final completion",xp.Settle(large,7) and large.LifetimeXP==4000000)
	local final=begin("final",1000,3667999)
	check("completion notification never implies another level",xp.Settle(final,7)
		and final.Results.Experience.Notification=="MAX RANK COMPLETE")
	local failed=begin("failed",50000)
	failed.Status="Eliminated"
	xp.Defeat(failed,boss,"Boss")
	check("failed extraction keeps only combat XP",xp.Settle(failed,7) and failed.LifetimeXP==20 and failed.XPResult.Experience.Cash==0)
end
