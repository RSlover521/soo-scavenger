-- A lease protects secured stash + existing shop Coins from cross-server overwrites.
-- Studio intentionally uses session data; never modifies a live player's profile.
local DSS=game:GetService("DataStoreService")
local Run=game:GetService("RunService")
local Http=game:GetService("HttpService")
local C=require(game.ReplicatedStorage.Scavenger.Config)
local P={}; local store
if not Run:IsStudio() then store=DSS:GetDataStore(C.DataStoreName) end
local function clean(data)
	local bag={};data=type(data)=="table" and data or {}
	for id,q in pairs(type(data.Secured)=="table" and data.Secured or {}) do
		if C.Items[id] and type(q)=="number" and q==q and q>0 then bag[id]=math.min(100000,math.floor(q)) end
	end
	local coins=type(data.Coins)=="number" and data.Coins or 0
	if coins~=coins then coins=0 end
	return {Secured=bag,Coins=math.clamp(math.floor(coins),0,100000000)}
end
function P.Load(player)
	if not store then return {Secured={},Coins=0,SessionOnly=true} end
	-- A distinct token per join also fences a reconnect to the SAME server.
	local token=game.JobId..Http:GenerateGUID(false)
	for attempt=1,3 do
		local ok,data=pcall(function()
			return store:UpdateAsync(tostring(player.UserId),function(old)
				local lease=type(old)=="table" and old.Lease
				if type(lease)=="table" and lease.Token~=token and type(lease.Expires)=="number" and lease.Expires>os.time() then return nil end
				local d=clean(old);d.Lease={Token=token,Expires=os.time()+C.LeaseSeconds};return d
			end)
		end)
		if ok and data and data.Lease and data.Lease.Token==token then
			local profile=clean(data);profile.LeaseToken=token;return profile
		end
		task.wait(attempt)
	end
	return nil -- never overwrite an unavailable or locked profile with defaults
end
function P.Save(player,state,release)
	if not store then return true end
	while state.Saving do task.wait(0.1) end
	if state.Released then return true end
	if not state.LeaseToken then return false end
	state.Saving=true
	player:SetAttribute("ScavengerSaveStatus","Saving")
	local snapshot={Secured=table.clone(state.Secured),Coins=player:GetAttribute("Coins") or 0}
	local saved=false
	for attempt=1,3 do
		local ok,data=pcall(function()
			return store:UpdateAsync(tostring(player.UserId),function(old)
				if type(old)~="table" or type(old.Lease)~="table" or old.Lease.Token~=state.LeaseToken then return nil end
				return {Secured=snapshot.Secured,Coins=snapshot.Coins,Version=1,
					Lease=not release and {Token=state.LeaseToken,Expires=os.time()+C.LeaseSeconds} or nil}
			end)
		end)
		if ok and data then saved=true;break end
		task.wait(attempt)
	end
	state.Saving=false
	if saved and release then state.Released=true end
	player:SetAttribute("ScavengerSaveStatus",saved and "Saved" or "Save failed")
	return saved
end
return P
