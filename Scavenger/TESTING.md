# Scavenger verification

## Local Studio results - 2026-10-05 (current)

Base revision: `54f8aae`. Tests below ran against that cloud implementation;
the Waiting-attribute fix was made afterward and verified by the automated
suite. It still needs a fresh Studio regression. Evidence and fixture caveats
are in `validation/2026-10-05/README.md`; raw results remain unchanged.

| Area | Result | Actual scope / remaining limit |
| --- | --- | --- |
| Saved place and integrations | PASS | Root place opened; school/ScavengerMap, four starts, 12 chests, two medical cases, two exits and existing systems retained. Final sync: 15 exports, 1,504 instances, non-Source chunks unchanged. |
| Startup / rounds | PASS | Normal Play; four actual clients deployed at distinct starts; fifth queued and received priority next round; early completion and timeout/reset exercised. Occupied-start fallback remains mock-tested only. |
| Global container claim | PASS | Two actual clients simultaneously held the same prompt; only Player1 received two Copper Wire. All four clients saw Looted=true, disabled prompt and SEARCHED / EMPTY. Next round reset confirmed. |
| Death / recovery | PASS | Player2 killed Player1 using existing Deagle client firing/controller. Victim became Eliminated; bag contained scavenged items, no tools. Player2 recovered both Copper Wire through E; bag removed, victim inventory empty. |
| Extraction | PASS | Real E at Court and East secured loot; East extraction left another player active. Controlled server fixtures verified cancellation on damage and movement, not complete at five seconds, complete after six. Some fixtures anchored characters; reward conservation came from the separate real loot/extract flow. |
| Safe area / replay | PASS within scope | Existing Deagle could not damage extracted Player2 or let Player2 damage active Player3. Repeated extracted-client Sell/Secure/Loot/Heal and malformed requests left only the legitimate 24-Coin sale, no stash/unsecured duplication, HP 100. This is not exhaustive exploit coverage. |
| Shop / delayed callbacks | PASS | Sold 129, purchased/delivered AK-47 for 75 through existing shop. 54 Coins and one AK-47/Deagle remained five seconds after equipped death and five seconds into next round. |
| Healing | PARTIAL / NOT TESTED | J consumed bandage and first-aid items in real Play. Health regeneration affected sampled values; exact isolated +30/+65 and repeated-heal timing require another live test. Automated validation passes. |
| Fifth-client status | FAIL / FIXED IN SOURCE | Loaded fifth client internally Waiting but attribute Loading. addPlayer now publishes Waiting; regression passes. Final patched-source Studio join remains NOT TESTED. |
| Containers / physics | PARTIAL / NOT TESTED | All except C06 conclusively interacted with using actual prompts, sometimes after runtime positioning/camera adjustment. C06 service loot/path worked, but later prompt attempt occurred while eliminated. C12 initially failed from stair side, succeeded from level-floor +X side. Full unassisted traversal remains incomplete. |
| Stair navigation | UNRESOLVED | C12-to-ground automated MoveTo stalled at waypoint 22 near (-122.10,-101.97,233.62), although PathfindingService reported Success. Return upstairs succeeded. Reproduce manually before changing geometry. |
| UI | PASS within scope | HUD, V inventory/mouse restoration, J/Y/B and E holds exercised. Desktop plus landscape iPhone simulator inventory/shop fit observed. Small phone text and notification/footer overlap need review; touch hardware and exhaustive resolutions NOT TESTED. |
| Logs | PASS within scope | No attributable gameplay exceptions found in reviewed server/client output. Known unrelated asset authorization errors retained in initial-output.txt; not repaired. Diagnostic probe/API-context errors were test tooling, not gameplay failures. |
| Persistence / teleport | NOT TESTED / BLOCKED | Unpublished placeId/gameId 0; Studio intentionally bypasses live profiles. No live load/save, reconnect, lease, shutdown or teleport claim. No production data touched. |
| Automated final regression | PASS | 55 checks, all 18 Luau files compile with Luau 0.722. Windows UTF-8 tooling fixes verified. These are deterministic doubles, separate from Studio evidence. |

### Reproduce final automated/sync checks

Use Python with `Scavenger/tools/requirements.txt` installed, plus Luau 0.722 and
the matching luau-compile executable in the same directory:

```sh
python Scavenger/tools/sync_place.py
python Scavenger/tests/run.py --luau /path/to/luau --report Scavenger/validation/2026-10-05/automated-results.json
```

Local Windows dependencies were installed only in temporary directories, not
committed. The report records source hashes. After future source edits, close
Studio or synchronize its Edit source before running sync_place.py --write;
reopen the authoritative root place so old in-memory scripts cannot overwrite it.

The checklist below remains useful for remaining regressions; its historical
cloud-only statements describe the earlier checkpoint, not the results above.

## Cloud evidence and limits (historical)

`qa-results.json` is the previous session's 29-check Studio report, preserved as
history. Its original synchronous Coins assertion did not prove the asynchronous
shop listener was safe. No new Roblox Studio session has run in the cloud.

`cloud-qa-results.json` records a fresh Luau CLI run of the current exported sources,
with SHA-256 hashes for those sources and the test harness. The runtime suite uses
deterministic test doubles for Roblox instances, events, time and UpdateAsync. It
executes the real Service, Ledger, Profiles, shop, damage rules and fall damage
code. It does not validate Roblox physics, actual remote replication, UI rendering,
asset permissions, event scheduling details, or live persistence.

## Cloud checks

From the repository root, with Luau 0.722 on PATH:

```sh
python3 Scavenger/tests/run.py
```

