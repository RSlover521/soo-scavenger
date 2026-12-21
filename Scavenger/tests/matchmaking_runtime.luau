do
	local Q = assert(loadstring(Sources["MatchQueue.luau"]))()
	local c = table.clone(assert(loadstring(Sources["MatchConfig.luau"]))())
	c.Match = 42
	local function join(user)
		return {user=user, join=user}
	end
	local board = Q.step(nil,c,0,{a=join(1)},"A")
	for t=10,90,10 do board=Q.step(board,c,t,{a={}},"A") end
	local status = Q.status(board,c,90,board.waiting[1],1)
	check("solo waits past 90 seconds without starting or losing the ticket",
		status.State=="Searching" and status.LongWait and status.Elapsed==90 and not board.timers[1])
	board=Q.step(board,c,91,{b=join(2),duplicate=join(1)},"B")
	check("two lobbies share one countdown and duplicate users cannot enter",#board.waiting==2 and board.timers[1]==106)
	board=Q.step(board,c,92,{b=false},"B")
	check("cancel resets the countdown",#board.timers==0 and not Q.find(board,"b"))
	board=Q.step(board,c,93,{new=join(2)},"B")
	board=Q.step(board,c,96,{b=false,a={}},"A")
	check("stale cancellation cannot remove a newer ticket",board.timers[1]==108 and Q.find(board,"new"))
	board=Q.step(board,c,105,{a={}},"A")
	check("crashed lobby heartbeat expires before finalize",#board.waiting==1 and #board.timers==0)
	board=Q.step(board,c,106,{b=join(2)},"B")
	board=Q.step(board,c,114,{a={},b={},c=join(3),d=join(4),e=join(5),f=join(6),g=join(7)},"A")
	check("additional arrivals fill first five and next pair gets independent deadline",
		board.timers[1]==121 and board.timers[2]==129 and #board.matches==0)
	board=Q.step(board,c,121,{h=join(8)},"winner")
	board=Q.step(board,c,121,{},"loser")
	local m=board.matches[1]
	check("serialized claims finalize oldest five only once",#board.matches==1 and m.id=="winner"
		and #m.roster==5 and m.roster[5].u==5 and board.waiting[1].u==6)
	check("only a valid claim can publish a reservation",not Q.publish(board,c,122,"loser","code","private")
		and Q.publish(board,c,122,"winner","code","private")~=nil and not Q.publish(board,c,123,"winner","again","other"))
	local function valid(user)
		return Q.validate(board,c,124,"winner","private",user)
	end
	check("destination checks player, match, server and expiry",valid(1)==m and not valid(9)
		and not Q.validate(board,c,124,"fake","private",1) and not Q.validate(board,c,124,"winner","wrong",1)
		and not Q.validate(board,c,212,"winner","private",1))
	local original=m.roster
	m.roster={{u=1}}
	assert(not valid(1))
	m.roster={{u=1},{u=1}}
	assert(not valid(1))
	m.roster={{u=1},{u=2},{u=3},{u=4},{u=5},{u=6}}
	assert(not valid(1))
	m.roster=original
	m.version="other"
	check("destination rejects invalid counts, duplicates and other rulesets",not valid(1))
	m.version=c.Version
	board=Q.step(board,c,124,{a=false},"failure")
	check("failed transfer invalidates the unstarted manifest",not valid(2) and not Q.find(board,"b"))
	board=Q.step(board,c,125,{f={},g={},h={}},"B")
	board=Q.step(board,c,129,{},"abandoned")
	board=Q.step(board,c,150,{},"C")
	check("crashed allocator cannot publish late",#board.matches==0 and not Q.publish(board,c,151,"abandoned","late","late"))
end
