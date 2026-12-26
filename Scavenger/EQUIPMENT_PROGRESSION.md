# Backpack and protective gear progression V1

The Supply Exchange's **Gear** tab uses the same Cash balance, request sequence,
and profile lease as supply purchases. Open it from the safe-area trader, the
lobby's **Gear** button, or **View equipment** in the backpack. The expanded
catalog shows each item's price, rarity, tier, ownership, equipped status and
stat changes relative to the equipped item in the same slot. The existing
weapon shop is accessible from the Gear tab.

## Storage and pricing

Players start with 12 slots and Basic Gear. Both slots can be empty.
Purchases grant ownership. Players choose when to equip a pack.
Slots below include the 12 base slots.


| Definition ID | Item | Tier | Rarity | Slots or bonus HP | Buy / sell Cash |
| --- | --- | ---: | --- | ---: | ---: |
| `pack_starter` | Starter Backpack | 1 | Common | 24 slots | 5,400 / — |
| `pack_explorer` | Explorer Backpack | 2 | Uncommon | 32 slots | 14,400 / 7,500 |
| `pack_advanced` | Advanced Backpack | 3 | Rare | 40 slots | 45,000 / 22,500 |
| pack_epic | Epic Backpack | 4 | Epic | 48 slots | 120,000 / 60,000 |
| pack_legendary | Legendary Backpack | 5 | Legendary | 64 slots | 270,000 / 135,000 |
| pack_mythic | Mythic Backpack | 6 | Mythic | 80 slots | 405,000 / 202,500 |
| pack_divine | Divine Backpack | 7 | Divine | 96 slots | Unavailable |
| pack_eternal | Eternal Backpack | 8 | Eternal | 96 slots | Unavailable |
| `gear_basic` | Basic Gear | 1 | Common | +5 HP | Granted |
| `gear_reinforced` | Reinforced Gear | 2 | Uncommon | +15 HP | 20,000 / 10,000 |
| `gear_advanced` | Advanced Gear | 3 | Rare | +30 HP | 60,000 / 30,000 |

The server rounds the product of BackpackReferencePrice and the rarity
multiplier in EquipmentConfig. Missing multipliers disable direct purchases.
The original three packs retain their resale values. New purchasable tiers
resell for half their price. The Eternal traits table is empty.

Changing gear preserves the current health percentage and the bonus is applied on spawn.
Equipment changes and equipment commerce require safe-area access between
deployments. Owned equipment stays with the profile through death and extraction.

## Registry and profile

[`EquipmentConfig.luau`](EquipmentConfig.luau) defines stable IDs, slot, category,
tier, presentation, availability, prices and stats. The server resolves equipment
values from that registry and derives capacity for loot transfers, Commander
caches and supply purchases. Gear and backpacks use profile entitlements.
The existing ledger remains responsible for carried items and secured stash.

The existing version 4 profile stores equipment by ID. Both equipped slots
accept an ID or false. The same normalization runs on load and save.
Existing owners keep their Starter Backpack and any valid equipped pack.
Missing, retired, unowned or wrong-slot selections fall back to no backpack
or Basic Gear. Unknown ownership records survive. Explicitly empty slots stay
empty across deployment and rejoin.

An overfull profile keeps every valid supply. Use or sell supplies, or equip
a pack that fits the entire load. Purchases of carried items and pickups need
free slots. Pack changes never move items and fail if the resulting capacity
would be too small. The leased save includes cash, ownership, equipment and
purchased supplies together. Studio uses session-only profiles.
