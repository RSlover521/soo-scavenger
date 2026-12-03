# Mandatory extraction and global toxic-gas timeout — 2026-10-26

Implemented in the current exported sources and root `SOO Scavenger.rbxl`.
The production `Config.RoundSeconds` remains **600**. Nothing was published.

## Server integration

- `Service.Secure` accepts only `extract`. Its existing extraction validation
  requires Active round/player state, the assigned exit, a completed countdown,
  a living character and server time strictly less than the round deadline.
  Validation and changing the player to Extracted occur without yielding;
  ledger payout and the existing receipt follow before asynchronous saving.
- `EndRound` captures whether the deadline expired, changes Phase to Results
  and clears Deadline before processing remaining Active players. This freezes
  transfers and prevents extraction and timeout from finalizing the same player.
  Each remaining player uses the existing guarded `eliminate` function.
- Timeout sets the tutorial failure to `timeout`, cancels the extraction token
  and damage listener, preserves the loadout, records one death and sets the
  old character's Humanoid health to zero. Cover and ForceFields cannot prevent
  this. Prior Eliminated/Extracted players are skipped.
- Results elimination already uses `Ledger.DeathItems` / `CommitDeathItems`.
  Those same per-record rules remove eligible unsecured loot and preserve
  purchased/protected records, weapons and secured stash. No payout occurs.
  No inaccessible final death bag is created; existing round cleanup removes
  previous bags and invalidates open containers. Ordinary active deaths keep
  their existing recoverable-bag behavior.
- Early `EndRound` cancellation cannot grant rewards or complete an extraction.
  PlayerRemoving and shutdown retain their existing release paths. No new
  inventory or spatial hazard system was added.
- Existing Update notifications warn once in the last minute and announce
  toxic-gas failure. The existing HUD also reminds players of the deadline and
  hides countdown progress at zero. Help, backpack guidance and Markdown rules
  now require completing extraction before 00:00.

## Automated results

**1,060 checks passed; all 76 Luau files compiled.** The baseline had 1,023
passing checks. [The fresh report](automated-results.json) contains actual check
names and source hashes. Tests execute real exported modules using deterministic
Roblox API doubles; they do not run an engine session.

| Acceptance scenario | Automated evidence | Studio status |
| --- | --- | --- |
| 1. Completed extraction before deadline | Actual assigned-exit/countdown payout, idempotent receipt; strictly-before boundary | Manual pass pending |
| 2. Inside school at zero | Active player at school coordinates eliminated, no reward | Actual building pending |
| 3. Underground at zero | Active player below map floor eliminated, no reward | Actual underground area pending |
| 4. Outdoors at zero | Active outdoor player eliminated, no reward | Actual outdoor area pending |
| 5. Assigned exit without completion | Player on assigned pad eliminated | Real prompt/replication pending |
| 6. Countdown running at timeout | Token/deadline cleared, old character killed, no reward | Actual countdown interruption pending |
| 7. Delayed callback | Elapsed token rejected at exactly deadline and 0.5 seconds after, even before EndRound; also rejected during Results | Engine scheduling pending |
| 8. Already eliminated | Earlier death count unchanged; repeated Died/removal/end callbacks cannot repeat elimination | Multiplayer pending |
| 9. Already extracted | Original health/status/receipt/Cash retained through timeout | Multiplayer pending |
| 10. Inventory protections | Ordinary loot removed, same-type purchased supply retained, weapon/loadout/stash/prior Cash preserved | Actual inventory UI/persistence pending |

Additional checks cover disconnect while extracting, early round cancellation,
one warning per round, no timeout geometry queries, prior-bag cleanup, safe
respawn, Results/Intermission progression, cash-limit extraction stash behavior,
Help text, timeout feedback precedence and client progress disappearing at zero.
`git diff --check` passed.

## Saved place preservation

[The preservation audit](place-preservation.json) confirms all **1,817 instances**,
hierarchy, geometry, every non-Source chunk and all unrelated scripts were retained.
Only the Service, ScavengerClient and OnboardingUI sources were patched.
The prior root place is snapshotted in `.scratch/mandatory-extraction-before.rbxl`.

There were already two unrelated differences between the saved place and exports:
`ServerScriptService.Scavenger.SchoolBotConfig` and `SchoolBotService`. Those
saved sources were preserved. Consequently the broad `tools/sync_place.py` check
still reports that pre-existing drift; do not use a broad write to erase it as
part of this change. The three sources modified here match the saved place.

## Required manual Roblox Studio checks and limits

No fresh Roblox Studio, actual multiplayer, rendering, replication or published
profile testing was performed. Open the root RBXL afresh; an already-open Studio
session was not changed. In disposable Studio sessions, run all ten scenarios
above using actual locations, real prompts and multiple clients. Temporarily
shorten timing only in the Play session if needed, then discard the fixture.

Confirm the warning/failure text fits desktop and narrow phone layouts with Help,
inventory, missions and the map; countdowns stop and no success receipt appears
for a failed extraction. Verify extracted spectators remain safe while the final
player times out, and the next round restores purchased supplies and tools once.
Published reconnect/save behavior still requires an isolated test experience and
disposable profiles, as with the existing persistence system.

The existing server loop polls at 0.25 seconds. A scheduler stall can delay death
processing or client feedback; extraction validation still rejects completion at
or after the authoritative deadline. Visual countdowns do not decide survival.
Results retains the existing safe-area character respawn, so the old eliminated
character and its replacement are distinct in health assertions.

## Files changed for this task

- Runtime: `Scavenger/Service.luau`, `Scavenger/Client.client.luau`,
  `Scavenger/OnboardingUI.luau`, root `SOO Scavenger.rbxl`.
- Gameplay QA: `Scavenger/GameplayQA.server.luau`.
- Automated tests: `Scavenger/tests/timeout_runtime.luau` (new), `run.py`,
  `runtime.luau`, `economy_runtime.luau`, `marketplace_runtime.luau`,
  `client_runtime.luau`, `onboarding_ui_runtime.luau`.
- Player/developer documentation: root `TUTORIAL.md`, `README.md`, `HANDOFF.md`;
  `Scavenger/DEPLOYMENT.md`, `ECONOMY.md`, `MARKETPLACE.md`, `ONBOARDING.md`,
  `TESTING.md`, `HANDOFF.md`.
- New validation evidence: this README, `automated-results.json`,
  `place-preservation.json` in this directory.

Existing local mission, school-bot, presentation and other edits were preserved.
Historical validation reports were not overwritten. Historical handoff sections
retain their original observations with the current rule explicitly superseding
the old timer-survival payout descriptions.
