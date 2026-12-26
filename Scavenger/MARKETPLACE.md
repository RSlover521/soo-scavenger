# SOO supply marketplace

For STASH weapons, open **Gear → Weapon shop**. Purchases select the new variant immediately. Use **Pack → Weapons** in the lobby to switch between owned variants. See [weapon prices, eligibility and persistence](WEAPON_RARITY.md). The supply marketplace rejects weapon IDs for both purchases and sales.

In the lobby, open **Trade** and choose **Browse supplies** or **Sell items**. You can also use **Market [N]**, the touch Market button, or the safe-area trader from the game view. **M** opens the field map and **B** opens the weapon shop. Buy and Sell include category filters, item artwork and descriptions, owned counts, quantity, totals, Cash, free backpack slots and server feedback. In short landscape, select **Search & sort** to open those controls. Every sale and any purchase of 10,000 Cash or more show an item, source, quantity and total for confirmation. Confirm within 12 seconds or review the quote again. See the [central lobby coverage matrix](LOBBY.md) for future player-commerce destinations.

## Catalog and balance

All prices are Scavenger Cash. Configure `Config.Marketplace.Catalog`; sell prices continue to reference `Config.Items[id].Value`. No unrelated scavenged-item prices, weapon prices, loot tables, currency, or healing effects changed.

| Item ID | Purchase quantity | Slots | Buy | Sell, full item/pack |
| --- | --- | ---: | ---: | ---: |
| `bandage` | 1 existing Field Bandage, +30 HP | 1 | 750 | 300 |
| `medkit` | 1 existing First Aid Kit, +65 HP | 1 | 4,500 | 1,800 |
| `ammo_deagle` | 14 rounds for Deagle | 1 | 600 | 240 |
| `ammo_ak` | 30 rounds for AK-47 | 1 | 1,200 | 480 |
| `ammo_mp5` | 30 rounds for MP5 | 1 | 1,500 | 600 |
| `ammo_sniper` | 5 rounds for Sniper | 1 | 2,500 | 1,000 |

These are starting prices grounded in the current economy: Copper Wire sells for 900; two perimeter chests average 5,820, and the existing seven-item perimeter/facility route averages 15,810 on successful extraction. A bandage costs less than one Copper Wire. A three-pack AK reserve plus bandage costs 4,350 (about 28% of that seven-item route). Sniper packs cost more per round because the existing weapon deals 100 damage. A medkit costs more per HP than a bandage but conserves backpack space. All supplies sell for 40% of their full purchase price. Partial packs pay `floor(full sell price * remaining rounds / pack rounds)`; fullest packs sell first. Buying and reselling always loses Cash. These are analytical estimates, not measured player telemetry.

The four ammo definitions reference the actual existing weapon names, magazine sizes and real Tool texture IDs inspected in Studio. They introduce reserve packs into the existing backpack and Blaster reload path; no caliber names, unsupported weapons, asset IDs, or alternative shooting system were invented. Unavailable artwork retains the game's built-in placeholder. There were no other implemented usable supply types to offer.

## Backpack and ammunition rules

Each ammunition family has five independent tiers in `Config.Ammo.Tiers`. Common (Corroded), Uncommon (Normal), Rare (Enhanced) and Epic (Augmented) use the full-pack prices above. Legendary (Superior) has no offer, resale or acquisition source. The server excludes it from individual and bulk sales. The empty tier modifier tables and Superior effects table have no gameplay behavior.

The four original IDs permanently represent Normal. Other tiers use the family ID plus a suffix, such as `ammo_ak:Rare`. The generated item registry resolves these IDs. No profile rewrite, additional grant or schema bump is needed. Old stash counts and carried records retain their IDs, quantities and remaining rounds across repeated saves. Deploy Lobby and Match together and drain old servers before players transfer with new IDs. Older builds cannot read the new variants.

Inventory counts, stash stacks and transactions use the complete ID. All tiers for the same weapon share a reserve total. Reloads use the fewest remaining rounds first and break ties by ascending tier. Loaded magazines still store a single round count.

A sealed ammo pack is one physical item; a partial pack keeps its slot until its last round is loaded. Buying another sealed pack needs another slot, even if a partial pack exists. A purchase never tops up a weapon or bypasses the backpack. Buy Max uses both funds and actual free slots. Changing the existing `CarryLimit` takes effect in transaction checks and snapshots immediately.

`Unsecured` remains the count index and `BackpackItems` remains the inventory of server-issued item identities. Supply records add remaining-round metadata to that existing inventory. There is no marketplace inventory. Reload transfers only needed rounds from matching packs into the existing Tool `_ammo` attribute; partial packs are consumed first. Empty packs are removed through Ledger and free a slot. Loaded rounds are stored in the weapon, counted once, and cannot be sold. Each MP5 trigger shot still spends one round for its existing four rays.

The initial profile migration supplies **seven loaded Deagle rounds once**. Purchased weapons start empty. Normal shots decrement the existing server ammo attribute. Empty reserves prevent free reloads. Respawning, re-equipping, retaining a loadout, or reconnecting restores the saved loaded count and never grants a new magazine. Classic's existing ammo and shop behavior is unchanged.

