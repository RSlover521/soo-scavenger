-- A lease protects Scavenger stash, cash and owned weapons from cross-server overwrites.
-- Studio intentionally uses session data; never modifies a live player's profile.
local DSS=game:GetService("DataStoreService")
local Run=game:GetService("RunService")
local Http=game:GetService("HttpService")
local C=require(game.ReplicatedStorage.Scavenger.Config)
local Tutorial=require(script.Parent.Tutorial)
local Objectives=require(script.Parent.Objectives)
local Missions=require(script.Parent.Missions)
local Equipment=require(script.Parent.Equipment)
local VERSION=4
local P={}; local store
if not Run:IsStudio() then store=DSS:GetDataStore(C.DataStoreName) end
local function clean(data)
	local bag={};data=type(data)=="table" and table.clone(data) or {}
	for id,q in pairs(type(data.Secured)=="table" and data.Secured or {}) do
		if C.Items[id] and type(q)=="number" and q>0 then
			assert(q<=C.Economy.MaxCash,"Invalid secured quantity")
			bag[id]=math.floor(q)
		end
	end
	local cash=data.ScavengerCash
	if cash==nil then cash=C.Economy.StartingCash end
	-- Corrupt new fields must not silently replace a real balance with defaults.
	assert(type(cash)=="number" and cash==cash and cash>=0 and cash<=C.Economy.MaxCash and cash%1==0,"Invalid Scavenger Cash")
	local owned={}
	for name,value in pairs(type(data.OwnedWeapons)=="table" and data.OwnedWeapons or {}) do
		if C.Economy.WeaponPrices[name] and value==true then owned[name]=true end
	end
	local carried={}
	for _,item in ipairs(type(data.CarriedItems)=="table" and data.CarriedItems or {}) do
		assert(type(item)=="table" and C.Marketplace.Catalog[item.Id],"Invalid carried supply")
		local def=C.Items[item.Id];local units=item.Units
		assert(type(units)=="number" and units%1==0 and units>0 and units<=(def.Rounds or 1),"Invalid supply quantity")
		table.insert(carried,{Id=item.Id,Units=units,Purchased=true})
	end
	local ammo={}
	for id,def in pairs(C.Items) do
		if def.Weapon then
			local value=type(data.WeaponAmmo)=="table" and data.WeaponAmmo[def.Weapon] or nil
			if value==nil then value=data.WeaponAmmo==nil and (C.Marketplace.StarterLoaded[def.Weapon] or 0) or 0 end
			assert(type(value)=="number" and value%1==0 and value>=0 and value<=def.Magazine,"Invalid loaded ammunition")
			ammo[def.Weapon]=value
		end
	end
	-- Keep legacy Coins and unknown fields verbatim. Their mixed provenance makes
	-- conversion unsafe; only the additive Scavenger fields belong to this economy.
	-- An obsolete or rebalanced pack can leave excess supplies. Retain them
	-- and let the live capacity checks block further additions.
	data.Equipment=Equipment.Clean(data.Equipment)
	data.Secured=bag;data.ScavengerCash=cash;data.OwnedWeapons=owned;data.CarriedItems=carried;data.WeaponAmmo=ammo;data.Version=VERSION
	data.Tutorial=Tutorial.Clean(data.Tutorial);data.Objectives=Objectives.Clean(data.Objectives)
	data.Missions=Missions.Clean(data.Missions)
	return data
end
function P.Load(player)
	if not store then local d=clean({});d.SessionOnly=true;return d end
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
	local snapshot={Secured=table.clone(state.Secured),ScavengerCash=state.ScavengerCash,OwnedWeapons=table.clone(state.OwnedWeapons),
		CarriedItems={},WeaponAmmo=table.clone(state.WeaponAmmo or C.Marketplace.StarterLoaded),Equipment=Equipment.Clean(state.Equipment),
		Tutorial=Tutorial.Persist(state),Objectives=Objectives.Clean(state.Objectives),Missions=Missions.Clean(state.Missions)}
	for _,item in pairs(state.BackpackItems or {}) do
		if type(item)=="table" and item.Purchased and C.Marketplace.Catalog[item.Id] then table.insert(snapshot.CarriedItems,table.clone(item)) end
	end
	local saved=false
	for attempt=1,3 do
		local ok,data=pcall(function()
			return store:UpdateAsync(tostring(player.UserId),function(old)
				if type(old)~="table" or type(old.Lease)~="table" or old.Lease.Token~=state.LeaseToken then return nil end
				local d=table.clone(old)
				d.Secured=snapshot.Secured;d.ScavengerCash=snapshot.ScavengerCash;d.OwnedWeapons=snapshot.OwnedWeapons
				d.CarriedItems=snapshot.CarriedItems;d.WeaponAmmo=snapshot.WeaponAmmo;d.Equipment=snapshot.Equipment;d.Version=VERSION
				d.Tutorial=snapshot.Tutorial;d.Objectives=snapshot.Objectives
				d.Missions=snapshot.Missions
				d.Lease=not release and {Token=state.LeaseToken,Expires=os.time()+C.LeaseSeconds} or nil
				return d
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
