# Wasteland Commander

The first encounter is implemented in the root `SOO Scavenger.rbxl` and exported
sources. Open that file and Play in Scavenger mode. The boss appears during Active
rounds in the west courts at ground position **(-380, -130.6681, 185)**. The rig,
four cover barricades and one server-to-client `BossUpdate` remote are created at
runtime. No asset import, BuildMap run, new currency, or external package is needed.

## Setup and configuration

1. Use the root RBXL, not the historical handoff ZIP. The open Studio place was
   also updated with permission and returned to Edit after tests. Save that Edit
   session if retaining it; the on-disk root file is synchronized independently.
2. All encounter balance is in `ReplicatedStorage.Scavenger.Config.Boss`
   (`Config.luau`). Disable with `Enabled=false`. Default respawn is 120 seconds;
   the round manager still owns deployment, player death, extraction and rounds.
3. To relocate it, edit `SpawnPosition` in Config, or add a Part named `BossSpawn`
   directly under `Workspace.ScavengerMap`. Put its **center at floor height**,
   anchor it, set CanCollide=false and Transparency=1. Its Position overrides the
   config; `SpawnYaw` remains the facing. Make changes in Edit, then restart Play.
4. Keep a walkable floor and head clearance at the marker, and test the navigation
   mesh, approach routes, exits and cover at the new site. `CoverEnabled`,
   `CoverOffsets` and `CoverSize` control the optional runtime barricades.
5. If installing sources manually, create ModuleScripts BossPolicy, BossRig and
   BossService under ServerScriptService.Scavenger and BossHUD under
   ReplicatedStorage.Scavenger. Update Config, Service, Bootstrap, ScavengerClient,
   Blaster.Scripts.Blaster and canPlayerDamageHumanoid together. The saved root
   file already contains these. Do not install either manual QA script in a
   published place.

## Existing systems inspected and integration

* Blaster's `validateShootArguments`, `validateShot`, server spread/castRays and
  `validateTag` validate existing player weapons. Its shared damage guard already
  permits NPC Humanoids. One small branch calls BossService.ApplyPlayerDamage
  **after those validations**, instead of directly calling TakeDamage for this
  boss. Other targets keep their existing path. Credit is recorded before the
  lethal TakeDamage, avoiding death/event ordering races. No client reward remote
  or client-selected damage amount was added.
* NPC bullets use server raycasts, current active-round eligibility, territory
  checks and Humanoid:TakeDamage, matching the existing gun health/ForceField
  rules. They do not assign player Health. No separate armor layer was found in
  the inspected combat path. Existing health boosts remain: ordinary players
  start at 100; a 2× health game pass and a named-account override also exist.
* Existing healing consumes bandage/medkit for 30/65 HP. Existing damage listeners
  cancel extraction; existing death handlers drop unsecured inventory and remove
  the player from combat. Those paths were preserved.
* Service, Ledger.Instances/Roll/TakeInstance, Config.Items and the existing
  death-bag pickup flow handle rewards, capacity and item identities. Extraction
  still converts carried valuables to Scavenger Cash. Profiles and shop prices
  were not changed.
* There were no saved NPC Humanoids. The placeholder is a local primitive R6 rig
  with helmet, rank stripe, vest, rifle and procedural walk/aim/reload poses. No
  third-party rig, invented asset ID, uploaded animation or sound is required.
* The UI uses the existing dark teal, cream, amber and Gotham palette. Portrait
  reserves room above Summary; short landscape places the bar beside it. The
  inventory temporarily hides the boss overlay to retain its usable header;
  the existing shop already hides other ScreenGuis while open.

## Behavior and lifecycle

The server FSM uses Idle, Detecting, Chasing, Attacking, Reloading, Repositioning,
Returning and Dead. It scans at 0.6-second intervals and ticks at 0.15 seconds.
It prefers visible targets, retains a current valid target with a small preference,
ignores dead/spectating/closed/save-failed participants, and drops targets leaving
the 155-stud territory. Shooting requires line of sight and at most 130 studs.

Detection takes 0.9 seconds. The Commander Heavy Rifle has an upgraded local
receiver, barrel, stock, magazine and sight. Each normal burst has a 0.8-second
visible warning, four 48-damage rounds, 1.8-degree aiming spread and a two-second
pause. After each normal shot it prepares the next aim from the last observed
target position, leaving a full shot interval of reaction lag. It does not lead
the target or update aim instantly at the next shot. The 24-round magazine has a 3.8-second reload.
Short lateral moves break up firing. Three landed hits defeat an ordinary
100-HP player; five defeat 200 HP before healing. One complete burst deals 192 HP.
The free Deagle remains unchanged.
The server owns the rig's physics. Barricades and map walls block actual bullets.

At 40% HP, once per attempt, the boss pauses 2.5 seconds with distinct highlight
and UI feedback. Speed increases 12→14 and burst pauses shorten 2→1.6 seconds.
Every 14 seconds it can use a five-shot marked volley: **1.8 seconds of warning**,
fixed aim, 1.2-degree spread, normal bullet damage and normal cover checks. A full
volley deals 240 HP. Unlike normal bursts, this attack keeps its aim fixed.
Move off the marked aim
position or take cover. The warning is visual; no unavailable audio is required.

