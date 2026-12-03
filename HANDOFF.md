# SOO Scavenger — Cloud Codex handoff

Checkpoint: 2026-10-21. Repository: `RSlover521/soo-scavenger`, branch `main`.
This is the current handoff entry point. `Scavenger/HANDOFF.md` retains the
chronological history; its older sections describe earlier implementations.

## Current state

The completed first-time experience teaches:

**Spawn → search a chest → take loot → understand risk → reach your private
extraction → see actual earnings → prepare through the marketplace.**

The committed checkpoint includes the previously uncommitted randomized
deployment, personal extraction, map, selective death-drop and spectator work
that this feature depends on. Those systems were preserved during onboarding
implementation, rather than reset or replaced.

The authoritative local artifact is **`SOO Scavenger.rbxl`**. Its runtime sources
are exported under `Scavenger/`; integrations map to their Roblox instance paths
through their filenames. All **41 mapped exports** match the saved place.
The historical ZIP and `Scavenger/backup/` are not current builds.

No Roblox publication or production profile access occurred for onboarding.
The open Studio place was inspected read-only and left untouched. Cloud agents
should not assume its sources match a newly edited checkout.

## Implemented behavior and file ownership

| Area | Main files | Behavior |
| --- | --- | --- |
| Tutorial | `Scavenger/Tutorial.luau` | Server-owned Find, Collect, Extract, Complete milestones; skip, transient replay, death/timeout recovery |
| Persistence | `Scavenger/Profiles.luau` | Tutorial and objective flags saved with existing Cash/inventory under the existing session lease |
| Gameplay hooks/results | `Scavenger/Service.luau` | Progress only after validated container/pickup/extraction actions; exact server receipt; private updates |
| Optional objectives | `Scavenger/Objectives.luau`, `Scavenger/ObjectiveConfig.luau` | Three distinct chests, three distinct normal-chest pickups, extraction with scavenged loot |
| Onboarding UI | `Scavenger/OnboardingUI.luau`, `Scavenger/Client.client.luau` | Compact objective, completion feedback, device hints, scrollable basics, extraction results and existing Market bridge |
| Map coordination | `Scavenger/integrations/StarterPlayer.StarterPlayerScripts.MapClient.luau` | Existing private map presentation; compact access control when the objective occupies narrow-screen space |
| Help input guard | `Scavenger/integrations/ReplicatedStorage.Blaster.Scripts.BlasterController.luau` | Prevent shooting while Help is open, including touch firing |
| Saved-place sync | `Scavenger/tools/sync_place.py` | Registers four new modules while preserving authored map data |

Read [ONBOARDING.md](Scavenger/ONBOARDING.md) for the complete tutorial, recovery,
reward configuration, modified files, manual checklist and next-playtest plan.
Related system guides are [DEPLOYMENT.md](Scavenger/DEPLOYMENT.md),
[DEATH_DROPS.md](Scavenger/DEATH_DROPS.md),
[SPECTATOR.md](Scavenger/SPECTATOR.md),
[MARKETPLACE.md](Scavenger/MARKETPLACE.md) and
[ECONOMY.md](Scavenger/ECONOMY.md).

## Contracts to preserve

- `Service.Send` sends `Tutorial`, `Objectives`, `Results` and
  `CarriedLootValue` privately through the existing Update remote.
- `CarriedLootValue` excludes purchased supplies and uses the same payable bag
  as extraction. Existing total backpack resale value remains available.
- `Results` contains a unique round/reason ID, reason, loot value/count, actual
  Cash paid, retained purchased item count, cash-limit stash value and objective
  Cash. Rendering results must never perform another payout.
- Tutorial requests accept only `Tutorial / Skip` or `Tutorial / Replay`.
  Clients cannot set stages, complete objectives or claim rewards.
- The durable tutorial stage survives a failed round. If a returning player has
  no payable loot, the UI asks them to collect again without erasing milestones.
- Extraction must complete before the server's 600-second deadline. Timeout
  eliminates all remaining scavengers through the existing death inventory rules;
  it never secures loot or awards Cash. Empty extraction does not complete the tutorial.
- Tutorial review is transient and does not overwrite original completion.
  Repeated review requests and unchanged pickup milestones do not enqueue saves.
- Optional objectives count unique normal chest/item IDs per round. Death-bag
  recovery, boss caches and purchases do not farm those counters. Partial round
  counters reset; completed one-time flags persist.
- Extra objective Cash defaults to **0**, with visible completion recognition.
  `ObjectiveConfig` permits bounded one-time bonuses up to 750 Cash. Do not
  silently enable new payouts or change existing item values/prices.
- The existing profile record gains `Tutorial` and `Objectives`; no separate
  DataStore was introduced. Studio profiles are intentionally session-only.
  Drain older server versions when deploying schema writers.
