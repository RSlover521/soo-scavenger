-- Server-owned milestones. Clients may request Skip/Replay, never a stage or reward.
-- Only Tutorial is durable; a review never overwrites a player's earned completion.
local T={}
local stages={Find=true,Collect=true,Extract=true,Complete=true}

function T.Clean(raw)
	raw=type(raw)=="table" and raw or {}
	local skipped=raw.Skipped==true
	local completed=raw.Completed==true or skipped or raw.Stage=="Complete"
	return {Stage=completed and "Complete" or (stages[raw.Stage] and raw.Stage or "Find"),Completed=completed,Skipped=skipped}
end

function T.Init(s,raw)
	s.Tutorial=T.Clean(raw);s.TutorialReview=nil;s.TutorialRevision=0
	s.TutorialLastItem=nil;s.TutorialOutcome=nil
end

local function current(s)
	if not s.Tutorial then T.Init(s,nil) end
	return s.TutorialReview or s.Tutorial
end

local function changed(s)
	s.TutorialRevision=(s.TutorialRevision or 0)+1
	return true
end

function T.Persist(s)
	return T.Clean(s.Tutorial)
end

function T.Deploy(s)
	current(s)
	s.TutorialLastItem=nil;s.TutorialOutcome=nil
	return changed(s)
end

function T.Open(s,kind)
	local t=current(s)
	if kind~="Chest" or t.Completed or t.Stage~="Find" then return false end
	t.Stage="Collect"
	return changed(s)
end

function T.Collect(s,itemId,value)
	local t=current(s)
	if t.Completed or type(itemId)~="string" or itemId=="" then return false end
	-- A real pickup from a death drop/boss also teaches collecting. Do not force a
	-- player who already learned the action to backtrack to a specific container.
	t.Stage="Extract"
	s.TutorialLastItem={Id=itemId,Value=type(value)=="number" and value==value and value>=0 and value<math.huge and value or nil}
	s.TutorialOutcome=nil
	return changed(s)
end

function T.Secure(s,reason,lootCount)
	local t=current(s)
	local outcomes={extract=true,death=true,timeout=true,disconnect=true}
	if not outcomes[reason] then return false end
	local hasLoot=type(lootCount)=="number" and lootCount==lootCount and lootCount>0 and lootCount<math.huge and lootCount%1==0
	s.TutorialOutcome=reason=="extract" and (hasLoot and "extract" or "extract_empty") or reason
	if reason=="extract" and hasLoot and not t.Completed then
		t.Stage="Complete";t.Completed=true;t.Skipped=false
	end
	return changed(s)
end

function T.Failure(s,outcome)
	if outcome=="extract" then return false end
	return T.Secure(s,outcome,0)
end

function T.Control(s,command)
	local t=current(s)
	if command=="Replay" then
		s.TutorialReview=T.Clean(nil);s.TutorialLastItem=nil;s.TutorialOutcome=nil
		return changed(s)
	elseif command=="Skip" then
		if s.TutorialReview then
			s.TutorialReview=nil;s.TutorialLastItem=nil;s.TutorialOutcome=nil
			return changed(s)
		end
		if t.Completed then return false end
		t.Stage="Complete";t.Completed=true;t.Skipped=true
		s.TutorialLastItem=nil;s.TutorialOutcome=nil
		return changed(s)
	end
	return false
end

function T.Snapshot(s)
	local t=current(s)
	local item=s.TutorialLastItem
	return {Stage=t.Stage,Completed=t.Completed,Skipped=t.Skipped,Reviewing=s.TutorialReview~=nil,
		Revision=s.TutorialRevision or 0,LastItemId=item and item.Id or nil,LastItemValue=item and item.Value or nil,
		Outcome=s.TutorialOutcome}
end

return T
