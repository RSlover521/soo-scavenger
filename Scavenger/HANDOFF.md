## Mandatory extraction — 2026-10-26

Extraction must finish before the server’s 600-second deadline. Global toxic gas
eliminates every remaining scavenger at timeout; unsecured loot earns no Cash.
Successful extractions and protected inventory remain safe. Earlier timer-survival
payout descriptions are superseded. See [implementation, automated evidence and
required Studio checks](validation/2026-10-26/mandatory-extraction/README.md).

# First-time scavenging experience — 2026-10-21

For the consolidated current cloud checkpoint and continuation commands, start
with [the root HANDOFF.md](../HANDOFF.md). Older sections below are historical.

Read [ONBOARDING.md](ONBOARDING.md) for stages, failure recovery, controls,
persistence, exact file ownership, objective configuration and the Studio checklist.
[Current evidence](validation/2026-10-21/onboarding/README.md) records 765 passing
deterministic checks, 62 compiled Luau files and saved-place preservation. Four
modules were added; all 1,804 prior instances/properties and geometry remain.
Tutorial and milestone flags share the existing leased profile; reward defaults
add zero Cash. The open Studio place was inspected read-only and left in Edit.
Fresh engine rendering, real multiplayer and published persistence remain pending.
No publication or production data access occurred. Existing local work was retained.

# Selective death drops — 2026-10-21

Read [DEATH_DROPS.md](DEATH_DROPS.md) for the shared chest/container flow,
per-record protection, concurrency/cleanup contract, modified files and Studio
checklist. [Current evidence](validation/2026-10-21/death-drops/README.md) records
automated results and saved-place preservation. Death bags require individual
Take; purchased supplies now stay protected. Older behavior below is historical.
The pre-existing deployment work is preserved; no spawn allocation or extraction
assignment code was authored for this feature. Studio has no open place, so
fresh multiplayer, collision, rendering and persistence validation is pending.

# Wasteland Commander triple-damage update — 2026-10-14

Current: [triple-damage revision](validation/2026-10-14/boss-triple-damage/README.md).
Damage is now 48, exactly three times the prior heavy rifle. Normal bursts prepare
their next aim after each shot, retaining a full shot interval of lag; the marked
volley stays locked. Base HP, player weapons, rewards, cover and timings remain.
365 checks and seven fresh engine lethality checks pass; all 34 Luau files compile.
The stationary 200-HP account naturally died to five NPC hits in 5.11 seconds;
cover still blocked damage. Saved sources are synchronized, Studio is in Edit
and fixtures are discarded. BossLethalityQA is a disposable
natural-defeat/cover fixture. The broader lifecycle QA now heals after nonlethal
hits and is not a damage benchmark. The records below belong to older profiles.

---

# Wasteland Commander heavy-rifle update — previous checkpoint — 2026-10-14

See [current tuning and evidence](validation/2026-10-14/boss-heavy-rifle/README.md).
The Commander now uses four 16-damage shots per burst, 1.8-degree spread, a
24-round heavy rifle, 130-stud range and shorter attack pauses. Its rifle model
has a stock, magazine, barrel and sight. Base HP and player weapons are unchanged.
The reload and marked-volley warning remain fair counterplay windows.
363 deterministic checks and 17 fresh single-client Studio checks pass; all 33
Luau files compile. Studio is back in Edit, fixtures discarded and root place
sources synchronized. Unassisted pistol-only
and geared solo/group timing still need player tests. Earlier records below
describe the original tuning and should not be used for current damage values.

---

# Wasteland Commander initial checkpoint — 2026-10-14

Implemented in the root place and exported sources. Read [BOSS.md](BOSS.md) and
[the current evidence](validation/2026-10-14/boss/README.md). The confirmed open
Studio place was updated with explicit permission, tested in Play, then returned
to Edit. No publication. Runtime QA scripts/fixtures were discarded by stopping.

Config.Boss owns balance/location/cover/rewards. One server R6 Commander spawns
at the west courts during Active rounds. The existing Blaster validation feeds a
small server damage adapter; NPC bullets use normal Humanoid damage. Two-phase
FSM, path throttling/stale-result cleanup, responsive health bar, per-contributor
personal caches and configurable respawn are implemented. Backpack/extraction,
cash, healing, death, weapon balance and persistence systems are reused.

