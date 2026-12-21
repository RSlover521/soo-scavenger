-- Server only. Order defines the global level ranges.
return {
	Tiers = {
		{Name="Rookie",     Rarity="Common",    Count=5,  Cost=100},
		{Name="Scout",      Rarity="Uncommon",  Count=5,  Cost=500},
		{Name="Specialist", Rarity="Rare",      Count=10, Cost=1500},
		{Name="Veteran",    Rarity="Epic",      Count=10, Cost=5000},
		{Name="Elite",      Rarity="Legendary", Count=10, Cost=10000},
		{Name="Hero",       Rarity="Mythic",    Count=20, Cost=25000},
		{Name="Legend",     Rarity="Divine",    Count=20, Cost=50000},
		{Name="Godly",      Rarity="Eternal",   Count=20, Cost=100000},
	},
	Rewards = {CashPerXP=1000, Regular=5, Boss=20, Player=50},
}
