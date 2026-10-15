# Marketplace validation — October 14, 2026

`before.rbxl` is the pre-marketplace checkpoint. Existing uncommitted project work was preserved. The affected exports retain the live client map guards and spectator map entry. M remains the field map; the marketplace uses N.

## Automated checks

`automated-results.json`: **451 passing checks, 37 compiled Luau files**, executing actual exported modules and clients with the existing deterministic Roblox doubles. Source and executable hashes are recorded. This does not simulate real networking, physics, touch or DataStore availability.

Marketplace coverage includes single/multiple purchases and sales; unknown/forged items; negative, fractional, nonfinite, string and oversized quantities; insufficient funds/ownership; empty/nearly full/full bags; no partial debit/grant; exact last slot; Buy Max; all four weapons; partial pack consumption/resale; partial reserve reload; medical consumption; extraction retention; death/recovery; current capacity changes; overflow; latest/older/foreign-session replay; rapid requests; independent players; failed-save guards; lease-backed profile round-trip of Cash, partial packs and loaded rounds; UI quantities/totals/categories/confirmation; timeout retry using the same identity; server feedback; artwork fallback; desktop/portrait/short-landscape authored bounds. Existing economy, round, chest, spectator, boss and Classic regressions remain enabled.

Reproduce with the existing pinned Python requirements and Luau 0.722:

```powershell
$env:TEMP=(Resolve-Path Scavenger/tools/.scratch).Path
$env:TMP=$env:TEMP
python Scavenger/tests/run.py --luau Scavenger/tools/.scratch/luau-0.722/luau.exe --report Scavenger/validation/2026-10-14/marketplace/automated-results.json
python Scavenger/tools/sync_place.py
```

This host used bundled Python because the WindowsApps python launcher is inaccessible. Existing pinned sync dependencies were installed into ignored `Scavenger/tools/.scratch/python-packages`; project dependency versions are unchanged.

## Engine checks

Two disposable single-client Studio Play sessions used temporary server Scripts to seed balances and hold rounds. MCP command execution has a separate ModuleScript cache, so direct command-context `require(Service)` was not treated as live state. A server-only BindableFunction exposed observations from the actual running Script's Service. Stopping Play removed every fixture; none is in the saved place or production scripts.

| Check | Engine observation |
| --- | --- |
| Buy one ammo pack | 20,000 → 19,400 Cash; one physical Deagle pack, 14 reserve rounds |
| Buy three bandages | 19,400 → 17,150 Cash; four occupied slots |
| Sell one bandage | 17,150 → 17,450 Cash; three occupied slots |
| Sell two bandages | 17,450 → 18,050 Cash; one occupied slot; client price ignored |
| Nearly full backpack | 23/24 fixture rejected two medkits; Cash stayed 18,050, slots stayed 23 |
| Final slot | One bandage succeeded: 17,300 Cash, 24/24 slots |
| Full backpack | Another ammo purchase rejected; Cash and slots unchanged |
| Existing bandage | 40 → 70 HP, item consumed, slots 24 → 23 |
| Buy with loaded ammo | Pack occupied the free slot alongside the existing loaded magazine |
| Existing Shoot remote | Seven actual shots reduced Tool and Service loaded count 7 → 0 |
| Existing Reload remote | Loaded 7; reserve 14 → 7; partial pack kept its slot and was worth 120 Cash |
| Emptying pack | Seven more shots/reload: loaded 7, reserve 0, slots 24 → 23 |
| No reserve | Seven further shots and reload request left loaded 0; no free refill |
| Exact medkit effect | Final revision bought medkit via client remote; existing Heal increased 10 → 75 HP with MaxHealth 200, consumed item |
| Replay after consumption | Replayed medkit purchase identity; Cash stayed 5,500 and backpack stayed empty |
| Respawn | Two shots reduced loaded count to 5; normal respawn restored exactly one Deagle with 5 loaded |
| Shortcut | Final N opened the real UI showing 10,000 Cash, 0/24 occupied, 24 free |
| Replicated UI | Sale loop displayed 18,050 Cash, 1/24 occupied, 23 free |
| Desktop | No engine text overflow at 1,148×478 safe viewport |
| iPhone 17 Pro landscape | 749×323 safe viewport; market 600×311 at (74.5,6); 44px action y223–267; scroll height115; no text overflow |
| Final logs | No attributable gameplay exceptions; pre-existing unauthorized sound/animation errors remain |

`studio-results.json` records these observations separately from automated results. Purchases, sales and firing/reloading above used real client remotes. Controlled healing and balance/capacity fixtures ran on the actual server. A third, unmodified startup Play session verified N opening and the final artwork fallback: loaded AK/Deagle artwork replaced the placeholder while unloaded artwork retained it. No asset uploads occurred.

The game uses `LandscapeSensor`; live portrait was not forced. Portrait authored layout is automated coverage only. Studio screenshot/mouse tools stalled; Windows capture fallback timed out on app approval. **Screenshot visual review, a mouse/tap transaction loop, real touch input and accessibility behavior are unverified.** Keyboard opening, client/server transactions, engine bounds/text fit and actual Blaster remotes were verified separately.

The simulator returned to the default viewport and Play stopped. Changed sources are synchronized into the saved root place and Studio Edit session. No publishing occurred.

## Remaining validation and setup

- **Real multi-client concurrency:** pending. Independent players/contention use deterministic tests. Run 2–4 actual clients buying, looting, healing/reloading and selling, including one remaining slot.
- **Published persistence:** pending. Test reconnect, safe-area retained supplies, active-departure forfeiture, lease contention, outages and shutdown in a private test experience with disposable data. Studio deliberately avoids live stores.
- **Touch and visual review:** pending. Test scrolling, long descriptions, Buy Max, confirmation, cursor restoration and modal switching on hardware.
- No existing stacks, weights or backpack upgrades were found. Partial ammo packs remain individual slot items. Current-limit changes are tested; no upgrade system was invented.
- No manual script installation, map rebuild or asset upload is required. Deploy changed sources together and restart old servers for the Version 3 profile writer and finite-ammo behavior.

See `Scavenger/MARKETPLACE.md` for the complete catalog, design rationale, persistence rules and changed-file summary.
