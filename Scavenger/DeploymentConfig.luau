-- ServerScriptService.Scavenger.DeploymentConfig. Never replicate spawn metadata.
-- Positions are ground height. LegacyName preserves existing manually placed starts/exits.
return {
	OppositeRegions = {West="East",East="West"},
	Spawns = {
		{Id="west-north",LegacyName="Start1",Region="West",Interior=false,Enabled=true,Position=Vector3.new(-300,-129.3114,60),Yaw=-90},
		{Id="west-south",LegacyName="Start2",Region="West",Interior=false,Enabled=true,Position=Vector3.new(-300,-129.3115,380),Yaw=-90},
		{Id="east-north",LegacyName="Start3",Region="East",Interior=false,Enabled=true,Position=Vector3.new(300,-130.6681,60),Yaw=90},
		{Id="east-south",LegacyName="Start4",Region="East",Interior=false,Enabled=true,Position=Vector3.new(310,-130.6681,370),Yaw=90},
		-- Ground hall, away from the caches. Must pass live floor/clearance/path checks.
		{Id="school-hall",Region="School",Interior=true,Enabled=true,Position=Vector3.new(-100,-125.2415,195),Yaw=0,
			EscapePosition=Vector3.new(-145,-126.3115,110)},
	},
	Extractions = {
		{Id="court-exit",LegacyName="Exit1",Name="COURT EXIT",Region="West",Interior=false,Enabled=true,Position=Vector3.new(-430,-130.6681,260)},
		{Id="east-exit",LegacyName="Exit2",Name="EAST EXIT",Region="East",Interior=false,Enabled=true,Position=Vector3.new(330,-129.3115,265)},
		{Id="roof-exit",Name="ROOF EXIT",Guaranteed=true,Enabled=true,Position=Vector3.new(-230,-68.7411,237)},
	},
}
