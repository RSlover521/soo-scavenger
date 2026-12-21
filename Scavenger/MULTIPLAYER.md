# STASH solo matchmaking

On 2026-12-21 the Roblox games and universe places APIs returned STASH 10784338001 with only start place 95959589801712. Match = 0 disables matchmaking in the tracked snapshot. Keep the v13 download and reconciled RC as recovery points. Compare a fresh cloud download before any future promotion.

## Private setup

1. In Creator Dashboard open the intended experience → Configure → Places and check for an existing Match. Reuse it if present. For a missing Match, open a blank Baseplate in Studio → File → Publish As → select the intended experience → Add as a new place → Create. Never select the start place for this step. Name the new place Match. In its settings set Max Players to 5 and save. Record both Place IDs and the experience ID.
2. For rehearsal use a separate private experience with its own start and Match places. A private server within production still shares production profiles. Keep Studio API access off. Grant playtest access only to testers.
3. Run the paired build below. Review the printed paths and hashes. Publish only to the private targets via Publish As, selecting the existing Match first and the existing start place second. Keep ReplicatedStorage.GameMode set to Scavenger. Do not change production access or publish production builds during rehearsal.
4. In Creator Dashboard → Audience → Access Settings → Access Control for Places select **Secure within universe only**. Ensure Match has no looser Direct Access Control override. Leave **Allow Third Party Teleports** off. No HTTP requests, Open Cloud key, MessagingService subscription or paid VIP servers are required. Use an account with permission to edit and publish both Places. See [Roblox teleport configuration](https://create.roblox.com/docs/projects/teleport).
5. Live servers use the built-in MemoryStore and DataStore services. Studio API access is unnecessary for the CLI tests. This implementation deliberately disables queuing in Studio and retains session-only Studio profiles. Do not enable Studio access to production progression for testing. For cutover drain older single-place servers and avoid mixing incompatible builds. Change the matchmaking version in both Places for incompatible rules, leaving the progression store unchanged.

## Implementation report

| Path relative to Scavenger | Change |
| --- | --- |
| ../STASH Multiplayer.rbxl | New two-role candidate. Original SOO Scavenger.rbxl stays intact. |
| MatchConfig.luau | New server module for IDs, rules and timeouts. |
| MatchQueue.luau | New queue transitions, duplicate checks, allocation, validation and status projection. |
| Matchmaking.luau | New lobby polling, reservations, dispatch, admission, single-use roster and return handling. |
| Bootstrap.server.luau | Injects the multiplayer service and gates encounter initialization. |
| Service.luau | Validates before profile acquisition, adds private state to snapshots, routes queue and leave actions, checks all starts and runs one round. |
| StagingUI.luau | Adapts the actual shipped deployment panel, including Play, Cancel and Keep waiting. |
| tools/build_multiplayer.py | Builds both targets from the pinned STASH production download. |
| tests/matchmaking_runtime.luau, tests/match_transfer_runtime.luau | New deterministic queue and simulated server tests. |
| tests/run.py | Includes both suites. |
| MULTIPLAYER.md | Setup and acceptance report. |

The source of truth is Scavenger plus the pinned v13 world. Both targets share MatchConfig, MatchQueue, Matchmaking, Profiles, Ledger, Progression, equipment, remotes and the client. Lobby handles queueing, trading, inventory and rank. Match alone boots BossService and SchoolBotService. Service gates deployment, combat, extraction, settlement and return on the reserved roster. The generated bootstrap checks the target universe and place before startup. Both retain map, safe area, trader, rigs, shared HUD and lobby modules because Service and client startup still resolve world and UI dependencies. Split those initializers before trimming the world or deleting modules.

Use Python and [the dependencies](tools/requirements.txt) from the repository root. Save Studio edits separately before rebuilding.

```powershell
python Scavenger/tools/build_multiplayer.py
python Scavenger/tests/run.py --luau .scratch/luau/luau.exe
# Set these variables to the private experience and place IDs first.
python Scavenger/tools/build_multiplayer.py --places $UniverseId $LobbyId $MatchId
```

Without arguments the builder compares scripts and paths to the archived RC. Source edits can cause this comparison to fail. With --places it queries Roblox for the root and exactly two places, then embeds the same IDs in both outputs under a new .scratch/deploy directory. No upload occurs. If metadata is unavailable, stop and recheck IDs and permissions. Verify privacy, capacity and access manually. Keep the previous pair for rollback and drain mixed-version servers.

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

The unified candidate passed 1,247 deterministic checks. All 118 repository Luau files and 121 embedded scripts compiled. Studio rendering, live teleports and persistence remain unverified.

### Published test checklist

1. Use two independent lobby jobs in the same private experience. Verify distinct JobIds. Press Play repeatedly with one account, wait past 90 seconds, dismiss the notice and cancel. Verify one ticket and no automatic launch. Rejoin and add a second account in the other job.
2. Observe one shared 15-second countdown. Cancel or disconnect the second player before expiry. Verify Searching, then a fresh 15 seconds on rejoin. Stop one lobby and verify stale tickets disappear. Test cancellation as the deadline expires.
3. Run rosters of 2, 3, 4 and 5. Add a sixth and seventh while the first five form. Check FIFO order, separate reservations and no early launch. Confirm matching players share one destination JobId, unique starts and valid extractions. Inspect the hall path for five. Exercise compact touch, desktop and gamepad controls.
4. In a test copy, simulate a reservation error, init failure, missing arrival, duplicate admission, delayed profile release and rejected direct join. Check Play recovery, no stale dispatch, no partial round and no duplicate match after a reservation replay. Simulate contention and monitor MemoryStore errors and size under load.
5. Record cash, ammo, owned weapons, carried supplies, secured loot, tutorial and mission progress before deployment. Test successful extraction, death, timeout, leaving during play and disconnect during results. Verify one payout at most, safe saves, lobby return, subsequent queue entry and eventual empty match shutdown. Test return failure and profile contention with isolated accounts. Never log reserved access codes.