In the prepared cloud environment the runner also finds
`/workspace/cloud-tools/luau-0.722/luau`. Elsewhere pass `--luau /path/to/luau`.
The matching `luau-compile` must be in the same directory. To replace the current
cloud evidence after a successful run:

```sh
python3 Scavenger/tests/run.py --report Scavenger/cloud-qa-results.json
```

The suite covers four unique starts/fifth-player priority, blocked-start fallback,
global chest contention, capacity rejection without consuming a chest, distant
requests, cross-player bag recovery, duplicate claims, healing, damage/movement
extraction cancellation, securing/selling replay, timer survival, actual death
callbacks and normal loadout retention, delayed shop round callbacks, missing
templates/dead-character purchase rejection, late catalog synchronization,
same-server lease contention, concurrent save/release ordering, stale owners,
DataStore outages, disconnect mutation guards, automatic round progression,
safe-area fall damage and PvP boundaries.

## Keep the existing place in sync

The root RBXL already contains the current fixes. No manual installation or map
rebuild is required to try this revision in Studio. For later source edits:

```sh
python3 -m venv /tmp/scavenger-place-tools
/tmp/scavenger-place-tools/bin/pip install -r Scavenger/tools/requirements.txt
/tmp/scavenger-place-tools/bin/python Scavenger/tools/sync_place.py --write
/tmp/scavenger-place-tools/bin/python Scavenger/tools/sync_place.py
```

The prepared cloud environment has the same dependencies at
`/workspace/cloud-tools/rbxl-python/bin/python`.

Close Studio or save its current edits first. The sync command reads the current
place and patches only the existing mapped script Source properties. It refuses
missing/ambiguous script paths and verifies every other binary chunk is unchanged,
including geometry, terrain, attributes, object hierarchy and manual placements.
The default invocation is read-only and fails if exports differ from the place.
It does not import GameplayQA, tests or BuildMap. Never run BuildMap over the
existing ScavengerMap. If paths or source serialization change in a later Studio
version, resolve that explicitly rather than bypassing these checks.

## Required local Studio pass

1. Open the root `SOO Scavenger.rbxl` in Windows/macOS Studio. Use Play with a
   fresh session. Confirm `ReplicatedStorage.GameMode` is `Scavenger`, no TDM team
   picker appears, and the Scavenger HUD, existing shop and scoreboard work.
   Local profiles intentionally last only for the play session; API access is
   not needed for Scavenger or the shared kill tracker during Studio tests.
2. Verify each of the four starts remains on the existing geometry and has a
   clear route into school. Verify all 14 containers and both extraction zones
   are reachable. Static preservation proves placement was retained, not that
   current Studio physics/pathfinding works.
3. Hold E on a chest; check unsecured inventory, visible open/empty state and
   inability to search again. Use V/touch Bag; damage yourself, then use J/touch
   Heal on a medical item. Confirm closing the bag restores mouse control and
   using the shop while the bag is open does not trap the cursor. Test mobile UI.
4. Enter either green exit and press E. Moving outside its 16-by-16 pad or taking
   damage must cancel the six-second extraction. Successful extraction moves
   you to safety with secured loot. Spam E/Y and confirm no duplicated rewards.
5. Sell secured loot at the waiting platform, buy an AK-47 for 75 Coins through
   the real shop, and record the remaining Coins. In the next active round die
   with the AK-47 equipped. Confirm both purchased and starting weapons return
   once, the shop still shows ownership, and Coins remain correct after **at
   least one second** following round end and the next round start. Reset on
   the waiting platform too; normal loadout items must remain available.
6. Leave one survivor until the timer expires (temporarily reduce RoundSeconds
   in the required Config table for this isolated Play session). Remaining loot
   must secure once. When everyone extracts/dies/disconnects, Results should
   begin promptly, then a new round after results/intermission. Containers close
   and refill; old death bags disappear; four slots become available again.
7. Test 2–4 actual clients: simultaneous chest attempts, one player dying and a
   different surviving player recovering their bag, combat between neutral
   survivors, and no damage to/from waiting/extracted players. Test five clients
   separately for the waiting queue, plus late join near an occupied start.
8. Test Leave Room in a published test server, including a failed teleport and
   retry. A successful departure forfeits unsecured loot; secured loot persists.

### Optional destructive single-client harness

In a **dedicated one-client Studio Play session**, first loot C03 using the real E
prompt. While still Active, paste `GameplayQA.server.luau` into the **server**
Command Bar (or a temporary server Script). It moves/kills the player, alters
rounds, and simulates eligibility for recovery. Do not run in a live server.
It resets QAComplete/QAError first, records results in ReplicatedStorage.Scavenger
attributes, and now waits for delayed shop callbacks. Stop Play afterward. This
harness still does not replace the real shop-purchase and multi-client passes.

## Published persistence pass

Use a private test experience and a separate Config.DataStoreName when testing
against disposable data. Do not enable Studio access to production data.
Verify secured stash and Coins load/save across reconnects, sale/purchase then
immediate departure, simultaneous join/session-lease contention, delayed writes,
service failure, retry, and server shutdown. Unique per-join leases prevent a
previous session from overwriting its successor; the mocked tests prove the code
paths, not Roblox availability or DataStore limits. A failed save blocks gameplay
and asks the player to rejoin; it cannot guarantee unsaved progress survived an
outage. A crashed server's lease may remain locked for up to 180 seconds.

Purchased weapon ownership remains session-only, as in the original shop.
Secured loot and Coins persist; unsecured loot is forfeited on departure/shutdown.
The existing global kill leaderboard remains enabled in published servers and
is separate from Scavenger Coins. Existing sounds/animations may still require
asset authorization for the publishing owner. Keys/vaults are deferred.
