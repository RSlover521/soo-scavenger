# Local Studio handoff - 2026-10-05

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
