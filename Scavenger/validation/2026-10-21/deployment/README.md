# Randomized deployment and personal extraction evidence

Implementation, configuration, modified files and the required Studio pass are
documented in [DEPLOYMENT.md](../../../DEPLOYMENT.md).

## Executed checks

The [automated report](automated-results.json) records the actual successful Luau
CLI run, executable hash, check names and source hashes. It includes the combined
workspace's current death-drop/spectator work, alongside the deployment feature.
The suite runs actual exported source with deterministic Roblox API doubles.
The report's `compiled_luau_files` and `checks` fields are the definitive counts.

Feature coverage includes:

| Requested behavior | Executed coverage |
| --- | --- |
| Weighted counts 1–4 | Exact interval boundaries and 100,000 seeded draws; each frequency within one percentage point of defaults |
| Availability normalization | Zero/one/two/three ready-player cases, unavailable starts and configured capacity |
| Fair participation / excess players | Existing next-round queue regression, seven-player fixtures, 100 rounds of oldest-participation selection |
| Unique and asymmetric starts | Counts 1–4, west-only/east-only/cross-map pairs, overlapping candidates, a fifth future location |
| Interior activation/replacement | Threshold/nonactivation/no-valid-candidate cases; exactly one replacement at each count; 40,000 joint draws checking independence |
| Interior validity | Adapter checks for floor support, obstruction, loot spacing and escape-path failure |
| Extraction selection | Opposite regions, distant interior exits, rejection of near/interior exits and balanced randomized usage |
| Server authorization | Wrong exit, malformed zone, distance, stale round, ignored forged remote destination and zone invalidation |
| Solo lifecycle | Successful six-second extraction/payout and final cleanup without opponents |
| Private map / world presentation | Actual presentation module creates one own marker/prompt/beacon, replaces stale assignments and clears on state transitions |
| Hidden spawn information | No replicated spawn/exit coordinate lists, no spawn payload or count, privatized pads, no spawn HUD/legend |
| Registry privacy | Actual registry rejects private objects, old public spawn tags and a landmark reclassified as extraction |
| Spectator privacy | No target extraction marker, immediate elimination/character cleanup, existing spectator regressions |
| Deployment departures | Pathfinding coroutine yield with concurrent StartRound rejection, departure before eligibility refresh and during deployment |
| Round cleanup / gameplay regression | Existing inventory, loot, medical, economy, marketplace, secured rewards, profiles, Classic, spectator and boss suites |

## Saved place

[place-preservation.json](place-preservation.json) compares the original local
workspace snapshot against the integrated root RBXL, including the pre-existing
local map edits. It confirms preservation of all **1,796 existing instances**,
every existing non-Source property and every geometry chunk. Four legacy spawn
parts and their labels move from Workspace to ServerStorage. Seven modules are
appended across the combined workspace features; the deployment feature adds
four of those. All **37 mapped runtime exports** match the saved place.

No map regeneration was run. QA scripts are excluded from runtime installation.
The existing header/ModuleScript arrays and parent references are extended only
where required. All unmapped script sources remain unchanged. The report records
the before/after binary hashes and explicit allowed changes.

## Reproduction

Use Luau CLI 0.722 (`luau` and adjacent `luau-compile`) and Python. Binary sync
also requires `lz4==4.4.5` and `zstandard==0.25.0`. Temporary tools downloaded for
this run are in the ignored project `.scratch/` directory.

```text
python Scavenger/tests/run.py --luau <path-to-luau> --report Scavenger/validation/2026-10-21/deployment/automated-results.json
python Scavenger/tools/sync_place.py
python Scavenger/tools/validate_deployment_place.py --before <original-local-snapshot.rbxl> --report Scavenger/validation/2026-10-21/deployment/place-preservation.json
```

The snapshot used during this task is `.scratch/before.rbxl`, copied before any
place changes. The read-only sync check does not modify the place. `--write` is
required to synchronize changed exports. On a restricted Windows environment,
point `TMP` and `TEMP` at a writable project temporary directory before tests.

## Not executed

The connected Roblox Studio reported **“Place is not open.”** No Studio place
was edited or played, and nothing was published. Real collision/navigation,
interior accessibility and balance, multi-client replication/streaming, actual
prompt input, rendered minimap/world map, touch controls, persistence and lobby
teleport require the [Studio checklist](../../../DEPLOYMENT.md#validation-and-release-limits).
The disposable `DeploymentQA.server.luau` supplies a real geometry/path probe.
Its failure means the interior candidate must be adjusted before release;
runtime safety checks deliberately skip invalid candidates.