360 deterministic checks and compilation of 33 Luau files pass. The corrected-rig
single-client engine harness passed 17 checks, with additional actual Deagle,
render/text-fit and final-player death checks. Live fixtures used teleport/anchor,
server damage, a partially spent magazine and shortened respawn. Default-spread
damage, a measured 3.87-second reload, path movement, cover, phase/volley, reward
pickup and occupied respawn passed. This does not certify solo/group balance.

All 1,504 pre-existing saved instances/geometry are preserved; four modules were
added and 24 exported sources synchronized. Engine testing installed matching
sources in the open place; cold-reopen the patched root binary next. Also test
multiple real clients, disconnects, default 120-second respawn, actual touch and
published cash-out/persistence. Do not install BossGameplayQA in a saved place.
The checkpoint descriptions below are historical.

---

# SOO Scavenger — sellable item presentation — 2026-10-14

Current Studio follow-up: [rendering repairs and actual tests](validation/2026-10-14/item-presentation/studio-followup.md).
All nine original icons are generated, uploaded and verified in real Play.
Compact clipping, artwork loading and long-text truncation are fixed. Desktop,
narrow portrait and short landscape checks and actual Take/Drop/Sell pass; the
3,400-Cash sale cannot be repeated. 292 automated checks pass and 25 files compile.
Studio is in Edit with default simulation and no fixtures; root place and Edit
Config/client sources are synchronized. Prices/server logic/map are preserved.
No publication occurred. The paragraph below records the initial checkpoint.

The root saved place and current exports now extend the existing item rows with
icons, nine centralized flavor descriptions and graceful metadata/artwork
fallbacks. Only Config and the Scavenger client embedded sources changed. Existing
prices, gameplay fields, server selling and inventory operations are preserved.
No rarity tiers were introduced. All icons currently use the existing Roblox
placeholder; no original artwork was generated or uploaded.

[Implementation, description list, modified files and Studio checklist](validation/2026-10-14/item-presentation/README.md).
[All nine missing icons and generation/import prompts](ARTWORK.md).
291 deterministic checks pass and 25 Luau files compile; all 19 mapped exports
match the saved place, with 1,504 instances / 2,714 non-Source chunks preserved.
Studio reports no open place, so real rendering/touch/asset loading and engine
selling remain untested for this revision. No open Studio session was changed or
publication performed. Reopen the authoritative root place for the manual pass.

---

# SOO 2 — spectator implementation — 2026-10-09

The root `SOO Scavenger.rbxl` now embeds spectator mode for Scavenger elimination,
extraction and blocked late joins, plus Classic elimination. Third-person targets,
touch/arrow switching, timer/loading/empty overlay, safe lobby bodies, validated
streaming focus and camera/control/UI cleanup are integrated with existing managers.
Scavenger reward statuses, earned Cash, ownership, prices and profiles are preserved.
Classic first team pick during a running round remains allowed; eliminated players
respawn safely and cannot reenter until next round. No Classic extraction exists.

[Implementation, exact script list, evidence and Studio checklist](validation/2026-10-09/spectator/README.md):
264 deterministic checks pass; 25 files compile. All 19 mapped exports match the
saved place, with 1,504 instances and 2,714 non-Source chunks preserved. Only 12
embedded sources changed. Existing Studio Play/Team Create sessions were not edited;
reopen the saved root file. Fresh real multiplayer, touch/rendering, streaming,
published teleport and persistence checks remain required. No publication occurred.

---

# SOO 2 — Scavenger UI polish — 2026-10-09

The root saved place and exported Scavenger/Shop clients now contain consistent
panels, larger touch controls, responsive scrolling, carried value/Cash displays,
an extraction progress bar and clear loading/pending/empty/error states. Existing
inventory and shop remotes add optional request/result metadata. The server
acknowledges inventory rejections and always refreshes purchase ownership; gameplay
authority, values/prices, durations, Classic behavior and profile schemas remain
unchanged. No gem/workstation systems were added.

See [the UI polish evidence and checklist](validation/2026-10-09/ui-polish/README.md).
All 206 deterministic checks pass and 20 Luau files compile. Exactly four embedded
scripts changed; 15 exports match the saved place and all 1,504 instances / 2,714
non-Source chunks are preserved. Earlier uncommitted workspace changes remain.
This task did not update an open Studio session or publish. Reopen the root RBXL
for fresh desktop/mobile, real multiplayer and persistence testing; historical
Studio passes below are evidence for earlier revisions.

---

# Independent Scavenger economy — 2026-10-09

