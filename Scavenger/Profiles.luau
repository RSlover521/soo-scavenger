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
-- Validate the same representation on load and save. Invalid ownership
-- aborts the lease update instead of replacing a profile with defaults.
local function weaponData(data,bag)
	local W=C.Weapons
	local owned,ammo={},{}
	for id,value in pairs(data.OwnedWeapons or {}) do
		if value==true then
			assert(W.Variants[id],"Unsupported owned weapon")
			owned[id]=true
		end
	end
	-- A weapon in a legacy secured bag belongs in permanent ownership.
	for id in pairs(bag) do
		if W.Variants[id] then owned[id]=true;bag[id]=nil end
	end
	for id in pairs(data.WeaponAmmo or {}) do
		assert(W.Variants[id],"Unsupported weapon ammunition")
	end
	for id,v in pairs(W.Variants) do
		if id==v.Base or owned[id] then
			local rounds=if data.WeaponAmmo then data.WeaponAmmo[id] else C.Marketplace.StarterLoaded[id]
			if rounds==nil then rounds=0 end
			assert(type(rounds)=="number" and rounds%1==0 and rounds>=0 and rounds<=v.Magazine,"Invalid loaded ammunition")
			ammo[id]=rounds
		end
	end
	return owned,ammo
end

local function clean(data)
	local bag={};data=type(data)=="table" and table.clone(data) or {}
	for id,q in pairs(type(data.Secured)=="table" and data.Secured or {}) do
		if C.Items[id] and type(q)=="number" and q>0 then
			assert(q<=C.Economy.MaxCash,"Invalid secured quantity")
			bag[id]=math.floor(q)
		end
	end
	if data.LifetimeXP==nil then data.LifetimeXP=0 end
	assert(type(data.LifetimeXP)=="number" and data.LifetimeXP>=0 and data.LifetimeXP%1==0,"Invalid lifetime XP")
	assert(data.LastXPMatch==nil or type(data.LastXPMatch)=="string","Invalid XP match")
	local cash=data.ScavengerCash
	if cash==nil then cash=C.Economy.StartingCash end
	-- Corrupt new fields must not silently replace a real balance with defaults.
	assert(type(cash)=="number" and cash==cash and cash>=0 and cash<=C.Economy.MaxCash and cash%1==0,"Invalid Scavenger Cash")
	local owned,ammo=weaponData(data,bag)
	data.WeaponLoadout=C.Weapons.Loadout(owned,data.WeaponLoadout)
	local carried={}
	for _,item in ipairs(type(data.CarriedItems)=="table" and data.CarriedItems or {}) do
		assert(type(item)=="table" and C.Marketplace.Catalog[item.Id],"Invalid carried supply")
		local def=C.Items[item.Id];local units=item.Units
		assert(type(units)=="number" and units%1==0 and units>0 and units<=(def.Rounds or 1),"Invalid supply quantity")
		table.insert(carried,{Id=item.Id,Units=units,Purchased=true})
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
	snapshot.WeaponLoadout=table.clone(state.WeaponLoadout or {})
	snapshot.LifetimeXP=state.LifetimeXP
	snapshot.LastXPMatch=state.LastXPMatch
	for _,item in pairs(state.BackpackItems or {}) do
		if type(item)=="table" and item.Purchased and C.Marketplace.Catalog[item.Id] then table.insert(snapshot.CarriedItems,table.clone(item)) end
	end
	local saved=false
	for attempt=1,3 do
		local ok,data=pcall(function()
			return store:UpdateAsync(tostring(player.UserId),function(old)
				if type(old)~="table" or type(old.Lease)~="table" or old.Lease.Token~=state.LeaseToken then return nil end
				local d=table.clone(old)
				d.Secured=table.clone(snapshot.Secured)
				d.OwnedWeapons,d.WeaponAmmo=weaponData(snapshot,d.Secured)
				d.WeaponLoadout=C.Weapons.Loadout(d.OwnedWeapons,snapshot.WeaponLoadout)
				d.ScavengerCash=snapshot.ScavengerCash
				d.CarriedItems=snapshot.CarriedItems;d.Equipment=snapshot.Equipment;d.Version=VERSION
				d.Tutorial=snapshot.Tutorial;d.Objectives=snapshot.Objectives
				d.Missions=snapshot.Missions
				-- Save the cumulative value and receipt together under the same lease.
				-- UpdateAsync retries never reapply a delta.
				if snapshot.LifetimeXP then
					if snapshot.LifetimeXP < (old.LifetimeXP or 0) then return nil end
					d.LifetimeXP=snapshot.LifetimeXP
					d.LastXPMatch=snapshot.LastXPMatch
				end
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
