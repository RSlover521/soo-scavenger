-- Server-only one-time milestones. Zero Cash preserves the existing economy;
-- recognition is shown in the objective HUD and extraction results.
-- Optional Cash rewards are bounded to one existing bandage purchase per milestone.
return {
	MaxRewardCash = 750,
	Definitions = {
		{Id="SearchThree", Metric="Opened", Text="Search 3 different loot chests in one round.", Target=3, RewardCash=0},
		{Id="CollectThree", Metric="Collected", Text="Collect 3 loot items from chests in one round.", Target=3, RewardCash=0},
		{Id="ExtractLoot", Metric="Extracted", Text="Extract successfully with at least 1 scavenged item.", Target=1, RewardCash=0},
	},
}
