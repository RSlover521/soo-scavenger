-- Two independently loaded lobby modules, one backing store and a fresh destination.
do
	local cfg = assert(loadstring(Sources["MatchConfig.luau"]))()
	assert(cfg.Match > 0 and cfg.Lobby > 0 and cfg.Match ~= cfg.Lobby)
	local queue = assert(loadstring(Sources["MatchQueue.luau"]))()
	local time, serial, board, calls, reservations = 0, 0, nil, {}, 0
	local store = {}
	function store:GetHashMap() return self end
	function store:GetAsync() return board end
	function store:UpdateAsync(_, transform)
		local result = transform(board)
		if result then board = result end
		return result
	end
	local function resume(thread, ...)
		local ok, err = coroutine.resume(thread, ...)
		assert(ok, err)
	end
	local function server(place, private, studio)
		local players = {PlayerRemoving=signal()}
		local ts = {TeleportInitFailed=signal()}
		function ts:ReserveServerAsync(id)
			assert(id == cfg.Match)
			reservations += 1
			return "server-secret", "instance"
		end
		function ts:TeleportAsync(id, list, opts)
			if self.throw then error("test transport error") end
			for _, p in ipairs(list) do
				calls[p.UserId] = {target=id, options=opts}
				if id == cfg.Lobby then
					assert(p.released)
					p.Parent = nil
				end
			end
		end
		local services = {Players=players, TeleportService=ts, MemoryStoreService=store,
			RunService={IsStudio=function() return studio==true end},
			HttpService={GenerateGUID=function() serial+=1 return tostring(serial) end}}
		if studio then services.MemoryStoreService=nil end
		local api = {States={}, Send=function() end}
		function players:GetPlayers()
			local list={}
			for p in pairs(api.States) do
				if p.Parent==self then table.insert(list,p) end
			end
			return list
		end
		local jobs = {}
		local executor = {wait=coroutine.yield, spawn=function(fn,...)
			local thread=coroutine.create(fn)
			table.insert(jobs,thread)
			resume(thread,...)
		end}
		local env = {
			game={GetService=function(_,k) return services[k] end,PlaceId=place,GameId=TestUniverse,
				PrivateServerId=private or "",PrivateServerOwnerId=0},
			task=executor, workspace={GetServerTimeNow=function() return time end},
			Enum={PlayerPresence={Connected=1}},script={Parent={MatchConfig=cfg,MatchQueue=queue}},
			require=function(mod) return mod end,
			Instance={new=function() return {
				SetTeleportData=function(self,v) self.data=v end,
				GetTeleportData=function(self) return self.data end,
			} end},
		}
		local fn=assert(loadstring(Sources["Matchmaking.luau"]))
		setfenv(fn,setmetatable(env,{__index=getfenv()}))
		local mm=fn()
		mm.Init(api,function(p) p.released=true return true end)
		local function player(id, payload)
			local p={Parent=players,UserId=id,Presence=1,Character={
				FindFirstChildOfClass=function() return {Health=100} end,FindFirstChild=function() return true end},
				GetJoinData=function() return {SourcePlaceId=cfg.Lobby,SourceGameId=TestUniverse,TeleportData=payload} end}
			api.States[p]={}
			return p,api.States[p]
		end
		return mm,player,function() resume(jobs[1]) end,ts,jobs
	end
	do
		local preview,join,_,_,jobs=server(0,nil,true)
		local user,state=join(9)
		check("local Studio Lobby admits player without MemoryStore",preview.Admit(user)
			and preview.Initial(user).State=="Idle" and #jobs==0)
		preview.Request(user,true)
		check("Studio Play explains published matchmaking without reserving a server",
			state.Matchmaking.State=="Idle" and state.Matchmaking.Message:find("published") and reservations==0)
	end
	local a,joinA,pollA,tsA,jobs=server(cfg.Lobby)
	local b,joinB,pollB,tsB=server(cfg.Lobby)
	local p,s=joinA(10)
	local q,t=joinB(11)
	a.Request(p,true)
	a.Request(p,true)
	pollA()
	assert(s.Matchmaking.State=="Searching")
	b.Request(q,true)
	pollB()
	pollA()
	check("two independent lobby modules observe one 15-second countdown",
		s.Matchmaking.Seconds==15 and t.Matchmaking.Seconds==15 and #board.waiting==2)
	for i=1,15 do time=i pollA() pollB() end
	pollA()
	local first,second=calls[10].options,calls[11].options
	check("both origins target the same reservation without exposing its access code in teleport data",
		reservations==1 and first.ReservedServerAccessCode=="server-secret"
		and second.ReservedServerAccessCode==first.ReservedServerAccessCode
		and first.data.MatchId==second.data.MatchId and not first.data.code)
	local match,arrive=server(cfg.Match,"instance")
	local x=arrive(10,first.data)
	local y=arrive(11,second.data)
	check("only the reserved roster can enter",not match.Admit(arrive(12,first.data)) and match.Admit(x) and match.Admit(y))
	assert(match.Await())
	check("XP settlement uses sealed reservation identifier",match.MatchId()==first.data.MatchId)
	check("destination seals once, requires full attendance and blocks replay",
		match.Ready(2) and not match.Ready(1) and not match.Ready(3) and not match.Admit(x) and #board.matches==0)
	-- A successful request with no departure must eventually recover.
	time=52
	resume(jobs[2])
	check("transfer watchdog clears Teleporting",s.Matchmaking.State=="Idle" and not s.Queued)
	tsB.TeleportInitFailed:Fire(q,nil,nil,cfg.Match,second)
	check("late transfer failure restores Play",t.Matchmaking.State=="Idle" and not t.Queued)
	a.Request(p,true) b.Request(q,true)
	pollA() pollB()
	tsA.throw=true
	for i=53,67 do time=i pollA() pollB() end
	pollA()
	check("a thrown teleport call recovers and invalidates transfer",not s.Queued and s.Matchmaking.State=="Idle")
	match.Finish("Match complete.")
	check("return releases profiles before lobby transfers",x.released and y.released
		and calls[10].target==cfg.Lobby and calls[11].target==cfg.Lobby)
	for _, scenario in ipairs({{3,3},{4,4},{5,4},{5,5}}) do
		local size,count=table.unpack(scenario)
		board,calls,time=nil,{},0
		local lobby,join,poll=server(cfg.Lobby)
		for id=1,size do lobby.Request(join(id),true) end
		for tick=0,16 do time=tick poll() end
		local destination,enter=server(cfg.Match,"instance")
		local public,direct=server(cfg.Match,"")
		check("public Match rejects even a roster member",not public.Admit(direct(1,calls[1].options.data)))
		local outsider=enter(1,calls[1].options.data)
		function outsider:GetJoinData() return {SourceGameId=8,SourcePlaceId=cfg.Lobby,TeleportData=calls[1].options.data} end
		assert(not destination.Admit(outsider))
		outsider.Parent=nil
		for id=1,count do assert(destination.Admit(enter(id,calls[id].options.data))) end
		local started
		local waiting=coroutine.create(function() started=destination.Await() end)
		resume(waiting)
		if count<size then
			assert(started==nil)
			time+=61
			resume(waiting)
			check("four of five time out without settlement",started==false and not destination.MatchId())
		else
			check("full roster seals once for "..size,started and destination.Ready(size) and #board.matches==0)
		end
		destination.Finish("Return")
		assert(#board.matches==0 and not destination.Ready(count))
		for id=1,count do assert(calls[id].target==cfg.Lobby) end
		check("all arrivals returned and manifest retired for "..count.." of "..size,true)
	end
end
