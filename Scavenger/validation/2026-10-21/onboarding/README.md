# Onboarding validation — 2026-10-21

**765 deterministic checks pass; all 62 Luau files compile.**
[Automated results and source hashes](automated-results.json) describe the exact
sources tested. The suite executes the actual exported modules under deterministic
Roblox API doubles. It does not simulate engine physics, replication or rendering.

New coverage includes first deployment, real chest inspection versus successful
pickup, private assigned extraction, exact ledger payout/results, no-loot extraction,
death/timeout/late joining, departure release, save/reconnect/stale leases, returning
players, skip/replay, forged stage/reward claims, replay save throttling, distinct
chest/item objective completion and configured one-time reward/overflow behavior.
Existing deployment, death-drop, economy, marketplace, spectator, camera and boss
regressions remain in the same run.

Actual OnboardingUI callback tests cover welcome/mission, keyboard/touch/gamepad
prompt hints, stage transitions, real pickup value, empty-backpack recovery,
completed/skipped states, optional completion recognition, Help cursor and firing
capture, D-pad access, result/market availability, exact reward receipts, Cash-limit
stash explanation, cursor restoration and cleanup. Authored objective bounds were
checked at 1280×662, 800×550, 320×510, 568×262 and 480×320. These are layout arithmetic
checks, not screenshots or actual device rendering.

## Saved place

[Place preservation](place-preservation.json) compares the pre-task integration
snapshot to the final root binary. All 1,804 prior instance names, parents,
properties, geometry chunks and unmapped sources remain. Four ModuleScripts were
added, yielding 1,808 instances. All 41 mapped exports match the saved place.
No map regeneration, spawn changes, economy price changes or publication occurred.

## Studio scope and limitations

The connected place `Scavenger new ver` (115062683317730) was inspected read-only
in Edit. Its exterior starts and nearby chest positions support the configured
approximately 35-stud first-container distances. No open Studio source was edited,
no Play session started, and no production profile was loaded for this task.

Fresh cold-open, actual text fit/screenshots, real controller/touch devices,
multiplayer spectator/results coexistence, collision/pathfinding and published
DataStore durability remain unverified. Follow the
[manual checklist and next-playtest recommendations](../../../ONBOARDING.md).
Only mathematical map proximity is claimed; shared/random loot and dangerous
routes are intentionally retained. Zero-Cash optional milestones provide visible
recognition rather than repeatable monetary progression.

## Reproduce

With Python and Luau 0.722 plus its adjacent compiler:

```text
python Scavenger/tests/run.py --luau /path/to/luau --report Scavenger/validation/2026-10-21/onboarding/automated-results.json
python Scavenger/tools/sync_place.py
```

On this machine the Luau binaries live at
`Scavenger/tools/.scratch/luau-0.722/`; Python is the bundled workspace runtime.
Set TEMP/TMP to workspace `.scratch` for the test bundle. Binary tooling reuses
the pinned `lz4`/`zstandard` packages in `Scavenger/tools/.deps` through PYTHONPATH.
