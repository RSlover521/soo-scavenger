# Guided missions

Missions supplement the existing tutorial and optional zero-Cash objectives.
Open **Missions [L]** in the bottom navigation beside Market and Help. All five
starter missions run concurrently and pay once per profile, only when claimed.

| Stable ID | Mission | Objective | Cash | Tier |
| --- | --- | --- | ---: | --- |
| `first_discovery` | First Discovery | Search one chest | 500 | Common |
| `treasure_hunter` | Treasure Hunter | Search three chests | 750 | Common |
| `first_payday` | First Payday | Extract with loot | 1,500 | Uncommon |
| `careful_scavenger` | Careful Scavenger | Extract at least 5,000 loot value in one run | 2,000 | Uncommon |
| `experienced_explorer` | Experienced Explorer | Extract three times | 3,000 | Uncommon |

Total: **7,750 Scavenger Cash**. Existing loot auto-sale/extraction payouts,
market prices, item definitions and loot probabilities are unchanged.

## Server integration

`MissionConfig.luau` is the server registry. Each definition has an immutable ID,
name, description, objective, target, reward and optional `Prerequisites` (stable
IDs whose missions must be completed). `Missions.luau` validates definitions and
derives rarity from the configured reward: Common 100–999, Uncommon 1,000–4,999,
Rare 5,000–19,999, Epic 20,000–99,999, Mythic 100,000–1,000,000. Unsupported amounts
fail configuration validation. Fabled has a reserved gold palette entry, with no
mission/reward assigned. Classification is independent of item rarity.

The existing `Service.Loot` commit advances normal-chest missions after gameplay
validation. It does not grant an item automatically. One normal chest counts
once per player per round, including a real first search during tutorial review.
Reopening that chest, canceled holds, forged UI requests, death bags and boss
caches do not add search progress. Another round's real search is a new action.

The existing `Service.Secure` commit advances extraction missions only for
`reason == "extract"`, after the full validated hold. It passes the exact
`Ledger.Secure` loot count/value, excluding retained purchased supplies. A timer
survival, death, canceled extraction or repeated Secure call cannot advance
these missions. Empty successful extractions count for Experienced Explorer;
First Payday and Careful Scavenger require actual loot. Smaller extractions
never accumulate toward Careful Scavenger's threshold.

Tutorial skip/replay changes guidance only. It neither resets nor directly
advances missions, and never clears a claim receipt. Both systems consume the
same canonical gameplay commits, avoiding a second tutorial observer.

## Claims and persistence

Clients use the existing Action remote with `Mission / Claim / stableId` or
`Mission / Track / stableId / hiddenBoolean`. They cannot supply progress or
reward amounts. Requests are throttled; a per-profile in-flight claim guard is
set before any yield. The server requires an existing definition, completion,
an unclaimed reward and sufficient integer balance headroom. Cash overflow
retains the reward for a later claim.

The server commits `ScavengerCash` and `Missions.Entries[id].Claimed` together
without yielding, then saves both in the **same existing leased profile record**
using `Profiles.Save` / `UpdateAsync`. Success feedback waits for confirmation.
Saving snapshots suppress the pending mission's claimed presentation. Competing
requests see the lock/claim flag and cannot add Cash again. Background and final
saves share the established profile serialization lock and unique join lease.

An uncertain write is never rolled back: the response may have been lost after
the atomic record committed. The established failure path freezes the session
and requests a rejoin. Reconnecting loads either the uncredited/unclaimed pair,
or the credited/claimed pair. A retry cannot persist only one side. Unsaved
progress can still be lost in a complete DataStore outage or server crash;
this system does not promise otherwise.

The additive `Missions` field stores Version, Entries (Progress, Completed,
Claimed), Tracked and Hidden. Older profiles receive defaults. Progress is
sanitized/clamped and completion derived from the target. Unknown/retired mission
receipts are preserved but cannot be displayed or claimed without a definition.
Inventory, cash, equipment, tutorial and unrelated profile fields retain their
existing serialization behavior. No new DataStore or separate currency exists.
Studio deliberately uses session-only data; durable reconnect tests use isolated
API doubles and still require a private published test experience.

## Presentation

`MissionUI.luau` renders private server snapshots through the existing HUD. Cards
show rarity, objective, progress/bar, reward, completion and claim state. White
text stays readable over shared rarity tints and borders. The scrollable panel
fits small phone/landscape viewports with 44px action targets. Compact navigation
uses a small Missions label; brief `Missions +` feedback remains visible where
there is no space for a toast. Updates are combined per snapshot.

Track another mission or hide/show tracking from the panel. The compact gameplay
tracker yields to active/replayed onboarding and hides for inventory, map, Help
and Market. When displayed, it uses the prior objective area and the existing
minimap reservation contract. It adds no extraction marker. On very short,
narrow viewports the tracker hides to preserve gameplay space; Missions remains
available. Opening Missions releases/restores cursor and gamepad selection and
blocks weapon firing. Map and inventory access respect the mission modal.
The existing boss bar yields to the modal, and short-screen boss warnings take
priority over the optional tracker. Narrow phones share a compact bottom row
with Market and Help while retaining readable text and 44px targets.

## Extending

Add definitions with new stable IDs. Never reuse or change the meaning of earned
IDs. Add new server objective handlers at canonical successful gameplay commits
for map, boss or event conditions. The versioned per-ID record and optional
prerequisites support expansion without coupling missions to tutorial stages.
Daily/weekly period keys, reset scheduling and Fabled rewards are deliberately
not implemented. Deploy schema changes with coordinated server version rollout;
do not leave older incompatible profile writers running.

## Files for this feature

Created: `MissionConfig.luau`, `Missions.luau`, `MissionUI.luau`,
`tests/missions_runtime.luau`, `tests/mission_ui_runtime.luau`, this guide and
`validation/2026-10-22/missions/` evidence.

Modified: `Service.luau`, `Profiles.luau`, `Client.client.luau`, `OnboardingUI.luau`,
`MarketplaceUI.luau`, `BossHUD.luau`, the BlasterController, MapClient and ShopClient integrations (modal guards), `tools/sync_place.py`,
`tests/run.py`, `tests/runtime.luau`, `tests/tutorial_runtime.luau`,
`tests/client_runtime.luau`, `tests/boss_hud_runtime.luau`, root README and the integrated root place.
The concurrent rarity changes are preserved in shared files and remain owned
by that feature's evidence; mission changes do not alter the item registry.

## Validation

See `validation/2026-10-22/missions/README.md` for executed checks and limits.
Before release, use a private published test experience with a separate test
DataStore name to verify real reconnects, two-server lease contention,
disconnect during a claim, throttled/unavailable writes and shutdown.
Do not test these against production profiles. On actual touch hardware verify
scrolling, selecting a tracked mission, claim feedback and navigation coexistence.
Use multiple real clients to recheck shared chests, death-bag contention, boss
rewards, private extraction and marketplace while missions are enabled.