Pathfinding is asynchronous with at most one outstanding computation and a
1.5-second throttle. Waypoint timeouts, blocked notifications, stale-job tokens,
territory checks, failed-path and no-progress rejection prevent endless chases.
The implementation follows the [Roblox pathfinding API](https://create.roblox.com/docs/characters/pathfinding)
and uses the existing [Humanoid damage API](https://create.roblox.com/docs/reference/engine/classes/Humanoid).
Rejected targets retry after 10 seconds. After loss of sight/engagement, the boss
returns protected to home. Returning cancels attacks and hides the bar. Arrival
fully resets HP, phase, credit, ammo and encounter identity. A return that cannot
finish in 18 seconds can recover to home only when the spawn is unoccupied.

Death commits once before any rewards. Respawn waits 120 seconds and refuses to
spawn within 18 studs of any living player. The round ending removes the boss;
old path results/listeners cannot attach to a subsequent rig. One initialized
manager and an existing-folder check prevent duplicate spawns.

## Initial health estimate — provisional

Actual tool attributes inspected in Studio:

| Weapon | Damage per trigger | RPM | Magazine / reload | Approx. continuous DPS including reload |
| --- | ---: | ---: | --- | ---: |
| Deagle | 35 | 600 semi-auto ceiling | 7 / 1 s | 144 theoretical ceiling |
| AK-47 | 10 | 600 | 30 / 1.5 s | 67 |
| MP5 | 3 × 4 rays | 800 | 30 / 1.5 s | 96 |
| Sniper | 100 | 600, one-round magazine | 1 / 2.5 s | 38 |

AK-47: 300 damage / (3 seconds firing + 1.5 seconds reloading) ≈ 67 DPS.
Assuming 30% effective time/accuracy while moving, taking cover and healing gives
about 20 DPS; **20 × 130 seconds = 2,600 HP**. A sniper at 50% effective duty
produces about 19 DPS. A Deagle fired practically at two shots/second has about
54 sustained DPS before cover/accuracy, rather than its very high theoretical
semi-auto ceiling. These are explicit assumptions, not measured player outcomes.

Health locks at first detection/validated hit: 2,600 / 3,770 / 4,940 / 6,110 for
1/2/3/4 nearby active players. Late joiners do not increase it mid-fight. At roughly
20 effective DPS each, this predicts 130 seconds solo, 94 for two, 82 for three,
76 for four. Efficient/high-accuracy teams and health-boosted players will be
faster/safer. Timed unassisted runs must tune these numbers before release.
Later tuning increases offensive pressure instead of HP. The first heavy-rifle
update increased damage 8→16, burst length, accuracy, range and recovery speed.
The current update triples damage again to **48** and lets normal bursts adjust
with delayed aim between shots. Pistol-only players must spend more time breaking
sight and healing, reducing their effective DPS. The earlier duration estimate
must be remeasured with this loadout. See [current tuning and lethality evidence](validation/2026-10-14/boss-triple-damage/README.md).

## Rewards and eligibility

Each connected, living, active participant within 165 studs of home at defeat
needs at least **1% of the locked maximum HP** in credited damage and a hit within
the last **45 seconds**. The final shooter has no exclusive claim. Contributions
are clipped to actual remaining health, so overkill cannot manufacture credit.
There is no reward merely for standing nearby.

Every eligible player gets one private cache beside the corpse: guaranteed
Research Award, Gold Chain and First Aid Kit, plus three Commander rolls (40%
Gold Chain, 40% Research Award, 20% Cut Sapphire each). All are existing item IDs.
Expected sell value is 59,100 Cash per cache, versus about 29,475 for one current
HighValue chest. No exclusive item is added because none exists in the catalog.

Owner-only server pickup uses the existing E-hold, range/cover checks and 24-slot
inventory. Full backpacks leave the cache intact; partial pickups retain remaining
items. Collected items are unsecured: extract/survive to cash out; death drops
them through the normal shared death bag. Uncollected caches expire at round reset;
disconnect removes that owner's unclaimed caches and contribution. Dead, departed,
out-of-area or stale contributors at defeat get no cache. Claim tokens and the
boss's dead latch reject replay. No direct currency bypass was introduced.

## Files and verification

| File | Change |
| --- | --- |
| BossService.luau | AI, combat, contribution accounting, audience, spawn lifecycle |
| BossRig.luau | Local R6 rig and procedural poses |
| BossPolicy.luau | Pure health scaling, phase and eligibility rules |
| BossHUD.luau | One cleaned-up, tweened, clamped health bar with HP and percentage |
| Config.luau | Central encounter settings and Commander loot table |
| Bootstrap.server.luau | Initialize the manager after existing Service |
| Service.luau | Reuse drop creation for personal caches; owner/token checks |
| Client.client.luau | Start overlay and reserve responsive HUD space |
| integrations/ServerScriptService.Blaster.Scripts.Blaster.luau | Validated boss damage hook |
| integrations/ReplicatedStorage.Blaster.Utility.canPlayerDamageHumanoid.luau | Boss return/territory damage gate |
| tests/boss*_runtime.luau, tests/client_runtime.luau, tests/run.py | Boss rules, combat/lifecycle and UI checks |
| BossGameplayQA.server.luau | Manual disposable Studio harness, not embedded |
| BossLethalityQA.server.luau | Disposable natural-defeat and cover test, not embedded |
| tools/sync_place.py, tools/validate_boss_place.py | Additive module install, source sync and preservation audit |

See [current tuning evidence](validation/2026-10-14/boss-triple-damage/README.md) and
[the original implementation checklist](validation/2026-10-14/boss/README.md).