- Spawn selection/occupancy stays server-only. Only the local player's assigned
  extraction is presented. Do not introduce tutorial loot/enemy/spawn markers,
  public extraction assignments, flares, forced combat or guaranteed loot.
- Death, spectator eligibility, finite ammo, capacity and purchased-supply
  protection remain owned by existing systems.

## Controls

- Search: E-hold, touch prompt or gamepad X.
- Backpack: V / Backpack. Map: M / Map / gamepad Y.
- Help: F1 / Help / gamepad D-pad Up; Escape or gamepad B closes it.
- Help contains Skip and Replay. It releases the cursor and blocks firing.
- Marketplace: N / Market, safe-area trader or extraction result action.
  Existing spectator restrictions remain; results explain the wait.
- Weapon shop: B. Existing inventory and spectator controls remain unchanged.

## Verified checkpoint

- **765 automated checks passed; all 62 Luau files compiled** using Luau 0.722.
- New tests run actual tutorial, objective, profile, Service and UI modules
  against deterministic Roblox API doubles. Existing gameplay suites also pass.
- Coverage includes authoritative actions, failure/reconnect/replay, profile
  leases, malformed claims, repeated reward prevention, exact economy receipts,
  retained supplies, private extraction, cursor/input cleanup and objective
  bounds at desktop/phone dimensions.
- Saved-place audit preserved all **1,804 prior instances**, existing properties
  and geometry chunks, adding four ModuleScripts for **1,808 instances** total.
- `git diff --check` passed.

Evidence: [automated report](Scavenger/validation/2026-10-21/onboarding/automated-results.json),
[place preservation](Scavenger/validation/2026-10-21/onboarding/place-preservation.json),
[scope and limitations](Scavenger/validation/2026-10-21/onboarding/README.md).
Earlier spectator Studio evidence belongs to that revision and is not a fresh
engine pass of onboarding.

## Cloud setup and reproducible checks

Use Python 3 and Luau 0.722 with the matching `luau-compile` next to `luau`.
The local Windows executables, Python packages, scratch snapshots and temporary
fixtures are deliberately ignored and are not included in Git.

```sh
python -m pip install -r Scavenger/tools/requirements.txt
python Scavenger/tests/run.py --luau /absolute/path/to/luau
python Scavenger/tools/sync_place.py
git diff --check
```

The sync command is read-only unless `--write` is passed. If runtime exports are
edited, run the tests first, snapshot the existing root place outside tracked
paths, then synchronize and verify preservation:

```sh
cp 'SOO Scavenger.rbxl' /tmp/soo-before.rbxl
python Scavenger/tools/sync_place.py --write
python Scavenger/tools/validate_deployment_place.py --before /tmp/soo-before.rbxl --report /tmp/soo-preservation.json
python Scavenger/tools/sync_place.py
```

Do not rerun `BuildMap.luau` over the authored map. Do not install the destructive
manual QA scripts into a saved/published place. Do not overwrite old validation
reports to imply fresh tests; write new evidence when sources change.

## Remaining validation and recommended next task

Implementation and deterministic integration are complete. Fresh Roblox engine
gameplay and presentation validation remain pending for onboarding. If Studio
is unavailable in cloud, keep this distinction explicit and return the checklist
for a local pass rather than claiming engine verification.

1. Reproduce the test/sync baseline before changes. Inspect contracts above and
   fix any actual defects with small changes, preserving the integrated systems.
2. Cold-open the current root place locally. Run the 18 scenarios in
   [ONBOARDING.md](Scavenger/ONBOARDING.md#roblox-studio-validation-checklist),
   especially true first-time play, empty shared chests, death before extraction,
   empty extraction, skip/replay and a subsequent round.
3. Inspect actual text fit and overlap at 320px portrait and short landscape,
   including the boss bar, compact minimap, notifications, inventory, Help,
   extraction results, weapon shop and Market. Arithmetic bounds tests do not
   certify rendering or interface coexistence. Test actual gamepad/touch input,
   cursor restoration and result-to-Market transitions.
4. Use multiple clients to validate private extraction markers, no extra life
   for late joins, death-bag contention and results alongside spectator controls.
5. In an isolated published test environment, verify profile migration,
   reconnect, lease contention, shutdown and save failures. Do not test against
   production profile records or claim live persistence from Studio sessions.
6. Playtest with uncoached new players: time mission understanding, first chest,
   first pickup and locating extraction; ask them to explain loss risk and how
   Cash buys supplies. Existing exterior starts are about 35 studs from nearby
   perimeter chests, but shared availability and real navigation still matter.

Do not expand this into a battle pass, rebuild the map or rebalance the economy
without playtest evidence and a separate user request. No new feature work or
publication is implied by this handoff.
