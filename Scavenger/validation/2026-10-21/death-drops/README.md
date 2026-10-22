# Death-drop validation — 2026-10-21

Implemented in the current exported sources and saved root place. Player bags
reuse the chest window and individual server item identities. Equipped loadout,
secured stash, purchased supplies and protected records stay with their owner.

## Automated evidence

The recorded combined run passed **660 deterministic checks** and compiled
**54 Luau files**. See [automated-results.json](automated-results.json) for every
check, source hash, executable hash and timestamp. It includes the concurrently
developed deployment/spectator suites as well as existing economy, marketplace,
client, boss and chest regressions.

The new [death-drop suite](../../../tests/death_drop_runtime.luau) covers empty,
single and multiple item inventories; same-type ordinary versus protected
records; equipped Tools/armor representation; purchased, persistent and secured
protection; original identity conservation; repeated death; selective and partial
looting; capacity; two viewers and competing claims; forged/stale/removed IDs;
dead, eliminated, distant and expired-round requests; immediate empty/round-end
cleanup; external destruction; failed geometry placement; narrow collision
queries for large school meshes; query-error probe cleanup; and a real
player-removal callback while two viewers share a bag.

Updated runtime/client/marketplace suites additionally verify actual death
callbacks, retained loadout restoration at the next deployment, purchased partial
ammo, ordinary ammo provenance after reload, timer/death races, response feedback,
the same GUI/Take remote for player loot, disappearance/input restoration, and
subsequent medical/treasure chest use. The single-client optional GameplayQA
harness now expects final-death round cleanup; a lone dead player cannot act as
their own surviving looter.

Run from the repository with a Luau CLI and matching `luau-compile` executable:

```text
python Scavenger/tests/run.py --luau /path/to/luau --report Scavenger/validation/2026-10-21/death-drops/automated-results.json
python Scavenger/tools/sync_place.py
```

On this Windows machine, the CLI is `.scratch/luau/luau.exe`; bundled Python is
available through the workspace dependency runtime. Tests used a writable
`.scratch` TEMP/TMP directory. The sync tool uses the existing pinned modules in
`Scavenger/tools/.deps` via PYTHONPATH.

Some intermediate combined executions stopped in the changing spectator test
harness. Those expectations/doubles were integrated by its owning task before
the successful recorded run. No passing result is claimed for those intermediate
executions.

## Saved-place preservation

[place-preservation.json](place-preservation.json) compares against the local
pre-sync `.scratch/death-drops-before.rbxl`. All **1,796 existing instances** and
their geometry/non-script properties are preserved. Seven required modules were
added, bringing the saved place to **1,803 instances**. Only permitted script
Source/module-array changes and the pre-existing exporter's four private-spawn
reparent migrations differ; no geometry was rebuilt.

The baseline workspace already had unfinished randomized deployment exports
requiring modules absent from the binary. A parallel spectator task also added
server/client modules during integration. The sync preserves those current
exports. Death-drop work adds DropWorld and updates the existing Service, Ledger
and chest client; it does not author spawn/extraction or spectator camera logic.
The exporter currently checks 37 mapped runtime sources.

## Limits and remaining Studio checks

The connected Studio returned **Place is not open**. No fresh Studio gameplay,
real multiplayer/network replication, physics, rendering, touch, asset loading,
published DataStores or publication occurred for this feature.

Follow the [required Studio checklist](../../../DEATH_DROPS.md#required-studio-pass):
cold-open the root place, run at least three local clients, exercise equipped and
purchased protection, shared selective/racing pickup, full capacity, walls/stairs/
void fallback, viewer disconnect, empty/round cleanup and spectator transitions.
Then check treasure/medical chests, extraction, marketplace, owner-only boss
caches and disposable published persistence. Placement intentionally refuses an
unsafe bag and retains original records if all bounded candidates fail; ordinary
records still follow the existing next-round reset.
