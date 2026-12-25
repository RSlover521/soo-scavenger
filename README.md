## STASH release review

The current unpublished [STASH Lobby](STASH%20Lobby.rbxl) and [STASH Match](STASH%20Match.rbxl) include the [weapon rarity update](Scavenger/WEAPON_RARITY.md). Open the local Lobby in Studio and press Play to preview the menu, inventory and shop with session data. Matchmaking and transfers require published places. Match still checks its universe and place ID at startup. Review the migration and rollout notes before deploying either place.

Keep [STASH RC](STASH%20RC.rbxl) as the reconciled offline snapshot. Generate both deployment targets from Scavenger. The [production backup](STASH%20Production%20v13.rbxl) came from reopening place 95959589801712 in universe 10784338001. Version 11 was an older Studio snapshot. SOO Scavenger, STASH Multiplayer and STASH Progression are historical development inputs. The release builder uses the root Lobby as its waiting-area template and the v13 world for Match. It applies 69 exports and role guards and uses StagingUI. The alternate lobby remains source-only.

STASH 10784338001 uses start Lobby 95959589801712 and Match 136710165814639. Run `python Scavenger/tools/build_multiplayer.py --compiler .scratch/luau/luau-compile.exe` to check the archived RC hash and compile the paired builds. Published the paired release on 2026-12-23. Cloud Lobby v18 and Match v6 matched the release scripts. Audio permissions and live multiplayer verification remain outstanding. Follow [private test setup](Scavenger/MULTIPLAYER.md). Before promotion verify profile v3 to v4 migration, equipped inventory, overlapping Commander caches with two contributors, full bags, extraction XP and return teleports. Recheck cloud version before deploying. See the deployment notes for the backup versions and unresolved sound permissions.

---

# SOO Scavenger

## Mandatory extraction — 2026-10-26

Extraction must finish before the server’s 600-second deadline. Global toxic gas
eliminates every remaining scavenger at timeout; unsecured loot earns no Cash.
Successful extractions and protected inventory remain safe. Earlier timer-survival
payout descriptions are superseded. See [implementation, automated evidence and
required Studio checks](Scavenger/validation/2026-10-26/mandatory-extraction/README.md).

For Cloud Codex continuation, start with [HANDOFF.md](HANDOFF.md).

Open **SOO Scavenger.rbxl** in Roblox Studio to explore **Alderbank Research &
Technology**, a fictional decommissioned commercial research facility. The
Scavenger scripts are exported under `Scavenger/` for review and testing. [Game
Design Document](docs/planning/GDD.md#world-and-environment)

**Missions [L]** adds five concurrent one-time goals with **7,750 Scavenger Cash**
in claimable rewards, persistent progress and an optional tracker that yields to
onboarding. See [mission design and claim safety](Scavenger/MISSIONS.md) and
[validation evidence](Scavenger/validation/2026-10-22/missions/README.md).

Item rows now support shared rarity-tinted backgrounds, including future Fabled
gold. Existing items without rarity metadata retain a neutral gray fallback;
no tiers or economy values were assigned. See [rarity UI and validation](Scavenger/RARITY_UI.md).

First-time players now receive action-driven scavenging guidance, persistent
tutorial milestones, optional objectives and server-confirmed extraction results.
Use **Help [F1]**, gamepad **D-pad Up**, or touch **Help** to review, skip or replay.
See [implementation and Studio checklist](Scavenger/ONBOARDING.md) and
[validation evidence](Scavenger/validation/2026-10-21/onboarding/README.md).

Rounds now use weighted participant counts, private randomized starts, a rare
interior facility start and personal opposite-side extractions. See [configuration, design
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
