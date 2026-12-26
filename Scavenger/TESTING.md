## Mandatory extraction — 2026-10-26

Extraction must finish before the server’s 600-second deadline. Global toxic gas
eliminates every remaining scavenger at timeout; unsecured loot earns no Cash.
Successful extractions and protected inventory remain safe. Earlier timer-survival
payout descriptions are superseded. See [implementation, automated evidence and
required Studio checks](validation/2026-10-26/mandatory-extraction/README.md).

# Onboarding and optional objectives — 2026-10-21

See [the 18-scenario Studio checklist](ONBOARDING.md#roblox-studio-validation-checklist)
and [executed automated evidence](validation/2026-10-21/onboarding/README.md).
The full suite now tests actual tutorial policy, same-lease profile persistence,
optional objective deduplication/rewards, real Service event hooks and actual new
UI callbacks. The existing inventory client suite isolates OnboardingUI; a separate
`onboarding_ui_runtime.luau` tests it directly. Viewport-bound checks are not proof
of engine text rendering, touch hardware or minimap overlap.

# Spectator flight and player perspective — 2026-10-21

See [spectator controls and full Studio checklist](SPECTATOR.md) and
[current test evidence](validation/2026-10-21/spectator/README.md).
Eliminated players no longer respawn during Active; the former third-person-only
spectator instructions are superseded. The camera defaults to Free-Roam and can
switch to a head-based first-person approximation. Actual device input, rendering,
streaming and multiplayer still require the listed Studio checks beyond the
recorded three-client local live pass. See its fixture limits and the remaining
hardware/published-server checks in the current evidence folder.

# Randomized deployment and extraction — 2026-10-21

See [configuration, privacy rules and the required Studio checklist](DEPLOYMENT.md)
and [executed evidence](validation/2026-10-21/deployment/README.md).
`tests/run.py --luau <path-to-luau>` includes deterministic weighted-count,
fairness, spatial allocation, extraction authority and personal marker tests,
plus the existing gameplay regressions. New tests use 100,000 seeded count draws
and 40,000 combined count/interior draws, without claiming engine physics.

Older instructions requiring four participants, public starts, free choice of
exit, or admitting players into unused starts during Active are superseded.
The selected count is private and fixed for that round. A solo round is playable.
Use the temporary `DeploymentQA.server.luau` only for a Studio geometry probe;
do not install QA scripts in the saved or published game.

# Selective death drops — 2026-10-21

See [behavior, implementation and required Studio pass](DEATH_DROPS.md) and
[current automated evidence](validation/2026-10-21/death-drops/README.md).
The current death bags use the existing chest UI and individual item IDs;
equipped loadout, purchased supplies and secured stash remain protected.
Older purchased-supply death-loss and automatic bag recovery descriptions below
are superseded. Fresh Studio gameplay is pending: the connected Studio reports
no open place. No open Studio session or live profile data was changed.

# Marketplace — previous revision — 2026-10-14

See [marketplace design](MARKETPLACE.md) and
[validation evidence](validation/2026-10-14/marketplace/README.md).
451 deterministic checks pass; 37 Luau files compile. Single-client Studio
verified real buy/sell remotes, backpack limits, healing, finite ammo/reloads,
respawn conservation and desktop/landscape phone layout bounds. Real multiplayer,
published persistence, touch and screenshot visual review remain pending.
Open Market with N or its button; M remains the field map and B the weapon shop.

# Wasteland Commander triple damage — 2026-10-14

See [current tuning and engine evidence](validation/2026-10-14/boss-triple-damage/README.md).
365 deterministic checks pass; 34 Luau files compile. The rifle now deals 48 per
hit and corrects normal burst aim with a shot interval of lag. Fixed volley aim,
cover, warnings, reload and existing weapon damage/reward paths remain tested.
Use BossLethalityQA for natural defeat; the broader lifecycle harness replenishes
player health after nonlethal hits to prevent this profile interrupting later tests.
Earlier records below describe the previous tuning.
Seven live lethality checks also pass: actual 48-HP hits, cover protection, natural
defeat of a stationary 200-HP account in five hits/5.11 seconds, and round cleanup.
This is not a timed evasive pistol clear. Fixtures are discarded; Studio is in Edit.

---

# Wasteland Commander heavy rifle — previous revision — 2026-10-14

Latest tuning: [heavy-rifle settings and evidence](validation/2026-10-14/boss-heavy-rifle/README.md).
363 deterministic checks pass and 33 files compile. Damage is now 16 per shot,
four-shot bursts, tighter spread, a 24-round magazine and faster attack recovery.
The original implementation record below describes the earlier offensive tuning.
17 fresh single-client Studio checks also pass for the heavy rifle, with measured
damage, reload, cover, phase/volley, personal cache pickup and respawn. See the
current evidence for the stationary/anchored and shortened-respawn fixture limits.

---

# Wasteland Commander — initial implementation — 2026-10-14

See [boss implementation/setup](BOSS.md) and [evidence and remaining checklist](validation/2026-10-14/boss/README.md).
360 deterministic checks pass; 33 Luau files compile. A corrected-rig single-client
Studio harness passed 17 engine checks, plus actual Deagle hit, desktop render,
text-fit and player-death observations. Fixtures and limits are documented there.
The root RBXL and open Studio Edit sources are synchronized. Multiplayer boss
fights, unassisted balance timing, real touch, cold binary reopen and published
persistence remain unverified. The records below describe earlier revisions.

---

# Sellable item presentation — previous revision — 2026-10-14

Studio follow-up: [actual rendering repairs and Play evidence](validation/2026-10-14/item-presentation/studio-followup.md).
All nine original icons are uploaded and verified. Desktop/narrow portrait/short
landscape bounds, long wrapping, missing/denied artwork, Take/Drop and a 3,400-Cash
sale/replay pass. 292 deterministic checks pass; 25 Luau files compile. Studio is
back in Edit with default simulation, fixtures removed and saved sources synced.
Real touch hardware, multiplayer and private published persistence/asset access
still need testing. The following paragraph describes the initial checkpoint.

Read [the implementation, evidence and fresh Studio checklist](validation/2026-10-14/item-presentation/README.md)
and [the nine missing-icon prompts/import instructions](ARTWORK.md).
291 deterministic checks pass and all 25 Luau files compile. The root saved place
embeds the Config/client changes, with server code, prices, healing and map data
preserved. All icons currently use the verified built-in placeholder. No artwork
was generated/uploaded. Studio reports no open place, so actual rendering,
asset permissions/loading, touch and engine sale tests remain required.

---

# Spectator mode — previous revision

Read [the spectator evidence and all ten manual scenarios](validation/2026-10-09/spectator/README.md).
264 deterministic checks pass and 25 Luau files compile. The saved authoritative
root RBXL contains this revision; connected Play sessions were left untouched.
Fresh Studio multiplayer, desktop/mobile rendering, battlefield streaming,
Classic/Scavenger transitions and published lobby/persistence remain untested.
Older evidence below applies only to its recorded source versions.

---

# Scavenger verification

## SOO 2 UI polish — latest validation

Read [the UI polish validation and manual checklist](validation/2026-10-09/ui-polish/README.md)
for the current revision. It records 206 passing deterministic checks, compilation
of 20 Luau files, additive remote response contracts, preservation evidence and
the required fresh Studio desktop/mobile/multiplayer/Classic checks. No fresh
Studio or published-service validation was performed for this UI revision. Older
Studio results below apply to their documented source versions.

## Independent economy — 2026-10-09

Current deterministic evidence: `validation/2026-10-09/economy/automated-results.json`.
All 162 checks pass and 20 Luau files compile; all 15 mapped sources match the root place.
See [ECONOMY.md](ECONOMY.md) for prices, assumptions and migration. The current
tests cover both gamemodes and shop clients in addition to server/profile paths.
The saved root RBXL is synchronized; the open Studio Edit window is older.
No fresh engine Play or live DataStore test is claimed for this economy revision.

```sh
python Scavenger/tests/run.py --luau /path/to/luau --report Scavenger/validation/2026-10-09/economy/automated-results.json
python Scavenger/tools/sync_place.py
```

Fresh validation checklist (supersedes old Coins/sale instructions below):

1. Reopen root RBXL. A new Studio session starts with 0 Scavenger Cash and free
   Deagle. The Rare offers show Deagle 33,750, AK-47 50,000, MP5 65,000 and Sniper 150,000. Check both
   balance counters, chest/backpack values, compact phone layout and trader sign.
2. Take Copper Wire (900), another valuable and medicine. Drop the valuable and
   consume the medicine after damage. Extraction should immediately pay 900 once;
   Y/Sell must not pay again. Classic Coins must remain untouched. Check extraction
   cancellation, death-bag recovery and full 24-slot capacity with multiple clients.
3. In an isolated session, give a server state sufficient cash, publish its display
   and purchase each weapon. Rapid repeated/invalid names and insufficient balance
   must cause no debit/delivery. Delete a template temporarily in Play to test
   failed delivery. Check cash, owned buttons and exactly one restored weapon after
   death/round transition. Fixtures are disposable; never alter production cash.
4. Retest timeout: every remaining scavenger is eliminated, eligible loot is
   lost and no Cash is paid. Previously extracted players retain their rewards.
   Check the existing empty-battlefield timer behavior.
5. In a private published test experience using a separate disposable DataStore,
   seed a v1 profile with Coins, secured counts and an unrelated field. Confirm
   migration adds cash=0 without changing those fields; sale credits only new cash.
   Purchase, extract, leave immediately and reconnect: cash and ownership restore.
   Test concurrent servers/leases, failures, save serialization and shutdown.
6. Use a Classic test place with the shared shop integrations: original 75/125/225
   prices, 25-Coins kill reward and round reset remain; ScavengerCash never changes.
7. Play full rounds with 1, 2 and 4 players. Record route duration, items carried,
   medicine consumed, extraction rate and earnings. Compare ordinary vs upstairs
   runs and time to each weapon against ECONOMY.md; tune Config using observations.

Before rollout, deploy all economy sources together and drain older Scavenger
servers. Their v1 writer would drop new fields; do not roll back to that writer.
Studio intentionally does not persist across Play sessions; use private published
test servers for persistence claims. Historical results below belong to earlier
revisions and are not evidence for the new economy.

## Empty battlefield timer — 2026-10-09

The latest regression report is
`validation/2026-10-09/round-timer/automated-results.json`: 132 passing checks,
19 compiled Luau files. Existing gameplay tests still pass; new tests exercise
immediate completion on last death/disconnect, partial/final extraction and
disconnect, character reset, repeated/simultaneous callbacks, normal timeout,
timeout/death contention, stale dead Active status, initial deployment gating,
save failure, observer updates and client timer text. Results shows 0:00; its
configured pause and the following Intermission/round reset are preserved.

The saved root RBXL is synchronized. Fresh Studio gameplay and multiplayer
validation remain pending for this fix; the open published-place Edit window
was only read and still contains its pre-fix Service. Reopen the root file.
See `validation/2026-10-09/round-timer/README.md` for inspection findings and the
manual checklist. Earlier reports below describe earlier revisions.

## Manual loot and backpack overhaul — 2026-10-09

Follow-up: the missing chest window was reproduced as a version mismatch in the
open Studio place. After updating its scripts with user authorization, fresh
single-client Play confirmed E-hold opening, selective Take, Backpack/Chest tab
switching, individual Drop, empty chest state and mouse restoration. Actual
rendering exposed footer clipping; sizing now uses ScreenGui.AbsoluteSize rather
than camera viewport size. Final Play confirmed that the whole window/footer fits.
See `validation/2026-10-09/studio-chest-ui-results.json`. These tests used temporary
teleport/anchor/camera fixtures. Real multiplayer and touch tests remain pending.

Current sources and the root RBXL implement manual chest selection, individual
backpack drops, shared chest snapshots and server-enforced slots. The automated
report is `validation/2026-10-09/automated-results.json`. These tests run the real
Service/Ledger and Client code against deterministic doubles. Client checks cover
callbacks, UI contents, disabled actions, cursor restoration and authored viewport
sizes; they do **not** prove engine rendering, touch behavior or real replication.
The automated report is separate from the single-client Studio results above.
No fresh real multiplayer or published-service test was performed for this change.
The older Studio evidence below describes the previous automatic looting behavior.

Settings remain in `Config.luau`: `CarryLimit=24` (one item per slot),
`InteractDistance=10` studs, and `DiscardDroppedItems=true`. Setting discard to
false disables manual dropping; physical world drops are a future extension.
Existing recoverable death bags still use their original recovery prompt and
respect available capacity. Secured stash/profile counts are unchanged.

Fresh Studio checklist for this revision:

1. Open the **root saved place** in a fresh Studio session, or use the updated
   `RSlover521's Place: 10092026_1` Edit session. That open Studio place was updated
   with authorization during the UI follow-up; it has not been published.
2. Hold E at a chest/medical case. Its contents should appear with names, per-item
   values and Take actions; backpack usage must remain unchanged until Take.
   Take one duplicate item and confirm the other remains. Close/reopen; inspect
   an empty chest and an empty backpack. V or the Bag button opens the backpack.
3. In a disposable Play session, temporarily set the required Config table's
   CarryLimit to 2 before the round begins. Take two items; Take should display
   Full. Open the Backpack tab, drop one item, then return to the Chest tab and
   take another. Confirm carried value/slots update and no world object appears.
4. With two actual clients at the same chest, take different items and then
   attempt the same remaining item simultaneously. Both lists must update and
   the item must belong to only one backpack. With one slot left, rapidly
   request two items; capacity must remain at the configured limit.
5. Walk away from an open chest: its view should close, and stale requests should
   fail. Die/extract/end the round with a view open; item actions must stop.
   Next round refills containers and invalidates old item/container identifiers.
6. Drop a valuable before extraction. Complete the existing six-second extraction
   and sale; reward must include only carried items. Retest damage/movement
   cancellation, timeout elimination, death-bag partial recovery, shop purchases and
   retained weapon loadouts.
7. Test desktop, portrait and short landscape phone simulation: lists scroll,
   Take/Drop stay reachable, compact mode retains capacity and carried value,
   closing restores the cursor, and opening/closing the existing shop remains
   usable. Actual touch hardware is still needed for a touch claim.

Reproduce the current automated evidence with Luau 0.722:

```sh
python Scavenger/tests/run.py --luau /path/to/luau --report Scavenger/validation/2026-10-09/automated-results.json
python Scavenger/tools/sync_place.py
```

If the host blocks temporary-directory writes, set TEMP and TMP to an empty,
writable scratch directory inside the workspace before running the test runner.

## Local Studio results - 2026-10-05 (historical)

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
extraction cancellation, securing/selling replay, timeout elimination, actual death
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
   clear route into Alderbank. Verify all 14 containers and both extraction zones
   are reachable. Static preservation proves placement was retained, not that
   current Studio physics/pathfinding works.
3. Hold E on a chest; check manual selection, per-item Take and visible open/empty
   state without automatic collection. Use V/touch Bag; damage yourself, then use J/touch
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
   must be lost with no payout; the remaining scavenger must be eliminated.
   When everyone extracts/dies/disconnects, Results should
   begin promptly, then a new round after results/intermission. Containers close
   and refill; old death bags disappear; four slots become available again.
7. Test 2–4 actual clients: simultaneous chest attempts, one player dying and a
   different surviving player recovering their bag, combat between neutral
   survivors, and no damage to/from waiting/extracted players. Test five clients
   separately for the waiting queue, plus late join near an occupied start.
8. Test Leave Room in a published test server, including a failed teleport and
   retry. A successful departure forfeits unsecured loot; secured loot persists.

### Optional destructive single-client harness

In a **dedicated one-client Studio Play session**, first inspect C03 using the real E
prompt and manually take every item. While still Active and near C03, paste `GameplayQA.server.luau` into the **server**
Command Bar (or a temporary server Script). It moves/kills the player, alters
rounds, and simulates eligibility for recovery. Do not run in a live server.
It resets QAComplete/QAError first, records results in ReplicatedStorage.Scavenger
attributes, and now waits for delayed shop callbacks. Stop Play afterward. This
harness uses a one-copper fixture for its timer check and still does not replace
the real manual-selection, shop-purchase and multi-client passes.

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