The root place and current exports now use independent Scavenger Cash. Read
[ECONOMY.md](ECONOMY.md) for every price, supply/progression calculation, safe
additive profile migration and deployment caveats. Cash and purchased weapon
ownership persist under the existing profile lease. Successful extraction/timer
survival pays carried loot automatically; old secured stash remains sellable.
Classic Coins, prices, kill rewards and per-round behavior are preserved.

Current evidence is in `validation/2026-10-09/economy/`: 162 passing deterministic
checks, 20 compiled Luau files, 15 mapped scripts matching the saved place, and all
1,504 instances / 2,714 non-Source chunks preserved. The open Studio Edit
place was inspected only and has not received this economy revision. Reopen the
root RBXL; no publication or production data access occurred. Fresh Studio,
real multiplayer and published persistence testing remain pending. Older historical
instructions below describing selling extracted loot, Coins or session-only
Scavenger purchases are superseded by ECONOMY.md and the current TESTING.md section.
Drain old Scavenger servers during deployment; their old profile writer drops
the new fields and must not run after the additive migration.

---

# Empty battlefield timer fix — 2026-10-09

Current exports and the saved root RBXL now complete the battlefield immediately
after its final participant dies, extracts, disconnects or loses its character.
Service uses existing participant states and the guarded EndRound path; Results
broadcasts Deadline=0 while a private deadline preserves the Results pause.
Death/reward/profile/cleanup behavior and Intermission remain intact. A fallback
also excludes dead/missing characters whose Active status has become stale.

All 132 deterministic checks pass; 19 Luau files compile. Only the embedded
Service source changed in this update; all 1,504 instances and non-Source chunks
were preserved. See `validation/2026-10-09/round-timer/` for the precise root-cause
findings, evidence and fresh Studio checklist. No fresh engine gameplay test was
performed. The open published-place Studio Edit window still has its pre-fix
Service; reopen the updated root RBXL for testing.

---

# Chest UI follow-up — 2026-10-09

The reported missing chest UI was caused by testing the older scripts in the
open published Studio place, `RSlover521's Place: 10092026_1`. With explicit user
authorization, its Scavenger/runtime exports were updated from the tested project.
The previous 15 mapped scripts are backed up in
`validation/2026-10-09/studio-before-chest-ui-fix.json`.

Actual fresh single-client Studio Play now verifies E-hold opening without automatic
collection, visible item names/values and Take buttons, selective pickup, Backpack
tab switching, Drop freeing capacity/value, empty chest behavior, and cursor
restoration. A second final-source Play verified the same core flow and corrected
footer clipping: Client now sizes its window against ScreenGui.AbsoluteSize,
which excludes Roblox's top bar/device safe insets. Test positioning used temporary
teleporting, anchoring and a scriptable camera; those fixtures were removed and
Play stopped. Studio is left in Edit mode; changes have not been published.

The saved root place is synchronized too. All 108 deterministic checks pass and
19 Luau files compile. `studio-chest-ui-results.json` records actual test scope;
real multiplayer, touch hardware and published services remain untested for this
revision. Save the Studio edits through the user's normal workflow before closing
that published-place window; the local root project file already contains the fix.

---

# Inventory overhaul checkpoint — 2026-10-09 (initial implementation)

The root `SOO Scavenger.rbxl` and current exports include the manual looting and
backpack overhaul. Hold E to inspect chest contents, Take individual items,
and use V/Bag plus the Backpack tab to discard carried items. Shared viewers
receive remaining contents after each pickup. Existing 24-slot capacity is
retained and enforced for individual pickups and death-bag recovery.

`Config.luau` centralizes CarryLimit, InteractDistance and DiscardDroppedItems.
Manual Drop permanently discards by default; false disables that action until
physical drops are implemented. Each round item has a unique server-issued
InstanceId. The server validates the open chest session, current round, alive
participant, distance/sight, item existence and free slots. Transfers/removals
do not yield. Counts remain the authoritative extraction/stash/profile format;
the parallel BackpackItems index identifies individual transient items and
is cleared/transferred on healing, death, extraction and round deployment.

Changed runtime exports: Config, Ledger, Service, Client. Updated the existing
GameplayQA harness, test runner, deterministic server tests and added client
callback/layout tests. See `validation/2026-10-09/` and the latest TESTING.md section
for current evidence and fresh Studio steps. Automated checks cover contention,
capacity, invalid requests, drops/replays, reward conservation, existing round
mechanics and client transitions. No fresh engine gameplay/UI/multiplayer or
published-service validation is claimed for this revision.

