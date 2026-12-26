-- ReplicatedStorage.Scavenger.Config: balancing and map coordinates live here.
local C = {
	RoundSeconds = 600, IntermissionSeconds = 15, ResultsSeconds = 10,
	SpawnSafetyDistance = 65, MaxPlayersPerRound = 4, LateJoinCutoff = 60,
	SpawnSettings = {
		PlayerCountWeights = {[1]=5,[2]=20,[3]=50,[4]=25},
		InteriorSpawnChance = 0.05,
		InteriorExtractionMinDistance = 180,
		InteriorLootMinDistance = 30,
		-- Privacy invariants: these may not be disabled in Scavenger.
		HideSpawnMarkers = true, PersonalExtractionMarkers = true,
	},
	CarryLimit = 12, -- Base slots without equipment; every scavenged item occupies one slot.
	Marketplace = {
		MaxQuantity=24, RequestInterval=0.3, ConfirmCost=10000,
		-- One pack occupies one existing backpack slot, even when partially used.
		-- Prices are per PACK; medical quantities are single items. Sell prices reference Items.Value.
		Catalog = {
			bandage={BuyPrice=750,Category="Medical"}, medkit={BuyPrice=4500,Category="Medical"},
			ammo_deagle={BuyPrice=600,Category="Ammo"}, ammo_ak={BuyPrice=1200,Category="Ammo"},
			ammo_mp5={BuyPrice=1500,Category="Ammo"}, ammo_sniper={BuyPrice=2500,Category="Ammo"},
		},
		StarterLoaded={Deagle=7}, -- One-time profile migration; respawns never refill weapons.
	},
	DiscardDroppedItems = true, -- false disables manual drops until world drops are implemented.
	InteractDistance = 10, ChestSearchSeconds = 4, SearchSeconds = 1.2, ExtractSeconds = 6,
	DataStoreName = "SOO_Scavenger_v1", LeaseSeconds = 180,
	Economy = {
		CurrencyName = "STASH Cash", StartingCash = 0,
		MaxCash = 9007199254740991, -- largest exact integer; reject overflow, never truncate a payout.
		-- A missing Rare reference excludes the family from cash sales.
		WeaponMultipliers = {Common=0.10, Uncommon=0.32, Rare=1, Epic=10/3, Legendary=25/3},
		RareWeaponPrices = {Deagle=33750, ["AK-47"]=50000, MP5=65000, Sniper=150000},
	},
	WaitingPosition = Vector3.new(-0.842, 124, 84.499),
	-- Presentation only. This built-in placeholder is already used by the Blaster UI.
	ItemPresentation = {PlaceholderImage="rbxasset://textures/ui/GuiImagePlaceholder.png"},
	Boss = {
		Enabled=true, Name="WASTELAND COMMANDER",
		-- Ground position; an optional ScavengerMap.BossSpawn Part overrides this.
		SpawnPosition=Vector3.new(-380,-130.6681,185), SpawnYaw=90,
		CoverEnabled=true, CoverSize=Vector3.new(11,5,2),
		CoverOffsets={Vector3.new(-22,0,-20),Vector3.new(22,0,-20),Vector3.new(-22,0,22),Vector3.new(22,0,22)},
		BaseHealth=2600, HealthPerExtraPlayer=0.45, MaxScaledPlayers=4,
		WalkSpeed=12, Phase2Speed=14, DetectionRadius=110, TerritoryRadius=155,
		EncounterRadius=165, SpawnSafetyRadius=18, RespawnSeconds=120,
		TickSeconds=0.15, ScanSeconds=0.6, ReactionSeconds=0.9,
		LoseSightSeconds=8, DisengageSeconds=12, ReturnTimeout=18,
		PathInterval=1.5, WaypointTimeout=3, UnreachableSeconds=7, RetryTargetSeconds=10,
		WeaponName="Commander Heavy Rifle",
		-- Three times the previous 16 damage. Cover/warnings remain essential.
		WeaponRange=130, PreferredRange=58, Damage=48, SpreadDegrees=1.8,
		BurstShots=4, ShotInterval=0.22, BurstPause=2, Phase2Pause=1.6,
		-- Normal rounds prepare the next aim after firing; marked volleys stay fixed.
		AimSeconds=0.8, MagazineSize=24, ReloadSeconds=3.8,
		RepositionSeconds=1.5, RepositionDistance=12,
		Phase2Threshold=0.4, PhaseTransitionSeconds=2.5,
		VolleyCooldown=14, VolleyWarning=1.8, VolleyShots=5, VolleySpreadDegrees=1.2,
		ContributionFraction=0.01, ContributionFreshSeconds=45,
		RewardBaseline={trophy=1,chain=1,medkit=1}, RewardTable="Commander",
	},
	-- Name is the existing display name; Value remains the authoritative sell price.
	-- Image contains only real uploaded image IDs. Empty images use the placeholder. Rarity is optional;
	-- the original supplies and salvage stay neutral. Weapon entries are generated below.
	Items = {
		ammo_deagle={Name="Deagle Ammo Pack",Value=240,Kind="Ammo",Weapon="Deagle",Rounds=14,Magazine=7,Image="rbxassetid://89403376369379",
			Description="14 rounds for the Deagle. One backpack slot. Partial packs remain until empty; loaded rounds stay in the weapon."},
		ammo_ak={Name="AK-47 Ammo Pack",Value=480,Kind="Ammo",Weapon="AK-47",Rounds=30,Magazine=30,Image="rbxassetid://116730624728368",
			Description="30 rounds for the AK-47. One backpack slot. Reloads transfer only the rounds needed."},
		ammo_mp5={Name="MP5 Ammo Pack",Value=600,Kind="Ammo",Weapon="MP5",Rounds=30,Magazine=30,Image="rbxassetid://82517591051119",
			Description="30 rounds for the MP5. One backpack slot. Each trigger shot uses one round, including its existing four rays."},
		ammo_sniper={Name="Sniper Ammo Pack",Value=1000,Kind="Ammo",Weapon="Sniper",Rounds=5,Magazine=1,Image="rbxassetid://111075265753363",
			Description="5 rounds for the Sniper. One backpack slot. Each reload moves one round into the weapon."},
		copper = {Name="Copper Wire", Value=900, Kind="Valuable", Image="rbxassetid://104540489450360",
			Description="Pulled from something that no longer works. The wire would like to blame the other parts."},
		watch = {Name="Pocket Watch", Value=1600, Kind="Valuable", Image="rbxassetid://128257977982034",
			Description="A little dignity on a very small chain. Checking it makes being late look intentional."},
		camera = {Name="Vintage Camera", Value=3200, Kind="Valuable", Image="rbxassetid://73013275453905",
			Description="Built to capture memories. Its last owner apparently forgot this one."},
		medal = {Name="Silver Medal", Value=4800, Kind="Valuable", Image="rbxassetid://72963086868766",
			Description="Proof that someone almost won. Second place is looking surprisingly profitable."},
		chain = {Name="Gold Chain", Value=7500, Kind="Valuable", Image="rbxassetid://80399627608512",
			Description="A tasteful way to announce you have valuables. Subtlety was sold separately."},
		trophy = {Name="Research Award", Value=12000, Kind="Valuable", Image="rbxassetid://79379319837636",
			Description="Alderbank's annual award for applied research, left in a display cabinet after the facility closed."},
		gem = {Name="Cut Sapphire", Value=24000, Kind="Valuable", Image="rbxassetid://86272928927543",
			Description="Blue, polished, and remarkably bad at staying unnoticed. Keep your admiration brief."},
		bandage = {Name="Field Bandage", Value=300, Kind="Medical", Heal=30, Image="rbxassetid://95073179036374",
			Description="Practical cloth for impractical situations. A small vote of confidence in your next decision."},
		medkit = {Name="First Aid Kit", Value=1800, Kind="Medical", Heal=65, Image="rbxassetid://140431589739741",
			Description="Someone packed for an emergency. Thoughtful of them to leave it for yours."},
	},
	LootChestTitles = {
		Perimeter = "low value loot",
		School = "medium value loot",
		HighValue = "high value loot",
		Medical = "Medical Supplies",
	},
	LootTables = {
		Commander = {Rolls=3, Entries={{"chain",40},{"trophy",40},{"gem",20}}},
		Perimeter = {Rolls=2, Entries={{"copper",55},{"watch",30},{"camera",15}}},
		School = {Rolls=3, Entries={{"watch",35},{"camera",30},{"medal",25},{"chain",10}}},
		HighValue = {Rolls=3, Entries={{"medal",25},{"chain",35},{"trophy",30},{"gem",10}}},
		Medical = {Rolls=2, Entries={{"bandage",80},{"medkit",20}}},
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
		{Id="C10",Area="West Research Workspace",Position=Vector3.new(-210,-125.2415,170),Table="School"},
		{Id="C11",Area="Upper Hall",Position=Vector3.new(-100,-105.8413,235),Table="HighValue"},
		{Id="C12",Area="Upper West Hall",Position=Vector3.new(-180,-105.8413,235),Table="HighValue"},
		{Id="M01",Area="North First Aid",Position=Vector3.new(-170,-129.3115,110),Table="Medical"},
		{Id="M02",Area="South First Aid",Position=Vector3.new(-170,-127.9549,355),Table="Medical"},
	},
}
-- Bare template IDs are the permanent Epic IDs. Never parse a client suffix:
-- the generated registry is the complete allowlist for all item boundaries.
local W = {
	Tiers = {
		{Name="Common", Prefix="Damaged"},
		{Name="Uncommon", Prefix="Repaired"},
		{Name="Rare", Prefix="Unscathed"},
		{Name="Epic", Prefix="Intact"},
		{Name="Legendary", Prefix="Improved"},
		{Name="Mythic", Prefix="Polished"},
		{Name="Divine", Prefix="Refined"},
		{Name="Eternal", Prefix="Special", Unique=true},
	},
	Ranges = {Deagle={1,4}, ["AK-47"]={1,8}, MP5={1,8}, Sniper={3,8}},
	Variants = {},
	-- Sparse Tool attribute overrides by family and tier. Empty inherits the
	-- actual source Tool, including StarterPack.Deagle, without rounding.
	Attributes = {Deagle={}, ["AK-47"]={}, MP5={}, Sniper={}},
	EternalTraits = {["AK-47"]={}, MP5={}, Sniper={}},
}
C.Weapons=W
local ammoByWeapon={}
-- The original pack IDs permanently denote Normal. Counts, loot records and
-- partial packs therefore migrate by lookup, without rewriting any profile.
local A = {
	Tiers = {
		{Name="Common", Prefix="Corroded", Market=true, Modifiers={}},
		{Name="Uncommon", Prefix="Normal", Market=true, Modifiers={}},
		{Name="Rare", Prefix="Enhanced", Market=true, Modifiers={}},
		{Name="Epic", Prefix="Augmented", Market=true, Modifiers={}},
		{Name="Legendary", Prefix="Superior", Market=false, Modifiers={}, Effects={}},
	},
	Variants = {},
}
C.Ammo=A
for base,pack in pairs(table.clone(C.Items)) do
	if pack.Kind~="Ammo" then continue end
	ammoByWeapon[pack.Weapon]=pack
	local offer=assert(C.Marketplace.Catalog[base])
	for order,tier in ipairs(A.Tiers) do
		local id=if tier.Name=="Uncommon" then base else base..":"..tier.Name
		assert(id==base or not C.Items[id])
		local variant=table.clone(pack)
		variant.Id=id
		variant.Base=base
		variant.Rarity=tier.Name
		variant.Order=order
		variant.Market=tier.Market
		variant.Name=tier.Prefix.." "..pack.Name
		variant.Description=tier.Prefix.." ("..tier.Name.."). "..pack.Description
		A.Variants[id]=variant
		C.Items[id]=variant
		C.Marketplace.Catalog[id]=if tier.Market then table.clone(offer) else nil
	end
