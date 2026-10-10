# SOO 2 — Scavenger UI polish

## Implemented

The root `SOO Scavenger.rbxl` contains this revision. The four changed runtime
exports are `Client.client.luau`, `Service.luau`, and the existing ShopClient and
ShopServer integrations. Tests changed in `tests/runtime.luau`,
`tests/economy_runtime.luau`, and `tests/client_runtime.luau`.

- Inventory keeps the existing chest/backpack tabs, per-instance Take/Drop and
  secured stash. Shared chests are labeled clearly; rows show server-provided
  names and sell values. Capacity and carried value remain visible in compact
  layouts. Full backpacks disable Take, and Drop still permanently discards.
- Inventory actions lock while pending. Matching server acknowledgements release
  controls and show success or a specific rejection. Shared-viewer updates refresh
  contents without releasing another request. Five-second timeouts refresh the
  authoritative snapshot without automatically retrying a mutation. Phase/status
  changes clear pending inventory state. Loading and empty states are visible.
- The Scavenger shop shows Cash, server catalog prices, Buy / Need Cash / Owned /
  Loading / Buying states, explicit purchase results and retained ownership. The
  server always refreshes ownership after a purchase attempt, including purchases
  spending the entire balance. Missing weapon delivery never charges cash.
- The HUD shows round time, slots, carried loot value and Cash. Extraction has a
  progress bar derived from server time and the existing six-second duration,
  including while the backpack is open. Cancellation, elimination, extraction,
  survival and phase changes reset it. Results displays ROUND ENDED.
- Scavenger panels use the same palette, Gotham typography, rounded buttons and
  spacing. Primary controls are at least 44 pixels high. Lists scroll; safe GUI
  bounds determine panel size. Short landscape retains a complete item row.
  Inventory hides the summary/shop control, and opening the shop closes inventory
  and its chest session. Notices avoid the summary and desktop hotbar.

## Architecture and preserved behavior

`Bootstrap.server.luau` initializes the existing Service. `Config.luau` defines
items, values, 24 slots, Cash prices (AK-47 50,000 / MP5 65,000 / Sniper 150,000),
600-second rounds, 15-second Intermission, 10-second Results and six-second
extraction. `Ledger.luau` produces authoritative item descriptions/value totals and
performs atomic instance transfers. Service holds shared chest contents, per-player
open sessions, count inventories and transient BackpackItems, validates distance,
sight, phase, life and capacity, and owns payouts. `Profiles.luau` retains Cash and
permanent weapon ownership through the existing profile lease/schema.

No changes were made to Config, Ledger, Profiles, map geometry, loot supply,
weapon definitions, prices, capacity, round durations, extraction rules, discard
rules or persistence schemas during this task. Existing Sapphire loot remains;
no planned gem/workstation/affix systems were introduced. Classic rendering,
Coins, prices, kill awards, purchase requests and round reset behavior keep their
existing branch. Earlier workspace changes were preserved.

Existing remotes remain in use. Scavenger.Action accepts the original
`(action, id, itemId)` plus an optional fourth request token. Scavenger.Update adds
an optional `ActionResult={Id, Ok, Message}` alongside the existing snapshot.
Shop.BuyWeapon accepts the original weapon name plus an optional second token;
Shop.UpdateShop retains balance and ownership as its first two arguments and adds
an optional third result. Older clients ignore the additive metadata. Tokens are
only for UI correlation; all existing server validation remains mandatory.

## Automated results

`automated-results.json`: **206 passing checks**, **20 Luau files compiled** using
Luau CLI 0.722 and actual exported scripts with deterministic Roblox API doubles.
Coverage includes inventory conservation/capacity/totals, shared chest contention,
stale IDs, throttling, failed drops/purchases, acknowledgement correlation,
timeouts, Cash/ownership/readiness, permanent retention, extraction damage/movement
cancellation and progress resets, elimination, round transitions, and Classic
economy/UI regression checks. Authored layouts are checked at safe GUI sizes
1280×662, 320×510 and 568×262, with the prior 1148×478 case retained.

`place-preservation.json`: exactly four embedded scripts changed. All **15**
runtime exports match the saved place, all **1,504** instances remain, and all
**2,714** non-Source chunks remain byte-identical to the place before this task.

Reproduce with a Luau executable and matching luau-compile beside it:

```powershell
python Scavenger/tests/run.py --luau /path/to/luau --report Scavenger/validation/2026-10-09/ui-polish/automated-results.json
python Scavenger/tools/sync_place.py
```

On Windows, if the host blocks temporary writes, set TEMP/TMP to a writable scratch
directory inside the workspace for that command, as in the existing TESTING.md.

## Required manual Roblox Studio checks

No fresh Studio Play, UI rendering, device emulation, real multiplayer, touch
hardware or published persistence was tested for this revision. No active Studio
Edit session was updated or published. Reopen the root saved place; older open
Studio sessions may contain earlier scripts. Historical Studio evidence does not
validate this revision.

1. Desktop and portrait/landscape phone emulation: inspect chest rows, scrolling,
   footer wrapping, title/cash labels, Shop/Backpack/Close/Take/Drop touch targets,
   notices and the hotbar. Confirm rotation resizes open panels and the shop
   control remains visible above the summary, then disappears with inventory.
2. Take to 24 slots; confirm Full, drop one item, take another, and compare carried
   total with the item values. Inspect empty chest/backpack/stash. Confirm Drop
   continues to discard, without creating a new world pickup.
3. Two real clients at one chest: compete for the same instance and take different
   items rapidly. Verify both viewers refresh, one owner per item, visible rejection
   feedback and no extra slots. Walk away, die or end the round with a request open.
4. Buy each existing weapon with insufficient, exact and surplus Cash. Confirm
   success/failure in the shop, updated balance/Owned, no repeated charges from
   rapid clicks, and ownership after death/next round. Published reconnect/profile
   saving requires a private test experience and separate test DataStore.
5. Start extraction, cancel through movement and damage, restart and complete.
   Verify six seconds, progress reset, carried-value payout, elimination notice,
   early round completion, normal timer survival and next-round countdown reset.
   Open Backpack and Shop during these transitions and verify cursor restoration.
6. Run a Classic test place: original shop sizing, Coins prices 75/125/225, purchase
   behavior, 25-Coin kills and round resets should match the existing Classic game.

Automated layout/callback assertions do not prove font wrapping, engine rendering,
touch input, real replication, asset loading or live service behavior.
