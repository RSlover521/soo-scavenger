# STASH paired deployment

## Local Lobby preview

Open the root `STASH Lobby.rbxl` in Studio and press Play. With both IDs zero, only Studio can start the Lobby bootstrap and shop locally. The menu uses session-only profiles. The Play button explains that matchmaking needs published places. Studio skips queue polling and reservations. Published servers still require the correct universe and role IDs. The production Lobby sends players to reserved Match servers in place `136710165814639`.

The builder patches the root Lobby's scripts in place in memory, retaining the waiting platform, trader, rails and empty interaction folders. Keep this file as the Lobby geometry source. The full map and Jeep belong to Match. The two files have independent instance IDs, so the build compares shared scripts by path and source. Use the private pair to verify real teleports before release.

## Release status on 2026-12-23 UTC

STASH universe `10784338001` has exactly two places. Open Cloud confirmed the root and Studio confirmed both IDs. The table lists local Studio downloads in `.scratch/cloud-20261223/`. Keep these backups outside the deployment directory and copy them to durable storage before cleanup.

| Role | Place ID | Download | SHA-256 |
| --- | --- | --- | --- |
| Start Lobby | 95959589801712 | Lobby-v14.rbxl | efcae1665e0ac6fd4b43b720585345536c975bbee1df486e4ccfa66ef984a4e4 |
| Match | 136710165814639 | Match-136710165814639-v2.rbxl | 7374121bbdbde928af431f5801fd5de8b1f5afe5f114dc9adf09831937e899f5 |

## Public deployment on 2026-12-23 UTC

