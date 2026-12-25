local Players = game:GetService("Players")
local Teleports = game:GetService("TeleportService")
local Http = game:GetService("HttpService")
local Run = game:GetService("RunService")
local C = require(script.Parent.MatchConfig)
local Q = require(script.Parent.MatchQueue)
local store = not Run:IsStudio() and game:GetService("MemoryStoreService"):GetHashMap("STASH-"..C.Version)
local key = "solo-"..C.Match
local M = {IsMatch=game.PlaceId == C.Match and C.Match > 0 and C.Match ~= C.Lobby}
local tickets, removals, arrivals, returning = {}, {}, {}, {}
local service, release, expected, sealed, stopped
local sequence = 0

local function now()
	return workspace:GetServerTimeNow()
end

local function update(transform)
	return pcall(function() return store:UpdateAsync(key, transform, 150) end)
end

local function show(p, state)
	local s = service.States[p]
	if not s then return end
	s.Matchmaking = state
	s.Queued = tickets[p] ~= nil or M.IsMatch and state.State == "InMatch"
	service.Send(p, state.Message)
end

local function remove(p, reason)
	local ticket = tickets[p]
	if ticket then
		removals[ticket.id] = now()+C.ArrivalTTL
		tickets[p] = nil
	end
	if p.Parent == Players then show(p, {State="Idle", Message=reason}) end
end

function M.Request(p, want)
	if M.IsMatch then return end
	if not want then
		if tickets[p] and not tickets[p].match then remove(p) end
		return
	end
	if tickets[p] then return end
	if Run:IsStudio() or game.PlaceId ~= C.Lobby or C.Match <= 0 or C.Match == C.Lobby then
		remove(p, "Play requires configured, published STASH places.")
		return
	end
	sequence += 1
	tickets[p] = {id=Http:GenerateGUID(false), join=sequence, last=now()}
	show(p, {State="Joining"})
end

local function fail(p, id)
	local ticket = tickets[p]
	if ticket and ticket.match == id then remove(p, "Transfer failed. Press Play to try again.") end
end

local function dispatch(match, list)
	local options = Instance.new("TeleportOptions")
	options.ReservedServerAccessCode = match.code
	options:SetTeleportData({MatchId=match.id})
	local ok = pcall(function() Teleports:TeleportAsync(C.Match, list, options) end)
	if not ok then
		for _, p in ipairs(list) do fail(p, match.id) end
	end
end

local function reserve(id)
	local ok, code, privateId = pcall(function() return Teleports:ReserveServerAsync(C.Match) end)
	local published = update(function(board)
		return Q.publish(board, C, now(), id, ok and code, privateId)
	end)
	if not ok or not published then warn("STASH reservation failed", id) end
end

local function poll()
	local requests, snapshot = {}, {}
	for token, expiry in pairs(removals) do
		if now() >= expiry then removals[token] = nil else requests[token] = false end
	end
	for p, ticket in pairs(tickets) do
		if not ticket.sent then
			requests[ticket.id] = {user=p.UserId, join=ticket.join}
			snapshot[p] = ticket
		end
	end
	if not next(requests) then return end
	local claim = Http:GenerateGUID(false)
	local ok, board = update(function(old) return Q.step(old, C, now(), requests, claim) end)
	if not ok or not board then return end
	for token, request in pairs(requests) do
		if not request then removals[token] = nil end
	end
	for _, match in ipairs(board.matches) do
		if match.id == claim then task.spawn(reserve, claim) end
	end
	local transfers = {}
	for p, ticket in pairs(snapshot) do
		if tickets[p] ~= ticket or p.Parent ~= Players then continue end
		local member, match, index = Q.find(board, ticket.id)
		if not member then
			remove(p, "Queue unavailable or match interrupted. Press Play to retry.")
			continue
		end
		ticket.join, ticket.last = nil, now()
		if match then
			ticket.match = match.id
			show(p, {State="Teleporting"})
			if match.code then
				ticket.sent = true
				transfers[match] = transfers[match] or {}
				table.insert(transfers[match], p)
			end
		else
			show(p, Q.status(board, C, now(), member, index))
		end
	end
	for match, list in pairs(transfers) do task.spawn(dispatch, match, list) end
end

-- Only server-originated teleports and a live, server-only manifest can admit a player.
function M.Admit(p)
	if not M.IsMatch then return game.PlaceId == C.Lobby or Run:IsStudio() end
	if sealed or stopped or game.PrivateServerOwnerId ~= 0 or game.PrivateServerId == "" then return false end
	local data = p:GetJoinData()
	local payload = data.TeleportData
	if data.SourcePlaceId ~= C.Lobby or data.SourceGameId ~= game.GameId
		or type(payload) ~= "table" or type(payload.MatchId) ~= "string" then return false end
	local board = store:GetAsync(key)
	local match = Q.validate(board, C, now(), payload.MatchId, game.PrivateServerId, p.UserId)
	if not match or stopped or sealed or p.Parent ~= Players or (expected and expected.id ~= match.id) then return false end
	expected = match
	arrivals[p] = true
	return true