The already-open Studio instance is a published place with older scripts. It
was only inspected; no Studio source edits, save or publication occurred. Reopen
the updated root file for testing. The source-only sync preserves the existing
saved place's non-Source chunks, including preexisting map edits.

---

# Local Studio handoff - 2026-10-05 (historical)

This is the current checkpoint, superseding the historical sections below.
Started from Cloud commit `54f8aae26e98dd6dbd326ac68d2cc709075ee775` on `main`.
The authoritative root `SOO Scavenger.rbxl` now includes the small local fix below;
all 15 runtime exports match it and all 1,504 instances/non-Source chunks remain
preserved. Do not open the historical ZIP or rerun BuildMap.

## What changed locally

- Reproduced a fifth-client bug: profile loading completed and internal state/HUD
  said Waiting, but the replicated `ScavengerStatus` attribute stayed Loading
  until the next round. `Service.addPlayer` now publishes Waiting immediately
  after installing the loaded state. Added a regression check. This fix passed
  the mocked suite and was synchronized into the saved place and Studio Edit
  source; a fresh Studio join with the patched source is still required.
- Fixed Windows cp1252 decoding failures in the Python test/sync tools by using
  explicit UTF-8 for Luau sources, temporary bundles, reports and captured output.
- Removed the machine-specific Studio `.rbxl.lock` file from version control and
  ignored future lock files; the local Studio lock itself remains untouched.
- Added actual Studio evidence under `validation/2026-10-05/`. No new gameplay
  features, map edits, economy changes, publication or production data access.

## Actual validation

- PASS: normal Studio Play and a real local server with four clients, then a
  fifth waiting client. Four distinct starts, shared chest contention/replication,
  actual Blaster PvP death, cross-player death-bag recovery, extraction while
  others remain active, extracted-player protection, timeout securing, queue
  priority and next-round container/drop reset were exercised.
- PASS: real E/V/J/Y/B interactions; both exits; sell 129 Coins, buy AK-47 for 75,
  retain 54 Coins and exactly one AK-47/Deagle five seconds after death and five
  seconds into the next round. No delayed shop callback reset was observed.
- PASS with fixture limits: six-second extraction and damage/movement cancellation;
  remote replay checks; desktop and landscape phone simulator inventory/shop
  layout; engine paths from all four starts. Some tests used runtime teleports,
  anchored characters, shortened deadlines or temporary scripts. These were
  isolated Play-session fixtures, never installed in the saved place.
- PASS: 55 deterministic automated checks and compilation of all 18 Luau files.
  `validation/2026-10-05/automated-results.json` is the latest automated report;
  the 29/54-check reports are historical. See TESTING.md for precise limits.

## Next developer / Cloud instructions

1. Read TESTING.md and the evidence README before drawing conclusions. Preserve
   the school, existing Blaster/shop/TDM integrations and session-only weapons.
   Keys/vaults remain deferred. Make only demonstrated, minimal fixes.
2. First remaining Studio regression: cold-start the patched place, join a fifth
   client during a full round and verify ready=true, internal Waiting and
   replicated Waiting agree before the next round. The fix has not yet had this
   final live retest.
3. Investigate the C12 stair route through actual player traversal. An automated
   Humanoid MoveTo route stalled near (-122.10, -101.97, 233.62) despite a successful
   computed path; the return upstairs route succeeded. This is an unresolved
   navigation observation, not proof the map needs rebuilding. C12 itself was
   lootable from its level-floor side. Confirm C06 using the real prompt as a
   living participant; only its service path was conclusively exercised.
4. Finish occupied-start fallback in real clients, precise isolated healing
   amounts, full unassisted route traversal, touch controls and remaining UI
   polish (inventory notification/footer overlap and small phone text).
5. Published persistence/reconnect/leases/shutdown and lobby teleport remain
   NOT TESTED. Local placeId/gameId were 0 and Studio uses session-only profiles.
   Use a private test experience with a separate DataStore name; do not touch
   production data. Cloud mocks cannot substitute for these service tests.

The core loop has substantial real Studio evidence, but this is a continuation
checkpoint, not a claim of exhaustive validation or readiness for public release.
Studio was returned to Edit mode. Reopen the root place for a fresh test session.

---

# Cloud continuation checkpoint (historical)

The current **root `SOO Scavenger.rbxl` contains the updated gameplay scripts** in
the existing deathschool map. Exported sources match the embedded scripts. Open
that file in Roblox Studio; no BuildMap or manual script installation is needed.
The old ZIP and `backup/` are historical migration artifacts.

