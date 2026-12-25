# STASH weapon variants

Both places read `Config.Weapons`. The registry generates 26 weapon entries in `Config.Items`. Each entry has a stable ID, family, display name, full label, rarity, order, image and gameplay attributes. `RarityPresentation.WeaponColor` uses light blue for Divine weapons and the rank accents for other tiers. Existing salvage and supplies keep their own styling.

| Order | Tier | Condition | Accent |
| --- | --- | --- | --- |
| 1 | Common | Damaged | #747B85 |
| 2 | Uncommon | Repaired | #43B66B |
| 3 | Rare | Unscathed | #448EF0 |
| 4 | Epic | Intact | #A66AF1 |
| 5 | Legendary | Improved | #F770B8 |
| 6 | Mythic | Polished | #F75257 |
| 7 | Divine | Refined | #03E8FC |
| 8 | Eternal | Special | #F3D26C |

| Family | Supported | Lobby sales | Cash per variant |
| --- | --- | --- | ---: |
| Deagle | Common–Epic | None. Intact remains free. | — |
| AK-47 | Common–Eternal | Common–Legendary | 50,000 |
| MP5 | Common–Eternal | Common–Legendary | 65,000 |
| Sniper | Rare–Eternal | Rare–Legendary | 150,000 |

The lobby sends 13 offers. ShopServer and Service independently check the same server-side price lookup before delivery. The client sends a single registered ID and request token. A purchase equips the new variant in the family's slot. **Pack → Weapons** switches the selection in the lobby. The Match restores that selection and refuses purchases and loadout changes. Classic uses its original shop.

## Combat baseline

Read from serialized Tool attributes in the pinned `STASH Production v13.rbxl`. The starter source is `StarterPack.Deagle`. The remaining Tools live in `ReplicatedStorage.Shop.Weapons`.

| Tool | Damage × rays | Mode | RPM | Magazine | Reload seconds |
| --- | --- | --- | ---: | ---: | ---: |
| Deagle | 35 × 1 | Semi | 600 | 7 | 1 |
| AK-47 | 10 × 1 | Auto | 600 | 30 | 1.5 |
| MP5 | 3 × 4 | Auto | 800 | 30 | 1.5 |
| Sniper | 100 × 1 | Semi | 600 | 1 | 2.5 |

The original templates remain authoritative. The table documents the inspected build. All tiers inherit their complete family attributes. Only add overrides to `Weapons.Attributes[family][tier]` after approval and playtesting. Keep the Epic baseline intact. Eternal definitions have empty per-family trait lists. No abilities, materials, upgrade recipes or upgrade screens are active.

## Migration and loot

Profile v4 retains its existing lease and store. Bare IDs such as `MP5` permanently identify Epic. Other IDs use `MP5:Rare` format. Only exact registry keys are valid. The boolean ownership map and magazine counts retain the same keys for legacy weapons. The additive `WeaponLoadout` map stores one owned ID per family. Repeated loads preserve valid selections and prefer Epic for legacy owners. An invalid selection falls back to an owned variant. Unknown owned weapons or invalid magazine data abort the profile write. Investigate the stored record before retrying.

Tool names remain stable for animations, the hotbar and ammunition packs. The server applies `WeaponId`, `WeaponRarity` and the tooltip. Loaded rounds belong to each variant. Reserve packs work across a family. The starter receives seven rounds only during initial ammo migration. Purchased variants start empty.

No drop rates or crate contents changed. If a server loot table supplies a registered weapon, it occupies an unsecured slot and can transfer through a Player Crate or private Commander reward. Extraction unlocks permanent ownership with no resale payout. Repeated copies resolve to the same ownership flag. Owned tools remain protected. Decide acquisition rates and duplicate rewards before enabling weapon drops.

## Release checks

Run `Scavenger/tests/run.py` with the Luau CLI, then use the paired builder and rehearsal checks in [MULTIPLAYER.md](MULTIPLAYER.md). The deterministic tests cover all 32 pairings, server prices, selection, profile round trips, crate presentation and both roles. Test real input, narrow screens, weapon switching, respawns, magazine persistence and Lobby → Match → Lobby teleports in an isolated rehearsal before release.

Deploy the pair together and drain older servers before allowing new purchases. Older profile writers only recognize bare family IDs and can discard newly acquired variants. A rollback also needs a writer that preserves the new keys.
