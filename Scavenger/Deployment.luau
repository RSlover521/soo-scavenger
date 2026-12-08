-- Server-only policy. Injectable Roblox Random supports deterministic tests.
local D={}
function D.Shuffle(list,rng)
	local result=table.clone(list)
	for i=#result,2,-1 do local j=rng:NextInteger(1,i);result[i],result[j]=result[j],result[i] end
	return result
end
function D.Count(available,capacity,weights,rng)
	local limit=math.min(available,capacity);local total=0
	for count,weight in pairs(weights) do
		if type(count)=="number" and count%1==0 and count>=1 and count<=limit and type(weight)=="number" and weight>0 and weight<math.huge then total+=weight end
	end
	if total==0 then return 0 end
	local roll=rng:NextNumber(0,total);local last=0
	for count=1,limit do
		local weight=weights[count]
		if type(weight)=="number" and weight>0 and weight<math.huge then
			last=count;roll-=weight;if roll<0 then return count end
		end
	end
	return last
end
function D.Queue(players,states,rng)
	local queue=D.Shuffle(players,rng)
	-- Preserve existing longest-waited participation priority, randomize only ties.
	table.sort(queue,function(a,b)return states[a].Participated<states[b].Participated end)
	return queue
end
function D.Exits(spawn,exits,opposites,minDistance)
	local result={}
	for _,exit in ipairs(exits) do
		if exit.Enabled~=false and not exit.Interior and not exit.Guaranteed and
			(spawn.Interior and (exit.Position-spawn.Position).Magnitude>=minDistance or
			(not spawn.Interior and opposites[spawn.Region]~=nil and exit.Region==opposites[spawn.Region])) then
			table.insert(result,exit)
		end
	end
	return result
end
function D.Extraction(candidates,usage,rng)
	local choices={};local least=math.huge
	for _,exit in ipairs(candidates) do
		local used=usage[exit.Id] or 0
		if used<least then choices={};least=used end
		if used==least then table.insert(choices,exit) end
	end
	return #choices>0 and choices[rng:NextInteger(1,#choices)] or nil
end
function D.Allocate(count,exterior,interior,chance,rng,safetyDistance)
	if count<=0 then return {} end
	local candidates=D.Shuffle(exterior,rng);local result={}
	for _,spawn in ipairs(candidates) do
		local safe=true
		for _,other in ipairs(result) do if (spawn.Position-other.Position).Magnitude<safetyDistance then safe=false;break end end
		if safe then table.insert(result,spawn) end
		if #result==count then break end
	end
	if #result~=count then return nil end
	-- This roll is independent of Count. One interior replaces one exterior slot.
	if rng:NextNumber(0,1)<chance and #interior>0 and count>0 then
		local slot=rng:NextInteger(1,count)
		for _,spawn in ipairs(D.Shuffle(interior,rng)) do
			local safe=true
			for i,other in ipairs(result) do if i~=slot and (spawn.Position-other.Position).Magnitude<safetyDistance then safe=false;break end end
			if safe then result[slot]=spawn;break end
		end
	end
	return D.Shuffle(result,rng)
end
return D
