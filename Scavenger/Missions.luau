-- Pure server mission state. Call only at Service's validated gameplay commits.
local Config=require(script.Parent.MissionConfig)
local Economy=require(game.ReplicatedStorage.Scavenger.Config).Economy
local M={};local byId={}
for _,def in ipairs(Config.Definitions) do
	assert(type(def.Id)=="string" and #def.Id<=64 and not byId[def.Id],"Invalid/duplicate mission ID")
	assert(def.Objective=="ChestSearch" or def.Objective=="Extraction" or def.Objective=="ExtractLoot" or def.Objective=="ExtractValue","Unknown mission objective")
	assert(type(def.Target)=="number" and def.Target%1==0 and def.Target>0,"Invalid mission target")
	assert(type(def.Reward)=="number" and def.Reward%1==0 and def.Reward>0 and def.Reward<=Economy.MaxCash,"Invalid mission reward")
	def.Rarity=Config.Rarity(def.Reward);byId[def.Id]=def
end
for _,def in ipairs(Config.Definitions) do
	for _,id in ipairs(def.Prerequisites or {}) do assert(byId[id] and id~=def.Id,"Invalid mission prerequisite") end
end
function M.Clean(raw)
	raw=type(raw)=="table" and raw or {}
	local result={Version=1,Entries={},Tracked=byId[raw.Tracked] and raw.Tracked or Config.Definitions[1].Id,Hidden=raw.Hidden==true}
	-- Keep retired or newer mission receipts across registry changes. They are
	-- never exposed or claimable without a matching server definition.
	for id,entry in pairs(type(raw.Entries)=="table" and raw.Entries or {}) do
		if type(id)=="string" and #id<=64 and type(entry)=="table" and type(entry.Progress)=="number" and entry.Progress==entry.Progress and entry.Progress>=0 and entry.Progress<math.huge then
			result.Entries[id]={Progress=math.floor(entry.Progress),Completed=entry.Completed==true,Claimed=entry.Claimed==true}
		end
	end
	for _,def in ipairs(Config.Definitions) do
		local entry=type(raw.Entries)=="table" and raw.Entries[def.Id] or nil
		entry=type(entry)=="table" and entry or {}
		local n=entry.Progress
		if type(n)~="number" or n~=n or n==math.huge or n==-math.huge then n=0 end
		n=math.clamp(math.floor(n),0,def.Target)
		-- Claimed is accepted only with a valid completed progress record.
		result.Entries[def.Id]={Progress=n,Completed=n>=def.Target,Claimed=n>=def.Target and entry.Claimed==true}
	end
	return result
end
function M.Init(s,raw) s.Missions=M.Clean(raw);s.MissionEvents=nil end
function M.Deploy(s,round) s.MissionEvents={Round=round,Chests={},Extracted=false} end
local function ready(s,def)
	for _,id in ipairs(def.Prerequisites or {}) do if not s.Missions.Entries[id].Completed then return false end end
	return true
end
local function advance(s,predicate)
	s.Missions=s.Missions or M.Clean(nil);local changed=false
	for _,def in ipairs(Config.Definitions) do
		local entry=s.Missions.Entries[def.Id]
		if not entry.Completed and ready(s,def) and predicate(def) then
			entry.Progress=math.min(def.Target,entry.Progress+1);entry.Completed=entry.Progress>=def.Target;changed=true
		end
	end
	return changed
end
function M.Search(s,round,id,kind)
	local events=s.MissionEvents
	if not events or events.Round~=round or kind~="Chest" or type(id)~="string" or events.Chests[id] then return false end
	events.Chests[id]=true
	return advance(s,function(def)return def.Objective=="ChestSearch" end)
end
function M.Extract(s,round,reason,count,value)
	local events=s.MissionEvents
	if not events or events.Round~=round or events.Extracted or reason~="extract" then return false end
	if type(count)~="number" or count%1~=0 or count<0 or type(value)~="number" or value%1~=0 or value<0 then return false end
	events.Extracted=true
	return advance(s,function(def)
		return def.Objective=="Extraction" or (def.Objective=="ExtractLoot" and count>0) or
			(def.Objective=="ExtractValue" and count>0 and value>=(def.MinimumValue or math.huge))
	end)
end
-- Non-yielding economy commit. Caller persists BOTH fields in the same leased
-- profile snapshot, acknowledges only a successful save, and freezes on failure.
-- Never roll back an ambiguous write: it may already have reached the DataStore.
function M.Claim(s,id)
	local def=type(id)=="string" and byId[id]
	if not def then return false,"Unknown mission." end
	local entry=s.Missions and s.Missions.Entries[id]
	if not entry or not entry.Completed or entry.Progress<def.Target then return false,"Complete this mission first." end
	if entry.Claimed then return false,"Reward already claimed." end
	if s.ScavengerCash>Economy.MaxCash-def.Reward then return false,"Cash limit reached. Spend Cash before claiming." end
	entry.Claimed=true;s.ScavengerCash+=def.Reward
	return true,"Reward claimed: $"..def.Reward.." Cash.",def.Reward
end
function M.Preference(s,id,hidden)
	if type(id)~="string" or not byId[id] or type(hidden)~="boolean" then return false end
	s.Missions=s.Missions or M.Clean(nil)
	if s.Missions.Tracked==id and s.Missions.Hidden==hidden then return false end
	s.Missions.Tracked=id;s.Missions.Hidden=hidden;return true
end
function M.Snapshot(s)
	local state=s.Missions or M.Clean(nil);local list={}
	for _,def in ipairs(Config.Definitions) do
		local entry=state.Entries[def.Id]
		table.insert(list,{Id=def.Id,Name=def.Name,Description=def.Description,Objective=def.Objective,Target=def.Target,
			Reward=def.Reward,Rarity=def.Rarity,Progress=entry.Progress,Completed=entry.Completed,Claimed=entry.Claimed and s.MissionClaimId~=def.Id,Locked=not ready({Missions=state},def)})
	end
	return {Entries=list,Tracked=state.Tracked,Hidden=state.Hidden,ClaimPending=s.MissionClaimBusy==true}
end
return M