## Changes in this cloud continuation

- Preserved all 1,504 saved instances, four starts, 14 containers, two exits,
  terrain, map geometry and manual placements. Only the three binary Source
  property chunks were updated; all other 2,714 chunks remained byte-identical
  to the original repository place. The embedded scoreboard ping fix was missing
  from that original binary and is now included.
- Completed round progression: finish early after all deployed scavengers are
  done; retry waiting players while starts are available; try another unused
  start if the first is occupied; honor MaxPlayersPerRound; reject duplicate
  StartRound calls that could otherwise refill containers mid-match.
- Extraction now listens for health decreases as well as checking position, so
  a hit followed by healing between polling ticks cancels extraction. Centralized
  cleanup removes extraction listeners on completion, death and disconnect.
  Secure rejects premature extraction and out-of-phase timer requests.
- Normal tools are retained through active deaths and safe-area resets, and
  cannot be manually dropped. Scavenged death bags still contain only unsecured
  item counts. Purchased weapons remain session-owned through existing shop logic.
- Shop purchases require a live character and successful tool delivery before
  debit/ownership. Missing templates/backpacks cannot consume Coins. Client
  readiness now requests the catalog through the existing SendCatalog remote,
  fixing the possibility of missing its one-shot initial event.
- Profile leases are unique per join (including reconnects to the same server).
  Final saves detach player state before yielding, wait for in-flight saves and
  snapshot current stash/Coins. Failed extraction/sale saves immediately disable
  rewards and shop access and disconnect the player with an honest save warning.
  Shutdown tracks outstanding releases and loading profiles. Save state reaches
  the HUD. Live service guarantees remain unverified.
- Blaster damage/shot validation now also enforces phase and deadline. Existing
  fall damage ignores safe-area players and nonfinite reports. The shared kill
  tracker skips live DataStore access during Studio sessions; published behavior
  is preserved. Failed asynchronous lobby teleports can be retried.
- Inventory closing restores prior mouse state; hidden inventory does not force
  cursor changes while the existing shop owns the screen.

## Validation in this continuation

- Luau 0.722 compiled all 18 current Luau files (including the QA/test harnesses).
- **54 automated checks passed** using the actual exported server modules with
  deterministic Roblox API test doubles. See `cloud-qa-results.json` for current
  names, source hashes and limitations. Coverage includes the gameplay flow,
  distinct starts/queue, delayed shop callbacks, loadout restoration, save/release
  races, stale leases, failures, PvP boundaries and early round completion.
- The binary sync utility verified all 15 exported runtime scripts match the
  place and proved every non-Source chunk stayed unchanged. Geometry was not
  regenerated or reserialized. The legacy ToolDropSystem remains disabled.
- **No Studio gameplay, real multiplayer, UI/physics, teleport or live DataStore
  validation was performed in the cloud.** The 29 checks in `qa-results.json`
  remain historical evidence. They are not a fresh pass of this revision.
- `GameplayQA.server.luau` now clears stale result attributes, checks its
  single-client precondition, waits for asynchronous round callbacks and restores
  its temporary timing configuration. It remains a manual destructive harness,
  not embedded in the game.

Read `TESTING.md` for reproducible commands and the local Studio checklist. The
first required local regression is **sell -> buy AK-47 -> death -> next-round
retention**, observing Coins at least one second after each round transition.
Then run real multiplayer, timer survival, mobile/UI and published persistence
checks. No game publication has been performed.

## Deliberate limits

Keys/locked rooms are deferred. Secured stash and Coins persist in published
servers; purchased weapon ownership is session-only, matching the existing shop.
Studio uses session-only profiles. Unsecured loot is forfeited on departure or
shutdown. Save outages can lose changes since the last successful write; the
code stops further play when a save fails rather than promising durability.
The existing client-reported fall damage model and movement replication are
retained; this pass is not a complete movement/anti-cheat redesign. Existing
sound/animation authorization still needs checking under the publishing owner.

---

# Original migration checkpoint (historical)


Implemented directly in the existing deathschool classic school map. User requested a stopping point to shut down the laptop and migrate to cloud. Studio is stopped in Edit mode. No cloud publication was performed.

