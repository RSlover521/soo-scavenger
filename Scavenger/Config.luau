-- ReplicatedStorage.Scavenger.Config: balancing and map coordinates live here.
local C = {
	RoundSeconds = 600, IntermissionSeconds = 15, ResultsSeconds = 10,
	SpawnSafetyDistance = 65, MaxPlayersPerRound = 4, LateJoinCutoff = 60,
	CarryLimit = 24, -- Backpack slots; every scavenged item occupies one slot.
	DiscardDroppedItems = true, -- false disables manual drops until world drops are implemented.
	InteractDistance = 10, SearchSeconds = 1.2, ExtractSeconds = 6,
	DataStoreName = "SOO_Scavenger_v1", LeaseSeconds = 180,
	Economy = {
		CurrencyName = "Scavenger Cash", StartingCash = 0,
		MaxCash = 9007199254740991, -- largest exact integer; reject overflow, never truncate a payout.
		WeaponPrices = {["AK-47"]=50000, MP5=65000, Sniper=150000},
	},
	LobbyPlaceId = 131140113742026,
	WaitingPosition = Vector3.new(-0.842, 124, 84.499),
	Items = {
		copper = {Name="Copper Wire", Value=900, Kind="Valuable"},
		watch = {Name="Pocket Watch", Value=1600, Kind="Valuable"},
		camera = {Name="Vintage Camera", Value=3200, Kind="Valuable"},
		medal = {Name="Silver Medal", Value=4800, Kind="Valuable"},
		chain = {Name="Gold Chain", Value=7500, Kind="Valuable"},
		trophy = {Name="School Trophy", Value=12000, Kind="Valuable"},
		gem = {Name="Cut Sapphire", Value=24000, Kind="Valuable"},
		bandage = {Name="Field Bandage", Value=300, Kind="Medical", Heal=30},
		medkit = {Name="First Aid Kit", Value=1800, Kind="Medical", Heal=65},
	},
	LootTables = {
		Perimeter = {Rolls=2, Entries={{"copper",55},{"watch",30},{"camera",15}}},
		School = {Rolls=3, Entries={{"watch",35},{"camera",30},{"medal",25},{"chain",10}}},
		HighValue = {Rolls=3, Entries={{"medal",25},{"chain",35},{"trophy",30},{"gem",10}}},
		Medical = {Rolls=2, Entries={{"bandage",80},{"medkit",20}}},
	},
	-- Ground-height coordinates, sampled against the existing imported school geometry.
	Spawns = {
		{Name="Northwest Walk", Position=Vector3.new(-300,-129.3114,60), Yaw=-90},
		{Name="Southwest Walk", Position=Vector3.new(-300,-129.3115,380), Yaw=-90},
		{Name="Northeast Parking", Position=Vector3.new(300,-130.6681,60), Yaw=90},
		{Name="Southeast Service Road", Position=Vector3.new(310,-130.6681,370), Yaw=90},
	},
	Containers = {
		{Id="C01",Area="Northwest Walk",Position=Vector3.new(-300,-129.3114,95),Table="Perimeter"},
		{Id="C02",Area="Southwest Walk",Position=Vector3.new(-300,-129.3115,345),Table="Perimeter"},
		{Id="C03",Area="North Parking",Position=Vector3.new(300,-130.6681,95),Table="Perimeter"},
		{Id="C04",Area="Service Road",Position=Vector3.new(310,-130.6681,335),Table="Perimeter"},
		{Id="C05",Area="West Courts",Position=Vector3.new(-430,-130.6681,205),Table="Perimeter"},
		{Id="C06",Area="East Walk",Position=Vector3.new(330,-129.3115,230),Table="Perimeter"},
		{Id="C07",Area="North Entrance",Position=Vector3.new(-145,-129.3115,110),Table="School"},
		{Id="C08",Area="South Entrance",Position=Vector3.new(-145,-129.3115,355),Table="School"},
		{Id="C09",Area="Ground Hall",Position=Vector3.new(-100,-125.2415,235),Table="School"},
		{Id="C10",Area="West Classroom",Position=Vector3.new(-210,-125.2415,170),Table="School"},
		{Id="C11",Area="Upper Hall",Position=Vector3.new(-100,-105.8413,235),Table="HighValue"},
		{Id="C12",Area="Upper West Hall",Position=Vector3.new(-180,-105.8413,235),Table="HighValue"},
		{Id="M01",Area="North First Aid",Position=Vector3.new(-170,-129.3115,110),Table="Medical"},
		{Id="M02",Area="South First Aid",Position=Vector3.new(-170,-127.9549,355),Table="Medical"},
	},
	Extractions = {
		{Name="COURT EXIT",Position=Vector3.new(-430,-130.6681,260)},
		{Name="EAST EXIT",Position=Vector3.new(330,-129.3115,265)},
	},
}
return C
