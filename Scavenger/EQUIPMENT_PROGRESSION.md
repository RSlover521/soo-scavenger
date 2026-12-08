# Backpack and protective gear progression V1

The Supply Exchange's **Gear** tab uses the same Cash balance, request sequence,
and profile lease as supply purchases. Open it from the safe-area trader, the
lobby's **Gear** button, or **View equipment** in the backpack. The expanded
catalog shows each item's price, rarity, tier, ownership, equipped status and
stat changes relative to the equipped item in the same slot. The existing
weapon shop is accessible from the Gear tab.

## Starting balance

| Definition ID | Item | Tier | Rarity | Slots or bonus HP | Buy / sell Cash |
| --- | --- | ---: | --- | ---: | ---: |
| `pack_starter` | Starter Backpack | 1 | Common | 24 slots | Granted |
| `pack_explorer` | Explorer Backpack | 2 | Uncommon | 32 slots | 15,000 / 7,500 |
| `pack_advanced` | Advanced Backpack | 3 | Rare | 40 slots | 45,000 / 22,500 |
| `gear_basic` | Basic Gear | 1 | Common | +5 HP | Granted |
| `gear_reinforced` | Reinforced Gear | 2 | Uncommon | +15 HP | 20,000 / 10,000 |
| `gear_advanced` | Advanced Gear | 3 | Rare | +30 HP | 60,000 / 30,000 |

Prices and stats are provisional. Starter items are permanent entitlements.
Purchased equipment can be resold after switching or unequipping. The backpack
slot always has an item equipped. The gear slot can be empty. Changing gear
preserves the current health percentage and the bonus is applied on spawn.
Equipment changes and equipment commerce require safe-area access between
deployments. Owned equipment stays with the profile through death and extraction.

## Registry and profile

[`EquipmentConfig.luau`](EquipmentConfig.luau) defines stable IDs, slot, category,
tier, presentation, availability, prices and stats. The server resolves equipment
values from that registry and derives capacity for loot transfers, Commander
caches and supply purchases. Gear and backpacks use profile entitlements.
The existing ledger remains responsible for carried items and secured stash.

The `SOO_Scavenger_v1` DataStore advances to profile `Version = 4` and adds
`Equipment = { Owned = { [definitionId] = true }, Equipped = { Backpack = id, Gear = id | false } }`.
Existing profiles receive the two defaults. `false` preserves an intentionally
empty gear slot. Missing, retired, unowned, or wrong-slot equipped IDs fall
back to the slot default. Retired entitlements remain in the saved profile.
Valid carried supplies above the resulting capacity stay in the inventory.
Players can free space or equip a larger pack before taking or buying more
supplies. The same leased write saves balance, ownership and equipment together.
Studio continues to use session-only profiles.

## Register another tier

1. Add a unique stable ID under `EquipmentConfig.Items`. Use slot `Backpack` or
   `Gear`, set the tier, description, rarity, availability, buy and sell prices,
   and populate `Stats`. Backpack entries also supply `Capacity`. Gear can set
   `Stats.BonusHealth`.
2. Add a matching design in [`EquipmentAssets.luau`](EquipmentAssets.luau) and
   assign its reference to `Model` and `Icon` for the matching viewport icon.
   Use `Available = false` to retire a definition while keeping its stable ID.
3. Run `python Scavenger/tests/run.py --luau <path-to-luau>`. For an isolated
   Studio place, install the script dependencies in
   [`tools/requirements.txt`](tools/requirements.txt) and run
   `python Scavenger/tools/sync_place.py --equipment-only --write --output "Equipment QA.rbxl"`.
   Once the shared Studio editor is ready for integration, omit `--output` to
   apply the same scoped sync to the current root place.

The stock catalogue, comparison, validation and persistence use slot and
definition data, so additional tiers use the same paths.
