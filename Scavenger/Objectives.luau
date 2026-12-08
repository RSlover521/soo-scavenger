-- Server-only milestones. Call only after Service validates and commits a real
-- action. No client can submit progress, completion, or reward claims.
local C=require(game.ReplicatedStorage.Scavenger.Config)
local Config=require(script.Parent.ObjectiveConfig)
local O={}
local ids={}
for _,def in ipairs(Config.Definitions) do
	assert(type(def.Id)=="string" and not ids[def.Id],"Duplicate objective")
	assert(def.Metric=="Opened" or def.Metric=="Collected" or def.Metric=="Extracted","Invalid objective metric")
	assert(type(def.Target)=="number" and def.Target%1==0 and def.Target>0 and def.Target<=100,"Invalid objective target")
	assert(type(def.RewardCash)=="number" and def.RewardCash%1==0 and def.RewardCash>=0 and def.RewardCash<=Config.MaxRewardCash and def.RewardCash<=750,"Invalid objective reward")
	ids[def.Id]=true
end
function O.Clean(raw)
	local clean={}
	if type(raw)=="table" then
		for id in pairs(ids) do if raw[id]==true then clean[id]=true end end
	end
	return clean
end
function O.Init(s,raw)
	s.Objectives=O.Clean(raw)
	s.ObjectiveRound=nil
end
function O.Deploy(s,roundId)
	-- Partial round counters deliberately reset; earned milestones never reset.
	s.Objectives=s.Objectives or {}
	s.ObjectiveRound={Id=roundId,Opened=0,Collected=0,Extracted=0,Chests={},Items={}}
end
local function progress(s,def)
	if s.Objectives and s.Objectives[def.Id] then return def.Target end
	return math.min(def.Target,s.ObjectiveRound and s.ObjectiveRound[def.Metric] or 0)
end
local function complete(s)
	local awarded=0;local completed={}
	s.Objectives=s.Objectives or {}
	for _,def in ipairs(Config.Definitions) do
		if not s.Objectives[def.Id] and progress(s,def)>=def.Target then
			local cash=s.ScavengerCash
			-- Overflow never truncates a promised payout or marks it claimed. A
			-- later valid action can retry after the player spends some Cash.
			if def.RewardCash==0 or (type(cash)=="number" and cash==cash and cash%1==0 and cash>=0 and cash<=C.Economy.MaxCash-def.RewardCash) then
				if def.RewardCash>0 then s.ScavengerCash+=def.RewardCash end
				s.Objectives[def.Id]=true
				awarded+=def.RewardCash;table.insert(completed,def.Id)
			end
		end
	end
	-- No yields: Cash and claimed flags must be saved in the SAME profile
	-- snapshot by the caller, alongside the already committed gameplay action.
	return awarded,completed
end
local function validId(id)
	return type(id)=="string" and #id>0 and #id<=128
end
function O.Open(s,containerId,kind)
	local round=s.ObjectiveRound
	if not round or kind~="Chest" or not validId(containerId) then return 0,{} end
	if not round.Chests[containerId] then round.Chests[containerId]=true;round.Opened+=1 end
	return complete(s)
end
function O.Collect(s,instanceId,kind)
	local round=s.ObjectiveRound
	if not round or kind~="Chest" or not validId(instanceId) then return 0,{} end
	-- Item IDs are assigned by Ledger. Discarding/recovering an item cannot
	-- increase progress; player drops and boss rewards are excluded entirely.
	if not round.Items[instanceId] then round.Items[instanceId]=true;round.Collected+=1 end
	return complete(s)
end
function O.Secure(s,reason,lootCount,occupiedSlots)
	local round=s.ObjectiveRound
	if not round or reason~="extract" or type(lootCount)~="number" or lootCount~=lootCount or lootCount%1~=0 or lootCount<1 or lootCount>(occupiedSlots or C.CarryLimit) then return 0,{} end
	round.Extracted=1
	return complete(s)
end
function O.Snapshot(s)
	local result={}
	for _,def in ipairs(Config.Definitions) do
		table.insert(result,{Id=def.Id,Text=def.Text,Progress=progress(s,def),Target=def.Target,
			Completed=s.Objectives and s.Objectives[def.Id]==true or false,RewardCash=def.RewardCash})
	end
	return result
end
return O
