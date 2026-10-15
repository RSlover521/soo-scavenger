-- Pure encounter rules shared by the server implementation and deterministic tests.
local P={}
function P.MaxHealth(c,players)
	return math.floor(c.BaseHealth*(1+c.HealthPerExtraPlayer*(math.clamp(players,1,c.MaxScaledPlayers)-1)))
end
function P.Phase(c,health,maximum,previous)
	if previous==2 or (health>0 and health<=maximum*c.Phase2Threshold) then return 2 end
	return 1
end
function P.Eligible(c,entry,maximum,now,active,distance)
	return active and distance<=c.EncounterRadius and entry~=nil and
		entry.Damage>=maximum*c.ContributionFraction and now-entry.LastHit<=c.ContributionFreshSeconds
end
function P.Ratio(health,maximum)
	if maximum<=0 then return 0 end
	return math.clamp(health/maximum,0,1)
end
return P
