-- Server-only ground positions in the authored school; never rebuild the map.
return {
	Enabled=true, Population=6, MaxPopulation=8,
	Health=80, Damage=5, AttackCooldown=1.8, AttackRange=4, AttackWindup=0.4,
	DetectionRadius=30, PursuitDistance=50, PatrolSpeed=8, ChaseSpeed=10,
	TickSeconds=0.25, ScanSeconds=0.75, AlertSeconds=0.8, LoseSightSeconds=4,
	RoundGrace=12, SpawnGrace=5, SpawnInterval=3, RespawnSeconds=60, MaxSpawnsPerSlotPerRound=3,
	PathInterval=2, GlobalPathInterval=0.5, PathTimeout=6,
	WaypointTimeout=4, StuckSeconds=3, RetrySeconds=4, MaxFailures=3, ReturnTimeout=15,
	PauseMin=2, PauseMax=5, MaxChaseSeconds=20,
	PlayerClearance=32, ChestClearance=13, SpawnClearance=38, ExtractionClearance=35,
	AgentRadius=2, AgentHeight=5, GroundTolerance=1, MaxWaypoints=80,
	-- Radius is the patrol square; combat/return paths use the separate 50-stud home leash.
	Areas={
		{Id="west-classroom",Home=Vector3.new(-190,-125.2415,170),Radius=12},
		{Id="north-hall",Home=Vector3.new(-66,-125.2415,170),Radius=15},
		{Id="central-room",Home=Vector3.new(20,-125.2415,170),Radius=16},
		{Id="east-hall",Home=Vector3.new(110,-125.2415,230),Radius=20},
		{Id="south-hall",Home=Vector3.new(-100,-125.2415,290),Radius=17},
		{Id="west-hall",Home=Vector3.new(-130,-125.2415,230),Radius=14},
		{Id="central-hall",Home=Vector3.new(20,-125.2415,230),Radius=15},
		{Id="east-room",Home=Vector3.new(170,-125.2415,200),Radius=12},
	},
}