Purchased supplies remain in the same backpack after successful extraction or timeout elimination and into the next round. Only extraction completed before the server deadline awards loot Cash; timeout never does. They continue occupying slots and are not automatically sold. Ordinary scavenged valuables and medical loot retain the existing extraction payout behavior. Purchased supplies now remain protected on active death/departure, preserving partial rounds through the existing profile flow. Only eligible ordinary backpack records enter the [selective death bag](DEATH_DROPS.md). Safe-area resets retain carried purchases. Selling is allowed only at the existing safe area after the round, matching prior selling restrictions. Sell lists include backpack supplies and secured stash; the old bulk stash sale remains available in the backpack UI.

## Authority, transactions and persistence

The existing `Scavenger.Action`/`Update` remotes and Service are reused. Clients submit mode, item ID, quantity, source and request identity. Prices, capacity, ownership, loaded/reserve counts and payouts come from server state. Quantities are finite integers from 1–24. Whole transactions validate before mutation and commit without yielding, including ownership transfer and Cash changes. Invalid requests, unavailable items, insufficient funds/ownership/space, stale profiles, spectators and payout overflow cannot debit or grant items. No Tool or equipped/loaded ammunition can be sold as a backpack supply.

Each join has a server-issued token and monotonic request sequence. Replaying the latest sequence returns its original result; all older sequences remain rejected with bounded memory. A response timeout retries the same identity rather than creating another purchase. Per-player transaction and remote-response throttles bound spam. Purchases, pickup/drop, healing and reloads use the same inventory counts/capacity; no yield allows competing requests to reserve the same final slot.

Profile **Version 3** adds `CarriedItems` and `WeaponAmmo` to the existing `SOO_Scavenger_v1` profile alongside Cash, stash and owned weapons. `CarriedItems` is a save snapshot of purchased records in the existing backpack, not another live inventory. The per-join lease, serialized writes, retries, autosave, disconnect release and save-failure freeze remain. Cash and physical supply changes are saved together; shot saves coalesce for two seconds to avoid a DataStore write per bullet, and final disconnect snapshots the current count. Invalid saved pack/loaded counts fail closed. Studio remains session-only and never uses live profiles.

Active departure still forfeits carried items through the game's existing drop rules; disconnect saves the resulting cleared backpack. A crash or DataStore outage can still lose progress since the last successful save, as with the existing persistence system. Live service guarantees were not claimed or tested.

## Changed files

- `Config.luau`: configurable purchase prices and supported ammo metadata; existing sell prices retained.
- `Ledger.luau`: physical supply records, partial-pack value, capacity-safe insertion, serialization and retention during extraction.
- `Service.luau`: authoritative marketplace transactions/snapshots, replay/spam guards, shared safe-area restrictions, reserve-to-magazine transfer and retained supply lifecycle.
- `Profiles.luau`: additive Version 3 migration and atomic profile snapshots for supplies/loaded ammunition.
- `MarketplaceUI.luau` (new): responsive buy/sell interface, filtering, quantities, totals, confirmation, same-request retry and artwork fallback.
- `Client.client.luau`: marketplace startup and remaining rounds in existing backpack rows; live map guards preserved.
- `integrations/ServerScriptService.Blaster.Scripts.Blaster.luau`: existing shooting records finite ammo; reload consumes real reserves in Scavenger.
- `integrations/ServerScriptService.Blaster.Scripts.Blaster.validateReload.luau`: rejects empty reserve, full magazine and invalid Scavenger reload eligibility.
- `integrations/ReplicatedStorage.Blaster.Scripts.BlasterController.luau`: client prediction reconciles actual server ammo and prevents firing over the marketplace.
- `integrations/ServerScriptService.Shop.ShopServer.luau`: purchased/restored Scavenger weapons use saved loaded ammunition.
- `integrations/StarterPlayer.StarterPlayerScripts.ShopClient.luau`: prevents the weapon shop from opening over the marketplace and preserves the live field-map guard.
- `integrations/StarterPlayer.StarterPlayerScripts.FirstPersonCameraClient.luau`: spectator modal handling includes marketplace; live map handling preserved.
- `tests/marketplace_runtime.luau` (new), `tests/client_runtime.luau`, `tests/economy_runtime.luau`, `tests/run.py`: new contract coverage and additive schema expectation.
- `tools/sync_place.py`: installs the new UI ModuleScript while preserving authored place data.
- Root `SOO Scavenger.rbxl`: synchronized sources and the single new UI module. Existing map geometry and unrelated scripts are retained.

## Validation and setup

See `validation/2026-10-14/marketplace/README.md`, `automated-results.json` and `studio-results.json` for separate automated and engine evidence and remaining limits. All 451 deterministic checks pass and 37 Luau files compile. No manual script installation or asset uploads are required. Open the root place or use the updated Studio Edit session. This work does not publish the experience.

Before production deployment, use a private published test experience and disposable DataStore name to verify reconnect/shutdown behavior and test real multiplayer/touch input. Deploy these sources together and restart old servers; a Version 2 server does not save the new physical-supply/ammo fields. Keep the new reader/writer when rolling back UI changes.