end

function C.IsPersistentSupply(id)
	return C.Marketplace.Catalog[id]~=nil or A.Variants[id]~=nil
end

function C.IsMarketItem(id)
	local ammo=A.Variants[id]
	return C.Items[id]~=nil and not W.Variants[id] and (not ammo or ammo.Market)
end

for order,tier in ipairs(W.Tiers) do
	tier.Order=order
	for base,range in pairs(W.Ranges) do
		if order<range[1] or order>range[2] then continue end
		local id=if tier.Name=="Epic" then base else base..":"..tier.Name
		local attributes=W.Attributes[base][tier.Name] or {}
		local name=tier.Prefix.." "..base
		local variant={
			Id=id, Base=base, Kind="Weapon", Name=name, Label=name.." · "..tier.Name,
			Image=ammoByWeapon[base].Image, Attributes=attributes,
			Magazine=attributes.magazineSize or ammoByWeapon[base].Magazine,
			Rarity=tier.Name, Order=order, Value=0, Traits=tier.Unique and W.EternalTraits[base],
			Description="Select one owned variant per weapon in your lobby backpack. Variants share reserve ammunition.",
		}
		assert(not C.Items[id])
		W.Variants[id]=variant
		C.Items[id]=variant
	end
end

function W.Price(id)
	local v=W.Variants[id]
	if not v then return nil end
	local reference=C.Economy.RareWeaponPrices[v.Base]
	local multiplier=C.Economy.WeaponMultipliers[v.Rarity]
	if reference and multiplier then return math.round(reference*multiplier) end
	return nil
end

function W.Owns(owned,id)
	return W.Variants[id]~=nil and (id=="Deagle" or owned[id]==true)
end

-- Additive, deterministic migration. Legacy IDs win unless explicitly changed.
function W.Loadout(owned,selected)
	local result={Deagle="Deagle"}
	for id,yes in pairs(owned) do
		local v=W.Variants[id]
		if yes and v then
			local prior=W.Variants[result[v.Base]]
			if not prior or id==v.Base or (prior.Id~=v.Base and prior.Order<v.Order) then
				result[v.Base]=id
			end
		end
	end
	for base,id in pairs(selected or {}) do
		if W.Owns(owned,id) and W.Variants[id].Base==base then result[base]=id end
	end
	return result
end

function W.Configure(tool,id)
	local v=W.Variants[id]
	if not v or tool.Name~=v.Base then return false end
	for key,value in pairs(v.Attributes) do tool:SetAttribute(key,value) end
	tool:SetAttribute("WeaponId",id)
	tool:SetAttribute("WeaponRarity",v.Rarity)
	tool.ToolTip=v.Label
	return true
end
return C