end

local function sendHome(p, message)
	if returning[p] or p.Parent ~= Players then return end
	returning[p] = true
	show(p, {State="Returning", Message=message})
	if not release(p) then
		p:Kick("STASH could not confirm your save. Please rejoin shortly.")
		return
	end
	for attempt = 1, 3 do
		if p.Parent ~= Players then return end
		local options = Instance.new("TeleportOptions")
		options:SetTeleportData({ReturnMessage=message})
		returning[p] = attempt
		local ok = pcall(function() Teleports:TeleportAsync(C.Lobby, {p}, options) end)
		local deadline = now()+15
		while ok and returning[p] == attempt and p.Parent == Players and now() < deadline do task.wait(.5) end
		task.wait(attempt)
	end
	if p.Parent == Players then p:Kick("Return failed. Please rejoin STASH from the lobby.") end
end

-- Invalid direct joins never reach Profiles.Load. A genuine lobby transfer that
-- arrived after cancellation can still take the ordinary retrying route home.
function M.Reject(p)
	if p.Parent ~= Players then return end
	local ok, data = pcall(function() return p:GetJoinData() end)
	if M.IsMatch and ok and data.SourceGameId == game.GameId and data.SourcePlaceId == C.Lobby then
		task.spawn(sendHome, p, "Match unavailable. Press Play to retry.")
	else
		p:Kick("Please join through the STASH lobby.")
	end
end

function M.Leave(p)
	if M.IsMatch then task.spawn(sendHome, p, "Returned to lobby.") else M.Request(p, false) end
end

local function consume()
	local ok, result = update(function(board)
		local match, index = Q.validate(board, C, now(), expected.id, game.PrivateServerId, expected.roster[1].u)
		if not match then return nil end
		table.remove(board.matches, index)
		return board
	end)
	return ok and result ~= nil
end

function M.Finish(message)
	stopped = true
	if expected and not sealed then consume() end
	for _, p in ipairs(Players:GetPlayers()) do task.spawn(sendHome, p, message) end
end

function M.Initial(p)
	if M.IsMatch then return {State="Arriving"} end
	local data = p:GetJoinData()
	if data.SourceGameId == game.GameId and data.SourcePlaceId == C.Match and type(data.TeleportData) == "table" then
		return {State="Idle", Message=data.TeleportData.ReturnMessage}
	end
	return {State="Idle"}
end

function M.MatchId()
	return sealed and expected and expected.id
end

function M.Ready(count)
	return sealed and not stopped and expected and count == #expected.roster and count >= C.Min and count <= C.Max
end

function M.Await()
	local deadline, checkAt = now()+60, now()+5
	while now() < deadline do
		if expected then
			local ready = 0
			for p in pairs(arrivals) do
				local s = service.States[p]
				local ch = p.Character
				local hum = ch and ch:FindFirstChildOfClass("Humanoid")
				if p.Parent == Players and p.Presence == Enum.PlayerPresence.Connected and s and not s.Closing and not s.SaveFailed and hum and hum.Health > 0
					and ch:FindFirstChild("HumanoidRootPart") then ready += 1 end
			end
			if ready == #expected.roster then
				-- Consume once across all jobs sharing this PrivateServerId.
				if not consume() then return false end
				sealed = true
				for p in pairs(arrivals) do
					if service.States[p] then service.States[p].Queued = true end
				end
				return true
			end
			if now() >= expected.expires then break end
			if now() >= checkAt then
				checkAt = now()+5
				local ok, board = pcall(function() return store:GetAsync(key) end)
				if ok and not Q.validate(board, C, now(), expected.id, game.PrivateServerId, expected.roster[1].u) then break end
			end
		end
		task.wait(.5)
	end
	return false
end

function M.Init(api, releasePlayer)
	service, release = api, releasePlayer
	Players.PlayerRemoving:Connect(function(p)
		arrivals[p], returning[p] = nil, nil
		local ticket = tickets[p]
		if ticket and not ticket.sent then removals[ticket.id] = now()+C.ArrivalTTL end
		tickets[p] = nil
	end)
	Teleports.TeleportInitFailed:Connect(function(p, _, _, place, options)
		if M.IsMatch and place == C.Lobby and returning[p] then
			returning[p] = true
		elseif place == C.Match and options then
			local data = options:GetTeleportData()
			if data and data.MatchId then fail(p, data.MatchId) end
		end
	end)
	if M.IsMatch or Run:IsStudio() then return end
	task.spawn(function()
		while true do
			local ok, err = pcall(poll)
			if not ok then warn("STASH poll failed", err) end
			task.wait(1.5 + math.random()*.3)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			for p, ticket in pairs(tickets) do
				if now()-ticket.last > (ticket.sent and 35 or C.HeartbeatTTL) then
					remove(p, "Connection timed out. Press Play to retry.")
				end
			end
		end
	end)
end

return M
