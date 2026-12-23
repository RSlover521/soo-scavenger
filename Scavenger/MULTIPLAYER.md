# STASH paired deployment

## Release status on 2026-12-23 UTC

STASH universe `10784338001` has exactly two places. Open Cloud confirmed the root and Studio confirmed both IDs. The table lists local Studio downloads in `.scratch/cloud-20261223/`. Keep these backups outside the deployment directory and copy them to durable storage before cleanup.

| Role | Place ID | Download | SHA-256 |
| --- | --- | --- | --- |
| Start Lobby | 95959589801712 | Lobby-v14.rbxl | efcae1665e0ac6fd4b43b720585345536c975bbee1df486e4ccfa66ef984a4e4 |
| Match | 136710165814639 | Match-136710165814639-v2.rbxl | 7374121bbdbde928af431f5801fd5de8b1f5afe5f114dc9adf09831937e899f5 |

**Hold production.** [Match access](https://create.roblox.com/dashboard/creations/experiences/10784338001/places/136710165814639/access) shows 50 visitors and Fully Open. The [universe default](https://create.roblox.com/dashboard/creations/experiences/10784338001/advanced-settings) is also Fully Open. Before promotion the owner must set Match to 5 and Secure within Universe only, save and verify the effective rule. Preserve normal joins to the root. No cloud writes or publication were performed.

All 30,063 paths and 113 scripts matched v13. Only nine service UniqueId properties differed across the decoded Lobby files. Match v2 had 84 serialized instances, default baseplate and spawn, and no scripts. Keep the pinned v13 world and previous RC unchanged. Recheck both current cloud versions and reconcile any later edits before deployment.

## Private setup

1. Identify a separate private test universe with two existing places, including its start place and a Match sibling. The visible Scavenger new ver universe 10772284383 had only one place. Do not reuse production or overwrite unrelated projects.
2. For rehearsal use a separate private experience with its own start and Match places. A private server within production still shares production profiles. Keep Studio API access off. Grant playtest access only to testers.
3. Run the paired build below. Review the printed paths and hashes. Publish only to the private targets via Publish As, selecting the existing Match first and the existing start place second. Keep ReplicatedStorage.GameMode set to Scavenger. Do not change production access or publish production builds during rehearsal.
4. In Creator Dashboard → Audience → Advanced settings → Access Control for Places select **Secure within universe only**. Verify the effective rule under Places → Match → Access and set Maximum Visitor Count to 5. Leave **Allow Third Party Teleports** off. No HTTP requests, Open Cloud key, MessagingService subscription or paid VIP servers are required. Use an account with permission to edit and publish both Places. See [Roblox teleport configuration](https://create.roblox.com/docs/projects/teleport).
5. Live servers use the built-in MemoryStore and DataStore services. Studio API access is unnecessary for the CLI tests. This implementation deliberately disables queuing in Studio and retains session-only Studio profiles. Do not enable Studio access to production progression for testing. For cutover drain older single-place servers and avoid mixing incompatible builds. Change the matchmaking version in both Places for incompatible rules, leaving the progression store unchanged.

## Build and role boundaries

Use `Scavenger/` for edits. The builder merges 69 exports into the pinned world and wraps legacy entry points. Both outputs have the same paths and 119 identical script sources. Only Bootstrap and ScavengerClient differ. The Lobby omits encounter startup and BossHUD. Match omits MarketplaceUI. Universe and place guards route the shop scripts to Lobby and weapon combat, target, health, kill tracking and fall damage scripts to Match. RoomReporter belongs to the old room system and exits in Scavenger mode. Service binds trader or field prompts according to role and restores owned tools and ammo in Match independently of ShopServer. Profiles, inventory, equipment, XP, reward settlement, crates, map assets and shared UI remain in the common tree.

Review the inherited ServerScriptService.Script player-specific health bonus before release. It remains in the Match build for compatibility. Studio edit state and CLI compilation do not establish its live interaction with equipment.

Use Python and [the dependencies](tools/requirements.txt) from the repository root. Save Studio edits separately before rebuilding.

```powershell
python Scavenger/tools/build_multiplayer.py --compiler .scratch/luau/luau-compile.exe
python Scavenger/tests/run.py --luau .scratch/luau/luau.exe
# Set these variables to the private experience and place IDs first.
python Scavenger/tools/build_multiplayer.py --compiler .scratch/luau/luau-compile.exe --places $UniverseId $LobbyId $MatchId
```

Without --places the builder verifies the archived RC hash and builds and compiles both roles in memory. With --places it first checks the public Roblox metadata for the root and sole sibling. A private universe must expose sufficient metadata for verification. Never substitute production IDs for a failed rehearsal lookup. The production candidate arguments are `--places 10784338001 95959589801712 136710165814639`. Each invocation writes a fresh pair and a SHA-256 manifest under `.scratch/deploy/`. The builder never uploads. Keep each pair together for rollback. The separate sync_place.py CLI targets the historical SOO Scavenger.rbxl and reports drift by design. Do not use --write to update that archive.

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
