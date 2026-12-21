-- Pure transformations of a single MemoryStore value. No side effects or yields
-- inside UpdateAsync. Every lobby submits its local ticket deltas in one call.
local Q = {}

function Q.find(board, ticket)
	for i, member in ipairs(board.waiting) do
		if member.t == ticket then return member, nil, i end
	end
	for _, match in ipairs(board.matches) do
		for _, member in ipairs(match.roster) do
			if member.t == ticket then return member, match end
		end
	end
end

local function trimTimers(board, c)
	for i = #board.timers, 1, -1 do
		if #board.waiting < (i-1)*c.Max + c.Min then table.remove(board.timers, i) end
	end
end

function Q.step(board, c, now, requests, claim)
	board = board or {waiting={}, timers={}, matches={}}
	local used, size = {}, 0
	for i = #board.matches, 1, -1 do
		local match = board.matches[i]
		local expired = now >= match.expires
		for _, member in ipairs(match.roster) do
			if requests[member.t] == false then expired = true end
		end
		if expired then
			table.remove(board.matches, i)
		else
			size += #match.roster
			for _, member in ipairs(match.roster) do used[member.u] = true end
		end
	end
	for i = #board.waiting, 1, -1 do
		local member = board.waiting[i]
		local request = requests[member.t]
		if member.untilTime <= now or request == false then
			table.remove(board.waiting, i)
		else
			if request then member.untilTime = now + c.HeartbeatTTL end
			used[member.u] = true
			size += 1
		end
	end
	trimTimers(board, c)
	-- Finalize before admitting new requests at/after the cutoff.
	if board.timers[1] and board.timers[1] <= now then
		local roster = {}
		for _ = 1, math.min(#board.waiting, c.Max) do
			table.insert(roster, table.remove(board.waiting, 1))
		end
		table.remove(board.timers, 1)
		table.insert(board.matches, {id=claim, roster=roster, version=c.Version,
			place=c.Match, expires=now+c.ReserveTTL})
	end
	local joins = {}
	for ticket, request in pairs(requests) do
		if request and request.join and not used[request.user] then
			table.insert(joins, {t=ticket, u=request.user, order=request.join})
		end
	end
	table.sort(joins, function(a,b) return a.order < b.order end)
	for _, member in ipairs(joins) do
		if size >= c.Capacity then break end
		if not used[member.u] then
			used[member.u] = true
			member.order = nil
			member.since = now
			member.untilTime = now + c.HeartbeatTTL
			table.insert(board.waiting, member)
			size += 1
		end
	end
	while #board.waiting >= #board.timers*c.Max + c.Min do
		table.insert(board.timers, now+c.Countdown)
	end
	return board
end

function Q.publish(board, c, now, id, code, privateId)
	if not board then return nil end
	for _, match in ipairs(board.matches) do
		if match.id == id and not match.code and now < match.expires then
			if code and privateId then
				match.code, match.privateId = code, privateId
				match.expires = now+c.ArrivalTTL
			else
				match.expires = now
			end
			return board
		end
	end
	return nil
end

function Q.validate(board, c, now, id, privateId, user)
	if not board or privateId == "" then return nil end
	for i, match in ipairs(board.matches) do
		if match.id ~= id then continue end
		if match.privateId ~= privateId or match.place ~= c.Match or match.version ~= c.Version
			or now >= match.expires or #match.roster < c.Min or #match.roster > c.Max then return nil end
		local seen = {}
		for _, member in ipairs(match.roster) do
			if type(member.u) ~= "number" or seen[member.u] then return nil end
			seen[member.u] = true
		end
		if seen[user] then return match, i end
	end
end

function Q.status(board, c, now, member, index)
	local batch = math.ceil(index/c.Max)
	local deadline = board.timers[batch]
	local elapsed = math.max(0, math.floor(now-member.since))
	return {State=deadline and "Countdown" or "Searching", Waiting=#board.waiting,
		Selected=math.min(c.Max, #board.waiting-(batch-1)*c.Max),
		Seconds=deadline and math.max(0, math.ceil(deadline-now)), Elapsed=elapsed,
		LongWait=not deadline and elapsed >= c.LongWait}
end

return Q
