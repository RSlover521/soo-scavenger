# SOO Scavenger

For Cloud Codex continuation, start with [HANDOFF.md](HANDOFF.md).

Open **SOO Scavenger.rbxl** in Roblox Studio for the current integrated map. Its
Scavenger scripts are also exported under `Scavenger/` for review and testing.

First-time players now receive action-driven scavenging guidance, persistent
tutorial milestones, optional objectives and server-confirmed extraction results.
Use **Help [F1]**, gamepad **D-pad Up**, or touch **Help** to review, skip or replay.
See [implementation and Studio checklist](Scavenger/ONBOARDING.md) and
[validation evidence](Scavenger/validation/2026-10-21/onboarding/README.md).

Rounds now use weighted participant counts, private randomized starts, a rare
school start and personal opposite-side extractions. See [configuration, design
and Studio checklist](Scavenger/DEPLOYMENT.md) and
[validation evidence](Scavenger/validation/2026-10-21/deployment/README.md).

Player death bags now use the existing chest window: inspect the bag and take
individual items while other survivors see the remaining contents. Equipped
loadout, purchased supplies and secured stash stay protected. See
[death-drop behavior and Studio checks](Scavenger/DEATH_DROPS.md).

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

Eliminated players can now fly in **Free-Roam** or watch surviving players from a
head-based first-person perspective, with a `Watching [DisplayName]` HUD. See the
[controls and Studio checklist](Scavenger/SPECTATOR.md) and
[current spectator validation](Scavenger/validation/2026-10-21/spectator/README.md).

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