## Implemented
- Four starts: Northwest Walk (-300,-129.31,60), Southwest Walk (-300,-129.31,380), Northeast Parking (300,-130.67,60), Southeast Service Road (310,-130.67,370). All four had successful navigation paths into the school.
- 12 globally shared treasure chests and 2 medical cases placed on existing floors. Chests stay visibly open/empty until the next round. Perimeter, School, HighValue, and Medical loot tables are centralized in Config.luau.
- Unsecured inventory, shared recoverable death bags, preserved weapon loadouts, a secured stash, selling into the existing Coins/shop, and consumable healing supplies.
- Court Exit (-430,-130.67,260) and East Exit (330,-129.31,265). Start extraction with E, then remain inside for six seconds. Leaving or taking damage cancels. Securing is idempotent.
- Ten-minute rounds, one life, four participants per round; extra players wait and receive priority in following rounds. Living participants automatically secure loot at timeout. Extracted/eliminated players wait on the existing safe platform.
- HUD and inventory: E search/extract, V inventory, J heal, Y sell secured items at the safe area, B existing weapon shop.
- Seven valuables: Copper Wire 12, Pocket Watch 25, Vintage Camera 40, Silver Medal 55, Gold Chain 85, School Trophy 120, Cut Sapphire 180. Medical items: Field Bandage 8/30 healing and First Aid Kit 20/65 healing.
- Server-authoritative container claims, inventory changes, distance/line-of-sight checks, healing, selling, and extraction. Client requests cannot name arbitrary rewards.
- Published-server profile persistence with UpdateAsync session leases; Studio intentionally uses session-only data. Persistence has NOT been tested against live DataStores.

## Existing integrations
Preserved Blaster combat, StarterPack/weapon inventory, ShopServer/ShopClient, Coins, FirstPersonEvent, round-phase event, scoreboard settings, chat, and original Red/Blue spawn objects. ReplicatedStorage attribute GameMode="Scavenger" selects the new mode; original TDM source remains guarded in place. Disabled ToolDropSystem remains disabled. Original integration scripts are backed up in backup/.

Shop purchases and coins now survive Scavenger rounds; kill coin rewards are disabled for this mode. Purchased weapons are preserved during this server session. Weapon purchase ownership is not persisted across reconnects, matching the original shop's temporary ownership model; secured stash and Coins are persisted in the new profile.

## Test evidence and follow-up
Live keyboard E successfully looted a chest and displayed its open/empty state. Runtime harness passed 29 checks covering duplicate rejection, distant requests, death drops, preserved loadout, recovery, extraction cancellation on damage/movement, extraction/sale replay protection, timer securing, and ownership conservation. See qa-results.json and GameplayQA.server.luau.

The harness used one connected client and temporarily made that player an eligible survivor for death-bag recovery. Two-inventory ownership transfer was also tested in pure server logic. A real multi-client match remains necessary.

IMPORTANT: after the passing harness, an asynchronous existing Shop RoundPhase listener reset Coins. Fixed the real round-start call to skip reset in Scavenger; the previous synchronous test assertion had run before the event callback. The cloud continuation now covers delayed callbacks with simulated APIs; a fresh Studio playtest with a delay after round transitions and a sale -> buy AK-47 -> death -> next-round retention test is still required. Do not treat the old coin-survival assertion as conclusive.

Also fixed an existing ShopClient forward-reference error and protected a restricted scoreboard ping API call. Changed healing from H to J to avoid existing chat's H shortcut. These last small edits need a fresh playtest after migration.

Existing unrelated asset authorization failures affect sounds/animations. Existing SubPlaceKillTracker errors in this unpublished local place because it accesses DataStores immediately; Scavenger itself bypasses live persistence in Studio. Keys/vaults were intentionally deferred.

The implementation sources and integrations are saved locally. GameplayQA is a manual Studio-only harness and is NOT installed in the saved map. BuildMap is a one-time edit-mode builder and refuses to replace an existing ScavengerMap; do not rerun over manual placements. Scavenger-specific objects live under Workspace.ScavengerMap, ReplicatedStorage.Scavenger, ServerScriptService.Scavenger, and StarterPlayerScripts.ScavengerClient.

## Recommended next work
1. Open saved SOO Scavenger.rbxl and run a fresh playtest; verify delayed shop callbacks retain Coins and owned weapons.
2. Test with 2–4 real clients: unique starts, global chest contention, cross-player bag recovery, PvP/extracted protection, and round reset.
3. Verify published DataStore load/save, reconnect, session lease contention, and shutdown behavior before public release.
4. Review profile/save concurrency and economy balancing; add keys only after the main loop is stable.
