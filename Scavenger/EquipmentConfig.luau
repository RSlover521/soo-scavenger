-- Stable IDs are stored in player profiles. Keep retired definitions with Available=false.
local C = require(game.ReplicatedStorage.Scavenger.Config)
local E = {
	BackpackReferencePrice = 5400,
	-- No multiplier means no direct purchase. Ownership and equipment remain valid.
	BackpackMultipliers = {Common=1, Uncommon=8/3, Rare=25/3, Epic=200/9, Legendary=50, Mythic=75},
	EternalTraits = {},
	Default = {Backpack=false, Gear="gear_basic"},
	Slots = {"Backpack", "Gear"},
	Stats = {{Id="BonusHealth", Label="Max health", Unit=" HP"}},
	Items = {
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

-- Follow the shared eight-tier order, independently of weapon availability.
local packs = {
	{Id="pack_starter", Name="Starter Backpack", Extra=12, Sell=0},
	{Id="pack_explorer", Name="Explorer Backpack", Extra=20, Sell=7500},
	{Id="pack_advanced", Name="Advanced Backpack", Extra=28, Sell=22500},
	{Id="pack_epic", Extra=36},
	{Id="pack_legendary", Extra=52},
	{Id="pack_mythic", Extra=68},
	{Id="pack_divine", Extra=84},
	{Id="pack_eternal", Extra=84},
}
for tier,pack in ipairs(packs) do
	local rarity=C.Weapons.Tiers[tier].Name
	local multiplier=E.BackpackMultipliers[rarity]
	local price=multiplier and math.round(E.BackpackReferencePrice*multiplier)
	local model=pack.Name and pack.Id or "pack_advanced"
	local total=C.CarryLimit+pack.Extra
	E.Items[pack.Id]={
		Name=pack.Name or rarity.." Backpack", Category="Backpack", Slot="Backpack", Tier=tier,
		Description=string.format("Adds %d slots to your base %d. Holds %d items in total.",pack.Extra,C.CarryLimit,total),
		Rarity=rarity, Icon=model, Model=model, BuyPrice=price,
		SellValue=pack.Sell or (price and math.floor(price/2) or 0),
		AdditionalCapacity=pack.Extra, Capacity=total, Stats={}, Available=true,
		Traits=rarity=="Eternal" and E.EternalTraits or nil,
	}
end

return E
