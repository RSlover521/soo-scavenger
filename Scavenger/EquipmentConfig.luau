-- Stable IDs are stored in player profiles. Keep retired definitions with Available=false.
local E = {
	Default = {Backpack="pack_starter", Gear="gear_basic"},
	Slots = {"Backpack", "Gear"},
	Stats = {{Id="BonusHealth", Label="Max health", Unit=" HP"}},
	Items = {
		pack_starter = {
			Name="Starter Backpack", Category="Backpack", Slot="Backpack", Tier=1,
			Description="A compact field pack with a canvas flap and a single utility pouch.",
			Rarity="Common", Icon="pack_starter", Model="pack_starter",
			BuyPrice=0, SellValue=0, Capacity=24, Stats={}, Available=true,
		},
		pack_explorer = {
			Name="Explorer Backpack", Category="Backpack", Slot="Backpack", Tier=2,
			Description="A tall expedition pack with two external pods and a top roll.",
			Rarity="Uncommon", Icon="pack_explorer", Model="pack_explorer",
			BuyPrice=15000, SellValue=7500, Capacity=32, Stats={}, Available=true,
		},
		pack_advanced = {
			Name="Advanced Backpack", Category="Backpack", Slot="Backpack", Tier=3,
			Description="A wide cargo frame with rigid rails and three modular compartments.",
			Rarity="Rare", Icon="pack_advanced", Model="pack_advanced",
			BuyPrice=45000, SellValue=22500, Capacity=40, Stats={}, Available=true,
		},
		gear_basic = {
			Name="Basic Gear", Category="Protective Gear", Slot="Gear", Tier=1,
			Description="A light field harness with a small energy core.",
			Rarity="Common", Icon="gear_basic", Model="gear_basic",
			BuyPrice=0, SellValue=0, Stats={BonusHealth=5}, Available=true,
		},
		gear_reinforced = {
			Name="Reinforced Gear", Category="Protective Gear", Slot="Gear", Tier=2,
			Description="A segmented energy shell with reinforced shoulder modules.",
			Rarity="Uncommon", Icon="gear_reinforced", Model="gear_reinforced",
			BuyPrice=20000, SellValue=10000, Stats={BonusHealth=15}, Available=true,
		},
		gear_advanced = {
			Name="Advanced Gear", Category="Protective Gear", Slot="Gear", Tier=3,
			Description="A high-output energy shell with swept plates and twin side emitters.",
			Rarity="Rare", Icon="gear_advanced", Model="gear_advanced",
			BuyPrice=60000, SellValue=30000, Stats={BonusHealth=30}, Available=true,
		},
	},
}

return E
