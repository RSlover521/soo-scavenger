# SOO Scavenger

Open **SOO Scavenger.rbxl** in Roblox Studio for the current integrated map. Its
Scavenger scripts are also exported under `Scavenger/` for review and testing.

The **supply marketplace** is integrated with the existing Cash and 24-slot
backpack. Open **Market [N]** or the safe-area trader to buy ammo/medical supplies
and sell eligible items. Ammo is finite: reloads consume backpack packs and
respawns preserve loaded rounds. See [catalog and setup](Scavenger/MARKETPLACE.md)
and [test evidence](Scavenger/validation/2026-10-14/marketplace/README.md).

The **Wasteland Commander** encounter is integrated at the west courts. It uses
existing weapon validation, two-phase server AI, a boss HP bar, personal reward
caches and respawning. Read [boss setup and design](Scavenger/BOSS.md) and
[current checks and Studio evidence](Scavenger/validation/2026-10-14/boss/README.md).
Initial health and timing still need unassisted solo/group playtests.
The [heavy-rifle update](Scavenger/validation/2026-10-14/boss-heavy-rifle/README.md)
raises its offensive pressure to make pistol-only fights more demanding.
The [current triple-damage revision](Scavenger/validation/2026-10-14/boss-triple-damage/README.md)
uses 48-damage rounds and delayed aim correction during normal bursts.

The current place includes spectator mode in both round managers. See the
[spectator implementation and validation](Scavenger/validation/2026-10-09/spectator/README.md).

Sellable items now have shared flavor descriptions and per-item image support
in the existing inventory/selling rows. See the [implementation, description list
and validation](Scavenger/validation/2026-10-14/item-presentation/README.md) and
[artwork manifest](Scavenger/ARTWORK.md). All nine original icons are uploaded;
[actual Studio rendering and transaction tests](Scavenger/validation/2026-10-14/item-presentation/studio-followup.md)
verify the repaired layout and loading. Prices and server transactions are preserved.

Read [the handoff](Scavenger/HANDOFF.md) and [testing instructions](Scavenger/TESTING.md)
before continuing development. The Linux checks exercise server logic with simulated
Roblox APIs; Roblox Studio is still required to validate actual gameplay.

`SOO-Scavenger-handoff.zip`, `Scavenger/backup/`, and `Scavenger/qa-results.json`
are historical migration artifacts. The ZIP does **not** contain the latest fixes.
Use the root place file and current exported sources.