Published the paired release from faba08d to existing STASH, Match first. Reopening the cloud places showed Match v6 and start Lobby v18. Each had 121 script paths and source fingerprints matching its build. Open Cloud confirmed public visibility, the original start place and a five-player Match limit. The [Match access override](https://create.roblox.com/dashboard/creations/experiences/10784338001/places/136710165814639/access) was previously verified as Secure within Universe only. No server shutdown was requested. Live teleports, durable player handoffs and cross-place settlement remain unverified.

The immediate pre-release Studio downloads in `.scratch/cloud-20261223/` are:

| Role | Download | SHA-256 |
| --- | --- | --- |
| Start Lobby | Lobby-v16.rbxl | 21a027a19daea9c3b65604ab06d45dd57dd7293c6953c06182d8b2047a7cc814 |
| Match | Match-136710165814639-v4.rbxl | db5bb93ad99d6ed5aec63dbba17a8a2c600a2ac1a9fb816831f424d599d44774 |

Studio denied permission grants for the following audio. Ask the asset owners to authorize universe 10784338001 or replace these with cleared sounds. Check playback in the Roblox client before marking them resolved.

| Sound | Asset ID |
| --- | --- |
| Sniper charger | 77327455352947 |
| Sniper equip | 136377888631306 |
| Sniper shot | 128984783044538 |
| AK-47 shot | 119891715088509 |
| MP5 shot | 118093534285174 |
| MP5 magazine removal | 121552111492508 |
| Deagle shot | 97701693149559 |
| Hitmarker | 110880421773596 |
| SoundService.Sound | 115310114356950 |

### Original reconciliation

All 30,063 paths and 113 scripts matched v13. Only nine service UniqueId properties differed across the decoded Lobby files. Match v2 had 84 serialized instances, default baseplate and spawn, and no scripts. Keep the pinned v13 world and previous RC unchanged. Recheck both current cloud versions and reconcile any later edits before deployment.

## Private setup

Open Cloud confirmed STASH Testing is PRIVATE. Its universe is 10793401306, its start Lobby is 98369647671318 and its Match sibling is 109345802234822. Place 77043844720813 is the root of a separate universe. Never select it for this rehearsal.

1. [Testing Match access](https://create.roblox.com/dashboard/creations/experiences/10793401306/places/109345802234822/access) showed 50 visitors and Fully Open during verification. Set Maximum Visitor Count to 5 and Direct Access Control to Secure within Universe only. Save and verify both values.
2. Verify the private universe and both IDs again before publishing. Back up both existing testing places with Download a Copy and inspect for changes. A private server in production shares production profiles. Keep Studio API access off.
3. Build and validate the pair below. Review both hashes. Publish As to the existing testing Match first and testing Lobby second. Keep ReplicatedStorage.GameMode set to Scavenger. Do not publish to production during rehearsal.
4. Use authorized accounts in the Roblox client for the published checklist below. See [Roblox teleport configuration](https://create.roblox.com/docs/projects/teleport). The 33 queue and transfer checks run in Studio Edit used simulated players, storage and transport. No live round was played.
5. Live servers use the built-in MemoryStore and DataStore services. Studio API access is unnecessary for the CLI tests. This implementation deliberately disables queuing in Studio and retains session-only Studio profiles. Do not enable Studio access to production progression for testing. For cutover drain older single-place servers and avoid mixing incompatible builds. Change the matchmaking version in both Places for incompatible rules, leaving the progression store unchanged.

## Build and role boundaries

Use `Scavenger/` for edits. The builder merges 69 exports into the pinned world and wraps legacy entry points. Both outputs have the same paths and 119 identical script sources. Only Bootstrap and ScavengerClient differ. The Lobby omits encounter startup and BossHUD. Match omits MarketplaceUI. Universe and place guards route the shop scripts to Lobby and weapon combat, target, health, kill tracking and fall damage scripts to Match. RoomReporter belongs to the old room system and exits in Scavenger mode. Service binds trader or field prompts according to role and restores owned tools and ammo in Match independently of ShopServer. Profiles, inventory, equipment, XP, reward settlement, crates, map assets and shared UI remain in the common tree.

Review the inherited ServerScriptService.Script player-specific health bonus before release. It remains in the Match build for compatibility. Studio edit state and CLI compilation do not establish its live interaction with equipment.

Use Python and [the dependencies](tools/requirements.txt) from the repository root. Save Studio edits separately before rebuilding.

```powershell
python Scavenger/tools/build_multiplayer.py --compiler .scratch/luau/luau-compile.exe
python Scavenger/tests/run.py --luau .scratch/luau/luau.exe
python Scavenger/tests/test_build_targets.py
$UniverseId, $LobbyId, $MatchId = 10793401306, 98369647671318, 109345802234822
python Scavenger/tools/build_multiplayer.py --compiler .scratch/luau/luau-compile.exe --places $UniverseId $LobbyId $MatchId
# Use the directory containing manifest.json printed for this build.
$Pair = Read-Host 'Private build directory'
python Scavenger/tests/run.py --luau .scratch/luau/luau.exe --rehearsal $Pair
```

Without --places the builder verifies the archived RC hash and builds and compiles both roles in memory. With --places it first checks the public Roblox metadata for the root and sole sibling. When the public games API masks the root with two zero IDs and [TITLE UNAVAILABLE], the builder accepts only the exact Open Cloud verified STASH Testing tuple and still checks the live place list. This does not verify current privacy. The rehearsal check compares the manifest, file hashes, paths and scripts with fresh builds, rejects production IDs and runs the Luau fixtures with embedded shared server modules. Never substitute production IDs for a failed rehearsal lookup. The production candidate arguments are `--places 10784338001 95959589801712 136710165814639`. Each invocation writes a fresh pair and a SHA-256 manifest under `.scratch/deploy/`. The builder never uploads. Keep each pair together for rollback. The separate sync_place.py CLI targets the historical SOO Scavenger.rbxl and reports drift by design. Do not use --write to update that archive.

Substitute a local Luau CLI path with luau-compile beside it if needed. Legacy tests instantiate Service without the multiplayer adapter to exercise existing gameplay. Both published roles must use the supplied Bootstrap.

## Lifecycle and invariants

- Idle → Joining → Searching → Countdown → Teleporting → Arriving → InMatch → Returning. Joining covers the MemoryStore write. Countdown is the match-found state. The server sends elapsed seconds, waiting count, selected count and time remaining. Keep waiting only dismisses the notice. There is no 90-second removal.
- One [MemoryStore hash map](https://create.roblox.com/docs/cloud-services/memory-stores/hash-map) key per version and target Place contains the FIFO array, deadlines and unconsumed reservations. Each active lobby batches requests about every 1.5–1.8 seconds. UpdateAsync serializes changes, including user uniqueness and claim creation. FIFO follows committed insertion order, using request order within one lobby batch. Each block of five gets its own 15-second deadline once it contains two. Cancellations compact the line and reset underfilled deadlines. Expired deadlines are processed before new admissions. A full five still waits for the deadline.
- Removing a ticket uses its GUID. The local owner stops dispatching immediately. Distributed removal propagates on the next successful update. An abandoned heartbeat expires after 12 seconds. A last-second cancellation racing a committed claim can abort the entire roster. The destination requires every assigned player even if two others arrived.
- Only the caller whose generated ID appears as a new claim reserves a server. Reservation runs outside the retryable transform. The result can only be published against that outstanding claim within 20 seconds. Each origin calls TeleportAsync for its own selected players with the same access code. Only the match ID goes in outbound teleport data. Thrown errors, TeleportInitFailed and a 35-second departure watchdog restore Play. A canceled transfer invalidates the pending manifest.
- Match checks source experience and Place, reserved server identity, user membership, unique roster of 2–5, version, destination and expiry. Admission lasts up to 90 seconds from reservation publication. The server allows up to 60 seconds after startup for the assigned players to load. It consumes the record atomically before deployment. Replays, unrelated players and late joins cannot enter gameplay. The live count is checked again after yielding map checks. The normal weighted four-player sampler is bypassed. Five requires the hall start to pass floor, clearance, path, separation and extraction checks. Failure returns the roster without a round.
- The lobby releases its existing profile lease on PlayerRemoving. The destination retries the existing safe load if the release races arrival. No profile is copied in teleport data. Save failures retain the existing fail-closed policy. Results end gameplay and the usual results pause runs once. A voluntary departure uses the existing departure cleanup. The return path detaches the state, saves and releases the lease, then attempts lobby transfer up to three times. Unconfirmed saves and exhausted returns show a rejoin message. Roblox retires the empty server. There is no second round.

## Limits and acceptance

The shared record intentionally caps waiting and pending transfers together at **80 users**. At capacity new entries receive a retry message. Poll intervals add visible jitter. Monitor [MemoryStore limits](https://create.roblox.com/docs/cloud-services/memory-stores), including the 32 KB value limit, contention, throttling and transfer latency before raising capacity. A larger deployment will need partitioning with explicit ownership. No guarantee of atomic delivery exists across teleport calls. Platform cross-play settings may split a reservation across jobs, in which case incomplete jobs must abort. A crashed profile owner can leave its existing 180-second lease until expiry. Long outages can require rejoining.

The paired candidate passed 1,269 deterministic checks. All 119 repository Luau files and 121 embedded scripts per role compiled. Studio rendering, live teleports and persistence remain unverified.

### Published test checklist

1. Use two independent lobby jobs in the same private experience. Verify distinct JobIds. Press Play repeatedly with one account, wait past 90 seconds, dismiss the notice and cancel. Verify one ticket and no automatic launch. Rejoin and add a second account in the other job.
2. Observe one shared 15-second countdown. Cancel or disconnect the second player before expiry. Verify Searching, then a fresh 15 seconds on rejoin. Stop one lobby and verify stale tickets disappear. Test cancellation as the deadline expires.
3. Run rosters of 2, 3, 4 and 5. Add a sixth and seventh while the first five form. Check FIFO order, separate reservations and no early launch. Confirm matching players share one destination JobId, unique starts and valid extractions. Inspect the hall path for five. Exercise compact touch, desktop and gamepad controls.
4. In a test copy, simulate a reservation error, init failure, missing arrival, duplicate admission, delayed profile release and rejected direct join. Check Play recovery, no stale dispatch, no partial round and no duplicate match after a reservation replay. Simulate contention and monitor MemoryStore errors and size under load.
5. Record cash, ammo, owned weapons, carried supplies, secured loot, tutorial and mission progress before deployment. Test successful extraction, death, timeout, leaving during play and disconnect during results. Verify one payout at most, safe saves, lobby return, subsequent queue entry and eventual empty match shutdown. Test return failure and profile contention with isolated accounts. Never log reserved access codes.
