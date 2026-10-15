# Boss implementation validation — 2026-10-14

Read [BOSS.md](../../../BOSS.md) for setup, design, balance assumptions, rewards
and changed files. The root RBXL is the integrated deliverable; the old ZIP is not.

## Evidence

* `automated-results.json`: **360** deterministic checks pass; all **33** Luau
  files compile with the local Luau CLI. These execute real exported modules
  against simulated APIs. They include the 292 pre-existing regression checks,
  boss damage/phase/reload/path/death/reward/respawn tests, HUD callbacks and
  responsive Summary/Notice placement. They do not simulate real networking.
* `studio-results.json`: **17** passing checks in the corrected-rig, single-client
  engine harness plus additional actual Deagle, rendering, text-fit and player-death
  observations. Live reload measured 3.87 seconds; default-spread fire reduced
  the 200-HP test account to at least 184 during its initial observation window.
* `place-preservation.json`: all 1,504 prior instance paths and parents retained,
  all geometry chunks byte-identical, only four ModuleScripts added (1,508 total),
  24 exported sources synchronized and all unrelated sources/property values
  retained. Header/module-class/parent arrays necessarily grow to add modules.
  The patched binary was parsed and checked; it was not cold-reopened in Studio.
  Live tests used matching sources installed into the confirmed open place.

Studio was updated with explicit permission. Its target was the single open
`SOO Scavenger.rbxl`. Tests used real Play server/client contexts. Temporary
Scripts were parented only in the running server to access the actual runtime
module cache; the connector's own Edit/plugin require cache is separate.

The first Play inspection exposed a low rifle attachment, which was corrected.
Its diagnostic zero-spread fixture is **not** balance evidence. The passing
second Play harness used the default spread and the corrected rig. All production
defaults were restored by stopping Play. The record labels fixtures explicitly:
teleported/anchored client, a partially spent magazine, artificial server damage,
a temporary cover wall and a shortened three-second respawn. The test account
owns the existing health boost. No public experience was published.

Desktop screenshots were visually inspected in Play: readable top bar, proper
name/HP/percentage, amber/red phase treatment, and the primitive Commander rig.
Actual TextFits checks at 240/296/474/600-pixel bar widths passed. Deterministic tests
cover 320×510 portrait and 568×262 short landscape layout; direct width fixtures
do not prove real phone emulation or touch. Final UI refinements reserve space in
portrait, keep controls beside the bar in short landscape and hide the bar while
the inventory modal is open.
The final Play showed 1,560 / 2,600 HP and 60%. Live inventory input did not
successfully open the window in that final pass; the new hide/restore behavior
is covered by deterministic callbacks and still needs a real-input regression.

## Reproduce automated checks

Python requires `lz4==4.4.5` and `zstandard==0.25.0` for the binary tools. Luau and
luau-compile must be installed together. Use a writable temporary directory if
your sandbox's default temp directory is restricted.

```text
python Scavenger/tests/run.py --luau /path/to/luau --report Scavenger/validation/2026-10-14/boss/automated-results.json
python Scavenger/tools/sync_place.py
python Scavenger/tools/validate_boss_place.py
```

The last audit compares with local ignored `before.rbxl`, preserved before this
task. Keep that checkpoint locally if rerunning the before/after audit; source
sync and ordinary tests do not need it. It is not the deliverable place.

## Fresh Studio checklist

1. Cold-open the root RBXL. Check module paths, Output, one rig at the west courts
   and no saved QA scripts. Start an ordinary Active round. `BossUpdate`, the
   rig and four barricades should be runtime children only.
2. Approach on foot with the Deagle and each purchased weapon. Verify detection,
   reaction time, aim/reload warnings, actual hit registration and cover. Observe
   numeric HP, percentage, smooth damage/healing and exactly one bar.
3. Fight at full health without fixture damage. Record duration, hit rate,
   medicine used, deaths and reward value for solo, two and four players. Include
   an ordinary 100-HP account and health-boosted accounts separately.
4. Enter 40% HP: observe one transition, moderate movement increase and the marked
   volley. Dodge the fixed aim or break sight. Verify that healing cannot replay
   the transition and that returning/respawning starts a fresh attempt.
5. With multiple real clients, exercise target switching, crossfire, deaths and
   disconnects. Qualifying contributors each receive one cache; a final low-damage
   tag alone should fail eligibility. The other player cannot steal a cache.
6. Test full/partially full backpacks and repeated prompts, then extract the loot.
   No cash is granted at defeat; normal extraction/survival pays it once. Test
   death-bag recovery, disconnect cache deletion, stale contributors and reset.
7. Leave territory, hide behind cover and create a blocked route in disposable
   Play. Verify no through-wall shots, no infinite pursuit, protected return,
   no stale path result, and no reward on a reset rather than a defeat.
8. Confirm the default 120-second respawn (engine harness shortened it), occupied
   home delay, reset state and no duplicate models. End a round during combat
   and during path computation; then start the next round.
9. Use Studio device emulation and actual touch hardware. Check portrait and
   short landscape with Summary/Notice, backpack/healing UI, shop, top insets,
   long volley warnings, inventory opening and closing, death and respawn.
10. Regress Classic mode with the shared Blaster exports. Use a separate private
    published test experience/DataStore for persistence, reconnect and reward
    cash-out. Existing asset authorization warnings need publishing-owner review;
    the new boss relies on none of those sound/animation IDs.

For the repeatable single-client fixture, temporarily add
`Scavenger/BossGameplayQA.server.luau` as a Script in **the Play server only**.
Read Workspace attributes `CommanderQAStage` and `CommanderQAResults`. It mutates
the current encounter, so stop Play afterward and never save it into Edit.

## Remaining limits

Real multiplayer boss fights, real disconnect/reconnect, complete unassisted
solo/group timing, physical phone/touch behavior, a cold engine reopen of the
binary installation and published persistence have not been verified in this
task. Default 120-second waiting was verified by deterministic time tests, not a
two-minute engine wait. Actual path movement and a cover obstruction were tested;
extreme unreachable routes/stale path races rely on deterministic tests pending
further engine stress tests. This is an implemented prototype with live encounter
evidence, not a completed balance certification.
