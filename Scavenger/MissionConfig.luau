-- Server-owned registry. Stable IDs are save keys; never reuse one for a new mission.
local C={}
C.Tiers={
	{Name="Common",Min=100,Max=999},
	{Name="Uncommon",Min=1000,Max=4999},
	{Name="Rare",Min=5000,Max=19999},
	{Name="Epic",Min=20000,Max=99999},
	{Name="Mythic",Min=100000,Max=1000000},
}
-- Fabled is reserved for future design; no reward currently classifies as Fabled.
function C.Rarity(amount)
	for _,tier in ipairs(C.Tiers) do if amount>=tier.Min and amount<=tier.Max then return tier.Name end end
	error("Mission reward outside configured tiers")
end
C.Definitions={
	{Id="first_discovery",Name="First Discovery",Description="Successfully search one loot chest.",Objective="ChestSearch",Target=1,Reward=500},
	{Id="treasure_hunter",Name="Treasure Hunter",Description="Search three loot chests.",Objective="ChestSearch",Target=3,Reward=750},
	{Id="first_payday",Name="First Payday",Description="Successfully extract carrying at least one loot item.",Objective="ExtractLoot",Target=1,Reward=1500},
	{Id="careful_scavenger",Name="Careful Scavenger",Description="Extract with at least $5,000 of loot in a single extraction.",Objective="ExtractValue",MinimumValue=5000,Target=1,Reward=2000},
	{Id="experienced_explorer",Name="Experienced Explorer",Description="Successfully extract three times.",Objective="Extraction",Target=3,Reward=3000},
}
return C
