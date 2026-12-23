# STASH lifetime progression

Use the [paired build workflow](MULTIPLAYER.md) for deployment. This local build includes equipment and lifetime progression. The paired builds target the verified places. Live progression testing requires an isolated private pair.

## Files and responsibilities

Paths below are relative to Scavenger.

| Created | Purpose |
|---|---|
| ../STASH RC.rbxl | Archived combined candidate |
| [RankConfig.luau](RankConfig.luau) | Server-only tier order, names, rarities, counts, costs and all four reward rates |
| [Progression.luau](Progression.luau) | Generated thresholds, Roman numerals, rank lookup, match counters, settlement, promotion selection |
| tests/progression_runtime.luau | Boundary, carry, reward and replay tests |
| PROGRESSION.md | Implementation and verification report |

| Modified | Purpose |
|---|---|
| Service.luau | Starts tracking at deployment, validates player kills, settles on exit and replicates private snapshots |
| Matchmaking.luau | Supplies the sealed reservation ID |
| BossService.luau, SchoolBotService.luau | Report lethal damage from their respective server damage handlers |
| Profiles.luau | Validates, loads and saves progression with the existing leased profile |
| RarityPresentation.luau | Shared rank colors, labels and progress formatting |
| StagingUI.luau, OnboardingUI.luau | Active lobby masthead and scrollable match receipt |
| LobbyPages.luau, LobbyRegistry.luau | Replaced the planned XP placeholder in the alternate source-only lobby |
| tools/build_multiplayer.py | Includes the new modules and overlays, verifies embedded sources and generates paired targets with --places |
| tests/run.py, tests/runtime.luau | Harness registration, overlapping saves, profile handoff and replay checks |
| tests/boss_runtime.luau, tests/school_bot_runtime.luau, tests/timeout_runtime.luau, tests/match_transfer_runtime.luau | Combat, extraction, remote rejection, disconnect and reservation checks |
| tests/client_runtime.luau, tests/onboarding_ui_runtime.luau, tests/rarity_runtime.luau | Lobby, final level, results, promotion and palette checks |

## Data and reward integrity

The existing SOO_Scavenger_v1 user key gains LifetimeXP, a nonnegative integer defaulting to zero, and optional LastXPMatch, the latest consumed match ID. Missing fields migrate on load. Invalid progression data fails loading to avoid silently resetting it. Existing balances, equipment, stash and unrelated fields follow the existing profile rules. No new store, season, rank field or historical backfill is used.

The server generates all 100 levels from tier costs. Level 100 starts at 3,568,000 XP. Its bar fills at 3,668,000 XP. Further XP increases the lifetime total. The server sends the resolved rank and one level-up, promotion or completion heading in the receipt. A tier change takes priority over intermediate levels. The item palette has six entries. Rank colors reuse the first four and the existing orange and gold for Divine and Eternal. Legendary pink and Mythic red are rank-specific so Mythic items retain their orange.

Service.Secure validates the extraction and calls Ledger.Secure. Only the actual paid CashEarned amount enters the cash calculation. Purchased items stay in the backpack. Cash-limit overflow goes to the stash and grants no XP, including on later sale. Existing balances, objective bonuses, mission claims and other transactions never enter the formula. The combat counters use the lethal hit, even when several contributors qualify for a boss cache. Each humanoid counts once per participant. Lost loot gives no XP on death, timeout, voluntary departure, disconnect or orderly shutdown.

The reserved server consumes its roster once and runs one round. Local rounds use a job, round and GUID identifier. Each player's settlement closes before any save yields. The profile stores the absolute XP total and latest match ID together with the economy snapshot. UpdateAsync retries cannot add another delta. The lease rejects stale writers and the save queue serializes autosaves and release. The latest receipt guard relies on single-use reservations and the absence of a client or historical award replay endpoint.

## Validation and rollout

The unified candidate passed 1,247 deterministic checks. All 118 repository Luau files and 121 embedded scripts compiled. Studio rendering, live teleports and persistence remain unverified.

Run from the repository root with Python, Luau and luau-compile installed. The builder also needs lz4 and zstandard as described in tools/sync_place.py.

```powershell
python Scavenger/tests/run.py --luau .scratch/luau/luau.exe
python Scavenger/tools/build_multiplayer.py
```

1. Use the progression candidate for both places in a private test experience. Follow [multiplayer setup](MULTIPLAYER.md) with this candidate. Set Lobby and Match in ServerScriptService.Scavenger.MatchConfig to distinct place IDs in that experience. Match is currently 0. Studio profiles are session-only and the existing queue requires published places.
2. Compare the candidate with cloud-only edits before deployment. Keep both places on matching builds and drain older servers. Test with two to five accounts, including a returning account with pre-existing inventory.
3. Inspect the masthead and receipt on narrow phones, landscape, desktop and controller. Check the rank colors, scroll access, spectator controls, dismissal and return to lobby. Verify level 100 before and after completion using isolated test data.
4. Check live lethal hits with both weapon types, shared boss encounters, successful extraction, death, timeout, early leave and reconnect. Compare each receipt to the next lobby and rejoin total. Confirm the lobby cannot acquire a stale profile during a transfer.

The receipt reflects server settlement before durable save confirmation. The existing save-failure flow freezes play and attempts final release. A hard crash before settlement or a persistent storage failure can lose unsaved progress. Match counters and the detailed receipt are transient. A disconnected player sees the saved rank on rejoin without a replay of the receipt.
